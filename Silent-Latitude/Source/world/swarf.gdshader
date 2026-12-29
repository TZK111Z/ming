shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float phase = 0.;
uniform float clock_seconds = 0.;
uniform float rate = 0.;
uniform float end_gap = 0.;
uniform float dampen = 1.;
varying vec3 pigment;
varying float gain_v;

float random1(float p){
	return fract(sin(p * 3.831 + 19.71) * 10314.917);
}
vec3 trace(vec3 origin, vec3 propulsion, float t){
	vec3 a = origin + propulsion * t;
	a.y -= 6.878 * t * t;
	// First bounce. Vertical velocity after impact is 27% of the inbound velocity.
	float landing = (propulsion.y + sqrt(max(0.0, propulsion.y*propulsion.y + 27.512*(origin.y + 2.392)))) / 13.756;
	float tail = t - landing;
	if (tail>0.){
		a.y = -2.392 + 0.272 * (13.756*landing-propulsion.y)*tail - 6.878*tail*tail;
		a.xz -= propulsion.xz * tail * .48;
	}
	return a;
}
void vertex(){
	vec4 s = COLOR;
	float tick=(clock_seconds+phase)/.953;
	float lapse=s.x<.89 ? mix(.296,.741,s.y) : s.z;
	float t=fract(tick-lapse)*.953;
	float i=floor(tick-lapse);
	float w=random1(s.w*378.+i*9.);
	float v=random1(s.z*411.57+i*4.46);
	float b=random1(s.y*716.13+i*13.96);
	float center = random1(i+phase);
	vec3 o=vec3(.029*(s.w-.5),.012*s.y,(center-.5)*1.716+v*.171);
	vec3 f=normalize(vec3((w-.5)*1.778,(b*.96+.192),v*.915+.065));
	f.z+=.336;
	vec3 propulsion=f*mix(1.94,5.474,s.z);
	float life=mix(.309,.936,s.w);
	float h=max(.0,t-(1.-UV.y)*(.0068+.027*w));
	vec3 a=trace(o,propulsion,h);
	vec3 da=trace(o,propulsion,h+.001)-a;
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(INV_VIEW_MATRIX[3].xyz,1.)).xyz;
	vec3 ortho=normalize(cross(da,eye-a)+vec3(.0000001));
	float thickness=mix(.0046,.0138,b)*clamp(.334+length(eye-a)*.084,.99,2.35);
	VERTEX=a+ortho*(UV.x-.5)*thickness;
	pigment=mix(vec3(1.,.084,.022),vec3(1.,.718,.318),clamp(1.-t*1.85+s.z*.26,.0,1.));
	float fresh=(1.-smoothstep(.04,life,t))*((.337+.66*UV.y)*(1.7+2.17*v));
	gain_v=(t>=end_gap && a.y> -2.427 && s.w<dampen) ? fresh*rate : .0;
}
void fragment(){
	float edge=1.-smoothstep(.2,.5,abs(UV.x-.5));
	ALBEDO=pigment * gain_v * edge;
	ALPHA=1.;
}
