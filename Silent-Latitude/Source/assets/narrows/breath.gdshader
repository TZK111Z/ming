shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_lambert;

uniform float event_time=0.;
uniform vec3 release_a;
uniform vec3 release_b;
uniform vec3 outwards=vec3(1.,0.,0.);
uniform vec3 direction=vec3(0.,0.,-1.);
uniform vec3 wind=vec3(2.5,.0,-.3);
uniform vec4 rings[17];
uniform vec2 sea=vec2(.0,.0);
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
varying float alpha;
varying vec2 uv_shift;
varying float vapour;
varying float tint;

void vertex(){
	vec4 p=INSTANCE_CUSTOM;
	float start=.408*(.014+.975*p.x);
	float t=max(.0,event_time-start);
	vapour=step(.478,p.w);
	float side=(p.y>.5)?1.:-1.;
	vec3 anchor=mix(release_a,release_b,start/.408)+side*.033*outwards;
	float strength=.75+.25*sin(3.14159265*p.x);
	float a=6.283185*p.z;
	vec3 ray=vec3(cos(a),0.,sin(a));
	float r=.64+.36*fract(p.w*24.731);
	vec3 point=anchor;
	float radius=.0;
	float fade=.0;
	float spin=.0;
	if(INSTANCE_ID>=384){
		// Small beads sheared off the shoulder. Compute the contact ellipse
		// in the same moving frame as the wake. This is the second part of
		// the existing MultiMesh draw, not a stateful particle simulation.
		vapour=.0;
		start=-.327+2.456*p.x;
		t=max(.0,event_time-start);
		float station=clamp(1.743+2.68*start+3.38*(p.z-.5),.02,7.8);
		float ix=2.*station;
		int j=int(ix);
		vec4 profile=mix(rings[j],rings[j+1],fract(ix));
		vec3 centre=MODEL_MATRIX[3].xyz-direction*profile.w;
		float level=.142*sin(dot(centre.xz,vec2(.832,-.554))*.42+sea.x*1.84);
		level+=.083*sin(dot(centre.xz,vec2(.227,.974))*.804+sea.x*2.62);
		level+=.041*sin(dot(centre.xz,vec2(.960,.28))*1.76+sea.x*3.253);
		level*=sea.y;
		float cut=(level-profile.x)/max(.043,profile.z);
		float split=profile.y*sqrt(max(.001,1.-cut*cut));
		float strength_at_edge=(1.-smoothstep(.67,1.121,abs(cut)))*smoothstep(.08,.316,profile.y);
		float v=1.14+1.024*p.w;
		vec3 away=side*outwards*(.44+1.18*p.z)+direction*(p.y-1.61);
		point=centre+outwards*side*(split+.026)+away*t;
		point.y+=level+.035+t*(v-4.906*t);
		radius=.005+.0112*pow(fract(39.169*p.z),2.);
		fade=.684*strength_at_edge*smoothstep(.0,.036,t)*(1.-smoothstep(.107,.211*v,t));
		vec2 projected=(VIEW_MATRIX*vec4(away+vec3(.0,v-9.81*t,.0),.0)).xy;
		spin=atan(projected.y,projected.x)-1.5708;
	}else if(vapour>.5){
		// The visible jet is condensed breath carried away by the crosswind.
		float age=t/(1.16+.73*r);
		float y=(1.-exp(-3.77*t))*(1.21+.85*p.y)*strength;
		point.y+=y+.12*t;
		point+=ray*(.021+t*.393+.231*t*t)*r;
		point+=outwards*side*.105*y;
		point+=wind*(t-.324*(1.-exp(-3.083*t)))*(.5+.41*p.z);
		point+=direction*(.206*(1.-exp(-3.*t)));
		radius=(.114+.813*(1.-exp(-1.65*t))+.27*t*t)*(.6+.7*p.z);
		fade=.342*smoothstep(.0,.037,t)*(1.-smoothstep(.008,.995,age))*strength*exp(-2.67*t);
		spin=a+t*(p.y-.5);
	}else{
		// The heavier droplets fall back faster than the mist.
		float v=(3.23+2.49*p.y)*strength;
		point.y+=t*(v-4.906*t);
		point+=ray*(.16+.978*r)*t+outwards*side*.114*t;
		point+=wind*.144*t*t;
		point+=direction*.54*t;
		radius=.0031+.0107*pow(fract(p.y*31.7),2.);
		fade=.79*smoothstep(.0,.021,t)*(1.-smoothstep(.14,1.04,t));
		spin=.046+.219*sin(a);
	}
	vec3 camera=(VIEW_MATRIX*vec4(point,1.)).xyz;
	vec2 dx=vec2(cos(spin),sin(spin));
	vec2 dy=vec2(-dx.y,dx.x);
	vec2 size=vec2(1.,mix(1.28+.321*abs(4.9-9.81*t),1.39,vapour));
	camera.xy+=radius*(dx*VERTEX.x*size.x+dy*VERTEX.y*size.y);
	mat4 inv=inverse(MODELVIEW_MATRIX);
	VERTEX=(inv*vec4(camera,1.)).xyz;
	NORMAL=normalize(mat3(inv)*vec3(0.,.57,.828));
	alpha=fade*smoothstep(.19,.93,-camera.z);
	uv_shift=vec2(p.z,p.y)+t*vec2(.064,-.093);
	tint=.63+.33*p.y;
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float d=dot(uv,uv);
	float n=texture(grain,uv*.273+uv_shift).r;
	float b=texture(grain,uv*.614-uv_shift).g;
	float fog=clamp(.52+(n-.5)*1.96+(b-.5)*.77,.0,1.);
	float mask=mix(1.-smoothstep(.014,.85,d),fog*(1.-smoothstep(.0,.965,d)),vapour);
	ALBEDO=vec3(.676,.795,.856)*tint;
	EMISSION=vec3(.278,.329,.37)*(.98-.142*vapour)*tint;
	if(OUTPUT_IS_SRGB){
		ALBEDO=pow(ALBEDO,vec3(.454545));
		EMISSION=pow(EMISSION,vec3(.454545));
	}
	ROUGHNESS=.73;
	SPECULAR=.05;
	ALPHA=alpha*mask;
}
