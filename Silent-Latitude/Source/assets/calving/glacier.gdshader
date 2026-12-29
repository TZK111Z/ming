shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D layers:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rime_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform float epoch=0.;
uniform float kind=0.;
uniform float detail=1.;
uniform mat4 basin;
varying vec3 stock;
varying vec3 grain_dir;
varying vec3 world;
varying vec3 axis_up;
varying vec3 frost;
void vertex(){
	vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	stock=VERTEX*scale;
	grain_dir=normalize(NORMAL/max(scale,vec3(.0001)));
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(kind==4.){
		vec2 location=(basin*MODEL_MATRIX[3]).xz;
		float t=epoch+7.824;
		float bob=.119*sin(dot(location,vec2(.832,-.554))*.42+t*1.84);
		bob+=.061*sin(dot(location,vec2(.227,.974))*.804+t*2.62);
		float travel=length(max(abs(location-vec2(-29.28,-5.74))-vec2(10.5,5.16),vec2(.0)));
		float front=travel-4.384-9.67*(epoch-12.);
		float tail=travel-2.19-7.51*(epoch-12.);
		float kick=(exp(-.076*front*front)-.61*exp(-.038*tail*tail))*2.774/(1.+.038*travel);
		bob+=kick*smoothstep(11.938,12.41,epoch)*(1.-smoothstep(24.1,24.87,epoch));
		VERTEX.y+=bob/max(.01,scale.y);
		world.y+=bob;
	}
	axis_up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	frost=COLOR.rgb;
}
void fragment(){
	vec3 p=stock;
	vec3 w=normalize(axis_up);
	vec3 g=normalize(grain_dir);
	vec3 tri=pow(abs(g),vec3(4.12));
	tri/=max(.0001,dot(tri,vec3(1.)));
	vec2 front=vec2(p.x*.782+p.z*.642+p.y*.039,p.y+.028*p.z-.107*p.x);
	float band=texture(grain,front*.035).r;
	float veins=texture(grain,vec2(front.x*.251,p.y*.034+front.x*.012)).r;
	float crystal=texture(grain,front*.664+p.xz*.148).b;
	float grit=texture(grain,p.xz*.266+p.y*.296).r;
	float ice=kind==3.?0.:1.;
	float scale=kind>=2. && kind!=3.?2.031:1.;
	vec2 face=front*vec2(.051,.034)*scale;
	vec2 drift=vec2(.0081*veins,.022*band+.0021*crystal);
	vec3 x_cut=texture(rime_map,vec2(.056*p.z+.0021*p.y,.028*p.y-.0016*p.x)*scale+drift).rgb;
	vec3 z_cut=texture(rime_map,vec2(.062*p.x-.0031*p.y,.043*p.y+.0013*p.z)*scale+drift+vec2(.51,.164)).rgb;
	vec3 roof=texture(rime_map,p.xz*.0413*scale+drift).rgb;
	vec3 crushed=x_cut*tri.x+roof*tri.y+z_cut*tri.z;
	vec3 stress=texture(rime_map,mat2(vec2(.962,.269),vec2(-.269,.962))*face*.683+vec2(.3,.554)).rgb;
	float fault=crushed.g*.419+stress.g*.389;
	float streak=crushed.r*.694+stress.r*.306;
	vec3 uv=p*(kind==3.?.0127:.02931);
	uv.y+=.046*band-.132*uv.x+.123*uv.z+.009*veins+.023*streak;
	vec3 sx=texture(layers,vec2(uv.z,-uv.y)).rgb;
	vec3 sz=texture(layers,vec2(uv.x,-uv.y)).rgb;
	vec3 sy=texture(layers,uv.xz*.873).rgb;
	vec3 melt=sx*tri.x+sy*tri.y+sz*tri.z;
	float impurity=smoothstep(.123,.632,melt.r);
	float fold=front.y*.253+1.51*band+.37*veins+.161*crushed.b;
	float sheet=pow(max(.0,.5+.5*sin(fold*6.283185)),12.1)*smoothstep(.24,.76,stress.b);
	float gouge=clamp(.038+.143*(1.-impurity)+.036*sheet+.583*fault,0.,.917);
	float rime=smoothstep(.412,.736,veins*.531+band*.337+crystal*.169+.083*frost.b);
	float mix_ice=clamp(.574*frost.r+.187*band+.152*veins-.137*sheet+.241*streak,.0,1.);
	vec3 core=mix(vec3(.021,.179,.283),vec3(.298,.594,.707),mix_ice);
	core*=vec3(.479,.501,.533)+melt*.371+.686*(streak-.257)+.261*crushed.b;
	core=mix(core,vec3(.614,.737,.823)*(.719+.484*crystal),rime*(.452+.202*streak));
	float hoar=smoothstep(.514,.787,streak*.411+crushed.b*.241+veins*.292+crystal*.176+.068*frost.b);
	core=mix(core,vec3(.641,.803,.874)*(.656+.571*crystal),.52*hoar);
	float exposed=kind==1.?smoothstep(.11,.857,-g.x):.0;
	core=mix(core,vec3(.059,.376,.563)*(.812+.384*band)*(.241+melt),exposed*.461);
	float fresh=.0;
	if(kind==1.){
		float line=smoothstep(.267,.817,crushed.r*.647+stress.r*.232+veins*.311-.126*stress.b);
		float age=length((basin*MODEL_MATRIX[3]).xz)>1.?smoothstep(7.16,9.892,epoch):.37*smoothstep(9.31,12.41,epoch);
		fresh=age*clamp(.254+.517*line+.173*hoar,.0,1.);
		vec3 rind=vec3(.293,.768,.834)*(.343+.48*line+.373*crystal+.32*crushed.b);
		core=mix(core,rind,.469*fresh);
		core*=.721+.381*line+.162*stress.r;
		float bubble=pow(max(.0,1.-2.1*abs(crushed.r-.481)),12.);
		core+=.14*bubble*(.2+.68*veins)*vec3(.57,.87,.973);
	}
	core*=1.-gouge*.744;
	float cap=smoothstep(.32,.834,g.y+.27*(grit-.5)+.084*hoar);
	cap=clamp(cap+.613*frost.g+.141*(frost.b-.5),.0,1.);
	if(kind==2. || kind==4.){
		core=mix(core,vec3(.431,.656,.743)*(.612+veins*.613),.531);
		cap=clamp(cap+.381*rime,.0,1.);
	}
	vec3 clean=vec3(.731,.822,.872)*(.682+.191*crystal+.173*grit+.216*streak+.103*melt);
	vec3 rock=vec3(.109,.136,.154)*(.423+.896*veins)*(.211+.96*melt);
	if(kind==3.){
		core=rock;
		cap=smoothstep(.598,.951,w.y+.192*frost.g+.378*(grit-.5)+.361*(veins-.5)+.172*(streak-.5));
	}
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.12);
	float waterplane=(basin*vec4(world,1.)).y;
	float salt=smoothstep(-.113,1.231,waterplane+.366*(grit-.5));
	float glossy=1.-salt;
	if(kind==1. && length((basin*MODEL_MATRIX[3]).xz)>1.){
		glossy=max(glossy,smoothstep(11.81,12.46,epoch)*(1.-smoothstep(.41,5.146,waterplane)));
	}
	float scattered=.817+.183*frost.r;
	vec3 body=mix(core,clean,cap)*scattered*(1.-.714*fault);
	body*=mix(vec3(.388,.531,.59),vec3(1.),salt*.778+.222);
	vec3 emission=vec3(.008,.031,.061)*ice*edge*(.354+.646*(1.-cap))*(.561+band);
	emission+=vec3(.002,.012,.026)*ice*(1.-cap)*(.414+streak)*salt;
	emission+=fresh*vec3(.004,.021,.024)*(.274+veins+.34*edge)*salt;
	emission*=1.-.712*fault;
	body*=.531+.539*frost.r;
	// Gradient of the relief in view space; the material stays attached as the slab rolls.
	float height=dot(melt,vec3(.161,.127,.083))+.114*crystal+.134*grit+.097*veins-.044*sheet+.242*crushed.b+.53*streak-.45*fault;
	vec3 dx=dFdx(VERTEX),dz=dFdy(VERTEX);
	vec3 u=cross(dz,NORMAL),v=cross(NORMAL,dx);
	float area=dot(dx,u);
	float strength=mix(.097,.027,cap)*(.47+.53*detail);
	vec3 slope=(dFdx(height)*u+dFdy(height)*v)*sign(area)/max(.000001,abs(area));
	NORMAL=normalize(NORMAL-clamp(slope,vec3(-7.),vec3(7.))*strength);
	if(OUTPUT_IS_SRGB){
		body=.864*pow(max(vec3(.0),body),vec3(.559));
		emission=.68*pow(max(vec3(.0),emission),vec3(.754));
	}
	ALBEDO=clamp(body,vec3(.003),vec3(.987));
	ROUGHNESS=max(.317,mix(.337+.277*grit,.798+.154*grit,cap)*(1.-.338*glossy));
	SPECULAR=mix(.553,.349,cap);
	float crushed_back=exposed*smoothstep(.21,.91,w.y);
	ROUGHNESS=mix(ROUGHNESS,.438+.174*grit,crushed_back);
	SPECULAR*=1.-.446*crushed_back;
	EMISSION=emission;
}
