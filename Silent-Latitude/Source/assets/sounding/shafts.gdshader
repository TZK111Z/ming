shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, blend_add, fog_disabled;
uniform sampler2D depth_field:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D aperture:filter_linear_mipmap,repeat_disable;
uniform sampler2D focus:filter_linear_mipmap,repeat_enable;
uniform mat4 basin;
uniform float age;
uniform int samples=11;
uniform float gain=1.;
uniform vec3 port;
uniform vec3 stbd;
uniform vec3 port_dir;
uniform vec3 stbd_dir;
uniform float lamp_power=1.;
uniform float shaft_power=.4;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float flood(vec3 pt,vec3 from,vec3 dir,vec3 eye){
	vec3 off=pt-from;
	float z=dot(off,dir);
	float radius=.055+.397*max(.0,z);
	float rr=dot(off,off)-z*z;
	float slope=clamp(1.-rr/(radius*radius),.0,1.);
	float gated=smoothstep(-.023,.21,z)*(1.-smoothstep(4.,8.31,z));
	float phase=.65+.467*max(.0,-dot(eye,dir));
	return gated*phase*slope*slope/(.83+.232*z*z);
}
void fragment(){
	float z=textureLod(depth_field,SCREEN_UV,0.).x;
	vec3 ndc=vec3(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,z));
	vec4 v=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 end=v.xyz/max(.0001,v.w);
	vec3 ray=normalize(mat3(basin*INV_VIEW_MATRIX)*end);
	vec3 eye=(basin*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 sun=normalize(vec3(-.36,1.,-.467));
	float facing=pow(max(.0,dot(sun,ray)),3.);
	float farp=min(25.,length(end));
	// A fixed pixel phase removes banding without any frame-history dependence.
	float phase=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float step_length=farp/float(samples);
	// Band-limit the moving caustic to the projected length of a step.
	// The pitch map has 768 texels across each 7.19 m repeat.
	float footprint=step_length*length(ray.xz+ray.y*vec2(.36,.467));
	float octave=clamp(log2(.75+13.11*footprint),.79,3.97);
	
	vec2 move=vec2(.032,.018)*age;
	float source=.0;
	for(int i=0;i<16;i++){
		if(i>=samples)break;
		float s=(float(i)+.427+.146*fract(phase+float(i)*.61803399))*step_length;
		vec3 p=eye+ray*s;
		vec2 crossing=p.xz+vec2(-.36,-.467)*(8.-p.y);
		vec3 hole=textureLod(aperture,(crossing+vec2(25.,38.))*.02,.49+.31*octave).rgb;
		vec4 focus_c=textureLod(focus,crossing*.139+move,octave);
		float glint=clamp(focus_c.b*.62+focus_c.a*.38,.0,1.);
		float loose=max(.0,hole.g-.201);
		float creek=hole.r*.69+hole.g*.31;
		float opening=loose*creek;
		float stripe=smoothstep(.0,.458,glint)*(.21+1.57*glint);
		float visible=exp(-.109*s-.087*max(.0,7.94-p.y))*(1.-smoothstep(7.96,8.21,p.y));
		source+=opening*stripe*visible;
	}
	// Integrate the two short working cones separately around the closest pass.
	float hit=clamp(dot(.5*(port+stbd)-eye,ray),.0,farp);
	float front=max(.0,hit-3.42);
	float aft=min(farp,hit+5.54);
	float lamp=.0;
	if(aft>front && length(eye+ray*hit-port)<8.42){
		float stride=(aft-front)*.083333333;
		for(int i=0;i<12;i++){
			float s=front+(float(i)+.391+.218*fract(phase+float(i)*.41421356))*stride;
			vec3 p=eye+ray*s;
			float value=flood(p,port,port_dir,ray)+flood(p,stbd,stbd_dir,ray);
			lamp+=value*stride*exp(-.113*s);
		}
	}
	vec3 day=vec3(.417,.896,.997)*shaft_power*(.021+.067*facing)*source*step_length;
	vec3 beam=vec3(.681,.934,.993)*lamp*lamp_power*.071;
	vec3 flux=(day+beam)*gain;
	if(OUTPUT_IS_SRGB)flux*=2.487;
	ALBEDO=flux;
	ALPHA=1.;
}
