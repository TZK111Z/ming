shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_draw_always;

uniform sampler2D pressure:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D background:hint_screen_texture,repeat_disable,filter_linear_mipmap;
uniform sampler2D bed:hint_depth_texture,repeat_disable,filter_nearest;
uniform vec2 reach=vec2(15.,16.);
uniform vec2 centre=vec2(0.);
uniform float seconds=0.;
uniform float impact=-50.;
uniform float immersion=0.;
uniform float motion=1.;
uniform float phase=0.;
varying vec3 surface;
varying vec2 local_p;
varying float crest;
varying float wet;

vec3 wavelet(vec2 p,vec2 k,float freq,float amp,float pace,float age){
	float a=dot(p,k)*freq+age*pace+phase;
	return vec3(-k.x*.24*cos(a),sin(a),-k.y*.24*cos(a))*amp;
}
void vertex(){
	vec2 p=VERTEX.xz;
	float tm=seconds*motion;
	vec3 d=wavelet(p,vec2(.76,.65),.642,.047,1.783,tm);
	d+=wavelet(p,vec2(-.57,.82),1.07,.039,2.036,tm);
	d+=wavelet(p,vec2(-.89,-.456),2.34,.022,3.633,tm);
	d+=wavelet(p,vec2(.194,.981),4.758,.008,4.21,tm);
	vec2 q=p-centre;
	float r=length(q);
	float block=length(max(vec2(0.),abs(q)-vec2(1.596,1.19)));
	float front=r-2.147*max(impact,0.);
	float spread=smoothstep(0.,.53,impact)*(1.-smoothstep(6.,17.,impact));
	float wash=spread*exp(-abs(front)*.629)*sin(front*4.117);
	d.y+=.116*wash+.081*immersion*exp(-.57*block)*sin(tm*6.873-block*6.26);
	VERTEX+=d;
	crest=d.y;
	wet=abs(wash)+exp(-block*1.961)*immersion;
	local_p=p;
	surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float depth_at(vec2 st,mat4 inverse_projection){
	float v=textureLod(bed,st,0.).x;
	vec4 ndc=vec4(st*2.-1.,v,1.);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ndc.z=2.*v-1.;
	#endif
	vec4 pos=inverse_projection*ndc;
	return -pos.z/max(.000001,pos.w);
}

void fragment(){
	float t=seconds*motion;
	vec2 p=local_p;
	vec2 q=abs(p)-reach;
	float margin=-max(q.x,q.y);
	vec2 uv0=vec2(p.x*.037,p.y*.112)+vec2(.0081,-.0206)*t;
	vec2 uv1=vec2(p.x*.098+p.y*.047,p.y*.084-p.x*.014)-vec2(.0142,.0101)*t;
	float a=texture(pressure,uv0).r;
	float b=texture(pressure,uv1).r;
	vec3 world_normal=normalize(cross(dFdx(surface),dFdy(surface)));
	if(world_normal.y<0.)world_normal=-world_normal;
	vec3 dn=vec3((a-.5)*.124,0.,(b-.5)*.17);
	float theta=t*.77+sin(p.y*1.636-t*3.115)*.39;
	dn+=.01*vec3(cos(p.x*3.21+theta)+sin(p.x*5.41+t*1.943),0.,cos(p.y*4.57-theta));
	vec3 n=normalize(world_normal+dn);
	vec3 normal_view=normalize(mat3(VIEW_MATRIX)*n);
	NORMAL=normal_view;
	float incidence=clamp(dot(normal_view,VIEW),0.,1.);
	float fresnel=pow(1.-incidence,3.3);
	float ripples=clamp(.5+a-b,0.,1.);
	float depth0=max(.0,depth_at(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
	vec2 uv=SCREEN_UV+(mat3(VIEW_MATRIX)*vec3(n.x,0.,n.z)).xy*min(.052,depth0*.039);
	if(depth_at(uv,INV_PROJECTION_MATRIX)+VERTEX.z<.0)uv=SCREEN_UV;
	uv=clamp(uv,vec2(.002),vec2(.998));
	float depth=clamp(depth_at(uv,INV_PROJECTION_MATRIX)+VERTEX.z,.0,16.);
	vec3 refracted=textureLod(background,uv,clamp(.4+depth*.226,.1,2.272)).rgb;
	vec3 reach_light=exp(-vec3(.822,.437,.273)*depth*.851);
	vec3 film=vec3(.0085,.043,.059);
	vec3 colour=mix(film,vec3(.01,.092,.113),clamp(.36+crest*2.1+(.65-ripples)*.092,.0,1.));
	float contact=(1.-smoothstep(.02,.94,margin))*clamp(.567+crest*3.0,0.,1.);
	float rim=1.-smoothstep(.001,.449,depth0);
	float streak=texture(pressure,uv1*vec2(1.817,2.89)+a*.27).r;
	float foam=smoothstep(.61,.857,streak*.72+contact*.58+wet*.454+rim*.48);
	foam=clamp(foam*(.82-.36*fresnel),0.,.91);
	ALBEDO=mix(colour,vec3(.58,.706,.694),foam);
	EMISSION=(refracted*reach_light*.82+vec3(.002,.012,.017)*(1.-reach_light))*(1.-.78*fresnel)*(1.-foam);
	EMISSION+=vec3(.009,.047,.056)*wet*.153;
	METALLIC=.128+fresnel*.577;
	SPECULAR=.64;
	ROUGHNESS=mix(.128+ripples*.077,.545,foam);
	ALPHA=1.;
}
