shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D cloud : repeat_enable,filter_linear_mipmap;
uniform vec3 shade :source_color=vec3(.67,.784,.84);
uniform vec3 draft=vec3(3.8,2.3,.4);
uniform float opacity=.148;
uniform float spread=1.;
uniform float period=3.15;
uniform float radius=.83;
uniform float seed=0.;
varying float v_alpha;
varying vec2 scroll;
varying float age;
varying float offset;
void vertex(){
	float t=TIME/period+seed;
	age=fract(t+INSTANCE_CUSTOM.x);
	float r=INSTANCE_CUSTOM.y;
	float w=INSTANCE_CUSTOM.z;
	float spin=(INSTANCE_CUSTOM.w+age*(r-.51)*.61)*6.28318;
	vec3 start=MODEL_MATRIX[3].xyz;
	vec3 x=vec3(cos(spin),sin(spin),0.);
	vec3 y=vec3(-sin(spin),cos(spin),0.);
	vec3 current=draft*vec3(.66+age*.88,1.32-age*.49,1.)*age*(1.+.26*(r-.5));
	vec3 turbine=vec3(sin(w*9.62+age*2.),sin(5.17*w+age*4.)*.52,sin(6.1*r+age*3.67))*.45;
	start+=current+turbine*spread*(age+.074);
	vec3 center=(VIEW_MATRIX*vec4(start,1.)).xyz;
	float width=radius*(.183+age*1.628)*(.73+.61*r);
	vec3 vp=center+(x*VERTEX.x+y*VERTEX.y)*width*1.93;
	VERTEX=(inverse(MODEL_MATRIX)*INV_VIEW_MATRIX*vec4(vp,1.)).xyz;
	scroll=vec2(r,w)*.721+vec2(.042,-.073)*age;
	offset=w;
	v_alpha=smoothstep(.0,.14,age)*(1.-smoothstep(.29,1.,age))*smoothstep(.21,1.6,-center.z);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float cloud_mask=1.-smoothstep(.022,1.,dot(q,q));
	float a=texture(cloud,q*.183+scroll).r;
	float b=texture(cloud,q*.447-scroll).r;
	float fog=clamp((a*.77+b*.36-.31)*1.817,0.,1.);
	ALBEDO=shade*(.83+offset*.22+a*.367);
	ALPHA=opacity*fog*v_alpha*cloud_mask;
}
