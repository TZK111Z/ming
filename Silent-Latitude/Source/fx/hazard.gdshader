shader_type spatial;
render_mode cull_disabled,depth_draw_never,unshaded,blend_add,shadows_disabled;
varying vec4 tint;
varying vec4 params;
void vertex(){
	tint=COLOR;
	params=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float x=length(q);
	float r=abs(x-.967);
	float v=atan(q.y,q.x)/6.28318;
	float scale=max(.005,params.z);
	float edge=1.-smoothstep(.0,scale,r);
	float halo=1.-smoothstep(scale,3.89*scale,r);
	float incoming=(1.-smoothstep(.0,.018,abs(x-.913*(1.-params.x))))*params.y;
	float ticks=step(.306,fract(v*54.))*smoothstep(.89,.95,x)*(1.-smoothstep(.965,1.,x));
	float target=params.y*(.07+.03*cos(x*141.))*(1.-smoothstep(.55,.973,x));
	ALBEDO=tint.rgb*2.556;
	ALPHA=(edge*.587+halo*.237+incoming*.517+ticks*.38+target)*tint.a;
}
