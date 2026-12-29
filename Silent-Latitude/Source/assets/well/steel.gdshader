shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// UV2.x = finish + 16 * rigid motion class, UV2.y = edge wear.
// The four steel subassemblies share this material, including the reeving.
uniform sampler2D brine : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 controls = vec4(0.0,0.0,1.0,1.0); // rise in m, seconds, feed, warning pulse
uniform vec3 status = vec3(1.0,.197,.006);

varying vec3 forge;
varying float cable_s;
varying float rotor;
const float L0=-.139;
const float R_DRUM=.812;
const float PITCH=.074;

vec2 rot(vec2 p, float theta){
	float c=cos(theta),s=sin(theta);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
void vertex(){
	float group=floor((UV2.x+.5)/16.);
	float rise=controls.x;
	float drum=2.*rise/R_DRUM;
	float slide=PITCH*drum/TAU;
	vec3 p=VERTEX;
	float s=UV.y;
	if(group==1.){
		p.y+=rise;
		s-=rise;
	}else if(group==2. || group==3. || group==4.){
		vec2 o=vec2(L0,0.);
		float w=rise/.580;
		if(group==3.){
			o=vec2(12.104,-1.253);
			w=-2.*rise/.673;
		}
		if(group==4.){
			o=vec2(11.965,-3.904);
			w=-drum;
		}
		p.yz=rot(p.yz-o,w)+o;
		NORMAL.yz=rot(NORMAL.yz,w);
		if(group==2.) p.y+=rise;
	}else if(group==5.){
		vec2 o=vec2(sign(p.x)*3.3725,L0+sign(p.y-L0)*.247);
		float w=-sign(p.x)*rise/.143;
		p.xy=rot(p.xy-o,w)+o;
		NORMAL.xy=rot(NORMAL.xy,w);
		p.y+=rise;
	}else if(group==6.){
		float side=sign(p.z+3.94);
		vec2 o=vec2(L0+sign(p.y-L0)*.247,-3.94+side*.2385);
		float w=-side*rise/.122;
		p.yz=rot(p.yz-o,w)+o;
		NORMAL.yz=rot(NORMAL.yz,w);
		p.y+=rise;
	}else if(group==7. || group==8.){
		float attached=1.-step(1.,p.y);
		p.y+=attached*rise;
		s-=rise*(group==7. ? attached : 2.-attached);
	}else if(group==9.){
		p.x+=slide;
	}else if(group==10.){
		p.x+=slide*step(3.,-p.z);
		s-=2.*rise;
	}else if(group==11.){
		// Collapse only the spare turns after the live tangent on the drum.
		float over=max(0.,UV.y-20.-drum/TAU);
		float w=-drum-TAU*over;
		vec2 o=vec2(11.965,-3.904);
		p.yz=rot(p.yz-o,w)+o;
		NORMAL.yz=rot(NORMAL.yz,w);
		p.x-=over*PITCH;
		s=30.609+TAU*R_DRUM*(20.-UV.y+over);
	}else{
		s-=2.*rise;
	}
	rotor=dot(NORMAL.xz,vec2(cos(controls.y*6.4),sin(controls.y*6.4)));
	cable_s=s;
	forge=p;
	VERTEX=p;
}
void fragment(){
	float kind=mod(floor(UV2.x+.5),16.);
	float wear=UV2.y;
	vec2 coord=UV;
	vec3 base=COLOR.rgb;
	vec3 grain=texture(brine,coord*.739).rgb;
	vec3 fine=texture(brine,coord*3.157+vec2(.391,.732)).rgb;
	vec3 age=texture(brine,coord*vec2(.472,.115)).rgb;
	float grime=smoothstep(.397,.755,grain.r*.632+fine.r*.121+age.r*.247);
	float chip=smoothstep(.742,.914,grain.g*.82+fine.g*.18+wear*.192);
	float corrosion=smoothstep(.591,.731,age.r*.51+grain.r*.33+fine.g*.16);
	float pit=grain.b*.56+fine.b*.44;
	float steel=.096;
	float matte=.426+.235*grime+.32*(pit-.5);
	float bump=.165;
	vec3 emission=vec3(0.);
	vec3 rust=vec3(.149,.051,.014)*(.524+pit);
	vec3 bare=vec3(.145,.151,.16)*(.356+pit);
	float power=controls.z;
	if(kind==0. || kind==14. || kind==13.){
		base*=1.051-.36*grime+.63*(pit-.5);
		base=mix(base,mix(bare,rust,corrosion),chip);
		base=mix(base,rust,.184*corrosion);
		steel=mix(.102,.737,chip*(1.-corrosion));
		matte+=.145*corrosion-.088*chip;
	}else if(kind==1.){
		steel=.846-.458*corrosion;
		base*=1.081-.491*grime+.623*chip;
		base=mix(base,rust,.527*corrosion);
		matte+=-.144+.18*corrosion;
	}else if(kind==2.){
		steel=.021;
		matte=.531+.171*pit;
		base+=vec3(.016,.018,.019)*grime;
	}else if(kind==3.){
		// The strand phase is advanced by the length reeled past this point.
		vec2 lay=vec2(7.*coord.x+21.*cable_s,27.*coord.x-68.*cable_s);
		vec2 visible=vec2(1.)-smoothstep(vec2(.06),vec2(.62),fwidth(lay));
		vec2 cut=cos(TAU*lay)*visible;
		base*=max(.084,.725+.497*cut.x+.169*cut.y);
		base+=bare*max(0.,cut.x)*.277;
		pit+=cut.x*.49+cut.y*.16;
		steel=.723;
		matte=.272+grime*.209;
		bump=.546;
	}else if(kind==4.){
		base+=.121*vec3(.19,.56,.742)*pow(1.-max(.0,dot(VIEW,NORMAL)),2.);
		steel=.481;
		bump=.011;
		matte=.093;
	}else if(kind>=5. && kind<=8.){
		vec3 tint=base;
		float energy=kind==7.?2.475:2.046;
		if(kind==5.){
			tint=vec3(1.,.129,.009);
			energy=.147+controls.w*(1.92+4.18*pow(max(0.,rotor),5.));
		}else if(kind==6.){
			tint=status;
			energy=1.826+.875*controls.w;
		}
		bump=.008;
		steel=.081;
		matte=.176;
		base=tint*(.178+.231*power);
		emission=tint*(energy*power);
	}else if(kind==9.){
		vec3 ink=texture(marks,coord).rgb;
		float scratch=smoothstep(.762,.886,grain.g*.332+fine.g*.668);
		base*=mix(ink,bare,scratch)*(1.-.376*grime);
		steel=.083;
		matte=.517+grime*.199;
		bump=.039;
	}else if(kind==10.){
		vec2 st=coord*vec2(22.51,5.466);
		vec2 sep=abs(fract(st)-.5);
		vec2 aa=fwidth(st);
		vec2 edge=smoothstep(vec2(.356)-.5*aa,vec2(.421)+.5*aa,sep);
		float rib=max(edge.x,edge.y);
		rib=mix(rib,.373,smoothstep(.419,1.2,max(aa.x,aa.y)));
		pit+=rib*.71;
		base*=.162+1.172*rib;
		base=mix(base,rust,.172*corrosion);
		bump=.68;
		steel=.433;
		matte=.573;
	}else if(kind==12.){
		float mask=smoothstep(-.106,.067,controls.x+L0-forge.y);
		emission=mix(vec3(.009,.034,.045),status*1.731,mask)*power;
		base*=.127;
		matte=.226;
	}
	// A tidemark and condensed brine are confined to the well, below the coaming.
	float tide=forge.y+1.438+(age.b-.5)*.233+(grain.b-.5)*.11;
	float wet=(1.-smoothstep(.074,1.732,tide));
	float chalk=(1.-smoothstep(.061,.322,abs(tide-.095)));
	if(kind<4. || kind==9. || kind==10.){
		base*=mix(1.,.657,wet);
		base+=vec3(.09,.116,.106)*chalk*(.815-.779*corrosion);
		matte=mix(matte,.174+.109*grime,.828*wet);
	}
	vec3 grad=vec3(dFdx(pit),dFdy(pit),0.);
	NORMAL=normalize(NORMAL-grad*bump);
	if(OUTPUT_IS_SRGB){
		if(kind!=9.)base=.752*pow(max(vec3(.0),base),vec3(.518));
		emission=.53*pow(max(vec3(0.),emission),vec3(.788));
	}
	ALBEDO=max(vec3(.001),base);
	ROUGHNESS=clamp(matte,.061,.959);
	METALLIC=clamp(steel,.0,.93);
	EMISSION=emission;
}
