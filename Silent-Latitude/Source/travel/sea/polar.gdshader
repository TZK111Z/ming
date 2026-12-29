shader_type sky;
render_mode disable_fog;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform vec3 sun=vec3(-.48,.175,-.862);
uniform vec3 zenith : source_color=vec3(.192,.323,.463);
uniform vec3 horizon : source_color=vec3(.733,.749,.827);
uniform vec3 amber : source_color=vec3(.975,.673,.412);
uniform vec3 underside : source_color=vec3(.226,.306,.395);
uniform float night=.0;

float f(vec2 q){ return textureLod(strata,q,0.).r; }
float bank(vec2 q) {
	vec2 w=vec2(f(q*.81+.172),f(q*.772-.551))-.5;
	q+=.024*w;
	float d=f(q);
	d+=.334*f(q*2.63-.092);
	d+=.186*f(q*7.51+.257);
	d+=.074*f(q*19.2-.345);
	return d*.628;
}
void sky(){
	vec3 v=EYEDIR;
	float h=max(v.y,0.);
	float air=exp(-h*3.73);
	float u=clamp(dot(v,normalize(sun)),0.,1.);
	vec3 base=mix(zenith,horizon,air);
	base+=amber*(pow(u,3.1)*.34+pow(u,47.)*.66);
	vec2 q=(v.xz+vec2(v.z,v.x)*h*.251)/(.431+h);
	q=mat2(vec2(.681,-.732),vec2(.732,.681))*q;
	vec2 high_uv=q*vec2(.61,.37)+vec2(.38,.862)+night*.292;
	float high=f(high_uv)*.71+.29*f(high_uv*vec2(1.5,4.75));
	base+=mix(vec3(.036,.058,.086),vec3(.24,.266,.271),pow(u,5.))*.19*smoothstep(.397,.778,high);
	vec2 uv=q*vec2(.131,.068)+vec2(.549,.843)+.39*night;
	float body=bank(uv);
	float back=bank(uv+vec2(-.021,.004));
	float layer=bank(q*vec2(.228,.231)+vec2(.36,.71));
	float weight=body*.692+layer*.308;
	float line=.456+sin(h*8.22+.31)*.023-.024*night;
	float opacity=smoothstep(line-.202,line+.212,weight+.094*h);
	float ql=clamp(.19+(back-body)*.415+(1.-weight)*.274,0.,1.);
	vec3 cloud=mix(underside*.783,horizon*.84,ql);
	cloud*=mix(1.,.648,smoothstep(.28,.726,weight));
	cloud+=amber*(.399*pow(u,8.77)+.27*pow(u,4.3))*(1.-smoothstep(.254,.761,weight));
	cloud+=air*horizon*.071;
	base=mix(base,cloud,opacity);
	base+=amber*(1.-opacity*.91)*(2.77*pow(u,521.)+5.7*smoothstep(.99971,.999978,u));
	vec3 edge=mix(horizon*.674,amber*.892,pow(u,6.)*.44);
	base=mix(base,edge,(1.-smoothstep(.016,.463,v.y))*.83);
	if(night>.5 && v.y>.057){
		float theta=atan(v.x,-v.z);
		float edge_a=.379+.119*sin(v.x*5.16+.45)+.131*sin(5.+v.x*6.73);
		float curtain=exp(-abs(h-edge_a)*8.72);
		float folds=f(vec2(theta*.604,h*.277));
		float fringe=f(vec2(theta*3.21+.11*h,h*.16));
		base+=vec3(.019,.327,.247)*curtain*folds*fringe*(1.-smoothstep(.27,1.,opacity))*2.08;
	}
	COLOR=max(vec3(.002),base);
}
