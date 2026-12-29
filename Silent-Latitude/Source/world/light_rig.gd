extends Node3D

const Plan=preload("plan.gd")
const COLORS := {
	"warm":Color("ffcb8f"), "sodium":Color("ff9144"), "amber":Color("ffa75e"),
	"cold":Color("c7e6ff"), "work":Color("ffe0ae"), "clean":Color("d3fffa"),
	"red":Color("ff4220"), "blue":Color("428cff"), "green":Color("45ffab"),
	"cyan":Color("53e5ff"), "pale":Color("f0f5e4"), "safe":Color("82ffce")
}
const PANORAMA=preload("res://assets/surfaces/polar_sky.png")

var sky: Sky
var env: Environment
var sun: DirectionalLight3D
var eyes: WorldEnvironment
var setup_key: String
var enable_volume := true
var quality:=2
var bank: Array[Dictionary]=[]
var base_exposure:=1.0
var adapt:=0.0
var intensity:=1.0
var exterior:=0.0
var spec: Plan
var last_rank:=Vector3(1000,1000,1000)
var reshuffle:=0.0
var clock:=0.0
var flash:=0.0
var light_state:Dictionary={}
var ambient_boost:=1.0
var scope:=1.0


# Only the luminous surfaces are mutable. Every controlled circuit gets its
# own material, while all identical fixtures within it are still batched.
var circuits:Dictionary={}
var local_ceilings:Dictionary={}
var active_switches:Dictionary={}

func circuit(key:String,info:Dictionary)->void:
	circuits[key]={"trigger":info.relight,"delay":info.get("lag",.0),"step":.0,
		"standby":info.get("standby",.021),"seconds":info.get("rise",.88),"surfaces":[]}
	light_state[key]=info.get("standby",.021)

func push_ceiling(library,zone:String,kind:String,p:Vector3) -> void:
	if not zone in circuits or kind=="ceiling_void":
		library.model(kind,p)
		return
	var tag:=zone+"/"+kind
	if not local_ceilings.has(tag):
		var set0:=[]
		for part in library.geometry(kind):
			var mesh:Mesh=part[0].duplicate()
			for j in mesh.get_surface_count():
				var orig:Material=mesh.surface_get_material(j)
				if not orig is BaseMaterial3D or not orig.emission_enabled:continue
				var bulb:BaseMaterial3D=orig.duplicate()
				circuits[zone].surfaces.append([bulb,bulb.emission_energy_multiplier,bulb.albedo_color])
				mesh.surface_set_material(j,bulb)
			set0.append([mesh,part[1]])
		local_ceilings[tag]=set0
	for part in local_ceilings[tag]:
		library.push(part[0],Transform3D(Basis.IDENTITY,p)*part[1])

func _circuits(dt:float)->void:
	for zone in circuits:
		var state:Dictionary=circuits[zone]
		var on:bool=active_switches.get(state.trigger,false)
		var end:float=state.delay+state.seconds
		var next:float=end if on else 0.
		if state.step==next and dt>0.:continue
		state.step=next if dt<=0. else move_toward(state.step,next,dt)
		var fraction:=smoothstep(float(state.delay),end,float(state.step))
		light_state[zone]=lerpf(float(state.standby),1.,fraction)
		for pair in state.surfaces:
			var bulb:BaseMaterial3D=pair[0]
			bulb.emission_energy_multiplier=float(pair[1])*fraction
			bulb.albedo_color=Color("4e595c").lerp(pair[2],fraction)

func build(plan: Plan, tier := 2) -> void:
	spec=plan
	setup_key=plan.preset
	quality=tier
	eyes=WorldEnvironment.new()
	env=Environment.new()
	eyes.environment=env
	add_child(eyes)
	env.background_mode=Environment.BG_SKY
	sky=Sky.new()
	var sphere:=ShaderMaterial.new()
	sphere.shader=preload("horizon.gdshader")
	sphere.set_shader_parameter("panorama",PANORAMA)
	sphere.set_shader_parameter("sky_power",1.18)
	sky.sky_material=sphere
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky=sky
	env.sky_rotation=Vector3(0,-.61,0)
	env.background_energy_multiplier=1.0
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color=Color("839cbb")
	env.ambient_light_sky_contribution=.82
	env.ambient_light_energy=.41
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.01
	env.tonemap_white=4.1
	env.ssao_radius=.94
	env.ssao_intensity=2.86
	env.ssao_power=1.47
	env.ssao_detail=.72
	env.ssao_light_affect=.34
	env.ssao_sharpness=.94
	env.ssil_radius=2.86
	env.ssil_intensity=.74
	env.ssr_max_steps=60
	env.ssr_depth_tolerance=.18
	env.ssr_fade_in=.21
	env.ssr_fade_out=1.65
	env.adjustment_enabled=true
	env.adjustment_brightness=1.012
	env.adjustment_contrast=1.046
	env.adjustment_saturation=.92
	env.glow_intensity=.69
	env.glow_strength=.92
	env.glow_bloom=.018
	env.glow_hdr_threshold=1.16
	env.glow_hdr_scale=1.6
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i,[.0,.08,.21,.26,.19,.11,.07][i])
	env.fog_enabled=true
	env.fog_light_color=Color("738999")
	env.fog_light_energy=.65
	env.fog_sun_scatter=.28
	env.fog_density=.0019
	env.fog_sky_affect=.15
	env.volumetric_fog_density=.009
	env.volumetric_fog_albedo=Color("a0b0c2")
	env.volumetric_fog_anisotropy=.48
	env.volumetric_fog_length=58
	env.volumetric_fog_ambient_inject=.29
	env.volumetric_fog_temporal_reprojection_amount=.9
	sun=DirectionalLight3D.new()
	sun.light_color=Color("adcfff")
	sun.light_energy=.91
	sun.light_indirect_energy=.28
	sun.light_specular=.62
	sun.light_volumetric_fog_energy=.22
	sun.light_angular_distance=.49
	sun.directional_shadow_max_distance=76
	sun.directional_shadow_fade_start=.78
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=1.1
	sun.shadow_bias=.04
	sun.rotation_degrees=Vector3(-29,-126,0)
	if plan.preset in ["weather","amber","glacier"]:
		var dusk:bool=setup_key=="amber"
		var night:bool=setup_key=="glacier"
		sphere.set_shader_parameter("sky_power",.606 if night else 1.39 if dusk else 1.26)
		sphere.set_shader_parameter("sky_tint",Color("9aaed1") if night else Color("ffdbc3") if dusk else Color("f1f8ff"))
		env.sky_rotation=Vector3(0.,-.77 if night else .58 if dusk else -.91,.0)
		env.ambient_light_sky_contribution=.73
		env.ambient_light_color=Color("8ba4bd") if night else Color("94a7b7")
		env.fog_light_color=Color("7891a4") if night else Color("d7bcab") if dusk else Color("899eae")
		env.fog_light_energy=.51 if night else 1.007 if dusk else .776
		env.volumetric_fog_anisotropy=.397
		sun.light_color=Color("93baff") if night else Color("ffcc99") if dusk else Color("d1e3ff")
		sun.light_energy=.443 if night else 1.32 if dusk else .894
		sun.rotation_degrees=Vector3(-21.,-116.,.0) if night else Vector3(-18.42,131.,.0) if dusk else Vector3(-26.,-126.,.0)
		sun.directional_shadow_max_distance=114.
		sun.light_volumetric_fog_energy=.147 if not dusk else .216
	add_child(sun)
	set_detail(quality)
	for info in plan.sections.values():
		if info.has("relight"):circuit(info.key,info)
	for t in plan.cells.values():
		if t.automatic: _automatic(t)
	for l in plan.lamps: fixture(l)

func set_detail(tier: int) -> void:
	quality=tier
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	env.ssao_enabled=quality>=1 and forward
	env.ssil_enabled=quality>=3 and forward
	env.ssr_enabled=quality>=2 and forward
	env.glow_enabled=quality>=1
	enable_volume=quality>=2 and forward
	env.volumetric_fog_enabled=enable_volume
	sun.shadow_enabled=quality>=1
	last_rank=Vector3(99999,99999,99999)

func _automatic(tile: Dictionary) -> void:
	var p: Vector3=spec.point(tile.cell)
	var h: float=tile.height
	if spec.ceiling_kind(tile)=="ceiling_void":return
	var freq := 2 if spec.tags[tile.key].size()>3 else 1
	var wide: bool=h>=7
	var energy: float=(1.16 if freq==1 else 1.68)*tile.brightness
	var radius:=7.3
	if wide:
		energy*=4.7
		radius=13.4
	var data: Dictionary={
		"p":p+Vector3(0,h-.61,0), "tint":tile.tint,"power":energy, "range":radius,
		"zone":tile.key,"shadow":true,"flicker":tile.style=="blackout" and posmod(tile.cell.y+tile.cell.x,3)==1
	}
	fixture(data)

func fixture(specs: Dictionary) -> Light3D:
	var spot: bool=specs.has("cone")
	var lamp: Light3D
	if spot:
		var cone:=SpotLight3D.new()
		cone.spot_angle=specs.cone
		cone.spot_range=specs.range
		cone.spot_attenuation=specs.get("falloff",1.25)
		cone.spot_angle_attenuation=specs.get("softness",1.1)
		lamp=cone
	else:
		var omni:=OmniLight3D.new()
		omni.omni_range=specs.range
		omni.omni_attenuation=specs.get("falloff",1.4)
		lamp=omni
	lamp.position=specs.p
	lamp.light_color=specs.get("color",COLORS.get(specs.tint,COLORS.cold))
	lamp.light_energy=specs.power
	lamp.light_size=specs.get("size",.14)
	lamp.light_specular=specs.get("specular",.73)
	lamp.light_volumetric_fog_energy=specs.get("haze",.93)
	lamp.shadow_enabled=false
	lamp.shadow_normal_bias=.7
	lamp.shadow_bias=.047
	lamp.shadow_blur=1.3
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=specs.get("distance",29.0)
	lamp.distance_fade_length=8.0
	lamp.distance_fade_shadow=19.0
	add_child(lamp)
	if spot:
		var aim: Vector3=specs.get("aim",Vector3.DOWN)
		lamp.basis=Basis.looking_at(aim,Vector3.BACK if absf(aim.normalized().y)>.985 else Vector3.UP)
	var loc:=Plan.cell_of(specs.p)
	var zone: String=specs.get("zone",spec.cells.get(loc,{}).get("key",""))
	bank.append({
		"light":lamp,"p":specs.p,"power":float(specs.power),"shadow":bool(specs.get("shadow",true)),
		"flicker":bool(specs.get("flicker",false)),"zone":zone,"score":0.0,"color":lamp.light_color,
		"seed":sin(specs.p.x*3.9+specs.p.z*17.48)*32,"on":true
	})
	return lamp

func refresh(position_3d: Vector3,dt: float,reduced:=false) -> void:
	clock+=dt
	if not circuits.is_empty():_circuits(dt)
	reshuffle-=dt
	var cell:=Plan.cell_of(position_3d)
	var tile: Dictionary=spec.cells.get(cell,{})
	var zone: String=tile.get("key","")
	var out: bool=tile.get("open",spec.climate not in ["interior","submerged"])
	var wanted:=1.0 if out else .0
	exterior=wanted if dt<=0 else lerpf(exterior,wanted,1-exp(-dt*2.6))
	env.tonemap_exposure=base_exposure*lerpf(1.09,1.14,exterior)
	env.ambient_light_energy=lerpf(.26,.69,exterior)*ambient_boost
	env.fog_density=lerpf(.00197,.00471 if spec.climate=="upland" else .00652,exterior)*spec.weather_scale
	if enable_volume:
		env.volumetric_fog_density=lerpf(.007,.0092 if spec.climate=="upland" else .017,exterior)*spec.weather_scale
	if (last_rank.distance_squared_to(position_3d)>1.95 and reshuffle<=0) or dt<=0:
		reshuffle=.21
		last_rank=position_3d
		var candidates: Array=[]
		for data in bank:
			var dist: float=position_3d.distance_squared_to(data.p)
			data.on=dist<1580.0
			data.light.visible=data.on
			if data.shadow and dist<442 and quality>0:
				data.score=dist*(.28 if data.zone==zone else 1.0)
				candidates.append(data)
			else: data.light.shadow_enabled=false
		candidates.sort_custom(func(a,b): return a.score<b.score)
		var max_shadows: int=[0,2,4,7][clampi(quality,0,3)]
		for j in candidates.size():
			candidates[j].light.shadow_enabled=j<max_shadows
	for data in bank:
		if not data.on: continue
		var energy: float=data.power*intensity*float(light_state.get(data.zone,1.0))
		if data.flicker and not reduced:
			var u: float=clock*2.3+data.seed
			energy*=.22 if sin(u)*sin(u*5.1)>.51 and cos(u*16.1)>.0 else 1.0
		data.light.light_energy=energy
