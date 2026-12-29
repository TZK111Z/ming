shader_type spatial;
render_mode skip_vertex_transform,cull_back,diffuse_burley,specular_schlick_ggx;
uniform float t=0.;
varying float bright;
void vertex(){
	vec4 p=INSTANCE_CUSTOM;
	float begin=4.+p.r*20.;
	float vy=p.b*64.-28.;
	float V=p.g*28.;
	float seed=p.a;
	vec3 dir=MODEL_MATRIX[2].xyz;
	float life=length(dir);
	dir/=life;
	float age=clamp(t-begin,.0,life);
	float spin=seed*8.613+age*(2.93+seed*4.21);
	vec3 pivot=normalize(vec3(seed*2.-1.,.243,cos(seed*31.776)));
	float s=sin(spin),c=cos(spin);
	vec3 centre=MODEL_MATRIX[3].xyz+dir*(V*age);
	centre.y+=age*(vy-4.905*age);
	float a=length(MODEL_MATRIX[0].xyz);
	float b=length(MODEL_MATRIX[1].xyz);
	vec3 scales=vec3(a,b*(.321+.579*fract(seed*41.263)),a*(.43+.739*seed));
	vec3 point=(VERTEX+vec3(.0,.227,.0))*scales;
	point.x+=.361*point.y*(seed-.53);
	point.z+=.241*point.x*cos(seed*41.783);
	point*=.927+.16*sin(7.293*VERTEX.x-4.36*VERTEX.z+115.43*seed);
	point=c*point+s*cross(pivot,point)+(1.-c)*pivot*dot(pivot,point);
	vec3 n=normalize(NORMAL/scales);
	n=c*n+s*cross(pivot,n)+(1.-c)*pivot*dot(pivot,n);
	float grow=smoothstep(.0,.054,age)*(1.-smoothstep(life-.073,life,age));
	vec3 local=centre+point*grow;
	bright=(.783+.497*seed)*(.742+.47*COLOR.r);
	VERTEX=(VIEW_MATRIX*vec4(local,1.)).xyz;
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
}
void fragment(){
	float s=smoothstep(-.37,.883,NORMAL.y);
	ALBEDO=mix(vec3(.219,.591,.727),vec3(.814,.916,.987),s)*bright;
	EMISSION=vec3(.036,.081,.128)*bright*(.373+.527*s);
	ROUGHNESS=.469;
}
