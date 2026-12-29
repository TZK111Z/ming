shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float clock=.0;
uniform vec3 origin;
uniform vec3 direction;
uniform float power;
uniform float reach=2.634;
uniform float lamps;
varying float energy;
varying float blue;
void vertex(){
	vec3 phase=INSTANCE_CUSTOM.xyz;
	vec3 p=MODEL_MATRIX[3].xyz;
	float u=phase.x;
	float a=phase.y;
	float s=phase.z;
	p+=vec3(.151*sin(2.37*u+.271*clock)+.114*cos(.51*clock+a*13.24),.189*sin(a*6.28+.239*clock)+.083*cos(u*8.24+.38*clock),.137*sin(s*7.87+.54*clock));
	vec3 p0=p-origin;
	float d=dot(p0,direction);
	float z=clamp(d,.0,2.8);
	float ring=.038+z*.277;
	float cone=power*smoothstep(.02,.11,d)*(1.-smoothstep(reach*.752,reach,d));
	cone*=1.-smoothstep(.0,1.,length(p0-z*direction)/ring);
	float y=p.y+.446*p.x;
	float sun=(1.-smoothstep(.47,1.64,abs(y-1.345)))*(1.-smoothstep(.821,3.372,p.x));
	float light=.002+.019*lamps+.19*sun+.656*cone;
	float glint=.54+.453*sin(s*78.21+.889*clock);
	energy=light*glint*(.291+.698*u);
	blue=clamp(.114+.56*cone+.36*lamps,.0,1.);
	vec3 q=(VIEW_MATRIX*vec4(p,1.)).xyz;
	float cam=-q.z;
	energy*=smoothstep(.22,.66,cam);
	float size=(.00231+.00926*pow(a,4.))*(.664+.419*cam);
	q.xy+=VERTEX.xy*size;
	POSITION=PROJECTION_MATRIX*vec4(q,1.);
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float a=dot(uv,uv);
	float d=exp(-6.64*a)*(1.-smoothstep(.3,.97,a));
	ALBEDO=mix(vec3(1.,.541,.173),vec3(1.,.919,.741),blue);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO*=min(.78,energy*d*1.32);
	ALPHA=1.;
	#else
	ALPHA=min(.78,energy*d);
	#endif
}
