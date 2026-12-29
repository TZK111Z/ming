shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D rub:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 line_color:source_color=vec3(1.,.471,.164);
uniform vec3 face_color:source_color=vec3(.158,.199,.214);
uniform vec3 horizon:source_color=vec3(.38,.41,.42);
uniform vec3 strip_color:source_color=vec3(.453,.872,.944);
uniform float shadow_power=.56;
uniform vec3 foot=vec3(.17,.12,0.);
uniform float strip_power=1.;
uniform float ground=0.;
varying vec3 p;
float band(float v,float ref,float half_w){
	float aa=clamp(fwidth(v)*.49,.00009,.05);
	return 1.-smoothstep(half_w-aa,half_w+aa,abs(v-ref));
}
void vertex(){
	p=VERTEX;
}
void fragment(){
	vec3 a=texture(rub,p.xz*.69).rgb;
	vec3 b=texture(rub,p.zx*3.32).rgb;
	float r=length(p.xz);
	float th=atan(p.x,p.z)*.1591549431+.5;
	float division=abs(fract(th*120.+.5)-.5);
	float longdiv=abs(fract(th*12.+.5)-.5);
	float angle=abs(fract(th*4.+.5)-.5);
	float highlight=band(r,.817,.00127)*.75+band(r,.93,.0009);
	float hash=band(r,.859,.0113)*band(division,0.,.043);
	hash+=band(r,.853,.024)*band(longdiv,0.,.012);
	float label=band(r,.874,.025)*band(angle,.0,.0063);
	float tape=band(r,.944,.0056)*band(angle,.0,.068);
	float dash=band(r,.943,.0075)*band(angle,.073,.002);
	float groove=band(r,.793,.0048)+band(r,.913,.0028)+band(r,.98,.0055);
	groove+=.323*band(longdiv,.0,.0028)*smoothstep(.787,.793,r);
	float rim=band(r,.973,.0028)*step(.027,longdiv);
	float radial=smoothstep(.228,.864,r);
	float coarse=a.r*.61+a.g*.29+b.g*.23-.5;
	float ring_noise=sin(r*689.2+b.g*.56)*.5+.5;
	vec3 grey=face_color*(.914+.366*coarse+.028*ring_noise);
	grey=mix(grey,face_color*1.41,smoothstep(.777,.791,r));
	grey=mix(grey,vec3(.143,.161,.168),band(r,.961,.008));
	grey*=1.-.72*clamp(groove,.0,1.);
	grey=mix(grey,vec3(.313,.374,.412),clamp(hash*.69+highlight*.76,.0,1.));
	grey=mix(grey,line_color,clamp(label*.886+tape+dash,.0,1.));
	float pebble=clamp(a.r*a.r*.6+b.g*.25,.0,1.);
	grey*=.91+.37*pebble;
	vec2 contact=(p.xz-vec2(0.,foot.z))/max(foot.xy,vec2(.001));
	float dark=exp(-dot(contact,contact)*.866);
	float weight=clamp(dark*shadow_power,.0,.95);
	vec3 glow=strip_color*strip_power*rim*.694;
	float gloss=.375+.123*coarse+.074*b.g;
	float metal=.399+.166*radial;
	gloss=gloss+.095;
	if (ground>.5){
		float seam=band(abs(fract(p.x+.5)-.5),.0,.002)+band(abs(fract(p.z+.5)-.5),.0,.002);
		grey=face_color*(.81+.26*coarse-.19*seam);
		gloss=.49+.139*coarse;
		metal=.372;
		weight=1.-smoothstep(.864,1.17,r);
		float fog=1.-exp(-.056*pow(max(.0,r-.971),1.17));
		grey*=1.-fog;
		metal*=1.-fog;
		gloss=mix(gloss,1.,fog);
		glow=horizon*.54*fog;
	}
	vec2 gr=vec2(dFdx(b.g),dFdy(b.g))*.04;
	NORMAL=normalize(NORMAL-vec3(gr,0.));
	SPECULAR=.27;
	ALBEDO=grey*.834*(1.-weight);
	EMISSION=glow;
	AO=1.-weight;
	AO_LIGHT_AFFECT=.57;
	ROUGHNESS=clamp(gloss,.1,1.);
	METALLIC=metal;
}
