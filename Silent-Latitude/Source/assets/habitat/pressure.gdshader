shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D weather : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D legends : source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D loci : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 footprints[12];
uniform int layer=0;
uniform float power=1.;
uniform float luminous_gain=1.;
varying vec3 pos;
varying vec3 local_normal;
void vertex(){
	pos=VERTEX;
	local_normal=NORMAL;
}
float sat(float x){return clamp(x,.0,1.);}
float line(float x,float c,float w,float a){return 1.-smoothstep(w-a,w+a,abs(x-c));}

void fragment(){
	vec3 tint=COLOR.rgb;
	vec3 n=normalize(NORMAL);
	vec3 base=normalize(local_normal);
	vec3 glow=vec3(.0);
	float metal=.04;
	float rough=.49;
	float ao=COLOR.a;
	float bump=.069;
	float s=UV2.y;
	int kind=int(round(UV2.x));
	
	vec2 map=vec2(pos.x*.802+pos.z*.693,pos.y*.848+pos.z*.227-pos.x*.246);
	vec3 wet=texture(weather,map*.759).rgb;
	vec3 dust=texture(weather,map*2.926+vec2(.422,.916)).rgb;
	float coat=sat(.721*wet.x+.226*dust.x);
	float stain=smoothstep(.49,.844,coat);
	float grain=.624*wet.y+.371*dust.z;
	float edge=smoothstep(.769,.946,wet.g+.338*(dust.z-.43)+s*.13);
	float hair=smoothstep(.78,.938,dust.y+.116*(wet.x-.43));
	float deep_oxide=smoothstep(.563,.881,wet.r+.134*wet.g-.057*wet.b);
	float interior=1.-smoothstep(2.989,3.23,abs(pos.x));
	interior*=1.-smoothstep(3.43,3.74,pos.y);
	interior*=smoothstep(11.245,11.691,pos.z)*(1.-smoothstep(28.836,29.614,pos.z));
	if(layer==1){
		tint=texture(legends,UV).rgb;
		if(OUTPUT_IS_SRGB)tint=pow(tint,vec3(2.2));
		tint*=.903+.127*wet.z-.171*stain;
		tint=mix(tint,vec3(.211,.239,.234),.231*hair);
		glow=tint*(.039+power*(UV2.x+.069*interior));
		rough=.497;
		bump=.011;
	} else if(kind==5){
		// Ceramic lamp diffuser, in the amber, warm white and cyan circuits.
		glow=tint*power*s*1.107*luminous_gain;
		rough=.227;
		bump=.006;
		tint*=.646;
	} else if(kind<=1){
		float iron=float(kind==1);
		float patina=clamp(.162+.924*s+.562*(1.-interior),.1,1.);
		float scars=clamp((edge*.724+.161*hair)*patina,.0,.879);
		tint*=.821+.258*grain+.109*dust.r;
		float long_run=smoothstep(.352,.771,texture(weather,vec2((pos.z+pos.x)*.721,pos.y*.277)).r);
		float bloom=stain*.291+deep_oxide*.193+.238*long_run;
		tint*=1.-bloom*(1.-interior)*.372;
		tint*=1.-patina*(.234*stain+.171*(1.-ao));
		vec3 under=mix(vec3(.079,.109,.12),vec3(.178,.067,.023),deep_oxide);
		tint=mix(tint,under,scars);
		float wear=stain*.109*patina;
		rough=mix(.454,.313,iron)+.211*(dust.x-.49)+wear;
		metal=mix(.112,.718,iron)+.121*scars;
		bump=.071+.147*patina;
	} else if(kind==2||kind==11){
		float groove=.0;
		if(kind==11){
			float phase=UV.y*827.38;
			groove=.5+.5*cos(phase)*(1.-smoothstep(.3,3.,fwidth(phase)));
		}
		tint*=.699+.441*wet.y+.364*groove;
		rough=.638-.129*groove;
		bump=.118;
	} else if(kind==3||kind==8){
		vec2 xy=(kind==3?UV:map)*vec2(381.,476.);
		vec2 clear=1.-smoothstep(vec2(.064),vec2(.724),fwidth(xy));
		vec2 woven=sin(xy*6.28318)*clear;
		float thread=.537*woven.x+.418*woven.y;
		tint*=.737+.396*wet.r+.131*dust.g+.104*thread;
		if(s>.99&&kind==3){
			vec2 repeat0=fract(UV*vec2(6.341,5.42));
			float tartan=(line(repeat0.x,.08,.028,.01)+line(repeat0.y,.08,.028,.01));
			tint*=1.+.124*tartan;
			tint*=.963+.044*cos(UV.y*121.);
		}
		bump=kind==3?.241:.162;
		rough=kind==3?.891:.573;
	} else if(kind==4){
		tint*=.893+.194*dust.x;
		rough=.274+.113*stain;
		bump=.028;
	} else if(kind==6){
		vec2 cell=pos.xz*vec2(19.7,27.03);
		cell.x+=.5*mod(floor(cell.y),2.);
		vec2 a=fract(cell)-.5;
		float aware=1.-smoothstep(.183,.8,max(fwidth(cell.x),fwidth(cell.y)));
		float h=.617*aware*line(a.x,.0,.327,.048)*line(a.y,.0,.112,.031);
		tint*=.677+.489*wet.x+.124*dust.g+.344*h;
		rough=.637+.162*dust.x-.076*h;
		n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(.0,.0,h*a.y*2.19));
		bump=.133;
	} else if(kind==7){
		rough=.161;
		metal=.334;
		bump=.024;
		float rim=pow(1.-sat(dot(n,VIEW)),3.);
		glow=vec3(.13,.21,.247)*rim;
	} else if(kind==9||kind==10){
		rough=kind==9?.713:.351;
		tint*=.776+.296*wet.r+.131*dust.z;
		bump=.077;
	} else if(kind==12){
		vec2 holes=map*111.;
		float o=length(fract(holes)-.5);
		float blur=clamp(length(fwidth(holes))*.427,.014,.62);
		tint*=.319+.731*smoothstep(.272-blur,.271+blur,o);
		rough=.531;
		metal=.52;
	}
	vec3 tangent=normalize(cross(abs(base.y)<.892?vec3(.0,1.,.0):vec3(.0,.0,1.),base));
	vec2 hn=.781*(wet.gb-.5)+.528*(dust.gb-.5);
	n=normalize(n+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(tangent*hn.x+cross(base,tangent)*hn.y)*bump);
	// Hard contact under moving shoes and slowly widening penumbrae below fittings.
	float lod=1.-smoothstep(.016,.611,pos.y);
	float floor0=lod;
	if(layer==0&&pos.y<.106&&pos.z>11.03&&base.y>.41){
		vec2 q=clamp((pos.xz-vec2(-3.194,11.))/vec2(6.388,18.61),vec2(.005),vec2(.995));
		vec3 shade=texture(loci,q*vec2(.5,1.)).rgb;
		float soft=max(.159,1.-.401*shade.r-.518*shade.g-.446*shade.b);
		float boot=0.;
		if(abs(pos.x)<2.03){
			for(int j=0;j<12;j++){
				vec4 sole=footprints[j];
				vec2 d=pos.xz-sole.xy;
				float d2=dot(d,d);
				if(d2<.361&&sole.w>.0001){
					vec2 along=vec2(cos(sole.z),sin(sole.z));
					vec2 depth=vec2(dot(vec2(-along.y,along.x),d),dot(along,d));
					vec2 strip=max(abs(depth)-vec2(.029,.081),vec2(.0));
					float shadow=exp(-dot(strip,strip)*278.1);
					float fade=exp(-d2*22.37);
					boot+=sole.w*(.771*shadow+.458*fade);
				}
			}
		}
		soft*=max(.134,1.-.927*boot);
		tint*=soft;
		ao*=sqrt(soft);
		metal*=.67+.33*soft;
		rough+=.104*(1.-soft);
	}
	if(layer==0&&kind==4&&abs(pos.y-.852)<.004&&base.y>.5&&pos.z>25.31&&pos.z<27.23){
		vec2 q=clamp((pos.xz-vec2(1.228,25.302))/vec2(.937,1.944),vec2(.006),vec2(.994));
		vec3 shade=texture(loci,vec2(.5,.0)+q*vec2(.5,.666667)).rgb;
		float dark=max(.096,1.-.614*shade.r-.564*shade.g-.451*shade.b);
		tint*=dark;
		ao*=sqrt(dark);
		rough+=.238-.086*dark;
	}

	if(layer==0&&kind!=5){
		tint*=.766+.234*ao;
		vec3 bounce=mix(vec3(.071,.086,.091),vec3(.127,.087,.042),smoothstep(16.,24.,pos.z));
		glow+=bounce*tint*ao*power*interior*(.633+.412*max(.0,base.y));
		rough+=.041*floor0;
	}
	NORMAL=n;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(tint,vec3(.0)),vec3(.454545)):tint;
	ROUGHNESS=clamp(rough,.072,.943);
	METALLIC=metal;
	AO=ao;
	AO_LIGHT_AFFECT=.291;
	EMISSION=glow;
}
