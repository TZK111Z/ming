shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;

uniform sampler2D layers : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fines : filter_linear_mipmap,repeat_enable;
uniform sampler2D shingle : filter_linear_mipmap,repeat_enable;
uniform float surface=-2.25;
uniform float mineral=.5;
uniform float snowfall=.0;
uniform float wet=.35;
varying vec3 world;
varying vec3 tilt;
varying vec3 grain;

void vertex() {
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    tilt=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    grain=COLOR.rgb;
}
void fragment() {
    vec3 up=normalize(tilt);
    vec3 blend=pow(abs(up),vec3(3.3));
    blend/=max(.001,dot(blend,vec3(1.)));
    vec3 prev=world*.053;
    vec4 drift=texture(fines,prev.xz*.32+vec2(.0,prev.y*.471));
    vec4 frost=texture(fines,prev.xz+vec2(prev.y,.0));
    prev.y+=.237*drift.r+.093*frost.g-.034*prev.x+.047*prev.z;
    vec3 l=texture(layers,vec2(prev.z,-prev.y)).rgb;
    vec3 h=texture(layers,prev.xz*.781).rgb;
    vec3 k=texture(layers,vec2(prev.x,-prev.y)).rgb;
    vec3 stratum=l*blend.x+h*blend.y+k*blend.z;
    vec2 steep=vec2((prev.x+prev.z)*.714,prev.y);
    vec4 detail=texture(shingle,mix(steep,prev.xz,blend.y)*3.67);
    float bedding=sin(prev.y*21.72+1.48*frost.b);
    float vein=smoothstep(.54,.96,bedding)*(.43+.58*drift.r);
    float far_away=smoothstep(86.,468.,distance(world,CAMERA_POSITION_WORLD));
    float tideline=smoothstep(.17,1.76,world.y-surface+.28*(frost.g-.51));
    float glint=clamp((1.-tideline)*wet,.0,1.);
    float cover=smoothstep(.19,.79,up.y+.34*(drift.r-.51)+.27*(frost.g-.48)+.137*(grain.r-.5)+snowfall*.49);
    cover*=mix(.22,1.,tideline);
    vec3 basalt=mix(vec3(.066,.059,.058),vec3(.14,.143,.15),grain.r);
    basalt*=mix(vec3(.57),vec3(1.34),stratum)*(.61+.58*detail.b+.35*drift.g+vein*.11);
    vec3 crystal=vec3(.081,.217,.292)*(.37+.43*grain.r+stratum*.86);
    crystal=mix(crystal,vec3(.206,.415,.51),.36*vein+.26*frost.r);
    vec3 substrate=mix(crystal,basalt,clamp(mineral,.0,1.));
    vec3 cap=vec3(.643,.742,.821)*(.661+.37*drift.r+.23*frost.g+.07*stratum);
    vec3 result=mix(substrate,cap,cover)*(.78+.22*grain.b);
    result*=mix(1.,.57,glint);
    ALBEDO=clamp(mix(result,vec3(.279,.374,.42),.14*far_away),vec3(.008),vec3(.926));
    ROUGHNESS=clamp(mix(.419+.26*mineral,.86,cover)-glint*.23+.098*(frost.g-.5),.224,.927);
    SPECULAR=mix(.41,.29,cover);
    float grazing=1.-clamp(dot(VIEW,NORMAL),.0,1.);
    EMISSION=vec3(.024,.069,.093)*grazing*grazing*(1.-cover)*(1.-mineral);
    float bump=dot(stratum,vec3(.28,.51,.21))+.14*frost.b+.29*detail.b+.13*vein;
    vec3 sx=dFdx(VERTEX);
    vec3 sy=dFdy(VERTEX);
    vec3 tx=cross(sy,NORMAL);
    vec3 ty=cross(NORMAL,sx);
    float width=dot(sx,tx);
    vec3 slope=sign(width)*(dFdx(bump)*tx+dFdy(bump)*ty);
    vec3 relief=clamp(slope/max(.000001,abs(width)),vec3(-3.8),vec3(3.8));
    NORMAL=normalize(NORMAL-relief*mix(.115,.029,cover)*(1.-far_away*.81));
}