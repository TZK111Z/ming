shader_type spatial;
// Based on the station ocean. Pilot cinematics add cross-swell and isolated jet wash.
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D current_map:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 ocean_colour : source_color=vec3(.038,.147,.18);
uniform vec3 wave_colour : source_color=vec3(.123,.236,.27);
uniform vec3 cream : source_color=vec3(.75,.84,.89);
uniform float strength:hint_range(.01,3.0)=.89;
uniform float swell_height=1.;
uniform float shift=0.0;
uniform float water_seconds=-1.;
uniform vec4 hull=vec4(9000.,9000.,1.,0.);
uniform float throttle=0.;
uniform float wave_speed=1.;
uniform float scope=320.;
uniform sampler2D banks:repeat_disable,filter_linear;
uniform vec2 survey=vec2(146.,4096.);
uniform vec4 ice_x=vec4(9000.);
uniform vec4 ice_z=vec4(9000.);
uniform vec4 radii=vec4(.0);
varying vec3 world_point;
varying vec3 raw_normal;
varying float height;
varying float energy;

vec3 wave(vec2 pos,vec2 d,float freq,float amp,float speed,float t,inout vec3 dx,inout vec3 dz){
	float angle=dot(d,pos)*freq+t*speed;
	float length_scale=length(pos-hull.xy)*freq;
	amp*=1.-smoothstep(19.,62.,length_scale);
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
	VERTEX.xz=(grid*.036+grid*grid*grid*.964)*scope;
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float tm=(water_seconds<0.?TIME:water_seconds)*wave_speed+shift;
	vec3 dx=vec3(1.,0.,0.), dz=vec3(0.,0.,1.);
	vec3 disp=wave(p,vec2(.832,-.554),.42,.142*strength,1.84,tm,dx,dz);
	disp+=wave(p,vec2(.227,.974),.804,.083*strength,2.62,tm,dx,dz);
	disp+=wave(p,vec2(.960,.28),1.76,.041*strength,3.253,tm,dx,dz);
	disp+=wave(p,vec2(.608,.794),2.54,.029*strength,4.68,tm,dx,dz);
	disp+=wave(p,vec2(-.823,.568),4.07,.017*strength,6.052,tm,dx,dz);
	disp+=wave(p,vec2(.557,-.831),5.95,.012*strength,7.554,tm,dx,dz);
	disp+=wave(p,vec2(.314,-.949),.145,.207*swell_height,.984,tm,dx,dz);
	disp+=wave(p,vec2(.944,.33),.236,.124*swell_height,1.391,tm,dx,dz);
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
vec3 normals_at(vec2 p,float t,float dist) {
	// Integrate short waves per fragment beyond the tessellated hull patch.
	// Avoid a radial interference pattern from the expanding, moving grid.
	vec4 phase=p.x*vec4(.34944,.182508,1.6896,1.54432)
	          +p.y*vec4(-.23268,.783096,.4928,2.01676)
	          +t*vec4(1.84,2.62,3.253,4.68);
	vec4 arc=cos(phase)*vec4(.05964,.066732,.07216,.07366)*strength;
	arc.zw*=1.-smoothstep(46.,155.,dist);
	vec2 grad=vec2(dot(arc,vec4(.832,.227,.96,.608)),dot(arc,vec4(-.554,.974,.28,.794)));
	vec2 secondary=cos(vec2(dot(p,vec2(.314,-.949))*.145+t*.984,dot(p,vec2(.944,.33))*.236+t*1.391));
	grad+=(secondary.x*vec2(.314,-.949)*.030015+secondary.y*vec2(.944,.33)*.029264)*swell_height;
	return normalize(vec3(-grad.x,1.,-grad.y));
}

float undercut(vec2 p) {
	vec2 walls=texture(banks,vec2(.5,(survey.x-p.y)/survey.y)).rg;
	float dry=min(p.x-walls.x,walls.y-p.x);
	vec4 x=vec4(p.x)-ice_x;
	vec4 z=vec4(p.y)-ice_z;
	vec4 gap=sqrt(x*x+z*z)-radii;
	float nearest=min(min(gap.x,gap.y),min(gap.z,gap.w));
	return min(dry,nearest);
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
	float near_ripple=1.-smoothstep(44.,176.,distance_to_camera);
	vec2 micro=vec2(0.);
	vec2 tangent=mat2(vec2(.848,.53),vec2(-.53,.848))*p;
	vec2 uv1=tangent*vec2(.14,.217)+vec2(.006,-.032)*time;
	vec2 uv2=p*vec2(.273,.071)+vec2(-.018,.043)*time;
	float wind_a=texture(current_map,uv1).r;
	float wind_b=texture(current_map,uv2).r;
	micro.x=texture(current_map,uv1+vec2(.007,.002)).r+texture(current_map,uv2+vec2(.009,.0)).r-wind_a-wind_b;
	micro.y=texture(current_map,uv1+vec2(.003,.008)).r+texture(current_map,uv2+vec2(.0,.004)).r-wind_a-wind_b;
	vec3 explicit_normal=normals_at(p,time,distance_to_camera);
	vec3 matched=mix(raw_normal,explicit_normal,smoothstep(7.,41.,distance_to_camera));
	vec3 n=normalize(matched-vec3(gradient.x,.0,gradient.y)*.064*strength-vec3(micro.x,.0,micro.y)*(.232+.19*near_ripple));
	vec3 v=(VIEW_MATRIX*vec4(n,0.)).xyz;
	NORMAL=FRONT_FACING?normalize(v):-normalize(v);
	float edge=pow(1.-clamp(dot(ray,n),.0,1.),3.52);
	float bubble=smoothstep(.742,.951,w+energy*.68+height*.243);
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
	float part=abs(uv.x)-2.21-max(.0,uv.y+2.16)*(.14+.036*sin(time*.81+uv.y));
	float spray=throttle*(1.-smoothstep(.12,2.47,abs(part)))*smoothstep(-4.7,-1.2,uv.y);
	spray*=smoothstep(.19,.88,w+energy*.73)*(1.-smoothstep(2.3,24.8,uv.y));
	float jets=smoothstep(4.6,7.4,uv.y)*(1.-smoothstep(12.,52.,uv.y));
	jets*=1.-smoothstep(.33,2.9+stream*.052,abs(abs(uv.x)-.94));
	jets*=smoothstep(.141,.66,w)*(1.-smoothstep(.28,.86,energy));
	float disruption=1.-smoothstep(11.,53.,uv.y);
	float white=clamp(froth+spray+.901*washout+jets*.763*throttle,0.,1.);
	white*=.69+.41*smoothstep(.33,.664,wind_a*.643+wind_b*.482);
	salt=max(salt,white*disruption);
	vec3 shallow=mix(ocean_colour,wave_colour,clamp(.37+height*.8+w*.425,.0,1.));
	vec3 scatter=mix(shallow,vec3(.088,.175,.203),smoothstep(.0,.24,height)*.41);
	float film=undercut(p);
	float close_ice=1.-smoothstep(.45,6.21,film);
	float crush=1.-smoothstep(.011,.93+max(.0,height)*2.91,abs(film+.21-.64*(wind_a-.5)));
	float scum=crush*smoothstep(.29,.749,w+.26*wind_b+.32*height);
	salt=max(salt,scum*.914);
	scatter=mix(scatter,vec3(.041,.18,.213),close_ice*.54);
	ALBEDO=mix(scatter,cream,salt*.84);
	ROUGHNESS=clamp(.106+.083*(w-.5)+salt*.58+smoothstep(70.,200.,distance_to_camera)*.16,.074,.87);
	METALLIC=.097+edge*.28;
	SPECULAR=.72;
	EMISSION=vec3(.012,.029,.037)*(.46+w)*(.19+edge*1.52)+cream*salt*.066;
}
