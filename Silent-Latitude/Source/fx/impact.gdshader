shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D rough :repeat_enable,filter_linear_mipmap;
varying vec4 tint;
varying vec4 kind;
void vertex(){ tint=COLOR;kind=INSTANCE_CUSTOM; }
void fragment(){
	vec2 q=UV*2.-1.;
	float theta=atan(q.y,q.x);
	float grit=texture(rough,q*.34+kind.xy).r;
	float v=length(q)+.215*(grit-.53)+.017*sin(19.*theta)+.044*sin(6.*theta+kind.x*16.);
	float curl=1.-smoothstep(.0,.154,abs(v-.315));
	float amount=1.-smoothstep(.362,.99,v);
	vec3 black=vec3(.004,.006,.009);
	ALBEDO=mix(black,vec3(.34,.39,.427)*grit,curl);
	ROUGHNESS=.47+grit*.49-.47*curl;
	METALLIC=.81*curl;
	EMISSION=tint.rgb*kind.z*curl;
	ALPHA=tint.a*amount;
}
