shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool service = false;
uniform float payout = 0.0;

void fragment(){
    // UV.x is turns around the jacket. UV.y is centreline length from the drum.
    float along = UV.y - payout;
    float phase = UV.x * 6. + along * 31.25;
    float vis = 1. - smoothstep(.09,.69,fwidth(phase));
    float strands = sin(phase*6.283185);
    float wire = sin(6.283185*(26.*UV.x-along*159.));
    float abrasion = sin(48.*along + 6.283185*UV.x);
    vec3 normal = normalize(NORMAL);
    vec3 circum = normalize(TANGENT);
    vec3 col;
    if (service){
        float a=abs(fract(along*.5)-.5);
        float band=1.-smoothstep(.015,.020,a);
        float stripe=smoothstep(.025,.028,a)*(1.-smoothstep(.034,.037,a));
        col=vec3(.852,.148,.017)*(1.+.062*abrasion);
        col=mix(col,vec3(.047,.026,.018),band);
        col=mix(col,vec3(.673,.601,.398),stripe);
        ROUGHNESS=.432+.067*wire*vis;
        METALLIC=.073;
        EMISSION=col*.062;
    } else {
        col=vec3(.173,.214,.217)*(.873+.168*strands*vis+.086*wire*vis);
        normal=normalize(normal+circum*(strands*.326+wire*.074)*vis);
        ROUGHNESS=.331+.108*strands*vis;
        METALLIC=.781;
    }
    ALBEDO=OUTPUT_IS_SRGB?pow(col,vec3(.47))*.81:col;
    NORMAL=normal;
}
