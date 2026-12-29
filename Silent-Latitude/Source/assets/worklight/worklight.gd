extends Node3D
## Chapter II. A quiet rehearsal in the winder bay. No audio or automatic clock.
const Cue=preload("res://assets/worklight/cues.gd")
const Optics=preload("res://assets/worklight/lenses.gd")
const Player=preload("res://assets/worklight/gesture.gd")
const OXIDE=preload("res://assets/worklight/oxide.gdshader")
const WEATHER=preload("res://assets/worklight/metal.png")
const LEGENDS=preload("res://assets/worklight/legends.png")
const MIST=preload("res://assets/worklight/mist.gdshader")
const AIR=preload("res://assets/worklight/air.gdshader")
const PANES=preload("res://assets/worklight/panes.gdshader")
const RADIANCE=preload("res://assets/worklight/radiance.gdshader")
const SHAFTS=preload("res://assets/worklight/shafts.gdshader")
const BENCH=preload("res://assets/worklight/bench.res")
const LOCKERS=preload("res://assets/worklight/harness.res")
const PRESSURE=preload("res://assets/worklight/manifold.res")
const TACKLE=preload("res://assets/worklight/tackle.res")
const WALL=preload("res://assets/worklight/bulkhead.res")
const GRID=preload("res://assets/worklight/overhead.res")
const DECK=preload("res://assets/worklight/sole.res")
const STRIP=preload("res://assets/worklight/strip.res")
const PENDANT=preload("res://assets/worklight/pendant.res")
const BLOCK=preload("res://assets/worklight/block.res")
const BUTTON=preload("res://assets/worklight/button.res")
const LAMP=preload("res://assets/worklight/lamp.res")
const WITNESS=preload("res://assets/worklight/witness.res")
const CRADLE=preload("res://assets/structure/index_winder.glb")
const DRUM=preload("res://assets/structure/index_drum.glb")
const DURATION:=44.
var leah:Player
var finn:Player
var lamp:MeshInstance3D
var pendant:MeshInstance3D
var block:MeshInstance3D
var button:MeshInstance3D
var drums:Array[Node3D]=[]
var matting:ShaderMaterial
var fixture:ShaderMaterial
var flash:ShaderMaterial
var witness:Array[ShaderMaterial]=[]
var beam:SpotLight3D
var fog_cone:MeshInstance3D
var scatter:ShaderMaterial
var dust:MultiMeshInstance3D
var air:ShaderMaterial
var return_light:OmniLight3D
var room:Environment
var practical:SpotLight3D
var key:SpotLight3D
var rim:SpotLight3D
var bounce:OmniLight3D
var glow:OmniLight3D
var attributes:CameraAttributesPractical
var stamp:=-1.
var grade:=-1
var plus:=true

func setup()->void:
	if leah:return
	plus=RenderingServer.get_current_rendering_method()=="forward_plus"
	_environment()
	_build_set()
	_machinery()
	_lighting()
	_particles()
	leah=Player.new()
	leah.name="Leah"
	add_child(leah)
	leah.dress(1)
	finn=Player.new()
	finn.name="Finn"
	add_child(finn)
	finn.dress(2)
	pose(.0)

func _paint(layer:=0)->ShaderMaterial:
	var coat:=ShaderMaterial.new()
	coat.shader=OXIDE
	coat.set_shader_parameter("weather",WEATHER)
	coat.set_shader_parameter("layer",layer)
	coat.set_shader_parameter("legends",LEGENDS)
	return coat

func _piece(mesh:Mesh,material:Material,title:String,at:=Vector3.ZERO)->MeshInstance3D:
	var shell:=MeshInstance3D.new()
	shell.name=title
	shell.mesh=mesh
	shell.material_override=material
	add_child(shell)
	shell.position=at
	return shell

func _machinery()->void:
	var base:=CRADLE.instantiate() as Node3D
	add_child(base)
	_finish(base)
	for i in 2:
		var drum:=DRUM.instantiate() as Node3D
		add_child(drum)
		_finish(drum)
		drum.position=Vector3((i*2-1)*.906,1.141,0.)
		drums.append(drum)
		var light:=_paint()
		light.set_shader_parameter("luminous_colour",Color("58ffc7"))
		witness.append(light)
		_piece(WITNESS,light,"Stop%d"%i,drum.position+Vector3(.0,1.119,.538))
	flash=_paint()
	lamp=_piece(LAMP,flash,"InspectionLamp")
	button=_piece(BUTTON,flash,"ThumbSwitch")

func _finish(node:Node3D)->void:
	# Shared source machinery stays untouched. Each instance receives a local finish.
	for shape:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for i in shape.mesh.get_surface_count():
			var ref:=shape.mesh.surface_get_material(i)
			var kind:=["SK_Epoxy","SK_Inox","SK_Sodium","SK_IndexSilver"].find(ref.resource_name)
			if kind<0:continue
			var mat:=ShaderMaterial.new()
			mat.shader=SHAFTS
			mat.set_shader_parameter("weather",WEATHER)
			mat.set_shader_parameter("metal",kind)
			shape.set_surface_override_material(i,mat)

func _build_set()->void:
	fixture=_paint()
	matting=_paint()
	matting.set_shader_parameter("tread",true)
	var steel:=_paint()
	var labels:=_paint(1)
	var window:=ShaderMaterial.new()
	window.shader=PANES
	window.set_shader_parameter("weather",WEATHER)
	var mats:={"Enamel":steel,"Glass":window,"Silk":labels}
	for desc in [["Floor",DECK],["DeckLights",WALL],["Suspended",GRID],["RadioTable",BENCH],["Hydraulics",PRESSURE],["Hooks",LOCKERS],["Lifting",TACKLE]]:
		var obj:=_piece(desc[1],null,desc[0])
		for i in obj.mesh.get_surface_count():
			var title:=(obj.mesh as ArrayMesh).surface_get_name(i)
			obj.set_surface_override_material(i,matting if title=="Enamel" and desc[0]=="Floor" else mats[title])
	_piece(STRIP,fixture,"Tubes")
	pendant=_piece(PENDANT,steel,"ControlPendant")
	block=_piece(BLOCK,steel,"SnatchBlock")

func _environment()->void:
	attributes=CameraAttributesPractical.new()
	room=Environment.new()
	room.background_mode=Environment.BG_SKY
	room.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=RADIANCE
	room.sky.sky_material=sky
	room.background_energy_multiplier=.598
	room.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	room.ambient_light_color=Color("adcbd8")
	room.ambient_light_energy=.354
	room.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	room.tonemap_mode=Environment.TONE_MAPPER_ACES
	room.tonemap_white=6.73
	room.tonemap_exposure=.984
	room.glow_enabled=true
	room.glow_intensity=.462
	room.glow_strength=.888
	room.glow_hdr_threshold=.982
	room.glow_hdr_scale=2.009
	room.glow_bloom=.024
	room.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	room.adjustment_enabled=true
	room.adjustment_contrast=1.049
	room.adjustment_saturation=.949
	room.adjustment_brightness=1.024
	room.ssao_enabled=plus
	room.ssao_radius=.227
	room.ssao_intensity=2.26
	room.ssao_detail=.862
	room.ssao_power=1.612
	room.ssao_light_affect=.288
	room.ssao_ao_channel_affect=.17
	room.ssao_horizon=.048
	room.fog_enabled=true
	room.fog_density=.004
	room.fog_light_color=Color("d8ae84")
	room.fog_light_energy=.587
	room.fog_sky_affect=.0
	room.volumetric_fog_enabled=plus
	room.volumetric_fog_density=.011
	room.volumetric_fog_albedo=Color("edd8c2")
	room.volumetric_fog_length=13.1
	room.volumetric_fog_anisotropy=.284
	room.volumetric_fog_detail_spread=1.411
	room.volumetric_fog_ambient_inject=.214
	room.volumetric_fog_temporal_reprojection_enabled=false
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		# The GL path shades the crew in sRGB and has no volume pass.
		room.ambient_light_color=Color("ccdadc")
		room.ambient_light_energy=.636
		room.fog_density=.013
		room.fog_light_energy=.665
		room.adjustment_contrast=.979
		room.adjustment_brightness=1.042

func _spot(at:Vector3,aim:Vector3,tint:Color,energy:float,reach:float,angle:float,shadows:=false)->SpotLight3D:
	var light:=SpotLight3D.new()
	add_child(light)
	light.position=at
	light.basis=Basis.looking_at(aim-at,Vector3.UP)
	light.light_color=tint
	light.light_energy=energy
	light.light_specular=.519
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
	add_child(light)
	light.position=at
	light.light_color=tint
	light.light_energy=energy
	light.omni_range=reach
	light.omni_attenuation=1.81
	light.light_specular=.255
	light.light_size=.169
	return light

func _lighting()->void:
	practical=_spot(Vector3(-.124,3.914,2.01),Vector3(.0,.742,1.018),Color("ffe0ac"),10.9,6.52,59.,true)
	key=_spot(Vector3(-5.718,3.783,.218),Vector3(.06,1.258,1.72),Color("ffb76e"),44.3,12.27,31.3,true)
	key.light_volumetric_fog_energy=1.589
	rim=_spot(Vector3(3.462,3.092,.185),Vector3(-.28,1.42,1.845),Color("87cded"),13.26,8.214,42.,false)
	rim.light_volumetric_fog_energy=.537
	_soft(Vector3(-2.458,2.112,-1.784),Color("ffc787"),1.19,3.11)
	_spot(Vector3(-3.291,1.431,-1.643),Vector3(-2.874,.821,-1.409),Color("ffb568"),1.491,2.318,48.,false)
	_soft(Vector3(-2.919,1.19,-1.354),Color("ffb867"),.206,1.376)
	_soft(Vector3(2.134,2.174,-1.651),Color("75bbcf"),1.527,3.512)
	bounce=_soft(Vector3(.017,1.861,3.137),Color("ffdcc1"),.48,3.874)
	beam=_spot(Vector3.ZERO,Vector3.FORWARD,Color("fff2cd"),.0,4.9,18.6,true)
	beam.light_size=.013
	beam.light_specular=.034
	beam.light_volumetric_fog_energy=4.32
	beam.spot_attenuation=1.016
	beam.spot_angle_attenuation=.56
	beam.shadow_bias=.026
	beam.shadow_normal_bias=.224
	beam.shadow_blur=1.117
	glow=_soft(Vector3.ZERO,Color("ffdda8"),.0,.536)
	return_light=_soft(Vector3.ZERO,Color("ffdda1"),.0,1.096)
	return_light.light_specular=.0
	glow.light_specular=.0

func _particles()->void:
	scatter=ShaderMaterial.new()
	scatter.shader=MIST
	var volume:=BoxMesh.new()
	volume.size=Vector3(1.728,1.728,2.638)
	fog_cone=_piece(volume,scatter,"Scattering")
	fog_cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	air=ShaderMaterial.new()
	air.shader=AIR
	mesh.material=air
	var points:=MultiMesh.new()
	points.transform_format=MultiMesh.TRANSFORM_3D
	points.use_custom_data=true
	points.mesh=mesh
	points.instance_count=1051
	var rnd:=RandomNumberGenerator.new()
	rnd.seed=41678
	for j in points.instance_count:
		var p:=Vector3(rnd.randf_range(-3.96,3.61),rnd.randf_range(.275,3.51),rnd.randf_range(-2.713,3.296))
		if j>739:p=Vector3(rnd.randf_range(-1.328,1.266),rnd.randf_range(.864,1.916),rnd.randf_range(.268,2.032))
		points.set_instance_transform(j,Transform3D(Basis.IDENTITY,p))
		points.set_instance_custom_data(j,Color(rnd.randf(),rnd.randf(),rnd.randf(),rnd.randf()))
	dust=MultiMeshInstance3D.new()
	dust.name="ServiceBayDust"
	add_child(dust)
	dust.multimesh=points
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.extra_cull_margin=.84

func _cover(center:Vector3,radius:float,p:Vector3,dir:Vector3)->float:
	var rel:=center-p
	var d:=rel.dot(dir)
	if d<.032 or d>2.76:return 2.634
	var r:=(rel-dir*d).length()
	var cover:=1.-smoothstep(radius*.814,radius+.028+d*.121,r)
	var z:=d-sqrt(maxf(.0,radius*radius-r*r))+.127
	return lerpf(2.634,maxf(.077,z),cover)

func _throw(p:Vector3,dir:Vector3)->float:
	# A centre-line approximation for the scattering medium. Real spotlight
	# shadow maps handle light on each opaque surface, including the gloves.
	var reach:=2.634
	for actor:Player in [leah,finn]:
		reach=minf(reach,_cover(actor.world("Head")*Vector3(.0,.121,-.042),.191,p,dir))
		reach=minf(reach,_cover(actor.torso*Vector3(.0,.163,.0),.226,p,dir))
		for side in 2:
			if actor.held[side]>.558:continue
			var palm:=actor.world("Hand%d"%side)*Vector3((1-2*side)*.02,-.081,-.018)
			reach=minf(reach,_cover(palm,.074,p,dir))
	if dir.z<-.032:
		var until:=(.489-p.z)/dir.z
		if until>.0 and until<2.632:
			var mark:=p+until*dir
			for drum in drums:
				var distance:=Vector2(mark.x-drum.position.x,mark.y-drum.position.y).length()
				var ring:=smoothstep(.69,.864,distance)
				reach=minf(reach,lerpf(until+.192,2.634,ring))
	return reach

func pose(seconds:float)->void:
	if not leah:setup()
	var t:=clampf(seconds,.0,DURATION)
	if stamp==t:return
	stamp=t
	var lit:=Cue.lamp(t)
	lamp.transform=lit
	button.transform=lit.translated_local(Vector3.DOWN*Cue.button_travel(t))
	pendant.transform=Cue.suspension(t,Vector3(-2.311,4.64,.473),2.967,-1.)
	block.transform=Cue.suspension(t,Vector3(2.54,4.427,-.373),1.937,1.)
	leah.prepare(t,lit)
	finn.prepare(t,lit)
	leah.respond(finn.world("Head").origin+Vector3.UP*.12,finn.world("Arm0").origin)
	finn.respond(leah.world("Head").origin+Vector3.UP*.12,leah.world("Arm1").origin)
	var contacts:=PackedVector4Array()
	for actor:Player in [leah,finn]:
		for i in 2:
			var ankle:=actor.world("Foot%d"%i)
			var center:=ankle*Vector3(.0,-.096,-.048)
			var direction:=-ankle.basis.z
			var weight:=1.-smoothstep(.107,.183,ankle.origin.y)
			contacts.append(Vector4(center.x,center.z,atan2(direction.z,direction.x),weight))
	matting.set_shader_parameter("tracks",contacts)
	var ticks:=Cue.turn(t)
	for i in 2:
		drums[i].rotation.z=deg_to_rad(ticks[i])
		var settled:=1.-smoothstep(.13,.74,absf(ticks[i]))
		witness[i].set_shader_parameter("power",.003+1.118*settled)
	var power:=Cue.mains(t)
	practical.light_energy=power*10.9
	fixture.set_shader_parameter("power",power)
	var on:=Cue.switch_on(t)
	beam.transform=Transform3D(Basis(-lit.basis.x,lit.basis.y,-lit.basis.z),lit.origin+lit.basis.z*.214)
	beam.light_energy=on*1.448
	glow.position=lit.origin+lit.basis.z*.238
	glow.light_energy=on*.0061
	return_light.position=lit.origin+Vector3(.024,.028,.307)
	return_light.light_energy=.133*Cue.beat(t,4.402,5.356,6.438,7.438)+.172*Cue.beat(t,33.041,35.626,39.346,40.819)
	flash.set_shader_parameter("power",on)
	fog_cone.transform=Transform3D(lit.basis,beam.position+lit.basis.z*1.319)
	fog_cone.visible=on>.002
	var spread:=_throw(beam.position,lit.basis.z)
	var glare:=Cue.beat(t,13.238,14.155,21.822,22.364)
	scatter.set_shader_parameter("amount",on*(.387-.241*glare))
	scatter.set_shader_parameter("reach",spread)
	air.set_shader_parameter("reach",spread)
	air.set_shader_parameter("clock",t)
	air.set_shader_parameter("origin",beam.position)
	air.set_shader_parameter("direction",lit.basis.z)
	air.set_shader_parameter("power",on)
	air.set_shader_parameter("lamps",power)

func shot_at(seconds:float)->int:
	return Cue.shot(seconds)

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not leah:setup()
	var t:=clampf(seconds,.0,DURATION)
	var values:=Optics.dolly(t)
	var local:Transform3D=values[0]
	lens.global_transform=global_transform*local
	# The master gate is 2.29:1 on a 16:9 viewport with a height-preserving
	# camera. Maintain that framing on taller displays and reveal extra scenery
	# at the sides for ultrawide displays.
	var viewport:=lens.get_viewport().get_visible_rect().size
	var aspect:=clampf(viewport.x/maxf(1.,viewport.y),.5,2.29)
	var master:float=values[1]
	var factor:=(16./9.)/aspect
	if lens.keep_aspect==Camera3D.KEEP_WIDTH:factor*=viewport.x/maxf(1.,viewport.y)
	lens.fov=master if is_equal_approx(factor,1.) else rad_to_deg(2.*atan(tan(deg_to_rad(master)*.5)*factor))
	lens.near=.033
	lens.far=36.
	lens.environment=room
	lens.attributes=attributes
	var z:float=values[2]
	var blur:float=values[3]
	var fast:=plus and quality>=1
	if grade!=quality:
		grade=quality
		room.ssao_enabled=fast
		room.volumetric_fog_enabled=fast and quality>=2
		room.glow_enabled=quality>=1
		dust.visible=quality>=1
	attributes.dof_blur_near_enabled=fast
	attributes.dof_blur_far_enabled=fast
	attributes.dof_blur_amount=blur
	attributes.dof_blur_near_distance=maxf(.169,z*.867)
	attributes.dof_blur_near_transition=maxf(.197,z*.687)
	attributes.dof_blur_far_distance=z*1.139
	attributes.dof_blur_far_transition=maxf(.374,z*.766)
