shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 beam : source_color = vec4(0.058, 0.716, 0.901, 1.0);
uniform float gain = 1.0;
uniform float flow = 0.0;
uniform float extent = 1.0;
uniform float prefix = 0.0;
void fragment(){
	float r = abs(UV.x * 2.0 - 1.0);
	float x = (1.0 - UV.y) * extent + prefix;
	float spot = abs(fract(x * .183 - flow) - .5);
	float wave = smoothstep(.482,.50,.5-spot);
	float streak = exp(-spot * 9.0);
	float spread = max(.019, fwidth(r) * .64);
	float core = 1.0 - smoothstep(.0, spread + .046, r);
	float scatter = exp(-r*r*8.16) * .11 + exp(-r*6.76) * .4;
	ALBEDO = (beam.rgb * (scatter + core*.941 + streak*scatter*.42) + mix(beam.rgb,vec3(1.0),.52)*core*(1.15+streak+wave)) * gain;
	ALPHA = 1.0 - smoothstep(.86,1.0,r);
}
