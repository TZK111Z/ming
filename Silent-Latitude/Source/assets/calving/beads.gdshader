shader_type spatial;
render_mode unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,blend_mix,fog_disabled,shadows_disabled;
uniform float t=0.;
varying float lightness;
varying float alive;
void vertex(){
	vec4 p=INSTANCE_CUSTOM;
	float start=4.+p.r*20.;
	float vy=p.b*64.-28.;
	float kick=28.*p.g;
	float seed=p.a;
	vec3 course=MODEL_MATRIX[2].xyz;
	float life=length(course);
	course/=life;
	float a=clamp(t-start,.0,life);
	float drag=1.+a*(.046+.031*seed);
	vec3 centre=MODEL_MATRIX[3].xyz+course*kick*a/drag;
	float grav=4.905;
	centre.y+=a*(vy-grav*a);
	vec3 unit=course*kick/(drag*drag);
	unit.y=vy-2.*grav*a;
	vec2 wind=mat3(VIEW_MATRIX)[0].xy*unit.x+mat3(VIEW_MATRIX)[1].xy*unit.y+mat3(VIEW_MATRIX)[2].xy*unit.z;
	vec2 tangent=normalize(wind+vec2(.0001,.0002));
	vec2 across=vec2(tangent.y,-tangent.x);
	vec3 point=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	float width=length(MODEL_MATRIX[0].xyz);
	float w=max(width,-point.z*.000833);
	float stretch=length(MODEL_MATRIX[1].xyz);
	float tail=stretch+length(wind)*.008;
	float phase=a/life;
	alive=COLOR.a*smoothstep(.0,.094,phase)*(1.-smoothstep(.853,1.,phase))*min(1.,1.51*width/w);
	lightness=.447+.387*seed+.179*cos(11.61*a+seed*167.23);
	alive*=smoothstep(.571,3.74,-point.z);
	point.xy+=(across*w*VERTEX.x+tangent*tail*VERTEX.y)*step(.001,alive);
	VERTEX=point;
	NORMAL=vec3(.0,.0,1.);
}
void fragment(){
	vec2 q=2.*(UV-.5);
	float lens=1.-smoothstep(.061,.978,dot(q,q));
	vec3 c=vec3(.478,.729,.994)*lightness;
	if(OUTPUT_IS_SRGB)c=.764*pow(max(vec3(.0),c),vec3(.476));
	ALBEDO=c;
	ALPHA=clamp(alive*lens,.0,.927);
}
