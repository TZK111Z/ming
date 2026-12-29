shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,blend_add;
uniform vec3 tint : source_color=vec3(1.);
uniform float scale=1.;
uniform float pulse=1.;
varying float falloff;
void vertex(){
	vec4 eye=VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.);
	float d=length(eye.xyz);
	float extent=scale*(1.+min(9.6,d*.061));
	eye.xy+=VERTEX.xy*extent;
	eye.z+=.263;
	falloff=1.-smoothstep(187.,317.,d);
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float r=dot(q,q);
	float core=.271*exp(-r*4.36)+1.973*exp(-r*41.2)+4.629*exp(-r*221.);
	float streak=.251*exp(-abs(q.y)*48.-abs(q.x)*1.78);
	ALBEDO=tint*(core+streak)*pulse*falloff;
	ALPHA=(1.-smoothstep(.68,1.0,r))*.878;
}
