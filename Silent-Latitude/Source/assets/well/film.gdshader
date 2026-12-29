shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://assets/well/kinematics.gdshaderinc"

varying vec3 local;
varying vec3 radial;
varying vec3 wet_normal;

void vertex(){
	local=VERTEX;
	local.y+=START+motion.y;
	radial=normalize(vec3(local.x,.0,local.z));
	wet_normal=radial*UV2.x+vec3(0.,UV2.y,.0);
	VERTEX=local;
}
void fragment(){
	float t=motion.x;
	float angle=UV.x*TAU;
	float z=UV.y;
	float k=local.y-TIDE;
	// Gravity pulls thin streams into channels along the vertical welds. The forward
	// door and the four window cut-outs remain real openings in the mesh at every pose.
	float tick=abs(fract(.5+5.*UV.x)-.5)*2.041;
	float aperture=smoothstep(.416,.49,length(vec2(tick,z-2.477)));
	float front=1.-step(.101,min(UV.x,1.-UV.x));
	aperture=mix(aperture,1.-smoothstep(.907,1.063,z)* (1.-smoothstep(3.163,3.438,z)),front);
	float phase=z+(.473+1.18*smoothstep(.744,2.629,t))*t;
	vec4 a=texture(sea,vec2(UV.x*5.,phase*.084));
	vec4 b=texture(sea,vec2(UV.x*14.,phase*.222+.036*a.r));
	vec4 c=texture(sea,vec2(UV.x*27.,phase*.611+.12*b.g));
	float rivulet=smoothstep(.454,.63,a.b*.483+b.b*.437+c.b*.127);
	float wet=smoothstep(-.09,.17,k)*(1.-smoothstep(3.254,9.372,t+.271*z));
	float runoff=(1.-smoothstep(.413,2.179,k+.163*(t-1.861)));
	float bead=smoothstep(.742,.883,b.a*.688+c.b*.312);
	float shine=clamp(.117+.395*rivulet+.346*bead+.441*runoff,.0,1.);
	vec3 across=normalize(cross(vec3(.0,1.,.0),radial));
	vec3 n=normalize(wet_normal+across*(a.r-.5)*.388+vec3(.0,(c.g-.5)*.196,.0));
	NORMAL=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*n);
	float edge=pow(1.-max(.0,dot(NORMAL,VIEW)),2.927);
	vec3 colour=mix(vec3(.014,.047,.059),vec3(.279,.437,.486),.42*rivulet+.36*bead+.212*edge);
	float hot=pow(max(.0,dot(reflect(-VIEW,NORMAL),normalize(vec3(.251,.631,.689)))),32.);
	colour+=vec3(.664,.742,.787)*hot;
	if(OUTPUT_IS_SRGB)colour=.777*pow(colour,vec3(.534));
	ALBEDO=colour;
	EMISSION=colour*(.143+edge*.38);
	ROUGHNESS=.116+.061*b.b;
	METALLIC=.28;
	SPECULAR=.69;
	ALPHA=aperture*wet*(.061+.24*shine+.237*hot+.16*edge);
}
