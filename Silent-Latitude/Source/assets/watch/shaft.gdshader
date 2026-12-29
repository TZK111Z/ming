shader_type spatial;
render_mode blend_add,unshaded,cull_front,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;

uniform highp sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D brine:filter_linear_mipmap,repeat_enable;
uniform vec3 tint=vec3(.672,.846,1.);
uniform vec4 optics=vec4(0.,1.,40.,.108635); // seconds, intensity, axial cutoff, tan(half angle)
uniform float density=1.;
uniform bool guard=true;
varying vec3 shell;
varying vec3 eye;
varying flat float cutoff;
const float COLLAR=.294;

float contact_extent(float axial){
	return min(44.24,axial*1.328);
}

vec3 visible_position(vec2 uv,float depth,mat4 inv){
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc=vec3(uv,depth)*2.-1.;
	#else
	vec3 ndc=vec3(uv*2.-1.,depth);
	#endif
	vec4 where=inv*vec4(ndc,1.);
	return where.xyz/max(.000001,where.w);
}
float separation(vec3 p,mat4 proj,mat4 inv){
	vec4 projected=proj*vec4(p,1.);
	if(projected.w<.04)return 9999.;
	vec2 uv=projected.xy/projected.w*.5+.5;
	if(any(lessThan(uv,vec2(.001))) || any(greaterThan(uv,vec2(.999))))return 9999.;
	float depth=textureLod(depth_map,uv,.0).r;
	return p.z-visible_position(uv,depth,inv).z;
}
float view_stop(vec3 point,vec3 forward,float max_distance,mat4 proj,mat4 inv){
	// Fallback for a visible blocker that the host's axial test has not shortened yet.
	// Reject foreground silhouettes with a discontinuous depth jump, as they do not
	// actually intersect the optical axis. The caller-supplied cutoff remains authoritative.
	float previous=0.;
	float delta=separation(point,proj,inv);
	for(int i=1;i<=12;i++){
		float current=max_distance*float(i)/12.;
		float now=separation(point+forward*current,proj,inv);
		if(now*delta<=.0 && abs(now)<9998. && abs(delta)<9998.){
			float a=previous;
			float b=current;
			float error=0.;
			for(int j=0;j<6;j++){
				float mid=(a+b)*.5;
				error=separation(point+forward*mid,proj,inv);
				if(delta*error<.0)b=mid;
				else a=mid;
			}
			if(abs(error)<.107+.004*current)return (a+b)*.5;
		}
		previous=current;
		delta=now;
	}
	return max_distance;
}
float clear_path(vec3 surface,vec3 lamp,mat4 proj,mat4 inv){
	// A small blocker can miss the axial ray while covering part of the spot.
	// Trace back along this particular return. A discontinuous depth jump
	// alone is insufficient evidence for a shadow (e.g. a nearby guard rail).
	vec3 line=lamp-surface;
	float farthest=min(10.,length(line)*.64);
	vec3 toward=normalize(line);
	float margin=.025+.0015*length(surface);
	float before=.0;
	for(int i=1;i<=10;i++){
		float u=float(i)*.1;
		float along=farthest*u*(.35+.65*u);
		float diff=separation(surface+toward*along,proj,inv);
		if(diff< -margin){
			float a=before;
			float b=along;
			float error=0.;
			for(int j=0;j<5;j++){
				float mid=(a+b)*.5;
				error=separation(surface+toward*mid,proj,inv);
				if(error>.0)a=mid;
				else b=mid;
			}
			float tolerance=.066+margin+.009*along;
			return smoothstep(.73*tolerance,1.37*tolerance,abs(error));
		}
		before=along;
	}
	return 1.;
}
void vertex(){
	// Every vertex shares the same axial depth check. Keep it out of the
	// much larger fragment loop, particularly when the viewer is in the beam.
	cutoff=optics.z;
	#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if(guard && cutoff>2.){
		cutoff=view_stop(MODELVIEW_MATRIX[3].xyz,MODELVIEW_MATRIX[2].xyz,cutoff,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	}
	#endif
	float d=(VERTEX.y+.5)*contact_extent(cutoff);
	shell=vec3(vec2(VERTEX.x,-VERTEX.z)*(COLLAR+optics.w*d),d);
	eye=transpose(mat3(MODELVIEW_MATRIX))*(-MODELVIEW_MATRIX[3].xyz);
	VERTEX=shell;
}
void fragment(){
	float k=optics.w;
	mat4 object_to_eye=VIEW_MATRIX*MODEL_MATRIX;
	float length_limit=cutoff;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// The GL depth buffer can be read only in this stage.
	if(guard && length_limit>2.){
		length_limit=view_stop(object_to_eye[3].xyz,object_to_eye[2].xyz,length_limit,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	}
	#endif
	vec3 axis=shell-eye;
	float back=length(axis);
	vec3 ray=axis/max(.00001,back);
	float opaque_depth=textureLod(depth_map,SCREEN_UV,0.).r;
	vec3 scene=visible_position(SCREEN_UV,opaque_depth,INV_PROJECTION_MATRIX);
	float visible=length(scene);
	float dz=abs(ray.z)<.000001?.000001:ray.z;
	// Extra raster coverage permits an oblique wall to receive a full ellipse at
	// the hit point. The volume integral still stops at the requested axial length.
	vec2 caps=(vec2(.0,contact_extent(length_limit))-eye.z)/dz;
	float t0=max(.0,min(caps.x,caps.y));
	float t1=min(min(back,visible),max(caps.x,caps.y));
	// Intersect the view ray with the lateral surface and both caps. Clipping to the
	// opaque depth before integrating prevents a cone edge leaking through a foreground wall.
	float base=COLLAR+k*eye.z;
	float a=dot(ray.xy,ray.xy)-k*k*ray.z*ray.z;
	float b=dot(eye.xy,ray.xy)-base*k*ray.z;
	float c=dot(eye.xy,eye.xy)-base*base;
	float disc=b*b-a*c;
	if(disc<.0 || t0>=t1)discard;
	if(abs(a)<.000001){
		float root=-c/(2.*b+.0000001);
		if(b>.0)t1=min(t1,root);
		else t0=max(t0,root);
	}else{
		float span=sqrt(max(.0,disc))/abs(a);
		float middle=-b/a;
		if(a>.0){
			t0=max(t0,middle-span);
			t1=min(t1,middle+span);
		}else if(ray.z>.0){
			t0=max(t0,middle+span);
		}else{
			t1=min(t1,middle-span);
		}
	}
	if(t0>=t1)discard;
	vec2 volume_caps=(vec2(.0,length_limit)-eye.z)/dz;
	float v0=max(t0,min(volume_caps.x,volume_caps.y));
	float v1=min(t1,max(volume_caps.x,volume_caps.y));
	vec3 mid=eye+ray*((v0+v1)*.5);
	vec3 pos=(MODEL_MATRIX*vec4(mid,1.)).xyz;
	vec2 drift=optics.x*vec2(.038,-.018);
	vec3 cloud=texture(brine,.064*pos.xz+.093*pos.y+drift).rgb;
	vec3 fleck=texture(brine,.114*pos.xy+.07*pos.z-drift*.861).rgb;
	float flow=.687+.352*cloud.r+.262*fleck.b;
	float integral=.0;
	for(int j=0;j<6;j++){
		float t=mix(v0,v1,(float(j)+.5)/6.);
		vec3 q=eye+ray*t;
		// The short glow around the quartz lens clears the trunnion at 72 degrees.
		float radius=max(.002,q.z*k+.22*exp(-4.*q.z));
		float r2=dot(q.xy,q.xy)/(radius*radius);
		float core=1.-smoothstep(.462,1.,r2);
		float edge=1.-smoothstep(.12,.986,r2);
		float spread=(.72*core+.28*edge)/(1.+.059*max(.0,q.z));
		float cut=1.-smoothstep(length_limit-min(1.14,length_limit*.146),length_limit,q.z);
		integral+=spread*cut;
	}
	float phase=.684+.257*pow(max(.0,-ray.z),3.247)+.076*abs(ray.z);
	float scatter=max(.0,v1-v0)*integral*(.067/6.)*phase*density*flow;
	float fog=.384*(1.-exp(-scatter/.384));
	float distance_fade=exp(-.007*max(.0,t0-7.));
	// Godot fades punctual lights to black at spot_range. Preserve the struck
	// face without extending the light or fog through obstacles.
	vec3 hit=eye+ray*visible;
	vec3 normal=normalize(cross(dFdx(scene),dFdy(scene))+vec3(.0,.0,.00000001));
	normal*=sign(dot(normal,-scene));
	vec3 surface_normal=transpose(mat3(object_to_eye))*normal;
	vec3 gravity_up=transpose(mat3(MODEL_MATRIX))*vec3(.0,1.,.0);
	float elevation=dot(surface_normal,gravity_up);
	float vertical=1.-smoothstep(.042,.119,abs(elevation));
	surface_normal-=vertical*elevation*gravity_up;
	float level=smoothstep(.91,.975,elevation);
	surface_normal=normalize(mix(surface_normal,gravity_up,level));
	float facing=max(.0,-surface_normal.z);
	float radial=length(hit.xy)/max(.001,k*hit.z);
	float footprint=(1.-smoothstep(.501,.997,radial))*sqrt(facing);
	float surface_gap=abs(dot(surface_normal,hit-vec3(.0,.0,length_limit)));
	float tolerance=.034+length_limit*.002+.084*level;
	float same_surface=1.-smoothstep(tolerance,2.2*tolerance,surface_gap);
	float fade=1.-smoothstep(1.108,1.314,hit.z/length_limit);
	float onset=max(39.3,length_limit-.087);
	float reach_edge=max(.0,(hit.z-onset)/(44.2-onset));
	fade*=1.-smoothstep(.12,1.,reach_edge*(reach_edge+.841*radial*radial));
	float near_end=smoothstep(.693,.968,hit.z/optics.z);
	float contact=footprint*same_surface*fade*near_end*(.446+.069*(1.-tint.g));
	if(guard && contact>.0002){
		contact*=clear_path(scene,object_to_eye[3].xyz,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	}
	vec3 energy=tint*((fog+contact)*distance_fade*sqrt(max(.0,optics.y)));
	if(OUTPUT_IS_SRGB)energy=.623*pow(max(vec3(.0),energy),vec3(.681));
	ALBEDO=energy;
	ALPHA=1.;
}

