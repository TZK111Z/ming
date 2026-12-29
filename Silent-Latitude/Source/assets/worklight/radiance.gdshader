shader_type sky;
uniform float service=0.7;
float pane(vec2 p,vec2 s,float edge){
	vec2 r=abs(p)-s;
	return 1.-smoothstep(-edge,edge,max(r.x,r.y));
}
float stripe(float t,float w){
	return smoothstep(w,w+.087,abs(fract(t)-.5));
}

void sky(){
	// A fixed, local radiance field for the fine enamel and visor reflections.
	vec3 d=EYEDIR;
	float h=d.y;
	vec3 col=mix(vec3(.011,.024,.029),vec3(.059,.079,.084),smoothstep(-.63,.58,h));
	vec2 p=vec2(1.519,1.502)+d.zy*4.48/max(-d.x,.18);
	float a=pane(p-vec2(.21,2.37),vec2(2.87,1.261),.073)*step(d.x,-.31);
	a*=stripe(p.x*.701,.043)*stripe(p.y*.516,.061);
	col+=vec3(2.57,1.33,.491)*a;
	vec2 q=vec2(.0,1.507)+d.xy*5.122/max(-d.z,.17);
	float b=pane(q-vec2(-1.489,2.32),vec2(2.986,1.177),.101)*step(d.z,-.33);
	b*=stripe(q.x*.663,.049)*stripe(q.y*.538,.045);
	col+=mix(vec3(1.844,.933,.385),vec3(.38,.627,.849),smoothstep(-2.,.61,q.x))*b;
	vec2 r=vec2(1.519,1.505)+d.zy*4.48/max(d.x,.137);
	float c=pane(r-vec2(-1.251,2.23),vec2(1.398,1.161),.084)*step(.3,d.x);
	col+=vec3(.285,.714,.98)*c*stripe(r.y*1.039,.053);
	r=vec2(.0,1.51)+d.xy*5.13/max(d.z,.145);
	float f=step(.26,d.z);
	col+=vec3(.171,.5,.77)*f*pane(r-vec2(2.4,2.128),vec2(.129,1.316),.068);
	col+=vec3(1.576,.811,.413)*f*pane(r-vec2(-2.41,2.13),vec2(.167,1.311),.084);
	col+=vec3(.983,.696,.391)*f*pane(r-vec2(-.03,3.208),vec2(1.132,.059),.06);
	p=vec2(.0,1.52)+d.xz*2.469/max(d.y,.153);
	float lamp=pane(vec2(abs(p.x)-1.129,p.y-1.583),vec2(.087,.816),.071);
	lamp+=pane(vec2(abs(p.x)-1.129,p.y+2.016),vec2(.087,.816),.071);
	col+=vec3(.982,.73,.453)*service*step(.32,d.y)*lamp;
	COLOR=col;
}
