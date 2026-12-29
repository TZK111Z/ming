shader_type spatial;
// Water remaining after washdown. The metal retains its authored ridges and
// perforations. Both the carrier shade and pools use fixed room coordinates.
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D dye:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weave:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform mat4 station;
uniform vec4 tex=vec4(.5,.0,.67,1.);
uniform vec4 track=vec4(.0);
varying vec3 point;
void vertex(){point=(station*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float falloff(vec2 p, vec2 edge,float power){
    vec2 d=max(abs(p)-edge,vec2(.0));
    return exp(-power*length(d));
}
void fragment(){
    vec2 p=point.xz;
    vec4 a=texture(grain,p*.354+.173);
    vec4 b=texture(grain,p*vec2(.216,.695));
    float worn=smoothstep(.41,.81,.49*a.b+.14*b.g+.37*b.r);
    float pool=smoothstep(.469,.61,.56*a.r+.31*b.g+.13*b.b);
    vec3 c=COLOR.rgb*texture(dye,UV).rgb;
    vec3 orm=texture(finish,UV).rgb;
    float y=point.y;
    float top=smoothstep(-.039,-.002,y);
    float water=clamp(.146+pool*.641+worn*.147,.0,1.)*top;
    vec2 local=p-vec2(track.x,.0);
    float under=falloff(local,vec2(2.35,.279),5.174);
    float foot=falloff(p-vec2(-.119,1.226),vec2(.247,.107),13.2);
    float machine=falloff(p-vec2(-.30,.607),vec2(.379,.043),12.);
    float tyre=falloff(vec2(abs(abs(local.x)-1.856),abs(local.y)-.369),vec2(.049,.014),24.5);
    tyre+=falloff(vec2(local.x,abs(local.y)-.369),vec2(.049,.014),24.5);
    float coat=1.-clamp(.591*under+.48*foot+.56*machine+.312*tyre,.0,.889);
    vec3 base=c*coat*(.871+.186*b.r-.353*water);
    vec3 lit=vec3(.0);
    vec3 ray=normalize(mat3(station)*mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
    // Broken reflections of the tall side work lamps and beacon.
    float f=clamp(1.-ray.y,.0,1.);
    vec2 wall=point.xy+ray.xy*min(21.,max(.0,(2.794+point.z)/max(-ray.z,.001)));
    vec2 lift=point.xz+ray.xz*min(31.,3.47/max(.001,ray.y));
    wall.x=mod(wall.x-4.686+1.861,3.722)-1.861;
    lift.x=mod(lift.x+2.,4.)-2.;
    float a1=falloff(wall-vec2(.0,2.718),vec2(.045,.313),3.631);
    float a2=falloff(vec2(lift.x,abs(lift.y)-1.631),vec2(.64,.113),3.21);
    float lamp=falloff(p-vec2(track.x+2.78,.0),vec2(.32,.328),2.78);
    float alert=falloff(p-vec2(track.x-2.78,.0),vec2(.32,.328),2.78);
    lit+=vec3(.514,.721,.863)*(.61*a1+.371*a2+.238*lamp);
    lit+=vec3(.77,.294,.047)*alert*track.y;
    lit+=vec3(.132,.916,.816)*falloff(p-vec2(-.596,.69),vec2(.082,.136),4.8)*track.z*.42;
    if(OUTPUT_IS_SRGB){base=pow(base,vec3(.519));}
    ALBEDO=base;
    EMISSION=lit*coat*water*(f*f*.911+.12);
    METALLIC=clamp(orm.b*tex.y*.71,.0,.823);
    ROUGHNESS=clamp(mix(orm.g*tex.x,.119+.098*a.b,water),.073,.788);
    NORMAL_MAP=texture(weave,UV).xyz;
    NORMAL_MAP_DEPTH=tex.z*(1.-water*.641);
    SPECULAR=.461+.037*water;
}
