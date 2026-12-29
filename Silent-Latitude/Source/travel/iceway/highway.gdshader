shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;

uniform sampler2D shingle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D windpack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool bridge = false;
uniform float wind = .27;
uniform float age = .0;
// X,Z coordinate and clockwise heading. Used for the contact patch under the tracks.
uniform vec4 carrier = vec4(0.,0.,1.,0.);
varying vec3 world;
varying vec3 face;
varying vec4 pour;
varying vec2 survey;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    face = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    pour = COLOR;
    survey = UV2;
}

float ribbon(float x,float half_width,float soft) {
    return 1.-smoothstep(half_width-soft,half_width+soft,abs(x));
}

void fragment() {
    vec2 p=world.xz;
    float range_m=length(CAMERA_POSITION_WORLD-world);
    float near_field=1.-smoothstep(23.,65.,range_m);
    float middle=1.-smoothstep(84.,266.,range_m);
    // The same meandering axes are used by the road survey, turnouts and detours.
    float lip=survey.y;
    vec4 wide=texture(windpack,p*.0126);
    mat2 turn=mat2(vec2(.834,-.551),vec2(.551,.834));
    vec4 crest=texture(windpack,turn*p*.0478);
    vec4 micro=texture(windpack,p*.264);
    vec4 stone=texture(shingle,turn*p*.246);
    float dunes=(wide.b-.48)*.42+(crest.a-.49)*.56;
    float flecks=micro.g*.53+crest.g*.37+stone.b*.26-.47;
    float lane=1.-smoothstep(-.94,.29,lip+dunes+.62*flecks);
    float sweeps=(sin(UV.y*.085)+sin(UV.y*.0348))*.19;
    float d=min(abs(UV.x+sweeps),abs(UV.x-survey.x+sweeps));
    float old=min(abs(UV.x-.36-sweeps*.65),abs(UV.x-survey.x-.36-sweeps*.65));
    float rt=abs(d-.868);
    float wash=ribbon(rt,.274,.083)*.92+ribbon(old-.899,.261,.12)*.38;
    wash*=lane*(.43+.52*wide.r+.31*micro.g);
    float offset=fract((UV.y+abs(rt-.141)*.32+sin(d*22.)*.0014)*7.45);
    float groove=ribbon(offset-.5,.148,.069)*ribbon(rt,.255,.051);
    groove+=ribbon(rt-.169,.019,.01)*.43;
    groove*=near_field*lane*clamp(micro.g*1.37,.0,1.);
    float pad=smoothstep(.07,.87,pour.b+flecks*.41);
    float slate=smoothstep(.41,.92,(1.-face.y)*.96+pour.a*.91+wide.g*.26);
    float shoulder=smoothstep(-1.35,-.15,lip);
    float grit=clamp(pour.r*(.67+lane*.45)+flecks*.294+.62*slate-.29*shoulder,.0,1.);
    float marble=smoothstep(.08,.92,grit+.53*(stone.a-.46)+.39*(wide.g-.46));
    float ice=clamp(pour.g*(.92+flecks*.51)+.12*wash,.0,1.)*lane;
    float wet=ice*smoothstep(.26,.74,crest.r+.41*micro.r-.13*stone.a);
    float edge=clamp(wash*.47+groove*.34,.0,.74);
    float press=clamp(lane*(.58+.29*wide.r)+edge*.28,.0,1.);
    vec3 powder=mix(vec3(.698,.793,.848),vec3(.402,.501,.559),press);
    powder*=.687+.446*wide.r+.17*crest.b+.18*flecks;
    powder*=.91+.146*(1.-smoothstep(-.03,1.16,lip));
    powder*=1.-edge*.612;
    vec3 ballast=mix(vec3(.067,.06,.055),vec3(.306,.264,.212),stone.b);
    ballast*=.43+stone.a*.62+.63*crest.g-.16*wash;
    ballast=mix(ballast,vec3(.069,.077,.08)*(.56+.79*stone.b),slate*.94);
    vec3 concrete=vec3(.21,.238,.25)*(.566+.6*micro.g+.28*stone.b);
    vec3 ground=mix(powder,ballast,marble);
    ground=mix(ground,concrete,pad*.71*(1.-slate));
    // Thin water-filled depressions above blue ice.
    vec3 dark_ice=vec3(.084,.19,.25)*(.74+.24*crest.g+.26*stone.b);
    ground=mix(ground,dark_ice,ice*(.284+.51*wet));
    float hardness=clamp(.86-.18*marble-.26*wet-.24*ice-.106*edge+.14*(stone.b-.41),.106,.924);
    float metallic=.013;
    if(bridge) {
        vec2 vt=vec2(UV.x,-UV.y);
        vec3 metal=texture(steel,vt*.284).rgb;
        float crack=ribbon(fract(UV.y*.25+.5)-.5,.006,.0047);
        float shield=ribbon(abs(UV.x-survey.x)-3.63,.107,.013);
        float hazard=smoothstep(.425,.46,fract(.34*UV.y+.47*abs(UV.x-survey.x)));
        vec3 deck=mix(vec3(.09,.127,.138),metal,.6)*(.72+.41*stone.b);
        deck=mix(deck,mix(vec3(.067,.08,.093),vec3(.72,.368,.064),hazard),shield*.89);
        float glaze=smoothstep(.39,.9,.41*crest.r+.41*wide.g+.59*micro.r+shoulder*.48-edge*.26);
        ground=mix(deck,powder,glaze*.73)*(1.-crack*near_field*.73);
        hardness=mix(.382,.659,glaze)-ice*.107;
        metallic=.39*(1.-glaze);
    }
    // Subtle windswept powder moves independently of road coordinates.
    float lifted=wind*smoothstep(.21,.96,wind)*middle;
    vec2 streak_at=p*vec2(.016,.174)-vec2(.087,.067)*age*(.58+wind);
    float drift=smoothstep(.51,.847,texture(windpack,streak_at).a+wide.g*.135);
    ground=mix(ground,powder*1.15,lifted*drift*.207*(1.-marble*.8));
    vec2 around=p-carrier.xy;
    vec2 footprint=vec2(dot(around,carrier.zw),dot(around,vec2(-carrier.w,carrier.z)));
    float shade=ribbon(footprint.x,1.38,.69)*ribbon(footprint.y,2.26,.91);
    float sole=ribbon(abs(footprint.x)-.857,.333,.138)*ribbon(footprint.y,1.731,.353);
    float ao=(1.-.48*shade)*(1.-.48*sole);
    ALBEDO=clamp(ground*ao,vec3(.014),vec3(.952));
    AO=mix(.79,1.,stone.a)*ao;
    ROUGHNESS=hardness;
    SPECULAR=.23+.25*wet+.129*ice;
    METALLIC=metallic;
    // Blend a footprint normal and the faceted aggregate, reducing relief with distance.
    vec2 grit_gradient=(stone.rg-.5)*mat2(vec2(.834,-.551),vec2(.551,.834));
    vec3 grad=vec3(grit_gradient.x,0.,grit_gradient.y);
    float gain=mix(.138,.81,marble)*(1.-.74*wet)*middle;
    vec3 n=normalize(face+grad*gain);
    vec3 nx=dFdx(VERTEX);
    vec3 ny=dFdy(VERTEX);
    vec3 tx=cross(ny,NORMAL);
    vec3 ty=cross(NORMAL,nx);
    float det=dot(nx,tx);
    float height=.034*crest.r+.019*micro.r-.012*wash-.008*groove;
    vec3 tangent=sign(det)*(dFdx(height)*tx+dFdy(height)*ty)/max(.000001,abs(det));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz-clamp(tangent,vec3(-.47),vec3(.47))*near_field);
}
