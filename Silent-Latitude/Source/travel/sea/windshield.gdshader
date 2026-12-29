shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec4 rain = vec4(0.); // weather / elapsed / wiper arm angle / external
uniform float speed=0.;
varying vec3 local;

void vertex(){ local=VERTEX; }

vec2 hash2(vec2 q) {
	vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.xx+p.yz)*p.zy);
}
vec3 drops(vec2 uv,float fall){
	vec2 id=floor(uv);
	vec2 h=hash2(id);
	vec2 p=fract(uv)-vec2(.21+h.x*.59,.23+h.y*.56);
	p.y*=.78;
	float r=.1+.12*h.y;
	float l=length(p);
	float mask=1.-smoothstep(r-.028,r+.019,l);
	return vec3(p/r,mask*step(fall,h.x));
}

void fragment(){
	vec2 uv=vec2(abs(local.x),local.y);
	if(local.z>-2.55)uv.x=local.z*.89;
	vec2 a=vec2(uv.x-.507,(uv.y-2.17)*1.046);
	float sweep_x=.562*sin(rain.z);
	float blade=.995-smoothstep(.02,.23,abs(a.x-sweep_x));
	float wipe=(1.-smoothstep(.299,.376,abs(a.x)))*smoothstep(.126,.333,a.y)*(1.-smoothstep(.887,1.02,a.y));
	wipe*=local.z<-2.6?1.:0.;
	float frost=texture(grain,uv*vec2(.87,.68)).r;
	float noise=texture(grain,uv*vec2(.13,.54)+vec2(-.02,.003)*rain.y).r;
	vec2 uv2=uv*vec2(18.,14.);
	uv2.y+=rain.y*.24;
	uv2.x+=sin(uv.y*8.+rain.y)*.063;
	vec3 big=drops(uv2,.74-.23*rain.x);
	vec3 small=drops(uv*vec2(47.,38.),.72);
	vec3 speck=big.z>small.z?big:small;
	float pearl=speck.z*(1.-wipe*.91)*(1.-.52*blade);
	float film=smoothstep(.49,.871,frost+noise*.048)*(1.-.83*wipe);
	float edge=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 d=normalize(NORMAL+vec3(speck.xy*pearl*.71,0.));
	vec3 glass=mix(vec3(.027,.064,.085),vec3(.3,.44,.50),film*.7+pearl*.6);
	ALBEDO=glass;
	NORMAL=d;
	METALLIC=.125;
	ROUGHNESS=.187+film*.326;
	SPECULAR=.33;
	float glint=smoothstep(.3,1.,dot(speck.xy,vec2(.15,.85)));
	EMISSION=vec3(.52,.66,.77)*(glint*pearl+.045*film)*.46;
	ALPHA=clamp(.056+edge*.27+film*(.14+.26*rain.x)+pearl*(.23+.37*rain.x)+rain.w*.27,.03,.84);
}
