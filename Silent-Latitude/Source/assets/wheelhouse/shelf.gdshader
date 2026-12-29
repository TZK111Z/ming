shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float seconds;
varying vec3 p;
varying vec3 n;
varying float drifting;
float heave(vec2 at){
	float a=dot(at,vec2(.33,.493))+seconds*1.486;
	float b=dot(at,vec2(-.818,.41))-seconds*1.631;
	float c=dot(at,vec2(.646,.787))+seconds*2.514;
	return .201*sin(a)+.083*cos(b)+.059*sin(c);
}
void vertex(){
	p=VERTEX;
	n=NORMAL;
	drifting=smoothstep(1.5,2.,UV2.x);
	if(drifting>.5){
		float s=UV2.x;
		float h=heave(UV);
		float yaw=.036*sin(s*seconds*.415+UV.x);
		mat2 u=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
		vec2 delta=(p.xz-UV)*u;
		p.xz=UV+delta+vec2(.229*cos(s+seconds*.689),.153*sin(UV.x*.61+s*seconds));
		p.y+=h+dot(delta,vec2(.092,.113))*cos(seconds*1.66-s);
		VERTEX=p;
		n.xz*=u;
	}
}
void fragment(){
	vec3 flat_normal=normalize(cross(dFdx(p),dFdy(p)));
	if(dot(flat_normal,n)<.0)flat_normal=-flat_normal;
	vec3 norm=normalize(n*.381+flat_normal*.619);
	float height=p.y;
	float depth=length(VERTEX);
	vec2 surface=vec2(p.x+.613*p.z,p.y+.174*p.x-.149*p.z);
	vec2 tile=vec2(surface.x*.743,surface.y*1.122);
	vec3 salt=texture(grain,tile*.028).rgb;
	vec3 frost=texture(grain,tile*.143+.126).rgb;
	vec3 d=texture(grain,tile*.981-.148).rgb;
	float grit=.523*salt.r+.346*frost.r+.131*d.z;
	// Dark seams under the overhangs. A frosted windward side catches sky light.
	float cliff=smoothstep(.14,.712,norm.y+grit*.626-.298);
	float snow=cliff*(.689+.282*salt.r);
	float edge=1.-smoothstep(-.038,.493+grit*.437,height);
	float band=height*5.117-4.633*grit+sin(p.x*.423)*2.927;
	float striation=.5+.38*cos(band)*smoothstep(.0,.21,1.-abs(norm.y));
	float split=texture(grain,vec2(surface.x*.143+height*.01,height*.0091)).r;
	float rift=smoothstep(.715,.874,split+.173*d.g);
	float crack=smoothstep(.622,.842,grit+.177*frost.g);
	float glaucous=dot(norm,normalize(vec3(-.627,.526,-.572)));
	float a=clamp(.177+.492*glaucous+.177*norm.y,.0,1.);
	float th=.623+.476*grit+.132*salt.g-.177*striation;
	vec3 shaded=mix(vec3(.011,.028,.043),vec3(.081,.174,.222),a);
	vec3 capped=mix(vec3(.092,.201,.293),vec3(.479,.696,.751),a);
	vec3 hue=COLOR.rgb*(.849+.139*grit);
	vec3 c=mix(shaded,capped,snow)*(.56+.653*hue)*th;
	c*=.77+.282*d.z-.282*crack-.247*rift;
	c=mix(c,vec3(.013,.069,.092),edge*.863);
	if(drifting>.5){
		c=mix(c,vec3(.154,.29,.363)*(.663+.427*grit),clamp(1.178*norm.y,.0,1.)*.769);
	}
	float mist=1.-exp(-depth*.00439);
	float polar=exp(-abs(p.y)*.034);
	vec3 sky=mix(vec3(.062,.107,.16),vec3(.087,.152,.194),polar);
	ALBEDO=mix(c,sky,clamp(mist,.0,.947));
}
