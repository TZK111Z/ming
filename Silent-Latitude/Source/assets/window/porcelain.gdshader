shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// Each piece has a baked occlusion and direct visibility term. The finite
// window, cupboard, kettle highlights and reflections are evaluated in the
// same space as the real geometry, even when the lens is just over the table.
uniform int piece = 0;
uniform float moment = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D air : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloth_map : repeat_disable, filter_linear_mipmap;
uniform sampler2D slip : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sun_map : repeat_disable, filter_linear_mipmap;
varying vec3 p;
varying vec3 wn;
const vec3 sun = normalize(vec3(.694,.651,-.487));
const vec3 sun_lux = vec3(1.542,1.092,.706);
const vec3 north_light = vec3(.239,.308,.409);
const vec3 lamp = vec3(1.412,.889,.483);
const vec3 table = vec3(.178,.071,.023);

void vertex(){
	p=VERTEX;
	wn=normalize(NORMAL);
}
float sq(float n){return n*n;}
float sat(float v){return clamp(v,0.,1.);}
float fr(float x){return pow(1.-sat(x),5.);}
float band(float x,float center,float width,float feather){
	return 1.0-smoothstep(width-feather,width+feather,abs(x-center));
}
vec3 noisy_n(vec3 n,vec2 d,vec3 along) {
	vec3 t=normalize(along-n*dot(n,along)+vec3(.00001));
	return normalize(n+t*d.x+cross(n,t)*d.y);
}
float caustic(vec3 pos) {
	vec2 t=pos.xz+vec2(-sun.x,-sun.z)*(pos.y-.783)/sun.y;
	vec2 q=vec2(t.x-1.42505*t.y,t.y);
	float bar=band(q.x,.593,.019,.029)+band(q.x,-.608,.021,.013);
	vec2 f=vec2(.00371*moment,.00047*moment);
	vec2 leaf=texture(air,t*.829+f).rg;
	float shade=smoothstep(.551,.763,leaf.y*.63+leaf.x*.434);
	return (1.-.619*bar)*(1.-.508*shade);
}
vec3 reflected_room(vec3 pos,vec3 r,float spread){
	// Sunlit apricot wall, darker cabinetry and soft ceiling.
	vec3 wall=mix(vec3(.039,.025,.013),vec3(.281,.152,.081),smoothstep(.11,.47,r.y));
	vec3 shine=mix(wall,vec3(.322,.342,.358),smoothstep(.42,.48,r.y));
	float edge=spread*.65;
	// Stained ceiling beams and a cool band reflected off the back wall.
	float beams=band(r.x,-.354,.149,.082+edge)+band(r.x,.529,.106,.071+edge);
	shine=mix(shine,vec3(.042,.024,.018),sat(beams)*smoothstep(.533,.647,r.y));
	shine+=vec3(.732,.375,.14)*band(r.y,.726,.068,.055+edge)*smoothstep(.42,.79,r.x);
	shine+=vec3(.383,.512,.711)*band(r.x,.136,.141,.221+edge)*smoothstep(.73,.955,r.y);
	vec2 east=pos.zy+r.zy*(1.84-pos.x)/max(.012,r.x);
	float side=band(east.y,1.83,.698,spread+.032)*band(east.x,.316,.214,spread+.024);
	shine=mix(shine,vec3(2.72,2.031,1.221),side);
	vec2 north=pos.xy-r.xy*pos.z/max(.019,r.z);
	shine+=vec3(.621,.482,.302)*band(north.x,-.241,.036,.024+spread)*band(north.y,1.484,.689,.013+spread);
	shine+=vec3(.24,.512,.537)*band(r.x,-.69,.07,.069+spread);
	vec2 w=pos.xy+r.xy*pos.z/max(.003,-r.z);
	vec3 garden=mix(vec3(.319,.481,.182),vec3(1.163,1.461,1.769),smoothstep(.968,1.34,w.y));
	garden+=vec3(.46,.389,.181)*smoothstep(.0,.912,w.x);
	float frame=band(w.x,.014,.839,edge)*band(w.y,1.452,.647,edge);
	float bars=band(abs(w.x),.626,.032,.019+edge)+band(w.y,1.786,.025,.021+edge);
	garden*=.442+.59*smoothstep(1.267,1.529,w.y);
	garden+=vec3(.591,.626,.728)*band(w.x,.147,.138,.102+edge);
	garden*=1.-.71*band(w.x,-.367,.063,.024+edge)*smoothstep(1.08,1.312,w.y);
	shine=mix(shine,mix(garden,vec3(.031,.059,.049),sat(bars)),frame);
	shine+=frame*vec3(.724,.593,.296)*band(w.x,.491,.132,.078);
	if(r.y<0.001){
		vec2 desk=pos.xz+r.xz*(pos.y-.786)/max(-r.y,.001);
		float cloth=band(desk.x,.00,.128,.017)*band(desk.y,.651,.069,.012);
		shine=mix(shine,mix(table,vec3(.847,.792,.692),cloth),1.-smoothstep(-.062,.04,r.y));
	}
	return shine;
}
vec3 reflected_cup(vec3 c,vec3 r,vec3 pos,vec3 incoming,vec3 dye){
	vec3 b=c-pos;
	float u=dot(r,b);
	float size=length(b-r*u);
	return mix(incoming,dye,(1.-smoothstep(.036,.052,size))*smoothstep(0.,.05,u));
}
float ggx(vec3 n,vec3 h,vec3 v,float rough){
	float a=rough*rough;
	float n_h=sat(dot(n,h));
	float d=sq(a)/(3.14159*sq(1.-n_h*n_h*(1.-sq(a))));
	float nv=sat(dot(n,v)),nl=sat(dot(n,sun));
	float k=.5*rough*rough;
	return nl*d/max(.038,4.*(nv*(1.-k)+k)*(nl*(1.-k)+k));
}
void fragment() {
	vec3 n=normalize(wn);
	vec3 v=normalize(transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)-p);
	vec3 base=COLOR.rgb;
	vec3 f0=vec3(.034);
	vec3 extra=vec3(0.);
	float ao=UV2.y;
	float visibility=COLOR.a;
	float rough=.524;
	float rim=1.;
	float indirect=1.;
	if(piece==0) {
		// Folded tea towel. The two rows are woven in the warp.
		vec2 cloth_light=texture(cloth_map,(vec2(p.x,-p.z)+vec2(.12,.716))/vec2(.24,.13)).rg;
		ao=mix(min(ao+.128,1.),pow(cloth_light.x,2.24),.917*(1.-UV2.x));
		visibility=cloth_light.y;
		vec3 damask=texture(weave,UV/.01197).rgb;
		vec2 slub=texture(air,UV*6.21).rg;
		vec3 fibre=texture(air,UV*21.).rgb;
		vec2 fuzz=(damask.gb-.5)*.877;
		float d=.073-abs(UV.y)+.000319*(slub.x-.5);
		float stitch=band(d,.01262,.00048,.000215)+band(d,.0098,.000293,.000158);
		float stepper=smoothstep(.27,.52,abs(sin(UV.x*2330.+fibre.r*.163)));
		stitch+=band(d,.0151,.000712,.000163)*(.373+.618*stepper);
		float copper=band(d,.01791,.00027,.00017);
		base=mix(base,vec3(.062,.167,.202),stitch*(1.-UV2.x));
		base=mix(base,vec3(.304,.098,.034),copper*(1.-UV2.x));
		base*=.671+.729*(damask.r-.49)+.193*slub.y+.199*fibre.r;
		n=noisy_n(n,fuzz+.042*(fibre.gb-.5),vec3(1.,0.,.144));
		rough=.831;
		extra+=base*.111*fr(dot(n,v));
	} else if(piece==1){
		vec3 distress=texture(steel,UV*.931).rgb;
		vec3 abrasion=texture(steel,UV*vec2(3.72,4.92)).rgb;
		vec3 streak=texture(steel,UV.yx*vec2(2.327,1.02)).rgb;
		float patina=smoothstep(.55,.912,distress.g);
		float damage=max(.0,UV2.x)+distress.r*1.11+.519*abrasion.r+.661*streak.r;
		float scuff=distress.b-.5;
		vec2 etch=vec2(distress.r-.054+.267*(streak.b-.5),abrasion.r+.349*scuff-.064);
		etch+=vec2(streak.g-.5,abrasion.g-.5)*.249;
		n=noisy_n(n,etch*(.101+.096*damage),vec3(.9397,0.,-.342));
		rough=clamp(.161+.132*patina+.193*damage+.057*scuff,.11,.642);
		f0=base*(1.-.164*damage)*(1.+scuff*.116);
		f0*=mix(vec3(1.09),vec3(.839,.753,.621),patina*.658);
		base*=.061+.12*damage;
	} else if(piece==2){
		vec2 uv=UV*vec2(2.61,.792);
		vec3 fired=texture(air,uv).rgb;
		vec3 spatter=texture(air,uv*1.811).rgb;
		float points=smoothstep(.843,.961,spatter.g+.053*spatter.b);
		rough=.187+.106*fired.r+.088*spatter.g;
		if(UV2.x>.32) {
			float j=UV.y+.0031*sin(39.*UV.x)+.012*(fired.r-.5);
			float run=smoothstep(.312,.73,j);
			if(UV2.x<1.5) {
				base=mix(vec3(.032,.101,.125),vec3(.182,.422,.384),run);
				base=mix(base,vec3(.599,.569,.376),smoothstep(.812,.998,j)*.755);
				base*=.826+.379*fired.g+.177*spatter.r;
			}else{
				base*=.901+.162*fired.r+.09*spatter.r;
				float hand=band(j,.254,.037,.014)+band(j,.311,.007,.004);
				base=mix(base,vec3(.042,.115,.149),sat(hand*.89));
			}
			base=mix(base,vec3(.116,.047,.016),points*.594);
			vec3 ink=texture(slip,UV+vec2(.094,.0)).rgb;
			if(UV2.x>1.5){
				base=mix(base,vec3(.016,.072,.108),ink.r*.871);
				base=mix(base,vec3(.526,.108,.023),ink.g);
				base=mix(base,vec3(.024,.136,.139),ink.b);
			} else {
				base=mix(base,vec3(.671,.685,.516),ink.r*.56);
				base=mix(base,vec3(.868,.573,.126),ink.g*.826);
				base=mix(base,vec3(.128,.291,.259),ink.b);
			}
			float body=smoothstep(.078,.142,j);
			base=mix(vec3(.234,.107,.044),base,body);
		}
		n=noisy_n(n,(spatter.gb-.5)*.038,vec3(.0,1.,.0));
		f0=vec3(.062);
	} else if(piece==3) {
		// Quiet tea with a real curved meniscus and a warm transmitted edge.
		vec2 m=UV;
		float r=length(m);
		vec2 ripple=texture(air,m*.174+vec2(-.024,.011)*moment).rg-.5;
		n=normalize(n+vec3(ripple.x,0.,ripple.y)*.018);
		vec3 tint=UV2.x<.5?vec3(.094,.012,.001):vec3(.18,.036,.005);
		base=tint*(.688+.448*r);
		float sunspot=1.-smoothstep(.019,.357,abs(length(m+vec2(.166,.429))-.365));
		extra+=vec3(.438,.102,.006)*sunspot*.357;
		rough=.124;
		f0=vec3(.028);
	} else if(piece==4){
		base*=.661;
		f0=vec3(.061);
		rough=.113;
	} else {
		vec3 oak=texture(grain,UV).rgb;
		vec3 fine=texture(grain,UV*vec2(2.81,2.539)).rgb;
		vec3 dirt=texture(steel,UV*1.96).rgb;
		vec2 light=texture(sun_map,(vec2(p.x,-p.z)+vec2(.38,.895))/vec2(.76,.57)).rg;
		ao=light.x;
		visibility=light.y;
		rough=.314+.209*fine.r+.171*dirt.g;
		float rings=band(length((p.xz-vec2(.194,.503))*vec2(1.023,1.)),.036,.0012,.00034);
		rings*=smoothstep(.289,.612,dirt.g);
		float sand=.398+1.142*oak.r+.335*(fine.r-.5)+.177*(dirt.g-.5);
		base*=vec3(.711,.638,.551)*UV2.x*max(.13,sand)*(1.-rings*.239);
		float contacts=exp(-max(.0,.0+p.z-.263)*31.);
		ao*=1.-contacts*.497;
		float dark=smoothstep(.37,.618,dirt.g)*smoothstep(.697,.836,dirt.b);
		base*=1.-.148*dark;
		n=noisy_n(n,.439*(oak.gb-.5)+.169*(fine.gb-.5),vec3(1.,0.,0.));
		f0=vec3(.033+.033*dirt.r);
	}
	vec3 h=normalize(v+sun);
	vec3 r=reflect(-v,n);
	float cos_view=sat(dot(n,v));
	vec3 fresnel=mix(f0,vec3(max(1.-rough,.08)),fr(cos_view));
	vec3 reflection=reflected_room(p,r,max(rough*rough*.78,.011));
	if(piece==1) {
		reflection=reflected_cup(vec3(-.121,.817,.444),r,p,reflection,vec3(.061,.153,.129));
		reflection=reflected_cup(vec3(.127,.815,.371),r,p,reflection,vec3(.726,.472,.253));
	}
	vec3 ambient=mix(table*.728,north_light,smoothstep(-.968,.953,n.y));
	ambient+=vec3(.051,.039,.016)*(.5+.5*n.x);
	ambient+=vec3(.086,.067,.049)*sat(-n.z);
	vec3 reflected=reflection*fresnel*(.826-.211*rough);
	if(piece==3) reflected*=.192+.319*length(UV);
	float light=visibility*caustic(p);
	if(piece==2){
		vec3 gleam=normalize(vec3(.621,.713,.426));
		float sheen=pow(max(.0,dot(gleam,r)),73.);
		float strip=band(r.x,.154,.044,.036)*band(r.y,.256,.331,.089);
		reflected+=vec3(.459,.314,.162)*sheen+vec3(.098,.151,.168)*strip;
	}
	vec3 direct=base*sat(dot(n,sun));
	direct+=min(vec3(3.5),ggx(n,h,v,rough)*f0*.932);
	vec3 result=base*ambient*(.113+.887*ao)*indirect+reflected*(.25+.75*ao)+sun_lux*light*direct*(.75+.25*ao);
	result+=extra;
	result=max(vec3(.0),result);
	ALBEDO=OUTPUT_IS_SRGB?pow(result,vec3(.4545)):result;
}
