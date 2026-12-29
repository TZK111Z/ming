shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform float opacity=.157;
uniform sampler2D weather:filter_linear_mipmap,repeat_enable;
uniform float power=1.;
void fragment(){
	float incidence=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float grazing=pow(1.-incidence,2.);
	float radius=length(UV);
	vec3 view=transpose(mat3(MODEL_MATRIX))*mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 reflected=view.zy-.23*UV;
	vec3 grit=texture(weather,UV*.47+vec2(.117,.419)).rgb;
	float traces=smoothstep(.636,.921,grit.x+.092*grit.z);
	float strip=1.-smoothstep(.013,.069,abs(reflected.y-.464));
	float beam=strip*smoothstep(.146,.451,abs(reflected.x))*(1.-smoothstep(.663,.714,abs(reflected.x)));
	float rim=smoothstep(.856,1.,radius);
	float green=smoothstep(.95,.972,radius);
	vec3 tint=mix(vec3(.041,.194,.227),vec3(.25,.36,.387),grit.g);
	tint+=vec3(.102,.241,.236)*green;
	tint+=vec3(.577,.652,.694)*power*beam;
	ALBEDO=OUTPUT_IS_SRGB?pow(tint,vec3(.454545)):tint;
	ALPHA=clamp(opacity*(.513+.367*traces+1.277*grazing+.914*rim+1.339*beam),.0,.861);
}
