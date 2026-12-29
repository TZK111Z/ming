extends Node3D
const Set=preload("moorings.glb")
const Steel=preload("rind.gdshader")
const Lid=preload("lid.gdshader")
const Shafts=preload("shafts.gdshader")
const Vein=preload("vein.png")
const Aperture=preload("aperture.png")
const Focus=preload("focus.png")
const Salt=preload("res://assets/machines/brine.png")
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.BACK
const ROW=[-29.5,-22.826,-18.987,-15.21,-7.132]
const ROOF=[Vector2(-18.987,6.983),Vector2(-7.132,5.91)]
var parts:Dictionary={}
var bronze:ShaderMaterial
var ice:ShaderMaterial
var swell:ShaderMaterial
var rays:ShaderMaterial
var lamps:Array[OmniLight3D]=[]
var cheap:Array[Node3D]=[]
var root:=Transform3D.IDENTITY
var volume:MeshInstance3D
var interface_grid:=PlaneMesh.new()
var spare:Array[GeometryInstance3D]=[]
var grade:=2

func _surface(shader:Shader)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("focus",Focus)
	if shader!=Shafts:m.set_shader_parameter("vein",Vein)
	if shader!=Lid:m.set_shader_parameter("aperture",Aperture)
	if shader==Steel:m.set_shader_parameter("rust",Salt)
	m.set_shader_parameter("basin",Transform3D.IDENTITY)
	return m

func _solid(batch:String,poses:Array,shadow:=true)->void:
	var inst:=MultiMeshInstance3D.new()
	inst.name=batch
	add_child(inst)
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=parts[batch]
	group.instance_count=poses.size()
	for i in poses.size():group.set_instance_transform(i,poses[i])
	inst.multimesh=group
	inst.material_override=bronze
	inst.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if not shadow:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:spare.append(inst)
	if batch=="Epibiont":cheap.append(inst)

func setup()->void:
	var raw=Set.instantiate()
	for node:MeshInstance3D in raw.find_children("*","MeshInstance3D",true,false):parts[String(node.name)]=node.mesh
	raw.free()
	bronze=_surface(Steel)
	ice=_surface(Steel)
	ice.set_shader_parameter("ice",true)
	swell=_surface(Lid)
	rays=_surface(Shafts)
	rays.render_priority=-32
	interface_grid.size=Vector2(73.,67.)
	var shell:=MeshInstance3D.new()
	shell.name="Window"
	shell.position=Vector3(.0,8.,-14.5)
	shell.mesh=interface_grid
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.material_override=swell
	add_child(shell)
	var ceiling:=MeshInstance3D.new()
	ceiling.name="FormingIce"
	ceiling.mesh=parts["FastIce"]
	ceiling.material_override=ice
	ceiling.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceiling)
	var stems:=[]
	var truss:=[]
	var braid:=[]
	var soft:=[]
	var targets:=[]
	var gates:=[]
	for side:float in [-1.,1.]:
		for i in ROW.size():
			var z:float=ROW[i]
			var p:=Vector3(4.90*side,.0,z)
			stems.append(Transform3D(Basis(U,side*PI*.5),p))
			for y:float in [2.,4.31,6.23]:
				soft.append(Transform3D(Basis(U,.61*y+1.13*i+side*1.67),p+U*y))
			if i>0:
				var length:float=z-ROW[i-1]
				var frame:=Basis.from_scale(Vector3(1.,1.,length/7.531))
				truss.append(Transform3D(frame,p+U*5.848-F*length*.5))
				braid.append(Transform3D(frame,p-R*(side*.24)+U*5.35-F*length*.5))
	for gate:Vector2 in ROOF:
		var p:=Vector3(.0,gate.y,gate.x)
		gates.append(Transform3D(Basis.IDENTITY,p))
		for side:float in [-1.,1.]:
			var lens:=p+R*(side*2.71)-U*.62
			targets.append(Transform3D(Basis.IDENTITY,lens))
			var glow:=OmniLight3D.new()
			glow.position=lens-U*.149
			glow.omni_range=3.941
			glow.omni_attenuation=.861
			glow.light_color=Color("ffa253")
			glow.light_volumetric_fog_energy=1.685
			glow.light_specular=.377
			glow.light_size=.067
			glow.shadow_enabled=false
			glow.distance_fade_enabled=true
			glow.distance_fade_begin=17.
			glow.distance_fade_length=6.
			lamps.append(glow)
			add_child(glow)
	_solid("Wharf",[Transform3D(Basis.IDENTITY,Vector3(.0,.0,-29.2))])
	_solid("Caisson",stems)
	_solid("SeaGate",gates)
	_solid("Signal",targets,false)
	_solid("Gantry",truss)
	_solid("Catenary",braid,false)
	_solid("Epibiont",soft,false)
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	volume=MeshInstance3D.new()
	volume.name="LightColumn"
	volume.mesh=quad
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volume.material_override=rays
	volume.custom_aabb=AABB(Vector3(-91.,-91.,-91.),Vector3(182.,182.,182.))
	volume.ignore_occlusion_culling=true
	add_child(volume)

func level(quality:int)->void:
	grade=quality
	interface_grid.subdivide_width=[89,127,169,191][quality]
	interface_grid.subdivide_depth=[85,121,151,177][quality]
	for inst in cheap:inst.visible=quality>=1
	for light in lamps:light.visible=quality>0
	for inst in spare:
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality>=1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rays.set_shader_parameter("samples",[4,7,11,15][grade])
	rays.set_shader_parameter("gain",[.81,.95,1.,1.][grade])

# Three reliable samples across the free surface, taken from the actual
# transport umbilical. Its departure direction changes as the H42 advances.
func _trace_lead(points:PackedVector3Array,offset:Vector3)->void:
	var j:=points.size()-1
	for i in 3:
		var height:float=[7.834,8.487,10.152][i]-offset.y
		while j>1 and points[j-1].y<height:j-=1
		var start:=points[j]
		var finish:=points[j-1]
		var s:=clampf((height-start.y)/maxf(.0001,finish.y-start.y),.0,1.)
		swell.set_shader_parameter("service"+str(i),offset+start.lerp(finish,s))

func sample(t:float,rig,light_sources:Array,local:Transform3D)->void:
	if root!=local:
		root=local
		for mat in [bronze,ice,rays,swell]:mat.set_shader_parameter("basin",root.affine_inverse())
	for mat in [bronze,ice,rays,swell]:mat.set_shader_parameter("age",t)
	swell.set_shader_parameter("sling",rig.crane.position+rig.crane.hook_frame.origin)
	if t<16.7:_trace_lead(rig.crane.lead_path,rig.crane.position)
	for j in lamps.size():
		lamps[j].light_energy=1.651+.093*sin(1.44*t+j*1.01)
	if light_sources.size()==2:
		var left:Transform3D=rig.head.transform*light_sources[0].transform
		var right:Transform3D=rig.head.transform*light_sources[1].transform
		rays.set_shader_parameter("port",left.origin)
		rays.set_shader_parameter("stbd",right.origin)
		rays.set_shader_parameter("port_dir",-left.basis.z)
		rays.set_shader_parameter("stbd_dir",-right.basis.z)
	rays.set_shader_parameter("lamp_power",rig.head.lamp_power()*.935)
	var cross:=smoothstep(8.,13.31,t)*(1.-smoothstep(20.46,25.31,t))
	rays.set_shader_parameter("shaft_power",.459+cross*.547)
