extends Node3D
## Refracted polar daylight, the working head and its mounted camera.
## All moving effects consume mission seconds and are paused by the host.
const Mission=preload("res://travel/trench/main.gd")
const Chart=preload("res://travel/trench/chart.gd")
const Vehicle=preload("res://assets/machines/twin_rov.gd")
const Terrain=preload("res://travel/trench/terrain.gd")
const Abyss=preload("res://travel/trench/abyss.gdshader")
const Plankton=preload("res://travel/trench/plankton.gdshader")
const Refract=preload("res://travel/trench/refract.png")
const Yard=preload("res://travel/trench/yard.gd")
const Work=preload("res://travel/trench/service.gd")
const U=Vector3.UP
const F=Vector3.BACK
const R=Vector3.RIGHT
var wildlife:=preload("res://world/fauna.gd").new()
var trip:Mission
var map:Chart
var bed:Terrain
var yard:Yard
var work:Work
var h42:Vehicle
var camera:Camera3D
var surroundings:=Environment.new()
var sun:=DirectionalLight3D.new()
var bounce:=DirectionalLight3D.new()
var particles:Array[MultiMeshInstance3D]=[]
var clouds:Array[ShaderMaterial]=[]
var lamps:Array[SpotLight3D]=[]
var renderer:=""
var clock:=.0
var flood:=1.
var settings:={}
var daylight:=1.
var instrumentation:OmniLight3D
var forward:=Vector3.ZERO
var clarity:=1.
var exhaust:=.0

func build(t:Mission)->void:
	trip=t
	add_child(wildlife)
	wildlife.sound(t)
	map=trip.chart
	renderer=RenderingServer.get_current_rendering_method()
	camera=Camera3D.new()
	camera.name="H42_Pilot"
	camera.near=.013
	camera.far=99.
	camera.current=false
	add_child(camera)
	_water_column()
	bed=Terrain.new()
	bed.name="ContinentalShelf"
	add_child(bed)
	bed.build(trip)
	yard=Yard.new()
	yard.name="SubseaConstruction"
	add_child(yard)
	yard.build(trip)
	h42=Vehicle.new()
	h42.name="H42"
	add_child(h42)
	h42.setup()
	for node:SpotLight3D in h42.find_children("Flood*","SpotLight3D",true,false):
		node.spot_angle=32.7
		node.spot_attenuation=.249
		node.spot_angle_attenuation=1.348
		node.light_volumetric_fog_energy=.572
		lamps.append(node)
	work=Work.new()
	work.name="Worksites"
	add_child(work)
	work.build(trip,h42)
	_plankton()

func _water_column()->void:
	var env:=surroundings
	var fabric:=ShaderMaterial.new()
	fabric.shader=Abyss
	fabric.set_shader_parameter("haze",map.fog_tint)
	fabric.set_shader_parameter("zenith",map.water_tint)
	fabric.set_shader_parameter("nadir",map.fog_tint.darkened(.755))
	fabric.set_shader_parameter("skylight",.88)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=fabric
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("85b6c3").lerp(map.water_tint,.217)
	env.ambient_light_sky_contribution=.365
	env.ambient_light_energy=map.ambient
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.068
	env.tonemap_white=5.27
	env.glow_intensity=.55
	env.glow_bloom=.07
	env.glow_hdr_threshold=1.121
	env.glow_strength=1.13
	env.ssao_radius=.787
	env.ssao_power=1.51
	env.ssao_intensity=2.11
	env.ssao_detail=.59
	env.fog_enabled=true
	env.fog_light_color=map.fog_tint
	env.fog_density=1.47/map.vis_m
	env.fog_light_energy=.86
	env.fog_aerial_perspective=.099
	env.fog_sun_scatter=.059
	env.fog_sky_affect=.836
	env.volumetric_fog_density=.0198
	env.volumetric_fog_albedo=map.water_tint.lerp(Color("6194a7"),.57)
	env.volumetric_fog_length=28.
	env.volumetric_fog_detail_spread=1.719
	env.volumetric_fog_ambient_inject=.58
	env.volumetric_fog_anisotropy=.121
	env.volumetric_fog_temporal_reprojection_amount=.777
	env.volumetric_fog_sky_affect=.398
	camera.environment=env
	add_child(sun)
	add_child(bounce)
	sun.rotation_degrees=Vector3(-52.,-134.,.0)
	sun.light_color=map.sun_color
	sun.light_energy=map.ambient*1.78
	sun.light_indirect_energy=.389
	sun.light_specular=.697
	sun.directional_shadow_max_distance=32.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=.054
	sun.shadow_normal_bias=1.13
	bounce.rotation_degrees=Vector3(-17.,36.,.0)
	bounce.light_color=Color("6987bc")
	bounce.light_energy=.207
	bounce.light_volumetric_fog_energy=.011
	bounce.light_specular=.371
	instrumentation=OmniLight3D.new()
	instrumentation.name="DeckLuminaire"
	instrumentation.omni_range=2.116
	instrumentation.omni_attenuation=1.07
	instrumentation.light_color=Color("ffc485")
	instrumentation.light_energy=.243
	instrumentation.light_volumetric_fog_energy=.057
	instrumentation.shadow_enabled=false
	add_child(instrumentation)

func _particles(amount:int,layer:int,mat:ShaderMaterial,seed0:int)->MultiMeshInstance3D:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed0
	var hull:=QuadMesh.new()
	hull.size=Vector2.ONE
	var node:=MultiMeshInstance3D.new()
	add_child(node)
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=hull
	mesh.instance_count=amount
	for n in amount:
		var info:=Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
		var pose:=Transform3D.IDENTITY
		if layer==2:
			var source:Array=map.vents[n%map.vents.size()]
			pose.origin=source[0]
			info.b=source[1]
		mesh.set_instance_transform(n,pose)
		mesh.set_instance_custom_data(n,info)
	node.multimesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	node.extra_cull_margin=10.5
	particles.append(node)
	return node

func _plankton()->void:
	for i in 3:
		if i==2 and map.vents.is_empty():continue
		var mat:=ShaderMaterial.new()
		mat.shader=Plankton
		mat.set_shader_parameter("refract",Refract)
		mat.set_shader_parameter("layer",i)
		mat.set_shader_parameter("hue",Color("acc3bb") if i==0 else Color("a3a790") if i==1 else map.fog_tint)
		clouds.append(mat)
		_particles([3464,559,112*map.vents.size()][i],i,mat,map.seed_id*11+i)

func set_view()->void:
	var q:=trip.quality
	var high:=renderer=="forward_plus"
	var desktop:=renderer!="gl_compatibility"
	var env:=surroundings
	env.glow_enabled=desktop and q>0
	env.ssao_enabled=high and q>0
	env.volumetric_fog_enabled=high and q>=2
	env.fog_density=(2.34 if env.volumetric_fog_enabled else 2.92)/map.vis_m
	env.adjustment_enabled=desktop and q>0
	env.adjustment_contrast=1.019
	env.adjustment_saturation=.947
	env.adjustment_brightness=1.019
	env.tonemap_exposure=1.117 if desktop else 1.22
	sun.shadow_enabled=q>=1
	for i in lamps.size():
		lamps[i].shadow_enabled=q>=3 and i==0 and high
		lamps[i].shadow_bias=.059
		lamps[i].shadow_normal_bias=.217
	camera.far=[71.,84.,98.,107.][q]
	bed.configure(q)
	yard.configure(q)
	work.configure(q)
	for i in particles.size():
		var mm:=particles[i].multimesh
		mm.visible_instance_count=ceili(mm.instance_count*[.248,.535,.857,1.][q])

func _pose(alpha:float)->void:
	var sub:=trip.sub
	var mode:=trip.mode
	var d:Dictionary=trip.goal
	var pose:=sub.pose(alpha)
	var work_state:=mode==Mission.WORK
	var active:=mode>=Mission.TOOLS
	var p:float=lerpf(trip.last_phase,trip.phase,alpha) if work_state else .0
	var lamp_level:=float(trip.lamp)
	var angle:=lerpf(sub.before_pitch,sub.pitch,alpha)
	var zoom:=trip.zoom
	var wake:=sub.wake
	var diving:=trip.id=="roadstead"
	var day:=smoothstep(.0,45.,trip.here_depth()) if diving else 1.
	daylight=(.86-.674*day) if diving else (.362 if trip.id=="array" else .419 if trip.id=="suture" else .348)
	sun.light_energy=map.ambient*1.78*daylight
	surroundings.ambient_light_energy=map.ambient*lerpf(.616,.843,daylight)
	surroundings.fog_light_energy=(.693+.213*daylight)*(.89 if trip.dim else 1.)
	surroundings.fog_density=((2.34 if surroundings.volumetric_fog_enabled else 2.92)+wake*.72)/map.vis_m
	var move:=clampf(trip.speed*.47,.0,1.)
	var rock:=.0 if trip.reduced else clampf(.242+.854*move,.0,1.) if not active else .0
	var pitch:=.009*rock*sin(clock*1.623)
	var roll:=.013*rock*(sin(clock*.918)+sub.thrust.x*1.24+sub.helm*.381)
	var shock:=trip.scar*.031*sin(clock*23.24) if not trip.reduced else .0
	pose.basis*=Basis(R,pitch+shock)*Basis(F,roll+shock*.6)
	pose.origin+=U*(.017*rock*cos(clock*.977))
	h42.transform=pose
	var focus:=Vector3(.0,.3+sin(angle)*4.2,4.983)
	if active:focus=Vector3(.0,.254,1.691)
	var opts:={
		"thrust":sub.thrust,"helm":sub.helm,"lamp":lamp_level*(.47 if active else 1.),
		"camera_pitch":angle,"sensor_pitch":angle,"focus":focus,"laser":.1 if active else .0,
		"tether_target":Vector3(.17,8.57,-7.1),"flow":pose.basis.transposed()*sub.water,"slack":.277
	}
	var action:="carry" if trip.holding else "move"
	if work_state:action=d.action
	elif d.keep:action="docked"
	elif active and d.dial:action="inspect"
	elif not trip.holding and trip.sonar>2.36:
		action="scan"
		p=clampf((3.7-trip.sonar)/1.34,.0,1.)
	opts.merge(work.overrides(p),true)
	h42.pose(action,p,trip.speed,clock,opts)
	for light:SpotLight3D in lamps:
		light.spot_range=10.38 if active else 21.46
		light.light_energy*=.982 if active else 2.094
	instrumentation.position=pose*Vector3(.0,.823,.334)
	instrumentation.light_energy=.076 if trip.dim else .097
	var lens:=h42.camera_transform("pilot")
	var extra:=angle-clampf(angle,-.826,.365)
	if absf(extra)>.001:lens.basis*=Basis(R,extra)
	camera.transform=pose*lens
	camera.fov=lerpf(72.16 if active else 74.,46.4,zoom)
	forward=-camera.basis.z
	work.sample(clock,p)

func render(_dt:float,alpha:float)->void:
	clock=trip.elapsed
	_pose(alpha)
	var p:=camera.position
	wildlife.dive(p,clock)
	bed.sample(clock)
	yard.sample(clock,p)
	for i in clouds.size():
		var mat:=clouds[i]
		mat.set_shader_parameter("travel_time",clock)
		mat.set_shader_parameter("power",float(trip.lamp))
		mat.set_shader_parameter("forward",forward)
		mat.set_shader_parameter("river",trip.sub.water)
		mat.set_shader_parameter("kick",trip.sub.wake)
		mat.set_shader_parameter("scan",clampf(trip.sonar-2.64,.0,1.))
		if i!=2:particles[i].position=p



