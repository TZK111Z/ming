shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float time_at=0.;
uniform float drain=0.;
uniform float water_y=-1.126;
uniform float lip=0.;
varying float a;
void vertex(){
	float q=INSTANCE_CUSTOM.x;
	float g=INSTANCE_CUSTOM.y;
	float v=fract(q+time_at*(1.262+g*.233));
	float fall=v*(.983-.063*g);
	vec3 spread=vec3(INSTANCE_CUSTOM.z-.5,0.,INSTANCE_CUSTOM.w-.5);
	vec3 p=vec3(0.,lip-.296*fall-4.905*fall*fall,0.)+spread*v*.273;
	float u=drain*step(q,clamp(drain*1.7,.0,1.));
	a=u*smoothstep(water_y-.04,water_y+.087,p.y)*(1.-smoothstep(.69,.943,v));
	p+=vec3(VERTEX.x*.008,VERTEX.y*(.016+.087*v+g*.12),VERTEX.z*.008);
	VERTEX=p;
}
void fragment(){
	ALBEDO=vec3(.473,.659,.695);
	ALPHA=a*.609;
}
