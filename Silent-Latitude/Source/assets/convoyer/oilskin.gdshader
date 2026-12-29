shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D dye:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weave:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 tex=vec4(.5,.0,.67,1.);
uniform vec4 lag=vec4(0.);
varying float seam;

void vertex(){
    // The trainer's authored longitudinal axis is -X. Elbows, gloves and boots
    // have a little more freedom than the trapped upper harness.
    float height=.876368-VERTEX.x;
    float side=-VERTEX.z;
    float limb=smoothstep(.179,.236,abs(side));
    float arm=limb*(1.-smoothstep(.84,1.31,height));
    float shin=(1.-smoothstep(.114,.839,height))*(1.-limb);
    float index=step(.0,side);
    float wrist=mix(lag.x,lag.y,index);
    float ankle=mix(lag.z,lag.w,index);
    VERTEX.z-=wrist*arm*.391+ankle*shin*.413;
    VERTEX.y+=wrist*arm+ankle*shin;
    VERTEX.x-=arm*abs(wrist)*.54+shin*abs(ankle)*.32;
    seam=height;
}
void fragment(){
    vec3 tint=texture(dye,UV).rgb;
    vec3 orm=texture(finish,UV).rgb;
    vec3 base=tint*COLOR.rgb;
    float nrm=tex.z;
    float wear=pow(max(.0,1.-dot(NORMAL,VIEW)),3.);
    float brush=.898+.084*smoothstep(.20,1.54,seam);
    if(OUTPUT_IS_SRGB){base=pow(base,vec3(.526));}
    ALBEDO=base*brush*tex.w+vec3(.005,.006,.007)*wear;
    NORMAL_MAP=texture(weave,UV).xyz;
    NORMAL_MAP_DEPTH=nrm;
    ROUGHNESS=clamp(orm.g*tex.x-.046,.124,.871);
    METALLIC=clamp(orm.b*tex.y,.0,.96);
    SPECULAR=.391;
}
