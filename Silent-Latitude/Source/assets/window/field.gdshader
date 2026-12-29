shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int piece=0;
uniform float moment=0.;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D air : repeat_enable,filter_linear_mipmap;
uniform sampler2D bark : repeat_enable,filter_linear_mipmap;
uniform sampler2D weave : repeat_enable,filter_linear_mipmap;
varying vec3 point;
varying vec3 world_n;
float sat(float v){return clamp(v,0.,1.);}
float ribbon(float y,float center,float w,float a){
	return 1.-smoothstep(w-a,w+a,abs(center-y));
}
float sway(vec3 p,float t){
	float air0=sin(t*1.793+p.x*.621+p.z*1.743);
	return sin(t*1.064-p.x*1.274+p.z*.543)+.48*air0+.17*sin(3.31*t+p.x*6.+p.z*3.851);
}
void vertex(){
	point=VERTEX;
	world_n=NORMAL;
	if(piece==2||piece==4||piece==5){
		float f=sway(point,moment);
		float k=UV2.x*UV2.y;
		float d=k*(piece==2?.061:.0184);
		VERTEX+=d*vec3(f,.264*sin(moment*2.277+point.y*4.219),f*.391);
	}
	if(piece==13){
		float f=sway(point,moment*.812+UV2.x*.221);
		float fold=.0149*sin(33.*UV.x+moment*1.761+UV.y*3.6);
		VERTEX.x-=UV.y*(.071*f+fold);
		VERTEX.z-=UV.y*(.034*f+fold*.492);
		VERTEX.y+=UV.y*UV.y*.0165*f;
	}
}
void fragment(){
	vec3 N=normalize(world_n);
	vec3 tint=COLOR.rgb;
	float rough=.714;
	float metal=0.;
	vec3 glow=vec3(0.);
	vec3 back=vec3(0.);
	vec3 n=normalize(NORMAL);
	if(piece==0){
		// Soft exfoliating plates of oriental plane, darker at the wet roots.
		vec3 axis=pow(abs(N),vec3(3.));
		axis/=max(.001,axis.x+axis.y+axis.z);
		vec3 shell=texture(bark,point.zy*vec2(.906,.68)).rgb*axis.x;
		shell+=texture(bark,point.xz*.79).rgb*axis.y;
		shell+=texture(bark,point.xy*vec2(.881,.658)).rgb*axis.z;
		vec2 weather=texture(air,point.xy*1.126+point.zz*.523).rg;
		vec2 lichen=texture(air,point.xy*.678+point.zz*.397).rg;
		float down=1.-smoothstep(.04,1.381,point.y+.438*(lichen.x-.5));
		float moss=smoothstep(.51,.694,weather.x*.62+.39*lichen.y+.164*down);
		vec3 dark=mix(vec3(.068,.042,.023),vec3(.226,.191,.123),smoothstep(.113,.544,shell.r));
		vec3 base=mix(dark,vec3(.567,.531,.381),smoothstep(.575,.872,shell.r));
		tint=base*(.789+1.259*tint)*(.718+.429*weather.x+.218*weather.y);
		tint=mix(tint,vec3(.143,.183,.084)*(.691+.462*shell.r),moss*.584);
		tint*=1.-.478*down;
		vec3 tangent=normalize(cross(N,abs(N.y)<.83?vec3(.0,1.,.0):vec3(1.,.0,.0)));
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(tangent*(shell.g-.5)+cross(N,tangent)*(shell.b-.5))*.971);
		rough=.679-.272*down;
	} else if(piece==1||piece==3){
		tint*=.81+.279*texture(air,point.xy*.753).g;
		rough=.734;
	} else if(piece==2||piece==4||piece==5){
		vec3 mottled=texture(air,point.xz*.62+point.yy*.512).rgb;
		tint*=.708+.522*mottled.r+.178*mottled.b;
		if(piece==2){
			float midrib=ribbon(UV.x,.5,.017,.009);
			float nerve=ribbon(fract((UV.y-.641*abs(UV.x-.5))*6.),.5,.04,.026);
			tint*=.921+midrib*.491+nerve*.239;
		}
		if(piece==4){
			float root=UV2.y;
			tint*=.717+root*.356;
			n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(.0,.428,.0));
		}
		rough=piece==5?.627:.519;
		back=tint*vec3(.976,.921,.598)*.82;
		glow=tint*vec3(.071,.062,.039);
	} else if(piece==6){
		vec3 q=texture(air,UV*.687).rgb;
		vec3 sand=texture(air,UV*3.016).rgb;
		vec3 puddles=texture(air,UV*.391).rgb;
		float lawn=UV2.x;
		float dry=smoothstep(.24,.631,puddles.y+.07*q.r);
		vec3 earth=mix(vec3(.042,.024,.014),vec3(.187,.126,.072),.732*q.y+.355*sand.x);
		vec3 green=mix(vec3(.028,.037,.008),vec3(.168,.185,.047),.316*sand.y+.642*q.x);
		vec2 foot=(UV-vec2(.538,5.79))*vec2(1.68,1.19);
		float wet_patch=1.-smoothstep(.492,.734,length(foot)+.171*(sand.y-.51)+.267*(q.x-.481));
		earth=mix(earth,earth*.486,wet_patch);
		tint=mix(earth,green,lawn)*UV2.y;
		tint*=.629+.397*q.y+.441*sand.b;
		rough=mix(.324+.519*dry+.096*lawn,.196+.136*sand.x,wet_patch);
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(sand.b-.5,.0,sand.g-.5)*.378);
	} else if(piece==7) {
		vec3 wet=texture(air,UV*.519).rgb;
		vec3 rock=texture(air,UV*2.226).rgb;
		tint*=.427+.664*rock.r+.321*rock.b;
		rough=.195+.497*smoothstep(.379,.596,wet.y+.072*rock.b);
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(rock.b-.5,.0,rock.g-.5)*.31);
	} else if(piece==8||piece==9) {
		vec2 grain_uv=UV;
		if(piece==9&&abs(N.y)<.81){
			grain_uv=vec2(point.x*.94-point.z*.311,point.y*4.621+.317);
			if(abs(N.x)>.82)grain_uv=vec2(point.z*1.896,point.y*2.769);
		}
		vec3 oak=texture(grain,grain_uv).rgb;
		vec3 age=texture(air,grain_uv).rgb;
		float groove=oak.r;
		vec3 tangent;
		if(piece==9){
			float scuff=UV2.x*.462+age.y*.674+age.z*.192;
			vec2 board=vec2(point.x*.95049-point.z*.31077,point.x*.31077+point.z*.95049);
			vec2 knots=vec2(.5*board.x-.062,board.y+.039);
			float annual=length(knots)*94.+.25*sin(73.*board.y);
			float burial=exp(-dot(knots,knots)*1449.);
			float tears=smoothstep(.243,.481,age.r)*ribbon(board.y,.058,.00176,.00129);
			float pulse=smoothstep(.16,.313,board.x);
			scuff+=.236*burial+.147*tears+.087*pulse;
			float wear=smoothstep(.822,.997,scuff);
			float streak=smoothstep(.728,.814,oak.r);
			float chip=1.-smoothstep(.173,.331,oak.r);
			tint=mix(vec3(.215,.017,.007),vec3(.464,.065,.024),age.r);
			tint=mix(tint,vec3(.397,.215,.094),sat(wear+.48*streak+.42*chip));
			tint*=.455+1.087*groove+.144*age.z;
			tangent=vec3(1.,.0,.0);
			float lip=smoothstep(.781,.994,UV2.x);
			float center=smoothstep(.104,.246,abs(point.x));
			vec3 rings=texture(grain,vec2(UV.x*1.671,UV.y*2.81)).rgb;
			float wet_edge=1.-smoothstep(.0,.013,abs(abs(point.x)-.293));
			wet_edge*=1.-smoothstep(.01,.046,abs(point.z+point.x*.327));
			tint*=.613+.472*rings.r+.112*age.y;
			tint*=.948-burial*(.342+.156*cos(annual*6.28318))-.36*tears;
			tint*=1.-wet_edge*.669;
			tint*=.686+.517*smoothstep(.234,.786,oak.r);
			tint*=.919+.067*center+.081*lip;
			rough=.382+.188*oak.r+.098*wear;
		} else {
			float foot=1.-smoothstep(-.15,.684,point.y+.151*(age.r-.5));
			tint*=.338+1.037*groove+.174*age.z+.121*age.r;
			tint=mix(tint,tint*vec3(.377,.473,.278),foot);
			tangent=UV2.y>.24?vec3(1.,.0,.0):vec3(.0,1.,.0);
			rough=.641-.267*foot;
		}
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(tangent*(oak.g-.5)+cross(N,tangent)*(oak.b-.5))*.452);
	} else if(piece==10||piece==11) {
		vec3 fibres=texture(weave,UV*vec2(.983,26.221)).rgb;
		vec3 dry=texture(air,point.xy*.725+point.xz*.376).rgb;
		float twist=cos(18.84956*UV.x);
		float wax=pow(max(.0,cos(18.84956*UV.x+.443)),8.);
		float yarn=cos(75.3982*UV.x+UV.y*17.2);
		tint*=.418+.672*fibres.x+.224*dry.r+.29*twist+.072*yarn;
		if(piece==10)tint+=vec3(.127,.148,.157)*wax*(.782+.218*dry.y);
		rough=.712;
		tint*=.52+.48*smoothstep(.207,.272,point.y+2.898);
		glow=tint*.117;
	} else if(piece==12) {
		metal=.643;rough=.492;
	} else if(piece==13) {
		vec3 cloth=texture(weave,UV*vec2(6.307,8.926)).rgb;
		float strip=ribbon(UV.y,.921,.016,.003)+ribbon(UV.y,.888,.006,.002);
		if(UV2.x<.5||UV2.x>1.5)tint=mix(tint,vec3(.089,.124,.149),strip*.816);
		if(UV2.x>.5&&UV2.x<1.5)tint+=vec3(.162,.137,.094)*ribbon(fract(UV.x*11.),.5,.183,.031);
		tint*=.694+.239*cloth.r;
		rough=.79;
		back=tint*.49;
	} else if(piece==15) {
		vec3 surface=texture(air,UV*.397).rgb;
		float r=length(UV-vec2(.43,5.687));
		float t=fract(moment*.163);
		float ring=cos((r-t*.397)*169.)*ribbon(r,t*.397,.047,.032);
		ring*=smoothstep(.014,.17,t)*(1.-smoothstep(.428,.973,t));
		vec2 wake=(surface.rg-.5)*.051+ring*normalize(UV-vec2(.43,5.687))*.029;
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(wake.x,.0,wake.y));
		vec3 look=transpose(mat3(MODEL_MATRIX))*mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
		vec2 canopy=texture(air,look.xy*.721+point.xz*.207).rg;
		vec3 sky=mix(vec3(.031,.069,.026),vec3(.312,.432,.469),smoothstep(.32,.711,canopy.y*.678+canopy.x*.378));
		float fresnel=pow(1.-sat(dot(n,VIEW)),2.);
		tint=vec3(.045,.032,.018)*(.419+.341*surface.y);
		glow=sky*(.21+.58*fresnel);
		rough=.194;
	} else {
		tint*=.781+.346*texture(air,point.xy*.464).r;
	}
	NORMAL=n;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),tint),vec3(.4545)):tint;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=piece==15?.21:.348;
	BACKLIGHT=back;
	EMISSION=glow;
}
