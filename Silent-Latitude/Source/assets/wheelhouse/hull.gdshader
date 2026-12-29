shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D weather : filter_linear_mipmap_anisotropic,repeat_enable;
uniform int metal=0;
varying vec3 p;
varying vec3 N;
uniform bool sliding;
uniform float link;
varying float repeater;
void vertex(){
	p=VERTEX;
	N=NORMAL;
	repeater=.0;
	// Four analogue test strips on the non-pilot hull are free-standing.
	// Rehouse the same geometry above the ROV video bezel.
	if(sliding&&metal==3&&abs(p.z+1.769)<.0002&&p.y>2.166&&p.y<2.331){
		repeater=1.;
		VERTEX=vec3(.014-.319*p.x,2.923+.178*(p.y-2.175),2.4229);
		NORMAL=vec3(.0,.0,-1.);
		N=NORMAL;
	}
	if(sliding&&p.y>1.251&&p.y<2.67){
		float side=sign(p.x);
		if(abs(p.z+1.298)<.378&&(abs(p.x-.52)<.329||abs(p.x+.72)<.329)){
			VERTEX.x+=side*.265+.1;
			VERTEX.z+=1.054;
		} else if(abs(abs(p.x)-.741)<.329&&(abs(p.z-.52)<.383||abs(p.z-1.8)<.383)){
			VERTEX.x+=side*.171;
			VERTEX.z+=p.z<1.12?.14:-.19;
		}
	}
}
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
		surface=.374+.204*spot-.077*scratch;
		m=.619-.137*pit;
	} else if(metal==2){
		vec2 d=p.xz*vec2(17.,23.);
		d.x+=.5*mod(floor(d.y),2.);
		float v=length((fract(d)-.5)*vec2(.71,1.72));
		c*=.738+.332*moist.x+.211*(1.-smoothstep(.211,.273,v));
		surface=.519+.203*buff.b;
		m=.191;
	} else {
		surface=.116+.126*spot;
		m=.509;
		float fres=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		light=vec3(.043,.109,.156)*fres+.02*c;
	}
	vec3 axis=normalize(cross(abs(N.y)<.911?vec3(.0,1.,.0):vec3(.0,.0,1.),N));
	vec2 grains=.58*(moist.gb-.5)+.42*(buff.gb-.5);
	float bump=metal>=2?.025:.151;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(axis*grains.x+cross(N,axis)*grains.y)*bump);
	ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
	ROUGHNESS=surface;
	METALLIC=m;
	EMISSION=light+repeater*(.082+link)*vec3(.051,.547,.423);
}
