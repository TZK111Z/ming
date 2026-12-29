extends Node3D
## Stateless break-through, water films, ballistic droplets and the continuing basin swell.
const SEA=preload("res://assets/well/spray.png")
const BASIN=preload("res://assets/well/basin.gdshader")
const CREST=preload("res://assets/well/crest.gdshader")
const FILM=preload("res://assets/well/film.gdshader")
const SHEET=preload("res://assets/well/sheet.gdshader")
const DROPS=preload("res://assets/well/drops.gdshader")
var mats:Array[ShaderMaterial]=[]
var surface:MeshInstance3D
var crests:MeshInstance3D
var coating:MeshInstance3D
var curtains:MeshInstance3D
var beads:MultiMeshInstance3D

class Grid:
	var p:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var data:=PackedVector2Array()
	var index:=PackedInt32Array()
	var columns:=0
	var start:=0
	func open(count:int)->void:
		start=p.size()
		columns=count
	func put(point:Vector3,param:Vector2,tag:Vector2)->void:
		var id:=p.size()
		p.append(point)
		uv.append(param)
		data.append(tag)
		var i:=id-start
		if i>=columns and i%columns>0:
			index.append_array(PackedInt32Array([id-columns-1,id-1,id,id-columns-1,id,id-columns]))
	func commit()->ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=p
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=data
		arrays[Mesh.ARRAY_INDEX]=index
		var out:=ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return out

func material(shader:Shader,priority:=0)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("sea",SEA)
	m.render_priority=priority
	mats.append(m)
	return m

func part(id:String,mesh:Mesh,m:ShaderMaterial,box:AABB)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=id
	piece.mesh=mesh
	piece.material_override=m
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.custom_aabb=box
	piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(piece)
	return piece

func setup()->void:
	if is_instance_valid(surface):
		return
	var patch:=PlaneMesh.new()
	patch.size=Vector2(12.028,12.028)
	patch.subdivide_width=138
	patch.subdivide_depth=138
	surface=part("TidalWell",patch,material(BASIN),AABB(Vector3(-6.045,-2.352,-6.045),Vector3(12.09,2.142,12.09)))
	crests=part("BowAndSkirt",_breakers(),material(CREST,2),AABB(Vector3(-4.,-2.,-4.),Vector3(8.,3.6,8.)))
	coating=part("ShellFilm",_film(),material(FILM,1),AABB(Vector3(-1.86,-2.1,-1.86),Vector3(3.72,5.6,3.72)))
	curtains=part("Scuppers",_curtains(),material(SHEET,3),AABB(Vector3(-3.6,-2.,-4.7),Vector3(7.2,7.7,8.3)))
	_droplets()

func _breakers()->ArrayMesh:
	var mesh:=Grid.new()
	for j in 4:
		var n:=180 if j<2 else 136
		mesh.open(n+1)
		for k in 7:
			var v:=k/6.
			for i in n+1:
				var u:=float(i)/n
				mesh.put(Vector3(sin(TAU*u),v,cos(TAU*u)),Vector2(u,v),Vector2(j,.0))
	return mesh.commit()

func _film()->ArrayMesh:
	# B6 uses two elliptical end caps and a straight pressure cylinder. This film follows
	# the actual 80 meridians and cap intervals, leaving the moving skirt and hatch free.
	var mesh:=Grid.new()
	var profile:=PackedVector2Array()
	for j in range(11,0,-1):
		var a:=1.464*j/12.
		profile.append(Vector2(.968-.452*sin(a),1.624*cos(a)))
	for j in 12:
		profile.append(Vector2(lerpf(.968,3.437,j/11.),1.624))
	for j in range(1,11):
		var a:=1.464*j/12.
		profile.append(Vector2(3.437+.932*sin(a),1.624*cos(a)))
	mesh.open(81)
	for h in profile:
		var z:=h.x
		var normal:=Vector2(1.,.0)
		if z<.968:
			normal=Vector2(h.y/(1.624*1.624),(z-.968)/(.452*.452)).normalized()
		if z>3.437:
			normal=Vector2(h.y/(1.624*1.624),(z-3.437)/(.932*.932)).normalized()
		for i in 81:
			var u:=float(i)/80.
			var a:=TAU*u
			var radius:=h.y+.009*normal.x
			mesh.put(Vector3(sin(a)*radius,z+.009*normal.y,cos(a)*radius),Vector2(u,z),normal)
	return mesh.commit()

func _curtains()->ArrayMesh:
	var mesh:=Grid.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=384117
	# Drain points lie on the two 3.446 m diameter bands, the skirt, the windows,
	# the four rubber boots, the crown and the rear crosshead respectively.
	var counts:=[54,56,36,24,24,16,26]
	for group:int in counts.size():
		var num:int=counts[group]
		for i in num:
			var phase:=rng.randf()
			var theta:=TAU*(i+.794*rng.randf())/num
			var out:=Vector3(sin(theta),.0,cos(theta))
			var pt:=out*1.712+Vector3.UP*3.407
			match group:
				1:pt=out*1.713+Vector3.UP*.919
				2:pt=out*1.412+Vector3.UP*.284
				3:
					var a:=TAU*(i%4+1)/5.
					var e:=Vector3(sin(a),.0,cos(a))
					var offset:=rng.randf_range(-.315,.315)
					pt=1.733*e+e.rotated(Vector3.UP,PI*.5)*offset+Vector3.UP*(2.477-sqrt(.443*.443-offset*offset))
				4:
					var a:=PI*.25+PI*.5*(i%4)
					var e:=Vector3(sin(a),.0,cos(a))
					pt=e*1.75+e.rotated(Vector3.UP,PI*.5)*rng.randf_range(-.235,.235)+Vector3.UP*.041
				5:pt=out*.739+Vector3.UP*4.356
				6:pt=Vector3(rng.randf_range(-2.979,2.979),6.096,-3.779)
			mesh.open(2)
			for j in 13:
				for k in 2:
					mesh.put(pt,Vector2(float(k),j/12.),Vector2(phase,float(group)))
	return mesh.commit()

func _droplets()->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=6144
	var rng:=RandomNumberGenerator.new()
	rng.seed=731074
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_color(i,Color.WHITE)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	beads=MultiMeshInstance3D.new()
	beads.name="AirborneBrine"
	beads.multimesh=mm
	beads.material_override=material(DROPS,4)
	beads.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beads.custom_aabb=AABB(Vector3(-6.,-2.71,-6.),Vector3(12.,10.,12.))
	beads.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(beads)

func pose(seconds:float,rise:float,power:float)->void:
	var q:=clampf(seconds*.25,.0,1.)
	var speed:=7.821*q*(1.-q)
	var data:=Vector4(seconds,rise,speed,power)
	for m in mats:
		m.set_shader_parameter("motion",data)
	crests.visible=seconds>.267 and seconds<4.492
	coating.visible=seconds>.342 and seconds<9.396
	curtains.visible=seconds>-.297 and seconds<9.483
	beads.visible=seconds>-.383 and seconds<13.41
