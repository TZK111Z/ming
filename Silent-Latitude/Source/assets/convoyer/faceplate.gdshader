shader_type spatial;
// The visor is sealed, smoked and pointed towards the luminaires opposite
// its carriage. The route selector's moving cyan reflection follows in space.
render_mode specular_schlick_ggx;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform mat4 station;
uniform vec2 light=vec2(.0,.0);
varying vec2 shield;
varying vec3 point;
void vertex(){
    shield=vec2(-VERTEX.z-.008,VERTEX.x+.773)/vec2(.083,.068);
    point=(station*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float window(vec2 p,vec2 r,float feather){
    vec2 d=max(abs(p)-r,vec2(.0));
    return 1.-smoothstep(.001,feather,length(d));
}
void fragment(){
    vec2 uv=shield*.32+vec2(.4,.7);
    vec4 grit=texture(grain,uv);
    vec2 dome=shield+vec2(.0,.135);
    vec3 peeled=vec3(.007,.017,.022)+.016*(grit.b-.42);
    vec3 ray=normalize(mat3(station)*mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
    ray=normalize(ray+vec3(dome.x*.43,-dome.y*.714,.0)+.016*(grit.rgb-.5));
    vec2 c=point.xy+ray.xy*min(32.,(3.163-point.z)/max(.002,ray.z));
    c.x=mod(c.x+2.,4.)-2.;
    float e=abs(ray.y);
    float stripe=window(vec2(c.x,c.y-3.32),vec2(.793,.065),.11);
    stripe+=.71*window(vec2(c.x,c.y-3.087),vec2(.793,.041),.113);
    float fall=smoothstep(.1,.8,ray.z);
    vec2 rc=point.xy+ray.xy*((.521-point.z)/max(.001,ray.z));
    float read=window(rc-vec2(-.596,1.781),vec2(.09,.102),.043)*light.x;
    float rim=smoothstep(.22,.88,1.-dot(NORMAL,VIEW));
    float wet=smoothstep(.79,.973,grit.r);
    vec3 banner=vec3(.511,.749,.846)*(.35*stripe+.074*smoothstep(.15,.64,ray.y))*fall;
    banner+=vec3(.12,.87,.861)*read*.624+rim*.078+wet*.167;
    ALBEDO=max(vec3(.004),peeled);
    ROUGHNESS=.147+grit.g*.139+.113*wet;
    METALLIC=.311;
    SPECULAR=.421;
    EMISSION=banner;
}
