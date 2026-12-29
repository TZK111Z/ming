shader_type sky;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;

uniform float display_gamma=1.;

float ridge(float x,float y){
    vec2 a=vec2(x,y);
    return textureLod(grain,a,2.).r*.74+textureLod(grain,a*2.71,1.).g*.26;
}

void sky(){
    vec3 d=normalize(EYEDIR);
    vec3 moon=normalize(vec3(.31,.098,-1.));
    float arc=length(d-moon);
    float az=atan(d.x,-d.z);
    vec2 uv=vec2(az*.29,d.y*1.39);
    vec4 a=textureLod(grain,uv,1.64);
    vec4 b=textureLod(grain,uv*vec2(1.31,2.17)+vec2(.33,.71),1.1);
    float fog=clamp(.59*a.r+.316*b.r+.094*a.g,.0,1.);
    float clouds=smoothstep(.247,.771,fog);
    float cold=exp(-11.*max(.0,d.y));
    vec3 sky=mix(vec3(.0037,.0087,.016),vec3(.069,.153,.226),cold);
    sky+=vec3(.079,.116,.157)*exp(-5.68*arc);
    sky*=1.04-.645*clouds;
    sky+=vec3(.61,.76,.85)*(exp(-62.*arc)*.88+.22*exp(-14.1*arc))*(1.02-.77*clouds);
    sky+=vec3(2.1,2.54,2.82)*(1.-smoothstep(.0087,.0102,arc))*(.91-.711*clouds);
    // Successive rock faces dissolve into sea smoke near the horizon.
    float cut=abs(az-.263);
    float r=ridge(az*.447,.592);
    float r2=ridge(az*.81,1.04);
    float ht=(.014+.167*pow(clamp(r,0.,1.),2.)+.013*abs(sin(az*43.1)))*smoothstep(.043,.331,cut);
    float ht2=.054*r2*smoothstep(.143,.46,cut);
    float haze=.647+.21*sin(az*9.71);
    float snow=smoothstep(.631,.861,a.g+.23*b.g-.12*r)*smoothstep(.0,.17,d.y);
    vec3 rock=mix(vec3(.013,.032,.053),vec3(.034,.074,.105),haze)+snow*vec3(.15,.24,.37);
    rock=mix(rock,vec3(.063,.125,.17),.563*exp(-61.*max(.0,d.y)));
    sky=mix(sky,rock,1.-smoothstep(ht,ht+.0024,d.y));
    sky=mix(sky,rock*.51,1.-smoothstep(ht2,ht2+.0011,d.y));
    float far_sea=textureLod(grain,vec2(az*1.016,d.y*27.),.672).g;
    vec3 haze_sea=vec3(.023,.056,.083)*(.89+.20*far_sea);
    haze_sea+=vec3(.012,.017,.026)*exp(-24.*cut)*smoothstep(.467,.83,far_sea);
    sky=mix(haze_sea,sky,smoothstep(-.0021,.00072,d.y));
    // Marker lights on a distant breakwater.
    for(int j=0;j<8;j++){
        float x=.071+float(j)*.0129;
        vec2 q=vec2(az-x,d.y-.00127-.0012*abs(sin(float(j))));
        float bulb=exp(-length(q)*1921.)+.023*exp(-length(q)*124.);
        float wake=exp(-abs(q.x)*539.)*exp(-abs(q.y)*68.)*far_sea*step(d.y,.0);
        sky+=vec3(.893,.39,.123)*(1.77*bulb+.126*wake);
    }
    COLOR=pow(max(sky,vec3(.0001)),vec3(display_gamma));
}
