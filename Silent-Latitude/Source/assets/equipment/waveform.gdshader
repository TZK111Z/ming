// Portable hydrophone reader, procedural envelope and archived waveform.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float seek=0.0;
uniform float play=0.0;
uniform float press=0.0;
float bands(float v,float width){
    float dd=max(.001,fwidth(v));
    return 1.-smoothstep(width-dd*.57,width+dd*.57,abs(v));
}
float cell(vec2 p,vec2 half_extents){
    vec2 d=abs(p)-half_extents;
    float aa=max(length(fwidth(p))*.33,.0012);
    return 1.-smoothstep(-aa,aa,max(d.x,d.y));
}
vec3 film(float x,float y,float k) {
    float t=x*5.74+k;
    float chord=sin(t*2.71)*cos(t*7.28);
    float pulse=exp(-abs(t-k-1.18)*4.3)+.29*exp(-abs(t-k-3.85)*4.7);
    float shape=.4+.36*sin(t*4.12)+.29*chord;
    float a=.036+(.115+shape*.37+pulse*.64)*(.52+.27*sin(t*25.57)+.18*cos(t*41.93));
    a=clamp(a,.016,.94);
    float d=abs(y)-a;
    float aa=max(fwidth(d)*.6,.021);
    float fill=1.-smoothstep(-aa,aa,d);
    float crest=1.-smoothstep(.0,aa+.038,abs(d));
    vec3 signal=vec3(.087,.593,.66)*(.51*fill+crest);
    signal+=vec3(.31,.86,.91)*bands(y,.013)*.55;
    return signal;
}
void fragment(){
    vec2 p=UV;
    vec3 tint=vec3(.164,.779,.829);
    vec3 amber=vec3(1.,.372,.075);
    vec3 bg=vec3(.005,.019,.027);
    float x=(p.x-.049)*1.23;
    float tick=mod(x*32.+.5,1.)-.5;
    float graph=step(.04,p.x)*step(p.x,.87)*step(.098,p.y)*step(p.y,.80);
    float grid=step(.931,cos(x*50.266))+.73*step(.948,cos((p.y-.101)*53.86));
    vec3 wave=film(x,(p.y-.274)*6.15,1.14)*step(p.y,.441);
    wave+=film(x,(p.y-.628)*6.15,1.578)*step(.464,p.y);
    vec3 color=bg+graph*(tint*grid*.128+wave);
    float edge=cell(p-vec2(.459,.445),vec2(.413,.004));
    float scale=cell(p-vec2(.46,.062),vec2(.41,.015))*(.21+.79*bands(tick,.047));
    float indicator=p.x-.049-.818*seek;
    float playhead=bands(indicator,.0037)*step(.09,p.y)*step(p.y,.80);
    playhead+=cell(vec2(indicator*1.2,p.y-.091),vec2(.015,.026));
    color+=amber*playhead*1.5+tint*(.18*edge+.71*scale);
    float bar=cell(p-vec2(.46,.875),vec2(.412,.021));
    color+=tint*bar*(.25+step(indicator,0.));
    color+=amber*cell(vec2(indicator,p.y-.875),vec2(.008,.057));
    for(int k=0;k<2;k++){
        float h=.887+.046*float(k);
        float amp=.58+.09*sin(12.57*play+float(k))+.25*press;
        float mask=cell(p-vec2(h+.021,.445),vec2(.013,.367));
        vec3 hue=mix(tint,amber,1.-smoothstep(.22,.227,p.y));
        color+=hue*mask*(.156+step(.803-amp*.714,p.y))*(.27+.73*step(.21,mod(p.y*21.,1.)));
    }
    color+=tint*cell(p-vec2(.933,.872),vec2(.036,.042))*(.6+.9*press);
    float scan=.994+.012*sin(p.y*567.);
    ALBEDO=color*scan;
}
