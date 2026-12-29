shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float online=1.0;
float line(float d,float w,float s){
	return 1.-smoothstep(w-s,w+s,abs(d));
}
float dist(float x){return abs(fract(x+.5)-.5);}
float within(vec2 q,vec2 bounds,float aa){
	q=abs(q)-bounds;
	return 1.-smoothstep(-aa,aa,max(q.x,q.y));
}
void fragment(){
	vec2 pos=(UV-.5)*vec2(1.868,1.);
	vec2 p=pos-vec2(.0,.421);
	float a=atan(p.x,-p.y);
	float r=length(p);
	float t=clock;
	float sweep=sin(t*1.819-.727);
	float ao=(1.-smoothstep(.909,.916,r))*step(.0,-p.y)*step(abs(a),1.134);
	float beam=abs(sweep-a);
	vec2 q=p+vec2(.134*t,.011*t)+vec2(r*sin(a+1.32),sin(a*2.2))*.151;
	float stria=texture(silt,q*vec2(.94,1.41)).r;
	float clay=texture(silt,q*vec2(3.481,5.231)).b;
	float flash=texture(silt,vec2(a,r)*vec2(3.47,.571)).g;
	float high=smoothstep(.421,.793,clay*.52+stria*.663);
	vec3 mint=vec3(.203,.859,.744);
	vec3 ocean=vec3(.013,.162,.224);
	vec3 amber=vec3(.989,.523,.183);
	vec3 c=vec3(.007,.018,.022);
	float contact=line(r-.547-.085*cos(a*5.42)-.147*stria,.038,.031);
	float ping=(1.-smoothstep(.0,.426,beam));
	vec3 fan=mix(ocean,mint,high*high*.664);
	fan=mix(fan,amber,contact*clay);
	fan*=.46+.41*flash+.43*ping+.286*high+.513*line(beam,.013,.006);
	c+=fan*ao;
	c+=mint*ao*(.39*line(dist(r/.183),.006,.017)+.293*line(dist(a*3.5295),.004,.011));
	c+=mint*.638*line(r-.915,.003,.003)*step(abs(a),1.143);
	c+=mint*.637*line(abs(a)-1.134,.004,.004)*step(r,.915);
	float scale=line(dist(pos.y*28.2),.071,.041)*step(abs(abs(pos.x)-.868),.022+.044*step(dist(pos.y*7.05),.093));
	c+=mint*scale;
	c+=mint*.72*within(vec2(abs(pos.x)-.901,pos.y),vec2(.002,.471),.0017);
	c+=amber*within(vec2(abs(pos.x)-.86,pos.y+.093),vec2(.04,.006),.0021);
	vec2 f=abs(pos-vec2(.126,-.173));
	float cross=within(f,vec2(.039,.002),.0011)+within(f,vec2(.002,.036),.0011);
	float mark=within(f,vec2(.103,.094),.0016)*(1.-within(f,vec2(.099,.09),.0016))*min(step(.068,f.x),step(.063,f.y));
	c+=vec3(.766,.937,.946)*(mark+cross);
	c+=vec3(.973,.577,.29)*within(pos-vec2(-.586,-.377),vec2(.166,.018),.0019)*line(dist(pos.x*35.),.364,.021);
	c+=mint*.683*within(vec2(abs(pos.x)-.592,pos.y-.379),vec2(.177,.04),.002)*line(dist(pos.x*43.),.313,.006);
	c*=.913+.087*cos(UV.y*1169.);
	float fade=1.-online;
	float fold=smoothstep(.0,.639,fade);
	float collapse=mix(.49,.002,fold);
	float cut=mix(.939,.009,smoothstep(.63,.993,fade));
	float glint=within(pos,vec2(cut,collapse),.006);
	float fres=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO=c*glint*online+vec3(.251,.886,.916)*glint*fold*2.04*online+vec3(.008,.016,.022)*fade+vec3(.029,.096,.171)*fres;
}
