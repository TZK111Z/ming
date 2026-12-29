shader_type spatial;
render_mode cull_disabled,unshaded;
uniform int kind=-1;
uniform sampler2D frost : filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=mat3(MODEL_MATRIX)*NORMAL;
}
void fragment(){
	vec2 tx=vec2(p.x+p.z*.71,p.y-.219*p.x+.317*p.z);
	vec3 grain=texture(frost,tx*.13).rgb;
	vec3 wet=texture(frost,tx*.414).rgb;
	float grime=.677*grain.r+.323*wet.g;
	float glint=clamp(dot(n,normalize(vec3(-.174,.739,.572))),0.,1.);
	float accumulation=smoothstep(.721,1.147,n.y+.389*grime);
	vec3 hue=mix(COLOR.rgb,vec3(.537,.67,.709),accumulation*.731);
	vec3 c=hue*(.619+.681*grime)*(vec3(.149,.238,.349)+vec3(.387,.478,.503)*glint);
	float pool=1.-smoothstep(4.,22.,abs(p.z+37.));
	c+=hue*vec3(.374,.167,.058)*max(n.x,.0)*pool;
	c*=.131+.869*smoothstep(-.24,.87,p.y);
	if(kind==2){
		float warm=step(.194,fract((floor(p.x*.583)+floor(p.z*.66)+floor(p.y*1.41))*3.274));
		c=mix(vec3(.065,.283,.331),vec3(1.229,.512,.139),warm)*(.367+.732*wet.r);
	}else if(kind==3){c=vec3(2.313,.154,.063);}
	else if(kind==4){c=vec3(4.815,.143,.042);}
	else if(kind==5){c=vec3(.147,4.371,1.566);}
	else if(kind<0&&abs(UV2.x-5.)<.5){c=hue*UV2.y;}
	ALBEDO=c;
}
