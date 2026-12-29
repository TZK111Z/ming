// All distances in the B6 deck coordinate system, in metres.
uniform sampler2D sea : filter_linear_mipmap, repeat_enable;
uniform vec4 motion=vec4(0.,0.,0.,1.); // seconds / rise / vertical speed / lamp power
const float TIDE=-1.438;
const float START=-6.384;
float bell(float seconds){
	return START+5.214*smoothstep(.0,4.,seconds);
}
float hump(float f){
	return exp(-f*f);
}
float clearance(float t){
	return TIDE-bell(t);
}
float shoulder(float t){
	// Socket, upper ellipsoid, cylinder and return around the bottom hoop.
	float z=clearance(t);
	float ridge=1.624*sqrt(clamp(1.-pow(clamp((z-3.437)/.932,.0,1.),2.),.0,1.));
	ridge=max(ridge,mix(.353,.742,smoothstep(.492,.98,t)));
	return mix(ridge,1.319,smoothstep(2.94,3.216,t));
}
float heave(float t){
	return smoothstep(.09,1.344,t)*(1.-smoothstep(2.718,3.495,t));
}
vec3 wave_bands(float distance,float t){
	// First bow wave, skirt kick and the inrush beneath the lifting bell.
	vec3 x=vec3(distance)-vec3(1.452+2.48*(t-1.214),1.689+2.039*(t-2.702),.985+1.87*(t-3.492));
	vec3 slope=x/vec3(.537,.395,.559);
	vec3 wave=exp(-slope*slope);
	wave*=smoothstep(vec3(.631,2.254,3.282),vec3(1.206,2.671,3.779),vec3(t));
	return wave;
}
