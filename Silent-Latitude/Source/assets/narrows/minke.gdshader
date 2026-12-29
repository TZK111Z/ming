shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// A centreline sample contains height, longitudinal position and a unit
// tangent in the sagittal plane. The fin roots follow the same moving frame.
uniform vec4 spine[35];
uniform vec4 muscle = vec4(0.0);
uniform vec4 water = vec4(0.,0.,-1.,0.);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float eyelight;
varying float ridges;
varying float nostril;
varying float above;
varying vec2 mantle;

vec2 turn(vec2 v, float a) {
	float c=cos(a), s=sin(a);
	return vec2(c*v.x-s*v.y,s*v.x+c*v.y);
}
vec2 tilt(vec2 v, vec2 cs) {
	return vec2(cs.x*v.x-cs.y*v.y,cs.y*v.x+cs.x*v.y);
}
void vertex(){
	vec3 p=VERTEX;
	float station=p.z+3.4;
	float sample_at=station;
	float kind=floor(UV2.x+.5);
	float u=clamp(UV2.y,0.,1.);
	float side=sign(p.x);
	ridges=(kind<.5)?u:0.;
	eyelight=(kind==4.)?.8+.2*u:0.;
	nostril=(kind==5.)?u:.0;
	mantle=vec2(station,abs(p.x)+.56*(.72-p.y));
	if(kind==1.){
		// The foreflippers paddle on dive entry and rotate in their sockets.
		vec3 hinge=vec3(.525*side,-.237,-.837);
		vec3 d=p-hinge;
		float weight=smoothstep(.05,.35,u);
		float feather=weight*(muscle.y+.06*side*muscle.z);
		float wave=weight*(side*muscle.x+.069*muscle.z);
		d.yz=turn(d.yz,feather);
		d.xy=turn(d.xy,wave);
		NORMAL.yz=turn(NORMAL.yz,feather);
		NORMAL.xy=turn(NORMAL.xy,wave);
		p=d+hinge;
		sample_at=mix(p.z+3.4,2.55,weight*.89);
	}else if(kind==2.){
		// Elastic trailing edge. The splayed tips follow the stock with lag.
		float dx=abs(p.x);
		float v=muscle.z*.096*dx*dx;
		p.y+=v;
		NORMAL.xy=turn(NORMAL.xy,muscle.z*.18*p.x);
		sample_at=min(7.67,station);
	}else if(kind==3.){
		sample_at=mix(station,5.336,u*.85);
	}else if(kind==5.){
		float q=clamp((station-1.686)/.111,-1.,1.);
		float centre=.036+.023*q+.008*(1.-q*q);
		p.x=mix(p.x,centre*side,muscle.w*u*.75);
		p.y-=.012*muscle.w*u;
	}
	float idx=clamp(sample_at*4.,0.,33.9999);
	int i=int(floor(idx));
	vec4 span=mix(spine[i],spine[i+1],fract(idx));
	vec2 cs=normalize(span.zw);
	p.yz=span.xy+tilt(vec2(p.y,p.z+3.4-sample_at),cs);
	NORMAL.yz=tilt(NORMAL.yz,cs);
	VERTEX=p;
	above=-1.;
	if(water.z>=.0){
		vec3 w=(MODEL_MATRIX*vec4(p,1.)).xyz;
		float a=water.y;
		float level=.142*sin(dot(w.xz,vec2(.832,-.554))*.42+a*1.84);
		level+=.083*sin(dot(w.xz,vec2(.227,.974))*.804+a*2.62);
		level+=.041*sin(dot(w.xz,vec2(.960,.28))*1.76+a*3.253);
		above=w.y-(water.w+water.z*level);
	}
}

void fragment(){
	vec3 scale=texture(grain,UV*vec2(1.23,1.87)).rgb;
	vec3 pores=texture(grain,UV*vec2(5.33,6.31)+vec2(.21,.31)).rgb;
	float spot=smoothstep(.746,.971,scale.r+.12*(pores.g-.5));
	float rub=smoothstep(.764,.991,pores.b+.16*(scale.g-.5));
	float cloud=scale.r*.13+scale.g*.095+pores.r*.09+pores.g*.074+scale.b*.045;
	vec3 pigment=COLOR.rgb*(.808+cloud)+vec3(.010,.015,.016)*(spot*.75+rub*.43);
	float eye=step(.7,eyelight);
	// An area exposed to air first carries a continuous sheet of water.
	// The film breaks into fine streaks down each flank as the back rolls by.
	float exposed=smoothstep(-.094,.052,above);
	vec2 flow=vec2(mantle.y*.734-water.x*.429,mantle.x*.591);
	vec3 sheet=texture(grain,flow+vec2(.027,.008)*(scale.r-.5)).rgb;
	vec3 fleck=texture(grain,flow.yx*vec2(3.624,3.73)+vec2(.013,.268)*water.x).rgb;
	float streak=smoothstep(.633,.92,sheet.b+.14*(sheet.r-.5));
	float beading=smoothstep(.72,.98,fleck.g+.22*(fleck.r-.5));
	float salt=(1.-smoothstep(.004,.084,abs(above-.009)))*smoothstep(.532,.807,fleck.r*.63+sheet.g*.71);
	float wet=(.153+.108*scale.g+.048*pores.r+.039*ridges);
	wet=mix(wet,.085+.069*sheet.g+.04*streak+.07*beading,exposed);
	ROUGHNESS=mix(wet,.079,eye);
	SPECULAR=mix(.572+.171*exposed,.79,eye);
	CLEARCOAT=.66*exposed;
	CLEARCOAT_ROUGHNESS=.096+.087*streak;
	ALBEDO=mix(pigment,COLOR.rgb,eye);
	ALBEDO*=1.-nostril*.34;
	ALBEDO=mix(ALBEDO,vec3(.638,.709,.747),.39*salt);
	// A tiny derivative-based perturbation avoids importing tangent frames
	// at the throat pleats and across the mirrored skin seam.
	vec3 sx=dFdx(VERTEX);
	vec3 sy=dFdy(VERTEX);
	vec3 r1=cross(sy,NORMAL);
	vec3 r2=cross(NORMAL,sx);
	float det=dot(sx,r1);
	float height=.00043*pores.r+.00036*pores.g+.00021*scale.b+.00119*scale.g;
	height+=exposed*(.00142*sheet.g+.00086*sheet.b+.00092*beading+.00054*streak);
	vec3 grad=(dFdx(height)*r1+dFdy(height)*r2);
	NORMAL=normalize(max(abs(det),1e-9)*NORMAL-sign(det)*grad*(1.-eye));
	float glaze=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	RIM=.035+.039*glaze+.085*exposed;
	RIM_TINT=.34;
	EMISSION=vec3(.002,.003,.004)*glaze+vec3(.204,.238,.25)*smoothstep(.96,.999,eyelight);
	EMISSION+=vec3(.027,.046,.066)*(salt+exposed*(pow(glaze,2.34)+.28*beading+.092*streak));
	if(OUTPUT_IS_SRGB){
		ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.454545));
		EMISSION=pow(EMISSION,vec3(.564));
	}
}
