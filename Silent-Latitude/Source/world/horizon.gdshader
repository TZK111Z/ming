shader_type sky;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform float sky_power: hint_range(0.0,5.0) = 1.18;
uniform vec3 sky_tint : source_color = vec3(1.0);

void sky() {
	vec3 dir = normalize(EYEDIR);
	float v = acos(clamp(dir.y,-1.0,1.0)) / PI;
	float u = fract(atan(dir.x,-dir.z) / TAU + 1.0);
	vec3 a = textureLod(panorama,vec2(u,v),0.0).rgb;
	float m = min(u,1.0-u);
	float seam = 0.50 * (1.0-smoothstep(0.001,0.038,m));
	if (seam>0.0) {
		vec3 b = textureLod(panorama,vec2(1.0-u,v),0.0).rgb;
		a=mix(a,b,seam);
	}
	COLOR=a*sky_power*sky_tint;
}
