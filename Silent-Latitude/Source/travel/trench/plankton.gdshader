shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
uniform sampler2D refract : filter_linear_mipmap, repeat_enable;
uniform float travel_time=.0;
uniform float power=1.;
uniform float kick=.0;
uniform float scan=.0;
uniform vec3 river=vec3(.041,.0,.0);
uniform vec3 forward=vec3(.0,.0,1.);
uniform vec3 hue:source_color=vec3(.72,.86,.88);
uniform int layer = 0;
varying vec4 mist;
varying vec3 cell;
void vertex(){
	vec3 c=CAMERA_POSITION_WORLD;
	vec3 key=INSTANCE_CUSTOM.rgb;
	float s=INSTANCE_CUSTOM.a;
	float seed=key.x*52.91+key.y*33.71;
	float t=travel_time;
	vec3 flow=vec3(.027,.0,.015)+river*.24;
	float scale=1.;
	vec3 world;
	if(layer==0 || layer==1){
		float span=layer==0?15.:5.2;
		vec3 r=key*span;
		r+=vec3(.19*sin(seed+t*.477),.018*cos(t*.973+seed),.17*cos(seed+t*.717));
		r+=vec3(.052,-.025-.019*s,.037)*t;
		world=c+mod(r-c+span*.5,span)-span*.5;
		world+=flow*.89;
		float z=distance(c,world);
		float beam=smoothstep(.692,.992,dot(normalize(world-c),forward));
		float d=(1.-smoothstep(.29,.49,z/span))*smoothstep(.167,.407,z);
		float strength=(.21+.88*power*beam+scan*.817)*(.63+.311*sin(t*2.2+seed))*d;
		scale=layer==0?.0032+.0112*s*s:.004+.0126*s*s;
		mist=vec4(hue,strength*(layer==0?.86:.095+.38*kick));
		cell=key;
	} else {
		// Convective black mineral columns with a rolling shear layer.
		float life=fract(t*(.153+.062*s)+key.y);
		float size=key.x*6.28318;
		float ht=INSTANCE_CUSTOM.b;
		world=MODEL_MATRIX[3].xyz;
		float r=(.04+life*.9)*(.61+.69*s)*ht;
		world+=vec3(cos(size)*r,.0,sin(size)*r);
		world.y+=life*(6.3+sin(seed)*1.176)*ht;
		world.xz+=vec2(.703*life*life,.332*life)*ht;
		float d=distance(world,c);
		scale=(.31+life*1.97)*ht*(1.+.56*s);
		float visible=smoothstep(.0,.068,life)*(1.-smoothstep(.41,1.,life))*smoothstep(.186,2.11,d)*(1.-smoothstep(12.,34.,d));
		mist=vec4(mix(hue*.089,hue*.47,clamp(d/29.,.0,1.)),visible*.332);
		cell=vec3(key.rg+vec2(.0,-1.)*life*.087,life);
	}
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz+vec3(VERTEX.xy*scale,.0);
}
void fragment(){
	vec2 p=UV-.5;
	float mask=clamp(1.-dot(p,p)*4.,.0,1.);
	float a=mask*mask;
	if(layer==2){
		vec4 g=texture(refract,p*.107+cell.xy);
		float growth=smoothstep(.173,.717,g.b)*g.a;
		a=smoothstep(.05,.84,mask+growth*.57-.237)*growth*1.878;
	}
	ALBEDO=mist.rgb;
	ALPHA=mist.a*a;
}

