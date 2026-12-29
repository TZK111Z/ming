shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley,specular_schlick_ggx;
uniform sampler2D brine : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment(){
    float rim=1.-clamp(dot(NORMAL,VIEW),.0,1.);
    float p=(UV.x+VIEW.x*.237+UV.y*.119);
    float highlight=1.-smoothstep(.013,.023,abs(p-.278));
    float sleeve=1.-smoothstep(.056,.086,abs(p-.356));
    vec3 marks=texture(brine,UV*vec2(.853,.413)).rgb;
    float stain=smoothstep(.648,.88,.48*marks.g+.52*marks.r);
    float ix=pow(smoothstep(.17,1.,UV.y),5.);
    vec3 tint=vec3(.097,.162,.173);
    ALBEDO=tint;
    EMISSION=vec3(.46,.537,.543)*(.133+highlight*.661+sleeve*.213+stain*.261);
    ROUGHNESS=.151+.172*stain;
    METALLIC=.627;
    ALPHA=.057+.043*ix+.123*highlight+.049*sleeve+.107*stain+.276*rim;
}