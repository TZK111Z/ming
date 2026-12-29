shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,diffuse_lambert,skip_vertex_transform;
#include "res://assets/well/kinematics.gdshaderinc"

varying vec4 density;
varying vec2 drift;
varying float highlight;

void vertex(){
	vec4 rand=INSTANCE_CUSTOM;
	float event=fract(91.07*rand.x+13.6*rand.y);
	float fine=fract(43.689*rand.z+rand.w);
	float phase=TAU*rand.x;
	vec3 ray=vec3(sin(phase),.0,cos(phase));
	vec3 side=vec3(ray.z,.0,-ray.x);
	float t=motion.x;
	float mist=.0;
	float alpha=.0;
	float width=.0;
	float age=.0;
	float release=.0;
	float warmth=.0;
	vec3 at=vec3(0.);
	vec3 speed=vec3(0.);
	if(INSTANCE_ID<3920){
		// Four releases, with the strongest one shed from the rising shoulder.
		float energy=1.;
		release=.558+.839*rand.y;
		if(event>.363){
			release=1.322+1.263*rand.y;
			energy=.816;
		}
		if(event>.665){
			release=2.497+.571*rand.y;
			energy=.912;
		}
		if(event>.884){
			release=3.038+.466*rand.y;
			energy=.661;
		}
		release+=.058*sin(phase*5.+.219)+.033*cos(phase*9.);
		float burst=.5+.5*cos(phase*7.-2.847*release);
		age=max(.0,t-release);
		float radius=shoulder(release)+.059+.269*rand.w;
		float lateral=.432+1.591*rand.z*energy+.373*fine;
		float up=(1.416+1.545*rand.w+1.414*pow(fine,2.)+.871*burst)*energy;
		at=ray*radius;
		at.y=TIDE+.131+burst*.117;
		if(INSTANCE_ID>=3392){
			mist=1.;
			float normalized=age/(.428+.609*rand.w);
			at+=ray*lateral*age*.591+side*age*(rand.y-.5)*.68;
			at.y+=.84*energy*(1.-exp(-age*3.614))*(.436+.527*fine)+.137*age;
			width=(.147+.512*(1.-exp(-age*3.76)))*(.738+.738*rand.z);
			alpha=.139*energy*smoothstep(.0,.094,age)*(1.-smoothstep(.021,1.,normalized));
		}else{
			speed=ray*lateral+side*(rand.y-.5)*.693;
			speed.y=up;
			at+=speed*age;
			at.y-=4.905*age*age;
			speed.y-=9.81*age;
			width=.0041+.018*pow(fract(137.*rand.x),2.31);
			alpha=(.482+.314*fine)*smoothstep(.0,.028,age)*smoothstep(TIDE-.164,TIDE+.08,at.y);
		}
	}else{
		// Individual beads keep falling after the coherent water sheets have broken up.
		float group=fract(46.952*rand.z+rand.x*.471);
		vec3 origin=ray*1.719;
		origin.y=3.392;
		float start=1.287;
		float retention=4.734;
		if(group>.184){
			origin.y=.923;
			start=2.686;
			retention=5.73;
		}
		if(group>.396){
			origin=ray*1.403;
			origin.y=.263;
			start=3.031;
			retention=5.371;
		}
		if(group>.526){
			float theta=TAU*(1.+floor(3.9999*rand.x))*.2;
			vec3 outward=vec3(sin(theta),.0,cos(theta));
			float span=.711*(fine-.5);
			origin=outward*1.746+vec3(outward.z,.0,-outward.x)*span;
			origin.y=2.477-sqrt(.442*.442-span*span);
			start=2.039;
			retention=6.292;
		}
		if(group>.667){
			float theta=TAU*(.125+floor(3.9999*rand.x)*.25);
			vec3 outward=vec3(sin(theta),.0,cos(theta));
			origin=outward*(fine>.318?1.742:1.292)+vec3(outward.z,.0,-outward.x)*(.461*(rand.z-.5));
			origin.y=.015;
			start=3.378;
			retention=9.182;
		}
		if(group>.769){
			float side_x=sign(rand.x-.5);
			origin=vec3(side_x*(1.722+.127*ray.x),1.047,.13+.166*ray.z);
			start=2.576;
			if(fine>.503){
				origin=vec3(side_x*(1.718+.17*ray.x),3.471,-.077+.182*ray.z);
				start=1.259;
			}
			retention=4.472;
		}
		if(group>.848){
			origin=vec3(ray.x*.739,4.321,ray.z*.739);
			start=.687;
			retention=2.751;
		}
		if(group>.913){
			origin=vec3(5.996*(rand.x-.5),6.113,-3.723);
			start=-.413;
			retention=4.144;
		}
		if(group>.967){
			origin=vec3(.273*ray.x,5.682,.361*ray.z);
			start=-.211;
			retention=3.767;
		}
		release=start+.174*event+retention*pow(rand.y,2.492);
		age=max(.0,t-release);
		float q=clamp(.25*release,.0,1.);
		float initial=7.821*q*(1.-q);
		at=origin+vec3(.0,bell(release),.0);
		speed=ray*(.009+.253*fine);
		speed.y=initial*.731-.094-.334*rand.w;
		at+=speed*age;
		at.y-=4.905*age*age;
		speed.y-=9.81*age;
		width=.0057+.014*pow(rand.w,1.86);
		float lost=smoothstep(1.1,1.397,at.z)*smoothstep(4.055,4.448,t);
		alpha=(.331+.436*fine)*smoothstep(.0,.027,age)*smoothstep(TIDE-.129,TIDE+.068,at.y)*(1.-lost);
		warmth=.231;
	}
	// Orient the drop in view space along its projected physical velocity.
	vec3 point=(MODELVIEW_MATRIX*vec4(at,1.)).xyz;
	vec2 projected=(MODELVIEW_MATRIX*vec4(speed,.0)).xy;
	vec2 along=normalize(projected+vec2(.0001,.0003));
	vec2 across=vec2(along.y,-along.x);
	float streak=width*1.464+.011*min(5.5,length(projected));
	if(mist>.5){
		float spin=phase+age*(rand.y-.5);
		along=vec2(sin(spin),cos(spin));
		across=vec2(along.y,-along.x);
		streak=width*(.839+.492*rand.w);
	}
	vec2 delta=VERTEX.xy;
	point.xy+=(across*delta.x*width+along*delta.y*streak)*step(.0004,alpha);
	VERTEX=point;
	NORMAL=vec3(.0,.0,1.);
	density=vec4(alpha,mist,fine,warmth);
	drift=rand.yz+vec2(-.167*age,.152*age);
	highlight=rand.w;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float edge=dot(p,p);
	float alpha=density.x;
	float glint=0.;
	if(density.y>.5){
		vec4 detail=texture(sea,drift+p*.157);
		alpha*=pow(max(.0,1.-edge),2.146)*smoothstep(.231,.723,detail.b*.717+detail.a*.283);
	}else{
		alpha*=1.-smoothstep(.052,.933,edge);
		glint=smoothstep(.812,1.,1.-abs(p.x+.17))*smoothstep(.0,1.,UV.y);
	}
	vec3 base=mix(vec3(.263,.41,.487),vec3(.774,.874,.917),density.z*.755+.213);
	base+=vec3(.136,.072,.009)*density.w;
	if(OUTPUT_IS_SRGB)base=.784*pow(base,vec3(.453));
	ALBEDO=base;
	EMISSION=base*(.262+highlight*.247+glint*.644);
	ROUGHNESS=.214;
	SPECULAR=.336;
	ALPHA=alpha;
}
