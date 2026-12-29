shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,diffuse_lambert;
#include "res://assets/well/kinematics.gdshaderinc"

varying vec3 local;
varying vec3 normal_out;
varying vec4 discharge;

void vertex(){
	float seed=UV2.x;
	float family=UV2.y;
	float t=motion.x;
	float v=UV.y;
	float b=fract(seed*82.147);
	float c=fract(seed*17.893);
	float d=fract(seed*42.716);
	float interval=mix(.713,1.174,d);
	float retention=1.374+1.876*c;
	float speed=.181+.132*b;
	float spread=.039+.091*seed;
	float impact=1.372;
	if(family==1.){
		impact=2.74;
		interval=.543;
		retention=1.678+2.714*b;
		spread*=1.316;
	}else if(family==2.){
		impact=3.156;
		interval=.412;
		retention=1.262+2.157*d;
	}else if(family==3.){
		impact=2.145;
		interval=.813;
		retention=1.222+2.219*c;
		spread*=.542;
	}else if(family==4.){
		impact=3.382;
		interval=.394;
		retention=2.411+2.318*b;
		spread*=.752;
	}else if(family==5.){
		impact=.812;
		interval=.586;
		retention=1.113+1.238*d;
		speed=1.123;
		spread*=.761;
	}else if(family==6.){
		impact=-.31;
		interval=1.286;
		retention=1.257+1.444*b;
		spread*=.227;
	}
	// Each strip samples a different release time along a ballistic streamline.
	float age=v*interval;
	float emitted=t-age;
	float q=clamp(emitted*.25,.0,1.);
	float initial=7.821*q*(1.-q);
	float after=emitted-impact-.148*seed;
	float active=smoothstep(-.161,.146,after)*(1.-smoothstep(.03,retention,after));
	float width=spread*(.347+.653*active)*(1.-.641*v);
	float turbulence=sin(seed*52.815+emitted*8.62+v*1.873);
	float section=width*(.623+.396*turbulence+.175*sin(26.481*emitted+seed*93.161));
	vec3 outwards=normalize(vec3(VERTEX.x,.0,VERTEX.z));
	vec3 across=vec3(outwards.z,.0,-outwards.x);
	vec3 at=VERTEX;
	at+=outwards*age*speed*(.833+.12*turbulence);
	at+=across*((UV.x-.5)*section+.063*age*turbulence);
	at.y+=bell(emitted)+age*(initial*.63-.241-.5*b-4.905*age);
	normal_out=normalize(outwards+vec3(.0,.117,.0));
	local=at;
	VERTEX=local;
	discharge=vec4(active,seed,age,family);
}
void fragment(){
	float u=UV.x-.5;
	float phase=motion.x-discharge.z;
	vec4 a=texture(sea,vec2(discharge.y+.083*u,.835*phase));
	vec4 b=texture(sea,vec2(1.115*discharge.y+.187*u,1.327*phase+.18*a.g));
	float alpha=(1.-smoothstep(.19,.505,abs(u)))*(1.-smoothstep(.211,.997,UV.y));
	float front=smoothstep(1.097,1.393,local.z)*smoothstep(4.074,4.433,motion.x);
	float above=smoothstep(TIDE-.084,TIDE+.114,local.y);
	float gaps=smoothstep(.271,.608,a.b*.484+b.b*.331+b.a*.197+.117*discharge.x-.278*UV.y);
	float pale=clamp(.497*a.r+.42*b.a+.281*gaps+.089*abs(u),.0,1.);
	vec3 colour=mix(vec3(.067,.171,.203),vec3(.654,.797,.83),pale);
	if(OUTPUT_IS_SRGB)colour=.78*pow(colour,vec3(.482));
	vec3 n=normalize(normal_out+vec3(a.g-.5,.347*(b.g-.5),b.r-.5)*1.287);
	NORMAL=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*n);
	ALBEDO=colour;
	EMISSION=colour*(.249+.137*b.a);
	ROUGHNESS=.157;
	SPECULAR=.546;
	ALPHA=alpha*above*(1.-front)*discharge.x*gaps*(.412+.287*pale);
}
