// Laminated safety glass. Wipers clear the sprayed region while the bonded perimeter keeps frost.
shader_type spatial;
render_mode cull_disabled,depth_draw_never,specular_schlick_ggx;
uniform sampler2D salt : repeat_enable,filter_linear_mipmap;
uniform bool cabin = false;
uniform bool front = true;
uniform float frost : hint_range(0.,1.) = .33;
uniform vec2 sweep = vec2(0.);
uniform float washed : hint_range(0.,1.) = .0;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    vec4 grain=texture(salt,UV*vec2(9.,4.)+vec2(.15,.48));
    vec4 patch=texture(salt,UV*vec2(3.,1.5));
    vec2 edge=min(UV,1.-UV)*vec2(1.93,1.);
    float d=min(edge.x,edge.y);
    float coat=1.-smoothstep(.014,.131,d+.113*(patch.b-.49)+.053*(grain.b-.49));
    float flake=smoothstep(.071,.351,grain.a+patch.a*.37+patch.b-.49);
    float clearing=0.;
    if(front){
        vec2 offset=vec2(abs(p.x)-.17,(p.y-1.928)*1.034+.455);
        float len=length(offset);
        float angle=atan(offset.y,offset.x);
        float inside=smoothstep(.147,.154,len)*(1.-smoothstep(.712,.725,len))*smoothstep(.097,.115,angle);
        float max_angle=mix(sweep.x,sweep.y,step(0.,p.x));
        clearing=inside*max(washed*(1.-smoothstep(1.619,1.64,angle)),1.-smoothstep(max_angle,max_angle+.027,angle));
    }
    float snow=frost*(1.-.95*clearing)*clamp(.019+.51*coat+.67*flake*coat+.311*flake,0.,.91);
    vec3 n=normalize(NORMAL);
    float incidence=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),4.);
    ALBEDO=mix(vec3(.028,.059,.078),vec3(.54,.66,.76),snow);
    ROUGHNESS=(cabin?.31:.168)+.49*snow;
    SPECULAR=cabin?.077:.34;
    METALLIC=cabin?.0:.17;
    NORMAL_MAP=vec3(grain.rg,1.);
    NORMAL_MAP_DEPTH=.21+snow*.36;
    ALPHA=clamp((cabin?.023:.45)+incidence*(cabin?.079:.38)+snow,.0,.925);
}