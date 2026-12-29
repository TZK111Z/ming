shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float stream_time = .0;
uniform float open_fraction = .0;
uniform float half_width = 5.37;
uniform float side = 1.;
uniform float gauge = .074;
uniform vec3 thread : source_color=vec3(.153,.19,.18);
varying float age;
void vertex(){
	float x=UV.x;
	float y=UV.y;
	float flow=sin(y*5.+stream_time*1.73+x*.7);
	float wave=cos(x*3.73+stream_time*.819+y*1.7);
	float centre=smoothstep(.04,1.,1.-x);
	float held=smoothstep(.0,.73,abs(y));
	VERTEX.x+=side*centre*open_fraction*(3.233+.18*flow);
	VERTEX.y+=open_fraction*centre*(.33*wave-.94*held);
	VERTEX.z+=centre*(.117*flow+.053*wave+.393*open_fraction)*held;
	age=flow*wave;
}
void fragment(){
	vec2 p=UV*vec2(half_width*5.82,4.63);
	vec2 bary=vec2(p.x+p.y,p.x-p.y);
	vec2 w=abs(fract(bary)-.5);
	float edge=min(w.x,w.y);
	float radial=length(w);
	float strand=1.-smoothstep(gauge,gauge+.027,edge);
	float knot=1.-smoothstep(gauge*1.63,gauge*1.94,radial);
	float damage=sin(UV.x*42.+age+UV.y*6.16)+sin(UV.x*17.-UV.y*15.38);
	if(damage>1.644 && UV.x>.17)discard;
	if(max(knot,strand)<.43)discard;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	ALBEDO=thread*(.64+strand*.27+knot*.52+.14*age);
	ROUGHNESS=.819;
	SPECULAR=.251;
}

