extends Node3D
## The visual seafloor uses the same piecewise triangular height field sampled
## by the skids and altimeter. Geometry and seeds are shared by all presets.
const Chart=preload("res://travel/trench/chart.gd")
const Substrate=preload("res://travel/trench/substrate.gdshader")
const Living=preload("res://travel/trench/living.gdshader")
const Aurelia=preload("res://travel/trench/aurelia.gdshader")
const Sediment=preload("res://travel/trench/silicates.png")
const Refract=preload("res://travel/trench/refract.png")
const Fauna=preload("res://travel/trench/shoal.glb")
const U=Vector3.UP
const F=Vector3.BACK
const PATCH:=24
const COLORS:={
	"roadstead":["988871","55564d","906137",.96],
	"array":["868573","444f52","946336",.49],
	"belly":["766b57","3e403c","96582e",.17],
	"umbilical":["737065","49494a","79583b",.114],
	"suture":["998368","333639","ad652b",.23],
	"crown":["696d6c","454952","8d5131",.134]
}
var stage
var map:Chart
var surfaces:Array[ShaderMaterial]=[]
var tissue:Array[ShaderMaterial]=[]
var source:Dictionary={}
var batches:Dictionary={}
var groups:Array=[]
var schools:Array=[]
var rng:=RandomNumberGenerator.new()

func build(t)->void:
	stage=t
	map=t.chart
	rng.seed=map.seed_id+27
	_finish()
	_fields()
	var all_meshes=Fauna.instantiate()
	for inst:MeshInstance3D in all_meshes.find_children("*","MeshInstance3D",true,false):
		source[String(inst.name)]=inst.mesh
	all_meshes.free()
	_cliffs()
	_colonies()
	_creatures()
	_flush()
	configure(t.quality)

func _finish()->void:
	var row:Array=COLORS[map.id]
	for i in 5:
		var mat:=ShaderMaterial.new()
		mat.shader=Substrate
		mat.set_shader_parameter("silicates",Sediment)
		mat.set_shader_parameter("refract",Refract)
		mat.set_shader_parameter("kind",i)
		mat.set_shader_parameter("silt",Color(row[0]))
		mat.set_shader_parameter("bedrock",Color(row[1]))
		mat.set_shader_parameter("sediment",Color(row[2]))
		mat.set_shader_parameter("water_tone",map.fog_tint)
		mat.set_shader_parameter("season",row[3])
		surfaces.append(mat)
	for i in 4:
		var mat:=ShaderMaterial.new()
		mat.shader=Aurelia if i==3 else Living
		if i!=3:mat.set_shader_parameter("group",i)
		tissue.append(mat)

func _fields()->void:
	for upper:bool in [false,true]:
		if upper and not map.ceiling_ice:continue
		var heights:=map.ceilings if upper else map.terrain
		var normals:=PackedVector3Array()
		var colors:=PackedColorArray()
		normals.resize(heights.size())
		colors.resize(heights.size())
		var sign_y:float=-1. if upper else 1.
		for j in map.nz:
			for i in Chart.NX:
				var n:=j*Chart.NX+i
				var za:=heights[n-Chart.NX] if j>0 else heights[n]
				var zb:=heights[n+Chart.NX] if j<map.nz-1 else heights[n]
				var xa:=heights[n-1] if i>0 else heights[n]
				var xb:=heights[n+1] if i<Chart.NX-1 else heights[n]
				var cavity:float=clampf((heights[n]*4.-xa-xb-za-zb)*.14*sign_y+.966,.41,1.)
				normals[n]=Vector3(xa-xb,2.,za-zb).normalized()*sign_y
				colors[n]=Color(.64,cavity,.0)
		for row in range(0,map.nz-1,PATCH):
			for column in range(0,Chart.NX-1,PATCH):
				var a:=mini(PATCH+1,Chart.NX-column)
				var b:=mini(PATCH+1,map.nz-row)
				var mesh:=ArrayMesh.new()
				var vertices:=PackedVector3Array()
				var norms:=PackedVector3Array()
				var indices:=PackedInt32Array()
				var values:=PackedColorArray()
				vertices.resize(a*b)
				norms.resize(a*b)
				values.resize(a*b)
				var origin:=Vector3(Chart.X_MIN+column,.0,Chart.Z_MIN+row)
				for j in b:
					for i in a:
						var pos:=(j+row)*Chart.NX+column+i
						var k:=j*a+i
						vertices[k]=Vector3(i,heights[pos],j)
						norms[k]=normals[pos]
						values[k]=colors[pos]
						if i<a-1 and j<b-1:
							var u:=k+1 if not upper else k+a
							var v:=k+a if not upper else k+1
							indices.append(k);indices.append(u);indices.append(v)
							indices.append(v);indices.append(u);indices.append(k+a+1)
				var arrays:=[]
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX]=vertices
				arrays[Mesh.ARRAY_COLOR]=values
				arrays[Mesh.ARRAY_NORMAL]=norms
				arrays[Mesh.ARRAY_INDEX]=indices
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				var terrain:=MeshInstance3D.new()
				terrain.mesh=mesh
				terrain.material_override=surfaces[4 if upper else 0]
				terrain.name="Roof" if upper else "Seabed"
				terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(terrain)
				terrain.position=origin
				groups.append([terrain,99.,0])

func _batch(name0:String,frame:Transform3D,slot:int,range_m:float,minimum:=0)->void:
	var p:=frame.origin
	var cell:=Vector3(floor(p.x/28.),floor(p.y/28.),floor(p.z/28.))
	var key:=[name0,slot,cell,minimum,range_m]
	if not batches.has(key):batches[key]=[]
	batches[key].append(frame)

func _flush()->void:
	for key in batches:
		var items:Array=batches[key]
		var p:Vector3=key[2]*28.
		var mat:ShaderMaterial=surfaces[key[1]] if key[1]<5 else tissue[key[1]-5]
		var node:GeometryInstance3D
		if items.size()==1:
			node=MeshInstance3D.new()
			node.mesh=source[key[0]]
			node.transform=items[0]
		else:
			node=MultiMeshInstance3D.new()
			node.multimesh=_instances(key[0],items,p)
			node.position=p
		node.name=key[0]
		add_child(node)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override=mat
		node.extra_cull_margin=.44 if key[1]>=5 else .11
		groups.append([node,key[4],key[3]])
	batches.clear()

func _instances(key:String,items:Array,offset:Vector3)->MultiMesh:
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=source[key]
	mesh.instance_count=items.size()
	for i in items.size():
		var t:Transform3D=items[i]
		t.origin-=offset
		mesh.set_instance_transform(i,t)
	return mesh

func _cliffs()->void:
	for body in map.geology:
		var slot:=1
		var kind:="Reef"+str(body.n)
		if body.skin=="sulfide":slot=2
		if body.skin=="ice":
			kind="Floe"+str(int(body.n)%3)
			slot=3
		var frame:=Transform3D(Basis(U,body.yaw).scaled_local(body.r),body.p)
		_batch(kind,frame,slot,76.)
	# Distant walls continue below the navigable rocky outcrops.
	for level in 2:
		for z in range(Chart.Z_MIN,map.z_end,5):
			var line:=map._profile(z)
			for side:float in [-1.,1.]:
				var x:=clampf(line.x+side*rng.randf_range(35.,61.),-69.,69.)
				var p:=Vector3(x,map.bed(x,z)-3.,z)
				var r:=Vector3(rng.randf_range(4.,12.),rng.randf_range(8.,25.),rng.randf_range(5.,11.))
				_batch("Outcrop"+str(rng.randi_range(0,5)),Transform3D(Basis(U,rng.randf_range(-PI,PI)).scaled_local(r),p),1,73.,0)

func _seated(p:Vector3,scale:Vector3,align:=true)->Transform3D:
	var up:=map.floor_normal(p.x,p.z) if align else U
	var basis:=Basis(Quaternion(U,up))*Basis(U,rng.randf_range(-PI,PI))
	return Transform3D(basis.scaled_local(scale),p)

func _colonies()->void:
	for j in 1577:
		var z:=rng.randf_range(-17.,map.z_end-9.)
		var line:=map._profile(z)
		var x:=clampf(line.x+rng.randf_range(-29.,29.),-68.,68.)
		var d:=absf(x-line.x)
		var p:=Vector3(x,map.bed(x,z),z)
		var size:=rng.randf_range(.29,1.58)
		var tier:=0 if j%4==0 else 1 if j%3==0 else 2
		if j%4==0 and d>4.:
			var r:=Vector3(.68,.45,.8)*size
			_batch("Outcrop"+str(j%6),_seated(p-U*r.y*.63,r),1,32.,tier)
		else:
			_batch("Gravel"+str(j%5),_seated(p-U*.023,Vector3.ONE*size),1,21.,tier)
	for j in 477:
		var z:=rng.randf_range(-15.,map.z_end-15.)
		var line:=map._profile(z)
		var x:=clampf(line.x+rng.randf_range(-20.,20.),-68.,68.)
		var p:=Vector3(x,map.bed(x,z),z)
		var size:=rng.randf_range(.47,1.36)
		var tier:=0 if j%6==0 else 1 if j%3==0 else 2
		if map.ceiling_ice and p.y>-32. and absf(line.x-x)>2.1:
			for k in rng.randi_range(2,5):
				var clump:=p+Vector3(rng.randf_range(-1.05,1.05),.0,rng.randf_range(-1.13,1.13))
				clump.y=map.bed(clump.x,clump.z)-.031
				_batch("Lamina"+str((k+j)%3),_seated(clump,Vector3.ONE*size,false),6,24.,tier)
		elif j%3==0:_batch("Brittle",_seated(p+U*.005,Vector3.ONE*size),5,12.,tier)
		elif j%4==0:_batch("Pennatula",_seated(p-U*.016,Vector3.ONE*size),5,16.,tier)
	for hot:Array in map.vents:
		var top:Vector3=hot[0]
		for i in 17:
			var p:=top+Vector3(rng.randf_range(-3.76,3.76),.0,rng.randf_range(-3.68,3.68))
			p.y=map.bed(p.x,p.z)-.047
			var size:=rng.randf_range(.48,2.18)
			_batch("Nereis",_seated(p,Vector3.ONE*size),5,18.,i%3)
	# More detail where the manipulator works at the floor.
	for d in map.stations:
		for i in 22:
			var p:Vector3=d.p+Vector3(rng.randf_range(-4.,4.),.0,rng.randf_range(-1.4,5.9))
			p.y=map.bed(p.x,p.z)-.027
			var v:=Vector3.ONE*rng.randf_range(.21,1.11)
			_batch("Gravel"+str(i%5),_seated(p,v),1,17.,i%3)
			if i%4==0:_batch("Pennatula" if i%8==0 else "Brittle",_seated(p,v*1.6),5,14.,i%2)

func _creatures()->void:
	var count:=8 if map.ceiling_ice else 4
	for index in count:
		var z:=18.+index*(float(map.z_end-44)/float(count))+rng.randf_range(-8.,9.)
		var line:=map._profile(z)
		var cold:=not map.ceiling_ice and (index%2==1 or map.id in ["suture","umbilical"])
		var p:=Vector3(line.x,line.y+rng.randf_range(3.77,10.6),z)
		if map.id=="suture":p.y=maxf(p.y,-24.)
		var poses:=[]
		for j in rng.randi_range(3 if cold else 11,6 if cold else 32):
			var offset:=Vector3(rng.randf_range(-1.87,1.87),rng.randf_range(-1.68,1.68),rng.randf_range(-3.4,3.4))
			if not cold:offset.y*=.59
			var size:=rng.randf_range(.55,1.62)
			poses.append(Transform3D(Basis(U,rng.randf_range(-.077,.077)).scaled_local(Vector3.ONE*size),offset))
		var inst:=MultiMeshInstance3D.new()
		inst.multimesh=_instances("Aurelia" if cold else "Cod",poses,Vector3.ZERO)
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.material_override=tissue[3 if cold else 2]
		inst.extra_cull_margin=1.1
		add_child(inst)
		groups.append([inst,29.,0])
		schools.append([inst,p,rng.randf_range(.0,TAU),cold])

func configure(tier:int)->void:
	for row in groups:
		var node:GeometryInstance3D=row[0]
		node.visible=tier>=row[2]
		if row[1]>72. and row[1]<99. and tier>=1:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.visibility_range_end=row[1]*[.61,.79,1.,1.16][tier]
		node.visibility_range_end_margin=2.
	for surface in surfaces:surface.set_shader_parameter("clarity",[.65,.86,1.,1.06][tier])

func sample(stamp:float)->void:
	for mat in surfaces:
		mat.set_shader_parameter("survey_time",stamp)
		mat.set_shader_parameter("ping",stage.pulse_origin)
		mat.set_shader_parameter("ring",stage.pulse_radius())
		mat.set_shader_parameter("ping_energy",minf(1.,stage.sonar*.79))
	for i in tissue.size():
		tissue[i].set_shader_parameter("survey_time",stamp)
		if i==1:tissue[i].set_shader_parameter("flow",stage.sub.water)
	for item in schools:
		var frame:MultiMeshInstance3D=item[0]
		var p:Vector3=item[1]
		var offset:float=item[2]
		var cold:bool=item[3]
		var t:=stamp*(.112 if cold else .27)+offset
		var rad:=2.7 if cold else 6.72
		frame.position=p+Vector3(rad*sin(t),.73*sin(t*.871),.49*rad*cos(t))
		frame.rotation.y=atan2(cos(t),-.49*sin(t))


