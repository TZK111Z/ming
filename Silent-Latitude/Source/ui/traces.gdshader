shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying float alpha;
varying float brightness;
void vertex() {
	vec3 start=INSTANCE_CUSTOM.xyz;
	float flip=INSTANCE_CUSTOM.w;
	float t=TIME*(.74+.42*flip);
	float s=sin(t*1.7+flip*47.);
	float h=cos(t*1.29+start.y*35.);
	vec3 speed=vec3(-1.872,-.785,.367)*(.81+.43*start.z);
	vec3 scatter=vec3(.198*s,.091*h,.136*s*h);
	vec3 b=vec3(7.,4.7,6.);
	vec3 q=mod(start*b+speed*t+scatter,b)+vec3(-3.,-.52,-1.82);
	vec4 eye=VIEW_MATRIX*vec4(q,1.);
	vec2 wind=(VIEW_MATRIX*vec4(speed+.54*scatter,0.)).xy;
	vec2 along=normalize(wind+vec2(.00001));
	float near=1.-smoothstep(.145,1.05,-eye.z);
	float radius=.00145+.0049*flip*flip+near*.011;
	float width=.008+.0033*flip+.022*near;
	vec2 off=(along*width*VERTEX.x+vec2(along.y,-along.x)*radius*VERTEX.y)*2.;
	VERTEX=(INV_VIEW_MATRIX*vec4(eye.xy+off,eye.z,1.)).xyz;
	brightness=.369+flip*.481;
	alpha=(1.-near*.77)*(.16+flip*.31)*smoothstep(.18,.68,-eye.z)*(1.-smoothstep(2.29,4.6,-eye.z));
}
void fragment(){
	vec2 v=UV*2.-1.;
	ALBEDO=vec3(.771,.923,1.)*brightness;
	ALPHA=alpha*(1.-smoothstep(.05,1.,dot(v,v)));
}