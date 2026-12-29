shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float travel = 0.;
uniform sampler2D brine : filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
    float s=UV.x-travel;
    float band=s*36.41;
    float grain=texture(brine,vec2(s*5.,UV.y*.019)).g;
    float line=1.-smoothstep(.06,.47,fwidth(band));
    float strand=sin(band*6.283185+UV.y*.52)*line;
    float edge=step(.85,UV.y);
    float splice=1.-smoothstep(.001,.002,abs(fract(s*.372)-.5));
    vec3 oxide=mix(vec3(.139,.039,.015),vec3(.328,.116,.038),edge);
    oxide*=.827+.336*grain+.046*strand;
    oxide=mix(oxide,vec3(.543,.347,.113),splice*.71);
    ALBEDO=OUTPUT_IS_SRGB ? pow(oxide,vec3(.512))*.81 : oxide;
    EMISSION=oxide*.093;
    METALLIC=.143;
    ROUGHNESS=.282+.219*grain+.024*strand;
}