shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;
uniform vec3 lamp : source_color=vec3(1.0,.71,.17);
uniform float intensity=1.;
uniform float extent=.7;
varying float distance_to_signal;

void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 view_centre=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	distance_to_signal=length(view_centre);
	float size=extent*length(MODEL_MATRIX[0].xyz)*(1.+min(9.,distance_to_signal*.044));
	vec4 p=vec4(view_centre+VERTEX*size,1.);
	p.z+=.126;
	POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
	vec2 q=(UV-.5)*2.;
	float l=dot(q,q);
	float glow=.31*exp(-l*4.5)+.9*exp(-l*19.)+2.1*exp(-l*96.);
	glow+=.104*exp(-abs(q.y)*31.)*exp(-abs(q.x)*1.88);
	glow*=smoothstep(.0,.42,1.-l);
	float falloff=1.-smoothstep(275.,475.,distance_to_signal);
	ALBEDO=lamp*glow*intensity*falloff;
	ALPHA=clamp(glow*.893*falloff,0.,.871);
}
