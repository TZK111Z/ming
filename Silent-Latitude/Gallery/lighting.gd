extends Node3D

const SkyProgram=preload("res://cyclorama.gdshader")
const PlateProgram=preload("res://turntable.gdshader")
const FloorProgram=preload("res://floor.gdshader")
const Grain=preload("res://assets/equipment/salt.png")
const KEYS=[
	["北窗","bfdfff","fff1d5","7bdfe8","ff792d","768997","182737","363e43",.847,.935,1.68,2.16,.461,.459],
	["钨丝","ffcda2","ffeac8","f67835","eec477","a58270","2c1c1b","4c403e",.89,.89,2.49,3.32,.32,.42],
	["极夜","5fc6f5","b9ddff","00cefe","ff601e","25567e","061526","223645",.62,.81,1.49,4.81,.14,.61],
	["漫射","f4f4f4","ffffff","eeeeff","ef4d22","c2c5c5","4b4f56","494e52",1.36,1.08,1.64,1.18,.84,.74]
]
var env:Environment
var sky:ShaderMaterial
var disk:ShaderMaterial
var field:ShaderMaterial
var stage:Node3D
var key:DirectionalLight3D
var rim:DirectionalLight3D
var strip:DirectionalLight3D
var beam:SpotLight3D
var focus:Camera3D
var fixed_env:=false
var heading:=.0
var unit:=1.
var radius:=1.
var scene_center:=Vector3.ZERO
var support:Node3D
var ground:=.0
var rig_index:=0
var high:=true
var is_mobile:=false

func start()->void:
	focus=Camera3D.new()
	focus.name="ArchiveCamera"
	add_child(focus)
	focus.make_current()
	var w:=WorldEnvironment.new()
	env=Environment.new()
	w.environment=env
	add_child(w)
	is_mobile=RenderingServer.get_current_rendering_method()!="forward_plus"
	sky=ShaderMaterial.new()
	sky.shader=SkyProgram
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.78
	env.ambient_light_color=Color("b0b7ca")
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=4.71
	env.ssao_intensity=2.48
	env.ssao_power=1.65
	env.ssao_detail=.69
	env.ssao_horizon=.077
	env.ssao_light_affect=.36
	env.ssao_sharpness=.867
	env.glow_intensity=.56
	env.glow_strength=.912
	env.glow_bloom=.02
	env.glow_hdr_threshold=1.271
	env.glow_hdr_scale=1.6
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:env.set_glow_level(i,[.0,.13,.24,.204,.169,.092,.04][i])
	env.adjustment_enabled=true
	env.adjustment_contrast=1.036
	env.adjustment_saturation=1.044
	stage=Node3D.new()
	stage.name="Bench"
	add_child(stage)
	disk=_deck(false)
	field=_deck(true)
	key=_lamp(true,1.24)
	rim=_lamp(false,.9)
	strip=_lamp(false,.71)
	beam=SpotLight3D.new()
	add_child(beam)
	beam.spot_angle=37.5
	beam.spot_angle_attenuation=1.36
	beam.spot_attenuation=.56
	beam.light_specular=.53
	beam.shadow_enabled=false
	quality(true)
	design(0)

func quality(full:bool)->void:
	high=full
	env.ssao_enabled=full and not is_mobile
	env.glow_enabled=full or not is_mobile
	env.ssr_enabled=full and not is_mobile
	env.ssr_max_steps=48
	env.ssr_fade_in=.27
	env.ssr_fade_out=1.59
	get_viewport().msaa_3d=Viewport.MSAA_4X if full else Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	get_viewport().scaling_3d_scale=1. if full else .8125

func _lamp(shadows:bool,spec:float)->DirectionalLight3D:
	var n:=DirectionalLight3D.new()
	add_child(n)
	n.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	n.shadow_enabled=shadows
	n.light_specular=spec
	n.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	n.shadow_bias=.034
	n.shadow_normal_bias=.96
	n.shadow_blur=1.3
	n.light_angular_distance=1.68 if shadows else 3.71
	return n

func _deck(is_field:bool)->ShaderMaterial:
	var n:=MeshInstance3D.new()
	n.name="Distant" if is_field else "Turntable"
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=FloorProgram if is_field else PlateProgram
	mat.set_shader_parameter("rub",Grain)
	mat.set_shader_parameter("ground",1. if is_field else .0)
	if is_field:
		var plane:=PlaneMesh.new()
		plane.size=Vector2(162.,162.)
		n.mesh=plane
		n.position.y=-.058
	else:
		var side:=SurfaceTool.new()
		side.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profile:=[Vector2(.0,.0),Vector2(.788,.0),Vector2(.797,-.004),Vector2(.808,-.004),Vector2(.815,.001),Vector2(.964,.001),Vector2(.982,-.003),Vector2(.997,-.016),Vector2(1.,-.023),Vector2(1.,-.042),Vector2(.985,-.061)]
		var count:=256
		for i in range(profile.size()-1):
			var q:Vector2=profile[i]
			var e:Vector2=profile[i+1]
			var d:Vector2=(e-q).normalized()
			for a in count:
				var v:=TAU*float(a)/count
				var b:=TAU*float(a+1)/count
				var x:=Vector3(sin(v),0.,cos(v))
				var y:=Vector3(sin(b),0.,cos(b))
				for z in ([0,3,2] if i==0 else [0,3,2,0,1,3]):
					var u:=x if z==0 or z==2 else y
					var ref:=q if z<2 else e
					side.set_normal(Vector3.UP*d.x-u*d.y)
					side.add_vertex(u*ref.x+Vector3.UP*ref.y)
		n.mesh=side.commit()
	n.material_override=mat
	stage.add_child(n)
	return mat

func design(index:int)->void:
	rig_index=posmod(index,KEYS.size())
	var set0:Array=KEYS[rig_index]
	var soft:=Color(set0[1])
	var warm:=Color(set0[2])
	var cool:=Color(set0[3])
	var ink:=Color(set0[4])
	var fog:=Color(set0[5])
	var dark:=Color(set0[6])
	var deck:=Color(set0[7])
	sky.set_shader_parameter("horizon",fog)
	sky.set_shader_parameter("upper",dark)
	sky.set_shader_parameter("warm",warm)
	sky.set_shader_parameter("cool",cool)
	sky.set_shader_parameter("lux",set0[8])
	sky.set_shader_parameter("windows",0. if rig_index==3 else 1.)
	field.set_shader_parameter("cool",cool)
	field.set_shader_parameter("warm",warm)
	field.set_shader_parameter("upper",dark)
	field.set_shader_parameter("windows",0. if rig_index==3 else 1.)
	for mat:ShaderMaterial in [disk,field]:
		mat.set_shader_parameter("face_color",deck)
		mat.set_shader_parameter("horizon",fog)
		mat.set_shader_parameter("line_color",ink)
		mat.set_shader_parameter("strip_color",cool)
		mat.set_shader_parameter("strip_power",.3 if rig_index==3 else .756)
	env.tonemap_exposure=set0[9]
	env.ambient_light_energy=set0[13]
	key.light_color=warm
	key.light_energy=set0[10]
	rim.light_color=cool
	rim.light_energy=set0[11]
	strip.light_color=soft
	strip.light_energy=set0[12]
	beam.light_color=soft.lerp(Color.WHITE,.41)
	beam.light_energy=.38 if rig_index==2 else .56
	if rig_index==1:beam.light_color=Color("ffd4a1")
	if rig_index==2:strip.light_color=Color("ff804f");strip.light_energy=1.27
	if rig_index==3:
		key.light_angular_distance=3.9
		env.adjustment_contrast=1.011
	else:
		key.light_angular_distance=1.58
		env.adjustment_contrast=1.036
	place_lights(heading)

func match_exhibit(piece)->void:
	var family:int=piece.article.group
	var id:String=piece.id
	var view:Array=piece.article.cams[0]
	scene_center=Vector3(view[0],view[1],view[2])
	unit=float(view[3])*.5
	ground=piece.lift
	radius=piece.radius
	if family==0:radius=unit*.824
	if id=="foreman":radius=unit*1.18
	stage.position=Vector3(scene_center.x,ground,scene_center.z)
	stage.scale=Vector3.ONE*radius
	var foot:=Vector3(.439,.35,.0)
	var power:=.619
	if family==0:
		foot=Vector3(.291,.216,.014)
		power=.914
	elif family==2:
		foot=Vector3(.135,.55,.0)
		if id=="contact":foot=Vector3(.531,.17,.02)
		power=.58
	elif id=="snowcat":
		power=.952
		foot=Vector3(.455,.678,.0)
	elif id=="ta63" or id=="ledger":
		power=.784
		foot=Vector3(.606,.224,.0)
	elif id=="foreman":power=.32
	disk.set_shader_parameter("shadow_power",power)
	disk.set_shader_parameter("foot",foot)
	key.directional_shadow_max_distance=unit*10.5
	env.ssao_radius=clampf(.264*unit,.035,4.5)
	env.ssr_depth_tolerance=maxf(.019,.184*unit)
	beam.spot_range=unit*5.91
	beam.light_size=.197*unit
	place_lights(deg_to_rad(view[4]))

func place_lights(yaw:float)->void:
	heading=yaw
	var frame:=Basis(Vector3.UP,yaw)
	var eye:=frame.z
	var across:=frame.x
	var u:=Vector3.UP
	key.look_at_from_position(scene_center+unit*(eye*1.226+u*2.1-across*1.449),scene_center)
	rim.look_at_from_position(scene_center+unit*(eye*(-1.895)+u*1.152+across*1.352),scene_center)
	strip.look_at_from_position(scene_center+unit*(eye*.31+u*.58+across*1.93),scene_center)
	beam.look_at_from_position(scene_center+unit*(eye*1.946+u*.86-across*.16),scene_center)

func photograph(target:Vector3,angle:float,tilt:float,span:float,center:Vector2,aspect:float,framing:=1.)->void:
	var scale0:=span*framing
	var dist:=scale0/(2.*tan(deg_to_rad(15.68)))
	var dr:=Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))
	var eye:=target+dr*dist
	var low:=ground+.008*unit
	if eye.y<low:
		eye.y=low
		if eye.distance_to(target)<.045*unit:eye+=dr*.046*unit
	focus.look_at_from_position(eye,target,Vector3.UP)
	var znear:=maxf(.0009,minf(unit*.018,dist*.056))
	var h:=scale0*znear/dist
	var shift:=Vector2((.5-center.x)*aspect,center.y-.5)
	focus.set_frustum(h,h*shift,znear,unit*128.)
