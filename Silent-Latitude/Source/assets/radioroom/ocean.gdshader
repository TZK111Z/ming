shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float clock=0.;
varying vec3 pt;
varying vec3 eye;

float swell(vec2 p,float t){
    return .34*sin(1.23*t+dot(p,vec2(.224,.401)))+.246*sin(1.81*t+dot(p,vec2(-.42,.611)))+.139*sin(2.52*t+.877*p.x-.217*p.y);
}
void vertex(){
    pt=VERTEX;
    pt.y+=swell(pt.xz,clock);
    VERTEX=pt;
    eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
void fragment(){
    vec3 view=normalize(eye-pt);
    vec2 p=pt.xz;
    float d=length(eye-pt);
    vec2 flow=vec2(clock*.021,-clock*.014);
    vec4 a=texture(grain,p*vec2(.0189,.0273)+flow);
    vec4 b=texture(grain,p.yx*vec2(.039,.0186)-flow);
    vec4 c=texture(grain,p*vec2(.0521,.1777)+flow*.71);
    vec2 w=(a.rg-.5)*.59+(b.gr-.5)*.237+(c.rg-.5)*.217;
    vec3 n=normalize(vec3(w.x+.046*cos(.73*p.x+clock),1.,w.y-.083*sin(.431*p.y+clock*1.61)));
    vec3 r=reflect(-view,n);
    vec3 moon=normalize(vec3(.31,.098,-1.));
    float ripple=clamp(3.*r.y,.0,1.);
    vec3 sea=mix(vec3(.003,.012,.022),vec3(.044,.086,.127),ripple);
    sea*=.751+.417*a.r-.317*b.g;
    float fleck=smoothstep(.794,.957,c.b*.283+b.g*.37+a.r*.347+.051*pt.y);
    sea+=vec3(.138,.231,.316)*fleck;
    float spark=pow(max(.0,dot(r,moon)),1746.)+.067*pow(max(.0,dot(r,moon)),96.);
    sea+=vec3(.785,1.04,1.31)*spark;
    sea=mix(sea,vec3(.024,.059,.091),.717*smoothstep(45.,179.,d));
    ALBEDO=OUTPUT_IS_SRGB?pow(sea,vec3(.48)):sea;
}
