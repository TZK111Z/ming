shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// Read edge, amber guard, release state, physical counter display.
uniform vec4 relay=vec4(.0,.0,.0,.0);
void fragment(){
    float type_id=floor(UV2.x*16.);
    float edge=UV2.y;
    vec4 a=texture(grain,UV);
    vec4 b=texture(grain,UV*3.73+vec2(.131,.413));
    vec2 plate=UV;
    if(type_id>11.5 && type_id<12.5){plate.x+=relay.w*.125;}
    vec2 lc=fract(plate*8.)-.5;
    if(type_id>12.5 && type_id<14.5){
        plate=(floor(plate*8.)+.5+clamp(lc*vec2(1.28,1.53),vec2(-.458),vec2(.458)))*.125;
    }
    vec3 script=texture(atlas,plate).rgb;
    vec3 base=COLOR.rgb;
    vec3 glow=vec3(.0);
    float chip=smoothstep(.841,.967,.926*a.g+.074*b.g+.15*edge+.174*(b.r-.5));
    float grit=(a.b-.5)*.64+(b.b-.5)*.36;
    float dust=smoothstep(.563,.868,.78*a.r+.22*b.r);
    float tide=smoothstep(.321,.84,a.r*.4+a.g*.34+b.g*.26);
    float grazing=1.-clamp(dot(VIEW,NORMAL),.0,1.);
    float rough=.341+.168*dust+.208*grit;
    float bump=.094;
    float metal=.062;
    float reflectivity=.446;
    if(type_id<.5){
        // Cellulose enamel with hairline scratches and bare edges.
        base*=1.061-.253*dust+.296*grit-.148*tide;
        vec3 bare=mix(vec3(.25,.24,.216),vec3(.172,.063,.021),dust);
        base=mix(base,bare*(.715+.564*a.b),chip*(.547+.433*edge));
        metal=.094+.63*chip;
        rough-=.184*chip;
    }else if(type_id<1.5){
        base*=1.+grit*.356-.342*dust+chip*.416;
        base=mix(base,vec3(.19,.092,.041),dust*.084);
        rough+=-.126+.087*tide;
        metal=.872-.382*dust;
        bump=.073;
    }else if(type_id<2.5){
        base*=.97+grit*.416-.138*dust;
        base+=.01*dust;
        rough=.609+.221*grit;
        metal=.0;
    }else if(type_id<3.5){
        // Rubberised cotton shoulder webbing and oilskin flap.
        float weave=.5+.5*cos(3127.*UV.x)*cos(949.*UV.y);
        float fade=1.-smoothstep(.001,.003,max(length(dFdx(UV)),length(dFdy(UV))));
        base*=1.014+.368*grit+.117*tide-.123*dust+(weave-.5)*.249*fade;
        base+=vec3(.024,.02,.016)*chip;
        rough=.556+.169*grit-.072*dust;
        bump=.112;
        metal=.013;
        reflectivity=.289;
    }else if(type_id<4.5){
        rough=.113+.116*dust;
        metal=.25;
        bump=.014;
        base+=vec3(.085,.125,.147)*grazing*grazing;
    }else if(type_id<8.5){
        float light=.0;
        if(type_id>7.5){
            light=.031+4.73*relay.x;
        }else if(type_id>6.5){
            light=3.51*relay.z;
        }else if(type_id>5.5){
            light=4.64*relay.y;
        }else{
            light=3.49;
        }
        glow=base*light;
        rough=.18;
        metal=.094;
        base*=.146;
        bump=.0061;
    }else if(type_id<14.5){
        // Printed dial, the engraved keys and silk-screen labels.
        base*=script*(1.-.132*dust-.047*tide+.223*grit);
        rough=.539+.13*dust;
        metal=.023;
        bump=.025;
        if(type_id>12.5){
            float amber=1.-step(13.5,type_id);
            float key=1.-smoothstep(.27,.518,length(lc));
            glow=script*(.032+.034*key+amber*relay.z*(.352+.532*key));
            base*=1.-(1.-key)*.247;
            rough=.295+.129*dust;
            bump=.033;
        }else if(type_id>11.5){
            float leds=1.0-.145*smoothstep(.09,.487,abs(fract(UV.y*617.)-.5));
            glow=script*(1.47+.41*relay.x)*leds;
            base*=.33;
            rough=.192;
            bump=.003;
        }else if(type_id>10.5){
            glow=script*.827;
            rough=.234;
            metal=.083;
        }else if(type_id>9.5){
            base*=1.-.267*dust;
            base+=vec3(.054,.029,.007)*tide;
            rough=.729;
        }
    }else if(type_id>14.5){
        // Insert glove: compressed points catch a thin highlight at each
        // flexure. Fine damp leather on the palm, coarser grip sections.
        vec3 bark=texture(grain,UV*8.73).rgb;
        float ridge=(bark.g-.5)*.51+(bark.b-.5)*.49;
        base*=1.16+ridge*.526+.594*grit+.012*dust;
        base+=vec3(.009,.009,.008)*smoothstep(.47,.814,b.r);
        rough=.432+.176*grit+.24*ridge-.043*tide;
        metal=.012;
        reflectivity=.427;
        bump=.183;
        grit=.81*ridge+.19*grit;
    }
    NORMAL=normalize(NORMAL-bump*vec3(dFdx(grit),dFdy(grit),.0));
    if(OUTPUT_IS_SRGB){
        if(type_id<8.5){
            base=.782*pow(max(vec3(.0),base),vec3(.518));
        }
        glow=.66*pow(max(vec3(.0),glow),vec3(.892));
    }
    ALBEDO=max(vec3(.0005),base);
    ROUGHNESS=clamp(rough,.072,.961);
    METALLIC=clamp(metal,.0,.98);
    SPECULAR=reflectivity;
    EMISSION=glow;
}
