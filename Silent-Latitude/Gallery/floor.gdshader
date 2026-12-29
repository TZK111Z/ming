shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D rub:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 horizon:source_color;
uniform vec3 upper:source_color;
uniform vec3 cool:source_color;
uniform vec3 warm:source_color;
uniform float windows=1.;
varying vec3 p;
vec3 house(vec3 d){
	float cut=atan(d.z,d.x+1.e-8)*3.819718635;
	float bin=floor(cut+.1);
	float pane=abs(fract(cut+.1)-.5);
	float shade=sin(1.792*bin+.722);
	float vertical=exp(-pow(abs(d.y-.014)*4.138,2.));
	float halo=exp(-abs(d.y-.075)*10.);
	float ridge=(1.-smoothstep(.045,.263,pane))*halo;
	float bloom=exp(-13.*abs(d.y+.127));
	float clr=.169+.447*vertical;
	vec3 base=mix(upper*.503,horizon*.397,clr);
	base*=.86+.24*sin(d.z*8.71+d.x*6.91+2.51);
	base*=1.-.837*smoothstep(.083,.74,-d.y);
	float glass=1.-smoothstep(.053,.216,pane);
	float flit=(.006+.004*shade)*glass*halo;
	float dotlight=exp(-dot(vec2(pane*16.,(d.y+.012+shade*.046)*64.),vec2(pane*16.,(d.y+.012+shade*.046)*64.)));
	base+=windows*(mix(cool,warm,step(.46,shade))*(flit+.061*dotlight*step(.686,shade)));
	return base;
}

void vertex(){ p=VERTEX; }
void fragment(){
	vec3 d=normalize(mat3(INV_VIEW_MATRIX)*(-VIEW));
	float r=length(p.xz);
	vec3 a=texture(rub,p.xz*.382).rgb;
	vec3 haze=house(d);
	vec3 f0=horizon*(.055+.026*a.r);
	float l1=1.-smoothstep(1.18,3.85,r);
	float l2=smoothstep(.921,1.402,r);
	float l3=1.-smoothstep(1.02,1.074,r);
	float glow=exp(-abs(r-1.72)*1.326)*.034;
	vec3 base=mix(haze,f0+cool*glow,l1);
	base*=1.-.817*(1.-l2)-.091*l3;
	ALBEDO=base;
}
