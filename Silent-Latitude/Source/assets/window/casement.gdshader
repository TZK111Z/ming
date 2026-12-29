shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int piece=0;
uniform float moment=0.;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D air : repeat_enable,filter_linear_mipmap;
uniform sampler2D steel : repeat_enable,filter_linear_mipmap;
varying vec3 point;
void vertex(){
	point=VERTEX;
	if(piece==4){
		float flutter=sin(moment*1.415+VERTEX.y*7.736-VERTEX.x*6.7)+.416*sin(moment*3.185+VERTEX.z*14.);
		VERTEX.x+=UV2.y*flutter*.00241;
		VERTEX.y+=UV2.y*flutter*.00121;
	}
}
void fragment(){
	vec3 base=COLOR.rgb;
	vec3 weather=texture(air,point.xy*4.182+point.zy*1.69).rgb;
	float rough=.62;
	float metal=.0;
	vec3 glow=vec3(.0);
	vec3 back=vec3(.0);
	vec3 n=normalize(NORMAL);
	if(piece==0){
		vec3 timber=texture(grain,UV*1.21).rgb;
		float wear=smoothstep(.162,.309,timber.r+.352*weather.y);
		base*=.772+.244*timber.r+.111*weather.b+.074*weather.x;
		base=mix(vec3(.201,.099,.043),base,wear);
		rough=.311+.327*timber.r;
		n=normalize(n+vec3(timber.gb-.5,.0)*.166);
		float vase=max(.0,length(point.xz-vec2(-.355,.112))-.049);
		float flowerpot=max(.0,length(point.xz-vec2(.421,.108))-.073);
		float ao=1.-.792*exp(-min(vase,flowerpot)*46.);
		ao*=.719+.281*smoothstep(.0,.084,abs(point.y-.827));
		base*=ao;
		glow=base*vec3(.061,.041,.029);
	} else if(piece==1) {
		vec3 metal_dust=texture(steel,point.xy*13.654).rgb;
		float patina=smoothstep(.616,.79,metal_dust.g);
		base=mix(base,vec3(.048,.084,.073),patina*.66);
		base*=.843+.317*metal_dust.b;
		metal=.628-.193*patina;
		rough=.232+.239*patina+.165*metal_dust.r;
	} else if(piece==3){
		vec3 turn=texture(air,UV*vec2(.713,7.44)).rgb;
		float rings=.961+.041*sin(368.*UV.y+turn.r);
		float blue=smoothstep(.046,.11,UV.y);
		base=mix(base,vec3(.093,.192,.162),blue*.8);
		base*=rings*(.652+.491*turn.g+.177*weather.r);
		float fleck=smoothstep(.784,.841,weather.g);
		base=mix(base,vec3(.098,.032,.018),fleck*.827);
		float line=1.-smoothstep(.0,.00196,abs(UV.y-.0231));
		line+=1.-smoothstep(.0,.00119,abs(UV.y-.0286));
		base=mix(base,vec3(.138,.064,.028),line*.83);
		base*=.591+.409*smoothstep(.864,.895,point.y);
		rough=.199+.113*turn.r;
	} else if(piece>=4&&piece<=6){
		base*=.669+.313*weather.r+.317*weather.b;
		rough=.419+.198*weather.x;
		if(piece==4){
			float rib=1.-smoothstep(.016,.054,abs(UV.x-.5));
			base*=.972+.384*rib;
		}
		glow=base*vec3(.088,.069,.046);
		back=base*vec3(.857,.83,.627);
	} else {
		vec3 salt=texture(air,UV*vec2(1.,7.)).rgb;
		float water=smoothstep(.051,.112,UV.y+.016*salt.x);
		base*=.781+.376*weather.r+.283*salt.b;
		base*=.68+.32*water;
		base*=.536+.464*smoothstep(.864,.911,point.y);
		rough=.691;
	}
	NORMAL=n;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),base),vec3(.4545)):base;
	EMISSION=glow;
	BACKLIGHT=back;
	SPECULAR=.364;
	METALLIC=metal;
	ROUGHNESS=rough;
}
