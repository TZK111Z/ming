shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
// Head, cloth lift, advance, red bank.
uniform vec4 stroke=vec4(0.0);

void vertex(){
    float dx=VERTEX.x-stroke.x;
    float tip=1.-smoothstep(.0022,.0127,abs(dx));
    float vibrate=sin(dx*970.)*stroke.y*.000086;
    float transfer=tip*(.00135*(2.*stroke.w-1.)+.0059)*stroke.y;
    VERTEX+=vec3(.0,.8,-.6)*(transfer+vibrate);
    VERTEX-=vec3(.0,.6,.8)*(.00124*tip*stroke.y);
}

void fragment(){
    vec2 q=vec2(UV.x*2.71+stroke.z*.032,UV.y*.0687);
    vec4 a=texture(grain,q);
    float weave=(a.b-.5)*.7+.3*(a.r-.5);
    vec3 red=vec3(.203,.011,.017);
    vec3 black=vec3(.009,.0068,.0093);
    ALBEDO=mix(red,black,smoothstep(.49,.506,UV.y))*(.951+weave*.79)+vec3(.012*a.g);
    NORMAL=normalize(NORMAL-.102*vec3(dFdx(weave),dFdy(weave),.0));
    SPECULAR=.303;
    ROUGHNESS=.64+.137*weave;
}
