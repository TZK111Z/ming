shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D brine : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D printing : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// Supply, monitor line (A -> B), signed speed, detector.
uniform vec4 drive = vec4(1.,0.,0.,0.);
// Active button, meter deflection and overload lamp.
uniform vec3 lamps = vec3(1.,0.,0.);

float brushed(float radius,float frequency) {
    float contrast=1.-smoothstep(.12,.45,fwidth(radius)*frequency);
    return sin(radius*6.283185*frequency)*contrast;
}

void fragment(){
    float kind=floor(UV2.x*16.);
    float age=UV2.y;
    vec3 a=texture(brine,UV).rgb;
    vec3 b=texture(brine,UV*3.36+vec2(.413,.065)).rgb;
    vec3 paper=texture(printing,UV).rgb;
    vec3 base=COLOR.rgb;
    vec3 glow=vec3(0.);
    float brushed_r=length(UV-.5);
    float radial=brushed(brushed_r,370.)*.48+brushed(brushed_r,707.)*.28+brushed(brushed_r,148.)*.24;
    float dents=texture(brine,UV*.526+vec2(.271,.617)).r;
    float chip=smoothstep(.821,.944,a.g+.127*age+.116*(b.g-.5)+.131*(dents-.5));
    float grain=(a.b-.5)*.65+(b.b-.5)*.35;
    float soil=smoothstep(.576,.831,.78*a.r+.22*b.r);
    float halo=smoothstep(.352,.723,a.r*.43+a.g*.29+b.g*.28);
    float glint=1.-clamp(dot(VIEW,NORMAL),.0,1.);
    float rough=.456+grain*.16+soil*.18;
    float bump=.071;
    float metal=.066;
    if (kind<.5) {
        base*=1.018-.267*soil+.288*grain-.077*halo;
        vec3 worn=mix(vec3(.14,.152,.141),vec3(.18,.077,.024),soil);
        base=mix(base,worn*(.814+.431*a.b),chip*(.618+.325*age));
        metal=.098+.64*chip;
        rough-=.21*chip;
    } else if (kind<1.5) {
        base*=1.+grain*.296-.319*soil+chip*.39;
        base=mix(base,vec3(.22,.11,.049),soil*.38);
        rough+=-.173+.079*halo;
        metal=.82-.43*soil;
    } else if(kind<2.5){
        base*=.987+grain*.377-.191*soil;
        base+=.013*soil;
        rough=.627+.205*grain;
        metal=.0;
    } else if(kind<3.5){
        // Fine circular tool marks on a spun, slightly dished aluminium flange.
        vec2 axis=normalize(UV-.5+vec2(.0001));
        float satin=axis.x*axis.y;
        base*=1.04+.1*grain-.249*soil+radial*.117+satin*.287;
        base+=.068*chip;
        rough=.399+.169*soil+radial*.068+.095*grain;
        metal=.657-.277*soil;
        bump=.032;
    } else if(kind<4.5){
        rough=.123+.093*soil;
        metal=.386;
        bump=.011;
        base+=vec3(.148,.209,.231)*glint*glint;
    } else if(kind<7.5 || kind>14.5 || (kind>10.5 && kind<12.5)){
        float strength=1.;
        if(kind>14.5){strength=lamps.z;}
        else if(kind>11.5){strength=1.-step(.45,abs(floor(age*5.)-lamps.x));}
        else if(kind>10.5){strength=smoothstep(age-.017,age+.017,drive.w);}
        else if(kind>6.5){strength=drive.y;}
        else if(kind>5.5){strength=1.-drive.y;}
        vec3 radiance=base;
        base*=.157+strength*.415;
        glow=radiance*strength*drive.x*(kind>10.5?1.216:1.037);
        metal=.126;
        rough=.217;
        bump=.02;
    } else if(kind>9.5 && kind<10.5){
        // Tightly wound layers of oxide-coated polyester.
        float winding=.45*brushed(brushed_r,73.)+.35*brushed(brushed_r,132.)+.21*brushed(brushed_r,193.);
        base*=1.11+.213*grain+.272*radial+.39*winding;
        base+=.028*pow(.5+.5*sin(atan(UV.y-.5,UV.x-.5)*3.),4.);
        rough=.362+.082*radial+.053*winding;
        metal=.217;
        bump=.028;
    } else {
        float stain=soil*.13+halo*.041;
        base*=paper*(1.-stain+.197*grain);
        rough=.532+.17*soil;
        metal=.022;
        bump=.022;
        if(kind<8.5){
            // Two warm lamps behind the dial face.
            float k=fract(UV.x*4.);
            float light=.466+.391*abs(k-.5);
            glow=paper*vec3(.854,.614,.286)*drive.x*light;
            rough=.279;
            bump=.0;
        } else if(kind>13.5){
            glow=paper*drive.x*vec3(.416,.315,.198);
            rough=.622;
        } else if (kind>12.5) {
            float k=floor(UV.x*8.);
            float choice=(abs(k-4.)<.5)?1.-drive.y:drive.y;
            glow=paper*drive.x*(.184+choice*.591);
        }
    }
    NORMAL=normalize(NORMAL-bump*vec3(dFdx(grain),dFdy(grain),.0));
    if(OUTPUT_IS_SRGB){
        if(kind<7.5 || (kind>9.5 && kind<12.5) || kind>14.5){
            base=.796*pow(max(vec3(.0),base),vec3(.518));
        }
        glow=.491*pow(max(vec3(.0),glow),vec3(.803));
    }
    ALBEDO=max(base,vec3(.001));
    METALLIC=clamp(metal,.0,1.);
    SPECULAR=kind>2.5 && kind<3.5?.302:.439;
    ROUGHNESS=clamp(rough,.071,.969);
    EMISSION=glow;
}