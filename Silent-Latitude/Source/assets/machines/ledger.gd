extends Node3D
## The personnel register is an absolute-position mechanism. Its local origin is on
## the wall at floor level, +Z facing the observer. No timers or gameplay state.
const FRAME=preload("res://assets/machines/ledger.glb")
const TALLIES=preload("res://assets/machines/ledger_rings.glb")
const SURFACE=preload("res://assets/machines/ledger.gdshader")
const ACETATE=preload("res://assets/machines/ledger_glass.gdshader")
const PAINT=preload("res://assets/machines/ledger_ids.png")
const SALT=preload("res://assets/machines/brine.png")
const PEOPLE:=["莉娅·沃德","费恩·沃德","马利克","伊内斯","耿岳","贡纳"]
const LABELS:=["LEAH WARD","FINN WARD","MALIK","INÉS","GENG YUE","GUNNAR"]
const CAPACITY:=63
const CABINET:=AABB(Vector3(-1.729,.32,0),Vector3(3.458,2.3045,.4045))
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT
const FRONT:=Vector3.BACK
const LIFT_END:=.296
const WITHDRAWN:=.632
const FADE_START:=.794
const FADE_END:=.89
const COUNT_START:=.731
const COUNT_END:=.949
var clock:=.0
var power_level:=1.
var total:=57.
var count:=57
var _model:Node3D
var _skeleton:Skeleton3D
var _metal:ShaderMaterial
var _rings:Dictionary={}
var _meshes:Dictionary={}
var _pendants:Dictionary={}
var _lights:Array[SpotLight3D]=[]
var _mounts:Dictionary={}
var _saved:=PackedFloat64Array()
var _phase:=PackedFloat64Array()
var _back:=Basis.IDENTITY
var _axis:=Basis.IDENTITY
var _lamp_scale:=1.

func setup()->void:
	if is_instance_valid(_model):
		remove_child(_model)
		_model.queue_free()
	_rings.clear()
	_meshes.clear()
	_pendants.clear()
	_mounts.clear()
	_lights.clear()
	_saved.resize(CAPACITY)
	_saved.fill(.0)
	_phase.resize(CAPACITY)
	_phase.fill(-2.)
	_model=FRAME.instantiate() as Node3D
	add_child(_model)
	_skeleton=_model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	_metal=ShaderMaterial.new()
	_metal.shader=SURFACE
	_metal.set_shader_parameter("brine",SALT)
	_metal.set_shader_parameter("atlas",PAINT)
	for mesh:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=_metal
		mesh.extra_cull_margin=.136
	for id in _skeleton.get_bone_count():
		_mounts[_skeleton.get_bone_name(id)]=id
	_axis=_skeleton.get_bone_global_rest(0).basis
	_back=_axis.inverse()
	var tray:=TALLIES.instantiate()
	for t:MeshInstance3D in tray.find_children("*","MeshInstance3D",true,false):
		var token:=String(t.name)
		if token.begins_with("Token"):_meshes[token.trim_prefix("Token").to_int()]=t.mesh
		if token.begins_with("Charm"):_pendants[token.trim_prefix("Charm").to_int()]=t.mesh
	tray.free()
	for x in [-.738,.738]:
		var lamp:=SpotLight3D.new()
		lamp.name="LedgerLampA" if x<.0 else "LedgerLampB"
		lamp.position=Vector3(x,2.065,.381)
		lamp.light_color=Color("ffe1b1")
		lamp.light_specular=.379
		lamp.spot_angle=73.
		lamp.spot_angle_attenuation=.766
		lamp.spot_range=1.024
		lamp.spot_attenuation=.504
		lamp.shadow_enabled=false
		lamp.rotation.x=-1.241
		_model.add_child(lamp)
		_lights.append(lamp)
	_protective_sheets()
	pose(.0,[],1.)

func _protective_sheets()->void:
	var points:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var offsets:=PackedVector2Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for i in 8:
		var p:=Vector3((i-2.5)*.516+.034,1.958,.1922)
		var size:=Vector2(.345,.108)
		if i>=6:
			p=Vector3(.897+.146*(i-6),2.31,.3582)
			size=Vector2(.108,.095)
		for k in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			points.append(p+Vector3(k.x*size.x*.5,k.y*size.y*.5,0))
			uvs.append(k*.5+Vector2(.5,.5))
			offsets.append(Vector2(i*.153,i*.219))
			normals.append(FRONT)
		for j in [0,2,1,0,3,2]:indices.append(4*i+j)
	var buf:=[]
	buf.resize(Mesh.ARRAY_MAX)
	buf[Mesh.ARRAY_VERTEX]=points
	buf[Mesh.ARRAY_NORMAL]=normals
	buf[Mesh.ARRAY_TEX_UV]=uvs
	buf[Mesh.ARRAY_TEX_UV2]=offsets
	buf[Mesh.ARRAY_INDEX]=indices
	var panels:=ArrayMesh.new()
	panels.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buf)
	var mat:=ShaderMaterial.new()
	mat.shader=ACETATE
	mat.set_shader_parameter("glass_wear",SALT)
	var housing:=MeshInstance3D.new()
	housing.name="CardGlazing"
	housing.mesh=panels
	housing.material_override=mat
	housing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(housing)


func _joint(key:String,angle:float)->void:
	var basis0:=_back*Basis(RIGHT,angle)*_axis
	_skeleton.set_bone_pose_rotation(_mounts[key],basis0.get_rotation_quaternion())

## A six-entry array is the campaign state. A complete historical roll, if needed,
## accepts up to 63 entries. Missing non-divers are already accounted for.
func pose(seconds:float,cleared:Array,power:float=1.)->void:
	if not is_instance_valid(_skeleton):return
	clock=seconds
	power_level=clampf(power,.0,1.)
	total=.0
	var lens_a:=Vector3.ZERO
	var lens_b:=Vector3.ZERO
	for i in CAPACITY:
		var v:=clampf(float(cleared[i]),.0,1.) if i<cleared.size() else (0. if i<6 else 1.)
		var number:=i+1
		var alpha:=smoothstep(.493,.798,v)
		var bounce:=sin(PI*smoothstep(.798,.931,v))*.019
		if _phase[i]!=alpha*PI+bounce:
			_joint("Vane%02d"%number,alpha*PI+bounce)
			_phase[i]=alpha*PI+bounce
		_saved[i]=v
		if i<3:lens_a[i]=alpha
		elif i<6:lens_b[i-3]=alpha
		if v<FADE_END:
			if not _rings.has(number):
				_rings[number]=make_ring(number)
				_model.add_child(_rings[number])
			var ring:MeshInstance3D=_rings[number]
			ring.visible=true
			ring.transform=ring_transform(number)
			if number<=6:ring.get_child(0).transform=charm_transform(number)
			var paint:=ring.material_override as ShaderMaterial
			paint.set_shader_parameter("tally",Vector3(i,smoothstep(FADE_START,FADE_END,v),1.))
		elif _rings.has(number):
			_rings[number].visible=false
			_rings[number].transform=ring_transform(number)
			if number<=6:_rings[number].get_child(0).transform=charm_transform(number)
		total+=smoothstep(COUNT_START,COUNT_END,v)
	count=roundi(total)
	var tens:=floorf(total*.1)+smoothstep(9.317,10.,fmod(total,10.))
	_joint("Digit0",tens*TAU*.1)
	_joint("Digit1",total*TAU*.1)
	_metal.set_shader_parameter("power",power_level)
	_metal.set_shader_parameter("lamps_a",lens_a)
	_metal.set_shader_parameter("lamps_b",lens_b)
	_refresh_lights()

func _refresh_lights()->void:
	for lamp in _lights:
		lamp.light_energy=.375*power_level*_lamp_scale
		lamp.visible=lamp.light_energy>.0001

func set_light_scale(value:float)->void:
	_lamp_scale=clampf(value,0.,2.)
	_refresh_lights()

## Returns a full-size removable brass token. The caller may display this on a hand.
func make_ring(number:int)->MeshInstance3D:
	if number<1 or number>CAPACITY or _meshes.is_empty():return null
	var mi:=MeshInstance3D.new()
	mi.name="Tally%02d"%number
	mi.mesh=_meshes[number if number<7 else 0]
	var ink:=_metal.duplicate() as ShaderMaterial
	ink.set_shader_parameter("tally",Vector3(number-1.,0.,1.))
	mi.material_override=ink
	if number<=6:
		var child:=MeshInstance3D.new()
		child.name="Enamel"
		child.mesh=_pendants[number]
		child.material_override=ink
		mi.add_child(child)
	return mi

func progress(number:int)->float:
	if number<1 or number>CAPACITY:return .0
	if _saved.size()<CAPACITY:return .0 if number<=6 else 1.
	return _saved[number-1]

func ring_visible(number:int)->bool:
	return _rings.has(number) and _rings[number].visible

func ring_coverage(number:int)->float:
	return 1.-smoothstep(FADE_START,FADE_END,progress(number)) if number>0 and number<=CAPACITY else .0

func ring_home(number:int)->Vector3:
	if number<1 or number>CAPACITY:return Vector3.ZERO
	if number<=6:return Vector3((number-3.5)*.516,1.563,.233)
	var ix:=number-7
	return Vector3((ix%19-9)*.166,1.148-.284*floorf(ix/19.),.233)

func ring_transform(number:int)->Transform3D:
	var p:=ring_home(number)
	var v:=progress(number)
	var h:=smoothstep(.068,LIFT_END,v)
	var f:=smoothstep(LIFT_END,WITHDRAWN,v)
	var down:=smoothstep(.59,.925,v)
	var s:=1. if number%2 else -1.
	var sway:=.0 if v<=.0 or v>=1. else h*sin(PI*v)*sin(4.1*clock+.913*number)
	var slip:=sin(PI*h)*.046
	var roll:=Basis(FRONT,s*(.041*h-.179*down+slip+.032*sway))
	var turn:=Basis(UP,s*f*(.095+.082*down+.019*sway))
	var nod:=Basis(RIGHT,-f*(.078+.142*down))
	p+=Vector3(s*.012*down,.028*h-.088*down,.124*f+.005*down)
	return Transform3D(turn*nod*roll,p)

## Relative rotation of the small enamel detail on a watch tally.
func charm_transform(number:int)->Transform3D:
	if number<1 or number>6:return Transform3D.IDENTITY
	var side:float=[-1.,1.,-1.,-1.,1.,1.][number-1]
	var pivot:=Vector3(side*(.06704*cos(.337)+.0099),.06704*sin(.337)-.0394,.011)
	var v:=progress(number)
	var drift:=sin(v*PI)*smoothstep(.03,.128,v)
	var a:=side*.306*drift*sin(3.21*PI*v+.375*number)+.131*drift*cos(8.01*clock+number)
	var b:=.209*drift*sin(2.079*PI*v+.14)
	var swing:=Basis(FRONT,a)*Basis(RIGHT,b)
	return Transform3D(swing,pivot-swing*pivot)

## Local face centre of the riveted number plate. Use ring_home for a fixed hook.
func ring_position(number:int)->Vector3:
	if number<1 or number>CAPACITY:return Vector3.ZERO
	return ring_transform(number)*Vector3(0.,-.0597,.00955)

func snapshot()->Dictionary:
	return {"seconds":clock,"power":power_level,"cleared":Array(_saved)}

func restore(data:Dictionary)->void:
	if not is_instance_valid(_skeleton):setup()
	pose(float(data.get("seconds",0.)),data.get("cleared",[]),float(data.get("power",1.)))

const CAMERAS:={
	"wall":[Vector3(0,1.511,3.5),Vector3(0,1.494,0.195),42,0],
	"full":[Vector3(1.217,1.626,3.638),Vector3(0.117,1.494,0.19),43,0],
	"counter":[Vector3(1.11,2.192,1.14),Vector3(1.112,2.312,0.331),38,0],
	"counter_side":[Vector3(0.814,2.172,0.951),Vector3(1.074,2.301,0.34),29,0],
	"total":[Vector3(1.248,2.338,0.927),Vector3(1.097,2.31,0.341),22,0],
	"header":[Vector3(-0.19,2.176,2.374),Vector3(0,2.34,0.284),49,0],
	"night":[Vector3(0,1.688,2.531),Vector3(0,1.718,0.174),43,0],
	"row":[Vector3(0,1.651,2.668),Vector3(0,1.718,0.174),41,0],
	"pair":[Vector3(-0.947,1.704,1.207),Vector3(-1.032,1.73,0.188),47,0],
	"staff":[Vector3(-0.731,1.296,1.995),Vector3(-0.132,0.882,0.196),54,0],
	"farewell":[Vector3(-1.834,1.587,1.32),Vector3(-0.673,1.757,0.181),41,0],
	"operator":[Vector3(0.367,1.642,2.113),Vector3(0.168,1.719,0.137),59,0],
	"name":[Vector3(0.085,0.444,0.409),Vector3(0,0.393,-0.049),24,1],
	"ring":[Vector3(0.039,0.013,0.369),Vector3(0,-0.008,-0.004),29,1],
	"slot":[Vector3(0,0.159,0.867),Vector3(0,0.161,-0.027),41,1],
	"close":[Vector3(0.116,0.136,0.67),Vector3(0,0.156,-0.022),54,1],
	"side":[Vector3(0.321,0.18,0.558),Vector3(0,0.152,-0.022),57,1],
	"vane":[Vector3(-0.079,0.239,0.459),Vector3(0,0.232,-0.015),32,1],
	"eye":[Vector3(0.079,0.123,0.705),Vector3(0,0.139,-0.021),46,1],
	"peg":[Vector3(0.145,0.069,0.299),Vector3(0,0.022,-0.016),33,1],
	"detail":[Vector3(0.111,0.016,0.24),Vector3(0,-0.034,0.003),32,2],
	"hand":[Vector3(0.177,0.123,0.389),Vector3(0,0,0),42,2],
	"hook":[Vector3(-0.158,0.062,0.421),Vector3(0,0.016,0),31,1],
	"plate":[Vector3(0.071,0.051,0.355),Vector3(0,0.038,-0.02),43,1],
	"keep":[Vector3(-0.032,0.017,0.268),Vector3(-0.067,-0.016,0.006),29,2],
	"token":[Vector3(0,0,0.254),Vector3(0,-0.015,0),38,2],
	"returning":[Vector3(0.124,0.129,0.668),Vector3(0,0.084,0.003),44,2],
	"first":[Vector3(-1.524,1.653,0.949),Vector3(-1.106,1.702,0.194),57,0],
}
func camera_transform(shot:String="wall",number:int=1)->Transform3D:
	var c:Array=CAMERAS.get(shot,CAMERAS.wall)
	if number>6 and shot in ["close","slot","name","vane"]:c=CAMERAS.plate
	var ref:=Vector3.ZERO
	if c[3]==1:ref=ring_home(number)
	if c[3]==2:ref=ring_transform(number).origin
	var eye:Vector3=c[0]
	var look:Vector3=c[1]
	if shot=="keep" and number in [2,5,6]:
		eye.x=-eye.x
		look.x=-look.x
	return Transform3D(Basis.IDENTITY,ref+eye).looking_at(ref+look,UP)

func camera_fov(shot:String="wall",number:int=1)->float:
	if number>6 and shot in ["close","slot","name","vane"]:return CAMERAS.plate[2]
	return float(CAMERAS.get(shot,CAMERAS.wall)[2])
