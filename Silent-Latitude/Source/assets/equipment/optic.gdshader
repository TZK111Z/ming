// Lens coating and charge ticks for the L-4 closed-loop sight.
shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float power = 0.;
uniform float alignment = 0.;
void fragment(){
    vec2 p=UV*2.-1.;
    float r=length(p);
    if(r>1.){discard;}
    float a=abs(atan(p.y,p.x));
    float sheen=smoothstep(.44,.999,r)*.17+.066*pow(max(0.,-p.y),1.8);
    float sector=abs(a-1.5708);
    float spin=max(0.,cos(a*48.));
    float meter=step(.67,r)*step(r,.77)*smoothstep(.11,.53,spin)*step(.61,sector);
    meter*=smoothstep(-.04,.04,power*1.44-.71-p.y);
    float etch=(1.-smoothstep(.006,.022,min(abs(p.x),abs(p.y))))*step(.33,r)*step(r,.55);
    vec3 tint=mix(vec3(.011,.045,.081),vec3(.17,.81,1.43),meter+etch*.72);
    ALBEDO=tint;
    ALPHA=clamp(.024+sheen+.82*meter+.79*etch*alignment,0.,.92);
}