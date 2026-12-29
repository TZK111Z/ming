shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;
uniform sampler2D scars : filter_linear_mipmap,repeat_enable;
uniform float headlamp=.64;
uniform float night=.0;
uniform float snow=.47;
varying vec3 section;
varying vec3 world;
varying vec3 facing;
void vertex() {
    section=VERTEX;
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec4 patch=texture(scars,UV*.162);
    vec4 grit=texture(scars,UV);
    float nick=smoothstep(.28,.79,grit.a);
    vec3 base=mix(COLOR.rgb,vec3(.195,.251,.26),nick*.274);
    base*=.76+grit.b*.19+patch.b*.25;
    vec3 aim=CAMERA_POSITION_WORLD-world;
    float distance_m=length(aim);
    float dot_normal=clamp(dot(normalize(facing),normalize(aim)),.0,1.);
    float color_key=smoothstep(.193,.72,base.r+.13*base.g);
    float beam=headlamp*min(1.,13./max(.1,distance_m));
    float frost=snow*smoothstep(.46,.83,patch.a*.427+patch.b*.661+grit.b*.324);
    frost*=smoothstep(.33,.82,facing.y)*.64;
    ALBEDO=mix(base,vec3(.596,.731,.836),frost);
    ROUGHNESS=clamp(UV2.y+.29*nick,.32,.87);
    METALLIC=UV2.x*(1.-color_key);
    EMISSION=base*color_key*(.078+.28*night+beam*.76)*(.49+.51*dot_normal);
}
