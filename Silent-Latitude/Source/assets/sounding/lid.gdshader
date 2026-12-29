shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D focus: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vein: filter_linear_mipmap, repeat_enable;
uniform mat4 basin;
uniform float age;
uniform vec3 sling;
uniform vec3 service0;
uniform vec3 service1;
uniform vec3 service2;
varying vec3 p;
varying vec2 slope;

vec3 wave(vec2 m,vec2 f,float a,float speed){
	float t=dot(m,f)-age*speed;
	return a*vec3(f*cos(t),sin(t));
}
void vertex(){
	p=(basin*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 swell=wave(p.xz,vec2(1.67,.52),.034,3.912);
	swell+=wave(p.xz,vec2(.291,2.91),.021,4.994);
	swell+=wave(p.xz,vec2(-3.412,1.22),.019,5.962);
	swell+=wave(p.xz,vec2(2.664,-4.531),.008,7.124);
	slope=swell.xy;
	VERTEX.y+=swell.z;
	p.y+=swell.z;
}
float box2(vec2 p0,vec2 half_size,float softness){
	vec2 q=abs(p0)-half_size;
	return 1.-smoothstep(-softness,softness,max(q.x,q.y));
}

// Optical continuation through the wavy interface. d points from the
// current surface sample into the air, A and B specify a solid segment.
// Project onto the plane perpendicular to d to find a closest point.
float trace_piece(vec3 d,vec3 a,vec3 b,float radius,float blur){
	vec3 line=b-a;
	vec3 o=a-p;
	vec3 para=o-d*dot(o,d);
	vec3 step0=line-d*dot(line,d);
	float t=clamp(-dot(step0,para)/max(.000001,dot(step0,step0)),.0,1.);
	float y=dot(o+t*line,d);
	float m=length(para+t*step0);
	float penumbra=blur+.009*max(.0,y);
	float visible=1.-smoothstep(max(.0,radius-penumbra),radius+penumbra,m);
	return visible*smoothstep(-radius,.0,y)*clamp(radius/penumbra,.0,1.);
}
vec3 topside(vec3 d,vec3 sky,float veil){
	vec3 target=sky;
	if(veil>.001 && d.y>.02 && distance(sling.xz,p.xz)<6.718 && age<16.7){
		vec3 core=sling+vec3(.0,.123,.0);
		vec3 cap=sling+vec3(.0,.543,.0);
		vec3 swivel=sling+vec3(.0,.359,.0);
		vec3 ram=sling+vec3(.0,.0,.091);
		float boot=trace_piece(d,cap,cap+vec3(.0,4.347,.0),.021,.013);
		boot=max(boot,trace_piece(d,core,swivel,.102,.019));
		boot=max(boot,trace_piece(d,sling+vec3(.0,.026,.0),core,.079,.018));
		float orange=trace_piece(d,cap,swivel,.127,.014);
		float pin=trace_piece(d,ram,ram+vec3(.0,.0,.137),.047,.012);
		float line=trace_piece(d,service0,service1,.017,.007);
		line=max(line,trace_piece(d,service1,service2,.017,.008));
		target=mix(target,vec3(.019,.047,.062),boot*.929);
		target=mix(target,vec3(.398,.27,.117),orange*.951);
		target=mix(target,vec3(.259,.042,.026),pin*.903);
		target=mix(target,vec3(.447,.123,.039),line*.961);
	}
	return target;
}
void fragment(){
	vec2 whorl=p.xz-sling.xz;
	float r=length(whorl);
	float life=max(.0,age-5.836);
	float wake=exp(-r*.82)*(.51*exp(-age*.63)+1.313*exp(-abs(age-6.06)*1.571));
	float ring=exp(-abs(r-life*1.48)*2.8)*smoothstep(5.55,6.2,age)*exp(-.514*life);
	vec2 radial=whorl/max(.001,r);
	vec4 swell=texture(focus,p.xz*.125+vec2(.037,.013)*age);
	vec4 lens=texture(focus,p.zx*.337-vec2(.046,-.031)*age+.103*swell.rg);
	vec4 froth=texture(vein,p.xz*.65+vec2(-.031,.021)*age);
	vec2 delta=slope+(swell.rg-.5)*.306+(lens.rg-.5)*(.207+.698*wake)+radial*(.111*ring+.14*wake)*cos(17.*r-11.87*age);
	vec3 n=normalize(vec3(delta.x,-1.,delta.y));
	vec3 cam=(basin*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 ray=normalize(p-cam);
	float c=clamp(-dot(n,ray),.0,1.);
	float k=1.-1.333*1.333*(1.-c*c);
	vec3 air=normalize(1.333*ray+(1.333*c-sqrt(max(.0,k)))*n);
	vec3 bounce=reflect(ray,n);
	float veil=smoothstep(-.049,.06,k);
	float f0=.02037;
	float fresnel=f0+(1.-f0)*pow(1.-sqrt(max(.0,k)),5.);
	vec3 sun=normalize(vec3(-.537,.718,-.474));
	float cloud=texture(vein,air.xz*.781+.013+.00078*age).r;
	float flare=pow(max(.0,dot(air,sun)),41.);
	vec3 sky=mix(vec3(.197,.367,.451),vec3(.642,1.1,1.25),.71*air.y+cloud*.391);
	sky+=vec3(1.64,1.719,1.641)*flare;
	float dy=max(.067,air.y);
	vec2 upper=p.xz+air.xz*(10.8-p.y)/dy;
	vec2 boom=p.xz+air.xz*(21.91-p.y)/dy;
	vec2 mast=p.xz+air.xz*(15.6-p.y)/dy;
	float deck=1.-smoothstep(-29.31,-29.23,upper.y);
	deck=max(deck,box2(vec2(abs(upper.x)-4.9,upper.y+18.6),vec2(.643,12.),.066));
	float crane=box2(boom-vec2(.0,-29.29),vec2(.588,5.891),.093);
	crane=max(crane,box2(boom-vec2(.823,-26.02),vec2(.12,2.422),.056));
	crane=max(crane,box2(mast-vec2(.0,-34.98),vec2(1.867,1.832),.091));
	vec3 pier=mix(vec3(.021,.054,.071),vec3(.045,.082,.084),cloud);
	vec3 through=topside(air,mix(sky,pier,max(deck,crane)*.947),veil);
	vec3 protected_view=mix(vec3(.027,.118,.168),vec3(.0029,.032,.046),clamp(-bounce.y,.0,1.));
	vec2 echo=p.xz+bounce.xz*min(7.,(p.y-4.73)/max(.08,-bounce.y));
	float pilings=1.-smoothstep(.23,1.28,abs(abs(echo.x)-4.9));
	protected_view*=1.-.54*pilings;
	vec3 lit=mix(protected_view,through,veil*(1.-fresnel));
	float foam=clamp((wake*.782+ring*.683)*smoothstep(.27,.76,froth.g+.11*froth.b),.0,1.);
	lit=mix(lit,vec3(.419,.641,.679),foam);
	lit+=vec3(.34,.697,.74)*(.164*pow(swell.a,3.)+.031*froth.b);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(lit,vec3(.0)),vec3(.52)):lit;
}
