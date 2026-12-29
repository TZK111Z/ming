shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D foam : filter_linear_mipmap,repeat_enable;
uniform vec4 drive=vec4(0.); // seconds, absolute surge, braking force, signed turn
uniform vec3 tint : source_color=vec3(.769,.877,.916);
uniform float dusk=.0;
varying float alpha;
varying float phase;
varying vec2 seed;

void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float speed=smoothstep(1.05,15.61,drive.y);
	float power=max(speed,drive.z*.81);
	float side=step(.5,r.x)*2.-1.;
	float lifetime=.28+.583*r.y;
	float age=fract(drive.x/lifetime+r.z*37.);
	float t=lifetime*age;
	float launch=sin(clamp(age,0.,1.)*PI);
	float crossflow=clamp(-drive.w*side*1.1,-.36,.52);
	vec3 where;
	float large=step(.79,r.w);
	if(r.z<.682){
		float root=r.z/.682;
		float w=.84+1.52*sqrt(root);
		float along=-6.59+root*6.67;
		float spray=.33+r.y*.97+crossflow;
		float drop=launch*(.21+.754*power)*spray;
		where=vec3(side*(w+t*(1.6+3.27*power)*spray),.039+drop,along+t*(1.+drive.y*.94));
	}else{
		float root=(r.z-.682)*3.14465;
		float jet=mix(.46,1.54,root);
		where=vec3(side*(jet+t*(2.35*r.w+.086)),.053+launch*(.29+.43*power)*r.y,6.236+t*(drive.y*.759+5.3));
	}
	where.y-=age*age*.31;
	float size=mix(.011+.041*r.w,.136+.277*r.z,large)*(.53+.67*power);
	vec3 v=(MODELVIEW_MATRIX*vec4(where,1.)).xyz;
	vec3 d=(MODELVIEW_MATRIX*vec4(side*.64,cos(age*PI),1.1,0.)).xyz;
	vec2 along=normalize(d.xy+vec2(.00001));
	vec2 across=vec2(-along.y,along.x);
	vec2 span=along*VERTEX.y*(2.+r.x*2.4)+across*VERTEX.x*(.6+large*1.47);
	POSITION=PROJECTION_MATRIX*vec4(v+vec3(span*size,0.),1.);
	phase=age;
	seed=r.xw;
	alpha=power*pow(max(.0,launch),.607)*mix(.664,.331,large)*(1.-dusk*.117);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float streak=1.-smoothstep(.046,.938,dot(q,q));
	float crack=texture(foam,seed+UV*.27+vec2(0.,-.138)*phase).g;
	float sample_q=smoothstep(.241,.688,crack+streak*.137);
	ALPHA=streak*alpha*sample_q;
	ALBEDO=tint*mix(.917,.486,dusk)*(.82+sample_q*.63);
}
