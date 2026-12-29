shader_type spatial;
render_mode cull_disabled,unshaded;
uniform int lights=0;
uniform float moment=0.;
uniform float power=1.;
uniform float pressure=4.6;
uniform int stations=0;
float line(float x,float c,float w,float a){return 1.-smoothstep(w-a,w+a,abs(x-c));}
float rect(vec2 p,vec2 center,vec2 size,float blur){
	vec2 edges=abs(p-center)-size;
	return 1.-smoothstep(-blur,blur,max(edges.x,edges.y));
}
float digit(vec2 p,int d){
	int mask=63;
	if(d==1)mask=6;
	if(d==2)mask=91;
	if(d==3)mask=79;
	if(d==4)mask=102;
	if(d==5)mask=109;
	if(d==6)mask=125;
	if(d==7)mask=7;
	if(d==8)mask=127;
	if(d==9)mask=111;
	float g=0.;
	if((mask&1)>0)g+=rect(p,vec2(.5,.074),vec2(.365,.053),.024);
	if((mask&2)>0)g+=rect(p,vec2(.89,.284),vec2(.08,.153),.023);
	if((mask&4)>0)g+=rect(p,vec2(.89,.715),vec2(.08,.157),.023);
	if((mask&8)>0)g+=rect(p,vec2(.5,.926),vec2(.365,.054),.024);
	if((mask&16)>0)g+=rect(p,vec2(.11,.715),vec2(.08,.157),.023);
	if((mask&32)>0)g+=rect(p,vec2(.11,.284),vec2(.08,.153),.023);
	if((mask&64)>0)g+=rect(p,vec2(.5,.5),vec2(.365,.047),.024);
	return g;
}
void fragment(){
	int mode=int(round(UV2.x));
	int index=int(round(UV2.y));
	vec2 p=UV;
	vec3 screen=vec3(.006,.015,.019);
	vec3 green=vec3(.152,1.094,.627);
	vec3 cyan=vec3(.147,.833,1.163);
	vec3 gold=vec3(1.284,.515,.106);
	float antialias=clamp(fwidth(UV.y)*.641,.0016,.022);
	if(lights==1){
		bool open=(stations&(1<<mode))!=0;
		float b=(.79+.201*cos((p.x-.5)*3.7))*(.817+.173*sin(p.y*3.14159));
		screen+=(open?green*2.174:gold*.473)*b*power;
	} else {
		// Medical traces and a small segmented process display.
		float grid=max(line(fract(p.x*18.),.5,.064,.063),line(fract(p.y*12.),.5,.039,.034));
		screen+=vec3(.003,.014,.015)*grid*power;
		screen+=vec3(.013,.019,.013)*power*(1.-p.y);
		float header=rect(p,vec2(.5,.068),vec2(.472,.044),.004);
		screen+=vec3(.014,.079,.108)*header*power;
		if(p.x<.314&&p.x>.034)screen+=vec3(.247,.518,.456)*line(p.y,.069,.017,antialias)*power*step(.21,fract(p.x*33.));
		if(p.x>.81)screen+=cyan*power*rect(p,vec2(.908,.068),vec2(.061,.009),antialias);
		if(mode==3){
			// Occupancy cells are wired to their seam lights, one per berth.
			for(int i=0;i<6;i++){
				vec2 center=vec2(.109+.156*float(i),.336);
				bool active0=(stations&(1<<i))!=0;
				screen+=power*(active0?green:gold)*rect(p,center,vec2(.062,.162),.004)*.163;
				screen+=power*(active0?green:gold)*digit((p-center)/vec2(.049,.167)+.5,i+1);
				screen+=power*(active0?green:gold)*rect(p,center+vec2(.0,.121),vec2(.041,.006),.004);
			}
			float level=pressure*.1;
			float marks=rect(p,vec2(.329,.767),vec2(.298,.096),.004);
			screen+=power*marks*(vec3(.016,.105,.093)+cyan*step(p.x,.031+level*.596)*.631)*step(.122,fract(p.x*41.));
			int q=int(round(pressure*10.));
			vec2 ds=(p-vec2(.678,.613))/vec2(.114,.291);
			if(q>=100)screen+=power*cyan*(digit(ds,1)+digit(ds-vec2(1.361,.0),0));
			else screen+=power*cyan*(digit(ds,q/10)+digit(ds-vec2(1.361,.0),q%10)+rect(ds,vec2(1.162,.927),vec2(.076,.037),.003));
		} else {
			// Local monitors have a standby display until their own berth is occupied.
			bool live=mode!=1||((stations&(1<<max(index-1,0)))!=0);
			int watch=mode==1?index:mode;
			int pulse=72+(watch*11)%17;
			int saturation=97-(watch*7)%3;
			int breath=18+(watch*5)%4;
			for(int i=0;i<3;i++){
				float row=.243+.263*float(i);
				float x=p.x*2.894-moment*(.693+.056*float(watch))+.361*float(i)+.117*float(index);
				float a=fract(x);
				float k=i==0?.081*sin(6.28318*a)+.516*exp(-1192.*(a-.311)*(a-.311))-.203*exp(-811.*(a-.376)*(a-.376))+.088*exp(-173.*(a-.541)*(a-.541)):sin(x*3.142+.477*float(i))*.272+.131*cos(12.566*x);
				float h=p.y-row+.221*k;
				float width=abs(fwidth(h));
				float trace=line(h,.0,.0058+min(.048,.46*width),min(.058,max(antialias,width*.495)));
				float cursor=.449+.463*(1.-fract(moment*.561-p.x+.297*float(index)));
				vec3 ink=i==0?green:(i==1?cyan:gold);
				if(live){
					screen+=ink*trace*cursor*power*step(p.x,.748)*step(.031,p.x);
					vec2 q=(p-vec2(.79,row-.084))/vec2(.074,.162);
					int value=i==0?pulse:(i==1?saturation:breath);
					screen+=power*ink*.887*(digit(q,value/10)+digit(q-vec2(1.21,.0),value%10));
				}else{
					screen+=power*gold*.523*rect(p,vec2(.192,.243+.263*float(i)),vec2(.114,.013),.012);
					screen+=power*ink*.413*rect(p,vec2(.892,row),vec2(.055,.011),.008);
				}
			}
		}
	}
	ALBEDO=OUTPUT_IS_SRGB?pow(screen,vec3(.454545)):screen;
}
