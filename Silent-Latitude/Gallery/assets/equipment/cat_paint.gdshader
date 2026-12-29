// K-26 • shared packed PBR response. UV2 encodes finish, metalness and roughness.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D salt : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weave : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float gain : hint_range(0.,8.) = 0.;
uniform float weather : hint_range(0.,1.) = 0.;
uniform float grit : hint_range(0.,1.) = 0.;
varying vec3 chassis;
varying vec3 surface_normal;
void vertex(){
    chassis=VERTEX;
    surface_normal=NORMAL;
}
void fragment(){
    float kind=floor(UV2.x*8.);
    float metal=clamp((fract(UV2.x*8.)-.08)*1.25,.0,1.);
    float rough=clamp(UV2.y,.06,.98);
    vec3 c=COLOR.rgb;
    vec4 s=texture(salt,UV);
    vec4 w=texture(weave,UV);
    vec4 patch=texture(salt,UV*.154+vec2(.7,-.3));
    float dust=(patch.b-.49);
    float lightness=(s.b-.49);
    float nick=smoothstep(.37,.87,s.a);
    float wet=(1.-smoothstep(.07,.31,s.a))*weather;
    float bump=.39;
    vec2 map=s.rg*2.-1.;
    if(kind<.5){
        c*=1.+.53*lightness+.40*nick+.88*dust;
        rough+=.43*lightness-.11*nick+.28*dust;
        bump=.37;
    }else if(kind<1.5){
        c=mix(c*(1.+.33*lightness+.69*dust),vec3(.21,.223,.254),nick*.84);
        metal+=nick*.48;
        rough+=.36*lightness-.085*nick;
    }else if(kind<2.5){
        c*=1.+.44*lightness+.43*(w.a-.5)+.71*dust;
        rough+=.31*lightness;
        bump=.69;
    }else if(kind<3.5){
        c*=1.+.63*(w.b-.49)+.27*lightness;
        map=w.rg*2.-1.;
        rough+=.26*(w.b-.49);
        bump=.52;
    }else if(kind<4.5){
        EMISSION=c*gain;
        c*=.27+.44*clamp(gain,0.,1.);
        bump=.11;
    }else if(kind<5.5){
        c*=1.+.37*lightness+.8*(w.a-.51);
        rough+=.42*(w.a-.5);
        bump=1.;
    }else if(kind<6.5){
        c*=1.-.89*nick;
        bump=.11;
    }else{
        c*=1.+.78*lightness+.78*dust;
        bump=.86;
    }
    if(weather>0.&&kind!=4.){
        // Deposits stick to exposed horizontal edges and the inside of cleats.
        float up=smoothstep(.47,.99,surface_normal.y);
        float height_mask=smoothstep(1.01,2.71,chassis.y);
        float grain=smoothstep(.03,.235,dust+lightness*.41+patch.a*.23);
        float silt=grit*smoothstep(.085,.267,dust+lightness*.72+patch.a*.11);
        c=mix(c,vec3(.132,.12,.105)*(.74+dust),silt*.60);
        float powder=weather*max(grain*up*(.155+.196*height_mask),silt*.107);
        c=mix(c,vec3(.49,.56,.63),powder);
        rough=mix(rough,.77,powder);
        metal*=1.-powder;
        rough=mix(rough,.19,wet*.74);
    }
    ALBEDO=max(vec3(.0003),c);
    METALLIC=clamp(metal,0.,.94);
    ROUGHNESS=clamp(rough,.095,.96);
    NORMAL_MAP=vec3(map*.5+.5,1.);
    NORMAL_MAP_DEPTH=bump*mix(.57,1.,weather)+wet*.27;
}