// Salt spray, rubbed anodising and alternating warp/weft. UV2.x holds 8 response bands.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float core_power = -1.;
uniform sampler2D salt : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weave : filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
    vec3 c = COLOR.rgb;
    float kind = floor(8.0*UV2.x);
    float metal = clamp((fract(UV2.x*8.0)-0.08)*1.25,0.0,1.0);
    float rough = clamp(UV2.y,0.06,0.99);
    vec4 s = texture(salt, UV);
    vec4 d = texture(weave, UV);
    vec2 surface=s.rg*2.-1.;
    float lum=s.b-.49;
    float bump=.58;
    float wear=smoothstep(.35,.88,s.a);
    float wet=1.-smoothstep(.07,.31,s.a);
    if(kind==0.0){
        c*=1.+.78*lum+.43*wear;
        rough+=.38*lum-.11*wear;
        bump=.42;
    }else if(kind==1.0){
        c=mix(c*(1.+.55*lum),vec3(.22,.235,.26),wear*0.89);
        metal+=wear*.48;
        rough+=.46*lum-.08*wear;
    }else if(kind==2.0){
        c*=1.+.46*lum+.58*(d.a-.5);
        rough+=.27*lum;
        bump=.71;
    }else if(kind==3.0){
        c*=1.+.63*(d.b-.49)+.29*lum;
        surface=d.rg*2.-1.;
        rough+=.26*(d.b-.49);
        bump=.49;
    }else if(kind==4.0){
        EMISSION=1.46*c;
        if(core_power>=0.){
            vec3 charged=mix(vec3(.006,.121,.42),vec3(.36,1.,1.),core_power*core_power);
            c=charged*.66;
            EMISSION=charged*(.49+core_power*2.4);
        }
        bump=.10;
    }else if(kind==5.0){
        c*=1.+.39*lum+.86*(d.a-.51);
        rough+=.41*(d.a-.5);
        bump=1.12;
    }else{
        c*=1.-.84*wear;
        bump=.17;
    }
    rough=mix(rough,.19,wet*.84);
    ALBEDO=max(vec3(.0003), c);
    METALLIC=clamp(metal,0.,.94);
    ROUGHNESS=clamp(rough,.10,.95);
    NORMAL_MAP=vec3(surface*.5+.5,1.);
    NORMAL_MAP_DEPTH=bump+wet*.28;
}