shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, fog_disabled;
// A second, local light pass keeps the production H42 finish and stencils intact.
uniform sampler2D focus:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brine:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D aperture:filter_linear_mipmap,repeat_disable;
uniform mat4 basin;
uniform float age;
uniform float strength=1.;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(basin*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(mat3(basin)*MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 eye=normalize(mat3(basin*INV_VIEW_MATRIX)*VIEW);
	vec3 normal=normalize(n);
	float c=clamp(dot(eye,normal),0.,1.);
	vec3 back=reflect(-eye,normal);
	vec3 sun=normalize(vec3(-.36,1.,-.467));
	float direct=max(.0,dot(normal,sun));
	float backlit=pow(1.-c,3.1);
	vec3 color=COLOR.rgb;
	float depth=clamp(8.-p.y,.0,10.);
	float d=distance(CAMERA_POSITION_WORLD,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	vec2 cross0=p.xz+vec2(-.36,-.467)*depth;
	vec2 corner=(cross0+vec2(25.,38.))*.02;
	float sunlit=.182+.818*texture(aperture,corner).g;
	vec2 uv=cross0*.138+vec2(.021,-.017)*age;
	vec4 a=texture(focus,uv);
	vec4 b=texture(focus,uv.yx*1.115+vec2(-.029,.035)*age+.029*(a.rg-.5));
	float crack=clamp((a.b*.536+b.a*.464-.27)*1.641,.0,1.);
	float line=smoothstep(.37,.93,a.b)*smoothstep(.21,.92,b.a);
	
	float caustic=crack*.419+line*.971;
	float rust=texture(brine,UV).r;
	float lamp=step(3.5,floor(UV2.x*16.))*(1.-step(7.5,floor(UV2.x*16.)));
	vec3 scatter=vec3(.219,.626,.738)*(.133+.191*max(.0,back.y))*(.087+.739*backlit);
	vec3 pigment=mix(color,vec3(.197,.261,.276),.079);
	vec3 diffuse=vec3(.729,.886,.969)*pigment*(.126+.612*direct)*(.139+sunlit*(.124+caustic*1.971));
	vec3 outline=vec3(.137,.304,.389)*pow(clamp(back.y,.0,1.),4.4)*(.115+.425*line);
	vec3 gain=(diffuse+scatter+outline)*strength*(.688+.424*rust)*exp(-.079*depth-.088*d)*(1.-.88*lamp);
	ALBEDO=OUTPUT_IS_SRGB?.81*gain:gain;
	ALPHA=1.;
}
