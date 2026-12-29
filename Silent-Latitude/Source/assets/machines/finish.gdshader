shader_type spatial;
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
		rough = .078+grime*.123;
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
		rough = .2;
		bump = .001;
		base = color*(.11+.32*power.x);
		glow = color * brightness * power.x;
	} else if (kind>11.5) {
		// A laminated visor picks up the sky and wet-surface glints.
		float facing = clamp(dot(VIEW,NORMAL),0.,1.);
		vec3 r = reflect(-VIEW,NORMAL);
		float horizon = smoothstep(-.34,.12,r.y);
		float reflectivity = .36+.64*pow(1.-facing,2.);
		rough = .092+.118*grime+.068*scar;
		metal = .79;
		bump = .012;
		base *= .42+horizon*.71;
		base += reflectivity * vec3(.073,.157,.246)*(.28+horizon);
		if (kind>14.5) {
			// The last millimetres of a heated rescue visor ice over next to the silicone seal.
			float rim = smoothstep(.14,.91,wear);
			float rime = rim * smoothstep(.49,.781,pitting*.28+salt.r*.47+fine.g*.25);
			float scratch = smoothstep(.852,.95,salt.g+wear*.094);
			float film = .133*rime+.047*scratch;
			base=mix(base,vec3(.399,.517,.561),film);
			rough=.109+.116*grime+.19*rime+.267*scratch;
			metal=.717;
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
	METALLIC = clamp(metal,0.,1.);
	ROUGHNESS = clamp(rough,.055,.97);
}






