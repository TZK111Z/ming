shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_test_disabled,depth_draw_never,shadows_disabled,blend_add;
uniform sampler2D depth_map :hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 origin;
uniform float radius=.0;
uniform float magnitude=.88;
uniform float range_m=30.;
uniform vec3 edge_color :source_color=vec3(.18,.93,.93);
uniform vec3 halo :source_color=vec3(.05,.48,.68);

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 q=vec3(SCREEN_UV,depth)*2.-1.;
	#else
	vec3 q=vec3(SCREEN_UV*2.-1.,depth);
	#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(q,1.);
	vec3 a=view.xyz/max(view.w,0.00001);
	vec3 wp=(INV_VIEW_MATRIX*vec4(a,1.)).xyz;
	float r=distance(wp,origin);
	float d=r-radius;
	float edge=smoothstep(-.082,.086,d)*(1.-smoothstep(.083,.197,d));
	float trace=exp(-abs(.351+d)*2.23);
	float back=exp(-abs(1.27+d)*.756)*.22;
	vec3 n=normalize(cross(dFdx(a),dFdy(a)));
	float lean=1.-abs(dot(n,normalize(a)));
	float mask=1.-smoothstep(.7*range_m,range_m,r);
	mask*=smoothstep(.641,1.147,-a.z)*(1.-smoothstep(range_m-3.9,range_m,radius));
	mask*=smoothstep(.0,.538,radius);
	float strength=(edge*.78+trace*.36+back*.68)*mask*magnitude;
	vec3 t=mix(halo,edge_color,clamp(edge+pow(lean,2.)*.71,.0,1.));
	ALBEDO=t*(1.+lean*.36);
	ALPHA=clamp(strength,.0,.95);
}
