extends Node3D
## A preserved corner of the relief operator's room. Godot axes, in metres.
const Recorder=preload("res://assets/machines/ta63.gd")
const Manifest=preload("res://assets/machines/ledger.gd")
const Frame=preload("desk07.glb")
const Paint=preload("joinery.gdshader")
const Frost=preload("waterglass.gdshader")
const Steam=preload("tea.gdshader")
const Rub=preload("res://assets/equipment/salt.png")
const Salt=preload("res://assets/machines/brine.png")
const AUX=Color("9cd7ee")
const WARM=Color("ffc98c")
const HONEY=Color("ffb96b")
const CAM={
	"first":[Vector3(-1.27,1.492,3.264),Vector3(.292,1.203,.104),44.,.116],
	"thread":[Vector3(-2.233,1.658,1.97),Vector3(-1.211,1.412,-.926),38.,.103],
	"reel":[Vector3(-2.639,1.87,.24),Vector3(-1.745,1.771,-.933),36.3,.208],
	"glass":[Vector3(-.614,1.774,.42),Vector3(-1.737,1.614,-.839),31.,.184],
	"sign":[Vector3(.443,1.598,1.965),Vector3(1.668,1.322,-1.638),31.5,.087],
	"map":[Vector3(1.396,1.474,1.264),Vector3(1.543,1.393,-1.599),31.,.083],
	"hands":[Vector3(.549,1.589,.971),Vector3(.632,.844,.299),33.,.21],
	"cup":[Vector3(-.383,1.12,1.037),Vector3(-.154,.913,.453),32.,.317],
	"chair":[Vector3(.09,1.423,3.124),Vector3(.521,.994,1.791),36.,.267],
	"air":[Vector3(1.134,1.457,1.569),Vector3(3.283,1.733,1.387),44.,.119],
	"sender":[Vector3(-.357,1.32,.978),Vector3(.197,1.157,-.086),29.,.251],
	"lamp":[Vector3(-1.449,1.398,.98),Vector3(-.196,1.297,.049),34.,.304],
	"desk":[Vector3(-.309,1.356,1.179),Vector3(.578,.936,.17),34.,.159],
	"watch":[Vector3(-1.742,1.81,-.198),Vector3(-1.246,1.744,-.867),31.5,.064],
	"room":[Vector3(-2.931,1.96,3.724),Vector3(-.36,1.252,.071),50.,.067],
	"sky":[Vector3(2.65,1.617,1.084),Vector3(3.131,1.693,1.287),44.,.0],
	"final":[Vector3(-1.482,1.218,2.987),Vector3(.517,1.197,.434),43.,.166]
}
var frame:Node3D
var ta:=Recorder.new()
var board:=Manifest.new()
var camera:Camera3D
var env:Environment
var lens:CameraAttributesPractical
var finish:ShaderMaterial
var storm:ShaderMaterial
var air:Array[ShaderMaterial]=[]
var movie:=true
var high:=true
var now:=.0
var dawn:=.0
var power:=.87
var portrait:=false
var glow:Light3D
var window0:Light3D
var office:Light3D
var back:Light3D
var ceiling:Light3D
var letter:MeshInstance3D
var mail:Array[MeshInstance3D]=[]
var scene_default:=Vector3(.0,.0,.0)
var eye:=Vector3.ZERO
var target:=Vector3.ZERO
var field:=40.
var depth:=.093
var old_eye:=Vector3.ZERO
var old_target:=Vector3.ZERO
var old_field:=.0
var old_depth:=.0
var shot:="first"
var ease:=1.
var slide:=1.
var sway:=.0
var travel:=0.
var ramp:=.0
var silence:=false
var reduced:=false
var project_lights:Array[Light3D]=[]
var side:=0.
var cards_on:=0
var armature:=false

func start(full:=true)->void:
	high=full
	frame=Frame.instantiate()
	add_child(frame)
	finish=ShaderMaterial.new()
	finish.shader=Paint
	finish.set_shader_parameter("rub",Rub)
	finish.set_shader_parameter("water",Salt)
	for m:MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
		m.material_override=finish
		m.lod_bias=36.
	add_child(ta)
	ta.setup()
	ta.scale=Vector3.ONE*1.149
	ta.position=Vector3(-1.967,.092,-1.211)
	ta.set_duration(120.)
	ta.set_power(.93)
	ta.transport(.115,1.,"A",.246,.0)
	add_child(board)
	board.setup()
	board.position=Vector3(1.585,.056,-1.712)
	board.scale=Vector3.ONE*.831
	board.set_light_scale(.521)
	board.pose(0.,[],.76)
	for m:MeshInstance3D in find_children("*","MeshInstance3D",true,false):m.lod_bias=26.
	camera=Camera3D.new()
	add_child(camera)
	camera.near=.013
	camera.far=28.
	_build_environment()
	_lights()
	_window()
	_markings()
	_work()
	transition("first",0.)
	camera.make_current()
	update(0.)

func _build_environment()->void:
	env=Environment.new()
	camera.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("111f2a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("86a6c9")
	env.ambient_light_energy=.271
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	var material:=ProceduralSkyMaterial.new()
	material.sky_top_color=Color("7aaebe")
	material.sky_horizon_color=Color("d6b791")
	material.ground_bottom_color=Color("233447")
	material.ground_horizon_color=Color("617586")
	material.sky_energy_multiplier=.72
	material.ground_energy_multiplier=.37
	env.sky=Sky.new()
	env.sky.sky_material=material
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.026
	env.tonemap_white=4.84
	env.ssao_radius=.329
	env.ssao_intensity=2.868
	env.ssao_power=1.28
	env.ssao_detail=.657
	env.ssao_light_affect=.391
	env.ssao_sharpness=.867
	env.ssil_radius=.651
	env.ssil_intensity=1.116
	env.ssil_sharpness=.91
	env.fog_enabled=true
	env.fog_density=.0186
	env.fog_light_color=Color("687d88")
	env.fog_light_energy=.362
	env.volumetric_fog_density=.0152
	env.volumetric_fog_albedo=Color("b8cfe4")
	env.volumetric_fog_length=9.8
	env.volumetric_fog_detail_spread=1.97
	env.volumetric_fog_ambient_inject=.092
	env.volumetric_fog_gi_inject=.0
	env.glow_enabled=true
	env.glow_intensity=.646
	env.glow_strength=.943
	env.glow_bloom=.021
	env.glow_hdr_threshold=1.083
	env.glow_hdr_scale=1.597
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:env.set_glow_level(i,[.0,.147,.237,.236,.192,.108,.047][i])
	env.adjustment_enabled=true
	env.adjustment_contrast=1.052
	env.adjustment_saturation=.946
	lens=CameraAttributesPractical.new()
	camera.attributes=lens
	lens.dof_blur_amount=.124
	set_quality(high)

func set_quality(high_detail:bool)->void:
	high=high_detail
	var plus:=high and RenderingServer.get_current_rendering_method()=="forward_plus"
	env.ssao_enabled=plus
	env.ssil_enabled=plus
	env.volumetric_fog_enabled=plus
	env.glow_enabled=high
	for light:Light3D in project_lights:
		light.shadow_enabled=high or light==glow or light==window0

func _spot(label:String,from:Vector3,at:Vector3,hue:Color,energy:float,distance:float,angle:float,size0:float=.15,shadows:=false)->SpotLight3D:
	var light:=SpotLight3D.new()
	add_child(light)
	light.name=label
	light.light_color=hue
	light.light_energy=energy
	light.light_specular=.502
	light.light_size=size0
	light.spot_angle=angle
	light.spot_range=distance
	light.spot_attenuation=1.684
	light.spot_angle_attenuation=1.217
	light.shadow_enabled=shadows
	light.shadow_bias=.043
	light.shadow_normal_bias=.731
	light.shadow_blur=1.194
	light.light_volumetric_fog_energy=.769
	light.look_at_from_position(from,at,Vector3.FORWARD if absf((at-from).normalized().y)>.984 else Vector3.UP)
	if shadows:project_lights.append(light)
	return light

func _fill(name0:String,where:Vector3,color:Color,energy:float,r:float,size0:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	add_child(light)
	light.name=name0
	light.position=where
	light.light_color=color
	light.light_energy=energy
	light.light_size=size0
	light.light_specular=.208
	light.omni_range=r
	light.omni_attenuation=1.399
	light.light_volumetric_fog_energy=.104
	return light

func _lights()->void:
	glow=_spot("Reading",Vector3(-.171,1.368,.109),Vector3(.054,.824,.327),HONEY,.908,2.52,67.,.063,true)
	glow.light_volumetric_fog_energy=1.349
	_fill("Bounce",Vector3(-.121,1.19,.138),WARM,.174,1.742,.092)
	_spot("CeilingLeft",Vector3(-2.515,2.752,-.521),Vector3(-1.727,.896,-1.149),Color("ffe0b5"),1.911,3.977,62.,.28,true)
	_spot("Contacts",Vector3(2.052,2.74,-.476),Vector3(1.563,.866,-1.31),AUX,2.313,4.738,69.,.24,false)
	ceiling=_spot("Ceiling",Vector3(.12,2.724,-.597),Vector3(.21,.471,1.041),Color("c5dce5"),2.146,4.197,65.,.292,true)
	window0=_spot("Window",Vector3(3.036,1.949,1.103),Vector3(-.701,.665,.291),Color("83caff"),5.961,6.98,62.,.287,true)
	window0.light_volumetric_fog_energy=1.653
	office=_fill("Console",Vector3(-1.007,1.66,.987),Color("b9dafa"),.804,3.86,.186)
	_fill("Dials",Vector3(-2.387,1.43,-.076),WARM,.341,2.7,.126)
	_spot("Wing",Vector3(-.546,2.015,3.224),Vector3(.614,1.207,1.718),Color("ffd4a7"),2.059,3.83,43.,.266,false)
	_fill("Corridor",Vector3(-.899,.41,3.013),Color("d7ac73"),.436,3.2,.189)
	back=_fill("FarDeck",Vector3(.876,2.139,3.936),Color("779ab9"),1.262,4.87,.117)
	_fill("TaskLight",Vector3(1.317,1.364,-.284),Color("ffb26c"),.212,1.979,.186)
	set_quality(high)

func _quad(size0:Vector2,at:Vector3,rot:Vector3,mat:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=size0
	m.mesh=quad
	m.position=at
	m.rotation=rot
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _window()->void:
	storm=ShaderMaterial.new()
	storm.shader=Frost
	storm.set_shader_parameter("brine",Salt)
	storm.set_shader_parameter("salt",Rub)
	for i in 3:
		_quad(Vector2(.842,1.742),Vector3(3.123,1.71,.297+i*1.036),Vector3(0,-PI*.5,0),storm)
	for i in 3:
		var f:=ShaderMaterial.new()
		f.shader=Steam
		f.set_shader_parameter("source0",Salt)
		f.set_shader_parameter("seed",.2661*i+.41)
		air.append(f)
		_quad(Vector2(.151,.214+i*.053),Vector3(-.194+i*.003,1.051+i*.0265,.481+i*.006),Vector3(.0,i*1.04,.0),f)

func _markings()->void:
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Bahnschrift","Consolas","Segoe UI","Arial"])
	font.font_weight=600
	var cn:=SystemFont.new()
	cn.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","SimHei"])
	for j in 6:
		var t:=Label3D.new()
		t.font=font
		t.font_size=52
		t.pixel_size=.000241
		t.outline_size=0
		t.text="N  ·  %02d"%(j+1)
		t.modulate=Color("101b22")
		t.position=Vector3(1.36,.845+j*.056,.45886)
		t.double_sided=false
		t.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
	for row in [["07",Vector3(.451,.958,1.925),.00144],["值  班  席",Vector3(.451,.91,1.925),.000334],["L  0 7",Vector3(-.308,2.062,-1.361),.00148]]:
		var t:=Label3D.new()
		t.font=cn if row[0].begins_with("值") else font
		t.font_size=60
		t.pixel_size=row[2]
		t.outline_size=0
		t.text=row[0]
		t.position=row[1]
		t.modulate=Color("10202a")
		t.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)

func _work()->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("efdbb0")
	mat.roughness=.817
	letter=_quad(Vector2(.44,.264),Vector3(.6,.854,.326),Vector3(-PI*.5,-.081,.0),mat)
	letter.hide()
	for k in 6:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color("eddeb8")
		m.roughness=.846
		var card:=_quad(Vector2(.313,.181),Vector3(1.36,.867+.056*k,.386),Vector3(-PI*.5,.014*sin(.78*k),0.),m)
		card.hide()
		mail.append(card)

func postcard(texture:Texture2D,index:=-1)->void:
	var card:=letter if index<0 else mail[index]
	(card.material_override as StandardMaterial3D).albedo_texture=texture
	card.visible=texture!=null

func transition(key:String,seconds:=.927)->void:
	sway=.0
	old_eye=eye
	old_target=target
	old_field=field
	old_depth=depth
	shot=key
	ease=.0
	travel=seconds
	if seconds<=.001 or reduced:
		_shoot(1.)
		ease=1.
	_apply()

func _shoot(t:float)->void:
	var s:Array=CAM[shot]
	var wt:=smoothstep(.0,1.,t)
	eye=old_eye.lerp(s[0],wt)
	target=old_target.lerp(s[1],wt)
	field=lerpf(old_field,s[2],wt)
	depth=lerpf(old_depth,s[3],wt)

func _apply()->void:
	var destination:=target
	var where:=eye
	var amount:=.0 if reduced else 1.
	if movie:
		var d:=sway*.327
		var n:=where.direction_to(destination)
		var drift:=(n.cross(Vector3.UP)).normalized()
		var z:=where.distance_to(destination)
		where+=amount*(drift*(.028*z*sin(d*.663))+Vector3.UP*.011*z*sin(d*.775)+n*.016*z*sin(d*.366))
	destination+=Vector3.UP*amount*.00194*sin(sway*1.022)
	camera.look_at_from_position(where,destination)
	var ar:=get_viewport().get_visible_rect().size.aspect()
	var a:=maxf(1.,1.584/ar)
	camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(field*.5))*a))
	var focus:=where.distance_to(destination)
	lens.dof_blur_far_enabled=high and depth>.004
	lens.dof_blur_near_enabled=high and depth>.004
	lens.dof_blur_amount=depth
	lens.dof_blur_near_distance=maxf(.029,focus*.671)
	lens.dof_blur_far_distance=focus*1.164
	lens.dof_blur_near_transition=maxf(.282,focus*.351)
	lens.dof_blur_far_transition=maxf(.576,focus*.728)

func update(dt:float)->void:
	now+=dt
	sway+=dt
	if ease<.999999:
		ease=clampf(ease+dt/maxf(.001,travel),0.,1.)
		_shoot(ease)
	_apply()
	var subtle:=1.+.0052*sin(now*45.02)+.0021*sin(now*74.)
	finish.set_shader_parameter("power",power*subtle)
	finish.set_shader_parameter("hour",now)
	storm.set_shader_parameter("now",now)
	storm.set_shader_parameter("dawn",dawn)
	for mat:ShaderMaterial in air:mat.set_shader_parameter("now",now)
	glow.light_energy=.908*power*subtle
	ceiling.light_energy=2.146*(.793+power*.219)
	window0.light_color=Color("78c8ff").lerp(Color("ffcea1"),dawn)
	window0.light_energy=5.962+dawn*1.381
	office.light_energy=.812*power
