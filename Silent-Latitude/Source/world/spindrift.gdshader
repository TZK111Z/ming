shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform float moment=0.;
uniform float cliff=2.;
uniform float width=5.8;
uniform float runout=10.;
uniform float calm=1.;
uniform int layer=0;
varying float v_alpha;
varying float diffuse;
varying vec2 scroll;
varying float seed;
void vertex(){
	vec4 lot=INSTANCE_CUSTOM;
	float n=lot.y;
	float a=lot.z;
	float w=lot.w;
	float side=(lot.x-.5)*width;
	float front=.21*(side/width)+.09*sin(side*1.934+1.42);
	float start=front+n*n*1.46;
	float t=max(moment-start,0.);
	float peak_height=cliff+1.56+2.03*a;
	float vy=sqrt(2.*9.81*peak_height);
	float ux=.91*(w-.5);
	float vx=(.17+.683*w)*runout;
	float y=-cliff-.13+vy*t-4.905*t*t;
	float z=-1.07+vx*t;
	float impact=(vy+sqrt(2.*9.81*(peak_height-cliff)))/9.81;
	float travel=clamp(t/impact,0.,1.);
	float breadth=.34+.54*n;
	float length_m=breadth;
	float rotation=w*6.283+travel*(n-.5)*2.24;
	vec2 x=vec2(cos(rotation),sin(rotation));
	vec2 up=vec2(-x.y,x.x);
	float alpha=smoothstep(.0,.214,t)*(1.-smoothstep(.83,1.,travel));
	diffuse=.43+.38*a+.30*travel;
	if(layer==0){
		float g=clamp(t/impact,0.,1.);
		breadth=(.43+1.871*g)*(.74+.72*a);
		length_m=breadth*(.93+.57*n);
		alpha*=.128*calm;
		z*=.55;
		y=y*.762+.167;
	} else if(layer==1){
		breadth=.008+.024*a;
		length_m=.023+.101*abs(vy-9.81*t)*.17;
		x=vec2(.997,.068*(w-.5));
		up=vec2(-x.y,x.x);
		alpha*=.479+.331*calm;
		diffuse*=1.176;
	} else {
		// A narrow front and a slower, spreading tongue of runup across the deck.
		float dt=max(0.,moment-start*.744-.562);
		float reg=dt/(1.06+a*.819);
		y=.073+.361*sin(clamp(reg,0.,1.)*3.14159)*n;
		z=(runout*.863)*(1.-pow(1.-clamp(reg,.0,1.),1.8))-.443;
		z*=.873+.228*n;
		breadth=(.567+1.071*reg)*(.7+.568*a);
		length_m=breadth*(.473+.213*w);
		alpha=.238*smoothstep(.0,.134,reg)*(1.-smoothstep(.483,1.,reg));
		alpha*=calm;
		diffuse=.441+.377*a;
	}
	vec3 pos=vec3(side+ux*t,y,z);
	vec3 center=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
	center.xy+=x*VERTEX.x*breadth+up*VERTEX.y*length_m;
	POSITION=PROJECTION_MATRIX*vec4(center,1.);
	VERTEX=pos;
	v_alpha=alpha*smoothstep(.441,2.343,-center.z);
	scroll=vec2(a+n,w)*.71+vec2(.147,-.071)*travel;
	seed=w;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float k=dot(q,q);
	if(k>=1.||v_alpha<.002)discard;
	float edge=1.-smoothstep(.015,1.,k);
	float cloud=1.;
	if(layer!=1){
		float grain=texture(noise_map,q*.127+scroll).r;
		float fold=texture(noise_map,q*.541+vec2(scroll.y,-scroll.x)).r;
		cloud=smoothstep(.37,.752,grain*.75+fold*.42);
	}
	ALBEDO=vec3(.347,.558,.728)*diffuse*(.841+.241*seed+.11*cloud);
	ALPHA=edge*v_alpha*cloud;
}
