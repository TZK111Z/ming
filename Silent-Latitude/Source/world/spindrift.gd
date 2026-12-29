extends Node3D
## The three spray layers are analytic in the saved phase. No persistent GPU
## particle history is needed when a player loads while the wave is in flight.
const Ocean=preload("ocean.gd")
const SPRAY=preload("spindrift.gdshader")
var layers:Array[ShaderMaterial]=[]
var safe:=false
var lifetime:=.0

func setup(origin:Vector3,yaw:float,height:float,width:float,length_m:float,quality:int)->void:
	position=origin
	rotation.y=yaw
	var grain:=RandomNumberGenerator.new()
	seed_layer(grain,origin)
	var wave:=MeshInstance3D.new()
	add_child(wave)
	var water:=PlaneMesh.new()
	water.size=Vector2.ONE
	water.subdivide_width=66 if quality>0 else 32
	water.subdivide_depth=118 if quality>0 else 48
	var skin:=ShaderMaterial.new()
	skin.shader=preload("overwash.gdshader")
	skin.set_shader_parameter("noise_map",Ocean.frost_detail())
	skin.set_shader_parameter("cliff",height)
	skin.set_shader_parameter("width",width)
	skin.set_shader_parameter("runout",length_m)
	layers.append(skin)
	water.material=skin
	wave.mesh=water
	wave.custom_aabb=AABB(Vector3(-width,-height-1.,-8.),Vector3(width*2.,height+9.,length_m+10.))
	wave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var count:float=[.366,.624,1.,1.31][clampi(quality,0,3)]
	for j in 3:
		var sk:=ShaderMaterial.new()
		sk.shader=SPRAY
		sk.set_shader_parameter("noise_map",Ocean.frost_detail())
		sk.set_shader_parameter("cliff",height)
		sk.set_shader_parameter("width",width)
		sk.set_shader_parameter("runout",length_m)
		sk.set_shader_parameter("layer",j)
		layers.append(sk)
		var bunch:=MultiMesh.new()
		var shape:=QuadMesh.new()
		shape.size=Vector2.ONE
		shape.material=sk
		bunch.mesh=shape
		bunch.transform_format=MultiMesh.TRANSFORM_3D
		bunch.use_custom_data=true
		var amount:=ceili([53.,536.,96.][j]*width*count)
		bunch.instance_count=amount
		for i in amount:
			bunch.set_instance_transform(i,Transform3D.IDENTITY)
			bunch.set_instance_custom_data(i,Color((i+grain.randf())/amount,grain.randf(),grain.randf(),grain.randf()))
		bunch.custom_aabb=AABB(Vector3(-width,-height-1.,-5.),Vector3(width*2.,height+11.,length_m+11.))
		var part:=MultiMeshInstance3D.new()
		add_child(part)
		part.multimesh=bunch
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func seed_layer(noise:RandomNumberGenerator,p:Vector3)->void:
	noise.seed=absi(hash(p))+13233

func paint(t:float,fade:float,reduced:bool)->void:
	lifetime=t
	visible=t>=-.38 and t<=3.938 and fade>.01
	if not visible:return
	for mat in layers:
		mat.set_shader_parameter("moment",t)
		mat.set_shader_parameter("calm",fade*(.49 if reduced else 1.))
