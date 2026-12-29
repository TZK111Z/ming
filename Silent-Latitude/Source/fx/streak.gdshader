shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,blend_add,depth_draw_never;
varying vec4 luminous;
varying vec4 kind;
void vertex(){
	luminous=COLOR;
	kind=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float radius2=dot(q,q);
	float core;
	vec3 col=luminous.rgb;
	float hot=.0;
	if(kind.x<.5){
		// Thin molten streaks, weighted towards their leading end.
		float falloff=1.-smoothstep(.0,1.,abs(q.x));
		float taper=1.-smoothstep(.32,1.,abs(q.y-.026));
		core=(falloff*falloff+.261*falloff)*taper*(.44+.66*UV.y);
		hot=falloff*falloff*taper*.5;
	}else if(kind.x<1.5){
		// A spark's secondary bloom in humid air.
		core=max(0.,1.-sqrt(radius2));
		core=core*core*core;
		hot=core*.31;
	}else if(kind.x<2.5){
		// Uneven propellant burst. No flat texture card.
		float theta=atan(q.y,q.x)+kind.z;
		float n=sin(5.*theta+kind.y)*.14+sin(12.*theta-.9)*.07+cos(31.*theta+kind.w)*.059;
		float w=length(q)*(.856+.236*n);
		float v=w-n*smoothstep(.06,.356,w)*.746;
		core=max(.0,1.-smoothstep(.0,.841,v));
		hot=1.-smoothstep(.0,.48,v);
		core=core*core;
	}else{
		float rim=abs(sqrt(radius2)-.73);
		core=(1.-smoothstep(.0,.163,rim))*.76+(1.-smoothstep(.008,.34,rim))*.17;
		hot=core*.76;
	}
	ALBEDO=(col+vec3(.31,.28,.126)*hot)*kind.y;
	ALPHA=core*luminous.a;
}
