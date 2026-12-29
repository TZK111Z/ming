extends Node3D
## Two different times of day in the same Arctic sound.
const SKY=preload("res://travel/sea/polar.gdshader")
const RIME=preload("res://travel/sea/rime.gdshader")
const CHOP=preload("res://travel/sea/chop.gdshader")
const Ocean=preload("res://world/ocean.gd")
const Plan=preload("res://world/plan.gd")
var trip
var sea:=Ocean.new()
var skybox:=WorldEnvironment.new()
var env:=Environment.new()
var key:=DirectionalLight3D.new()
var bounce:=DirectionalLight3D.new()
var lee:=false
var exposure:=1.
var wind:=.0
var last_light:=-5.

func setup(stage,library) -> void:
	trip=stage
	lee=stage.lee
	add_child(sea)
	var map:=Plan.new(stage.id,stage.info.title)
	map.climate="snow"
	map.bounds=Rect2i(-4,-4,8,8)
	map.weather_scale=.84 if lee else .58
	map.index=27 if lee else 21
	sea.sea_scope=660.
	sea.setup(map,library,stage.quality,0.,291)
	for kind in ["shelf","floe","moraine","dirty","drift"]:
		var ice:=sea._material(kind)
		ice.shader=RIME
		ice.set_shader_parameter("layers",sea.BANDED)
		ice.set_shader_parameter("fines",sea.frost_detail())
		ice.set_shader_parameter("surface",0.)
		ice.set_shader_parameter("time_shift",sea.seed_value*.048)
		if kind=="moraine":
			ice.set_shader_parameter("mineral",1.)
			ice.set_shader_parameter("age",.84)
		if kind=="floe":ice.set_shader_parameter("sea_motion",1.)
	sea.swell.shader=CHOP
	sea.swell.set_shader_parameter("current_map",sea.frost_detail())
	sea.swell.set_shader_parameter("scope",sea.sea_scope)
	sea.swell.set_shader_parameter("shift",.048*sea.seed_value)
	var samples:PackedVector3Array=stage.route.sounding
	var image:=Image.create(1,samples.size(),false,Image.FORMAT_RGF)
	for i in samples.size():
		image.set_pixel(0,i,Color(samples[i].y,samples[i].z,0.,1.))
	sea.swell.set_shader_parameter("survey",Vector2(-stage.route.SOUTH+1.,samples.size()*stage.route.STEP))
	sea.swell.set_shader_parameter("banks",ImageTexture.create_from_image(image))
	sea.swell.set_shader_parameter("ocean_colour",Color("0d2b38") if lee else Color("0b2e37"))
	sea.swell.set_shader_parameter("wave_colour",Color("24475a") if lee else Color("275662"))
	add_child(skybox)
	skybox.environment=env
	var material:=ShaderMaterial.new()
	material.shader=SKY
	material.set_shader_parameter("strata",sea.frost_detail())
	var sunlight:=Vector3(.43,.14,-.878).normalized() if lee else Vector3(-.478,.175,-.862).normalized()
	material.set_shader_parameter("sun",sunlight)
	if lee:
		material.set_shader_parameter("night",1.)
		material.set_shader_parameter("zenith",Color("0a1d32"))
		material.set_shader_parameter("horizon",Color("6794aa"))
		material.set_shader_parameter("amber",Color("6e91ae"))
		material.set_shader_parameter("underside",Color("173042"))
	var sky:=Sky.new()
	sky.sky_material=material
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("679fc2") if lee else Color("98b6cb")
	env.ambient_light_energy=.348 if lee else .429
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.fog_enabled=true
	env.fog_light_color=Color("638ba7") if lee else Color("a5bbc5")
	env.fog_light_energy=.53 if lee else .747
	env.fog_sun_scatter=.123 if lee else .26
	env.fog_aerial_perspective=.18
	env.fog_sky_affect=.09
	env.glow_intensity=.377
	env.glow_strength=.878
	env.glow_hdr_threshold=1.123
	env.glow_bloom=.025
	env.ssao_radius=1.17
	env.ssao_intensity=1.12
	env.ssao_power=1.2
	env.ssao_detail=.47
	env.volumetric_fog_density=.006
	env.volumetric_fog_length=132.
	env.volumetric_fog_albedo=Color("7394ac") if lee else Color("adc3ce")
	env.volumetric_fog_sky_affect=.22
	env.volumetric_fog_ambient_inject=.287
	env.volumetric_fog_anisotropy=.489
	env.volumetric_fog_temporal_reprojection_enabled=false
	add_child(key)
	key.basis=Basis.looking_at(-sunlight)
	key.light_color=Color("86b4e0") if lee else Color("ffdaaf")
	key.light_angular_distance=.77
	key.shadow_bias=.037
	key.shadow_normal_bias=1.18
	key.directional_shadow_split_1=.104
	key.directional_shadow_split_2=.27
	key.directional_shadow_split_3=.541
	key.directional_shadow_blend_splits=true
	add_child(bounce)
	bounce.basis=Basis.looking_at(Vector3(-.27,-.62,-.26))
	bounce.light_color=Color("82afc8") if lee else Color("b0d6f9")
	bounce.light_energy=.216 if lee else .357
	bounce.light_specular=.37
	bounce.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY

func adjust() -> void:
	var tier:int=trip.quality
	key.shadow_enabled=tier>0
	key.directional_shadow_max_distance=[48.,81.,128.,175.][tier]
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if tier>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	env.glow_enabled=tier>=1
	env.ssao_enabled=tier>=2
	env.volumetric_fog_enabled=tier>=3
	exposure=clampf(float(trip.options.get("exposure",100.))*.01,.52,1.82)
	env.tonemap_exposure=exposure*(1.26 if lee else 1.02)

func update_sea(where:Vector3,tm:float) -> void:
	wind=trip.flood
	sea.weather=.16+wind*1.32
	sea.seconds=tm
	sea.swell.set_shader_parameter("strength",.68+sea.weather*.266)
	sea.swell.set_shader_parameter("swell_height",sea.weather)
	sea.step(where,0.)
	if sea.squall:
		sea.squall.set_shader_parameter("stress",.19+wind*1.23)
		sea.squall.set_shader_parameter("spray",.17+wind*.94)
		sea.squall.set_shader_parameter("current",Vector3(1.65+wind*4.76,-1.74,-.45+wind))
	if absf(wind-last_light)<.002:return
	last_light=wind
	env.fog_density=(.0036 if lee else .00241)+pow(wind,2.5)*.0087
	key.light_energy=(.89 if lee else 2.1)*(1.-wind*.73)
	env.volumetric_fog_density=.001+wind*.0037

