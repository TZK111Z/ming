shader_type sky;
uniform sampler2D vapour:filter_linear_mipmap,repeat_enable;
float point(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.18837,.7913,.2331));
	q+=dot(q,q.yzx+21.319);
	return fract((q.x+q.y)*q.z);
}
void sky(){
	vec3 d=normalize(EYEDIR);
	vec3 moon=normalize(vec3(.421,.307,-.851));
	float altitude=max(.0,d.y);
	float fall=exp(-4.786*altitude);
	vec3 col=mix(vec3(.0024,.0056,.0172),vec3(.067,.135,.243),fall);
	vec2 p=d.xz/(altitude+.161);
	float banks=texture(vapour,p*.092+vec2(.631,.742)).r;
	float cracks=texture(vapour,p*vec2(.169,.361)+vec2(.027,.617)).r;
	float detail=texture(vapour,p*vec2(.521,1.372)+.026*banks).r;
	float ice_dust=texture(vapour,p*vec2(1.642,3.71)).r;
	float crosswind=texture(vapour,p*vec2(.86,2.971)+vec2(.17*banks,.15*cracks)).r;
	float wisps=texture(vapour,p*vec2(1.238,6.862)+vec2(.217*cracks,.073*detail)).r;
	float mist=smoothstep(.399,.722,banks*.441+cracks*.308+detail*.201+ice_dust*.051+.074*crosswind);
	vec3 high_cloud=vec3(.045,.105,.164)*smoothstep(.436,.818,.44*crosswind+.327*wisps+.239*detail+.071*banks);
	col+=high_cloud*(.294+.742*fall);
	float disk=length(d-moon);
	float halo=.073*exp(-4.31*disk)+.188*exp(-12.1*disk);
	float haze=.041*exp(-1.8*abs(d.x-.426));
	vec3 pool=vec3(.49,.735,.992)*(halo+haze);
	col+=pool;
	vec2 stargrid=p*177.;
	float star=smoothstep(.9936,1.,point(floor(stargrid)))*(1.-smoothstep(.024,.184,length(fract(stargrid)-.5)));
	col+=star*(1.-mist)*smoothstep(.147,.741,d.y)*vec3(.526,.618,.94);
	vec3 shadow_cloud=mix(vec3(.0056,.013,.041),vec3(.094,.147,.24),fall);
	vec3 silver=vec3(.654,.759,.859)*halo*(.463+detail);
	col=mix(col,shadow_cloud*(.263+.912*banks+.116*detail)+silver,mist*.851);
	col+=vec3(.54,.796,.964)*(exp(-49.8*disk)*.432+2.71*(1.-smoothstep(.0121,.0143,disk)))*(1.-.751*mist);
	col=mix(vec3(.027,.068,.102),col,smoothstep(-.21,.042,d.y));
	COLOR=col;
}
