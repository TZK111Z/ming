extends Node3D
## Night watch. Absolute right-hand motion, local to a matching RR-63 instance.
## The caller poses the register before this instance. Time is local to this removal.
const HAND:=preload("res://assets/machines/receipt.glb")
const FINISH:=preload("res://assets/equipment/patina.tres")
const LENGTH:=3.56
const START:=.904
const TRAVEL:=1.345
const BRIDGE:=.794
const WRIST:=Vector3(.163,-.080,.086)
const FRONT:=Vector3.BACK
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT
const SWAY_SIDE:=[-1.,1.,-1.,-1.,1.,1.]
## Gunnar's lower shackle reaches below the enamel. Roll under it before opposing the thumb.
const GRIP:=[-.487,-.494,-.477,-.480,-.503,-.597]
const CRADLE:={"Thumb":.034,"Little":-.056,"Annular":-.017}
const PHASES:={"Thumb":[.224,.684,.801,.989],"Index":[.295,.691,.803,.964],
	"Middle":[.289,.657,.788,.94],"Annular":[.243,.646,.728,.969],"Little":[.129,.627,.675,.908]}
var _hand:Node3D
var _parts:Dictionary={}
var _indices:Dictionary={}
var _tally:MeshInstance3D
var _which:=0
var _slot:=0
var _sample:=-1.
var _carrier:Transform3D
var _pendant:Transform3D

func duration()->float:return LENGTH

func fraction(elapsed:float)->float:
	return clampf((elapsed-START)/TRAVEL,0.,1.)

func setup()->void:
	if is_instance_valid(_hand):return
	_hand=HAND.instantiate() as Node3D
	add_child(_hand)
	for m:MeshInstance3D in _hand.find_children("*","MeshInstance3D",true,false):
		m.material_override=FINISH
		m.lod_bias=128.
		m.extra_cull_margin=.159
		_parts[String(m.name)]=m
		if PHASES.has(String(m.name)):
			_indices[String(m.name)]=[m.find_blend_shape_by_name("Open"),m.find_blend_shape_by_name("Slide")]
			if CRADLE.has(String(m.name)):_indices[String(m.name)].append(m.find_blend_shape_by_name("Cradle"))
	_hand.visible=false

func _home(n:int)->Vector3:
	return Vector3((n-3.5)*.516,1.563,.233)

func _fingers(sec:float)->void:
	for key in PHASES:
		var phase:Array=PHASES[key]
		var m:=_parts[key] as MeshInstance3D
		var ind:Array=_indices[key]
		var open:=1.-smoothstep(phase[0],phase[1],sec)
		var held:=smoothstep(phase[2],phase[3],sec)
		m.set_blend_shape_value(ind[0],open)
		m.set_blend_shape_value(ind[1],1.-open-held)
		if ind.size()>2:
			var t:float=sec-float(CRADLE[key])
			var tension:=.338*smoothstep(1.068,1.431,t)*(1.-smoothstep(1.494,1.942,t))
			var cup:=smoothstep(2.118,2.686,t)*(1.-.371*smoothstep(2.753,3.127,t))
			m.set_blend_shape_value(ind[2],tension+cup)

func _sleeve(sec:float)->void:
	var incline:=smoothstep(.119,1.083,sec)
	var load0:=smoothstep(1.19,1.872,sec)
	var bent:=smoothstep(2.097,2.67,sec)
	var drop:=smoothstep(3.057,3.485,sec)
	var pitch:=.054-.134*incline+.139*load0-.218*bent+.173*drop
	var turn:=-.023+.076*incline-.043*load0+.104*bent-.177*drop
	var spin:=.091-.187*incline+.047*load0+.173*bent-.033*drop
	var b:=Basis(RIGHT,pitch)*Basis(UP,turn)*Basis(FRONT,spin)
	_parts.Sleeve.transform=Transform3D(b,WRIST-b*WRIST)

func _reach(n:int,t:float)->Transform3D:
	var q:=clampf((t-.091)/.522,0.,1.)
	var off:=Vector3(.201,-.409,.213).bezier_interpolate(
		Vector3(.166,-.362,.186),Vector3(.091,-.034,.044),Vector3(.055,-.019,.009),q)
	if t>.613:
		off=Vector3(.055,-.019,.009).bezier_interpolate(
			Vector3(.033,-.010,-.009),Vector3(.008,.002,.0),Vector3.ZERO,clampf((t-.613)/.309,.0,1.))
	var spin:=1.-smoothstep(.092,.753,t)
	var axis:=Basis(RIGHT,.129*spin)*Basis(UP,-.118*spin)*Basis(FRONT,float(GRIP[n-1])+.223*spin)
	return Transform3D(axis,off)

func _lift(n:int,t:float,board)->Transform3D:
	var xf:Transform3D=board.ring_transform(n)
	var carry:=smoothstep(2.105,2.679,t)
	var settle:=smoothstep(2.598,3.012,t)
	var below:=smoothstep(3.038,3.526,t)
	var drift:=sin((t-2.219)*5.38)
	var roll:=.109+.037*sin(n*1.22)+.061*settle-.259*below
	var yaw:float=[-.133,.014,-.197,-.038,-.187,.146][n-1]
	var goal:=Basis(UP,yaw+.046*settle+.173*below)*Basis(RIGHT,-.29-.071*settle+.175*below)*Basis(FRONT,roll)
	var position:=_home(n)+Vector3(-.015+.0024*drift,.005-.008*settle,.31+.0047*settle)
	var outxf:=xf.interpolate_with(Transform3D(goal,position),carry)
	outxf.origin+=sin(PI*carry)*Vector3(.009,.013,.024)
	outxf.origin+=Vector3(.167*below,-.432*below,.182*below)
	return outxf

func _enamel(n:int,t:float,board)->Transform3D:
	var p:Transform3D=board.charm_transform(n)
	var s:float=SWAY_SIDE[n-1]
	var pivot:=Vector3(s*(.06704*cos(.337)+.0099),.06704*sin(.337)-.0394,.011)
	var k:=maxf(0.,t-2.106)
	var tilt:float=(-.149+.249*exp(-2.673*k)*sin(13.773*k))+smoothstep(3.04,3.53,t)*.327
	var lean:float=.111+.264*exp(-1.774*k)*sin(12.802*k+.741)-.129*smoothstep(3.,3.523,t)
	var rot:=Basis(FRONT,tilt)*Basis(RIGHT,lean)
	if t<=2.106:return p
	var blended:=p.basis.slerp(rot,smoothstep(2.106,2.327,t))
	return Transform3D(blended,pivot-blended*pivot)

func pose(n:int,elapsed:float,board)->void:
	if not is_instance_valid(_hand):setup()
	if not is_instance_valid(board) or n<1 or n>6:
		_hand.visible=false
		if is_instance_valid(_tally):_tally.visible=false
		return
	var t:=clampf(elapsed,0.,LENGTH)
	_slot=n
	_sample=t
	var show_hand:=t>.091 and t<3.526
	_carrier=_lift(n,t,board)
	_pendant=_enamel(n,t,board)
	_hand.visible=show_hand
	_hand.transform=_carrier*_reach(n,t)
	_fingers(t)
	_sleeve(t)
	var visible_copy:bool=show_hand and board.progress(n)>=BRIDGE
	if visible_copy and (not is_instance_valid(_tally) or _which!=n):
		if is_instance_valid(_tally):_tally.free()
		_tally=board.make_ring(n)
		add_child(_tally)
		_which=n
	if is_instance_valid(_tally):
		_tally.visible=visible_copy
		_tally.transform=_carrier
		_tally.get_child(0).transform=_pendant

func camera_transform(n:int,elapsed:float)->Transform3D:
	var t:=clampf(elapsed,0.,LENGTH)
	var ref:=_home(n)
	var focus:=smoothstep(.116,1.063,t)
	var forward:=smoothstep(1.118,1.808,t)
	var present:=smoothstep(1.881,2.656,t)
	var empty:=smoothstep(3.038,3.535,t)
	var s:float=SWAY_SIDE[clampi(n,1,6)-1]
	var eye:=Vector3(-.044,.171,.872)
	eye=eye.lerp(Vector3(-.10+.020*s,.139,.636),focus)
	eye=eye.lerp(Vector3(-.066,.136,.746),forward)
	eye=eye.lerp(Vector3(-.056+.032*s,.113,.726),present)
	eye=eye.lerp(Vector3(-.035,.168,.896),empty)
	var point:=Vector3(.004,.171,-.018)
	point=point.lerp(Vector3(.034,.022,.001),focus)
	point=point.lerp(Vector3(.024,.065,.026),smoothstep(1.182,1.659,t))
	point=point.lerp(Vector3(.021,.014,.087),smoothstep(1.804,2.214,t))
	point=point.lerp(Vector3(.012+.006*s,-.008,.306),smoothstep(2.062,2.676,t))
	point=point.lerp(Vector3(.013,.171,-.019),empty)
	return Transform3D(Basis.IDENTITY,ref+eye).looking_at(ref+point,UP)

func camera_fov(_n:int,elapsed:float)->float:
	var f:=lerpf(46.4,39.46,smoothstep(.116,1.063,elapsed))
	f+=4.89*smoothstep(1.118,1.808,elapsed)-9.388*smoothstep(2.041,2.712,elapsed)
	return lerpf(f,45.8,smoothstep(3.038,3.535,elapsed))

## Distance along the optical axis, in metres. Read after pose(n,elapsed,board).
## Returns to the empty hook as the ring exits frame. Does not edit the camera.
func focus_distance(n:int,elapsed:float)->float:
	var t:=clampf(elapsed,0.,LENGTH)
	var target:=_home(n)
	if _slot==n and absf(_sample-t)<.0001:
		target=_carrier.origin.lerp(target,smoothstep(3.036,3.383,t))
	var eye:=camera_transform(n,elapsed)
	return maxf(.09,-eye.basis.z.dot(target-eye.origin))
