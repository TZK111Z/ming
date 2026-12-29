shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D current_map:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 ocean_colour : source_color=vec3(.038,.147,.18);
uniform vec3 wave_colour : source_color=vec3(.123,.236,.27);
uniform vec3 cream : source_color=vec3(.75,.84,.89);
uniform float strength:hint_range(.01,3.0)=.89;
uniform float shift=0.0;
uniform float water_seconds=-1.;
uniform vec4 hull=vec4(9000.,9000.,1.,0.);
uniform float throttle=0.;
uniform vec4 sling=vec4(0.);
uniform float wave_speed=1.;
uniform float scope=320.;
varying vec3 world_point;
varying vec3 raw_normal;
varying float height;
varying float energy;

vec3 wave(vec2 pos,vec2 d,float freq,float amp,float speed,float t,inout vec3 dx,inout vec3 dz){
	float angle=dot(d,pos)*freq+t*speed;
	float s=sin(angle);
	float c=cos(angle);
	float a=amp*freq;
	vec3 delta=vec3(-d.x*.65*s,c,-d.y*.65*s)*a;
	dx+=delta*d.x;
	dz+=delta*d.y;
	return vec3(d.x*.65*c,s,d.y*.65*c)*amp;
}

void vertex(){
	// Dense in the foreground, coarse along the distant horizon.
	vec2 grid=VERTEX.xz*2.;
	VERTEX.xz=(grid*.071+grid*grid*grid*.929)*scope;
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float tm=(water_seconds<0.?TIME:water_seconds)*wave_speed+shift;
	vec3 dx=vec3(1.,0.,0.), dz=vec3(0.,0.,1.);
	vec3 disp=wave(p,vec2(.832,-.554),.42,.142*strength,1.84,tm,dx,dz);
	disp+=wave(p,vec2(.227,.974),.804,.083*strength,2.62,tm,dx,dz);
	disp+=wave(p,vec2(.960,.28),1.76,.041*strength,3.253,tm,dx,dz);
	disp+=wave(p,vec2(.608,.794),2.54,.029*strength,4.68,tm,dx,dz);
	disp+=wave(p,vec2(-.823,.568),4.07,.017*strength,6.052,tm,dx,dz);
	disp+=wave(p,vec2(.557,-.831),5.95,.012*strength,7.554,tm,dx,dz);
	VERTEX+=disp;
	raw_normal=normalize(cross(dz,dx));
	NORMAL=raw_normal;
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height=disp.y;
	energy=max(0.,1.-dx.x*dz.z);
}
float wash(vec2 p,float t){
	vec2 s=p*.14;
	float a=texture(current_map,s*vec2(.417,1.29)+vec2(.0,-.057)*t).r;
	float b=texture(current_map,mat2(vec2(.64,.768),vec2(-.768,.64))*s*.452+vec2(.029,.021)*t).r;
	float c=texture(current_map,s*vec2(1.472,1.67)+vec2(-.043,-.092)*t).g;
	return a*.55+b*.41+c*.134;
}
void fragment(){
	vec2 p=world_point.xz;
	float time=(water_seconds<0.?TIME:water_seconds)*wave_speed+shift;
	vec3 ray=normalize(CAMERA_POSITION_WORLD-world_point);
	float distance_to_camera=length(world_point-CAMERA_POSITION_WORLD);
	float k=mix(.019,.166,smoothstep(8.,129.,distance_to_camera));
	float w=wash(p,time);
	float x=wash(p+vec2(k,0.),time);
	float z=wash(p+vec2(0.,k),time);
	vec2 gradient=vec2(x-w,z-w)*(1./k);
	vec3 n=normalize(raw_normal-vec3(gradient.x,.0,gradient.y)*.049*strength);
	vec3 v=(VIEW_MATRIX*vec4(n,0.)).xyz;
	NORMAL=FRONT_FACING?normalize(v):-normalize(v);
	float edge=pow(1.-clamp(dot(ray,n),.0,1.),3.52);
	float bubble=smoothstep(.735,.95,w+energy*.68+height*.237);
	float salt=bubble*(1.-smoothstep(82.,198.,distance_to_camera));
	vec2 d=p-hull.xy;
	vec2 uv=vec2(d.x*hull.z-d.y*hull.w,d.x*hull.w+d.y*hull.z);
	vec2 hull_dist=uv/vec2(2.32,7.04);
	float surface_distance=pow(pow(abs(hull_dist.x),3.12)+pow(abs(hull_dist.y),3.12),1./3.12);
	float turbulence=abs(surface_distance-.945+sin(time*3.13+uv.y*2.97)*.019);
	float froth=(1.-smoothstep(.05,.29,turbulence))*smoothstep(.42,.817,w+height*.86+energy*.52);
	float stream=max(0.,uv.y-5.72);
	float wake_edge=abs(abs(uv.x)-1.812-stream*(.169+.078*w));
	float wake=throttle*(1.-smoothstep(6.,27.,uv.y))*smoothstep(3.,7.41,uv.y);
	float washout=wake*max(1.-smoothstep(.17,1.81,wake_edge),.41*(1.-smoothstep(.27,3.58,abs(uv.x))));
	washout*=smoothstep(.279,.766,w+energy+.16*height);
	salt=max(salt,clamp(froth+.961*washout,0.,1.));
	if(sling.w>.5){
		vec2 keel=p-sling.xy;
		float seconds=sling.z;
		float radius=length(keel*vec2(.89,1.19));
		float scour=(w-.44)*.673+energy*.931;
		float crest=abs(radius-(.534+seconds*1.614)-scour);
		float frosted=1.-smoothstep(.016,.531+.077*seconds,crest);
		float second=1.-smoothstep(.0,.453,abs(radius-(.16+seconds*1.017)-scour));
		float waterline=1.-smoothstep(.658,1.618+(1.-smoothstep(1.5,5.07,seconds)),radius-scour);
		float suds=(frosted*.776+.627*second+waterline*1.273)*smoothstep(.328,.721,w+.083+height*.246);
		salt=max(salt,clamp(suds*smoothstep(.0,.177,seconds)*(1.-smoothstep(.872,7.43,seconds)),.0,1.));
	}
	vec3 shallow=mix(ocean_colour,wave_colour,clamp(.37+height*.8+w*.425,.0,1.));
	vec3 scatter=mix(shallow,vec3(.088,.175,.203),smoothstep(.0,.24,height)*.41);
	ALBEDO=mix(scatter,cream,salt*.67);
	ROUGHNESS=clamp(.106+.083*(w-.5)+salt*.58+smoothstep(70.,200.,distance_to_camera)*.16,.074,.87);
	METALLIC=.125+edge*.27;
	SPECULAR=.72;
	EMISSION=vec3(.012,.029,.037)*(.46+w)*(.15+edge*1.9);
}
