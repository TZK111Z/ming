shader_type spatial;
render_mode unshaded,cull_back,depth_draw_opaque;
uniform float region=0.0;
uniform vec3 cold:source_color=vec3(0.25,0.81,0.83);
uniform vec3 mark:source_color=vec3(0.98,0.62,0.19);
uniform float panel_aspect=1.92;

float h2(vec2 v) {
	vec3 p=fract(vec3(v.xyx)*vec3(.11369,.10863,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float tile(vec2 p) {
	vec2 b=floor(p);
	vec2 a=fract(p);
	a=a*a*(3.0-2.0*a);
	return mix(mix(h2(b),h2(b+vec2(1,0)),a.x),mix(h2(b+vec2(0,1)),h2(b+vec2(1,1)),a.x),a.y);
}
float relief(vec2 p) {
	mat2 r=mat2(vec2(1.62,1.17),vec2(-1.17,1.62));
	float y=0.0;
	float w=0.508;
	for(int i=0;i<5;i++) {
		y+=w*tile(p);
		w*=0.51;
		p=r*p+vec2(6.28,41.3);
	}
	return y;
}
float segment(vec2 p,vec2 a,vec2 b) {
	vec2 d=p-a,e=b-a;
	return length(d-e*clamp(dot(d,e)/dot(e,e),0.,1.));
}
float ink(float v,float thickness,float aa) {
	return 1.-smoothstep(thickness,thickness+aa,abs(v));
}
float hatch(float v,float w) {
	return ink(fract(v+.5)-.5,w,min(.45,max(.001,fwidth(v))));
}
void fragment() {
	vec2 p=(UV-.5)*vec2(panel_aspect,1.);
	vec2 q=p*2.32+vec2(region*3.414,0.31);
	float aa=clamp(fwidth(p.x)+fwidth(p.y),.0006,.018);
	float d=relief(q);
	float level=clamp((d-.24)*1.83,0.,1.);
	float cuts=level*13.;
	float contour=hatch(cuts,.017)*(1.-smoothstep(.15,.77,fwidth(cuts)));
	float step_line=hatch(cuts*.25,.009)*(1.-smoothstep(.43,.89,fwidth(cuts)));
	vec3 base=mix(vec3(.002,.014,.023),cold*.218,level*level);
	vec3 c=mix(base,vec3(.13,.155,.125),smoothstep(.718,.74,d));
	c+=cold*(.168*contour+.30*step_line);
	float vertical=hatch(p.x*8.,.004);
	float horizontal=hatch(p.y*8.,.004);
	c+=cold*(.052*max(horizontal,vertical)+.11*vertical*horizontal);
	vec2 center=vec2(-.094,.043);
	vec2 b=p-center;
	float radius=length(b);
	float ring=hatch(radius*7.2,.006)*(1.-smoothstep(.438,.445,radius));
	c+=cold*(ring*.19+ink(radius-.438,.001,aa)*.47);
	float ang=atan(b.y,b.x);
	float beam=fract((ang-TIME*.44)*.15915);
	c+=cold*exp(-beam*17.)*.136*(1.-smoothstep(.397,.44,radius));
	float ping=fract(TIME*.28);
	c+=cold*ink(radius-.372*ping,.002,aa)*.23*(1.-ping);
	vec2 k0=vec2(-.675,.278),k1=vec2(-.322,.176),k2=vec2(.327,-.128),k3=vec2(.59,-.285);
	float lane=min(segment(p,k0,k1),min(segment(p,k1,center),min(segment(p,center,k2),segment(p,k2,k3))));
	float dash=smoothstep(.39,.43,fract((p.x-p.y*.64)*31.-TIME*.3));
	c+=mark*ink(lane,.0015,aa)*(.21+dash*.57);
	for(int j=0;j<5;j++) {
		vec2 k=j==0?k0:j==1?k1:j==2?center:j==3?k2:k3;
		vec2 h=p-k;
		float dist=length(h);
		float signal=1.-smoothstep(.005,.008+aa,dist);
		float target=ink(dist-.016,.001,aa)*.56;
		c+=mark*(signal+target);
		c+=cold*ink(max(abs(h.x),abs(h.y))-.024,.0008,aa)*step(.032,abs(h.x)+abs(h.y));
	}
	float border=max(abs(UV.x-.5)*1.036,abs(UV.y-.5)*1.062);
	float scale=step(.455,border)*hatch((abs(UV.y-.5)*1.062>abs(UV.x-.5)*1.036?p.x:p.y)*57.,.025);
	c+=cold*(ink(border-.482,.001,aa)*.33+scale*.21);
	if(abs(p.y)>.401) {
		c=mix(c,vec3(.003,.016,.025),.85);
		c+=cold*.52*ink(abs(p.y)-.406,.001,aa);
	}
	if(abs(UV.x-.5)>.409 && p.y>-.366 && p.y<.351) {
		float bx=UV.x>.5?UV.x-.914:.086-UV.x;
		float by=(p.y+.366)*31.;
		float val=h2(vec2(floor(by)+region,step(.5,UV.x)))*.044+.009+sin(TIME*.74+floor(by))*.004;
		c=mix(c,vec3(.002,.011,.015),.84);
		if(bx>0. && bx<val && fract(by)<.46) {
			c+=(val>.046?mark:cold)*.62;
		}
	}
	float glass=pow(max(0.,1.-dot(VIEW,NORMAL)),4.);
	ALBEDO=c+vec3(.008,.012,.014)+glass*vec3(.05,.12,.14);
}