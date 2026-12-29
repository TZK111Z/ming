shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;
uniform int piece=0;
uniform float moment=0.;
uniform sampler2D air : repeat_enable,filter_linear_mipmap;
uniform sampler2D weave : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 point;
varying float visibility;
void vertex(){
	point=VERTEX;
	visibility=1.;
	if(piece==0){
		float t=UV2.y;
		float sway=sin(moment*.841+VERTEX.x*4.877)+.36*sin(moment*1.563+UV.x*10.);
		VERTEX.x+=t*UV2.x*.023*sway;
		VERTEX.z+=t*t*.064*sway;
		VERTEX.y+=t*t*.0064*sin(moment*1.213+UV.x*12.);
	} else if(piece==2) {
		float v=UV.y;
		float angle=moment*1.497+UV2.x*5.423+UV2.y*2.77;
		VERTEX.x+=v*.0167*sin(angle-7.62*v)+v*v*(.0178*sin(1.17*angle-11.5*v)-.027);
		VERTEX.z+=v*.0052*cos(angle-10.427*v);
	} else if(piece==3){
		float t=moment*UV2.y+UV2.x*76.;
		VERTEX+=vec3(.085*sin(t*.691)+.019*sin(t*1.413),.053*cos(.92*t),.046*cos(.771*t));
		visibility=pow(max(.0,cos(t*1.62)),2.)*.387;
	} else if(piece==4){
		float f=fract(moment*.0837*UV2.y+UV2.x);
		float t=f*32.73;
		VERTEX.x+=.131*sin(t+UV2.x*7.4)-f*3.614;
		VERTEX.y+=.091*cos(t*.69+UV2.x*43.)-f*3.139;
		VERTEX.z+=.082*cos(t*.538+UV2.x*8.813)+f*1.162;
		VERTEX.x+=.0089*UV.y*sin(t*1.623);
		VERTEX.y-=.0092*UV.y*(.92+.649*cos(t*2.192));
		visibility=smoothstep(.0,.16,f)*(1.-smoothstep(.67,.91,f));
	}
}
float band(float x,float c,float w,float a){return 1.-smoothstep(w-a,w+a,abs(x-c));}
void fragment(){
	vec3 color=vec3(1.);
	float opacity=0.;
	if(piece==0){
		vec3 cotton=texture(weave,UV*vec2(22.,37.)).rgb;
		float lining=band(UV.x,.024,.012,.005)+band(UV.y,.022,.012,.003);
		float thread=band(UV.x,.046,.0012,.0006)+band(UV.y,.044,.001,.0008);
		float shadow=clamp(.615+.456*abs(NORMAL.z),.0,1.);
		color=vec3(1.023,.912,.674)*shadow;
		float embroidery=band(UV.y,.067,.0041,.001)+band(UV.y,.077,.0012,.0009)+band(UV.x,.059,.0051,.001);
		color=mix(color,vec3(.239,.421,.434),.596*embroidery);
		color*=.684+.471*cotton.r;
		opacity=.551+.229*(cotton.r-.52)+.36*lining+.126*thread;
	} else if(piece==1) {
		float lobe=pow(clamp(dot(NORMAL,normalize(vec3(-.51,.39,.78))),.0,1.),17.);
		float rim=pow(1.-abs(dot(VIEW,NORMAL)),2.);
		color=vec3(.096,.128,.147)+vec3(1.27,1.67,1.85)*(lobe+.42*rim);
		opacity=.214+.483*rim+.392*lobe;
	} else if(piece==2){
		float phase=UV2.y*1.89+UV2.x*2.71;
		float y=UV.y;
		vec2 q=vec2(UV.x*.414+.06*moment+phase,y*.761-.173*moment);
		vec3 a=texture(air,q).rgb;
		vec2 r=texture(air,q*vec2(.87,1.791)-vec2(.079*moment,.013*moment)).rg;
		float fraction=smoothstep(.03,.236,y)*(1.-smoothstep(.409,1.,y));
		float x=UV.x-.5+(a.r-.5)*.537+(r.x-.5)*.282;
		float swirl=exp(-x*x*71.)+.456*exp(-268.*(x+.174)*(x+.174));
		float thrum=smoothstep(.259,.766,.591*a.r+.41*r.y);
		color=vec3(1.664,1.534,1.277);
		opacity=(.009+.057*thrum)*fraction*swirl*(1.-smoothstep(.373,.5,abs(UV.x-.5)));
	} else if(piece==3) {
		color=vec3(1.774,1.462,.973);
		opacity=visibility*(1.-smoothstep(.0,.99,length(UV)));
	} else if(piece==4){
		color=COLOR.rgb*(.79+.273*cos(UV2.x*38.61+moment*2.83));
		opacity=visibility*.729;
	} else {
		// Thin glazing. Only oblique views pick up the kitchen and traces of rain.
		vec3 eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
		vec3 look=normalize(eye-point);
		vec2 wipe=texture(air,UV*vec2(1.63,.167)).rg;
		float edge=smoothstep(.346,.592,abs(UV.x));
		float fresnel=pow(1.-clamp(look.z,.0,1.),2.);
		vec2 wall=UV+look.xy*1.753;
		float line=band(wall.x,-.79,.113,.169)+band(wall.y,1.867,.119,.138);
		float streak=smoothstep(.524,.772,wipe.y)*smoothstep(.572,.763,wipe.x);
		color=mix(vec3(.152,.223,.239),vec3(.459,.412,.293),clamp(line,.0,1.));
		opacity=(.011+.029*edge+.055*streak+.019*line+.131*fresnel)*smoothstep(.085,.387,length(eye-vec3(.0,1.371,.0)));
	}
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(0.),color),vec3(.4545)):color;
	ALPHA=clamp(opacity,.0,.975);
}
