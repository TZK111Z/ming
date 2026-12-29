shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;
uniform vec3 tone : source_color=vec3(.5,.94,1.0);
uniform float offset=0.0;
uniform float view=0.;

float rect(vec2 p, vec2 lo, vec2 hi){
	vec2 m=step(lo,p)*step(p,hi);
	return m.x*m.y;
}
float noise(float n){return fract(sin(n*139.349+offset)*1341.567);}
float line_at(float u, float size){
	float w=max(fwidth(u),.001);
	return 1.0-smoothstep(size,size+w,abs(u));
}

void fragment(){
	vec2 p=UV;
	float time=TIME*.1+offset;
	float border=rect(p,vec2(.027,.041),vec2(.973,.96))-rect(p,vec2(.032,.05),vec2(.968,.95));
	vec2 grid=vec2(29.,17.)*p;
	float graph=max(line_at(fract(grid.x)-.5,.006),line_at(fract(grid.y)-.5,.006))*.12;
	float head=rect(p,vec2(.044,.074),vec2(.959,.098));
	float ch=rect(p,vec2(.044,.111),vec2(.307,.128));
	float tab=rect(p,vec2(.667,.115),vec2(.938,.152));
	float y=floor(p.y*24.);
	float number=noise(y+floor(time*1.92)+41.);
	float w=rect(p,vec2(.671,.24),vec2(.943,.93));
	float graph2=step(.41,fract(p.y*24.))*step(p.x,.694+.221*number);
	float cursor=rect(p,vec2(.671,.846),vec2(.686,.914))*step(.0,sin(TIME*3.));
	float body=rect(p,vec2(.06,.254),vec2(.618,.872));
	float x=p.x*4.+time;
	float wave=sin(x*6.81)*.037+sin(x*13.7+3.)*.042+sin(35.*x)*.0019;
	float wave2=sin(9.54*x-1.73)*.021+sin(3.08*x)*.027;
	float radar=0.;
	vec2 a=(p-vec2(.337,.565))*vec2(1.8,1.);
	if (view>.5){
		float r=length(a);
		float t=atan(a.y,a.x);
		radar=(line_at(r-.23,.002)+line_at(r-.145,.002)+line_at(r-.071,.002))*.48;
		radar+=step(r,.231)*pow(fract(t/TAU-time*.8),6.)*.8;
		radar+=step(r,.231)*max(line_at(a.x,.0018),line_at(a.y,.0018))*.66;
	} else {
		radar=(line_at(p.y-.648-wave,.004)+line_at(p.y-.412-wave2,.003))*.92;
	}
	float scan=1.-.1*smoothstep(.0,1.,sin(p.y*736.));
	float v=.058+.45*border+.7*head+.85*ch+.29*tab+.37*graph2*w+cursor+(radar+graph+.047)*body;
	ALBEDO=vec3(.006,.014,.018)+v*scan*tone*1.57;
}
