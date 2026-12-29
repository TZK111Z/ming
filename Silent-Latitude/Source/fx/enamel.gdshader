shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D salt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float damage = .0;
void fragment(){
	vec2 uv=UV*vec2(2.061,1.);
	vec3 patch=texture(salt,uv*.856).rgb;
	vec3 grit=texture(salt,uv*6.251+vec2(.244,.173)).rgb;
	vec3 dirt=texture(salt,uv*.24+vec2(.422,.631)).rgb;
	float stain=smoothstep(.461,.788,patch.r*.65+grit.r*.167+dirt.g*.183);
	float wear=smoothstep(.628,.825,patch.g*.66+grit.g*.284+dirt.b*.056+.053*damage);
	float raw=smoothstep(.175,.674,COLOR.b-COLOR.r*.421);
	vec3 pigment=COLOR.rgb*(1.04-.311*stain+.278*(grit.b-.5));
	vec3 base=mix(pigment,vec3(.16,.089,.043)*(.611+grit.g*.76),wear);
	float crack=smoothstep(.692,.741,grit.g)*damage;
	ALBEDO=mix(base,vec3(.393,.362,.322),crack);
	METALLIC=.163+.421*raw+.263*wear+.126*crack;
	ROUGHNESS=clamp(.419+.213*(grit.b-.5)+.273*stain-.164*raw,.198,.87);
	NORMAL_MAP=vec3(vec2(.50)+.17*(vec2(grit.r,patch.b)-.5),1.);
	NORMAL_MAP_DEPTH=.678;
}