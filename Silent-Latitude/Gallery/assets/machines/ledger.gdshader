shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D brine : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 lamps_a = vec3(0.);
uniform vec3 lamps_b = vec3(0.);
uniform float power=1.;
// Atlas index, removal progress, is a separately pickable tally.
uniform vec3 tally=vec3(0.,0.,0.);
float registration(float n) {
    if (n<.5)return lamps_a.x;
    if (n<1.5)return lamps_a.y;
    if (n<2.5)return lamps_a.z;
    if (n<3.5)return lamps_b.x;
    if (n<4.5)return lamps_b.y;
    return lamps_b.z;
}
void fragment(){
    // Ordered noise during the final 9% hand-over. The underlying surface remains opaque.
    if(tally.z>.5 && tally.y>.0){
        float grain0=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
        if(grain0<tally.y){discard;}
    }
    float kind=floor(UV2.x*16.);
    vec2 ink_uv=UV;
    if(kind>10.5 && kind<11.5){
        float id=floor(tally.x+.25);
        ink_uv+=vec2(mod(id,16.)/16.,floor(id/16.)*.09375);
    }
    vec3 print0=texture(atlas,ink_uv).rgb;
    vec3 a=texture(brine,UV).rgb;
    vec3 b=texture(brine,UV*3.614+vec2(.453,.063)).rgb;
    vec3 base=COLOR.rgb;
    vec3 glow=vec3(.0);
    float wear=UV2.y;
    float chips=smoothstep(.789,.931,a.g+.137*wear+.117*(b.g-.5));
    float oxide=smoothstep(.562,.842,a.r*.697+.229*b.g+.074*b.r);
    float touch=smoothstep(.375,.822,a.b*.517+b.r*.483);
    float dirt=smoothstep(.437,.871,.74*a.r+.26*b.r);
    float grain=(a.b-.5)*.67+(b.b-.5)*.33;
    float pith=texture(brine,UV*9.704+vec2(.013,.571)).g;
    float rough=.429+.158*dirt+.141*grain;
    float metal=.078;
    float bump=.123;
    float engraving=.0;
    float facing=clamp(dot(VIEW,NORMAL),.0,1.);
    if(kind<.5){
        base*=1.063+.391*grain-.33*dirt-.099*oxide;
        vec3 bare=mix(vec3(.109,.129,.126),vec3(.189,.069,.019),oxide);
        base=mix(base,bare*(.981+.59*grain),chips*.826);
        rough+=.047+oxide*.073-.163*chips;
        metal=.097+.703*chips*(1.-oxide);
    }else if(kind<1.5){
        metal=.759-.49*oxide;
        rough+=-.117+.093*oxide;
        base*=1.039-.33*dirt+.34*grain+.39*chips;
        base=mix(base,vec3(.097,.049,.018),oxide*.496);
    }else if(kind<2.5){
        base*=.985+grain*.537-.163*dirt;
        rough=.686+.136*grain;
        bump=.296;
        metal=.017;
    }else if(kind<3.5 || (kind>9.5 && kind<11.5)){
        float rubbed=smoothstep(.215,.868,touch+.217*wear+.043*b.b);
        float patina=smoothstep(.31,.921,oxide*(1.-.487*rubbed));
        vec3 bronze=base*(1.11-.278*dirt+.117*rubbed+.204*grain);
        bronze=mix(bronze,vec3(.048,.108,.084),patina*.803);
        bronze+=vec3(.108,.071,.029)*chips*(1.-patina);
        float engraved=kind>9.5?smoothstep(.17,.72,print0.r):.0;
        base=mix(bronze,vec3(.018,.011,.007)*(.831+.44*a.b),engraved);
        rough=.361+.126*dirt-.144*rubbed+.047*grain+.148*engraved;
        metal=.764-.231*patina-.368*engraved;
        engraving=engraved;
        grain+=.451*(pith-.48);
        rough+=.105*(pith-.5);
        bump=.138;
    }else if(kind<4.5){
        rough=.185+.046*dirt;
        metal=.357;
        bump=.009;
        base+=vec3(.141,.171,.153)*pow(1.-facing,3.);
    }else if(kind<8.5){
        vec3 lamp=base;
        float intensity=1.086;
        if(kind>6.5 && kind<7.5){
            float phase=registration(floor(wear*8.));
            lamp=mix(vec3(1.,.381,.028),vec3(.068,.888,.585),smoothstep(.436,.566,phase));
            intensity=(.381+.619*smoothstep(.0,.058,abs(phase-.5)))*(1.37+.566*facing);
        }else if(kind>7.5){
            intensity=1.54;
        }
        glow=lamp*intensity*power;
        base=lamp*(.177+.195*power)+vec3(.096)*pow(1.-facing,3.);
        rough=.197+.042*dirt;
        metal=.121;
        bump=.028;
    }else if(kind<9.5 || (kind>11.5 && kind<13.5)){
        base=print0*base*(1.042+.169*grain-.187*dirt);
        rough=.523+.131*dirt;
        metal=.034;
        bump=.053;
        if(kind>11.5 && kind<12.5){
            glow=print0*(.319+.054*grain)*power;
            rough=.443+.141*dirt;
        }else if(kind>12.5){
            glow=print0*vec3(.686,.439,.219)*power;
            rough=.622;
            bump=.034;
        }
    }else if(kind<14.5){
        // Polished arcs on enamel where the missing rings once rubbed.
        float polish=.391*touch+.309*pith+.109*b.b;
        float rub=smoothstep(.377,.857,polish+wear*.616);
        if (polish+.871*wear+.17*grain<.627){discard;}
        base=mix(base*(.936-dirt*.227+grain*.217),vec3(.176,.128,.069),.577*rub);
        base=mix(base,vec3(.022,.044,.046),.174*wear+.093*dirt);
        rough=.557+.14*grain-rub*.147;
        metal=.312;
    }else{
        if (print0.r<.087){discard;}
        float line=smoothstep(.153,.617,print0.r);
        base=mix(vec3(.019,.049,.052),vec3(.451,.461,.375),line*(.769+.231*pith));
        base*=1.04+.176*grain;
        engraving=.577*line;
        rough=.571;
        metal=.122;
    }
    NORMAL=normalize(NORMAL-bump*vec3(dFdx(grain),dFdy(grain),0.)+.259*vec3(dFdx(engraving),dFdy(engraving),.0));
    if(OUTPUT_IS_SRGB){
        if(kind<8.5 || (kind>9.5 && kind<11.5) || kind>13.5){
            base=.805*pow(max(base,vec3(.0)),vec3(.526));
        }
        glow=.439*pow(max(glow,vec3(.0)),vec3(.819));
    }
    ALBEDO=max(base,vec3(.001));
    METALLIC=clamp(metal,0.,1.);
    SPECULAR=(kind>11.5 && kind<13.5)?.193:.425;
    ROUGHNESS=clamp(rough,.084,.96);
    EMISSION=glow;
}