shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;

uniform sampler2D ceiling:filter_nearest,repeat_disable;
uniform vec4 chart=vec4(-2.,-2.,4.,4.);
uniform float stress=1.;
uniform float volume=34.;
uniform float spray=.86;
uniform vec3 current=vec3(3.02,-1.39,.84);
uniform vec3 tint:source_color=vec3(.78,.89,.97);
uniform vec3 eye=vec3(0.);
varying float strength;
varying float bar;
void vertex(){
	vec3 start=INSTANCE_CUSTOM.xyz;
	float r=INSTANCE_CUSTOM.w;
	float t=TIME*stress;
	vec3 vel=current*(.84+r*.43);
	float s=sin(t*1.42+start.x*42.+start.z*4.);
	float c=cos(t*.94+start.y*16.+start.z*23.);
	vec3 local=start*volume+vel*t+vec3(s,c*.675,c*s);
	vec3 pos=mod(local-eye+volume*.5,volume)-volume*.5;
	float d=length(pos);
	vec3 v=pos+eye;
	vec2 uv=(v.xz-chart.xy)/chart.zw;
	float occluded=0.;
	if(min(uv.x,uv.y)>.0&&max(uv.x,uv.y)<1.){
		vec3 map=textureLod(ceiling,uv,0.).rgb;
		occluded=map.r*step(v.y,map.g*128.-64.);
	}
	float size=.0042+.012*r*r;
	float motion=(.019+.045*r)*min(length(vel)*.229,1.85);
	float fade=smoothstep(.25,1.618,d)*(1.-smoothstep(volume*.301,volume*.5,d));
	strength=fade*spray*(.27+r*.61)*(1.-occluded)*smoothstep(-4.,-2.87,v.y);
	vec4 center=VIEW_MATRIX*vec4(v,1.);
	vec3 drift=(VIEW_MATRIX*vec4(vel+vec3(c,.28*s,s*c),0.)).xyz;
	vec2 tangent=normalize(drift.xy+vec2(.000001));
	vec2 facing=vec2(tangent.y,-tangent.x);
	vec2 sprite=(tangent*VERTEX.x*(motion+size)+facing*VERTEX.y*size)*2.;
	VERTEX=(INV_VIEW_MATRIX*vec4(center.xyz+vec3(sprite,0.),1.)).xyz;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(VERTEX,1.)).xyz;
	bar=.64+r*.29;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float mark=(1.-smoothstep(.075,1.,dot(q,q)));
	ALBEDO=tint*bar;
	ALPHA=mark*strength;
}
