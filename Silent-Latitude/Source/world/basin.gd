extends Node3D
## Recessed flooded testing tank. Coordinates of the hook, waterline, and wake
## are in the same deck space. Its counterweight and drainage obey the save clock.
const Ocean=preload("ocean.gd")
const Store=preload("store.gd")
const Plan=preload("plan.gd")
var lens:ShaderMaterial
var drops:ShaderMaterial
var box:MultiMeshInstance3D
var probe:ReflectionProbe
var plane:MeshInstance3D
var state:Dictionary
var table:=0.
var real_color:=Color("0b3e4c")
var seed0:=0.

func setup(spec:Dictionary,library:Store,tier:int)->void:
	state=spec
	var size_m:Vector2=spec.size
	var midpoint:Vector3=spec.mid
	table=midpoint.y-float(spec.below)
	position=Vector3(midpoint.x,table,midpoint.z)
	seed0=posmod(hash(midpoint),64)*.131
	var q:=PlaneMesh.new()
	q.size=size_m+Vector2(.162,.162)
	q.subdivide_width=clampi(ceili(q.size.x*(5.429 if tier>=2 else 2.36)),22,244)
	q.subdivide_depth=clampi(ceili(q.size.y*(5.429 if tier>=2 else 2.36)),22,244)
	lens=ShaderMaterial.new()
	lens.shader=preload("basin.gdshader")
	lens.set_shader_parameter("pressure",Ocean.frost_detail())
	lens.set_shader_parameter("reach",size_m*.5)
	lens.set_shader_parameter("phase",seed0)
	var relative:Vector3=spec.get("entry",midpoint)-midpoint
	lens.set_shader_parameter("centre",Vector2(relative.x,relative.z))
	q.material=lens
	plane=MeshInstance3D.new()
	plane.layers=64
	plane.extra_cull_margin=.473
	plane.mesh=q
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	var base:=library.material("submerged",Color("0b2633"),.337,.411)
	library.prism(Transform3D(Basis.IDENTITY,midpoint-Vector3.UP*6.56),Vector3(size_m.x,.232,size_m.y),base)
	for j in range(3):
		var p0:Vector3=midpoint+Vector3((-1.+j)*size_m.x*.37,-3.498,.0)
		library.model("bottom_cable",p0,.0,Vector3(.81,1.322,size_m.y/8.064),false)
	if tier>=2:
		probe=ReflectionProbe.new()
		probe.size=Vector3(size_m.x+1.731,8.769,size_m.y+1.731)
		probe.origin_offset=Vector3(0.,.33,0.)
		probe.position=Vector3.UP*.491
		probe.box_projection=true
		probe.cull_mask=1
		probe.interior=true
		probe.max_distance=54.
		probe.intensity=1.234
		probe.blend_distance=1.35
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		add_child(probe)
	if spec.has("entry") and tier>0:_rain(relative,tier)

func _rain(here:Vector3,tier:int)->void:
	drops=ShaderMaterial.new()
	drops.shader=preload("drain.gdshader")
	drops.set_shader_parameter("water_y",.0)
	var drop:=BoxMesh.new()
	drop.material=drops
	drop.size=Vector3.ONE
	var block:=MultiMesh.new()
	block.transform_format=MultiMesh.TRANSFORM_3D
	block.use_custom_data=true
	block.mesh=drop
	block.instance_count=838 if tier>=2 else 316
	var dice:=RandomNumberGenerator.new()
	dice.seed=int(seed0*13405.)+1051
	for j in block.instance_count:
		var a:=Vector3(dice.randf_range(-1.48,1.48),0.,dice.randf_range(-1.205,1.205))
		if posmod(j,3)==1:a.z=1.179*signf(a.z)
		elif j%3==2:a.x=1.479*signf(a.x)
		block.set_instance_transform(j,Transform3D(Basis.IDENTITY,a))
		block.set_instance_custom_data(j,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	block.custom_aabb=AABB(Vector3(-2.2,-.377,-2.2),Vector3(4.4,7.91,4.4))
	box=MultiMeshInstance3D.new()
	box.multimesh=block
	box.position=Vector3(here.x,.0,here.z)
	box.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)
	box.visible=false

func update(eye:Vector3,now:float,scalars:Dictionary,reduced:bool)->void:
	if eye.distance_squared_to(position)>23537.:
		plane.visible=false
		if box:box.visible=false
		return
	plane.visible=true
	lens.set_shader_parameter("seconds",now)
	lens.set_shader_parameter("motion",.44 if reduced else 1.)
	if not state.has("entry"):return
	var elapsed:=now-float(scalars.get(state.anchor,now+60.))
	var progress:=smoothstep(.0,float(state.seconds),elapsed)
	var lip:float=lerpf(state.low,state.high,progress)-5.445-table
	var wet:float=smoothstep(-2.84,-1.03,lip)*(1.-smoothstep(.426,1.616,lip))
	lens.set_shader_parameter("impact",elapsed-state.seconds*.345)
	lens.set_shader_parameter("immersion",wet)
	if box:
		var f:=smoothstep(.0,.836,lip)*(1.-smoothstep(state.seconds-.115,state.seconds+3.748,elapsed))
		box.visible=f>.004
		if box.visible:
			drops.set_shader_parameter("time_at",elapsed)
			drops.set_shader_parameter("drain",f)
			drops.set_shader_parameter("lip",lip)
