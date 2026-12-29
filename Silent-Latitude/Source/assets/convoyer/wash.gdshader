shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float stamp=0.;
varying vec2 local;
void vertex(){
    vec2 w=VERTEX.xz;
    VERTEX.y+=.119*sin(w.x*.723+w.y*.263+stamp*1.391)+.101*cos(w.y*.836+w.x*.474+stamp*1.178);
    VERTEX.y+=.049*sin(w.x*2.423-w.y*.366-stamp*2.039);
    local=w;
}
void fragment(){
    vec2 a=local*.041+vec2(stamp*.017,stamp*.004);
    vec2 b=local*vec2(.168,.307)+vec2(-stamp*.042,stamp*.016);
    vec2 c=local*vec2(.433,.714)+vec2(-stamp*.082,-stamp*.014);
    vec3 s=texture(grain,a).rgb*.453+texture(grain,b).gbr*.343+texture(grain,c).brg*.204;
    vec3 n=vec3((s.rg-.5)*1.781,.864);
    NORMAL=normalize(mix(NORMAL,n,.389));
    float facing=1.-clamp(dot(NORMAL,VIEW),.0,1.);
    float ice=smoothstep(.711,.924,s.g);
    float shine=smoothstep(.404,.773,s.b)*.238+.163*s.r;
    ALBEDO=mix(vec3(.009,.046,.059),vec3(.315,.431,.482),ice);
    EMISSION=vec3(.069,.172,.213)*(.12+shine+facing*facing*.273);
    ROUGHNESS=.158+.136*s.r+.469*ice;
    METALLIC=.281;
    SPECULAR=.648;
}