shader_type spatial;
render_mode cull_back, unshaded, fog_disabled;

uniform int device = 0;
uniform vec4 engine = vec4(0.0); // elapsed / through water / rpm / bearing
uniform vec4 course = vec4(0.0); // rudder / aim / load / illumination
uniform sampler2D plot : source_color, filter_linear, repeat_disable;
const vec3 INK=vec3(.004,.022,.032);
const vec3 SEA=vec3(.078,.667,.677);
const vec3 WHITE=vec3(.73,.89,.89);
const vec3 ORANGE=vec3(1.1,.362,.052);
const int SEGMENTS[10]=int[10](63,6,91,79,102,109,125,7,127,111);

float line_segment(vec2 p,vec2 a,vec2 b,float w) {
	vec2 q=p-a; vec2 t=b-a;
	float d=length(q-t*clamp(dot(q,t)/dot(t,t),0.,1.));
	return 1.-smoothstep(w,w+.007,d);
}

float seven(vec2 uv, int n) {
	int reg=SEGMENTS[clamp(n,0,9)];
	vec2 q=vec2(uv.x*2.,uv.y);
	float v=0.;
	if ((reg & 1)!=0) v=max(v,line_segment(q,vec2(-.68,-.91),vec2(.68,-.91),.08));
	if ((reg & 2)!=0) v=max(v,line_segment(q,vec2(.79,-.82),vec2(.79,-.11),.118));
	if ((reg & 4)!=0) v=max(v,line_segment(q,vec2(.79,.11),vec2(.79,.82),.118));
	if ((reg & 8)!=0) v=max(v,line_segment(q,vec2(-.68,.91),vec2(.68,.91),.08));
	if ((reg & 16)!=0) v=max(v,line_segment(q,vec2(-.79,.11),vec2(-.79,.82),.118));
	if ((reg & 32)!=0) v=max(v,line_segment(q,vec2(-.79,-.82),vec2(-.79,-.11),.118));
	if ((reg & 64)!=0) v=max(v,line_segment(q,vec2(-.68,0.),vec2(.68,0.),.08));
	return v;
}

float digits(vec2 uv,int val) {
	return seven(uv-vec2(1.18,0.),val%10)+seven(uv,(val/10)%10)+seven(uv+vec2(1.18,0.),(val/100)%10);
}

vec3 sweep(vec2 p,float f) {
	float r=length(p);
	float phi=atan(p.x,-p.y);
	float a=(phi+2.41)/4.82;
	vec3 c=vec3(.007,.016,.025);
	float ring=step(abs(r-.887),.018)+step(abs(r-.974),.008);
	c+=ring*SEA*.54;
	if (a>0. && a<1.){
		float tick=step(.7,fract(a*48.))*step(abs(r-.795),.048);
		tick+=step(.96,fract(a*12.))*step(abs(r-.755),.074);
		c+=(a>.81?ORANGE:WHITE)*tick;
		c+=step(a,f)*step(abs(r-.641),.054)*(a>.81?ORANGE:SEA);
	}
	float theta=f*4.82-2.41;
	vec2 q=vec2(sin(theta),-cos(theta));
	c+=line_segment(p,q*.09,q*.823,.025)*ORANGE;
	c+=step(r,.093)*WHITE;
	return c;
}

float bitword(vec2 q,ivec3 code) {
	ivec2 p=ivec2(floor(q));
	if(p.x<0||p.x>=15||p.y<0||p.y>=5||p.x%5==4)return 0.;
	int row=p.y*4+p.x%5;
	return float((code[p.x/5]>>row)&1);
}

vec3 radar(vec2 q){
	vec2 p=q-vec2(-.231,.0);
	float r=length(p);
	float a=atan(p.x,-p.y);
	float t=engine.x*1.867;
	float angle=fract((t-a)/6.28318);
	vec3 teal=vec3(.179,.922,.658);
	vec3 shade=vec3(.031,.271,.216);
	float ink=.019+.103*exp(-angle*5.1);
	vec3 c=vec3(.001,.012,.016);
	float inside_dial=step(r,.452);
	float phi=abs(fract(a*11.459+.5)-.5);
	c+=shade*.913*inside_dial*step(phi,.063)*step(.421,r);
	float bands=step(abs(fract(r*8.852+.5)-.5),.024);
	c+=shade*.533*inside_dial*bands;
	c+=shade*.538*inside_dial*step(min(abs(p.x),abs(p.y)),.0024);
	float s=texture(plot,p*vec2(.731,.825)+vec2(.669,.705)).g;
	float edge=abs(p.x+.047*sin(p.y*11.)+.032*sin(p.y*4.53)+.039*p.y);
	float contour=smoothstep(.143,.19,edge+.051*(1.-s));
	float gate=step(r,.444);
	float scan=exp(-angle*7.1);
	float echo=step(.566,fract(sin(dot(floor(p*191.),vec2(74.351,15.41)))*4714.));
	float cliff=smoothstep(.271,.922,s);
	c+=teal*gate*(ink+scan*.48+contour*(.172+.644*scan)*(.261+.527*cliff+.391*echo));
	c+=teal*gate*step(angle,.0023)*1.01;
	float beacon=step(length(vec2(abs(p.x)-.048,p.y+.231)),.012)+step(length(vec2(p.x+.069,p.y+.368)),.024);
	c+=ORANGE*(.538+1.83*scan)*beacon;
	c+=line_segment(p,vec2(.0),vec2(.029,-.366),.002)*ORANGE;
	c+=step(abs(p.x)+abs(p.y),.018)*WHITE;
	c+=digits((q-vec2(.526,-.288))/.086,186)*teal;
	c+=digits((q-vec2(.531,.057))/.102,int(floor(engine.w+.5))%360)*WHITE;
	float scale=step(abs(q.x-.527),.243)*step(fract((q.x+.721)*32.),.617);
	c+=scale*step(abs(q.y-.276),.031)*mix(teal,ORANGE,step(.692,q.x));
	c+=step(abs(q.x-.23),.003)*shade;
	return c;
}

void fragment(){
	vec2 p=(UV-.5)*vec2(1.744,1.);
	vec3 l=INK;
	if (device==3){
		// Heading over a digital speed repeater and a centred tiller strip.
		vec2 uv=(p-vec2(-.343,-.105))/.213;
		l+=digits(uv,int(floor(abs(engine.y)*19.438+0.5)))*WHITE;
		l+=1.15*vec3(1.)*(1.-smoothstep(.072,.1,length(uv-vec2(.59,.9))));
		l+=digits((p-vec2(.459,-.127))/.146,int(floor(engine.w+.5))%360)*ORANGE;
		l+=step(abs(length(p-vec2(.744,-.231))-.025),.007)*ORANGE;
		l+=step(abs(p.y-.192),.006)*SEA;
		float a=fract((p.x+.9)*21.7);
		l+=step(a,.441)*step(abs(p.y-.274),.051)*mix(SEA,ORANGE,step(.62,abs(p.x)));
		l+=step(abs(p.x-course.x*.793),.019)*step(abs(p.y-.278),.099)*WHITE;
		l+=step(abs(p.y+.401),.009)*step(abs(p.x-.065),.622)*mix(SEA,ORANGE,step(.16,p.x));
		l+=bitword((p-vec2(-.783,-.444))/.0148,ivec3(611161,419439,1019679))*SEA;
		l+=bitword((p-vec2(.342,-.444))/.0148,ivec3(630681,498071,1023263))*ORANGE;
		if(p.x>.198&&p.x<.618&&abs(p.y+.402)<.013)l=INK+ORANGE*bitword((p-vec2(.342,-.444))/.0148,ivec3(630681,498071,1023263));
		l+=step(abs(p.y-.427),.012)*SEA;
	}else if(device==2){
		l=radar(p);
	}else if(device==4 || device==1){
		float rev=engine.z;
		vec2 q=p-vec2(sign(p.x)*.432,-.046);
		if (device==1)rev=course.z*.48+.215+.166*engine.z+.037*sign(p.x);
		l=sweep(q/.418,clamp(.12+.772*rev+sign(p.x)*course.x*.042,0.,1.));
		l+=digits((q-vec2(.0,.223))/.075,int(64.+rev*258.))*WHITE;
		if(device==4)l+=bitword((q-vec2(-.094,-.237))/.0123,ivec3(612247,71575,630777))*SEA;
		l+=step(abs(p.y-.398),.025)*step(fract((p.x+.97)*27.),.7)*(p.x>0.?ORANGE:SEA);
	}else {
		vec2 grid=step(fract(UV*vec2(12.,7.)),vec2(.031));
		l+=SEA*max(grid.x,grid.y)*.15;
		float u=sin(engine.x*.6+p.x*5.)*.03+.01*cos(p.x*40.+engine.x);
		l+=step(p.y-u,.04)*step(abs(p.y-u),.016)*ORANGE;
		l+=step(.127+u*1.2,p.y)*vec3(.33,.131,.044)*(.44+.56*fract(p.y*32.));
		l+=digits((p-vec2(-.41,-.264))/.12,127+int(abs(sin(engine.x*.51))*26.))*WHITE;
	}
	ALBEDO=l*course.w*(.96+.04*sin(UV.y*267.));
}
