shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D behind:hint_screen_texture,filter_linear,repeat_disable;
uniform float clock=0.;
varying vec2 xy;
varying vec3 eye;

void vertex(){
    xy=VERTEX.xy;
    eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
vec3 beads(vec2 p,float scale,float drop){
    vec2 cell=p*scale;
    cell.x+=.042*sin(cell.y*1.267+cell.x*.548);
    float col=floor(cell.x);
    float motion=.0+(.15+.4*fract(sin(17.42*col)*372.34));
    cell.y+=drop*(clock*motion+.13*sin(clock*3.1+col));
    vec2 id=floor(cell);
    vec2 seed=fract(sin(vec2(dot(id,vec2(1.71,4.56)),dot(id,vec2(6.93,3.08))))*3527.);
    vec2 uv=(fract(cell)-.5-(seed-.5)*.55)*vec2(1.,1.-.423*drop);
    float r=.034+.098*seed.x*seed.x;
    float life=smoothstep(.31,.617,seed.y);
    float l=length(uv)*(1.+.18*sin(uv.y*26.+seed.x)+.069*cos(43.*uv.x+seed.y));
    float aa=clamp(fwidth(l),.014,.23);
    float mask=life*(1.-smoothstep(r-aa,r+aa,l));
    return vec3(uv*mask/max(.08,r),mask);
}
vec2 reflection(vec3 source){
    return eye.xy+(source.xy-eye.xy)*(eye.z/(eye.z+source.z));
}
void fragment(){
    float t=clock;
    vec3 drops=beads(xy,41.,1.)+.57*beads(xy,79.,.14)+.41*beads(xy,147.,.0);
    vec4 a=texture(grain,xy*vec2(.481,.73));
    vec4 b=texture(grain,xy*vec2(7.71,.469));
    vec2 moisture=(a.rg-.5)*.0042+(b.gr-.5)*.0034;
    vec2 refraction=(moisture+vec2(drops.x,-drops.y)*.016);
    float fog=.171+.46*smoothstep(.42,.88,.71*a.r+.29*b.r);
    float periphery=smoothstep(.342,.475,abs(xy.y));
    vec3 color=texture(behind,clamp(SCREEN_UV+refraction,vec2(.001),vec2(.999))).rgb;
    color=mix(color,vec3(.153,.238,.277),(.095+.19*periphery)*fog);
    // Virtual images of the head, gauge, and validation lamps inside the receiving room.
    vec2 p=xy+refraction;
    float d=length(p-reflection(vec3(.244,-.22,.676)));
    float e=length(p-reflection(vec3(-.548,-.395,.555)));
    vec3 reflection_color=vec3(1.,.54,.224)*(.123*exp(-15.*d)+.052*(1.-smoothstep(.022,.059,d)));
    reflection_color+=vec3(.872,.319,.097)*(.33*exp(-20.*e));
    for(int i=0;i<5;i++){
        float x=-.467+float(i)*.035;
        float gap=length(p-reflection(vec3(x,-.458,.55)));
        reflection_color+=vec3(.129,.561,.327)*exp(-197.*gap)*.5;
    }
    color+=reflection_color*(.62+.394*a.r);
    float glint=pow(max(.0,dot(normalize(vec3(drops.xy,1.)),normalize(vec3(-.3,.56,.79)))),29.);
    color+=drops.z*(vec3(.054,.081,.139)*.421+vec3(.261,.452,.608)*glint);
    ALBEDO=color;
    ALPHA=clamp(.35+.64*drops.z+.177*periphery,.0,.916);
}
