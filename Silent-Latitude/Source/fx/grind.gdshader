shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D smoke : repeat_enable,filter_linear_mipmap;
uniform float tick=.0;
varying vec4 clouds;
void vertex(){
	clouds=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 uv=UV-.5;
	vec2 offset=vec2(clouds.x,clouds.y);
	vec2 gust=vec2(tick*.117,-tick*.046);
	float fog=texture(smoke,uv*.328+offset+gust).r;
	float fine=texture(smoke,uv*.782+offset*.84-gust).b;
	float alpha=1.-smoothstep(.091,.476,length(uv)+.15*(fog-.5));
	float density=smoothstep(.143,.861,fog*.679+fine*.321);
	float light=clouds.w;
	ALBEDO=mix(vec3(.319,.324,.358),vec3(1.68,.62,.21),light)*(.384+1.19*density);
	ALPHA=alpha*clouds.z*density;
}