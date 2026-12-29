shader_type sky;
uniform vec3 nadir:source_color=vec3(.025,.089,.12);
uniform vec3 haze:source_color=vec3(.09,.3,.38);
uniform vec3 zenith:source_color=vec3(.29,.56,.63);
uniform float skylight=.61;
void sky(){
	float v=EYEDIR.y;
	vec3 tone=mix(nadir,haze,smoothstep(-.77,.18,v));
	float peak=pow(max(.0,dot(EYEDIR,normalize(vec3(-.31,.85,.22)))),11.);
	tone=mix(tone,zenith,clamp(.59*smoothstep(.08,1.,v)+.5*peak,.0,1.));
	COLOR=tone*skylight;
}

