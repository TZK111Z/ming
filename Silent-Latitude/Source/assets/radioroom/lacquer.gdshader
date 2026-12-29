shader_type spatial;
render_mode blend_mix,depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
void fragment(){
    vec4 a=texture(grain,UV*vec2(.26,.114));
    vec3 v=reflect(-VIEW,NORMAL);
    float edge=1.-smoothstep(.02,.09,min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y)));
    float reflection=smoothstep(.611,.824,fract(UV.x+.23*UV.y+dot(v,vec3(.174,.157,.14))));
    float smudge=smoothstep(.714,.868,a.g);
    vec3 tint=mix(vec3(.041,.092,.103),vec3(.573,.742,.818),reflection);
    ALBEDO=tint*(.51+.8*a.r);
    METALLIC=.17;
    ROUGHNESS=.146+.137*edge+.181*smudge;
    SPECULAR=.379;
    ALPHA=.046+.114*reflection+.094*edge+.16*smudge;
}
