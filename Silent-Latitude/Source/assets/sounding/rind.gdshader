shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D vein: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D focus: filter_linear_mipmap, repeat_enable;
uniform sampler2D rust: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aperture: filter_linear_mipmap, repeat_disable;
uniform mat4 basin;
uniform float age;
uniform bool ice=false;
varying vec3 p;
varying vec3 axis;
varying float code;
varying float layer;

void vertex(){
	code=floor(UV.x*16.);
	layer=UV.y;
	p=(basin*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(mat3(basin)*MODEL_NORMAL_MATRIX*NORMAL);
	if(!ice && code>4.6){
		float flow=sin(age*1.364+p.z*1.582+p.x*.972+p.y*2.071);
		VERTEX.xz+=layer*layer*vec2(.184*flow,.088*sin(age*1.052+p.z+p.y*2.338));
		VERTEX.y-=layer*layer*(.076*flow*flow+.026);
	}
}

vec4 solid(sampler2D field,vec3 p0,vec3 blend){
	vec4 a=texture(field,p0.xz);
	vec4 b=texture(field,p0.zy);
	vec4 c=texture(field,p0.xy);
	return a*blend.y+b*blend.x+c*blend.z;
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 weight=pow(abs(axis),vec3(3.5));
	weight/=max(.001,dot(weight,vec3(1.)));
	float slope=max(.0,8.-p.y);
	vec2 s=p.xz+slope*vec2(-.36,-.471);
	vec2 m=clamp((s+vec2(25.,38.))*.02,vec2(.0),vec2(1.));
	float clear=texture(aperture,m).g;
	vec4 ripple=texture(focus,(s+age*vec2(.154,.094))*.118+.143);
	vec4 drift=texture(focus,s.yx*.182+vec2(-.041,.057)*age+.24*ripple.rg-.12);
	float streak=clamp(.379*(ripple.b+drift.a)-.126,.0,.795);
	float depth=exp(-.073*slope);
	float skim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.);
	vec3 pigment=COLOR.rgb;
	float rough=.61;
	float metal=.43;
	float bump=.0;
	float relief=.0;
	vec3 emit=vec3(0.);
	if(ice){
		vec4 cloud=solid(vein,p*.103,weight);
		vec4 pore=solid(vein,p*.453+vec3(.7,.0,.43),weight);
		vec4 fine=solid(vein,p*1.73+vec3(.394,.2,.1),weight);
		float silt=cloud.a*.26+pore.a*.31+cloud.g*.16+pore.r*.18+cloud.r*.14;
		float inc=abs(dot(axis,normalize(vec3(.397,-.858,.41))));
		float cracks=cloud.b*.541+pore.b*.332;
		float fissure=.6*cracks*cracks+.13*pore.b;
		float rim=1.-smoothstep(.032,.35,layer);
		vec3 path=mat3(basin*INV_VIEW_MATRIX)*(-VIEW);
		vec2 interior=p.xz+.28*layer*path.xz/max(.15,abs(path.y));
		vec4 strata=texture(vein,interior*.292+vec2(cloud.g*.046,pore.g*.038));
		float dust=pow(clamp(3.31*(fine.g-.571),.0,1.),3.1)*.43;
		float bedding=sin(p.y*51.2+cloud.g*4.3+pore.r*8.4+.68*p.x+.184*p.z);
		float frost=smoothstep(.591,.823,strata.r+strata.b*.219+strata.g*.037);
		float sheet=1.-smoothstep(.04,.31,abs(bedding));
		float bubble_head=clamp(.56*cloud.b+.42*frost+.271*dust,.0,1.);
		vec3 trans=exp(-vec3(5.43,2.13,1.491)*max(.085,layer));
		pigment=mix(vec3(.016,.157,.206),pigment,clamp(.87+.32*silt-.44*cracks,.0,1.));
		pigment*=max(.34,.13+silt*1.4+.231*pore.g+.182*fine.a-fissure);
		pigment*=.73+.36*strata.r+.26*frost+.043*sheet+.37*dust;
		bump=.214;
		relief=.389*cloud.g+.24*pore.r+.37*fine.g+.164*pore.b;
		float sheen=.413+.626*inc+.19*skim;
		emit=vec3(.266,.851,1.)*trans*sheen*(.129+.46*silt+.279*fissure+.097*pow(pore.r,3.)+.193*streak);
		emit+=vec3(.42,.819,1.)*(rim*.177*(.48+pore.a)+skim*.059);
		emit*=.527+cloud.r*.488+.289*strata.r+.137*bubble_head;
		emit+=vec3(.244,.615,.733)*(.173*dust+.119*strata.b*strata.b+.108*frost);
		if(code>.5){emit*=vec3(.614,.834,.962);pigment*=.932;}
		metal=.072;
		rough=clamp(.451+.189*silt-.14*pore.g-.18*rim,.17,.84);
		BACKLIGHT=pigment*.311;
		RIM=.123;
		RIM_TINT=.81;
	}else{
		vec4 oxide=solid(rust,p*.267,weight);
		vec4 salts=solid(vein,p*.477,weight);
		vec4 fleck=solid(vein,p*1.682,weight);
		float crack=oxide.g*.418+oxide.r*.55+salts.b*.123+.159*fleck.g;
		float wear=smoothstep(.476,.786,crack+.046*salts.r);
		float pit=clamp(fleck.g*.87+.216*oxide.b,.0,1.);
		float wetline=1.-smoothstep(.0,1.61,abs(p.y-7.7));
		float corrosion=clamp(wear*(.83+.38*wetline)+smoothstep(.711,.941,pit)*.369,.0,1.);
		if(code<.5){
			pigment=mix(pigment,mix(vec3(.056,.021,.008),vec3(.417,.162,.041),salts.r),corrosion*.778);
			metal=.462*(1.-.76*corrosion);
			rough=.368+.285*corrosion+.145*salts.g;
		}else if(code<1.5){
			metal=.831-.19*wear;
			rough=.206+.37*corrosion;
		}else if(code<2.5){
			metal=.092;
			rough=.429;
		}else if(code<3.5){
			metal=.043;
			rough=.19;
			emit=pigment*4.2;
		}else {
			metal=.032;
			rough=.658;
			BACKLIGHT=pigment*.311;
		}
		pigment*=.571+.359*oxide.r+.183*salts.a+.274*pit;
		pigment=mix(pigment,vec3(.047,.092,.073),.269*salts.b);
		bump=.219;
		relief=.47*oxide.b+.34*salts.g+.26*fleck.a+.217*salts.b;
		float exposed=clear*depth*max(.23,dot(axis,normalize(vec3(-.36,1.,-.47))));
		emit+=pigment*(.051+.219*depth*clear+1.65*streak*exposed)+vec3(.061,.173,.194)*skim*exposed;
	}
	vec3 g=vec3(dFdx(relief),dFdy(relief),.0);
	NORMAL=normalize(NORMAL-bump*g);
	ROUGHNESS=rough;
	METALLIC=metal;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),pigment),vec3(.48))*.87:pigment;
	EMISSION=OUTPUT_IS_SRGB?pow(max(vec3(.0),emit),vec3(.67))*.77:emit;
}
