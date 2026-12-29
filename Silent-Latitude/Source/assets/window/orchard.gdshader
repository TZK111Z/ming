shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D sprays : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform float moment=0.;
uniform int piece=0;
varying vec3 point;
void vertex(){
	point=VERTEX;
	float a=sin(1.114*moment+VERTEX.x*1.134-VERTEX.z*1.721);
	float b=sin(1.391*moment+VERTEX.y*2.31+VERTEX.z*2.877);
	float tic=sin(moment*2.314+VERTEX.x*8.21);
	float strength=UV2.y*UV2.x*(piece==2?.0169:.058);
	VERTEX+=strength*vec3(a+.31*b,.368*b+.154*tic,.572*a+.37*b);
}
void fragment(){
	vec4 blade=texture(sprays,UV);
	vec3 air=texture(weather,point.xz*.47+point.yy*.362).rgb;
	vec3 tone=COLOR.rgb;
	float tips=blade.b;
	vec3 base=tone*(.16+1.091*blade.r)*(.706+.536*air.r+.162*air.g);
	if(piece==0){
		base=mix(base,vec3(.112,.069,.022),blade.g);
	}else if(piece==1){
		base=mix(vec3(.131,.178,.052),base,smoothstep(.15,.78,blade.g));
	}
	if(piece==2){
		base*=.662+.389*blade.g;
	}
	ALPHA=blade.a;
	ALPHA_SCISSOR_THRESHOLD=piece==2?.322:.389;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),base),vec3(.4545)):base;
	BACKLIGHT=base*vec3(.783,.724,.437);
	SPECULAR=.212;
	ROUGHNESS=.647;
	EMISSION=base*vec3(.086,.079,.046);
}
