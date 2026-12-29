extends RefCounted
## Independent batches for a continuous route. Only the mesh resources are shared
## with the campaign pool. Prefab bounds, authored local pivots and AO are kept.
const Pool=preload("res://world/store.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const CHUNK:=62.
var pool:Pool
var route:Survey
var parent:Node3D
var groups:={}
var solids:={}
var local_meshes:={}
var material:={}
var ranges:=[]
var count:=0
var batches:=0
var triangles:=0
var settings:=-1
var area_quality:=2

func open(root:Node3D,track:Survey,library:Pool) -> void:
    parent=Node3D.new()
    parent.name="RouteWorks"
    root.add_child(parent)
    pool=library if library else Pool.new()
    route=track

func paint(tag:String,color:Color,metal:=.1,rough:=.68,energy:=.0) -> StandardMaterial3D:
    if material.has(tag):return material[tag]
    var m:=StandardMaterial3D.new()
    m.albedo_color=color
    m.roughness=rough
    m.metallic=metal
    if energy>.0:
        m.emission_enabled=true
        m.emission=color
        m.emission_energy_multiplier=energy
    material[tag]=m
    return m

func frame(s:float,d:float,above:=.0,yaw:=.0,incline:=true) -> Transform3D:
    return Transform3D(route.frame(s,d,incline)*Basis(Vector3.UP,yaw),route.point(s,d,above))

func item(k:String,s:float,d:float,above:=.0,yaw:=.0,scale0:=Vector3.ONE,reach:=392.,shadows:=true,incline:=true,skin:Material=null) -> void:
    var t:=frame(s,d,above,yaw,incline)
    t.basis=t.basis.scaled_local(scale0)
    model(k,s,t,reach,shadows,skin)

func model(k:String,s:float,t:Transform3D,reach:=392.,shadows:=true,skin:Material=null,near:=.0) -> void:
    for a in geometry(k):send(a[0],s,t*a[1],reach,shadows,skin,near)

func geometry(k:String) -> Array:
    if not k.begins_with("@"):return pool.geometry(k)
    if local_meshes.has(k):return local_meshes[k]
    var file:=load("res://travel/iceway/"+k.substr(1)+".glb") as PackedScene
    assert(file,"Missing K-26 prop "+k)
    var model_root:=file.instantiate()
    var parts:=[]
    _collect(model_root,Transform3D.IDENTITY,parts)
    model_root.free()
    local_meshes[k]=parts
    return parts

func _collect(node:Node,t:Transform3D,parts:Array) -> void:
    if node is Node3D:t=t*node.transform
    if node is MeshInstance3D and node.mesh:
        var mesh:Mesh=node.mesh
        var sum:=0
        for j in mesh.get_surface_count():
            var arrays:=mesh.surface_get_arrays(j)
            var index=arrays[Mesh.ARRAY_INDEX]
            sum+=int((index.size() if index!=null else arrays[Mesh.ARRAY_VERTEX].size())/3.)
        mesh.set_meta("sl_tris",sum)
        parts.append([mesh,t])
    for child in node.get_children():_collect(child,t,parts)

func dynamic(k:String,host:Node3D) -> Node3D:
    if not k.begins_with("@"):return pool.dynamic(k,host)
    var anchor:=Node3D.new()
    host.add_child(anchor)
    for a in geometry(k):
        var mesh:=MeshInstance3D.new()
        anchor.add_child(mesh)
        mesh.mesh=a[0]
        mesh.transform=a[1]
    return anchor

func unit(skin:Material,tube:=false) -> Mesh:
    var id:=skin.get_instance_id()
    if tube:id=-id
    if solids.has(id):return solids[id]
    var shape:PrimitiveMesh
    if tube:
        var tube_mesh:=CylinderMesh.new()
        tube_mesh.top_radius=.5
        tube_mesh.bottom_radius=.5
        tube_mesh.height=1.
        tube_mesh.radial_segments=12
        tube_mesh.rings=1
        shape=tube_mesh
    else:
        var cube:=BoxMesh.new()
        cube.size=Vector3.ONE
        shape=cube
    shape.material=skin
    solids[id]=shape
    return shape

func box(s:float,base:Transform3D,pos:Vector3,dimensions:Vector3,skin:Material,reach:=266.,shadows:=true,rot:=Basis.IDENTITY) -> void:
    send(unit(skin),s,base*Transform3D(rot.scaled_local(dimensions),pos),reach,shadows)

func rod(s:float,a:Vector3,b:Vector3,width:float,skin:Material,reach:=224.,shadows:=true,square:=false) -> void:
    var span:=(b-a).length()
    if span<.001:return
    var aim:=Basis(Quaternion(Vector3.UP,(b-a)/span))
    send(unit(skin,not square),s,Transform3D(aim.scaled_local(Vector3(width,span,width)),.5*(a+b)),reach,shadows)

func send(mesh:Mesh,s:float,t:Transform3D,reach:float,shadows:=true,skin:Material=null,near:=.0) -> void:
    var c:=floori(s/CHUNK)
    var ident:=mesh.get_instance_id() if shadows else -mesh.get_instance_id()
    var mat:=skin.get_instance_id() if skin else 0
    var key:=[c,ident,near,reach,mat]
    if not groups.has(key):groups[key]=[mesh,skin,shadows,near,reach,[],c]
    groups[key][5].append(t)
    count+=1
    triangles+=int(mesh.get_meta("sl_tris",12))

func finish(quality:int) -> void:
    for data in groups.values():
        var list:Array=data[5]
        var node:GeometryInstance3D
        if list.size()==1:
            var single:=MeshInstance3D.new()
            single.mesh=data[0]
            single.transform=list[0]
            node=single
        else:
            var mm:=MultiMesh.new()
            mm.transform_format=MultiMesh.TRANSFORM_3D
            mm.mesh=data[0]
            mm.instance_count=list.size()
            var center:=route.centre((data[6]+.5)*CHUNK)
            for i in list.size():
                var t:Transform3D=list[i]
                t.origin-=center
                mm.set_instance_transform(i,t)
            var group:=MultiMeshInstance3D.new()
            group.multimesh=mm
            group.position=center
            node=group
        if data[1]:node.material_override=data[1]
        node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        if not data[2]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ranges.append([node,data[3],data[4]])
        parent.add_child(node)
        batches+=1
    groups.clear()
    configure(quality)

func configure(quality:int) -> void:
    if quality==settings:return
    settings=quality
    var ratio:float=[.62,.82,1.,1.18][quality]
    for a in ranges:
        var node:GeometryInstance3D=a[0]
        node.visibility_range_begin=a[1]*ratio
        node.visibility_range_end=a[2]*ratio
        node.visibility_range_begin_margin=1.71 if a[1]>.0 else .0
        node.visibility_range_end_margin=3.18
        node.lod_bias=ratio
