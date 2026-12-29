shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
uniform float survey_time = .0;
varying float wave;
void vertex(){
	float t=survey_time*2.418+MODEL_MATRIX[3].z;
	wave=(.5+.5*sin(t));
	float z=VERTEX.y;
	float pulse=pow(wave,2.)*.214;
	VERTEX.xz*=1.-pulse;
	VERTEX.y+=.035*wave*smoothstep(-.06,.091,z);
	VERTEX.x+=.08*sin(t*.6+z*4.81)*max(-z,.0)*2.;
	VERTEX.z+=.091*cos(t*.47+z*3.27)*max(-z,.0);
}
void fragment(){
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),1.3);
	vec3 c=COLOR.rgb;
	ALBEDO=c;
	ROUGHNESS=.284;
	EMISSION=c*(.24+.16*wave+.85*edge);
	ALPHA=clamp(.109+edge*.426+c.b*.37,.1,.79);
}

