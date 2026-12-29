shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying float skin;
varying float glint;
varying float rays;
varying float scales;
varying float morph;
varying float fin;
varying float dorsal;

void vertex(){
	float phase=6.283185*INSTANCE_CUSTOM.x;
	float effort=INSTANCE_CUSTOM.y;
	morph=INSTANCE_CUSTOM.z;
	float sweep=INSTANCE_CUSTOM.w*2.-1.;
	float part=floor(UV2.x+.5);
	float tag=clamp(UV2.y,0.,1.);
	skin=1.-step(.5,part);
	glint=(part==3.)?tag:.0;
	fin=(part==1. || part==2. || part==6.)?1.:.0;
	rays=(part==2.)?18.:((part==6.)?7.:10.);
	scales=skin*tag;
	dorsal=1.-smoothstep(.33,.611,UV.y);
	vec3 p=VERTEX;
	float u=clamp((p.z+.114)/.254,.0,1.);
	float swing=phase-5.94*u;
	float amount=effort*(.0027*exp(-2.95*u)+.0248*pow(u,2.38));
	float slope=effort*(-.007965*exp(-2.95*u)+.059024*pow(u,1.38))*sin(swing)-amount*5.94*cos(swing);
	float turn=atan(slope/.254)+.132*sweep*u;
	float c=cos(turn), s=sin(turn);
	if(part==6.){
		p.x+=sign(p.x)*.0041*tag*tag*cos(phase-.61);
		p.y+=.0036*tag*tag*sin(phase-.61);
	}
	p.xz=vec2(amount*sin(swing)+.012*sweep*u*u+c*p.x,p.z-s*p.x-.00616*pow(u,5.)*effort*effort);
	NORMAL.xz=vec2(c*NORMAL.x+s*NORMAL.z,-s*NORMAL.x+c*NORMAL.z);
	VERTEX=p;
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 grain_a=texture(grain,UV*vec2(2.71,.852)).rgb;
	vec3 grain_b=texture(grain,UV*vec2(7.1,1.53)+vec2(morph,.0)).rgb;
	float f=length(fwidth(UV));
	float fine=1.-smoothstep(.0042,.029,f);
	float rows=UV.y*34.;
	vec2 cells=vec2(UV.x*109.+.5*mod(floor(rows),2.),rows);
	vec2 p=fract(cells)-.5;
	float arc=p.x+.79*p.y*p.y;
	float rim=1.-smoothstep(.036,.167,abs(arc-.276));
	float spot=smoothstep(.603,.799,grain_a.g*.64+grain_b.r*.617);
	float tone=1.+skin*(.27*(grain_b.g-.5)+.172*(grain_a.r-.5)-.363*spot*dorsal);
	tone+=fine*scales*(.142*rim-.094*step(.338,arc));
	tone+=fin*.17*cos(6.283185*rays*UV.x)*(1.-smoothstep(.012,.129,f));
	vec3 flank=COLOR.rgb*tone;
	flank*=mix(vec3(.89,1.,1.08),vec3(1.06,1.013,.871),morph);
	float edge=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	ALBEDO=mix(flank,COLOR.rgb,glint);
	ALBEDO+=vec3(.039,.063,.079)*edge*scales;
	SPECULAR=.543+.267*glint;
	METALLIC=.228*scales;
	ROUGHNESS=mix(.284+.138*grain_a.r+.15*fin,.082,step(.1,glint));
	RIM=.097+.156*scales;
	RIM_TINT=.63;
	BACKLIGHT=ALBEDO*.137*fin;
	EMISSION=ALBEDO*(.008+.014*edge)+vec3(.23,.255,.288)*smoothstep(.91,.998,glint);
	if(OUTPUT_IS_SRGB)ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.454545));
}
