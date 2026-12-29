extends Node3D
## Polar cod. The rest positions are seeded once, the school state is a
## function of absolute time. No accumulated boid state or fixed time step.
const STUDY := preload("shoal.glb")
const SCALES := preload("shoal.gdshader")
const GRAIN := preload("grain.png")

var spacing:=1.
var _mesh:MultiMesh
var _rest:=PackedVector3Array()
var _traits:=PackedVector4Array()
var _centres:=PackedVector3Array()

func setup(count:=18, key:=803) -> void:
	if _mesh:return
	var sample:Node3D=STUDY.instantiate()
	_mesh=MultiMesh.new()
	_mesh.mesh=sample.find_children("*","MeshInstance3D",true,false)[0].mesh
	_mesh.transform_format=MultiMesh.TRANSFORM_3D
	_mesh.use_custom_data=true
	_mesh.use_colors=true
	_mesh.instance_count=maxi(1,count)
	_centres.resize(_mesh.instance_count)
	sample.free()
	var shoal:=MultiMeshInstance3D.new()
	shoal.multimesh=_mesh
	shoal.name="Margin"
	shoal.extra_cull_margin=.11
	var mat:=ShaderMaterial.new()
	mat.shader=SCALES
	mat.set_shader_parameter("grain",GRAIN)
	shoal.material_override=mat
	shoal.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	shoal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shoal)
	var rng:=RandomNumberGenerator.new()
	rng.seed=key
	for i in _mesh.instance_count:
		_mesh.set_instance_color(i,Color.WHITE)
		_rest.append(Vector3.ZERO if i==0 else _sample_volume(rng))
		_traits.append(Vector4(rng.randf_range(-PI,PI),rng.randf_range(2.17,2.91),rng.randf(),1. if i==0 else rng.randf_range(.658,1.061)))
	pose(.0)

func _sample_volume(rng:RandomNumberGenerator) -> Vector3:
	# A fish needs more room along its length than across its flanks.
	var scale_to:=Vector3(.213,.111,.331)*pow(float(_mesh.instance_count),1./3.)
	var q:=Vector3.ZERO
	for j in 180:
		q=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
		if q.length_squared()>1.:continue
		q*=scale_to*(1.+.003*j)
		var free_space:=true
		for p in _rest:
			if ((q-p)/Vector3(.169,.126,.38)).length_squared()<1.:
				free_space=false
				break
		if free_space:return q
	return q

func pose(t:float, drive:=1.) -> void:
	## No net translation. The root can follow a path in the parent scene.
	if not _mesh:setup()
	_school(t,drive,.0,.0)

func cross(t:float, speed:=.72, weave:=.43) -> void:
	## At t=0 the lead fish crosses the plane through this root.
	if not _mesh:setup()
	_school(t,clampf(speed/.72,.35,1.22),maxf(speed,.08),weave)

func _school(t:float, drive:float, speed:float, weave:float) -> void:
	for i in _mesh.instance_count:
		var info:=_traits[i]
		var p:=_rest[i]*spacing
		var age:=t-p.z*.83
		var a:=info.x
		var turn:=1.12*age
		var path:=Vector3(weave*sin(turn),weave*.36*sin(.79*age),-t*speed)
		var v:=Vector3(1.12*weave*cos(turn),.2844*weave*cos(.79*age),-maxf(.49,speed))
		if i>0:
			# A heading change reaches the trailing fish a fraction later.
			var w:=1.783*age+a
			path+=Vector3(.021*sin(w)+.028*sin(1.457*age),.014*sin(w*.854),.027*cos(.931*t+a))
			v+=Vector3(.0374*cos(w)+.0408*cos(1.457*age),.0213*cos(.854*w),-.0251*sin(.931*t+a))
		var bank:=.218*weave*sin(turn)+.071*sin(2.16*age+a)
		var f:=Basis.looking_at(v.normalized(),Vector3.UP)*Basis(Vector3.BACK,bank)
		var energy:=clampf(drive*(.834+.161*sin(1.71*age+a)),.0,1.25)
		var pulse:=t*info.y+.163*sin(1.93*age+a)+a
		_centres[i]=p+path
		_mesh.set_instance_transform(i,Transform3D(f.scaled_local(Vector3.ONE*info.w),_centres[i]))
		_mesh.set_instance_custom_data(i,Color(fposmod(pulse,1.),energy,info.z,clampf(.5+1.22*bank,.0,1.)))

func point_at(index:=0) -> Vector3:
	if not _mesh:setup()
	var i:=clampi(index,0,_mesh.instance_count-1)
	return (global_transform if is_inside_tree() else transform)*_centres[i]
