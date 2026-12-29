shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
varying float feather;
varying float eye;
varying float bill;
varying float tip;
varying float wingtone;

void pivot(inout vec2 p,inout vec2 n,vec2 origin,float angle){
	float c=cos(angle), s=sin(angle);
	mat2 rot=mat2(vec2(c,s),vec2(-s,c));
	p=origin+rot*(p-origin);
	n=rot*n;
}

void vertex(){
	float phase=INSTANCE_CUSTOM.x*6.2831853;
	float effort=INSTANCE_CUSTOM.y;
	float bank=(INSTANCE_CUSTOM.z-.5)*2.;
	float lean=INSTANCE_CUSTOM.w*2.-1.;
	float kind=floor(UV2.x+.5);
	float span=clamp(UV2.y,0.,1.);
	feather=step(1.5,kind)*(1.-step(4.5,kind));
	eye=(kind==6.)?span:0.;
	bill=(kind==5.)?1.:0.;
	tip=(kind==2.)?span:0.;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	wingtone=smoothstep(.024,.078,abs(p.x))*(1.-step(4.5,kind));
	if(kind>.5 && kind<3.5){
		// From the wrist inwards. Downstroke is open and strong. During
		// recovery the carpus folds and the outer primaries rotate edge-on.
		float side=sign(p.x);
		p.x*=side;
		n.x*=side;
		float r=p.x;
		float lift=max(.0,cos(phase));
		float trim=.069*lean+.046*side*bank;
		float shoulder=effort*(.619*sin(phase)+.062)+trim;
		float elbow=effort*(.719*sin(phase-.22)-.019)+.663*trim;
		float wrist=effort*(.864*sin(phase-.677)+.05-.307*lift)-.387*trim;
		float hand=effort*(.946*sin(phase-.941)+.051-.232*lift)-.53*trim;
		float twist=effort*.214*cos(phase-.33)+.026*lean+.047*bank*side;
		float curl=effort*.203*lift;
		p.y+=.0041*tip*tip*smoothstep(.286,.54,r)*sin(2.*phase+71.3*r)*effort;
		pivot(p.yz,n.yz,vec2(.033,-.041),twist*smoothstep(.057,.345,r));
		pivot(p.xz,n.xz,vec2(.273,-.079),curl*smoothstep(.213,.357,r));
		pivot(p.xy,n.xy,vec2(.413,.013),(hand-wrist)*smoothstep(.344,.486,r));
		pivot(p.xy,n.xy,vec2(.274,.039),(wrist-elbow)*smoothstep(.219,.34,r));
		pivot(p.xy,n.xy,vec2(.145,.022),(elbow-shoulder)*smoothstep(.072,.209,r));
		pivot(p.xy,n.xy,vec2(.027,.016),shoulder*smoothstep(.017,.066,r));
		p.x*=side;
		n.x*=side;
	}else if(kind==4.){
		float fan=span*(.104*effort*sin(phase-.88)+.114*abs(bank)-.043*lean);
		pivot(p.yz,n.yz,vec2(.008,.098),-fan);
		p.x*=1.+span*abs(bank)*.22;
	}else if(p.z<-.055){
		// The eyes stay nearly level and look slightly into a bank.
		float lock=1.-smoothstep(-.093,-.057,p.z);
		pivot(p.xy,n.xy,vec2(.0,.023),-.634*bank*lock);
		pivot(p.xz,n.xz,vec2(.0,-.077),lock*(-.193*bank+.116*lean));
		pivot(p.yz,n.yz,vec2(.024,-.083),lock*(.029*effort*sin(phase-.1)-.049*lean));
	}
	VERTEX=p;
	NORMAL=normalize(n);
}

void fragment(){
	vec2 uv=UV;
	float cross_vane=abs(uv.y*2.-1.);
	float bars=uv.x+.155*cross_vane;
	vec3 down=texture(grain,vec2(uv.y*.735,bars*1.43)+vec2(.31,.16)).rgb;
	float rachis=1.-smoothstep(.007,.045,cross_vane);
	float level=1.-smoothstep(.021,.089,length(fwidth(uv)));
	float vane=(.067*rachis+.117*(down.b-.5)+.022*sin(229.*bars))*level;
	float paper=.948+.099*down.g+.072*(down.r-.5)+feather*vane;
	paper+=(.072*down.b-.036)*(1.-feather);
	vec3 diffuse=COLOR.rgb*paper;
	if(!FRONT_FACING){
		NORMAL=-NORMAL;
		float snow=smoothstep(.08,.4,diffuse.r);
		diffuse=mix(diffuse,vec3(.76,.786,.765),.53*snow*wingtone);
	}
	ALBEDO=diffuse;
	ROUGHNESS=mix(.693+.088*down.r,.416,bill);
	ROUGHNESS=mix(ROUGHNESS,.108,smoothstep(.05,.42,eye));
	SPECULAR=.244+.32*eye+.136*bill;
	BACKLIGHT=diffuse*feather*.144;
	RIM=.092*(1.-eye);
	RIM_TINT=.8;
	EMISSION=diffuse*(.009+.019*wingtone)+vec3(.21,.259,.27)*smoothstep(.927,1.,eye);
	if(OUTPUT_IS_SRGB)ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.454545));
}
