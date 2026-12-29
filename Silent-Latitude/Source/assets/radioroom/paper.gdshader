shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D page : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// Feed in metres, active line, committed horizontal extent (metres), archive press.
uniform vec4 telegraph=vec4(.0,-1.,-.09,.0);
uniform float flutter=.0;

void vertex(){
    float v=-UV.y;
    float x=UV.x-.5;
    float curl=smoothstep(.014,.107,v);
    VERTEX+=vec3(.0,.6,.8)*(curl*(.0021*x*x+.00073*flutter-.00023*cos(x*8.2)));
}

void fragment(){
    float x=(UV.x-.5)*.2;
    float y=UV.y+.020+telegraph.x;
    vec2 p=vec2(UV.x,y/.110);
    vec4 a=texture(grain,p*vec2(1.47,.82));
    vec4 b=texture(grain,p*vec2(4.72,2.62)+.42);
    vec3 ink=texture(page,p).rgb;
    vec2 stock=vec2(abs(x)-.094,mod(y+.0002,.0127)-.00635);
    float emboss=length(stock);
    // Actual die-cut feed holes, deckled edge and pressure loops.
    if(y<.00015+.00027*(a.g-.5)+.000094*(b.r-.5)||emboss<.00184){discard;}
    float row=floor((y-.020)/.00582+.5);
    float mask=1.-step(telegraph.y+.5,row);
    if(abs(row-telegraph.y)<.5){
        mask*=1.-smoothstep(telegraph.z-.000073,telegraph.z+.00007,x);
    }
    if(y<.01709||abs(x)>.089){mask=1.;}
    if(y>.06856&&x>.0375){mask=telegraph.w;}
    float fuzz=.7*(a.b-.5)+.3*(b.b-.5);
    float matte=.845+.071*a.r+.187*fuzz;
    matte*=1.-.037*smoothstep(.70,.918,b.g);
    matte*=1.-.092*exp(-375.*abs(.100-abs(x)));
    vec3 stock_color=vec3(.99,.946,.823)*matte;
    stock_color*=1.-.09*exp(-420.*abs(y-.0006))-.047*exp(-1089.*abs(.08995-abs(x)));
    stock_color*=.81+.19*smoothstep(.00181,.00232,emboss);
    // Ink collects on the compressed ridges of a carbon-ply form.
    float pitch=.000257;
    float lod=1.-smoothstep(.24,.69,fwidth(y)/pitch);
    float fibre=1.-.062*smoothstep(.63,.94,a.g)-.039*smoothstep(.69,.97,b.g);
    float dots=1.-.041*lod*pow(abs(cos(3.14159265*y/pitch)),6.);
    vec3 tint=mix(vec3(1.),ink,mask*fibre*dots);
    vec3 base=stock_color*tint;
    if(OUTPUT_IS_SRGB){base=stock_color*mix(vec3(1.),ink,mask*fibre*dots);}
    ALBEDO=base;
    EMISSION=base*.011;
    NORMAL=normalize(NORMAL-.053*vec3(dFdx(fuzz),dFdy(fuzz),.0));
    METALLIC=.0;
    ROUGHNESS=.833+.135*fuzz;
    SPECULAR=.166;
}
