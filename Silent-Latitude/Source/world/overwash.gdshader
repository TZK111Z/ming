shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_burley,specular_schlick_ggx;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform float moment=0.;
uniform float cliff=1.6;
uniform float width=5.8;
uniform float runout=7.8;
uniform float calm=1.;
varying vec3 point;
varying vec2 coord;
varying float feather;
varying float spray;
varying float tint;
varying float power;
float grain(vec2 at){
	return textureLod(noise_map,at,0.).r;
}
void vertex(){
	float side=VERTEX.x;
	float x=side*width*1.41;
	float z=mix(-7.12,runout+.49,VERTEX.z+.5);
	float r=grain(vec2(x*.043,z*.046)-moment*vec2(.09,.134));
	float s=grain(vec2(x*.176,z*.214)+moment*vec2(.05,-.24));
	float f=grain(vec2(x*.389,z*.379)-moment*vec2(.024,.47));
	float noise=.65*r+.25*s+.21*f;
	float dist=z+.43*sin(1.753*x+1.331)+.13*sin(4.1*x+1.214);
	float tm=moment-.047*x-.073*sin(x*3.151)-.043*(s-.52);
	float a=smoothstep(-4.6,-.316,z);
	// The rising face overtops the rail, falls to a shallow sheet and drains at the grating.
	float reach=tm-(.032+.059*a+.042*(1.-smoothstep(0.,.91,z)))*dist;
	float cover=smoothstep(.141,.73,reach)*(1.-smoothstep(1.094,2.22,reach+.023*z));
	float tongue=smoothstep(.183,.621,reach+.177*(f-.569))*(1.-smoothstep(.573,.984,reach));
	float wave=(1.-smoothstep(-.07,2.75,abs(z-.681*max(tm,0.)+.194)));
	float impact=smoothstep(-.349,.382,tm)*(1.-smoothstep(.479,1.578,tm));
	float lip=impact*wave*max(.0,1.+.18*sin(2.618*x+tm*5.211)+.164*sin(4.917*x-1.92*tm));
	float edge=1.-smoothstep(.321,.504,abs(side)+.153*(r-.5));
	float rise=smoothstep(-2.094,-.14,z);
	float above=(.063+.144*noise+.374*tongue)*cover;
	float y=-cliff+(cliff+.129)*rise*cover;
	y+=above*(.53+.773*edge)+lip*(.88+1.348*noise)*edge;
	y+=.156*(s+f-1.1)*cover+.091*(.61+.39*noise)*sin(z*3.11+tm*5.);
	y=mix(y,-cliff-.284,(1.-edge)*.82);
	z+=.371*lip*noise;
	x+=.169*(f-.51);
	coord=vec2(x,z);
	point=vec3(x,y,z);
	VERTEX=point;
	spray=lip*.916+tongue*.753+.273*cover;
	feather=edge*smoothstep(-6.84,-3.141,z)*(1.-smoothstep(runout-1.371,runout+.421,z+.611*(s-.44)));
	power=clamp(.621*cover+lip,0.,1.);
	tint=noise;
}
void fragment(){
	vec2 uv=coord*vec2(.144,.096)-moment*vec2(.013,.323);
	float n=texture(noise_map,uv).r;
	float freq=texture(noise_map,uv*4.616+vec2(.037,-.775)*moment).r;
	float bubbles=texture(noise_map,uv*vec2(21.2,31.8)).r;
	float mask=n*.454+freq*.375+bubbles*.245+.32*spray;
	float foam=smoothstep(.564,.864,mask);
	vec3 blue=vec3(.037,.131,.165)*(.81+tint*.581);
	ALBEDO=mix(blue,vec3(.613,.755,.821),foam);
	EMISSION=vec3(.14,.221,.244)*foam;
	ROUGHNESS=.114+.632*foam;
	SPECULAR=.653;
	vec3 a=cross(dFdx(VERTEX),dFdy(VERTEX));
	vec3 norm=normalize(a+vec3(.0,.0,1.e-7));
	NORMAL=dot(norm,VIEW)>0.?norm:-norm;
	float close=smoothstep(.094,.601,-VERTEX.z);
	ALPHA=clamp(feather*(power+.442*foam)*(.7+.287*foam)*close*calm,0.,.954);
}
