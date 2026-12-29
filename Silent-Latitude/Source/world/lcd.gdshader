shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 tone : source_color=vec3(0.21,.85,.91);
uniform float seed=0.0;
uniform float mode=0.0;
uniform float level=1.0;
uniform float progress=0.;
void fragment(){
	vec2 p=UV;
	float t=TIME+seed;
	vec2 edge=smoothstep(vec2(.479,.458),vec2(.5),abs(p-.5));
	float back=.04+.014*cos(15.*p.y+t)+.004*sin(44.*p.y-t);
	float scan=1.-.12*smoothstep(.54,.8,fract(p.y*128.));
	float banner=step(p.y,.237)*.088;
	float xstep=step(.078,p.x)*step(p.x,.921);
	float divider=step(abs(p.y-.233),.0022);
	float lower=xstep*step(abs(p.y-.85),.021)*(.12+.55*step(p.x,.081+.84*progress));
	float status=step(.91,p.x)*step(p.x,.926)*step(.315,p.y)*step(p.y,.76)*(.29+.19*sin(2.79*t));
	if(mode>1.9 && mode<2.5) {banner*=.57;status*=.0;lower*=.0;}
	float rgb=level*scan*(back+banner+divider*.37+status+lower);
	ALBEDO=vec3(.0025,.006,.008)+tone*rgb*(1.-.52*max(edge.x,edge.y));
}
