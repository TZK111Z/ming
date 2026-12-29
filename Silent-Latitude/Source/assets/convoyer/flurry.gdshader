shader_type spatial;
// Fast sleet across the exposed davit deck only. Each particle's position
// follows the absolute replay clock directly. There is no particle cache.
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float stamp=0.;
uniform float amount=1.;
varying float flare;
void vertex(){
    vec4 h=INSTANCE_CUSTOM;
    vec3 pos=vec3(10.675+13.67*h.x,.06+10.767*h.y,19.*h.z-9.);
    vec3 level=vec3(-.726,-2.623,-2.084)*(.679+h.w*.621);
    vec3 w=pos+stamp*level;
    w.x+=.602*cos(w.y*.946+stamp+1.636*h.z);
    w.z+=.334*sin(.476*stamp+.811*w.x);
    w=mod(w-vec3(8.21,.023,-13.),vec3(15.67,10.41,24.1))+vec3(8.21,.023,-13.);
    float fade=smoothstep(8.21,10.34,w.x)*(1.-smoothstep(21.4,23.8,w.x));
    fade*=smoothstep(.04,.64,w.y)*(1.-smoothstep(9.4,10.31,w.y));
    // Keep the deck's covered control area and the boat cabin dry.
    fade*=smoothstep(.0,1.6,max(abs(w.x-16.99)-2.26,abs(w.z)-3.28));
    flare=fade*amount*(.117+.384*h.w);
    vec4 pt=MODELVIEW_MATRIX*vec4(w,1.);
    vec3 travel=mat3(MODELVIEW_MATRIX)*level;
    vec2 perp=normalize(vec2(-travel.y,travel.x)+vec2(.0003));
    float width=.0053+.0193*h.y;
    pt.xy+=perp*width*VERTEX.x+VERTEX.y*travel.xy*.0584;
    POSITION=PROJECTION_MATRIX*pt;
}
void fragment(){
    float tail=max(.0,1.-abs(UV.y*2.-1.));
    float span=max(.0,1.-abs(UV.x*2.-1.));
    ALBEDO=vec3(.611,.811,.873);
    ALPHA=tail*span*flare;
}