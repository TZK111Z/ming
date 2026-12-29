extends Node3D
## Shared fabrication tools for the H42 wet-end installations.
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.BACK
var metals:Dictionary={}
var solids:Dictionary={}
var lamps:Array[Array]=[]
var spots:Array[Array]=[]
var rods:Array[Array]=[]
var limits:Array[Array]=[]
var meshes:Dictionary={}
var storage

func finish(tint:String,metal:=.29,rough:=.613,emission:=.0)->StandardMaterial3D:
	var key:=[tint,metal,rough,emission]
	if metals.has(key):return metals[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.metallic=metal
	mat.roughness=rough
	if emission>.0:
		mat.emission_enabled=true
		mat.emission=Color(tint)
		mat.emission_energy_multiplier=emission
	metals[key]=mat
	return mat

func part(parent:Node3D,mesh:Mesh,t:Transform3D,material:Material=null,cast:=false)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.transform=t
	if material:n.material_override=material
	parent.add_child(n)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end=58.
	n.visibility_range_end_margin=1.23
	return n

func empty(parent:Node3D,p:Vector3,basis:=Basis.IDENTITY)->Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.transform=Transform3D(basis,p)
	return node

func block(parent:Node3D,p:Vector3,xyz:Vector3,mat:Material,basis:=Basis.IDENTITY,cast:=false)->MeshInstance3D:
	if not solids.has("cube"):
		var unit:=BoxMesh.new()
		unit.size=Vector3.ONE
		solids.cube=unit
	return part(parent,solids.cube,Transform3D(basis.scaled_local(xyz),p),mat,cast)

func tube_mesh(count:int)->CylinderMesh:
	if not solids.has(count):
		var m:=CylinderMesh.new()
		m.top_radius=1.
		m.bottom_radius=1.
		m.height=1.
		m.radial_segments=count
		m.rings=0
		solids[count]=m
	return solids[count]

static func rod_frame(a:Vector3,b:Vector3,r:float)->Transform3D:
	var line:=b-a
	var direction:=line.normalized()
	var n:=direction.cross(F if absf(direction.z)<.873 else U).normalized()
	return Transform3D(Basis(n*r,line,n.cross(direction)*r),.5*(a+b))

func tube(parent:Node3D,a:Vector3,b:Vector3,r:float,mat:Material,n:=12)->MeshInstance3D:
	return part(parent,tube_mesh(n),rod_frame(a,b,r),mat)

func array(parent:Node3D,mesh:Mesh,poses:Array,mat:Material=null,far:=52.)->MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var instance:=MultiMeshInstance3D.new()
	parent.add_child(instance)
	instance.multimesh=mm
	if mat:instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end=far
	instance.visibility_range_end_margin=1.37
	return instance

func ball(parent:Node3D,p:Vector3,r:Vector3,mat:Material)->MeshInstance3D:
	if not solids.has("orb"):
		var m:=SphereMesh.new()
		m.radius=1.
		m.height=2.
		m.radial_segments=16
		m.rings=9
		solids.orb=m
	return part(parent,solids.orb,Transform3D(Basis.from_scale(r),p),mat)

func _source(key:String)->Array:
	if not meshes.has(key):meshes[key]=storage.geometry(key)
	return meshes[key]

func _lod(root:Node3D,key:String,min_m:float,max_m:float,cast:=true)->void:
	for a in _source(key):
		var n:=part(root,a[0],a[1],null,cast)
		n.visibility_range_begin=min_m
		n.visibility_range_end=max_m
		n.visibility_range_begin_margin=.0 if min_m>.0 else .5
		n.visibility_range_end_margin=.0 if max_m<39. else 1.31

func model(parent:Node3D,key:String,tf:Transform3D,cast:=true)->Node3D:
	var origin:=empty(parent,tf.origin,tf.basis)
	origin.name=key
	if storage.can_make(key+"_far"):
		_lod(origin,key,.0,29.,cast)
		_lod(origin,key+"_far",29.,73.,false)
	else:_lod(origin,key,.0,57.,cast)
	return origin

static func catmull(points:PackedVector3Array,subdivisions:=3)->PackedVector3Array:
	var path:=PackedVector3Array()
	if points.size()<2:return points
	for i in range(0,points.size()-1):
		var a:=points[maxi(i-1,0)]
		var b:=points[i]
		var c:=points[i+1]
		var d:=points[mini(i+2,points.size()-1)]
		if b.distance_to(c)<.0001:continue
		for k in subdivisions:path.append(b.cubic_interpolate(c,a,d,float(k)/subdivisions))
	path.append(points[points.size()-1])
	return path

static func conduit_mesh(points:PackedVector3Array,radius:float,n:int,paint:=false)->ArrayMesh:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uvs:=PackedVector2Array()
	var tris:=PackedInt32Array()
	var len:=.0
	var side:=Vector3.ZERO
	for i in points.size():
		var next:=mini(points.size()-1,i+1)
		var prev:=maxi(i-1,0)
		if i>0:len+=points[i].distance_to(points[prev])
		var axis:=points[prev].direction_to(points[next])
		if axis.length_squared()<.1:axis=F
		if i==0:side=axis.cross(U if absf(axis.y)<.876 else R).normalized()
		else:side=side.slide(axis).normalized()
		if side.is_zero_approx():side=axis.cross(U if absf(axis.y)<.876 else R).normalized()
		var across:=axis.cross(side)
		var tone:=Color("daa230") if paint and fposmod(len,4.1)<.77 else Color("282f31")
		for j in n:
			var phi:=TAU*j/n
			var normal:=side*cos(phi)+across*sin(phi)
			verts.append(points[i]+normal*radius)
			norms.append(normal)
			uvs.append(Vector2(float(j)/n,len))
			colors.append(tone)
			if i==0:continue
			var a:=(i-1)*n+j
			var b:=(i-1)*n+(j+1)%n
			tris.append(a);tris.append(a+n);tris.append(b+n)
			tris.append(a);tris.append(b+n);tris.append(b)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=tris
	var shape:=ArrayMesh.new()
	if verts.size()>n:shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return shape

func conduit(parent:Node3D,points:PackedVector3Array,r:float,mat:Material,n:=9,curve:=2,paint:=false)->MeshInstance3D:
	var path:=catmull(points,curve) if curve>1 else points
	return part(parent,conduit_mesh(path,r,n,paint),Transform3D.IDENTITY,mat)

func light(parent:Node3D,p:Vector3,col:String,power:float,r:float,phase:float=-1.,near:=21.)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position=p
	lamp.omni_range=r
	lamp.omni_attenuation=.961
	lamp.light_color=Color(col)
	lamp.light_energy=power
	lamp.light_specular=.629
	lamp.light_volumetric_fog_energy=.478
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=near*.78
	lamp.distance_fade_length=near*.22
	lamp.shadow_enabled=false
	lamps.append([lamp,power,phase,near])
	return lamp

func sample_lights(stamp:float,p:Vector3)->void:
	for row in lamps:
		var n:OmniLight3D=row[0]
		var dist:float=row[3]
		n.visible=p.distance_squared_to(n.global_position)<dist*dist
		if not n.visible:continue
		var phase:float=row[2]
		if phase>=.0:
			var wave:=sin(stamp*2.43+phase)
			n.light_energy=row[1]*(.423+.651*smoothstep(-.31,.63,wave))

func restrict(n:Node3D,here:Vector3,max_m:=46.,minimum:=0)->void:
	limits.append([n,here,max_m*max_m,minimum])

func cull(p:Vector3,q:int)->void:
	for row in limits:row[0].visible=q>=row[3] and p.distance_squared_to(row[1])<row[2]

