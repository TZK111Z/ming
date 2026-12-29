shader_type spatial;
render_mode unshaded,cull_front,blend_add,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;
uniform highp sampler2D opaque:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D motes:repeat_enable,filter_linear_mipmap;
uniform float span=30.;
uniform float spread=.29;
uniform float seconds=0.;
uniform float output_level=.0;
uniform float mouth=.142;
uniform vec3 colour:source_color=vec3(.736,.874,.987);
varying vec3 shell;
varying vec3 observer;

void vertex(){
	float z=span*(VERTEX.y+.5);
	vec2 uv=vec2(VERTEX.x,VERTEX.z)*(mouth+z*spread);
	shell=vec3(uv,z);
	observer=transpose(mat3(MODELVIEW_MATRIX))*(-MODELVIEW_MATRIX[3].xyz);
	observer.z=-observer.z;
	VERTEX=vec3(uv,-z);
}

void fragment(){
	vec3 line=shell-observer;
	float far_t=length(line);
	vec3 ray=line/max(.00001,far_t);
	float raw=textureLod(opaque,SCREEN_UV,.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw=raw*2.-1.;
	#endif
	vec4 depth=INV_PROJECTION_MATRIX*vec4(2.*SCREEN_UV-1.,raw,1.);
	float surface=length(depth.xyz)/max(.000001,depth.w);
	float dz=abs(ray.z)<.000001?.000001:ray.z;
	vec2 caps=(vec2(.0,span)-observer.z)/dz;
	float enter=max(.0,min(caps.x,caps.y));
	float leave=min(min(far_t,surface),max(caps.x,caps.y));
	// Intersect the actual camera ray with this lamp's expanding aperture.
	float home=mouth+spread*observer.z;
	float change=spread*ray.z;
	float a=dot(ray.xy,ray.xy)-change*change;
	float b=dot(ray.xy,observer.xy)-home*change;
	float c=dot(observer.xy,observer.xy)-home*home;
	float det=b*b-a*c;
	if(a>.00001){
		if(det<.0)discard;
		float d=sqrt(det);
		enter=max(enter,(-b-d)/a);
		leave=min(leave,(-b+d)/a);
	}else if(a<-.00001 && det>=.0){
		float d=sqrt(det);
		if(dz>.0)enter=max(enter,(-b-d)/a);
		else leave=min(leave,(-b+d)/a);
	}
	if(leave<=enter)discard;
	float slice=(leave-enter)/7.;
	float fog=.0;
	for(int i=0;i<7;i++){
		vec3 q=observer+ray*(enter+(float(i)+.5)*slice);
		float radius=mouth+q.z*spread;
		float beam=max(.0,1.-dot(q.xy,q.xy)/max(.00001,radius*radius));
		float intensity=(1.-smoothstep(.227,1.,q.z/span))/(1.+.272*q.z+.024*q.z*q.z);
		float aerosol=textureLod(motes,q.xz*.019+q.y*.022+vec2(-.028,.011)*seconds,1.).r;
		fog+=beam*beam*(.469+.531*beam)*intensity*(.671+.69*aerosol);
	}
	float path=fog*slice*(1.+.418*pow(max(.0,-ray.z),3.))*output_level;
	vec3 cove=colour*path;
	if(OUTPUT_IS_SRGB)cove=.624*pow(max(cove,vec3(.0)),vec3(.687));
	ALBEDO=cove;
	ALPHA=1.;
}
