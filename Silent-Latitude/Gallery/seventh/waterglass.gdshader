shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D brine:repeat_enable,filter_linear_mipmap;
uniform sampler2D salt:repeat_enable,filter_linear_mipmap;
uniform float now=0.;
uniform float dawn=0.;
varying vec3 world;
float h(vec2 v){
	return fract(sin(dot(v,vec2(124.231,77.18)))*43758.1456);
}
float line(float x,float t){
	float f=fwidth(x)*.611+.00008;
	return 1.-smoothstep(t-f,t+f,abs(x));
}
float snow(vec2 at,float t,float speed){
	vec2 q=at+vec2(5.3,.86)*speed*t;
	vec2 cell=floor(q);
	vec2 j=fract(q)-.5;
	float angle=h(cell);
	j-=vec2(sin(angle*36.898),cos(angle*223.71))*.36;
	j.y-=j.x*.176;
	float dist=length(j*vec2(.426,1.671));
	return (1.-smoothstep(.017,.069,dist))*smoothstep(.27,.72,angle);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*(-VIEW));
	vec2 dir=ray.zy/max(.061,ray.x);
	vec2 q=world.zy;
	vec3 rough=texture(brine,q*.34).rgb;
	vec3 micro=texture(salt,q*2.93).rgb;
	vec2 fog=texture(brine,q*.672+rough.rg*.16).rg;
	dir+=.0098*(rough.rg-.5)+.0024*(micro.gb-.5);
	float sky=smoothstep(-.147,.32,dir.y+.07*rough.r);
	vec3 lo=vec3(.369,.736,1.042);
	vec3 hi=vec3(.025,.116,.231);
	vec3 light=mix(lo,hi,sky);
	light=mix(light,vec3(1.936,.845,.392),dawn*(1.-sky)*.916);
	float m1=texture(brine,vec2(dir.x*.214+.11,.261)).r;
	float m2=texture(salt,vec2(dir.x*.133+.41,.619)).r;
	float ridge=.092*m1+.164*m2-.219;
	light=mix(vec3(.136,.263,.343),light,smoothstep(ridge-.013,ridge+.006,dir.y));
	float bar=.0;
	vec2 p=dir+(q-vec2(2.43,1.775))*.0465;
	for(int i=0;i<3;i++){
		vec2 a=p+vec2(-.424+.841*float(i),.039*sin(3.73*float(i)));
		a.x+=.089*sin(float(i)*25.56);
		float peak=.324;
		float width=.011+.012*(1.-a.y/peak);
		float tube=line(abs(a.x)-width,.0026);
		tube=max(tube,line(a.x+width*cos(a.y*83.),.002));
		tube=max(tube,line(a.y-.219,.0032)*step(abs(a.x),.086));
		tube=max(tube,line(a.y-.116,.0041)*step(abs(a.x),.059));
		tube=max(tube,line(a.x,.002)*step(.239,a.y));
		bar=max(bar,tube*step(-.154,a.y)*step(a.y,.324));
		vec2 dot0=a-vec2(0.,.331);
		float flare=exp(-length(dot0)*64.)*smoothstep(.37,.724,sin(2.479*now+float(i)*.84));
		light+=vec3(3.991,.263,.052)*flare;
	}
	float rails=line(p.y+.086,.013)+line(p.y+.016,.005);
	rails+=line(fract((p.x+.46)*3.933)-.5,.027)*step(p.y,-.013);
	light=mix(light,vec3(.016,.061,.094),clamp(max(bar*.936,rails*.899),0.,1.));
	float drift=texture(brine,dir*vec2(.081,.472)+vec2(now*.016,0.)).r;
	light+=vec3(.099,.252,.36)*drift;
	float particle=snow(dir*13.,now,.798)+snow(dir*22.6,now,1.14)+snow(dir*38.6,now,2.24);
	light+=vec3(.215,.532,.712)*particle;
	float edge=1.-smoothstep(.008,.184,min(min(UV.x,1.-UV.x)*.74,min(UV.y,1.-UV.y)));
	float frost=smoothstep(.392,.911,edge*.588+fog.r*.371+micro.r*.324);
	float streak=texture(salt,q*vec2(1.937,.075)).r;
	float wet=texture(brine,q*vec2(4.23,.272)+vec2(0.,-.004*now)).r;
	float run=smoothstep(.624,.787,streak*.69+wet*.418);
	vec3 ice=mix(vec3(.105,.221,.291),vec3(.469,.846,1.124),micro.r*.592+rough.g*.396);
	light=mix(light,ice,clamp(frost+.111*run,0.,1.));
	light*=1.008-.221*run;
	ALBEDO=light*.817;
}
