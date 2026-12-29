shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D current_map:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D shore:repeat_disable,filter_linear;
uniform sampler2D film:repeat_enable,filter_linear_mipmap;
uniform float strength=.917;
uniform float shift=7.824;
uniform float water_seconds=0.;
uniform vec2 centre=vec2(.0);
uniform float scope=342.;
uniform vec4 hull=vec4(9000.,9000.,1.,0.);
uniform float throttle=.0;
uniform vec4 break_face=vec4(-47.,1.,1.,0.);
uniform vec4 ice_line=vec4(.0);
uniform vec4 gauge=vec4(.0); // float east/south and striking ice east/south
uniform float harbour=.0;
uniform float beacon=.0;
uniform float quality=2.;
varying vec3 coord;
varying vec3 crest;
varying vec3 observer;
varying vec3 bath;
varying float energy;
varying vec2 tide_slope;

vec3 wave(vec2 p,vec2 u,float freq,float amp,float rate,float t,inout vec3 dx,inout vec3 dz){
	float a=dot(u,p)*freq+t*rate;
	float s=sin(a),c=cos(a);
	vec3 n=amp*freq*vec3(-u.x*.65*s,c,-u.y*.65*s);
	dx+=n*u.x;
	dz+=n*u.y;
	return amp*vec3(.65*u.x*c,s,.65*u.y*c);
}
float ellipse(vec2 p,vec2 radii){
	vec2 q=abs(p)/radii;
	return pow(pow(q.x,3.061)+pow(q.y,3.061),1./3.061);
}
float gauss(float w,float d){return exp(-d*d*w);}
float large_wave(float r,float tm,out float slope){
	float a=2.788*smoothstep(-.17,.191,tm)/(1.+.038*r);
	float u=r-4.384-9.67*tm;
	float v=r-2.19-7.51*tm;
	float j=r+4.496-5.87*tm;
	float k=r-1.522-8.12*(tm-2.43);
	float f=gauss(.076,u),g=-.608*gauss(.038,v),h=.369*gauss(.064,j);
	float b=.237*gauss(.077,k)*smoothstep(1.98,2.97,tm);
	float y=a*(f+g+h+b);
	slope=-a*(.152*u*f+.076*v*g+.128*j*h+.154*k*b)-y*.038/(1.+.038*r);
	return y;
}
void vertex(){
	vec2 g=VERTEX.xz*2.;
	VERTEX.xz=g*(.189+.811*g*g*g*g)*scope;
	vec2 p=VERTEX.xz+centre;
	observer=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)+vec3(centre.x,.0,centre.y);
	float t=water_seconds+shift;
	vec3 dx=vec3(1.,0.,0.),dz=vec3(.0,.0,1.);
	vec3 change=wave(p,vec2(.832,-.554),.42,.142*strength,1.84,t,dx,dz);
	change+=wave(p,vec2(.227,.974),.804,.083*strength,2.62,t,dx,dz);
	change+=wave(p,vec2(.960,.28),1.76,.041*strength,3.253,t,dx,dz);
	change+=wave(p,vec2(.608,.794),2.54,.029*strength,4.68,t,dx,dz);
	change+=wave(p,vec2(-.823,.568),4.07,.017*strength,6.052,t,dx,dz);
	change+=wave(p,vec2(.557,-.831),5.95,.012*strength,7.554,t,dx,dz);
	vec2 span=p-vec2(-29.28,-5.74);
	vec2 across=max(abs(span)-vec2(10.5,5.16),vec2(.0));
	float r=length(across);
	vec2 outward=sign(span)*across/max(.0001,r);
	float slope=.0;
	float pulse=.0;
	if(harbour<.5 && water_seconds>11.83){
		pulse=large_wave(r,water_seconds-12.,slope);
		change.y+=pulse;
		change.xz+=outward*slope*.371;
		dx.y+=slope*outward.x;
		dz.y+=slope*outward.y;
	}
	VERTEX+=change;
	coord=VERTEX+vec3(centre.x,.0,centre.y);
	crest=normalize(cross(dz,dx));
	NORMAL=crest;
	bath=vec3(r,slope,pulse);
	tide_slope=slope*outward;
	energy=max(.0,1.-dx.x*dz.z);
}
vec2 gradient(vec2 p,vec2 direction,float freq,float amount,float angular,float t){
	return direction*(amount*freq)*cos(dot(p,direction)*freq+t*angular);
}
float capillary(vec2 p,float t){
	float a=texture(current_map,p*vec2(.052,.153)+t*vec2(.004,-.045)).r;
	float b=texture(current_map,mat2(vec2(.59,.807),vec2(-.807,.59))*p*.089+vec2(.032,.021)*t).r;
	float c=texture(current_map,p*vec2(.194,.272)+t*vec2(-.041,-.067)).g;
	return a*.573+b*.347+c*.17;
}
float stripes(float delta,float spread,float w){
	return 1.-smoothstep(spread*.176,spread,abs(delta)+(w-.51)*spread*.787);
}
float strip_glow(vec2 p,vec2 lamp,vec2 eye,float width,float warble){
	vec2 f=normalize(eye-lamp);
	vec2 q=p-lamp;
	float s=dot(f,q);
	float w=dot(vec2(-f.y,f.x),q);
	float size=width+.063*max(.0,s);
	return exp(-abs(w)*2.23/size)*smoothstep(-1.53,.61,s)*exp(-.081*max(.0,s))*smoothstep(.19,.666,warble);
}
vec3 signal(vec2 p,vec2 rod,vec2 eye,float w,float salt,bool green){
	float phase=water_seconds+(green?1.512:.0)+rod.y*.031;
	float power=.396+.85*pow(.5+.5*cos(phase*3.772),3.17);
	float flame=strip_glow(p,rod,eye,.587,w+.288*(salt-.35));
	float radius=distance(p,rod);
	vec3 colour=green?vec3(.073,1.,.483):vec3(1.,.073,.024);
	return colour*power*(.227*flame+.059*exp(-1.541*radius));
}
void fragment(){
	vec2 p=coord.xz;
	float t=water_seconds;
	vec3 look=normalize(observer-coord);
	float distance_m=distance(observer,coord);
	float k=mix(.027,.168,smoothstep(5.,104.,distance_m));
	float w=capillary(p,t);
	float x=capillary(p+vec2(k,.0),t);
	float z=capillary(p+vec2(.0,k),t);
	vec2 slope=vec2(x-w,z-w)/k;
	float fine=texture(current_map,p*.397+t*vec2(-.037,.018)).r;
	float rough=texture(current_map,p*.043+vec2(.018,.011)*t).g;
	float tide=texture(current_map,p*.017-t*.007).r;
	float tm=t+shift;
	vec2 ripple=gradient(p,vec2(.832,-.554),.42,.142,1.84,tm);
	ripple+=gradient(p,vec2(.227,.974),.804,.083,2.62,tm);
	ripple+=gradient(p,vec2(.96,.28),1.76,.041,3.253,tm);
	ripple+=gradient(p,vec2(.608,.794),2.54,.029,4.68,tm);
	if(quality>.5){
		ripple+=gradient(p,vec2(-.823,.568),4.07,.017,6.052,tm);
		ripple+=gradient(p,vec2(.557,-.831),5.95,.012,7.554,tm);
	}
	ripple=ripple*strength+tide_slope+slope*(.065+.048*rough);
	vec3 n=normalize(mix(vec3(-ripple.x,1.,-ripple.y),crest,.241));
	NORMAL=normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*n);
	float edge=pow(1.-clamp(dot(n,look),.0,1.),4.327);
	float peak=smoothstep(.739,.966,w+.728*energy+coord.y*.123);
	float salt=peak*(1.-smoothstep(64.,133.,distance_m));
	float mix_wave=.0;
	float shine=clamp(.427+.617*(w-.53)+.083*coord.y+.2*energy,.0,1.);
	float chill=.0;
	float mirror=1.;
	vec3 reflected=vec3(.0);
	float filament=clamp(.45*w+.29*fine+.43*rough,.0,1.);
	vec2 scud=vec2(tide-.5,rough-.5);
	vec2 trail=vec2(-.033,.021);
	vec2 jet=p*.138+scud*.062+t*trail;
	vec3 lace=texture(film,jet).rgb;
	vec3 foam=texture(film,p*vec2(.458,.527)+scud*.157-t*trail*2.152).rgb;
	float pearls=.533*lace.b+.467*foam.b;
	float lattice=clamp(.57*lace.g+.357*foam.g+.28*pearls,.0,1.);
	float grains=clamp(.391*lace.r+.184*foam.r+.467*pearls+.318*lattice,.0,1.);
	float lift=(grains-.493)*.672+(rough-.501)*.438;
	vec3 depths=textureLod(shore,vec2((p.y+188.)/264.,.125),.0).rgb;
	float left_coast=p.x+35.+68.*(harbour<.5?depths.b:depths.r);
	float right_coast=27.+68.*depths.g-p.x;
	float inlet=min(left_coast,right_coast);
	float valid=smoothstep(-188.,-174.,p.y)*(1.-smoothstep(64.,76.,p.y));
	float coast=exp(-.134*max(.0,inlet+2.*(rough-.471)))*valid;
	float landfall=(1.-smoothstep(-.15,1.557,inlet+lift+1.27*(tide-.5)))*valid;
	float tidal=clamp(.97*landfall+.384*coast,.0,1.);
	salt=max(salt,tidal*smoothstep(.287,.774,grains+lift*.53));
	mirror*=1.-.687*coast;
	
	if(harbour<.5){
		float time=t-12.;
		float river=bath.x-4.384-9.67*time;
		float churn=smoothstep(-.186,.41,time)*(1.-smoothstep(5.1,12.6,time));
		float tearing=smoothstep(.0,1.42,time);
		float drift=1.923*(rough-.47)+2.36*(tide-.49);
		vec2 agitation=texture(current_map,p*.026+scud*.056-t*.004).rg-.469;
		agitation.y=texture(current_map,p.yx*.029-scud*.039+t*.005).r-.47;
		vec2 pool=abs(p-vec2(-29.28,-5.74)+9.92*agitation+scud*3.12)-vec2(9.35,4.316);
		float pool_r=length(max(pool,vec2(.0)));
		float plume=1.-smoothstep(3.31,10.21,pool_r-1.993*drift);
		float fingers=texture(film,p*.041+vec2(.022,.008)*t+scud*.051).r;
		float foam_line=stripes(river+drift,2.966,filament)*smoothstep(.0,.523,time)/(1.+.024*bath.x);
		float cresting=smoothstep(.613,1.582,bath.z)*smoothstep(-1.811,.165,river+lift*1.49);
		float swell=clamp(foam_line*1.047+.481*max(.0,bath.z)*energy+.874*abs(bath.y),.0,1.);
		salt=max(salt,(.325+.81*grains)*cresting);
		float underwater=churn*plume;
		reflected+=vec3(.026,.048,.071)*cresting*(.381+lattice);
		float swash=underwater*(.276+.473*filament+.328*fingers+.352*lace.g+.349*tearing*grains);
		salt=max(salt,smoothstep(.467,.893,.53*filament+.492*grains+swash*.34+.379*swell+lift*.29)*clamp(swash+.793*swell,.0,1.));
		chill=clamp(.833*swash+.5*swell,.0,1.);
		mix_wave=clamp(swell*1.37,.0,1.);
		vec2 r=p-vec2(break_face.x,-5.74);
		float dry=break_face.z*r.x+break_face.w*break_face.y;
		float high=break_face.w*r.x-break_face.z*break_face.y;
		float border=max(max(abs(dry-1.967)-4.34,abs(high-15.52)-15.56),abs(r.y)-10.24);
		float rim=stripes(border+drift*.47,1.02,rough);
		float fjord=smoothstep(-1.23,.48,r.x)*(1.-smoothstep(-.461,4.85,r.x))*stripes(r.y,17.63,rough);
		salt=max(salt,rim*smoothstep(.419,.813,filament)*.89);
		mirror*=1.-.63*fjord;
		float jaw=abs(p.y+42.6);
		float west_x=p.x-ice_line.x;
		float tide_y=coord.y-1.164-.056*sin(t*.719)-.028*sin(t*1.627);
		float east_x=cos(ice_line.z)*(p.x-ice_line.y)-sin(ice_line.z)*(tide_y-ice_line.w);
		float east_y=sin(ice_line.z)*(p.x-ice_line.y)+cos(ice_line.z)*(tide_y-ice_line.w);
		vec2 w_shape=textureLod(shore,vec2((west_x+35.)/35.05,.375),.0).rg;
		vec2 e_shape=textureLod(shore,vec2((east_x+.05)/22.05,.625),.0).rg;
		float front=step(-42.6,p.y);
		float z_w=8.+8.*mix(w_shape.g,w_shape.r,front);
		float z_e=8.+8.*mix(e_shape.g,e_shape.r,front);
		float edge_w=clamp(sqrt(max(.0,-tide_y-.316))*.74-.23,.0,2.13);
		float west=max(max(west_x+edge_w,-32.57-west_x),jaw-z_w);
		float east=max(max(-east_x,max(east_x-19.34,-.916*east_x-east_y)),jaw-z_e);
		float lip=exp(-.297*max(.0,min(west,east)));
		mirror*=1.-.463*lip;
		float shear=max(stripes(west+drift*.288,.831,w),stripes(east+drift*.27,1.373,w));
		float frothy=exp(-.137*abs(p.x-.51)-.064*abs(jaw-12.45))*smoothstep(3.88,5.973,t)*(1.-smoothstep(8.,13.,t));
		salt=max(salt,clamp(.864*shear+.963*frothy,.0,1.)*smoothstep(.313,.719,filament+lift*.47));
		float float_r=length(p-gauge.xy);
		float float_ice=ellipse(p-gauge.zw,vec2(1.,.644));
		float slap=t-16.833333;
		float collision=smoothstep(-.12,.132,slap)*(1.-smoothstep(.383,2.267,slap));
		float collar=max(stripes(float_r-.714,.487,filament),stripes(float_ice-1.,.625,fine));
		float spin=stripes(length(p-gauge.xy+vec2(.73,.0))-.258-1.472*slap,.787,w);
		float froth=collar+collision*(.85*spin+exp(-.817*float_r));
		mirror*=.47+.53*smoothstep(.54,1.442,float_r);
		salt=max(salt,min(1.,froth)*smoothstep(.292,.714,.627*filament+.447*grains+lift*.41));
		float glow=strip_glow(p,gauge.xy,observer.xz,.534,w);
		reflected+=vec3(1.,.391,.064)*glow*beacon*(.212+.77*smoothstep(.382,.621,fine));
		if(p.y< -16. && p.x>4.){
			reflected+=signal(p,vec2(22.1,-57.71),observer.xz,w,grains,false);
			reflected+=signal(p,vec2(37.24,-58.03),observer.xz,w,grains,true);
			reflected+=signal(p,vec2(19.39,-96.3),observer.xz,w,grains,false);
			reflected+=signal(p,vec2(38.47,-96.62),observer.xz,w,grains,true);
			if(quality>1.5){
				reflected+=signal(p,vec2(7.6,-149.44),observer.xz,w,grains,false);
				reflected+=signal(p,vec2(34.72,-149.76),observer.xz,w,grains,true);
			}
		}
	}else{
		vec2 d=p-hull.xy;
		vec2 h=vec2(d.x*hull.z-d.y*hull.w,d.x*hull.w+d.y*hull.z);
		float beam_width=mix(1.948,1.328,smoothstep(2.69,5.28,-h.y));
		float path=ellipse(h,vec2(beam_width,6.273));
		float spin=stripes(path-.973,.193,w);
		float stream=smoothstep(4.3,6.919,h.y)*(1.-smoothstep(7.55,17.71,h.y))*stripes(abs(h.x)-.981,.879+h.y*.116,w);
		float idle=clamp(6.726*throttle,.0,1.);
		float propagation=max(.0,t-26.771);
		float propeller=texture(film,vec2(h.x*.36,h.y*.117-t*.465)+scud*.124).g;
		stream*=(1.-smoothstep(6.657+2.083*propagation,8.457+2.086*propagation,h.y));
		float wash=max(spin*(.847+.437*lattice),1.047*stream*idle*(.631+.873*propeller));
		salt=max(salt,wash*smoothstep(.317,.618,filament+lift*.346));
		mirror*=.5+.5*smoothstep(1.,2.23,path);
		float pier=stripes(p.x+7.02,.738,w)*(1.-smoothstep(23.7,25.6,abs(p.y)));
		salt=max(salt,pier*smoothstep(.393,.814,filament)*.721);
		chill=max(stream*idle,wash*.381);
		float gleam=.35+.773*smoothstep(.4,.661,fine);
		reflected+=vec3(.927,.351,.072)*strip_glow(p,vec2(-9.,-3.11),observer.xz,1.718,w)*gleam*.361;
		reflected+=vec3(.761,.238,.079)*strip_glow(p,vec2(-7.,14.),observer.xz,1.316,w)*gleam*.19;
		reflected+=vec3(.633,.884,1.)*strip_glow(p,hull.xy-vec2(.0,3.19),observer.xz,1.334,w)*gleam*.157;
		reflected+=signal(p,vec2(-9.476,-102.3),observer.xz,w,grains,false);
		reflected+=signal(p,vec2(14.63,-102.16),observer.xz,w,grains,true);
	}
	salt=clamp(salt*(.567+.68*grains+.284*lattice),.0,1.);
	vec3 a=vec3(.006,.038,.071);
	vec3 b=vec3(.037,.123,.177);
	vec3 water=mix(a,b,shine)*mirror;
	water+=vec3(.053,.212,.245)*chill+vec3(.026,.058,.066)*mix_wave;
	water+=coast*vec3(.009,.063,.086)*(.24+rough);
	vec3 cream=vec3(.614,.808,.894)*(.323+.397*fine+.213*rough+.447*pearls+.277*lattice);
	vec3 albedo=mix(water,cream,salt*.974);
	vec3 reflection=reflect(-look,n);
	float shine_track=pow(max(.0,dot(reflection,normalize(vec3(.421,.307,-.851)))),94.);
	vec3 light=vec3(.005,.012,.028)*(.19+.784*edge)*mirror;
	light+=reflected+shine_track*vec3(.079,.157,.261)*(1.-salt)+salt*vec3(.028,.046,.061);
	if(OUTPUT_IS_SRGB){
		albedo=.821*pow(max(vec3(.0),albedo),vec3(.612));
		light=.652*pow(max(vec3(.0),light),vec3(.749));
	}
	ALBEDO=albedo;
	ROUGHNESS=clamp(.214+(w-.512)*.22+.581*salt+.142*smoothstep(54.,152.,distance_m)+.102*coast,.122,.821);
	SPECULAR=.526;
	METALLIC=.091+.113*edge;
	EMISSION=light;
}
