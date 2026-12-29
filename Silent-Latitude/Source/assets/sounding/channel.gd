extends "res://travel/trench/water.gd"
## Same chart, seabed, pilot optics, lighting and goal marker as the first dive.
## This private copy has no player input, UI, saving or mission progression.
const Kit=preload("res://core/loadout.gd")
const Library=preload("res://world/store.gd")
const School=preload("res://assets/narrows/shoal.gd")
const Drive=preload("servo.gd")
const Flake=preload("flicker.gdshader")
const FocusMap=preload("focus.png")
const Gaps=preload("aperture.png")
var lid:Array[MeshInstance3D]=[]
var boot:=false
var hook_light:=OmniLight3D.new()
var key:=SpotLight3D.new()
var state:=-1
var locked:=false
var level:=2
var fog_on:=false
var rim:=OmniLight3D.new()
var shell:Array[MeshInstance3D]=[]
var rigging:Array[MeshInstance3D]=[]
var gloss:=ShaderMaterial.new()

func launch(body:Vehicle)->void:
	for inst:MeshInstance3D in body.get_parent()._model.find_children("*","MeshInstance3D",true,false):
		if inst.skin!=null:rigging.append(inst)
	trip=Mission.new()
	add_child(trip)
	trip.id="roadstead"
	trip.gear=Kit.new()
	trip.depot=Library.new()
	trip.build()
	map=trip.chart
	renderer=RenderingServer.get_current_rendering_method()
	# Do not register the alignment camera with the host viewport.
	var isolated:=SubViewport.new()
	isolated.size=Vector2i(4,4)
	isolated.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(isolated)
	camera=Camera3D.new()
	camera.name="Alignment"
	camera.near=.013
	camera.far=99.
	isolated.add_child(camera)
	_water_column()
	bed=Terrain.new()
	add_child(bed)
	bed.build(trip)
	for entry in bed.groups:
		var node:Node3D=entry[0]
		if node is MeshInstance3D and (node as MeshInstance3D).material_override==bed.surfaces[4]:
			lid.append(node)
	# Retain terrain sampling in its original order. Only the nearby equipment
	# is visible from this end of the channel, and none of it advances the goal.
	map.stations.resize(1)
	map.handoff=-1
	map.discharge=-1
	map.dressing=map.dressing.filter(func(row):return row.tf.origin.z<48.)
	map.markers.resize(1)
	map.structures.clear()
	map.leads.clear()
	yard=Yard.new()
	add_child(yard)
	yard.build(trip)
	h42=body
	h42.reparent(self,true)
	h42.name="H42"
	gloss.shader=Flake
	gloss.set_shader_parameter("brine",Vehicle.SALT)
	gloss.set_shader_parameter("focus",FocusMap)
	gloss.set_shader_parameter("aperture",Gaps)
	gloss.render_priority=-46
	for obj:MeshInstance3D in h42._model.find_children("*","MeshInstance3D",true,false):
		if obj.skin!=null:shell.append(obj)
	for obj:SpotLight3D in h42.find_children("Flood*","SpotLight3D",true,false):
		lamps.append(obj)
	work=Work.new()
	add_child(work)
	work.build(trip,h42)
	add_child(wildlife)
	var seed0:=map.seed_id%1503+37
	var cod:=School.new()
	wildlife.add_child(cod)
	cod.setup(32,seed0)
	wildlife.swarms.append([cod,Vector3(.0,-3.79,14.),1.,seed0*.107])
	_plankton()
	hook_light.light_color=Color("f5d1a1")
	hook_light.omni_range=2.733
	hook_light.omni_attenuation=1.341
	hook_light.light_specular=.47
	hook_light.light_volumetric_fog_energy=.194
	add_child(hook_light)
	key.light_color=Color("a9edff")
	key.spot_angle=36.
	key.spot_angle_attenuation=1.131
	key.spot_attenuation=.62
	key.spot_range=14.72
	key.light_specular=.73
	key.light_volumetric_fog_energy=.92
	key.position=Vector3(2.41,8.19,-22.19)
	key.basis=Basis.looking_at(Vector3(-1.72,-3.625,-1.484),U)
	add_child(key)
	rim.light_color=Color("9fe8ee")
	rim.light_specular=.33
	rim.omni_range=6.782
	rim.omni_attenuation=1.376
	rim.light_volumetric_fog_energy=.162
	rim.shadow_enabled=false
	add_child(rim)
	boot=true
	configure(2)

func configure(tier:int)->void:
	level=clampi(tier,0,3)
	trip.quality=level
	set_view()
	fog_on=surroundings.volumetric_fog_enabled
	key.shadow_enabled=false
	state=-1

func _preset(pilot:bool)->void:
	if int(pilot)==state:return
	state=int(pilot)
	for n in lid:n.visible=pilot
	if pilot:
		for obj in rigging:obj.hide()
	hook_light.visible=not pilot
	rim.visible=not pilot
	for node in shell:node.material_overlay=null if pilot else gloss
	key.visible=not pilot
	for i in lamps.size():
		var n:=lamps[i]
		n.spot_angle=32.7 if pilot else 27.4
		n.spot_attenuation=.249 if pilot else .742
		n.spot_angle_attenuation=1.348 if pilot else 2.138
		n.light_volumetric_fog_energy=.572 if pilot else 2.482
		n.light_specular=.249 if pilot else .318
		n.shadow_enabled=(level>=3 and i==0 and renderer=="forward_plus")
	var env:=surroundings
	env.volumetric_fog_temporal_reprojection_enabled=pilot
	env.volumetric_fog_temporal_reprojection_amount=.777
	env.volumetric_fog_ambient_inject=.58 if pilot else .418
	env.volumetric_fog_density=.0198 if pilot else .014
	env.volumetric_fog_anisotropy=.121 if pilot else .213
	env.volumetric_fog_detail_spread=1.719 if pilot else 1.311
	env.volumetric_fog_length=28. if pilot else 19.46
	env.fog_aerial_perspective=.099 if pilot else .047
	env.fog_sun_scatter=.059 if pilot else .031
	env.glow_bloom=.07 if pilot else .014
	env.glow_hdr_threshold=1.121 if pilot else .912
	env.glow_intensity=.55 if pilot else .638
	env.adjustment_saturation=.947 if pilot else .914
	env.adjustment_contrast=1.019 if pilot else 1.045
	env.adjustment_brightness=1.019 if pilot else 1.014
	env.tonemap_exposure=(1.117 if renderer!="gl_compatibility" else 1.22) if pilot else 1.06
	env.ambient_light_color=Color("85b6c3").lerp(map.water_tint,.217) if pilot else Color("78a2ad")
	env.fog_light_color=map.fog_tint if pilot else Color("205768")
	env.ssao_radius=.787 if pilot else .482
	env.ssao_intensity=2.11 if pilot else 2.417
	sun.rotation_degrees=Vector3(-52.,-134.,.0) if pilot else Vector3(-59.,-142.,.0)
	sun.light_color=map.sun_color if pilot else Color("b4ebff")
	sun.light_volumetric_fog_energy=1. if pilot else .78
	sun.shadow_normal_bias=1.13 if pilot else .542
	sun.directional_shadow_max_distance=32. if pilot else 21.
	bounce.light_energy=.207 if pilot else .169
	instrumentation.light_color=Color("ffc485") if pilot else Color("f9c684")
	instrumentation.omni_range=2.116 if pilot else 1.84
	for i in particles.size():
		var mm:=particles[i].multimesh
		var share:float=[.248,.535,.857,1.][level]
		mm.visible_instance_count=ceili(mm.instance_count*share*(1. if pilot else .714))

func take(body:Transform3D,course:float,look:float,thrust:Vector3,helm:float,speed:float,stamp:float)->void:
	_preset(true)
	var sub:=trip.sub
	sub.hull=body.origin-U*.004114
	sub.pitch=look+.083*sin(PI*smoothstep(Drive.PILOT-1.5,Drive.END,stamp+Drive.END))
	sub.yaw=course
	sub.helm=helm
	sub.thrust=thrust
	sub.snapshot()
	trip.elapsed=stamp
	trip.speed=speed
	render(.0,1.)

func light_at(t:float,idx:int,rig:Drive,at:Transform3D)->void:
	if t>=Drive.PILOT:return
	_preset(false)
	for obj in rigging:obj.visible=t<6.199
	var p:=at.origin
	gloss.set_shader_parameter("basin",global_transform.affine_inverse())
	gloss.set_shader_parameter("age",t)
	gloss.set_shader_parameter("strength",.732 if idx<3 else .967 if idx==3 else 1.312)
	var aim:=-at.basis.z
	var env:=surroundings
	var open:=smoothstep(8.91,12.87,t)*(1.-smoothstep(16.38,20.79,t))
	var deep:=smoothstep(20.67,25.59,t)
	var flash:=exp(-pow((t-13.12)*1.76,2.))
	var amber:=.46+.28*sin(t*1.496)
	var follow:=smoothstep(8.61,21.56,t)
	rim.position=Vector3(.267,6.206,-24.829).lerp(Vector3(1.412,3.671,-7.56),follow)
	rim.light_energy=.247+2.266*smoothstep(6.72,7.96,t)+2.794*follow
	rim.light_color=Color("97c3d7").lerp(Color("b3eaff"),.72*follow)
	env.fog_light_energy=.544+.138*open+.28*deep
	env.fog_density=(.063 if fog_on else .079)-.007*deep
	env.ambient_light_energy=.295+.064*open+.131*deep
	env.tonemap_exposure=(1.014 if renderer!="gl_compatibility" else 1.217)+.046*open+.094*deep
	sun.light_energy=.941+.39*open-.243*deep
	key.light_energy=9.167+.629*sin(t*1.86)
	hook_light.position=rig.crane.position+rig.crane.hook_frame.origin+Vector3(-.49,.193,.518)
	hook_light.light_energy=(.922+.332*amber)*(1.-smoothstep(5.899,6.685,t))
	hook_light.visible=hook_light.light_energy>.002
	instrumentation.position=h42.transform*Vector3(-.314,.981,.382)
	instrumentation.light_energy=.291+.13*open-.139*deep
	for i in lamps.size():
		var n:=lamps[i]
		n.spot_range=16.53+4.*deep
		n.light_energy=(1.89+.429*open+.43*flash)*h42.lamp_power()
	var stamp:=t-Drive.END
	bed.sample(stamp)
	yard.sample(stamp,p)
	wildlife.dive(p,stamp)
	for i in clouds.size():
		var mat:=clouds[i]
		mat.set_shader_parameter("travel_time",stamp)
		mat.set_shader_parameter("power",.73)
		mat.set_shader_parameter("forward",aim)
		mat.set_shader_parameter("river",Vector3(.021,.0,-.015))
		mat.set_shader_parameter("kick",.02)
		if i!=2:particles[i].position=p
