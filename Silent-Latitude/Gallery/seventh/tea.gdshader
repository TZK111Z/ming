shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
uniform sampler2D source0:repeat_enable,filter_linear_mipmap;
uniform float now=0.;
uniform float seed=0.;
void fragment(){
	float rise=1.-UV.y;
	vec2 a=vec2(UV.x+seed,UV.y+.163*now);
	float n=texture(source0,a*.467).r;
	float u=UV.x-.5+.061*sin(6.283*rise+now*1.678+seed)+.201*(n-.456);
	float g=texture(source0,a*vec2(1.261,.83)+.1*n).r;
	float v=1.-smoothstep(.0,.071+.236*rise,abs(u));
	ALBEDO=vec3(.91,.842,.761);
	ALPHA=clamp(v*g*.183*(1.-smoothstep(.173,1.,rise))*smoothstep(.0,.027,rise),.0,.197);
}
