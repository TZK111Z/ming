shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
#include "res://assets/well/kinematics.gdshaderinc"

varying vec3 local;
varying vec3 observer;
varying vec4 froth;
varying vec3 slope;

float elevation(vec2 point,out vec4 crest){
	float t=motion.x;
	float distance_axis=length(point);
	float edge=5.974-max(abs(point.x),abs(point.y));
	vec4 a=textureLod(sea,point*.117+vec2(.019,-.027)*t,3.783);
	vec4 b=textureLod(sea,point*.239+vec2(-.053,.033)*t,4.279);
	float active=heave(t);
	float coat=shoulder(t);
	float d=distance_axis+.339*(a.b-.5)+.19*(b.b-.5);
	float s=d-coat;
	float start=smoothstep(.198,.991,t)*(1.-smoothstep(2.846,3.293,t));
	float collar=hump((s-.169)/.407)*start;
	float sequence=hump((t-1.309)/.414)+.56*hump((t-2.654)/.299)+.39*hump((t-3.117)/.32);
	vec3 ridge=wave_bands(d,t);
	float radial=dot(ridge,vec3(.094,.081,.089));
	// The inner trough and its returning surge are strongest just under the keel.
	float trough=hump(distance_axis/1.241)*(.213*hump((t-3.036)/.339)-.293*hump((t-3.496)/.317));
	float wake=smoothstep(.342,1.041,t)*exp(-.647*max(t-2.481,.0))*hump((s-.544)/2.574);
	float wave_a=sin(point.x*2.991+point.y*1.238-5.02*t+.61*a.b);
	float wave_b=sin(point.y*3.971-point.x*1.793-6.336*t);
	float ripple=sin(d*11.311-10.669*t+b.b*2.736);
	float roll=sin(d*5.932-7.287*t+a.b);
	float reflec=min(length(point-vec2(sign(point.x)*11.91,0.)),length(point-vec2(0.,sign(point.y)*11.91)));
	vec3 echo=wave_bands(reflec+.489*(a.b-.5),t);
	float wall=dot(echo,vec3(.071,.06,.04))*smoothstep(.4,1.895,t);
	float boil=hump((distance_axis-.637)/1.097)*(1.-smoothstep(.778,1.744,t))*(.412+.554*smoothstep(-2.832,.788,t));
	float noise=(.72*(a.b-.5)+.651*(b.b-.5));
	float h=(wave_a*.022+wave_b*.018+.061*(a.b-.5))*(1.+.34*active);
	h+=(.042*roll+.024*ripple+.126*noise)*wake;
	h+=boil*(.039+.152*noise+.039*ripple);
	h+=collar*(.073+.078*sequence+.176*noise+.041*roll);
	h+=radial-trough+wall;
	h+=hump(edge/.219)*(.009+.35*abs(radial)+.21*wall);
	crest=vec4(collar,radial+wall,wake,boil);
	return h;
}

void vertex(){
	vec2 point=VERTEX.xz;
	vec4 crest;
	float h=elevation(point,crest);
	froth=crest;
	float dx=elevation(point+vec2(.046,.0),crest);
	float dz=elevation(point+vec2(.0,.046),crest);
	slope=vec3(h-dx,.046,h-dz);
	local=vec3(point.x,TIDE+h,point.y);
	VERTEX=local;
	observer=transpose(mat3(MODELVIEW_MATRIX))*(-MODELVIEW_MATRIX[3].xyz);
}

float box(float offset,float width,float blur){
	return 1.-smoothstep(width,width+blur,abs(offset));
}

vec3 lights(vec3 q,vec3 ray,float time,float rough){
	// Project the wet-wall strips, overhead service bridge and yellow shell into ripples.
	// No scene-colour copy is needed, including when the camera passes close to the surface.
	float rim=max(.018,ray.y);
	vec2 hi=(sign(ray.xz)*5.787-q.xz)/(ray.xz+vec2(.00001));
	float hit=max(0.,min(hi.x,hi.y));
	vec3 wall=q+hit*ray;
	float u=hi.x<hi.y?wall.z:wall.x;
	float h=wall.y;
	float blur=.047+.073*hit*rough;
	vec3 colour=vec3(.017,.031,.039);
	colour+=vec3(.079,.137,.187)*smoothstep(-.407,1.791,h);
	float rib=box(fract(u/1.298+.5)-.5,.059,.061);
	colour*=1.-rib*.421;
	float strip=box(h+.697,.052,blur)*box(abs(u)-1.927,.409,blur);
	float signal=box(h-.939,.27,.36+blur)*box(abs(u)-4.86,.134,blur);
	colour+=motion.w*(strip*vec3(1.19,1.759,2.056)+signal*vec3(.682,.173,.021));
	colour+=vec3(.269,.132,.022)*box(h-.16,.064,.147)*(.47+.497*sin(u*7.9));
	colour+=vec3(.21,.342,.385)*box(h-3.18,.108,.406+blur);
	vec2 roof=q.xz+ray.xz*(9.448-q.y)/rim;
	float led=box(abs(roof.x)-3.619,1.33,.73)*box(roof.y-1.168,.222,.47);
	float bay=box(abs(roof.y)-5.06,.23,.31)*box(roof.x,5.87,.199);
	colour+=motion.w*vec3(.72,1.,1.229)*(1.466*led+.944*bay)*smoothstep(.12,.4,ray.y);
	float v2=max(.014,dot(ray.xz,ray.xz));
	float near_axis=max(0.,-dot(q.xz,ray.xz)/v2);
	float d=length(q.xz+near_axis*ray.xz);
	float entry=max(0.,near_axis-sqrt(max(0.,2.671-d*d)/v2));
	float y=q.y+entry*ray.y-(START+motion.y);
	float shell=(1.-smoothstep(1.474,1.779,d))*smoothstep(.111,.851,y)*(1.-smoothstep(3.963,4.476,y));
	vec3 ochre=vec3(.313,.156,.043)*(.471+.494*smoothstep(1.08,3.476,y));
	return mix(colour,ochre,shell*.919);
}

void fragment(){
	float t=motion.x;
	vec2 q=local.xz;
	float d=length(q);
	float r=max(.003,d);
	vec2 outward=q/r;
	float edge=5.968-max(abs(q.x),abs(q.y));
	vec2 drift=outward*(.068*t+.57*min(1.,max(0.,(t-1.093)*.384)));
	vec4 co=texture(sea,q*.391+vec2(-.037,.063)*t-drift*.296);
	vec4 ripple=texture(sea,q*.912+vec2(.046,-.072)*t+(co.rg-.5)*.061);
	vec4 scum=texture(sea,(q-drift)*.67+(co.rg-.5)*.081);
	vec4 cells=texture(sea,(q-drift)*1.497+vec2(.037,-.023)*t+(ripple.rg-.5)*.101);
	float wave=froth.z;
	float turbulence=clamp(froth.x+.764*wave+froth.y*2.918+froth.w,0.,1.);
	float h=local.y-TIDE;
	vec3 n=normalize(slope);
	vec2 slopes=(co.rg-.5)*.314+(ripple.rg-.5)*.213;
	n.xz+=slopes*(.78+1.335*turbulence);
	n=normalize(n);
	vec3 look=normalize(observer-local);
	vec3 reflected=reflect(-look,n);
	float facing=max(0.,dot(n,look));
	float fres=.067+.924*pow(1.-facing,4.372);
	// Foam still has momentum after the water has ceased to rise.
	float age=max(.0,t-2.671);
	float delayed=exp(-.673*age)*smoothstep(.311,1.391,t)*hump((d-1.791-.223*age)/1.027);
	float wall_foam=(1.-smoothstep(.011,.326,edge))*(.123+.51*wave+.471*co.b);
	float pump=exp(-1.256*max(.0,t-3.341))*smoothstep(2.904,3.542,t)*hump(d/1.913);
	float foam_mass=.337*froth.x+froth.y*2.597+.126*wave+.216*froth.w+.287*delayed+.417*pump;
	foam_mass+=max(.0,h-.021)*.564+wall_foam;
	foam_mass+=.033+.081*turbulence*sin(d*15.88-t*8.391+co.b*9.071);
	float whiteness=.799*co.b+.427*ripple.b+.597*scum.b+.456*cells.a-1.159;
	float lace=smoothstep(.327,.726,scum.a*.472+cells.a*.528);
	float foam=smoothstep(.419,.869,foam_mass+whiteness);
	float swirls=smoothstep(.212,.746,co.b*.42+scum.b*.363+cells.b*.217);
	foam*=mix(.172+.774*lace,.239+.403*lace+.362*swirls,smoothstep(.61,.947,foam_mass));
	float rain=smoothstep(1.412,2.788,t)*(1.-smoothstep(3.578,6.364,t));
	float outlet=hump((d-1.776-.093*(co.g-.5))/.193)*(.517+.417*scum.b)*rain;
	float ripple_phase=d*44.711-18.587*t+2.19*scum.r;
	n.xz+=outward*rain*hump((d-1.835)/.548)*sin(ripple_phase)*.086;
	n=normalize(n);
	foam+=min(1.-foam,outlet*smoothstep(.329,.923,cells.a+.104*sin(ripple_phase)));
	vec3 lit=lights(local,reflected,t,co.b);
	float glow=hump(d/2.72)*(1.-smoothstep(1.316,3.774,t))*(.594+.406*smoothstep(-2.791,.0,t));
	float frosted=clamp(turbulence*.441+foam_mass*.232+.217*co.b,.0,1.);
	vec3 sea_colour=mix(vec3(.004,.015,.023),vec3(.028,.143,.169),frosted);
	sea_colour+=vec3(.011,.045,.058)*glow;
	vec3 bloom=vec3(.014,.083,.097)*glow*(.594+.59*co.b);
	vec3 cap=vec3(.548,.689,.726)*(.495+.51*cells.b+.171*scum.a);
	float veil=clamp((1.-foam)*(.109+.946*fres+.222*max(.0,1.-ripple.g)),.0,1.);
	vec3 emission=mix(bloom+lit*veil,cap*.123,foam);
	vec3 colour=mix(sea_colour,cap,foam);
	if(OUTPUT_IS_SRGB){
		colour=.748*pow(max(vec3(.0),colour),vec3(.516));
		emission=.668*pow(max(vec3(.0),emission),vec3(.737));
	}
	NORMAL=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*n);
	ALBEDO=colour;
	EMISSION=emission;
	ROUGHNESS=mix(.107+.118*turbulence+.068*co.b,.587,foam);
	METALLIC=.103*(1.-foam);
	SPECULAR=mix(.551,.213,foam);
}
