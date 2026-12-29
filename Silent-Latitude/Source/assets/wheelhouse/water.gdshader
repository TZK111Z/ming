shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec4 rain = vec4(0.); // rain density, time, linked wiper angle, idle
uniform float speed=.0;
varying vec3 local;
void vertex(){local=VERTEX;}
float sat(float x){return clamp(x,.0,1.);}
vec2 hash2(vec2 q){
	vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.xx+p.yz)*p.zy);
}
vec3 drops(vec2 uv,float gate,float elongate){
	vec2 cell=floor(uv);
	vec2 h=hash2(cell);
	vec2 p=fract(uv)-vec2(.238+h.x*.524,.226+h.y*.541);
	p.y*=elongate-.136*h.x;
	float r=.056+.133*h.y;
	float blur=clamp(fwidth(p.x)+fwidth(p.y),.018,.139);
	float mask=1.-smoothstep(r-.53*blur,r+.38*blur,length(p));
	return vec3(p/r,mask*step(gate,h.x));
}
float trail(vec2 uv,float t){
	float col=floor(uv.x);
	float seed=hash2(vec2(col,.192)).x;
	float drift=.08+.11*seed;
	float fall=uv.y+t*drift;
	float cycle=fract(fall+seed*4.188);
	float scatter=.017*sin(29.2*uv.y+seed*3.216)+.028*cos(16.8*uv.y+seed*1.551);
	float span=uv.x-col-.163-.645*seed+scatter;
	float thick=.0093+.027*exp(-cycle*43.);
	float edge=1.-smoothstep(thick*.37,thick*1.56,abs(span));
	float z=exp(-cycle*11.)*(smoothstep(.0,.013,cycle));
	float head=1.-smoothstep(.011,.054,length(vec2(span,cycle*5.63)));
	return (head+z*edge*.59)*step(.374,seed);
}
float box(vec2 p,vec2 h,float b){
	vec2 d=abs(p)-h;
	return 1.-smoothstep(-b,b,max(d.x,d.y));
}
void fragment(){
	float t=rain.y;
	bool forward=local.z<-2.55;
	vec2 uv=vec2(local.x,(local.y-2.17)*1.046);
	if(!forward)uv.x=local.z*.925;
	vec2 a=vec2(abs(local.x)-.507,uv.y);
	float sweep_x=.562*sin(rain.z);
	float wipe=(1.-smoothstep(.311,.371,abs(a.x)))*smoothstep(.115,.248,a.y)*(1.-smoothstep(.916,1.032,a.y));
	wipe*=forward?1.:0.;
	float blade=1.-smoothstep(.023,.121,abs(a.x-sweep_x));
	float sweep_age=mod(t+.386,3.26);
	float arc_time=acos(clamp(a.x/.344,-1.,1.))*.1528;
	float last_wet=mod(sweep_age-arc_time,3.26);
	if(sweep_age>.481)last_wet=min(last_wet,mod(sweep_age-.96+arc_time,3.26));
	float clear=wipe*(.961-.33*smoothstep(.0,2.7,last_wet));
	vec3 frost=texture(grain,uv*vec2(.814,.681)).rgb;
	vec3 thin=texture(grain,uv*vec2(.736,.119)+vec2(.026,t*.003)).rgb;
	vec2 shift=uv+vec2(.041*thin.b,.028*thin.r);
	vec3 large=drops(shift*vec2(22.,17.)+vec2(.0,.317*t),.788-.227*rain.x,.933);
	vec3 small=drops(uv*vec2(55.,45.)+vec2(.117,.619),.753,1.069);
	vec3 near_drop=large.z>small.z?large:small;
	float drop=near_drop.z*(1.-clear)*(1.-.256*blade*wipe);
	float runs=trail(uv*vec2(24.41,1.511),t)*(1.-.813*wipe);
	float mist=smoothstep(.486,.891,frost.r+.131*thin.b)*(1.-.764*wipe);
	float water=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 d=normalize(NORMAL+vec3(near_drop.xy*drop*.764,0.)+vec3((thin.g-.5)*runs*.319,.0,.0));
	vec3 base=mix(vec3(.019,.054,.073),vec3(.231,.349,.397),mist*.492+.569*drop+.482*runs);
	float rim=1.-smoothstep(.0,.044,abs(abs(a.x)-.349));
	float wicking=(1.-smoothstep(.089,.124,abs(a.y-.114)))*wipe;
	float glint=smoothstep(.18,1.,dot(near_drop.xy,vec2(.183,.821)));
	float water_glare=(glint*drop+.039*mist+.319*runs)*.429;
	float icy=1.-smoothstep(.0,.088,min(abs(uv.y-.071),abs(1.12-uv.y)));
	float frostiness=smoothstep(.397,.77,frost.r+.21*thin.g)*(icy+.256*rim+.091*wicking);
	vec3 inv_ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 reflection=local.xy+inv_ray.xy*(.227-local.z)/max(.175,inv_ray.z);
	float line=box(vec2(abs(reflection.x)-.947,reflection.y-3.193),vec2(.074,.061),.091);
	vec3 tint=vec3(.346,.491,.582)*water_glare+vec3(.111,.208,.246)*frostiness*.723;
	tint+=vec3(.413,.267,.149)*line*step(.21,inv_ray.z);
	ALBEDO=base;
	NORMAL=d;
	METALLIC=.121;
	SPECULAR=.25;
	ROUGHNESS=.194+.36*mist;
	EMISSION=tint;
	ALPHA=clamp(.038+.227*water+.241*mist+.48*drop+.367*runs+.169*frostiness+.148*line,.022,.823);
}
