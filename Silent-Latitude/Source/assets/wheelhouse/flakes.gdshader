shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,unshaded,fog_disabled;
uniform float seconds;
uniform vec3 vessel;
varying vec3 tint;
varying float opacity;
void vertex(){
	vec3 slot=MODEL_MATRIX[3].xyz;
	vec4 r=INSTANCE_CUSTOM;
	float width=.028+.054*r.x*r.x;
	float phase=r.y*38.94;
	vec3 velocity=vec3(-2.337-r.x*1.92,-1.181-2.7*r.z,1.141+r.w*.34);
	vec3 gust=vec3(.51*sin(1.803*seconds+phase),.172*sin(seconds*1.62+phase),.632*cos(seconds*1.937+phase));
	vec3 p=slot+velocity*seconds+gust;
	p=mod(p+vec3(24.,.4,46.),vec3(48.,16.,58.))-vec3(24.,.4,46.);
	vec3 d=p-vessel;
	float gate=smoothstep(1.88,2.36,abs(d.x))+smoothstep(3.366,3.82,abs(d.z));
	float dist=length(CAMERA_POSITION_WORLD-p);
	float cold=1.-smoothstep(22.,47.,dist);
	float close=smoothstep(1.64,4.61,dist);
	opacity=min(1.,gate)*cold*close*smoothstep(-.047,.916,p.y)*(.142+.604*r.w);
	tint=mix(vec3(.327,.547,.668),vec3(1.017,1.237,1.317),r.z);
	tint+=vec3(.882,.411,.056)*(1.-smoothstep(1.,16.,length(p.xz-vec2(-9.,-6.))));
	vec4 center=VIEW_MATRIX*vec4(p,1.);
	vec2 axis=normalize((mat3(VIEW_MATRIX)*velocity).xy);
	vec2 side=vec2(-axis.y,axis.x);
	center.xy+=width*(VERTEX.x*side*.719+VERTEX.y*axis*(1.162+.637*r.z));
	POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
	vec2 q=(UV-.5)*2.;
	float glow=1.-smoothstep(.016,.98,dot(q,q));
	ALBEDO=tint;
	ALPHA=glow*opacity;
}
