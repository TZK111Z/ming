shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D weather : filter_linear_mipmap_anisotropic,repeat_enable;
uniform int metal=0;
varying vec3 p;
varying vec3 N;
void vertex(){p=VERTEX;N=NORMAL;}
void fragment(){
	vec3 c=COLOR.rgb;
	vec2 tile=vec2(p.x+.786*p.z,p.y-.337*p.z+.293*p.x);
	vec3 moist=texture(weather,tile*.981).rgb;
	vec3 buff=texture(weather,tile*3.61).rgb;
	float spot=smoothstep(.526,.892,moist.r+.293*(buff.b-.4));
	float scratch=smoothstep(.753,.955,moist.g+.119*(buff.g-.42));
	float pit=smoothstep(.528,.898,.513*moist.r+.551*buff.r);
	float worn=clamp(.42*pit+.623*scratch,.0,.71);
	float surface=.442;
	float m=.116;
	vec3 light=vec3(.0);
	if(metal==0){
		c*=.892+.189*moist.b-.163*spot+.244*buff.b;
		c=mix(c,vec3(.173,.143,.124),worn*.563);
		m+=worn*.473;
		surface+=.189*spot-.122*scratch;
	} else if(metal==1){
		c*=1.056-.202*spot+.144*buff.g;
		c=mix(c,vec3(.124,.073,.033),.296*pit);
		surface=.303+.204*spot-.077*scratch;
		m=.719-.137*pit;
	} else if(metal==2){
		c*=.989+.102*buff.b-.217*pit;
		surface=.377+.091*spot;
		light=vec3(.562,.168,.019)*(.833+.373*moist.b-.244*pit);
	} else {
		// Ground bright, with a directional grain across the witness inlay.
		float grind=texture(weather,vec2(p.x*2.785,p.y*9.669)).g;
		c=vec3(.668,.749,.772)*(.706+.317*grind+.261*buff.b-.104*spot);
		m=.734;
		surface=.23+.187*grind-.084*scratch;
		light=c*.472;
	}
	vec3 axis=normalize(cross(abs(N.y)<.911?vec3(.0,1.,.0):vec3(.0,.0,1.),N));
	vec2 grains=.58*(moist.gb-.5)+.42*(buff.gb-.5);
	float bump=metal>=2?.025:.151;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(axis*grains.x+cross(N,axis)*grains.y)*bump);
	ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
	ROUGHNESS=surface;
	METALLIC=m;
	EMISSION=light;
}
