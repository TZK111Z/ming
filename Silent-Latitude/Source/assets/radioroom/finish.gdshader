shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D watch : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// RF level, amber reception lamp, green validation lamp, running light.
uniform vec4 relay=vec4(.3,.7,.0,.1);
uniform float supply=1.;

// Contact darkening at the two stationary pencil shafts and chart weight.
// Desk datums in bridge.py. The sun shadows are computed by the scene lights.
float page_contact(vec2 q){
    bool sketch=q.y>.50;
    vec2 p=sketch?(q-vec2(.5,.75))*vec2(.336,-.384):(q-vec2(.5,.25))*vec2(.294,-.274);
    vec2 base=sketch?vec2(.038,-.061):vec2(-.017,-.0323);
    vec2 a=sketch?vec2(.99182,.12765):vec2(.99672,.08091);
    vec2 rel=p-base;
    float along=clamp(dot(rel,a),-.084,.081);
    float edge=.0043*smoothstep(-.089,-.072,along);
    float occlusion=exp(-264.*length(rel-a*along))*.73;
    vec2 penumbra=sketch?vec2(-.0044,-.0027):vec2(.0023,.0006);
    occlusion+=.24*exp(-204.*max(.0,length(rel-penumbra-a*along)-edge*.42));
    if(sketch){
        vec2 pad=abs(p-vec2(.132,.028))-vec2(.0215,.012);
        occlusion+=.51*exp(-272.*length(max(vec2(.0),pad)));
    }else{
        occlusion+=.18*smoothstep(.058,.07,p.y);
    }
    return clamp(1.-occlusion,.24,1.);
}
void fragment(){
    float type_id=floor(UV2.x*16.);
    float edge=UV2.y;
    vec4 a=texture(grain,UV);
    vec4 b=texture(grain,UV*3.73+vec2(.131,.413));
    vec3 script=texture(atlas,UV).rgb;
    vec3 folio=texture(watch,UV).rgb;
    vec3 base=COLOR.rgb;
    vec3 glow=vec3(.0);
    float chip=smoothstep(.841,.967,.926*a.g+.074*b.g+.15*edge+.174*(b.r-.5));
    float grit=(a.b-.5)*.64+(b.b-.5)*.36;
    float dust=smoothstep(.563,.868,.78*a.r+.22*b.r);
    float tide=smoothstep(.321,.84,a.r*.4+a.g*.34+b.g*.26);
    float grazing=1.-clamp(dot(VIEW,NORMAL),.0,1.);
    float rough=.413+.18*dust+.208*grit;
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
        // Shipboard joinery. Long pores sit under a satin oil varnish.
        base*=.49+1.002*a.a+.175*grit-.183*dust;
        base+=vec3(.052,.027,.008)*chip;
        rough=.325+.163*(1.-a.a)+.109*dust+.10*grit;
        bump=.051;
        metal=.027;
        reflectivity=.368;
    }else if(type_id<4.5){
        rough=.148+.146*dust;
        metal=.315;
        bump=.011;
        base+=vec3(.148,.209,.231)*grazing*grazing;
    }else if(type_id<7.5 || type_id>14.5){
        float brightness=3.13;
        if(type_id>14.5){
            brightness=1.68*smoothstep(edge-.036,edge+.036,relay.x);
        }else if(type_id>6.5){
            brightness=2.73*relay.z;
        }else if(type_id>5.5){
            brightness=3.18*relay.y;
        }else if(base.r>base.g*3.){
            brightness=7.*relay.w;
        }
        glow=base*brightness*supply;
        rough=.19;
        metal=.066;
        base*=.32;
        bump=.01;
    }else if(type_id<11.5){
        // Panel silk and lacquered identity plates share the atlas.
        base*=script*(1.-.149*dust-.037*tide+.227*grit);
        rough=.532+.13*dust;
        metal=.022;
        bump=.019;
        if(type_id<8.5){
            float bulb=.439+.41*abs(fract(UV.x*8.)-.5);
            glow=script*vec3(1.,.654,.312)*bulb*supply;
            rough=.243;
            bump=.0;
        }else if(type_id>10.5){
            glow=script*1.49*supply;
            rough=.234;
            metal=.083;
        }else if(type_id>9.5){
            base*=1.-.29*dust;
            base+=vec3(.054,.029,.007)*tide;
            rough=.771;
        }
    }else if(type_id<12.5){
        base*=.948+.317*grit-.189*dust;
        if(edge>.975){base*=folio*page_contact(UV);}
        rough=.811;
        reflectivity=.201;
        metal=.0;
    }else if(type_id<13.5){
        base*=.932+.381*grit-.304*dust;
        base+=.024*tide;
        rough=.682;
        bump=.121;
        metal=.021;
    }else{
        // Scupper spray and damp metal outside the bridge.
        base*=.832+grit*.315-.479*dust;
        rough=.224+.173*dust+.089*grit;
        metal=.307;
    }
    NORMAL=normalize(NORMAL-bump*vec3(dFdx(grit),dFdy(grit),.0));
    if(OUTPUT_IS_SRGB){
        if(type_id<7.5||type_id>11.5){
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
