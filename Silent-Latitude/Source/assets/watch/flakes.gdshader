shader_type spatial;
render_mode blend_add,unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec3 tint=vec3(.672,.846,1.);
uniform vec4 optics=vec4(0.,1.,40.,.108635);
uniform float seed=.0;
varying float intensity;
varying float sprite;
varying float glare;

void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float t=optics.x+seed;
	float d=.191+13.613*pow(r.r,1.264);
	float radius=.128+d*optics.w;
	float speed=.217+.363*r.g;
	float width=.0034+.0116*pow(r.b,2.);
	vec3 fall=vec3(.215,-1.13,.08)*speed;
	vec3 centre=(MODEL_MATRIX*vec4(.0,.0,d,1.)).xyz;
	// For each slice, take the nearest crystal from a drifting world lattice.
	// Wind is independent of pan/tilt, also when the game clock is many minutes old.
	float period=radius*2.084;
	vec3 cell=fract(r.gba+(fall*t-centre)/period)-.5;
	vec3 q=vec3(.0,.0,d)+transpose(mat3(MODEL_MATRIX))*cell*period;
	float boundary=max(max(abs(cell.x),abs(cell.y)),abs(cell.z));
	float fade=1.-smoothstep(.39,.5,boundary);
	float cone=max(.002,q.z*optics.w+.22*exp(-4.*q.z));
	fade*=1.-smoothstep(.43,1.,length(q.xy)/cone);
	fade*=smoothstep(.02,.23,q.z)*(1.-smoothstep(min(9.04,optics.z*.84),min(13.81,optics.z),q.z));
	float bright=fade*(.448+.914*r.r)*(.753+.213*cos(r.a*63.07+t*5.99));
	vec3 point=(MODELVIEW_MATRIX*vec4(q,1.)).xyz;
	vec2 wind=(VIEW_MATRIX*vec4(fall,.0)).xy;
	vec2 along=normalize(wind+vec2(.00001,.00002));
	vec2 normal=vec2(along.y,-along.x);
	float tail=width*1.293+.018*length(wind);
	sprite=.0;
	glare=.0;
	if(INSTANCE_ID==0){
		// Soft lamp halo. Its centre is the physical aperture; ordinary depth testing
		// keeps the sprite behind the same machinery as the glass.
		point=MODELVIEW_MATRIX[3].xyz;
		vec3 direction=mat3(MODELVIEW_MATRIX)*vec3(.0,.0,1.);
		float facing=clamp(dot(direction,normalize(-point)),.0,1.);
		glare=pow(facing,48.);
		bright=(.352*pow(facing,2.)+.89*glare);
		point.z+=.083;
		width=2.182+2.006*glare;
		tail=width;
		along=vec2(.0,1.);
		normal=vec2(1.,.0);
		sprite=1.;
	}
	point.xy+=normal*width*VERTEX.x+along*tail*VERTEX.y;
	VERTEX=point;
	NORMAL=vec3(.0,.0,1.);
	intensity=bright*sqrt(max(.0,optics.y));
}
void fragment(){
	vec2 p=2.*UV-1.;
	float radius=length(p);
	float value=1.-smoothstep(.158,.984,radius);
	if(sprite>.5){
		float scale=exp(-5.939*radius);
		float streak=exp(-27.*abs(p.y))*exp(-2.591*abs(p.x));
		value=(.87*scale+glare*.125*streak)*(1.-smoothstep(.73,1.,radius));
	}
	vec3 light=tint*intensity;
	if(OUTPUT_IS_SRGB)light=.671*pow(max(vec3(0.),light),vec3(.74));
	ALBEDO=light;
	ALPHA=value;
}
