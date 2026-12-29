shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 signal_color : source_color = vec4(.9,.18,.07,1.);
uniform float level : hint_range(0.,1.) = .0;
uniform float tick = .0;
uniform float contracted = .0;
uniform float touchdown = .0;
uniform float radius = 3.48;
uniform float ground_size = 9.;
uniform float lock_time = 0.;
uniform bool fixed_ring = false;
uniform bool quiet = false;

float ring(float r, float centre, float width, float aa){
	return 1.-smoothstep(width-aa, width+aa, abs(r-centre));
}
void fragment() {
	vec2 p=(UV-.5)*ground_size;
	float r=length(p);
	float aa=clamp(fwidth(r)*.77,.004,.072);
	float a=atan(p.x,p.y+.000001);
	float turn=(a+3.14159265)*.15915494;
	float z=radius;
	float pulse=(quiet ? .81 : .83+.17*sin(3.4*tick));
	float alpha=0.;
	float shadow=0.;
	if(fixed_ring){
		float div=abs(fract(turn*12.+.5)-.5);
		float cut=1.-smoothstep(.396,.422,div);
		float mark=1.-smoothstep(.008,.034,abs((r-2.525)-div*.474));
		float lane=ring(r,z+.126,.026,aa)+ring(r,z,.046,aa);
		float exterior=ring(r,2.56,.179,aa)*cut*mark;
		float fan=ring(r,2.476,.223,aa)*.17;
		alpha=(lane*cut+exterior+fan)*pulse*level;
	}else{
		float d=clamp(contracted,.0,1.);
		float seg=abs(fract((turn+tick*.021*(1.-lock_time))*24.+.5)-.5);
		float ribs=1.-smoothstep(.342,.433,seg);
		float m=1.-smoothstep(.02,.058,abs(r-(z-.379)+seg*.511));
		shadow=(1.-smoothstep(.51,mix(3.36,2.299,touchdown),r))*(.158+touchdown*.647);
		float edge=ring(r,z-.037,.048,aa);
		float ray=ribs*(ring(r,z-.16,.042,aa)*.84+ring(r,z-.46,.187,aa)*m*.887);
		float shrinking=ring(r,mix(2.86,.31,d),.019,aa)*lock_time;
		float faint=(1.-smoothstep(z-.15,z,r))*(.044+.08*lock_time);
		float wave=ring(r,3.42-.121*fract(tick),.327,aa)*.139;
		alpha=(edge+ray+shrinking+faint+wave)*level;
	}
	alpha=clamp(alpha,0.,1.);
	float sum=alpha+shadow*(1.-alpha);
	ALBEDO=signal_color.rgb*alpha*(quiet ? 1.08 : 1.51)/max(sum,.0001);
	ALPHA=clamp(sum,0.,1.);
}
