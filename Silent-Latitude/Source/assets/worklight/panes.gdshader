shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled;
uniform sampler2D weather : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
float soft(float z){return clamp(z,.0,1.);}
void fragment(){
	float warm=UV2.x;
	vec2 xy=vec2(p.z+p.x,p.y);
	vec3 rag=texture(weather,xy*.369).rgb;
	vec3 grain=texture(weather,vec2(xy.x*.961,xy.y*.206)).rgb;
	vec3 c=vec3(1.);
	float high=smoothstep(1.454,3.189,p.y);
	float hot=exp(-.282*dot(vec2(p.x+4.873,p.z+.761),vec2(p.x+4.873,p.z+.761)));
	float stain=smoothstep(.13,.733,rag.r*.812+grain.r*.31);
	float trans=.924+.247*grain.b+.141*rag.g-.419*stain;
	vec2 wire=mat2(vec2(.707,.707),vec2(-.707,.707))*UV*27.53;
	vec2 e=abs(fract(wire)-.5);
	vec2 aa=clamp(.411*fwidth(wire),vec2(.008),vec2(.156));
	vec2 line=1.-smoothstep(.028-aa,.028+aa,e);
	float clear=1.-smoothstep(.164,.827,length(fwidth(wire)));
	trans*=1.-.42*max(line.x,line.y)*clear;
	vec2 b=vec2(abs(UV.y-1.226),abs(UV.x-.686));
	float salt=soft(smoothstep(1.08,1.346,b.x)+smoothstep(.54,.747,b.y));
	trans*=1.-.475*salt;
	vec3 sunset=vec3(1.46,.727,.237)*(.213+.637*high+1.627*hot);
	vec3 overcast=vec3(.251,.459,.517)*(.299+1.04*high);
	c=mix(overcast,sunset,warm);
	c*=trans*(.588+.166*rag.g);
	c+=vec3(.051,.059,.059)*rag.b;
	ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
	ALPHA=.994;
}
