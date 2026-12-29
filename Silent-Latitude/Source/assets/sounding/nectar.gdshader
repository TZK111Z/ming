shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform sampler2D vein:filter_linear_mipmap,repeat_enable;
uniform float age;
uniform float offset;
uniform sampler2D window:hint_screen_texture,repeat_disable,filter_linear;
uniform float detail=1.;
uniform float brightness=1.;
varying float tissue;
varying float veil;
varying float pulse;
varying vec3 local;

float push(float v){
	float t=fract(v);
	return smoothstep(.0,.294,t)*(1.-smoothstep(.299,.954,t));
}
void vertex(){
	float code=floor(UV.x*16.);
	float u=clamp(UV.y,.0,1.);
	tissue=code;
	veil=u;
	local=VERTEX;
	float rhythm=(age*.691+offset);
	float bell=push(rhythm);
	float tail=push(rhythm-.264*u);
	float a=atan(VERTEX.z,VERTEX.x);
	float r=length(VERTEX.xz);
	float hood=max(bell*.44,tail);
	pulse=bell;
	float flex=.063+.292*smoothstep(.038,.212,r);
	float factor=1.-flex*hood;
	float rise=.016*bell-.063*pow(r/.205,3.)*hood;
	if(code<3.51){
		VERTEX.xz*=factor;
		VERTEX.y+=rise;
		VERTEX.y+=.0082*sin(a*4.+rhythm*6.283)*r/.205;
		NORMAL.xz/=max(.56,factor);
		NORMAL.y*=1.-.27*tail;
		NORMAL=normalize(NORMAL);
	}else if(code<4.5){
		VERTEX.xz*=factor;
		VERTEX.y+=rise*(1.-u*.326);
		VERTEX.x+=.024*u*sin(age*2.346-a*.98-2.61*u);
		VERTEX.z+=.046*u*u+.018*u*cos(age*2.619+a-2.37*u);
	}else{
		VERTEX.y+=.008*bell-.022*tail*u;
		VERTEX.x+=u*(.032*cos(age*2.73-2.33*u)+.021*sin(age*1.735-4.23*u));
		VERTEX.z+=u*.032*sin(age*2.06-2.27*u)+u*u*.093;
		VERTEX.xz*=1.-.183*tail;
	}
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 dye=COLOR.rgb;
	float facing=clamp(dot(VIEW,NORMAL),.0,1.);
	float edge=pow(1.-facing,1.142);
	float opacity=.52;
	float scatter=.17;
	float refract_share=.0;
	vec3 transmitted=vec3(.0);
	float radius=length(local.xz);
	float net=texture(vein,local.xz*3.11+local.y*.631).g;
	if(tissue<.5){
		float rim=smoothstep(.833,.999,veil);
		float angle=atan(local.z,local.x+.0001);
		float caps=pow(abs(cos(8.*angle+.08*sin(65.*radius))),28.);
		float organ=rim*(.19+.53*caps);
		opacity=.047+.216*edge+.079*organ+.031*net;
		scatter=.074+.157*edge+.117*organ;
		if(detail>.5){
			// The water-rich tissue has a small index contrast. Keep the
			// background displacement local to the curved, thicker lobes.
			float lobe=.942+.159*sin(angle*8.+radius*87.);
			float thickness=clamp(1.-abs(2.*veil-1.),.0,1.);
			float bend=(.019+.015*thickness)*lobe*(1.-.412*edge);
			vec2 shift=NORMAL.xy*vec2(-.53,1.)*bend/max(.303,-VERTEX.z);
			vec2 sx=SCREEN_UV+shift;
			transmitted=textureLod(window,clamp(sx,vec2(.0),vec2(1.)),.0).rgb;
			refract_share=.646*(1.-.61*edge);
			opacity+=.159*refract_share;
		}
	}else if(tissue<1.5){
		opacity=.406;
		scatter=.31;
	}else if(tissue<3.5){
		opacity=.579;
		scatter=.417;
	}else if(tissue<4.5){
		opacity=.527*(1.-.71*veil);
		scatter=.341;
	}else{
		opacity=.138+.146*edge+.052*net;
		scatter=.147+.159*edge;
		if(tissue>5.5){opacity*=.798;scatter*=.681;}
	}
	float shine=.679+.734*edge+.11*pulse;
	dye*=.745+.397*net;
	ALBEDO=dye*(1.-refract_share);
	ROUGHNESS=.238+.064*net;
	METALLIC=.081;
	BACKLIGHT=dye*.351*(1.-refract_share);
	EMISSION=mix(dye*scatter*brightness*shine,transmitted*vec3(.977,.996,1.),refract_share);
	if(OUTPUT_IS_SRGB){ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.468));EMISSION*=.793;}
	ALPHA=clamp(opacity,.0,.882);
}
