shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://assets/well/kinematics.gdshaderinc"

varying vec3 local;
varying vec3 foam;
varying float skin;

void vertex(){
	float event=UV2.x;
	vec2 radial=VERTEX.xz;
	vec2 across=vec2(radial.y,-radial.x);
	float t=motion.x;
	float v=UV.y;
	float phase=UV.x*TAU;
	float u=UV.x;
	// Asymmetric releases around the roof, the equipment ring and the lower hoop.
	float pitch=.058*sin(phase*5.+.219)+.033*cos(phase*9.+event)+.043*sin(phase*3.-event);
	float centre=1.141+pitch;
	float peak=.956;
	float life=.533;
	float radius=shoulder(t);
	float reach=.597;
	if(event==1.){
		centre=1.797+pitch;
		peak=.743;
		life=.714;
		radius=1.655;
		reach=.612;
	}else if(event==2.){
		centre=2.728+pitch;
		peak=.795;
		life=.467;
		radius=1.64;
		reach=.564;
	}else if(event==3.){
		centre=3.251+pitch;
		peak=.471;
		life=.534;
		radius=1.435;
		reach=.382;
	}
	float a=clamp((t-centre)/life,-1.,1.);
	float energy=(1.-a*a)*(1.-a*a);
	float scallop=textureLod(sea,radial*.615+vec2(event*.384,t*.042),2.232).b;
	float teeth=textureLod(sea,radial*1.163+vec2(event*.17,t*.139),2.447).a;
	float lobes=.469+.213*cos(phase*5.+event*3.19)+.147*cos(phase*13.-t*2.9)+.128*cos(phase*23.+t*4.483);
	float imprint=clamp(.39*lobes+.981*scallop+.348*teeth-.321,.012,1.078);
	float up=peak*energy*(.177+imprint);
	// Parabolic crest. The bottom is buried below the opaque water mesh.
	float y=TIDE-.216+v*(up+.307)+.221*v*(1.-v)*energy;
	float at=radius+.017+energy*(.139+.164*a+reach*(.231*v+.58*v*v)*(.559+.49*imprint));
	at+=.086*(scallop-.5)*v;
	vec2 tip=radial*at+across*(teeth-.5)*.115*v*v;
	local=vec3(tip.x,y,tip.y);
	VERTEX=local;
	foam=vec3(energy,imprint,phase*1.6);
	skin=event;
}
void fragment(){
	float t=motion.x;
	vec2 basis=vec2(foam.z,local.y-TIDE);
	vec4 a=texture(sea,basis*vec2(.937,.58)+vec2(skin,-.417*t));
	vec4 b=texture(sea,basis*vec2(1.194,1.046)+vec2(.347*skin,-.786*t)+(a.rg-.5)*.138);
	vec4 c=texture(sea,basis*vec2(2.726,1.645)+vec2(-.08*t,-t*1.326));
	float cut=smoothstep(.318,.627,a.b*.643+b.b*.432+c.a*.313-.389*UV.y);
	float veil=1.-smoothstep(.513,.984,UV.y+.347*(.5-c.b));
	float root=smoothstep(TIDE+.012,TIDE+.231,local.y);
	float transparent=clamp((cut+.133)*veil*root*foam.x,.0,1.);
	float white=clamp(.679*a.b+.321*b.b+.436*c.a-.069,.121,1.);
	vec3 colour=mix(vec3(.087,.251,.286),vec3(.641,.784,.824),white);
	if(OUTPUT_IS_SRGB)colour=.781*pow(colour,vec3(.529));
	vec3 n=normalize(cross(dFdx(local),dFdy(local)));
	n=normalize(mix(n*sign(n.y),vec3(.0,1.,.0),.436)+vec3(b.r-.5,.0,b.g-.5)*.748);
	NORMAL=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*n);
	ALBEDO=colour;
	EMISSION=colour*(.167+.217*white);
	ROUGHNESS=.196+.18*white;
	SPECULAR=.519;
	ALPHA=transparent*(.372+.407*white);
}
