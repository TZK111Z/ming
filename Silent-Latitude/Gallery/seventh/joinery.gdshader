shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D rub:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D water:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float power=1.;
uniform float hour=0.;
uniform float cold=.71;
varying vec3 v;
void vertex(){v=VERTEX;}
void fragment(){
	float k=floor(UV2.x*16.);
	float wear=clamp(UV2.y,0.,1.);
	vec3 a=texture(rub,UV*.735).rgb;
	vec3 b=texture(water,UV*2.57+.211).rgb;
	vec3 c=texture(water,UV*.29).rgb;
	vec3 base=COLOR.rgb;
	float grime=clamp(c.r*.3+b.g*.091+a.b*.46,.0,1.);
	float pits=smoothstep(.542,.842,b.g*.45+a.r*.55);
	float rings=b.g;
	float metal=.082;
	float gloss=.461+.231*grime;
	float scratch=smoothstep(.761,.924,a.r*.426+c.b*.315+b.b*.261+.203*wear);
	vec3 glow=vec3(.0);
	float contrast=.12;
	if(k<.5){
		base*=1.21-.464*grime-.225*pits;
		base=mix(base,vec3(.088,.077,.069),scratch);
		metal=mix(.096,.837,scratch);
		gloss+=.092*scratch;
	}else if(k<1.5){
		metal=.886-.449*pits;
		gloss=.246+.273*grime+.078*b.r;
		base*=1.13-.53*grime;
		base+=vec3(.142,.096,.057)*pits;
	}else if(k<2.5){
		metal=.0;
		gloss=.593+.214*grime;
		base*=1.24-.535*grime+.781*scratch;
	}else if(k<3.5){
		vec2 strand=cos(UV*vec2(1246.,1329.)+c.r*4.);
		vec2 mask=smoothstep(vec2(1.),vec2(9.),fwidth(UV)*vec2(1246.,1329.));
		float stitch=dot(strand,vec2(.5)*(1.-mask));
		base*=1.196+.17*stitch-.473*grime+.239*scratch;
		metal=.0;
		gloss=.725;
		rings+=stitch*.12;
	}else if(k<4.5){
		gloss=.134;
		metal=.519;
		contrast=.02;
	}else if(k<8.5){
		float p=mix(cold,power,step(7.5,k));
		if(k<6.5)p=power*(.858+.124*sin(hour*4.+v.y*55.));
		glow=base*p*(k<7.5?1.54:4.57);
		contrast=.022;
		gloss=.21;
		base*=.457;
	}else if(k<10.5){
		vec2 coord=vec2(UV.x*.195,UV.y*1.229);
		float q=texture(rub,coord).b*.62+texture(water,coord*1.26).r*.26;
		float direction=cos(coord.y*563.+q*11.);
		float core=cos(coord.y*107.+27.13*q+.7*direction);
		float grain=direction*.405+core*.59;
		float swell=cos(coord.y*26.+6.*q);
		base*=.781+.383*q+.115*grain+.166*swell+.156*scratch;
		rings+=grain*.146;
		metal=.06;
		gloss=.283+.253*grime+.067*grain+.133*scratch;
	}else{
		base*=1.121-.177*grime+.062*b.g;
		gloss=.714;
		metal=.0;
		contrast=.071;
	}
	NORMAL=normalize(NORMAL-vec3(dFdx(rings),dFdy(rings),0.)*contrast);
	if(OUTPUT_IS_SRGB){base=pow(base,vec3(.53))*.826;glow=pow(glow,vec3(.73))*.77;}
	ALBEDO=max(vec3(.001),base);
	EMISSION=glow;
	METALLIC=metal;
	ROUGHNESS=clamp(gloss,.055,.876);
}
