shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D chart : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fibers : filter_linear_mipmap,repeat_enable;
uniform vec3 tip;
uniform vec3 glove;
varying vec3 pos;
varying vec3 direction;
void vertex(){
	pos=VERTEX;
	direction=NORMAL;
}
float shadow(vec3 p,vec3 c,float radius,vec3 sun){
	float h=c.y-p.y;
	vec3 rel=c-p;
	float q=max(.0,dot(rel,sun));
	float gap=length(rel-sun*q);
	float blur=.009+.29*q;
	return (1.-smoothstep(radius-blur,radius+blur,gap))*smoothstep(-.021,.023,h)*(1.-smoothstep(.11,.442,q));
}
void fragment(){
	vec3 color=texture(chart,UV).rgb;
	vec3 noise=texture(fibers,UV*3.3).rgb;
	float small=.63*texture(fibers,UV*vec2(1.783,2.41)).b+.37*noise.r;
	vec3 n=normalize(direction);
	vec3 ray=normalize(vec3(-.71,2.432,-1.918)-pos);
	float lamp=max(dot(n,ray),.0);
	float wobble=length((UV-vec2(.551,.62))*vec2(.719,.472));
	float fringe=smoothstep(.172,.451,wobble);
	float spot=.97-.349*fringe;
	float ink=.823+.143*noise.g+.11*small;
	float mark=smoothstep(.623,.763,noise.r+.311*(small-.396));
	float dim=1.-.079*mark;
	float shadow0=shadow(pos,tip,.016,ray);
	shadow0=max(shadow0,shadow(pos,glove,.066,ray));
	shadow0=max(shadow0,shadow(pos,mix(glove,tip,.47),.03,ray));
	float stop=1.-.61*shadow0;
	float contact=exp(-length(pos-tip)*91.)+.739*exp(-max(.0,length(pos-glove)-.048)*27.);
	stop*=1.-.63*clamp(contact,.0,1.);
	vec3 paper=color*ink*dim*spot;
	vec3 cast=vec3(.132,.178,.197)+vec3(.536,.453,.294)*lamp*stop;
	// Soft transmitted light along the three folds, contact from the fingertip.
	float ridge=clamp(1.-abs(n.y),.0,.541);
	vec3 transmitted=paper*cast*(.979+.162*ridge)*stop;
	ROUGHNESS=.986;
	METALLIC=.0;
	SPECULAR=.013;
	ALBEDO=paper*.159*stop;
	EMISSION=transmitted;
}
