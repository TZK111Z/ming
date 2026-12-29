shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform sampler2D chop : repeat_enable,filter_linear_mipmap;
uniform float seconds;
uniform vec3 vessel;
uniform vec3 west;
uniform vec3 east;
varying vec3 position_world;
varying vec3 slope;
float sat(float a){return clamp(a,.0,1.);}
void vertex(){
	vec3 p=VERTEX;
	float a=dot(p.xz,vec2(.33,.493))+seconds*1.486;
	float b=dot(p.xz,vec2(-.818,.41))-seconds*1.631;
	float c=dot(p.xz,vec2(.646,.787))+seconds*2.514;
	float d=dot(p.xz,vec2(2.36,-1.82))+seconds*3.611;
	float atten=1.-smoothstep(25.,166.,length(p.xz));
	float height=.201*sin(a)+.083*cos(b)+.059*sin(c)+.022*cos(d)*atten;
	height*=.45+.55*atten;
	vec2 grad=.201*cos(a)*vec2(.33,.493)-.083*sin(b)*vec2(-.818,.41)+.059*cos(c)*vec2(.646,.787)-.022*sin(d)*vec2(2.36,-1.82)*atten;
	slope=vec3(-grad.x,1.,-grad.y);
	p.y+=height;
	p.xz+=.147*cos(a)*vec2(.63,.954);
	VERTEX=p;
	position_world=p;
}
vec3 colour_track(vec3 tint,vec3 at,vec2 p,float glare,float jutter, vec2 eye){
	vec2 a=at.xz-eye;
	vec2 b=p-eye;
	float range=length(a);
	float along=dot(b,a/range);
	float span=abs(dot(b,vec2(-a.y,a.x)/range));
	float slip=length(b);
	float cover=(1.-smoothstep(.06,.087,span/max(slip,1.)))*smoothstep(7.,24.,along)*(1.-smoothstep(range-2.,range+1.5,along));
	float band=.0038+.019*pow(jutter,1.52);
	float speck=exp(-span/(band*slip+.036));
	return tint*cover*speck*(.066+1.7*glare);
}
void fragment(){
	vec3 p=position_world;
	float depth=length(VERTEX);
	vec2 xz=p.xz;
	vec2 t=vec2(-.173,.073)*seconds;
	mat2 R=mat2(vec2(.904,-.428),vec2(.428,.904));
	vec3 a=texture(chop,xz*vec2(.089,.177)+.197*t).rgb;
	vec3 b=texture(chop,(R*xz)*vec2(.231,.379)+.351*t.yx).rgb;
	vec3 c=texture(chop,(xz+2.13*t)*vec2(1.189,1.412)).rgb;
	float detail=1.-smoothstep(28.,143.,depth);
	vec2 gradient=(a.gb-.5)*.473+(b.rb-.5)*.339+(c.gb-.5)*.211*detail;
	vec3 normal=normalize(slope+vec3(gradient.x,.0,gradient.y));
	vec3 view=normalize(CAMERA_POSITION_WORLD-p);
	float fresnel=pow(1.-sat(dot(normal,view)),4.);
	vec3 reflection=reflect(-view,normal);
	float h=exp(-abs(reflection.y)*2.717);
	vec3 sky=mix(vec3(.037,.082,.122),vec3(.127,.208,.286),h);
	float shine=sat(dot(vec3(.36,.177,-.9),reflection));
	sky+=pow(shine,8.)*vec3(.041,.091,.131);
	float fine=sat(.492+.419*normal.y+.639*normal.z-.223*normal.x);
	vec3 abyss=mix(vec3(.002,.021,.033),vec3(.012,.054,.073),fine);
	vec3 hue=mix(abyss,sky*(.616+.271*a.r+.138*b.b),fresnel*.79);
	float crest=smoothstep(.143,.389,p.y+gradient.y*.416);
	float foam=smoothstep(.422,.733,.283*a.g+.427*b.r+.458*c.r);
	hue=mix(hue,vec3(.384,.523,.572),crest*foam*detail*.523);
	float glint=smoothstep(.589,.903,.628*a.g+.44*b.g+.234*c.r);
	hue+=colour_track(vec3(.986,.112,.049),west,xz,glint,a.r,CAMERA_POSITION_WORLD.xz);
	hue+=colour_track(vec3(.04,.712,.454),east,xz,glint,b.r,CAMERA_POSITION_WORLD.xz);
	float wash=1.-smoothstep(14.,45.,abs(xz.y));
	hue+=vec3(.167,.053,.008)*(1.-smoothstep(1.,11.,abs(xz.x+8.)))*wash*glint;
	float wash_near=1.-smoothstep(2.,4.,length((xz-vessel.xz)*vec2(1.,.371)));
	hue*=1.-.352*wash_near;
	float fog=.92*(1.-exp(-depth*.00984));
	ALBEDO=mix(hue,vec3(.109,.191,.25),fog);
}
