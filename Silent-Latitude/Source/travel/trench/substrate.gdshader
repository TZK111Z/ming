shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Four seamless measured-scale fields: split stone, fine silt, iron and ice.
uniform sampler2D silicates : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D refract : filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
uniform vec3 silt : source_color = vec3(.449,.427,.36);
uniform vec3 bedrock : source_color = vec3(.268,.285,.288);
uniform vec3 sediment : source_color = vec3(.37,.268,.172);
uniform vec3 water_tone : source_color = vec3(.12,.347,.417);
uniform float season = .4;
uniform float survey_time = .0;
uniform float lamp = 1.;
uniform float clarity = 1.;
uniform vec3 ping = vec3(0.);
uniform float ring = -8.;
uniform float ping_energy = .0;

varying vec3 world;
varying vec3 slope;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),
		dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),
		dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
	slope=normalize(mat3(MODEL_MATRIX)*(NORMAL/max(vec3(.00001),axis)));
}

vec4 planed(vec3 p,vec3 w){
	return texture(silicates,p.yz)*w.x+texture(silicates,p.xz)*w.y+texture(silicates,p.xy)*w.z;
}

vec3 surface_normal(vec3 n,vec3 p,float delta,float strength){
	vec3 px=dFdx(p);
	vec3 py=dFdy(p);
	vec3 ax=cross(py,n);
	vec3 ay=cross(n,px);
	float det=dot(ax,px);
	vec3 g=sign(det)*(dFdx(delta)*ax+dFdy(delta)*ay);
	float cut=1.-smoothstep(.036,.129,max(length(px),length(py)));
	g*=cut*strength/max(abs(det),.0000001);
	float r=length(g);
	return normalize(n-g/max(1.,r*1.05));
}

void fragment(){
	vec3 dir=normalize(slope);
	vec3 uv=world*.228;
	uv.y*=1.64;
	uv.x+=uv.y*.34;
	uv.y+=uv.z*.187;
	vec3 w=abs(dir);
	w*=w; w*=w;
	w/=max(dot(w,vec3(1.)),.001);
	vec4 field=planed(uv,w);
	vec4 micro=planed(uv*4.147+vec3(.12,.4,.63),w);
	vec4 band=planed(uv*.292+vec3(.36,.08,.24),w);
	vec3 base=vec3(.0);
	vec3 glow=vec3(.0);
	float rough=.721;
	float metal=.036;
	float depth=0.;
	float amount=.024;
	float occlude=1.;
	vec2 wb=world.xz+world.y*vec2(.132,.271);
	vec4 refr=texture(refract,wb*.087+survey_time*vec2(.012,-.006));
	vec4 ref2=texture(refract,(wb.yx*.097+survey_time*vec2(-.008,.009))+refr.zw*.071);
	float pattern=refr.r*ref2.g+ref2.r*refr.g;
	float shimmer=smoothstep(.19,.82,pattern)*season*max(.0,dir.y);
	if(kind==3 || kind==4){
		// A trapped air layer breaks up the blue light below shore ice.
		float crystal=field.a*.62+band.a*.28+micro.a*.10;
		float hair=smoothstep(.567,.808,field.a*.812+micro.a*.188);
		float wave=refr.b*.55+ref2.a*.45;
		if(kind==4){
			base=mix(vec3(.034,.162,.243),vec3(.286,.489,.52),smoothstep(.359,.746,crystal*.58+wave*.42));
			glow=base*(.106+wave*.637)*(1.19-.48*hair);
			glow+=vec3(.33,.487,.623)*smoothstep(.47,.837,wave)*.336;
		} else {
			base=mix(vec3(.039,.161,.22),vec3(.551,.701,.73),smoothstep(.22,.82,crystal+.091*dir.y));
			glow=base*(.072+.11*wave+.065*hair);
		}
		float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.9);
		glow+=vec3(.051,.117,.138)*edge;
		rough=.214+.414*hair;
		depth=crystal+.097*micro.r;
		amount=.028;
	} else {
		float pitting=field.r*.76+micro.r*.24;
		float iron=smoothstep(.49,.795,band.b*.53+field.b*.37+.107*micro.b);
		float striation=sin((uv.y+.076*field.r+.031*micro.b)*73.);
		float tone=clamp(.593+1.617*(pitting-.413)+.526*(band.r-.558)+.054*striation,.124,2.);
		vec3 stone=mix(bedrock,sediment,iron*(kind==2?.82:.469))*tone;
		float geo=kind==0 ? .751+COLOR.r*.37 : .6+COLOR.r*1.61;
		stone*=geo;
		if(kind==2){
			stone*=.614;
			stone=mix(stone,vec3(.263,.127,.041)*tone,smoothstep(.46,.73,field.b+micro.g*.121)*.57);
			metal=.324*iron;
		}
		float powder=smoothstep(.48,.911,dir.y+.313*(field.g-.49)+.343*(band.g-.52));
		if(kind!=0)powder*=.63;
		float sediment_height=field.g*.43+band.g*.47+micro.g*.1;
		float tint_shift=sediment_height-.42;
		vec3 sand=silt*(.829+1.27*tint_shift+.121*(micro.r-.5)+.308*(micro.g-.47));
		sand=mix(sand,stone,smoothstep(.38,.879,band.b)*.47);
		float pebbles=smoothstep(.79,.886,field.g+.13*micro.g);
		base=mix(stone,sand,powder*(1.-.653*pebbles));
		base*=.91+.184*micro.b;
		depth=mix((field.r+.211*micro.r+.146*field.b),field.g+.24*micro.g,powder);
		rough=.539+.271*micro.r+.098*powder;
		amount=mix(.049,.018,powder);
		occlude=clamp(.43+.907*depth,.35,1.);
		if(kind==0)occlude*=COLOR.g;
		glow=base*(.012+.038*season+.674*shimmer)*vec3(.38,.853,1.07);
		if(kind==2)glow+=vec3(.034,.012,.002)*pow(iron,3.)*season;
	}
	float front=abs(distance(world,ping)-ring);
	float strip=(1.-smoothstep(.0,.48,front))*ping_energy;
	glow+=vec3(.017,.163,.187)*strip*(.45+field.g);
	base*=.947+.146*shimmer;
	NORMAL=surface_normal(NORMAL,VERTEX,depth,amount*clarity);
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.076,.989);
	AO=occlude;
	AO_LIGHT_AFFECT=.27;
	SPECULAR=.363;
	EMISSION=glow*occlude;
}

