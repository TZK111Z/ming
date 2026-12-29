extends Node3D
## 沉默纬线 / 费恩的厨房。世界单位为米。窗朝向局部 -Z，地板在 Y=0。
## setup() 一次，然后在电影时钟下调用 pose(t) 和 apply_camera()。
const SERVICE:=preload("res://assets/window/service.res")
const GLAZE:=preload("res://assets/window/porcelain.gdshader")
const GRAIN:=preload("res://assets/window/quarter_sawn.png")
const CLOTH:=preload("res://assets/window/damask.png")
const SCRATCH:=preload("res://assets/window/scour.png")
const WEATHER:=preload("res://assets/window/mizzle.png")
const CONTACT:=preload("res://assets/window/table_light.png")
const NAPKIN:=preload("res://assets/window/napkin_light.png")
const INK:=preload("res://assets/window/iron_slip.png")
const BARK:=preload("res://assets/window/platanus.png")
const OPENING:=preload("res://assets/window/casement.res")
const CURTAINS:=preload("res://assets/window/veil.res")
const HOME:=preload("res://assets/window/casement.gdshader")
const VEIL:=preload("res://assets/window/veil.gdshader")
const PLANE:=preload("res://assets/window/plane.res")
const BOARD:=preload("res://assets/window/swing.res")
const GRASS:=preload("res://assets/window/lawn.res")
const REAR:=preload("res://assets/window/border.res")
const GROUND:=preload("res://assets/window/meadow.png")
const LEAVES:=preload("res://assets/window/cuttings.png")
const FIELD:=preload("res://assets/window/field.gdshader")
const BLOOM:=preload("res://assets/window/orchard.gdshader")
const FIELD_TYPES:=["Bark","Twig","Plane","Seed","Grass","Flower","Ground","Stone","Fence","RedOak","Sisal","Knot","Metal","Laundry","Clay","Puddle"]
const SUN:=Vector3(.694,.651,-.487)
const PIVOT:=Vector3(.56,2.915,-5.94)
const FOV:=[25.62,29.58,39.32,43.23,20.96]
const BASE_ASPECT:=16./9.
const FILM_ASPECT:=2.29
var _surface:Array[ShaderMaterial]=[]
var _quality:=-1
var _materials:Dictionary={}
var _ready_for_camera:=false
var _swing:MeshInstance3D
var _sky:Environment
var _key:DirectionalLight3D
var _previous_lens:Camera3D
var _glass:CameraAttributesPractical

func _material(shader:Shader,piece:int,textures:Dictionary) -> ShaderMaterial:
	var cache_key:=shader.resource_path+"#"+str(piece)
	if _materials.has(cache_key):return _materials[cache_key]
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("piece",piece)
	for key in textures:mat.set_shader_parameter(key,textures[key])
	if shader==VEIL:mat.render_priority=[2,-4,1,3,-6,-5][piece]
	_surface.append(mat)
	_materials[cache_key]=mat
	return mat

func _body(model:ArrayMesh,shader:Shader,order:Array,textures:Dictionary,title:String) -> MeshInstance3D:
	var instance:=MeshInstance3D.new()
	instance.mesh=model
	instance.name=title
	for i in model.get_surface_count():
		var key:=model.surface_get_name(i)
		if key=="Meadow":
			instance.set_surface_override_material(i,_material(BLOOM,2,{"sprays":GROUND,"weather":WEATHER}))
			continue
		if key in ["Spray","Blossom"]:
			instance.set_surface_override_material(i,_material(BLOOM,int(key=="Blossom"),{"sprays":LEAVES,"weather":WEATHER}))
			continue
		var kind:=order.find(key)
		assert(kind>=0,"Wrong material group "+key)
		instance.set_surface_override_material(i,_material(shader,kind,textures))
	add_child(instance)
	return instance

func setup() -> void:
	if _ready_for_camera:return
	_ready_for_camera=true
	var tea:=_body(SERVICE,GLAZE,["Linen","Silver","Crockery","Tea","Drop","Walnut"],
		{"grain":GRAIN,"weave":CLOTH,"steel":SCRATCH,"air":WEATHER,"sun_map":CONTACT,"cloth_map":NAPKIN,"slip":INK},"Tea")
	tea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body(OPENING,HOME,["Paint","Brass","Plaster","Bottle","Herb","Bloom","Twigs","Terra"],
		{"grain":GRAIN,"air":WEATHER,"steel":SCRATCH},"Window")
	var screen:=_body(CURTAINS,VEIL,["Lace","Rain","Steam","Motes","Drift","Glazing"],{"air":WEATHER,"weave":CLOTH},"Curtain")
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.extra_cull_margin=4.8
	var surface:={"grain":GRAIN,"air":WEATHER,"bark":BARK,"weave":CLOTH}
	_body(PLANE,FIELD,FIELD_TYPES,surface,"OldPlane")
	_body(GRASS,FIELD,FIELD_TYPES,surface,"Garden")
	_body(REAR,FIELD,FIELD_TYPES,surface,"Hedge")
	_swing=_body(BOARD,FIELD,FIELD_TYPES,surface,"WoodenSeat")
	_day()
	pose(0.)

func _day() -> void:
	_sky=Environment.new()
	var heavens:=Sky.new()
	var horizon:=ProceduralSkyMaterial.new()
	horizon.sky_top_color=Color("72a8bf")
	horizon.sky_horizon_color=Color("ffe7b8")
	horizon.ground_horizon_color=Color("ffd5a1")
	horizon.ground_bottom_color=Color("6c6751")
	horizon.sky_curve=.246
	horizon.sun_angle_max=11.
	horizon.sun_curve=.041
	heavens.sky_material=horizon
	_sky.background_mode=Environment.BG_SKY
	_sky.sky=heavens
	_sky.background_energy_multiplier=1.82
	_sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_sky.ambient_light_color=Color("acc8db")
	_sky.ambient_light_energy=.461
	_sky.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	_sky.tonemap_mode=Environment.TONE_MAPPER_ACES
	_sky.tonemap_exposure=.936
	_sky.tonemap_white=5.8
	_sky.fog_enabled=true
	_sky.fog_light_color=Color("adbfc4")
	_sky.fog_light_energy=.865
	_sky.fog_density=.00367
	_sky.fog_sky_affect=.128
	_sky.fog_sun_scatter=.087
	_sky.glow_enabled=true
	_sky.glow_strength=.721
	_sky.glow_intensity=.377
	_sky.glow_bloom=.016
	_sky.glow_hdr_threshold=1.119
	_sky.ssao_enabled=true
	_sky.ssao_radius=.428
	_sky.ssao_intensity=1.3
	_key=DirectionalLight3D.new()
	_key.name="Last rain"
	_key.light_color=Color("ffdeac")
	_key.light_energy=3.81
	_key.light_angular_distance=.873
	_key.shadow_enabled=true
	_key.directional_shadow_max_distance=19.
	_key.directional_shadow_split_1=.098
	_key.directional_shadow_split_2=.333
	_key.directional_shadow_split_3=.623
	_key.directional_shadow_blend_splits=true
	_key.shadow_bias=.056
	_key.shadow_normal_bias=1.09
	_key.basis=Basis.looking_at(-SUN.normalized(),Vector3.UP)
	add_child(_key)

func pose(seconds:float) -> void:
	seconds=maxf(.0,seconds)
	for m in _surface:m.set_shader_parameter("moment",seconds)
	if _swing:
		var t:=seconds
		var angle:=(.066+.039*exp(-.058*t))*cos(1.922*t+.692)+.004*sin(.481*t)
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,.316)
		_swing.transform=Transform3D(Basis(axis,angle),PIVOT)

func camera_fov(shot:int,aspect:=BASE_ASPECT) -> float:
	# The main film overlay always mattes to 2.29. Preserve its horizontal
	# composition on narrower displays while keeping a safe height beyond it.
	var base:float=FOV[clampi(shot,0,FOV.size()-1)]
	return rad_to_deg(2.*atan(tan(deg_to_rad(base*.5))*BASE_ASPECT/clampf(aspect,.8,FILM_ASPECT)))

func camera_transform(shot:int,progress:float) -> Transform3D:
	var f:=smoothstep(-.19,1.19,progress)
	var eye:=Vector3.ZERO
	var aim:=Vector3.ZERO
	match shot:
		0:
			eye=Vector3(.034,.998,.934).lerp(Vector3(-.022,.974,.901),f)
			aim=Vector3(-.008,.793,.652).lerp(Vector3(.004,.798,.631),f)
		1:
			eye=Vector3(-.096,1.084,1.126).lerp(Vector3(-.013,1.088,1.165),f)
			aim=Vector3(-.012,.815,.514).lerp(Vector3(.017,.842,.438),f)
		2:
			eye=Vector3(-.039,1.079,1.406).lerp(Vector3(.027,1.231,1.017),f)
			aim=Vector3(.013,.866,.037).lerp(Vector3(.023,1.298,-.146),smoothstep(.127,.979,progress))
		3:
			eye=Vector3(-.026,1.373,.358).lerp(Vector3(.084,1.427,.113),f)
			aim=Vector3(.021,1.626,-5.949).lerp(Vector3(.007,1.649,-5.943),f)
		_:
			eye=Vector3(-.745,1.175,-2.669).lerp(Vector3(-.604,1.143,-2.945),f)
			aim=Vector3(.497,.431,-5.942)
	return Transform3D(Basis.looking_at(eye.direction_to(aim),Vector3.UP),eye)

func camera_focus(shot:int,progress:float) -> float:
	var t:=camera_transform(shot,progress)
	var p:=Vector3(.56,.277,-5.94)
	match shot:
		0:p=Vector3(.003,.795,.645)
		1:p=Vector3(-.097,.843,.45).lerp(Vector3(.116,.846,.371),smoothstep(.21,.84,progress))
		2:
			var a:=-(t.affine_inverse()*Vector3(.061,.834,.427)).z
			var b:=-(t.affine_inverse()*p).z
			return 1./lerpf(1./a,1./b,smoothstep(.233,.762,progress))
		3:p.y=1.221
	return -(t.affine_inverse()*p).z

func apply_camera(lens:Camera3D,shot:int,progress:float,quality:=2) -> void:
	if not _ready_for_camera:setup()
	if lens!=_previous_lens or lens.attributes!=_glass:
		_previous_lens=lens
		_glass=CameraAttributesPractical.new()
		lens.attributes=_glass
	lens.environment=_sky
	lens.global_transform=global_transform*camera_transform(shot,progress)
	var extent:=lens.get_viewport().get_visible_rect().size
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.fov=camera_fov(shot,extent.x/maxf(1.,extent.y))
	lens.near=.017
	lens.far=100.
	var z:=camera_focus(shot,progress)
	var fast:=quality>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	if _quality!=quality:
		_quality=quality
		_sky.ssao_enabled=fast
		_sky.glow_enabled=fast
		_sky.ssil_enabled=fast and quality>=3
		_sky.ssil_radius=.846
		_sky.ssil_intensity=.76
		_key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality>0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_key.directional_shadow_split_1=.098 if quality>0 else .394
		_key.light_angular_distance=.873 if quality>0 else .0
	_glass.dof_blur_far_enabled=fast
	_glass.dof_blur_near_enabled=fast
	_glass.dof_blur_amount=[.123,.116,.127,.097,.152][clampi(shot,0,4)]
	_glass.dof_blur_near_distance=z*[.922,.823,.72,.78,.844][clampi(shot,0,4)]
	_glass.dof_blur_near_transition=z*.561
	_glass.dof_blur_far_distance=z*[1.113,1.149,1.251,1.28,1.213][clampi(shot,0,4)]
	_glass.dof_blur_far_transition=z*[.722,.732,.629,.724,.967][clampi(shot,0,4)]
