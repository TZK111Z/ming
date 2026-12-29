extends Node3D
## THE LEE. A reversible 24-second cutscene in Kestrel. All times on the picture clock.
const Cue=preload("res://assets/wheelhouse/cues.gd")
const Optics=preload("res://assets/wheelhouse/lenses.gd")
const Artist=preload("res://assets/wheelhouse/gesture.gd")
const WEATHER=preload("res://assets/wheelhouse/metal.png")
const LEGENDS=preload("res://assets/wheelhouse/legends.png")
const SURVEY=preload("res://assets/wheelhouse/survey.png")
const OXIDE=preload("res://assets/wheelhouse/oxide.gdshader")
const HULL=preload("res://assets/wheelhouse/hull.gdshader")
const LCD=preload("res://assets/wheelhouse/lcd.gdshader")
const GLASS=preload("res://assets/wheelhouse/water.gdshader")
const GULF=preload("res://assets/wheelhouse/gulf.gdshader")
const SCOPE=preload("res://assets/wheelhouse/scope.gdshader")
const CRAFT=preload("res://assets/structure/rescue_helm.glb")
const WHEEL=preload("res://assets/structure/helm_wheel.glb")
const LEVER=preload("res://assets/structure/helm_throttle.glb")
const ARM=preload("res://assets/structure/helm_wiper.glb")
const BLADE=preload("res://assets/structure/helm_blade.glb")
const KEY=preload("res://assets/wheelhouse/key.res")
const LOCK=preload("res://assets/wheelhouse/lock.res")
const ROTOR=preload("res://assets/wheelhouse/rotor.res")
const TELL=preload("res://assets/wheelhouse/tell.res")
const TABLE=preload("res://assets/wheelhouse/table.res")
const REMOTE=preload("res://assets/wheelhouse/remote.res")
const PUSH=preload("res://assets/wheelhouse/push.res")
const LINK=preload("res://assets/wheelhouse/link.res")
const BRIDGE=preload("res://assets/wheelhouse/bridge.res")
const FIT=preload("res://assets/wheelhouse/fit.res")
const PLOT=preload("res://assets/wheelhouse/plot.gdshader")
const DURATION:=24.
const Approach=preload("res://assets/wheelhouse/approach.gd")
var gulf:Approach
var ada:Artist
var song:Artist
var vessel:Node3D
var wheel:Node3D
var throttle:Node3D
var arms:Array[Node3D]=[]
var blades:Array[Node3D]=[]
var key:MeshInstance3D
var rotor:MeshInstance3D
var button:MeshInstance3D
var canopy:ShaderMaterial
var scope:ShaderMaterial
var console:ShaderMaterial
var repeater:ShaderMaterial
var matting:ShaderMaterial
var tell:ShaderMaterial
var paper:ShaderMaterial
var displays:Array[ShaderMaterial]=[]
var room:Environment
var attributes:CameraAttributesPractical
var rim:SpotLight3D
var rear:SpotLight3D
var current:OmniLight3D
var sonar:OmniLight3D
var stamp:=-1.
var grade:=-1
var plus:=true

func setup()->void:
	if vessel:return
	plus=RenderingServer.get_current_rendering_method()=="forward_plus"
	vessel=Node3D.new()
	vessel.name="Kestrel"
	add_child(vessel)
	_environment()
	_controls()
	_outfit()
	_lighting()
	ada=Artist.new()
	ada.name="Ada"
	vessel.add_child(ada)
	ada.dress("ada")
	song=Artist.new()
	song.name="Song"
	vessel.add_child(song)
	song.dress("song")
	pose(.0)

func _paint(layer:=0)->ShaderMaterial:
	var coat:=ShaderMaterial.new()
	coat.shader=OXIDE
	coat.set_shader_parameter("weather",WEATHER)
	coat.set_shader_parameter("layer",layer)
	coat.set_shader_parameter("legends",LEGENDS)
	return coat

func _fit(mesh:Mesh,title:String,materials:Dictionary)->MeshInstance3D:
	var shape:=MeshInstance3D.new()
	shape.name=title
	shape.mesh=mesh
	vessel.add_child(shape)
	for i in mesh.get_surface_count():
		var kind:=(mesh as ArrayMesh).surface_get_name(i)
		shape.set_surface_override_material(i,materials[kind])
	return shape

func _outfit()->void:
	matting=_paint()
	matting.set_shader_parameter("tread",true)
	var labels:=_paint(1)
	paper=ShaderMaterial.new()
	paper.shader=PLOT
	paper.set_shader_parameter("chart",SURVEY)
	paper.set_shader_parameter("fibers",WEATHER)
	scope=ShaderMaterial.new()
	scope.shader=SCOPE
	scope.set_shader_parameter("silt",WEATHER)
	var surfaces:={"Enamel":_paint(),"Silk":labels,"Survey":paper,"Signal":scope}
	_fit(TABLE,"Survey",surfaces)
	_fit(FIT,"Fittings",surfaces)
	_fit(REMOTE,"VehicleStation",surfaces)
	_fit(LOCK,"Starter",surfaces)
	rotor=_fit(ROTOR,"Spindle",surfaces)
	key=_fit(KEY,"Custody",surfaces)
	console=_paint()
	button=_fit(PUSH,"Standby",{"Enamel":console})
	_fit(LINK,"Telemetry",{"Enamel":console})
	tell=_paint()
	_fit(TELL,"StarterLights",{"Enamel":tell})
	_fit(BRIDGE,"Joinery",{"Enamel":matting})

func _stock(source:PackedScene)->Node3D:
	var obj:=source.instantiate() as Node3D
	vessel.add_child(obj)
	for shape:MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
		for i in shape.mesh.get_surface_count():
			var ref:=shape.mesh.surface_get_material(i)
			if not ref:continue
			var kind:=["SK_Epoxy","SK_Inox","SK_Deck","SK_Visor"].find(ref.resource_name)
			if ref.resource_name=="SK_CabinGlass":shape.set_surface_override_material(i,canopy)
			if kind<0:continue
			var mat:=ShaderMaterial.new()
			mat.shader=HULL
			mat.set_shader_parameter("weather",WEATHER)
			mat.set_shader_parameter("metal",kind)
			mat.set_shader_parameter("sliding",source==CRAFT)
			if source==CRAFT and kind==3:repeater=mat
			shape.set_surface_override_material(i,mat)
	return obj

func _controls()->void:
	canopy=ShaderMaterial.new()
	canopy.shader=GLASS
	canopy.set_shader_parameter("grain",WEATHER)
	_stock(CRAFT)
	wheel=_stock(WHEEL)
	throttle=_stock(LEVER)
	for i in 2:
		arms.append(_stock(ARM))
		blades.append(_stock(BLADE))
	for i in 5:
		var face:=QuadMesh.new()
		face.size=Vector2(.335,.193)
		var screen:=ShaderMaterial.new()
		screen.shader=LCD
		screen.set_shader_parameter("plot",SURVEY)
		screen.set_shader_parameter("device",i)
		displays.append(screen)
		face.material=screen
		var dial:=MeshInstance3D.new()
		dial.name="Display%d"%i
		dial.mesh=face
		dial.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x:float=[-.721,-.302,.117,.536,.955][i]
		var tilt:=Basis(Vector3.RIGHT,deg_to_rad(-22.))
		dial.transform=Transform3D(tilt,Vector3(x,2.207,-2.272)+tilt*Vector3(-.008,.008,.0095))
		vessel.add_child(dial)

func _environment()->void:
	attributes=CameraAttributesPractical.new()
	room=Environment.new()
	room.background_mode=Environment.BG_SKY
	room.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=GULF
	sky.set_shader_parameter("strata",WEATHER)
	sky.set_shader_parameter("sun",Vector3(-.84,-.143,-.36))
	sky.set_shader_parameter("zenith",Color("0b213c"))
	sky.set_shader_parameter("horizon",Color("7897ab"))
	sky.set_shader_parameter("amber",Color("699fbb"))
	sky.set_shader_parameter("underside",Color("304964"))
	sky.set_shader_parameter("night",.72)
	room.sky.sky_material=sky
	room.background_energy_multiplier=.973
	room.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	room.ambient_light_color=Color("9dc1db")
	room.ambient_light_energy=.276
	room.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	room.tonemap_mode=Environment.TONE_MAPPER_ACES
	room.tonemap_white=6.12
	room.tonemap_exposure=.886
	room.glow_enabled=true
	room.glow_intensity=.327
	room.glow_strength=.891
	room.glow_hdr_threshold=.966
	room.glow_hdr_scale=1.92
	room.glow_bloom=.029
	room.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	room.adjustment_enabled=true
	room.adjustment_contrast=1.039
	room.adjustment_saturation=.951
	room.adjustment_brightness=1.014
	room.ssao_enabled=plus
	room.ssao_radius=.231
	room.ssao_intensity=2.47
	room.ssao_detail=.842
	room.ssao_power=1.724
	room.ssao_light_affect=.352
	room.ssao_ao_channel_affect=.19
	room.ssao_horizon=.047
	room.fog_enabled=true
	room.fog_density=.0042
	room.fog_light_color=Color("799db1")
	room.fog_light_energy=.806
	room.fog_sky_affect=.0
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		room.ambient_light_energy=.68
		room.adjustment_contrast=.981
		room.adjustment_brightness=1.043
	gulf=Approach.new()
	gulf.name="OuterRoads"
	add_child(gulf)
	gulf.setup()

func _spot(at:Vector3,aim:Vector3,tint:Color,energy:float,reach:float,angle:float,shadows:=false)->SpotLight3D:
	var light:=SpotLight3D.new()
	vessel.add_child(light)
	light.position=at
	light.basis=Basis.looking_at(aim-at,Vector3.UP)
	light.light_color=tint
	light.light_energy=energy
	light.light_specular=.181
	light.spot_angle=angle
	light.spot_angle_attenuation=.667
	light.spot_range=reach
	light.spot_attenuation=1.5
	light.shadow_enabled=shadows
	light.shadow_bias=.07
	light.shadow_normal_bias=.587
	light.shadow_blur=1.411
	light.light_size=.073
	return light

func _soft(at:Vector3,tint:Color,energy:float,reach:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	vessel.add_child(light)
	light.position=at
	light.light_color=tint
	light.light_energy=energy
	light.omni_range=reach
	light.omni_attenuation=1.81
	light.light_specular=.079
	light.light_size=.169
	return light

func _lighting()->void:
	_spot(Vector3(-.919,3.134,-1.207),Vector3(.027,2.173,-1.617),Color("ffb36e"),1.684,3.86,52.,true)
	rim=_spot(Vector3(1.326,3.03,-2.533),Vector3(.031,2.519,-1.14),Color("9cdbff"),2.394,4.72,58.,true)
	rim.light_specular=.163
	rear=_spot(Vector3(-.936,3.13,1.36),Vector3(.127,2.091,1.921),Color("ffc07e"),1.904,3.89,62.,true)
	_spot(Vector3(.943,3.152,-.61),Vector3(.738,2.012,-2.044),Color("ffd196"),1.361,3.417,44.)
	_spot(Vector3(.829,3.156,1.515),Vector3(-.186,2.204,.479),Color("8acbdf"),2.059,3.611,52.)
	_soft(Vector3(.044,2.796,-.397),Color("ffab84"),.224,1.782)
	_soft(Vector3(-1.214,2.754,-1.994),Color("96dff7"),.691,2.397)
	_soft(Vector3(.74,2.079,-1.771),Color("83c8e2"),.051,1.717)
	_soft(Vector3(.041,2.562,-2.185),Color("72cdea"),.26,1.869)
	_soft(Vector3(-.624,2.245,-1.018),Color("ff8852"),.081,1.434)
	_soft(Vector3(1.235,2.343,-1.97),Color("ff8436"),.117,1.11)
	_soft(Vector3(.014,2.041,-1.17),Color("ffc288"),.091,.932)
	_soft(Vector3(-.397,2.639,-1.807),Color("ffd2a4"),.065,1.153)
	_soft(Vector3(-.313,2.354,2.019),Color("ffae77"),.032,.851)
	_spot(Vector3(.039,2.591,-2.328),Vector3(-.005,2.434,-1.124),Color("fff0c7"),.953,2.59,34.)
	_soft(Vector3(-.636,2.438,-1.891),Color("ffb962"),.029,.973)
	_soft(Vector3(.051,2.987,2.347),Color("ffbb81"),.316,2.084)
	sonar=_soft(Vector3(.056,2.696,2.213),Color("83f5f4"),.226,1.688)
	current=_soft(Vector3(.107,2.19,-1.807),Color("54ffae"),.0,.48)
	current.light_specular=.076

func _mechanical(t:float)->void:
	wheel.transform=Cue.wheels(t)
	throttle.transform=Cue.levers(t)
	for i in 2:
		arms[i].transform=Cue.blade(t,i)
		blades[i].transform=Transform3D(Basis(Vector3.RIGHT,-Cue.TILT),arms[i].transform*Vector3(.0,-.562,.0))
	var awake:=Cue.wake(t)
	var boost:=Cue.drive(t)
	var standby:=1.-smoothstep(.912,1.227,t)
	var rev:=smoothstep(18.076,19.181,t)*.17+boost*1.24
	var rudder:=wheel.transform.basis.x.y
	var course:=Vector4(-rudder,.128,.241+rev*.447,.71+.39*awake)
	var engine:=Vector4(t,1.481*maxf(.0,t-21.745),rev,fposmod(360.-rad_to_deg(vessel.rotation.y),360.))
	for i in displays.size():
		var board:=displays[i]
		board.set_shader_parameter("engine",engine)
		var state:=course
		if i==4:state.w*=.038+.962*awake
		board.set_shader_parameter("course",state)
	var arc:=.652*cos(TAU*minf(fposmod(t+.386,3.26)/.96,1.))
	canopy.set_shader_parameter("rain",Vector4(.724,t,arc,.0))
	canopy.set_shader_parameter("speed",engine.y)
	scope.set_shader_parameter("clock",t)
	scope.set_shader_parameter("online",standby)
	console.set_shader_parameter("power",standby)
	if repeater:repeater.set_shader_parameter("link",standby)
	tell.set_shader_parameter("power",awake)
	sonar.light_energy=.014+.182*standby
	current.light_energy=.009*awake
	button.position=Cue.SWITCH+Vector3.BACK*Cue.shuttle(t)
	rotor.transform=Transform3D(Basis(Vector3.UP,-Cue.lock_angle(t)),Cue.IGNITION)
	key.transform=Cue.key(t)

func pose(seconds:float)->void:
	if not vessel:setup()
	var t:=clampf(seconds,.0,DURATION)
	if stamp==t:return
	stamp=t
	vessel.transform=Cue.ship(t)
	gulf.pose(t,vessel.position)
	_mechanical(t)
	ada.prepare(t,key.transform)
	song.prepare(t,key.transform)
	ada.respond(song.world("Head").origin+Vector3.UP*.12)
	song.respond(ada.world("Head").origin+Vector3.UP*.12)
	paper.set_shader_parameter("tip",ada.world("Curl10")*Vector3(.0,-.039,.0))
	paper.set_shader_parameter("glove",ada.world("Hand1")*Vector3(.0,-.056,.0))
	var contacts:=PackedVector4Array()
	for actor:Artist in [ada,song]:
		for i in 2:
			var ankle:=actor.world("Foot%d"%i)
			var center:=ankle*Vector3(.0,-.096,-.048)
			var direction:=-ankle.basis.z
			var weight:=1.-smoothstep(.107,.183,ankle.origin.y-Cue.DECK)
			contacts.append(Vector4(center.x,center.z,atan2(direction.z,direction.x),weight))
	matting.set_shader_parameter("tracks",contacts)

func shot_at(seconds:float)->int:
	return Cue.shot(seconds)

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not vessel:setup()
	var t:=clampf(seconds,.0,DURATION)
	if stamp!=t:pose(t)
	var values:=Optics.dolly(t)
	var local:Transform3D=values[0]
	lens.global_transform=vessel.global_transform*local
	# The master gate is 2.29:1 on a 16:9 viewport with a height-preserving
	# camera. Maintain that framing on taller displays and reveal extra scenery
	# at the sides for ultrawide displays.
	var viewport:=lens.get_viewport().get_visible_rect().size
	var aspect:=clampf(viewport.x/maxf(1.,viewport.y),.5,2.29)
	var master:float=values[1]
	var factor:=(16./9.)/aspect
	if lens.keep_aspect==Camera3D.KEEP_WIDTH:factor*=viewport.x/maxf(1.,viewport.y)
	lens.fov=master if is_equal_approx(factor,1.) else rad_to_deg(2.*atan(tan(deg_to_rad(master)*.5)*factor))
	lens.near=.022
	lens.far=810.
	lens.environment=room
	lens.attributes=attributes
	var z:float=values[2]
	var blur:float=values[3]
	var fast:=plus and quality>=1
	if grade!=quality:
		grade=quality
		room.ssao_enabled=fast
		rim.shadow_enabled=fast and quality>=2
		room.glow_enabled=quality>=1
		rear.shadow_enabled=fast
		gulf.flurry.multimesh.visible_instance_count=7923 if fast else 3961
	attributes.dof_blur_near_enabled=fast
	attributes.dof_blur_far_enabled=fast
	attributes.dof_blur_amount=blur
	attributes.dof_blur_near_distance=maxf(.091,z*.921)
	attributes.dof_blur_near_transition=maxf(.103,z*.459)
	attributes.dof_blur_far_distance=z*1.089
	attributes.dof_blur_far_transition=maxf(.163,z*.668)
