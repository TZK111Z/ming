shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 stain=texture(salt,UV*2.84).rgb;
	vec3 streak=texture(salt,UV*vec2(13.2,1.36)).rgb;
	float patina=smoothstep(.585,.776,stain.r);
	float scuff=smoothstep(.681,.894,streak.g);
	vec3 base=COLOR.rgb*(.919+stain.b*.184);
	ALBEDO=mix(base,vec3(.262,.247,.18),patina*.24);
	METALLIC=.884;
	ROUGHNESS=.193+.066*streak.r+.124*patina+.271*scuff-.043*UV2.y;
	NORMAL_MAP=vec3(.5+.023*(streak.r-.5),.5+.016*(stain.b-.5),1.);
}

