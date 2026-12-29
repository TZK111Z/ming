shader_type spatial;
render_mode blend_mix,cull_back,depth_draw_never,diffuse_burley,specular_schlick_ggx;
uniform sampler2D glass_wear : filter_linear_mipmap_anisotropic,repeat_enable;
// Pressed acetate, retained by brass edges. The lettering is on a separate card.
void fragment(){
    vec2 corner=abs(UV-.5)*2.;
    float border=smoothstep(.914,.997,max(corner.x,corner.y));
    vec3 stain=texture(glass_wear,UV*vec2(.637,.221)+UV2.xy).rgb;
    vec3 scratch=texture(glass_wear,UV*vec2(2.917,1.769)+UV2.yx).rgb;
    float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
    float abrasion=smoothstep(.687,.946,scratch.g+stain.r*.097);
    float ridge=smoothstep(.622,.787,stain.r*.68+.32*scratch.r);
    ALBEDO=vec3(.206,.237,.211)*(.943+.372*ridge);
    METALLIC=.147;
    SPECULAR=.452;
    ROUGHNESS=.192+.287*ridge+.071*stain.g;
    NORMAL=normalize(NORMAL+vec3(dFdx(scratch.g),dFdy(scratch.g),0.)*.163);
    ALPHA=clamp(.027+.046*ridge+.132*abrasion+.081*border+.51*edge*edge,.025,.572);
}