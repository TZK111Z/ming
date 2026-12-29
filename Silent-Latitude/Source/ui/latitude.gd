extends Node3D
## Title sequence. The suit, floating snow and polar installation are lit in one 3-D set.
const Plan=preload("res://world/plan.gd")
const Store=preload("res://world/store.gd")
const Cast=preload("res://assets/machines/cast.gd")
const LightRig=preload("res://world/light_rig.gd")
const Mist=preload("res://world/mist.gd")
var set_lights:=LightRig.new()
var subject:=Cast.new()
var lens:=Camera3D.new()
var glass:=CameraAttributesPractical.new()
var globes:Array[Light3D]=[]
var lamps:Array[MeshInstance3D]=[]
var probe:ReflectionProbe
var veil:MultiMeshInstance3D
var drift:=Vector2.ZERO
var et:=0.
var face_angle:=.0
var low_motion:=false
var calm:=false
var grade:=2
var ambient:=1.
var first_frame:=true

func setup(library:Store,options:Dictionary) -> void:
	grade=options.get("quality",2)
	var fp:=RenderingServer.get_current_rendering_method()=="forward_plus"
	add_child(lens)
	lens.near=.055
	lens.far=350.
	lens.fov=38.7
	lens.current=true
	lens.attributes=glass
	glass.dof_blur_amount=.092
	glass.dof_blur_far_enabled=grade>0 and fp
	glass.dof_blur_far_distance=1.31
	glass.dof_blur_far_transition=4.4
	glass.dof_blur_near_enabled=grade>0 and fp
	glass.dof_blur_near_distance=.715
	glass.dof_blur_near_transition=.411
	add_child(set_lights)
	set_lights.build(Plan.new("latitude"),grade)
	var env:=set_lights.env
	env.ssao_radius=.24
	env.ssao_intensity=2.17
	env.ssao_power=1.42
	env.adjustment_saturation=.917
	env.adjustment_contrast=1.1
	env.ambient_light_energy=.31
	env.ambient_light_sky_contribution=.71
	env.tonemap_exposure=1.
	env.background_energy_multiplier=.826
	env.fog_density=.027
	env.fog_light_color=Color("6c96b7")
	env.fog_light_energy=.39
	env.fog_sky_affect=.33
	env.volumetric_fog_density=.031
	env.volumetric_fog_length=28.
	env.volumetric_fog_ambient_inject=.24
	env.volumetric_fog_anisotropy=.175
	env.glow_intensity=.379
	env.glow_strength=.69
	env.glow_hdr_threshold=1.16
	env.glow_hdr_scale=.856
	env.glow_bloom=.009
	set_lights.sun.rotation_degrees=Vector3(-18,-39,0)
	set_lights.sun.light_color=Color("a8dffe")
	set_lights.sun.light_energy=.69
	set_lights.sun.directional_shadow_max_distance=16.4
	set_lights.sun.shadow_normal_bias=.52
	set_lights.sun.shadow_bias=.018
	add_child(subject)
	subject.setup("leah")
	for mesh:MeshInstance3D in subject.find_children("*","MeshInstance3D",true,false):mesh.layers=2
	subject.rotation.y=-.051
	library.reset()
	library.model("floor_ice",Vector3.ZERO)
	library.model("floor_grate",Vector3(0,0,4.))
	library.model("railing",Vector3(.74,0.,2.37),-.22)
	library.model("tower_relay",Vector3(11.2,-4.1,12.3),.087)
	library.model("pile_frame",Vector3(11.2,-4.3,12.3))
	library.model("station_bridge",Vector3(6.9,-2.77,13.9),-1.13)
	library.model("station_hab",Vector3(3.,-2.8,18.35),-.27)
	library.model("yard_crane",Vector3(2.89,-2.91,11.4),-.83)
	library.model("tower_truss",Vector3(6.4,-2.75,-7.67),.76)
	library.model("wall_exterior",Vector3(.4,.0,-4.7),0.)
	library.model("wall_window",Vector3(-3.6,.0,-4.7),0.)
	library.model("pipe_rack",Vector3(2.1,-.07,-4.27))
	library.model("geology/massif_4",Vector3(13.,-9.,81.),.12,Vector3.ONE*1.18)
	library.model("geology/massif_2",Vector3(72.,-13.,58.),2.38)
	library.model("geology/massif_0",Vector3(74.,-8.,-34.),-1.577)
	library.flush(self)
	# A limited specular capture excludes the actor, avoiding a double image of the head.
	if grade>0 and fp:
		probe=ReflectionProbe.new()
		probe.size=Vector3(7,5,7)
		probe.position=Vector3(0.,1.55,.0)
		probe.max_distance=49.
		probe.cull_mask=1
		probe.intensity=.874
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		add_child(probe)
	# Light the fabric with a cool back edge, diffuse key and passing sodium work light.
	globes.append(_spot(Vector3(-.47,2.75,.698),Vector3(0.,1.57,0.),"cold",1.809,5.,32.,.28,.16,true))
	globes.append(_spot(Vector3(1.68,2.29,-.79),Vector3(0.,1.45,0.),"work",1.67,4.,38.,.378,.41,true))
	globes.append(_spot(Vector3(-1.25,1.29,-.872),Vector3(0.,1.57,0.),"cold",.221,2.87,39.,.57,.15,false))
	globes.append(_spot(Vector3(-.82,1.73,.782),Vector3(0.,1.52,0.),"sodium",.854,2.8,27.,.248,.04,false))
	globes.append(_spot(Vector3(9.62,3.06,9.07),Vector3(3.95,.71,6.75),"cold",18.,17.,18.,.41,1.72,false))
	globes[2].light_specular=0.
	globes[1].light_specular=.00014
	globes[3].light_specular=.103
	globes[0].light_specular=.229
	_mist(Vector3(3.88,.431,2.76),Vector3(-4.,1.352,.06),1.27,.137,"829ca9",4.97)
	_mist(Vector3(8.89,-.168,7.9),Vector3(-6.09,1.41,1.),1.73,.231,"aabcd8",5.51)
	_mist(Vector3(.67,1.92,.273),Vector3(-1.23,.064,.02),.155,.042,"d7e3e4",1.89)
	for i in 10:
		var glow:=Color("ff6217") if i!=2 else Color("49e2ee")
		_bulb(Vector3(1.122+i*.656,1.36+i*.034,5.11+i*.24),glow,6.41,.058)
	for i in 3:
		_bulb(Vector3(8.62,3.06+i*2.68,10.42),Color("ff582b"),9.08,.142)
	for i in 4:_bulb(Vector3(3.44-i*.177,2.61,8.42),Color("e4f4ff"),8.11,.11)
	_bulb(Vector3(-3.62,2.39,-3.91),Color("effaff"),3.41,.58,Vector3(1.3,.13,.13))
	_bulb(Vector3(.39,2.91,-4.09),Color("ffd5b5"),4.01,.39,Vector3(2.73,.18,.18))
	for i in 6:
		_bulb(Vector3(1.42+.72*i,1.83,-3.52),Color("ff8d38"),2.45,.21,Vector3(.53,.24,.21))
	for i in 3:_bulb(Vector3(-1.38+.27*i,1.81,-4.23),Color("c5dcff"),1.51,.29,Vector3(.106,1.11,.09))
	_snow()
	configure(options)
	advance(.0,Vector2.ZERO)

func configure(options:Dictionary) -> void:
	low_motion=options.get("reduce",false)
	calm=options.get("photosafe",false)
	grade=options.get("quality",2)
	ambient=clampf(float(options.get("exposure",100))*.01,.65,1.45)
	set_lights.env.tonemap_exposure=ambient*.91
	set_lights.set_detail(grade)
	glass.dof_blur_far_enabled=grade>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	glass.dof_blur_near_enabled=glass.dof_blur_far_enabled
	veil.multimesh.visible_instance_count=[560,1800,2880,3660][grade]

func _spot(p:Vector3,to:Vector3,tint:String,energy:float,reach:float,angle:float,rad:float,fog:float,cast:bool) -> Light3D:
	var l:=set_lights.fixture({"p":p,"aim":p.direction_to(to),"tint":tint,"power":energy,
		"range":reach,"cone":angle,"haze":fog,"size":rad,"specular":.041,"falloff":1.28,"softness":1.84})
	l.shadow_enabled=cast and grade>0
	l.shadow_normal_bias=.285
	l.shadow_bias=.011
	l.light_bake_mode=Light3D.BAKE_DISABLED
	return l

func _bulb(p:Vector3,c:Color,energy:float,rad:float,dims:=Vector3.ZERO) -> void:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(c.r*energy,c.g*energy,c.b*energy)
	mat.emission_enabled=true
	mat.emission=c
	mat.emission_energy_multiplier=energy
	var box:=BoxMesh.new()
	box.size=dims if dims!=Vector3.ZERO else Vector3.ONE*rad
	box.material=mat
	var item:=MeshInstance3D.new()
	item.mesh=box
	item.position=p
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	lamps.append(item)

func _mist(p:Vector3,v:Vector3,w:float,strength:float,hex:String,period:float) -> void:
	var jet:=Mist.new()
	add_child(jet)
	jet.plume(p,v,w,strength,Color(hex),period,28)

func _snow() -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ui/traces.gdshader")
	var grain:=QuadMesh.new()
	grain.size=Vector2.ONE
	grain.material=mat
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=grain
	mm.instance_count=3660
	var random:=RandomNumberGenerator.new()
	random.seed=73149
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf(),random.randf()))
	mm.custom_aabb=AABB(Vector3(-5.,-3.,-3.),Vector3(10.,8.,10.))
	veil=MultiMeshInstance3D.new()
	veil.multimesh=mm
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)

func advance(dt:float,parallax:Vector2) -> void:
	et+=minf(dt,.085)
	var t:=et
	var k:=0. if low_motion else 1.
	drift=drift.lerp(parallax,1.-exp(-dt*2.32))
	var wave:=sin(t*.277+.238)*.55+sin(t*.114)*.45
	var pitch:=sin(t*.472+.95)*.041-.067-.044*sin(t*.118)
	var seek:=smoothstep(.41,.87,sin(t*.244+.95))*.11
	var yaw:=.071*wave-seek+.075*sin(t*.357+.75)
	subject.pose("look",.632,0.,t,{"look_yaw":yaw,"pitch":pitch,"return_gaze":false})
	var cam:=Vector3(-.512,1.572,-1.018)
	var focus:=Vector3(.253,1.566,-.152)
	var shift:=Vector3(.057*sin(t*.193)+.034*drift.x,.025*drift.y+.033*sin(t*.23-.99),.036*cos(t*.135))
	lens.position=cam+shift*k
	lens.look_at(focus+Vector3(shift.z*.149,.008*wave+shift.y*.272,.0)*k)
	lens.rotate_object_local(Vector3.BACK,.012+.009*wave*k)
	glass.dof_blur_far_distance=lens.position.distance_to(Vector3(0.,1.684,0.))+.09
	globes[3].light_energy=0.38+(.09 if calm else .91)*smoothstep(.18,1.,cos(t*.624))
	globes[4].look_at(Vector3(4.73+3.52*wave,.71+.658*sin(t*.487),5.61-.48*wave))
	globes[4].light_energy=12. if calm else 31.
