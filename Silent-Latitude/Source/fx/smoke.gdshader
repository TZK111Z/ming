shader_type spatial;
render_mode blend_mix,depth_draw_never,unshaded,cull_disabled,shadows_disabled;
uniform sampler2D perlin:repeat_enable,filter_linear_mipmap;
varying vec4 tint;
varying vec4 part;
void vertex(){
	tint=COLOR;
	part=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float d=dot(uv,uv);
	vec2 u=part.xy+uv*vec2(.138,.116)+vec2(.019,-.027)*part.z;
	float a=texture(perlin,u).r;
	float b=texture(perlin,uv*.458+part.xy*.571-vec2(.061,-.058)*part.z).r;
	float p=clamp(a*.82+b*.37,.0,1.);
	float cloud=smoothstep(.292,.733,p);
	float edge=1.-smoothstep(.052,.96,d+a*.17);
	ALBEDO=tint.rgb*mix(.31,1.,p)+vec3(1.,.21,.025)*part.w*.67;
	ALPHA=tint.a*edge*cloud;
}
