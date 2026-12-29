shader_type spatial;
render_mode blend_add,unshaded,cull_front,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture,filter_nearest,repeat_disable;
uniform float amount=1.;
uniform float reach=2.634;
uniform vec3 tint:source_color=vec3(1.,.894,.671);
uniform vec3 extent=vec3(.864,.864,1.319);
varying vec3 eye;
varying vec3 paper;
void vertex(){
	eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	paper=VERTEX;
}
void fragment(){
	// Intersect the camera ray with a finite cone in lamp space, clipping at
	// opaque scene depth. A hand can cut the column just in front of the visor.
	vec3 ray=normalize(paper-eye);
	vec3 safe=ray+vec3(.0000001);
	vec3 a=(-extent-eye)/safe;
	vec3 b=(extent-eye)/safe;
	vec3 lower=min(a,b);
	vec3 upper=max(a,b);
	float lo=max(.0,max(max(lower.x,lower.y),lower.z));
	float hi=min(min(upper.x,upper.y),upper.z);
	float depth=textureLod(depth_tex,SCREEN_UV,.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth=depth*2.-1.;
	#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float hit=length(view.xyz)/max(view.w,.00001);
	hi=min(hi,hit-.0007);
	if(hi<=lo){discard;}
	// The positive-Z part of the cone is the only physical branch.
	float slope=.31;
	vec3 origin=eye+vec3(.0,.0,extent.z+.031/slope);
	float c2=dot(ray.xy,ray.xy)-slope*slope*ray.z*ray.z;
	float c1=dot(origin.xy,ray.xy)-slope*slope*origin.z*ray.z;
	float c0=dot(origin.xy,origin.xy)-slope*slope*origin.z*origin.z;
	float disc=c1*c1-c2*c0;
	if(disc<.0){discard;}
	float k=sqrt(max(.0,disc));
	if(c2>.00001){
		lo=max(lo,(-c1-k)/c2);
		hi=min(hi,(-c1+k)/c2);
	} else if(c2<-.00001){
		if(ray.z>.0){lo=max(lo,(-c1-k)/c2);}
		else {hi=min(hi,(-c1+k)/c2);}
	}
	if(hi<=lo){discard;}
	float dt=(hi-lo)*.08333333;
	float density=.0;
	for(int i=0;i<12;i++){
		vec3 p=eye+ray*(lo+(float(i)+.5)*dt);
		float z=p.z+extent.z;
		float r=.031+slope*z;
		float d=dot(p.xy,p.xy)/(r*r);
		float core=exp(-8.14*d);
		float edge=1.-smoothstep(.032,.97,d);
		float fall=1./(.183+z*(1.067+.787*z));
		float end=(1.-smoothstep(1.414,2.614,z))*(1.-smoothstep(reach*.711,reach,z));
		density+=end*(.44*core+.569*edge)*fall;
	}
	float scatter=.624+.677*pow(abs(ray.z),3.);
	float value=amount*density*dt*scatter;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// The additive source in the GL render path includes the full colour.
	ALBEDO=tint*clamp(1.38*value,.0,.716);
	ALPHA=1.;
	#else
	ALBEDO=tint;
	ALPHA=clamp(value,.0,.716);
	#endif
}
