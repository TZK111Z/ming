shader_type spatial;
// Station ice, adjusted specular and slope limits for the long-distance sound.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fines : filter_linear_mipmap,repeat_enable;
uniform float surface :hint_range(-15.0,2.0)=-4.0;
uniform float wet=1.0;
uniform float snowfall=0.;
uniform float age=0.;
uniform float time_shift=0.;
uniform float sea_motion=0.;
uniform float mineral=0.;
varying vec3 wpos;
varying vec3 wall;
varying vec3 base;
varying vec3 grain;

void vertex() {
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	base=MODEL_MATRIX[3].xyz;
	grain=COLOR.rgb;
	float t=TIME+time_shift;
	float bob=sin(t*1.09+base.x*.24+base.z*.473)*.046+sin(base.z*.5+base.x*.68-t*1.53)*.074;
	world.y+=bob*sea_motion;
	VERTEX.y+=bob*sea_motion/max(.05,length(MODEL_MATRIX[1].xyz));
	wpos=world;
	wall=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 N=normalize(wall);
	vec3 mask=pow(abs(N),vec3(4.));
	mask/=max(.0001,dot(mask,vec3(1.)));
	vec3 wp=(wpos-base)*.0708;
	wp+=base*.0068;
	float noise=texture(fines,wp.xz*.96+vec2(.12,wp.y)).r;
	wp.y+=.057*noise-.036*wp.x+.063*wp.z;
	vec3 ax=texture(layers,vec2(wp.z,-wp.y)).rgb;
	vec3 az=texture(layers,vec2(wp.x,-wp.y)).rgb;
	vec3 ay=texture(layers,wp.xz*.823).rgb;
	vec3 stratum=(ax*mask.x+ay*mask.y+az*mask.z);
	float s=texture(fines,wp.xz*3.1+vec2(wp.y,0.)).g;
	float coat=smoothstep(0.19,0.78,N.y+noise*.235+s*.072);
	float sunlit=clamp(coat*.756+grain.r*.306,0.,1.);
	float salt=smoothstep(.017,1.78,wpos.y-surface+.516*(noise-.5));
	float dust=smoothstep(.42,.83,grain.g*.45+s*.55);
	float cap=clamp(sunlit*(.87+noise*.28)+snowfall,0.,1.);
	cap*=mix(.22,1.,smoothstep(.0,.75,wpos.y-surface+.172*s));
	float dark_fissures=pow(clamp((.472-stratum.r)*1.87,0.,1.),1.378);
	vec3 core=mix(vec3(.022,.154,.235),vec3(.192,.467,.58),grain.r);
	core*=mix(vec3(.49,.56,.6),vec3(1.11,1.22,1.24),salt);
	vec3 blue=core*(.36+stratum*1.39)*(1.-dark_fissures*.583);
	blue+=vec3(.021,.058,.103)*s;
	vec3 white=vec3(.69,.81,.94)*(.756+.281*noise+stratum*.21);
	float rime=smoothstep(.45,.81,noise*.5+s*.29+stratum.r*.46-.05);
	vec3 col=mix(blue,white,clamp(cap+.158*rime*salt*(1.-mineral),0.,1.));
	col*=.86+.166*grain.b;
	col*=1.-dust*(.087+age*.113);
	col=mix(col,vec3(.046,.053,.063)*(.7+s)*(.61+stratum),clamp(mineral*1.123*(1.-smoothstep(.295,.822,N.y+s*.215)),.0,.948));
	float glare=smoothstep(47.,216.,distance(wpos,CAMERA_POSITION_WORLD));
	ALBEDO=clamp(mix(col,vec3(.293,.39,.486),glare*.19),vec3(.008),vec3(.96));
	ROUGHNESS=mix(.34,.843,cap)*(.87+s*.162);
	ROUGHNESS=mix(ROUGHNESS,.213,(1.-salt)*wet*.68);
	SPECULAR=mix(.47,.34,cap);
	float glancing=pow(1.0-clamp(dot(VIEW,NORMAL),.0,1.),3.02);
	EMISSION=vec3(.018,.079,.136)*glancing*(1.-cap)*(.5+stratum)*(1.-mineral)+vec3(.061,.089,.13)*glare;
	float detail=dot(stratum,vec3(.27,.53,.2))+.31*s+.19*noise;
	vec3 sx=dFdx(VERTEX);
	vec3 sy=dFdy(VERTEX);
	vec3 vx=cross(sy,NORMAL);
	vec3 vy=cross(NORMAL,sx);
	float q=dot(sx,vx);
	float strength=mix(.093,.011,cap);
	vec3 slope=sign(q)*(dFdx(detail)*vx+dFdy(detail)*vy);
	vec3 nudge=clamp(slope/max(.0001,abs(q)),vec3(-3.),vec3(3.))*strength;
	vec3 modified=NORMAL-nudge;
	if(dot(modified,modified)>.04 && dot(modified,modified)<2.89){
		NORMAL=normalize(modified);
	}
}
