shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Painted steel, rolled metal, seals, chrome, glass, several powered lens groups.
// The palette is attached to the moving surface. No built-in clock touches playback.
uniform sampler2D brine : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plates : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// supplied power, warning, pulse, hydraulic stroke
uniform vec4 drive=vec4(1.,0.,.1,0.);
void fragment() {
    float kind=floor(16.*UV2.x);
    float edge=UV2.y;
    vec3 salt=texture(brine, UV).rgb;
    vec3 pit=texture(brine, UV*4.38+vec2(.046,.619)).rgb;
    vec3 stain=texture(brine, UV*.417+vec2(.29,.388)).rgb;
    vec3 label=texture(plates, UV).rgb;
    vec3 base=COLOR.rgb;
    float dirt=smoothstep(.448,.819,.68*salt.r+.19*pit.r+.13*stain.r);
    float damage=smoothstep(.76,.89,salt.g+.163*edge+.13*(pit.g-.47)+.104*(stain.g-.5));
    float ox=smoothstep(.563,.845,.586*salt.r+.202*pit.g+.212*stain.g);
    float grain=(salt.b-.5)*.62+(pit.b-.5)*.38;
    float rough=.441+.201*dirt+.083*ox+.247*grain;
    float metal=.103;
    float bump=.246;
    vec3 steel=vec3(.087,.095,.099)*(1.03+grain*.767);
    vec3 rust=vec3(.17,.061,.019)*(.921+.819*grain);
    vec3 glow=vec3(.0);
    vec3 caution=mix(vec3(1.,.384,.007),vec3(1.,.013,.002),drive.y);
    float edge_aa=min(.441,fwidth(UV.x+UV.y));
    if(kind<.5 || (kind>9.5 && kind<11.5)){
        if(kind>9.5){
            float cycle=abs(fract(UV.x+UV.y)-.5);
            float shade=smoothstep(.244-edge_aa*.5,.244+edge_aa*.5+.0001,cycle);
            base=mix(vec3(.012,.017,.021),kind<10.5?vec3(.823,.439,.023):vec3(.516,.547,.524),shade);
        }
        base*=1.078-.391*dirt+.533*grain-.168*ox;
        base=mix(base,mix(steel,rust,ox),damage);
        base=mix(base,rust,.24*ox);
        rough+=.038-.165*damage+.17*ox;
        metal=.085+.687*damage*(1.-ox);
    }else if(kind<1.5){
        metal=.812-.476*ox;
        rough+=-.138+ox*.102;
        base*=1.+grain*.489-.431*dirt+damage*.433;
        base=mix(base,rust,.617*ox);
    }else if(kind<2.5){
        rough=.693+.135*grain;
        base=base*(1.+grain*.287-.197*dirt)+.012*dirt;
        metal=.0;
    }else if(kind<3.5){
        base*=1.+grain*.224-.191*dirt;
        rough=.193+.053*grain+.162*dirt;
        bump=.047;
        metal=.862;
    }else if(kind<4.5){
        base+=vec3(.12,.193,.243)*pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
        metal=.397;
        rough=.126+.087*dirt;
        bump=.02;
    }else if(kind>8.5 && kind<9.5){
        base*=label;
        base*=1.+grain*.317-.207*dirt;
        base=mix(base,steel,.63*damage);
        rough=.488+.192*ox;
        bump=.084;
    }else{
        vec3 e=base;
        float gain=1.;
        if(kind>14.5){
            e=mix(vec3(1.,.157,.0),caution,drive.y);
            gain=.386+drive.y*(1.89+2.64*drive.z);
        }else if(kind>13.5){
            e=caution;
            gain=.19+drive.y*(.986+2.46*drive.z);
        }else if(kind>12.5 || (kind>5.5 && kind<6.5)){
            e=caution;
            gain=.667+drive.y*(2.63+3.81*drive.z);
        }else if(kind>11.5){gain=1.123;}
        else if(kind>7.5){gain=2.62-drive.y*1.229;}
        else if(kind>6.5){gain=.921;}
        else{e=caution;gain=1.8+drive.y*2.16;}
        base=e*(.153+.271*drive.x);
        glow=e*(gain*drive.x);
        rough=.218;
        metal=.145;
        bump=.019;
    }
    NORMAL=normalize(NORMAL-bump*vec3(dFdx(grain),dFdy(grain),0.));
    if(OUTPUT_IS_SRGB){
        if(kind<8.5 || kind>9.5){base=.794*pow(max(vec3(.0),base),vec3(.521));}
        glow=.485*pow(max(vec3(.0),glow),vec3(.788));
    }
    ALBEDO=max(base,vec3(.001));
    ROUGHNESS=clamp(rough,.082,.979);
    SPECULAR=.437;
    METALLIC=clamp(metal,.0,1.);
    EMISSION=glow;
}