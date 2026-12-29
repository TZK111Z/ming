extends RefCounted
## Static mesh library. It preserves the glTF material slots, UVs, AO and local transforms.
## A three-dimensional region, material and mesh form the batching key.

var library := {}
var instance_sets := {}
var shapes := {}
var materials := {}
var proto := {}
var stats := {"unique":0, "instances":0,"batches":0,"triangles":0}
var pack_path := "res://assets/structure/"

func reset() -> void:
	instance_sets.clear()
	roles.clear()
	stats.instances=0
	stats.batches=0
	stats.triangles=0

var roles := {}

func _source(key: String) -> String:
	if key.begins_with("@"):return "res://travel/iceway/"+key.substr(1)+".glb"
	if key.contains("/"): return "res://assets/"+key+".glb"
	return pack_path+key+".glb"

func can_make(key: String) -> bool:
	return ResourceLoader.exists(_source(key))

func geometry(key: String) -> Array:
	if library.has(key): return library[key]
	if not can_make(key):
		if key.begins_with("wall_"): return geometry("wall")
		if key.begins_with("floor_"): return geometry("floor")
		if key.begins_with("ceiling_"): return geometry("ceiling")
		push_error("Missing asset "+key)
		return []
	var scene: PackedScene=load(_source(key))
	if not scene:
		push_error("Invalid PackedScene "+key)
		return []
	var node=scene.instantiate()
	var result: Array=[]
	_collect(node,Transform3D.IDENTITY,result,key)
	node.free()
	library[key]=result
	stats.unique+=1
	return result

func _collect(node: Node, t: Transform3D, out: Array,key: String) -> void:
	if node is Node3D:
		t=t*node.transform
	if node is MeshInstance3D and node.mesh:
		var mesh: Mesh=node.mesh
		if not mesh.has_meta("sl_tris"):
			var faces:=0
			for si in mesh.get_surface_count():
				var mat: Material=mesh.surface_get_material(si)
				if mat is BaseMaterial3D:
					if mat.resource_name.begins_with("SK_"):
						mat.vertex_color_use_as_albedo=true
					mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				var arrays=mesh.surface_get_arrays(si)
				var indices=arrays[Mesh.ARRAY_INDEX]
				faces+=int((indices.size() if indices!=null else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
			mesh.set_meta("sl_tris",faces)
		out.append([mesh,t])
	for child in node.get_children():
		_collect(child,t,out,key)

func model(key: String,p: Vector3,yaw:=0.0,s:=Vector3.ONE,shadows:=true) -> void:
	var tf:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(s),p)
	transformed(key,tf,shadows)

func transformed(key: String,t: Transform3D,shadows:=true) -> void:
	for part in geometry(key):
		push(part[0],t*part[1],shadows)

func push(mesh: Mesh,tf: Transform3D,shadows:=true) -> void:
	var c:=Vector3i(floori((tf.origin.x+2)/16.0),floori((tf.origin.y+.1)/8.0),floori((tf.origin.z+2)/16.0))
	var id:=mesh.get_instance_id()
	if not instance_sets.has(c):
		instance_sets[c]={}
	var group: Dictionary=instance_sets[c]
	if not shadows: id=-id
	if not group.has(id):
		group[id]=[mesh,[]]
	group[id][1].append(tf)
	stats.instances+=1
	stats.triangles+=int(mesh.get_meta("sl_tris",12))

func flush(parent: Node3D) -> void:
	for area in instance_sets:
		var center:=Vector3(area)*Vector3(16,8,16)
		for id in instance_sets[area]:
			var data: Array=instance_sets[area][id]
			var transforms: Array=data[1]
			var node: GeometryInstance3D
			if transforms.size()==1:
				node=MeshInstance3D.new()
				node.mesh=data[0]
				node.transform=transforms[0]
			else:
				var mm:=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.mesh=data[0]
				mm.instance_count=transforms.size()
				for j in transforms.size():
					var item: Transform3D=transforms[j]
					item.origin-=center
					mm.set_instance_transform(j,item)
				node=MultiMeshInstance3D.new()
				node.multimesh=mm
				node.position=center
			if id<0: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.gi_mode=GeometryInstance3D.GI_MODE_STATIC
			parent.add_child(node)
			stats.batches+=1
	instance_sets.clear()

func dynamic(key: String,parent: Node3D) -> Node3D:
	var m:=Node3D.new()
	parent.add_child(m)
	for part in geometry(key):
		var inst:=MeshInstance3D.new()
		inst.mesh=part[0]
		inst.transform=part[1]
		m.add_child(inst)
	return m

func material(key: String,color: Color, metallic:=.2, rough:=.48, glow:=0.0) -> StandardMaterial3D:
	if materials.has(key):return materials[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metallic
	m.roughness=rough
	if glow>0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=glow
	materials[key]=m
	return m

func prism(t: Transform3D,size: Vector3,mat: Material,shadow:=true) -> void:
	var key:=mat.get_instance_id()
	if not proto.has(key):
		var unit:=BoxMesh.new()
		unit.size=Vector3.ONE
		unit.material=mat
		proto[key]=unit
	push(proto[key],Transform3D(t.basis.scaled_local(size),t.origin),shadow)

func shape(parent: Node3D,p: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> CollisionShape3D:
	if not shapes.has(size):
		var form:=BoxShape3D.new()
		form.size=size
		shapes[size]=form
	var node:=CollisionShape3D.new()
	node.shape=shapes[size]
	node.transform=Transform3D(rot,p)
	parent.add_child(node)
	return node
