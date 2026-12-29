shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float count=12.0;
uniform float capacity=12.0;
uniform float charge=0.0;
uniform float unlock=0.0;
uniform float impulse=0.0;
uniform float lamp=0.0;
uniform float heat=0.0;
uniform float terminal=0.0;
uniform float link_stage=0.0;
uniform float sweep=0.0;
uniform float pulse=0.0;
uniform float monitor=0.0;
uniform float clock=0.0;
float segment(vec2 p,vec2 a,vec2 b,float w) {
    vec2 d=b-a;
    float s=clamp(dot(p-a,d)/dot(d,d),0.,1.);
    float v=length(p-(a+s*d));
    float aa=max(.003,length(fwidth(p))*.44);
    return 1.-smoothstep(w-aa,w+aa,v);
}
float digit(vec2 p,float x) {
    int k=int(floor(x+.05))%10;
    int mask=119;
    if(k==1){mask=36;} else if(k==2){mask=93;} else if(k==3){mask=109;}
    else if(k==4){mask=46;} else if(k==5){mask=107;} else if(k==6){mask=123;}
    else if(k==7){mask=37;} else if(k==8){mask=127;} else if(k==9){mask=111;}
    float fl=.063;
    float v=0.;
    p.x-=p.y*.071;
    for(int i=0;i<7;i++){
        float side=(i==1||i==4) ? -.231:.231;
        float high=i<=2 ? .245:-.245;
        vec2 a=vec2(side,high-.157);vec2 b=a+vec2(0.,.314);
        if(i==0||i==3||i==6){
            a=vec2(-.143,.46-float(i)*.15333333);
            b=a+vec2(.286,0.);
        }
        v=max(v,segment(p,a,b,fl)*((mask&(1<<i))!=0 ? 1.:.059));
    }
    return v;
}
void fragment(){
    vec2 p=vec2(UV.x-.5,.5-UV.y);
    vec3 tint=vec3(.25,.915,.86);
    vec3 col=vec3(.002,.009,.013);
    if(monitor<.5){
        p.x*=1.88;
        if(count<=capacity*.23){tint=vec3(1.,.24,.044);}
        vec2 glyph=(p-vec2(-.206,.091))/.684;
        float num=max(digit(glyph+vec2(.388,0.),floor(count*.1)),digit(glyph-vec2(.388,0.),count));
        float stripes=mod((p.x+.814)*capacity/1.628,1.);
        float dash=segment(glyph,vec2(-.53,0.),vec2(-.245,0.),.059)+segment(glyph,vec2(.245,0.),vec2(.53,0.),.059);
        num=mix(num,dash,unlock);
        float f=(1.-unlock)*count/max(1.,capacity);
        float bars=step(abs(p.y+.384),.061)*step(abs(p.x),.812)*step(stripes,.71);
        float signs=0.;
        for(int j=0;j<4;j++){
            float h=.32-float(j)*.163;
            float loaded=clamp(charge*4.-float(j),0.,1.);
            signs+=segment(p,vec2(.52,h),vec2(.78,h),.044)*(.118+.94*loaded);
        }
        signs+=segment(p,vec2(.326,-.217),vec2(.326,.372),.019)*.45;
        signs+=segment(p,vec2(-.8,-.203),vec2(-.8,.378),.017)*(.24+lamp*.69);
        float surface=(.47+smoothstep(-.4,.4,p.y))*(1.-.59*abs(p.x));
        float surge=segment(p,vec2(.415,.441),vec2(.811,.441),.018);
        col+=tint*(.018*surface+.24*impulse*(.47*num+surge));
        col+=tint*(1.23*num+bars*(.12+1.13*step(p.x,.812*(2.*f-1.)))+signs);
    }else{
        p*=2.;
        if(dot(p,p)>1.){discard;}
        float a=atan(p.y,p.x);
        float r=length(p);
        float grid=0.;
        for(int j=1;j<=4;j++){
            float d=abs(r-float(j)*.222);
            grid+=1.-smoothstep(.008,.029,d);
        }
        float tick=smoothstep(.73,.85,r)*step(r,.98)*step(.64,cos(a*40.));
        float ring=exp(-abs(r-sweep)*18.);
        float beam=exp(-mod(clock*3.35-a,6.28318)*2.);
        vec2 q=abs(p);
        float crossh=1.-smoothstep(.004,.018,min(q.x,q.y));
        float v=.023+.29*grid+.38*tick+.188*crossh+.109*beam+1.25*ring*pulse;
        float blip=exp(-length(p-vec2(.273,.389))*28.)*pulse*2.85;
        v+=exp(-r*25.)*.9;
        col+=tint*v*step(r,.997)+vec3(.97,.45,.124)*blip;
        col*=.48+pulse*.75;
        float h7=min(max(q.x/.14,q.y/.52),max(q.y/.14,q.x/.52));
        col=mix(col,vec3(1.,.24,.039)*(.18*grid+.47*beam+1.45*(1.-smoothstep(.91,1.,h7))),heat);
        if(terminal>.001){
            float cursor=mod(1.570796-a+6.283185,6.283185)*.159155;
            float lit=step(cursor,link_stage);
            float arc=(1.-smoothstep(.048,.084,abs(r-.864)))*(.13+lit)*(.64+.36*step(-.24,cos(a*42.)));
            float n=round(link_stage*99.);
            vec2 u=(p-vec2(0.,.01))/.718;
            float percent=max(digit(u+vec2(.38,0.),floor(n*.1)),digit(u-vec2(.38,0.),n));
            float confirm=segment(p,vec2(-.44,.034),vec2(-.104,-.296),.102);
            confirm+=segment(p,vec2(-.104,-.296),vec2(.39,.34),.102);
            float done=smoothstep(.93,.999,link_stage);
            float bars=step(abs(p.y+.58),.044)*step(q.x,.349)*step(.3,cos(p.x*45.));
            col=mix(col,mix(tint,vec3(.54,1.,.36),done)*(.039*grid+.22*bars+.91*arc+1.36*mix(percent,confirm,done)),terminal);
        }
    }
    ALBEDO=col*(.99+.012*sin(UV.y*560.));
}