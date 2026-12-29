shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D brine:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D plates:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec2 serial=vec2(0.);
uniform vec4 drive=vec4(0.,1.,0.,1.); // time, power, alert, optical gain
uniform vec3 arc_tint=vec3(.643,.859,1.);
varying vec3 stock;
varying float upward;
varying vec3 projector;

void vertex(){
	stock=VERTEX;
	upward=dot(mat3(MODEL_MATRIX)*NORMAL,vec3(0.,1.,0.));
	projector=mat3(MODELVIEW_MATRIX)*vec3(0.,0.,1.);
}

void fragment(){
	float kind=floor(UV2.x+.5);
	vec2 uv=UV;
	float edge=UV2.y;
	vec3 grain=texture(brine,uv*.773).rgb;
	vec3 scars=texture(brine,uv*3.161+vec2(.234,.371)).rgb;
	vec3 salt=texture(brine,uv*vec2(.913,.178)).rgb;
	float dirt=smoothstep(.421,.778,grain.r*.567+scars.r*.227+salt.r*.206);
	float wear=smoothstep(.736,.886,grain.g*.81+scars.g*.19+edge*.176);
	float corrosion=smoothstep(.571,.749,salt.r*.57+scars.r*.277+grain.g*.153);
	float bump=grain.b*.544+scars.b*.456;
	vec3 primer=mix(vec3(.111,.146,.158),vec3(.164,.053,.017),corrosion)*(.411+bump);
	vec3 base=COLOR.rgb;
	vec3 emission=vec3(0.);
	float metal=.106;
	float rough=.448+.254*dirt+.38*(bump-.5);
	float strength=.188;
	float t=drive.x;
	float electricity=drive.y;
	float alarm=drive.z;
	float gain=drive.w;
	float flash=.218+.782*pow(.5+.5*sin(t*8.826),2.488);
	if(kind==0. || kind==1.){
		base*=1.084-.446*dirt+.541*(bump-.5);
		if(kind==0.){
			base=mix(base,primer,wear);
			metal=mix(.082,.79,wear*(1.-corrosion));
			rough+=.13*corrosion-.123*wear;
		}else{
			base+=.057*wear;
			metal=.803-.512*corrosion;
			rough+=-.161+.121*corrosion;
		}
		base=mix(base,vec3(.147,.058,.026),corrosion*.219);
		float catches=smoothstep(.631,.997,upward);
		float ice=catches*smoothstep(.37,.798,scars.b*.42+grain.r*.453+salt.b*.185);
		ice=max(ice,(1.-smoothstep(.0,.31,stock.y+grain.r*.184))*.681);
		base=mix(base,vec3(.573,.691,.737)*(.78+.517*bump),ice*.784);
		rough=mix(rough,.738,ice);
		metal*=1.-ice;
	}else if(kind==2.){
		metal=.016;
		rough=.611+.218*salt.r;
		base+=vec3(.026,.027,.028)*dirt;
	}else if(kind==3.){
		metal=.0;
		rough=.781+.104*scars.b;
		base*=.682+.524*bump-.336*salt.r;
		strength=.376;
	}else if(kind==4.){
		metal=.432;
		rough=.154;
		strength=.02;
	}else if(kind>=5. && kind<=8.){
		vec3 color=base;
		float power=1.718;
		if(kind==5.){
			float blinking=.119+.456*pow(.5+.5*sin(t*2.931),17.);
			color=vec3(1.,.043,.008);
			power=mix(blinking,1.84+3.7*flash,alarm);
		}
		if(kind==6.){
			color=mix(vec3(.051,.728,.847),vec3(1.,.174,.028),alarm);
			power=1.671+alarm*flash*1.823;
		}
		base=color*(.037+.305*electricity);
		emission=color*power*electricity;
		if(stock.y<2.2){
			// Five glass pilot lamps under the cabinet hood and two on the feeder.
			vec2 lens=vec2(mod(stock.x+.4835,.177)-.0885,stock.y-1.649)/.047;
			if(stock.x>.51){
				float height=stock.y>1.69?1.824:1.555;
				lens=vec2(stock.x-.746,stock.y-height)/.089;
			}
			emission*=.47+.68*(1.-smoothstep(.019,.883,dot(lens,lens)));
			emission+=vec3(1.25)*exp(-39.*dot(lens-vec2(-.297,.327),lens-vec2(-.297,.327)))*electricity;
		}
		rough=.158;
		strength=.01;
	}else if(kind==9. || kind==12.){
		vec3 ink=texture(plates,uv+(kind==12.?serial:vec2(0.))).rgb;
		base*=mix(ink,primer,smoothstep(.709,.866,grain.g*.451+scars.g*.549))*(1.-.351*dirt);
		if(kind==12.)emission=base*electricity*.144;
		metal=.078;
		rough=.518+.237*dirt;
		strength=.055;
	}else if(kind==10.){
		vec2 pattern=uv*vec2(21.71,6.28);
		vec2 aa=fwidth(pattern);
		vec2 ribs=smoothstep(vec2(.343)-aa*.42,vec2(.422)+aa*.43,abs(fract(pattern)-.5));
		float rib=mix(max(ribs.x,ribs.y),.376,smoothstep(.42,1.08,max(aa.x,aa.y)));
		base*=.149+rib*1.147;
		bump+=.67*rib;
		strength=.61;
		metal=.519;
		rough=.523;
	}else if(kind==11.){
		metal=.023;
		rough=.641+.135*scars.b;
		base*=.769+.481*bump;
		strength=.106;
	}else if(kind>=13.){
		float r=length(stock.xy-vec2(.0,10.75));
		float ring=cos(101.38*r);
		float view=max(.0,dot(normalize(projector),VIEW));
		float veil=pow(view,4.);
		float focus=pow(view,41.);
		float reflection=pow(max(.0,dot(reflect(-VIEW,NORMAL),normalize(vec3(.331,.671,.45)))),18.);
		float wet=.35+.65*pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.);
		base=vec3(.047,.083,.113)*(.686+wet+.146*ring)+vec3(.523,.638,.699)*reflection;
		float arcs=.206+1.641*veil+focus*3.597;
		if(kind==14.)arcs=3.75+2.273*veil+5.34*focus;
		float hot=arcs*(.872+.128*ring+.072*(scars.b-.5));
		emission=arc_tint*hot*electricity*sqrt(gain);
		metal=.741;
		rough=.119+.079*grain.b;
		strength=.012;
	}
	if(kind<5. || kind==9. || kind==11. || kind==12.){
		// Light scattered under the inspection hood and number-board strips.
		float panel=length((stock-vec3(-.146,2.31,1.292))*vec3(.72,.621,2.116));
		float signboard=length((stock-vec3(.0,5.295,.812))*vec3(.88,.722,2.04));
		float lamp=length(stock-vec3(.0,10.75,.89));
		float rim=exp(-1.631*lamp);
		float splash=exp(-1.58*panel)*smoothstep(.84,1.246,stock.z);
		vec3 fill=vec3(.517,.573,.64)*splash+vec3(.113,.151,.185)*exp(-2.142*signboard);
		// A concentrated wash under the lip makes the red breaker legible at night.
		vec3 relay=(stock-vec3(-.565,1.205,1.442))*vec3(2.57,2.84,4.44);
		fill+=vec3(.324,.303,.257)*exp(-dot(relay,relay));
		emission+=electricity*(base+.025)*(fill+arc_tint*rim*.484*sqrt(gain));
	}
	NORMAL=normalize(NORMAL-vec3(dFdx(bump),dFdy(bump),.0)*strength);
	if(OUTPUT_IS_SRGB){
		if(kind!=9. && kind!=12.)base=.789*pow(max(vec3(.0),base),vec3(.513));
		emission=.618*pow(max(vec3(.0),emission),vec3(.725));
	}
	ALBEDO=max(vec3(.002),base);
	EMISSION=emission;
	ROUGHNESS=clamp(rough,.073,.957);
	METALLIC=clamp(metal,.0,.919);
}
