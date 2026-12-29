shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_lambert;

uniform vec4 rings[17];
uniform float event_time=0.;
uniform float station_z=0.;
uniform vec2 sea=vec2(.0,.0);
uniform vec4 blade;
uniform vec4 grid;
uniform vec4 cells;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying vec2 aft;
varying float wave_y;

vec3 ripple(vec2 p,vec2 d,float k,float h,float v){
	float theta=dot(p,d)*k+sea.x*v;
	return vec3(.65*d.x*cos(theta),sin(theta),.65*d.y*cos(theta))*h;
}
void vertex(){
	vec2 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	if(grid.w>.0){
		// Reuse exactly the local area of the adaptive grid. Extra rows
		// collapse onto the outer boundary, outside the visible patch.
		vec2 ref=round((VERTEX.xz/vec2(9.,11.)+.5)*84.);
		vec2 q=2.*min(cells.xy+ref,cells.zw)/grid.w-1.;
		w=grid.xy+q*(.071+.929*q*q)*grid.z;
		VERTEX=transpose(mat3(MODEL_MATRIX))*vec3(w.x-MODEL_MATRIX[3].x,.0,w.y-MODEL_MATRIX[3].z);
	}
	// Match the rescue vessel's six Gerstner components in world coordinates.
	vec3 d=ripple(w,vec2(.832,-.554),.42,.142,1.84);
	d+=ripple(w,vec2(.227,.974),.804,.083,2.62);
	d+=ripple(w,vec2(.960,.28),1.76,.041,3.253);
	d+=ripple(w,vec2(.608,.794),2.54,.029,4.68);
	d+=ripple(w,vec2(-.823,.568),4.07,.017,6.052);
	d+=ripple(w,vec2(.557,-.831),5.95,.012,7.554);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*d*sea.y;
	aft=VERTEX.xz;
	wave_y=VERTEX.y;
	VERTEX.y+=(grid.w>.0?.006:.029);
}
void fragment(){
	if(abs(aft.x)>4.51 || abs(aft.y)>5.56){ discard; }
	// Each half-metre ring supplies its instantaneous height, half breadth,
	// dorsal radius and actual Z. Locate the moving ellipse at the waterline.
	float ix=clamp((aft.y-station_z+3.4)*2.,0.,15.999);
	int i=int(ix);
	vec4 a=mix(rings[i],rings[i+1],fract(ix));
	ix=clamp(ix+(aft.y-a.w)*2.,0.,15.999);
	i=int(ix);
	a=mix(rings[i],rings[i+1],fract(ix));
	float cut=(wave_y-a.x)/max(a.z,.043);
	float half_width=a.y*sqrt(max(.0,1.-cut*cut));
	float contact=(1.-smoothstep(.71,1.39,abs(cut)))*smoothstep(.0,.42,ix);
	contact*=1.-smoothstep(3.,4.71,abs(aft.y));
	float dist=abs(aft.x)-half_width;
	float mask=smoothstep(-.119,.019,dist);
	float foam=(1.-smoothstep(.026,.398,abs(dist-.046)))*contact*mask;
	float rim=(1.-smoothstep(.0,.139,abs(dist-.027)))*contact*mask;
	// The falcate dorsal blade may continue cutting the surface after the
	// last body ring has disappeared below it.
	float slash=(wave_y-blade.x)/max(.74,blade.z);
	float blade_z=blade.y+blade.w*slash+.084+.41*(slash-.655);
	float f=length(vec2(aft.x*1.94,(aft.y-blade_z)*.81));
	float split=(1.-smoothstep(.114,.429,f))*smoothstep(.31,.514,slash)*(1.-smoothstep(.756,.925,slash));
	foam=max(foam,split);
	rim=max(rim,.67*split);
	float t=event_time;
	vec2 uv=vec2(abs(aft.x),aft.y);
	vec3 n=texture(grain,aft*vec2(.357,.219)+vec2(.014,-.051)*t).rgb;
	vec3 s=texture(grain,aft*vec2(.633,.527)+vec2(-.069,.088)*t).rgb;
	vec3 bubbles=texture(grain,aft*vec2(2.737,1.894)+vec2(-.136,.318)*t).rgb;
	float r=length(vec2(uv.x,uv.y*.549))+.11*(n.g-.5)+.059*(s.r-.5);
	float ring=1.-smoothstep(.034,.341,abs(r-(.496+.518*max(.0,t))));
	float edge=1.-smoothstep(.041,.442,abs(r-(.38+.41*max(.0,t))));
	float flash=smoothstep(-.47,.13,t)*(1.-smoothstep(.51,4.51,t));
	float slick=(1.-smoothstep(.31,1.51+.235*t,r))*smoothstep(.14,1.74,t)*(1.-smoothstep(2.01,5.991,t));
	float broken=smoothstep(.29,.79,n.r*.46+s.g*.71);
	float spray=foam*(.22+.77*broken)*(.51+.51*n.g)+rim*.48;
	float leak=.242*ring*flash+.158*edge*flash+.30*slick;
	float bright=smoothstep(.448,.788,s.r*.503+n.g*.446+bubbles.g*.281+.11*foam);
	float grainy=.58+.56*bubbles.r+.081*bubbles.g;
	float opacity=clamp((spray+leak)*(.116+.889*bright)*grainy,0.,.916);
	opacity*=smoothstep(-.74,-.37,t)*(1.-smoothstep(3.99,6.,t));
	opacity*=1.-smoothstep(3.37,4.3,uv.x);
	opacity*=1.-smoothstep(4.79,5.43,abs(uv.y));
	ALBEDO=mix(vec3(.156,.271,.307),vec3(.714,.852,.903),clamp(bright+.179*rim,.0,1.));
	EMISSION=vec3(.022,.044,.051)*(.53+bright);
	if(OUTPUT_IS_SRGB){
		ALBEDO=pow(ALBEDO,vec3(.454545));
		EMISSION=pow(EMISSION,vec3(.564));
	}
	ROUGHNESS=.235+.61*bright;
	SPECULAR=.31;
	ALPHA=opacity;
}
