// K-26 transflective LCD. The host can replace the default terrain compass with a live map.
shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D chart : source_color,filter_linear,repeat_disable;
uniform bool external_map = false;
uniform bool video = false;
uniform bool navigation = false;
uniform float power : hint_range(0.,1.) = 1.;
uniform float speed = 0.;
uniform float rpm = 0.;
uniform float gear = 0.;
uniform float heading = 0.;
uniform float charge = 0.;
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

float box_digit(vec2 p,float r,float g,float b,float c){
    return max(segment(p,vec2(r,g),vec2(b,c),.067),0.);
}
float letter(vec2 p){
    float left=box_digit(p,-.26,-.46,-.26,.46);
    float right=box_digit(p,.26,-.46,.26,.46);
    if (gear==0.) {
        return max(max(left,right),box_digit(p,-.26,.46,.26,-.46));
    }
    float top=max(left,box_digit(p,-.26,.46,.11,.46));
    top=max(top,box_digit(p,.11,.46,.26,.31));
    if (gear>0.) {
        top=max(top,box_digit(p,.26,.31,.26,-.31));
        top=max(top,box_digit(p,.26,-.31,.11,-.46));
        return max(top,box_digit(p,.11,-.46,-.26,-.46));
    }
    top=max(top,box_digit(p,.26,.31,.26,.13));
    top=max(top,box_digit(p,.26,.13,.12,0.));
    top=max(top,box_digit(p,.12,0.,-.26,0.));
    return max(top,box_digit(p,-.14,0.,.26,-.46));
}
void fragment(){
    vec2 p=vec2(UV.x-.5,.5-UV.y);
    vec3 rest=vec3(.004,.009,.011);
    vec3 col=rest;
    vec3 phosphor=vec3(.44,1.,.87);
    vec3 warm=vec3(1.,.43,.137);
    if(video){
        vec2 v=vec2(1.-UV.x,UV.y);
        vec3 field=texture(chart,v).rgb;
        col=mix(vec3(dot(field,vec3(.22,.66,.12))),field,.92);
        col=col*.845+vec3(.004,.011,.013);
        vec2 guide=vec2(abs(p.x),p.y);
        float grid=segment(guide,vec2(.193,-.126),vec2(.28,-.432),.008);
        grid+=segment(guide,vec2(.26,-.432),vec2(.32,-.432),.008);
        grid+=segment(guide,vec2(.175,-.124),vec2(.212,-.124),.008);
        col=mix(col,warm,clamp(grid*.56,0.,1.));
    }else if(navigation){
        p.x*=1.623;
        if(external_map){
            col=texture(chart,UV).rgb;
        }else{
            vec2 grid=abs(fract(p*7.+.5)-.5);
            float fine=1.-smoothstep(.012,.05,min(grid.x,grid.y));
            float h=.25*sin(p.x*7.+p.y*3.)+.21*cos(4.*p.y-5.*p.x);
            h+=.083*sin(p.x*14.+p.y*12.)+.049*cos(17.*p.y+14.*p.x);
            h+=.017*cos(p.x*56.+p.y*39.+sin(p.y*57.));
            float depth=abs(fract(11.*h)-.5);
            float contour=1.-smoothstep(.012,.065,depth);
            col+=phosphor*(.016+.041*fine+.107*contour+.058*h);
            vec2 u=p+vec2(.16,0.);
            float radial=length(u);
            float circle=1.-smoothstep(.004,.011,abs(radial-.346));
            float tick=step(.315,radial)*step(radial,.339)*step(.75,cos(atan(u.x,u.y)*36.));
            float axes=1.-smoothstep(.002,.008,min(abs(u.x),abs(u.y)));
            col+=phosphor*(.54*circle+.56*tick+.19*axes*step(radial,.31));
            vec2 n=vec2(sin(heading),cos(heading));
            vec2 f=vec2(-n.y,n.x);
            float needle=segment(u,n*.273,-n*.112,.009);
            needle+=segment(u,n*.273,n*.096+f*.091,.011);
            needle+=segment(u,n*.273,n*.096-f*.091,.011);
            needle+=1.-smoothstep(.032,.043,radial);
            col+=warm*min(1.,needle);
            vec2 north=(u-vec2(0.,.416))/.087;
            float sign_n=max(max(box_digit(north,-.26,-.46,-.26,.46),box_digit(north,.26,-.46,.26,.46)),box_digit(north,-.26,.46,.26,-.46));
            col+=phosphor*sign_n;
            vec2 q=(p-vec2(.492,.14))/.177;
            float a=mod(round(heading*57.29577951+360.),360.);
            float digits=digit(q+vec2(.76,0.),floor(a*.01));
            digits=max(digits,digit(q,floor(a*.1)));
            digits=max(digits,digit(q-vec2(.76,0.),a));
            digits=max(digits,1.-smoothstep(.008,.017,abs(length(p-vec2(.733,.22))-.024)));
            col+=phosphor*digits;
            col+=segment(p,vec2(.30,-.008),vec2(.716,-.008),.006)*phosphor*.46;
            col+=warm*(.12+.86*step(p.x,.30+charge*.42))*step(.3,p.x)*step(p.x,.724)*step(abs(p.y+.129),.052)*step(.28,fract(28.*p.x));
        }
    }else{
        vec2 q=(p-vec2(0.,.119))/.481;
        float n=round(min(99.,speed));
        float digits=max(digit(q+vec2(.381,0.),floor(n*.1)),digit(q-vec2(.381,0.),n));
        col+=phosphor*1.47*digits;
        float selector=letter((p-vec2(-.278,-.296))/.211);
        float stripe=step(abs(p.y+.296),.054)*step(-.086,p.x)*step(p.x,.39)*step(.23,fract(20.*p.x));
        float load=.145+step(p.x,-.086+.476*rpm*.00025);
        col+=(gear<0.?warm:phosphor)*selector+stripe*warm*load;
    }
    float reflection=.009*(.5+p.y)*(.5+p.y);
    ALBEDO=mix(rest,col,power)+vec3(reflection);
}