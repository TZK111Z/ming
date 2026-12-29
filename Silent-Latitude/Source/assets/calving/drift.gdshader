shader_type spatial;
render_mode blend_mix,unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float seconds=0.;
uniform vec4 guide=vec4(0.);
varying float alpha;
varying float frost;
varying vec3 light_level;

void vertex(){
	vec4 rng=INSTANCE_CUSTOM;
	// Pick the nearest copy of each snow crystal from a continuously advected 3D field.
	vec3 eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	float span=21.+27.*rng.a;
	float phase=rng.x*43.827+rng.b*146.2;
	float t=seconds;
	float weight=.74+.651*pow(rng.g,1.661);
	vec3 drift=weight*vec3(3.214,-1.456,.89)+vec3(.474*rng.r,-.442*rng.b,-.751*rng.g);
	vec3 gust=vec3(.313*sin(.981*t+phase),.217*cos(1.729*t+.19*phase),.238*sin(1.161*t-phase));
	vec3 region=fract(rng.rgb+(drift*t+gust-eye)/span)-.5;
	vec3 p=eye+region*span;
	vec3 q=abs(region);
	float radius=max(q.x,max(q.y,q.z));
	float fade=(1.-smoothstep(.384,.493,radius))*smoothstep(.143,1.157,p.y);
	vec3 view=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	float range_m=-view.z;
	fade*=smoothstep(.791,2.479,range_m);
	fade*=1.-smoothstep(16.,28.,range_m);
	float width=.0073+.0117*rng.g*rng.g;
	float wobble=.62+.278*cos(phase*5.9-t*7.317);
	frost=1.-smoothstep(1.118,3.516,range_m);
	float size=max(width,range_m*.00108)+.016*frost;
	vec2 v=(MODELVIEW_MATRIX*vec4(drift+gust,.0)).xy;
	vec2 along=normalize(v+vec2(.0001,.0001));
	vec2 across=vec2(-along.y,along.x);
	float trail=length(v)*.0098+size;
	view.xy+=(along*trail*VERTEX.y+across*size*VERTEX.x)*step(.001,fade);
	float shimmer=(.686+.38*wobble)*width/size;
	alpha=.498*fade*shimmer;
	float lit=guide.w*exp(-.519*length(p-guide.xyz));
	float shore=step(24.875,seconds)*exp(-.181*length(p-vec3(-8.,5.,-2.)));
	light_level=vec3(.173,.339,.557)*(.57+.68*wobble)+vec3(.786,.471,.191)*(lit+shore);
	VERTEX=view;
	NORMAL=vec3(.0,.0,1.);
}

void fragment(){
	vec2 g=2.*UV-1.;
	float opacity=1.-smoothstep(.018,.993,dot(g,g));
	vec3 c=light_level;
	if(OUTPUT_IS_SRGB)c=.871*pow(c,vec3(.472));
	ALBEDO=c;
	ALPHA=clamp(opacity*alpha*(1.-.578*frost),.0,.692);
}
