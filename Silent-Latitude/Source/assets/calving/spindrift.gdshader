shader_type spatial;
render_mode unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,blend_mix,fog_disabled,shadows_disabled;
uniform sampler2D atlas:filter_linear_mipmap,repeat_disable;
uniform highp sampler2D background:hint_depth_texture,filter_nearest,repeat_disable;
uniform float t=0.;
uniform bool steam=false;
varying vec2 coord;
varying float opacity;
varying float lightness;
varying float softness;
void vertex(){
	vec4 p=INSTANCE_CUSTOM;
	float start=(steam?24.:4.)+20.*p.r;
	float speed=p.g*28.;
	float vy=p.b*64.-28.;
	float seed=p.a;
	vec3 dir=MODEL_MATRIX[2].xyz;
	float life=length(dir);
	dir/=life;
	float elapsed=clamp(t-start,.0,life);
	float phase=elapsed/life;
	vec3 flow=dir*speed;
	flow.y=vy;
	vec3 course=mat3(VIEW_MATRIX)*flow;
	float angle=atan(-course.x,abs(course.y)+.0001);
	float jet=smoothstep(4.441,10.682,length(flow))*(1.-smoothstep(3.184,5.779,life))*(1.-smoothstep(.32,.783,phase));
	float roll=angle+(seed-.5)*(.317+(1.-jet)*(3.245+.496*elapsed));
	float c=cos(roll),s=sin(roll);
	vec2 sizes=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	sizes*=vec2(1.-.39*jet,1.+1.127*jet);
	float inflate=.16+.854*sqrt(phase)+phase*.592;
	vec3 centre=MODEL_MATRIX[3].xyz+dir*speed*elapsed/(1.+.313*elapsed);
	centre+=vec3(.611,.0,.352)*elapsed*elapsed/(1.+.836*elapsed);
	float grav=steam?.031:mix(2.24,.338,smoothstep(2.367,5.953,life));
	centre.y+=elapsed*(vy/(1.+.389*elapsed)-grav*elapsed);
	vec3 position=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	position.xy+=mat2(vec2(c,s),vec2(-s,c))*(VERTEX.xy*sizes)*inflate*step(.0001,phase)*(1.-step(.9999,phase));
	float index=floor(15.999*seed);
	coord=(vec2(mod(index,4.),floor(index*.25))+mix(vec2(.012),vec2(.988),UV))*.25;
	opacity=COLOR.a*smoothstep(.0,.103,phase)*(1.-smoothstep(.312,1.,phase));
	opacity*=smoothstep(.397,3.187,-position.z);
	opacity*=1.-.429*smoothstep(9.,18.4,centre.y-MODEL_MATRIX[3].y);
	lightness=(.51+.463*seed)*(.466+.31*smoothstep(.0,.62,phase)+.417*smoothstep(.0,8.,centre.y));
	softness=max(.067,min(sizes.x,sizes.y)*.197*inflate);
	VERTEX=position;
	NORMAL=vec3(.0,.0,1.);
}
void fragment(){
	vec3 sample3d=texture(atlas,coord).rgb;
	if(sample3d.r*opacity<.003)discard;
	float raw=textureLod(background,SCREEN_UV,.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw=raw*2.-1.;
	#endif
	vec4 prior=INV_PROJECTION_MATRIX*vec4(.0,.0,raw,1.);
	float behind=VERTEX.z-prior.z/max(.000001,prior.w);
	float contact=smoothstep(.0,softness,behind);
	float lit=clamp((sample3d.g*.787+sample3d.b*.324)*lightness,.0,1.);
	vec3 c=mix(vec3(.008,.034,.083),vec3(.269,.462,.619),lit);
	c=mix(c,vec3(.033,.068,.117),smoothstep(9.,139.,length(VERTEX))*.48);
	if(steam)c=mix(c,vec3(.252,.341,.416),.49);
	if(OUTPUT_IS_SRGB)c=.816*pow(c,vec3(.479));
	ALBEDO=c;
	ALPHA=clamp((sample3d.r-.009)*contact*opacity,.0,.938);
}
