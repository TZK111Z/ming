shader_type spatial;
// Film-local crew finish. Ceiling and dashboard light patterns are reflected in the original visor geometry.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D brine : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stencils : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cast_labels : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 number_offset = vec2(0.);
// x = current to lamps, y = strobe, z = overload, w = hit feedback.
uniform vec4 livery : source_color = vec4(1.,1.,1.,0.);
uniform vec4 power = vec4(1.,0.,0.,0.);
uniform vec3 status_color = vec3(1.,.33,.008);
uniform vec3 optic_color = vec3(1.,.008,.003);

uniform float bench_power = .0;
uniform mat4 bridge;
float pane(vec2 p,vec2 ext,float edge){
	vec2 d=abs(p)-ext;
	return 1.-smoothstep(-edge,edge,max(d.x,d.y));
}
float bar(float a,float period,float w){
	float d=abs(fract(a/period)-.5);
	return smoothstep(w,w+.052,d);
}
vec3 bridge_glass(vec3 origin,vec3 ray){
	vec3 radiance=vec3(.0);
	float horizon=exp(-abs(ray.y)*6.3);
	vec3 sky=vec3(.127,.274,.376)*(.688+.633*horizon);
	float side=sign(ray.x);
	vec2 p=origin.zy+ray.zy*(1.586-origin.x*side)/max(abs(ray.x),.134);
	float a=pane(p-vec2(.063,2.749),vec2(2.48,.468),.067)*step(.16,abs(ray.x));
	a*=bar(p.x+.193,1.067,.044);
	radiance+=sky*a;
	vec2 f=origin.xy+ray.xy*(2.82+origin.z)/max(.119,-ray.z);
	float gate=step(.158,-ray.z);
	float panes=pane(f-vec2(.0,2.797),vec2(1.434,.49),.083)*bar(f.x+.529,1.058,.042);
	radiance+=sky*panes*gate;
	f=origin.xy+ray.xy*(2.284+origin.z)/max(.118,-ray.z);
	p=vec2(f.x-.103,f.y-2.222);
	float acryl=pane(p,vec2(1.064,.094),.031)*bar(p.x,.419,.119);
	float gauge=.363+.533*pane(vec2(abs(fract(p.x/.419)-.5)-.239,p.y+.013),vec2(.063,.042),.028);
	radiance+=vec3(.096,.642,.738)*acryl*gate*gauge*(.763+.233*bench_power);
	vec2 aft=origin.xy+ray.xy*(2.452-origin.z)/max(.1,ray.z);
	gate=step(.148,ray.z);
	radiance+=vec3(.09,.248,.287)*pane(aft-vec2(.025,2.691),vec2(.36,.209),.066)*gate;
	radiance+=vec3(.474,.181,.077)*gate*pane(aft-vec2(.0,2.61),vec2(1.535,.718),.147)*.321;
	vec2 lamps=origin.xz+ray.xz*(3.192-origin.y)/max(.122,ray.y);
	lamps.x=abs(lamps.x)-.948;
	float white=pane(lamps-vec2(.0,-1.826),vec2(.058,.334),.042);
	white+=pane(lamps-vec2(.0,1.084),vec2(.058,.334),.043);
	white+=pane(lamps-vec2(.0,2.054),vec2(.058,.334),.043);
	float warm=pane(lamps-vec2(.0,-.856),vec2(.063,.331),.041);
	radiance+=(white*vec3(.382,.803,.922)+warm*vec3(1.072,.608,.332))*step(.146,ray.y);
	return radiance;
}

void fragment() {
	float kind = floor(UV2.x*16.);
	vec2 coord = UV;
	float wear = UV2.y;
	vec3 salt = texture(brine, coord).rgb;
	vec3 fine = texture(brine, coord * 3.29 + vec2(.688,.277)).rgb;
	vec3 sign_art = texture(stencils,coord).rgb;
	if(kind>12.5 && kind<14.5) {
		vec2 tag_uv=coord;
		if(kind>13.5) tag_uv+=number_offset;
		sign_art=texture(cast_labels,tag_uv).rgb;
		kind=9.;
	}
	vec3 base = COLOR.rgb;
	if ((kind<.5 && base.r>1.72*base.g && base.g>1.95*base.b) || kind==10.) {
		vec3 tint = OUTPUT_IS_SRGB ? pow(livery.rgb,vec3(2.2)) : livery.rgb;
		base = mix(base,tint*(base.r*1.59),livery.a);
	}
	if (kind==10.) { kind=3.; }
	float grime = smoothstep(.42,.84, salt.r*.85+fine.r*.15);
	float scar = smoothstep(.75,.9,salt.g+wear*.184);
	float pitting = salt.b*.7 + fine.b*.30;
	float corrosion = smoothstep(.63,.77,salt.r*.66+fine.r*.18+salt.g*.16);
	float rough = .448 + grime*.26 + (pitting-.5)*.25;
	float metal = .095;
	float bump = .095;
	vec3 glow = vec3(0.);
	vec3 undercoat = vec3(.093,.104,.108)*(pitting+.62);
	vec3 oxidized = vec3(.138,.047,.013)*(.56+pitting);
	if (kind<.5) {
		base *= 1.055 - .41*grime + (pitting-.5)*.54;
		base = mix(base,mix(undercoat,oxidized,corrosion),scar);
		base = mix(base, oxidized,corrosion*.167);
		metal = mix(.08,.83,scar*(1.-corrosion));
		rough += corrosion*.18-scar*.09;
	} else if(kind<1.5) {
		metal = .83 - .56*corrosion;
		base *= 1.04-.46*grime+scar*.51;
		base = mix(base,oxidized, corrosion*.63);
		rough += -.145+corrosion*.17;
	} else if(kind<2.5) {
		metal = .01;
		rough = .56 + pitting*.22;
		base += vec3(.014,.016,.016)*grime*grime;
	} else if(kind<3.5) {
		metal = 0.;
		rough = .71+pitting*.19;
		float weave = sin(coord.x*1660.) * sin(coord.y*1730.);
		float visible = 1.-smoothstep(.0003,.0015,length(fwidth(coord)));
		pitting += .095 * weave * visible;
		bump = .22;
		base *= 1. + .39*(pitting-.5)-grime*.24;
	} else if(kind<4.5) {
		metal = .53;
		bump = .009;
		rough = .261+grime*.123;
		float fres = 1.-clamp(dot(VIEW,NORMAL),0.,1.);
		base += .18*vec3(.27,.62,.86)*pow(fres,2.);
	} else if(kind<8.5) {
		vec3 color = base;
		float brightness = 1.65;
		if(kind<5.5) {
			color = optic_color;
			brightness = 3.2 + power.z*1.45;
		} else if(kind<6.5) {
			color = status_color;
			brightness = 1.67 + 1.49*power.y;
		}
		metal = .18;
		rough = .283;
		bump = .001;
		base = color*(.11+.32*power.x);
		glow = color * brightness * power.x;
	} else if (kind>11.5) {
		// A laminated visor picks up the sky and wet-surface glints.
		float facing = clamp(dot(VIEW,NORMAL),0.,1.);
		vec3 r = reflect(-VIEW,NORMAL);
		vec3 world_ray=mat3(INV_VIEW_MATRIX)*r;
		vec3 world_origin=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float horizon = smoothstep(-.34,.12,world_ray.y);
		float reflectivity = .36+.64*pow(1.-facing,2.);
		rough = .241+.118*grime+.068*scar;
		metal = .43;
		bump = .012;
		base *= .42+horizon*.71;
		base += reflectivity * vec3(.046,.116,.148)*(.23+horizon);
		glow+=bridge_glass((bridge*vec4(world_origin,1.)).xyz,mat3(bridge)*world_ray)*(.584+.627*reflectivity)*(.716+.422*fine.b-.224*grime);
		if (kind>14.5) {
			// The last millimetres of a heated rescue visor ice over next to the silicone seal.
			float rim = smoothstep(.14,.91,wear);
			float rime = rim * smoothstep(.49,.781,pitting*.28+salt.r*.47+fine.g*.25);
			float scratch = smoothstep(.852,.95,salt.g+wear*.094);
			float film = .133*rime+.047*scratch;
			base=mix(base,vec3(.399,.517,.561),film);
			rough=.251+.116*grime+.19*rime+.267*scratch;
			metal=.448;
			bump=.012+.054*rime;
		}
	} else if(kind>10.5) {
		rough = .325 + grime*.26;
		metal = .27;
		base *= .93-grime*.17;
		glow = base*.124*pow(clamp(dot(VIEW,NORMAL),0.,1.),4.);
	} else {
		metal = .048;
		rough = .54+grime*.25;
		base *= mix(sign_art,undercoat,smoothstep(.72,.865,fine.g*.54+salt.g*.46));
		base *= 1. - .42*grime;
		bump = .026;
	}
	vec3 grad = vec3(dFdx(pitting),dFdy(pitting),0.);
	// Microscopic surface relief in view space, robust at grazing angles.
	NORMAL = normalize(NORMAL - grad*bump);
	// The Compatibility renderer shades in sRGB, while this mesh stores linear vertex colors.
	if (OUTPUT_IS_SRGB) {
		if (kind!=9.) {
			base = .731*pow(max(vec3(0.),base),vec3(.514));
		}
		glow=.49*pow(max(vec3(0.),glow),vec3(.815));
	}
	ALBEDO = max(vec3(.002),base);
	EMISSION = glow + vec3(1.,.47,.163)*power.w*.56;
	SPECULAR = .279;
	METALLIC = clamp(metal,0.,1.);
	ROUGHNESS = clamp(rough,.271,.97);
}
