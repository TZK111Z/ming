shader_type sky;
render_mode use_debanding;

uniform vec3 horizon:source_color=vec3(.38,.41,.42);
uniform vec3 upper:source_color=vec3(.10,.14,.17);
uniform vec3 warm:source_color=vec3(.91,.74,.51);
uniform vec3 cool:source_color=vec3(.57,.87,1.);
uniform float lux=1.;
uniform float windows=1.;

float boxlight(vec3 d,vec3 center,vec2 extent,float feather){
	vec3 front=normalize(center);
	vec3 axis=normalize(cross(front,vec3(.0,1.,.0)));
	vec3 normal=cross(axis,front);
	float t=dot(front,d);
	vec2 dd=abs(vec2(dot(axis,d),dot(normal,d)))/max(.001,t)-extent;
	return (1.-smoothstep(-feather,feather,max(dd.x,dd.y)))*step(.0001,t);
}
vec3 house(vec3 d){
	float cut=atan(d.z,d.x+1.e-8)*3.819718635;
	float bin=floor(cut+.1);
	float pane=abs(fract(cut+.1)-.5);
	float shade=sin(1.792*bin+.722);
	float vertical=exp(-pow(abs(d.y-.014)*4.138,2.));
	float halo=exp(-abs(d.y-.075)*10.);
	float ridge=(1.-smoothstep(.045,.263,pane))*halo;
	float bloom=exp(-13.*abs(d.y+.127));
	float clr=.169+.447*vertical;
	vec3 base=mix(upper*.503,horizon*.397,clr);
	base*=.86+.24*sin(d.z*8.71+d.x*6.91+2.51);
	base*=1.-.837*smoothstep(.083,.74,-d.y);
	float glass=1.-smoothstep(.053,.216,pane);
	float flit=(.006+.004*shade)*glass*halo;
	float dotlight=exp(-dot(vec2(pane*16.,(d.y+.012+shade*.046)*64.),vec2(pane*16.,(d.y+.012+shade*.046)*64.)));
	base+=windows*(mix(cool,warm,step(.46,shade))*(flit+.061*dotlight*step(.686,shade)));
	return base;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float hei=clamp(d.y,.0,1.);
	float lower=1.-smoothstep(-.32,.04,d.y);
	vec3 base=mix(horizon,upper,smoothstep(-.14,.34,hei));
	base=mix(base,upper*.27,lower);
	if (AT_CUBEMAP_PASS){
		vec3 overhead=mix(cool,vec3(1.),.76)*boxlight(d,vec3(.025,1.,-.25),vec2(.42,.71),.035)*2.6;
		vec3 k=warm*boxlight(d,vec3(-.48,.59,-.85),vec2(.57,.315),.036)*3.31;
		k+=cool*boxlight(d,vec3(.93,.235,.55),vec2(.162,.53),.02)*4.3;
		k+=cool*boxlight(d,vec3(-.084,.64,.821),vec2(.835,.063),.025)*4.23;
		k+=warm*boxlight(d,vec3(-.96,.498,.23),vec2(.071,.66),.035)*2.8;
		k+=vec3(.912,.962,1.)*boxlight(d,vec3(.61,.045,-.87),vec2(.083,.526),.028)*1.54;
		k+=vec3(.122,.152,.162)*pow(max(d.y,.0),.67);
		COLOR=base*.883+lux*(k+overhead);
	}else{
		COLOR=house(d);
	}
}
