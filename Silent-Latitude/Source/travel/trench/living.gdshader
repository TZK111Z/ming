shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int group = 0;
uniform float survey_time = .0;
uniform vec3 flow = vec3(.057,.0,.06);
varying float flex;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float cycle=p.x*.583+p.z*.931;
	float t=survey_time;
	float z=VERTEX.y;
	if(group==1){
		float stiff=smoothstep(.04,1.32,z);
		float ground=smoothstep(.0,.29,z);
		VERTEX.x+=.087*ground*sin(cycle+t*.69+z*2.18)+.234*stiff*sin(t*.973+cycle);
		VERTEX.z+=.079*ground*cos(cycle+t+z*2.19)+.186*stiff*sin(t*.611+cycle*1.7);
		VERTEX+=flow*stiff*.9;
		flex=.14+.48*stiff;
	} else if(group==2){
		float swing=sin(t*8.+cycle+VERTEX.z*18.);
		float caudal=1.-smoothstep(-.16,.08,VERTEX.z);
		VERTEX.x+=.048*swing*caudal*caudal;
		VERTEX.y+=.026*cos(t*.97+cycle);
		flex=.16+.16*caudal;
	} else {
		VERTEX.x+=.026*max(.0,z)*sin(z*4.11+cycle+t*1.47);
		flex=.13+z*.27;
	}
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 base=COLOR.rgb;
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.);
	ALBEDO=base*(.842+flex*.36);
	ROUGHNESS=group==2?.317:.577;
	METALLIC=group==2?.278:.033;
	SPECULAR=.319;
	EMISSION=base*(flex*.22+rim*.086)*vec3(.627,.87,.952);
}

