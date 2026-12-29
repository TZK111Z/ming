extends "res://assets/machines/rig.gd"
## H3 breathing hose / P6 signal and power jumper. One mesh per complete or torn line.
## Local-space anchors refer to the two outer connector mating faces, not pivots.
const LINES := {"hose":1.0,"cable":1.0}
const PARTS = preload("res://assets/machines/line_ids.png")
const SIDES := 2
const BENDS := 18
const TERMINAL := .166
const CUT_DURATION := 1.23
const LEFT := Vector3(-.705,.047,0.)
const RIGHT := Vector3(.705,.047,0.)
var _left := LEFT
var _right := RIGHT
var _frames: Array[Basis]=[]
var _points := PackedVector3Array()
var _keys: Array[String]=[]
var _broken := .0
var _line: MeshInstance3D

func equipment_types()->Dictionary:
	return LINES

func setup(machine_kind:String)->void:
	_left=LEFT
	_right=RIGHT
	_line=null
	_frames.resize(SIDES*(BENDS+1))
	_points.resize(SIDES*(BENDS+1))
	_keys.clear()
	for i in SIDES:
		for j in BENDS+1:_keys.append("Link%d_%02d"%[i,j])
	super.setup(machine_kind)
	if not _skeleton:return
	_line=_model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	_line.extra_cull_margin=1.1
	_metal.set_shader_parameter("cast_labels",PARTS)

func set_span(a:Vector3,b:Vector3)->bool:
	if not a.is_finite() or not b.is_finite() or a.distance_squared_to(b)<.45*.45:
		return false
	_left=a
	_right=b
	if _skeleton:_pose_attachment({})
	return true

func plug_transform(side:int)->Transform3D:
	var idx:=0 if side<0 else BENDS+1
	return _mount_frame(idx,-1. if side<0 else 1.,weakspot() if side<0 else muzzle())

func cut_point()->Vector3:
	return (severed_end(-1)+severed_end(1))*.5

func severed_end(side:int)->Vector3:
	return _points[BENDS if side<0 else 2*BENDS+1]

func cut_transform(side:int)->Transform3D:
	return _mount_frame(BENDS if side<0 else 2*BENDS+1,1. if side<0 else -1.,severed_end(side))

func _mount_frame(index:int,sign_x:float,at:Vector3)->Transform3D:
	var orient:=_frames[index]
	return Transform3D(Basis(orient.z*sign_x,orient.y,-orient.x*sign_x),at)

func opened()->float:
	return _broken

func line_point(fraction:float)->Vector3:
	var f:=clampf(fraction,0.,1.)
	var v:float=(f if f<=.5 else 1.-f)*2.*BENDS
	var j:=mini(BENDS-1,floori(v))
	var k:=j+(0 if f<=.5 else BENDS+1)
	return _points[k].lerp(_points[k+1],v-j)

func _pose_attachment(options:Dictionary)->void:
	var a:Vector3=options.get("start",_left)
	var b:Vector3=options.get("end",_right)
	if not a.is_finite() or not b.is_finite() or a.distance_squared_to(b)<.45*.45:
		a=_left
		b=_right
	var span:=a.distance_to(b)
	var axis:Vector3=(b-a)/span
	var vertical:Vector3=options.get("up",U)
	var up:=vertical.slide(axis)
	if up.length_squared()<.0005:up=B.slide(axis) if absf(axis.z)<.9 else R.slide(axis)
	up=up.normalized()
	var depth:=axis.cross(up)
	var clock:=_time
	var drift:=clampf(options.get("drift",1.),.0,2.)
	var hose:=kind=="hose"
	var wave:=sin(clock*1.66+.29*cos(clock*.838))+(0. if hose else .46)
	var strength:=minf(1.,(span-TERMINAL*2.)/.98)
	var flex:=span-TERMINAL*2.
	var slack:=(.461 if hose else .403)*sqrt(maxf(.0025,1.168*1.168-flex*flex))
	var lift:float=options.get("lift",minf(.348,slack))
	lift=clampf(lift,-.57,.57)
	var tide:Vector3=options.get("current",Vector3.ZERO)
	var offset:Vector3=(up*(lift+.012*wave*drift)+depth*((.021 if hose else -.031)+.021*sin(clock*1.244)*drift)+tide.slide(axis))*strength
	var twist:Vector3=depth*((.022*cos(clock*1.41)*drift+.013)*strength)
	if options.get("straight",false):
		offset=Vector3.ZERO
		twist=Vector3.ZERO
	var distance:=span-TERMINAL*2.
	var l:=a+axis*TERMINAL
	var r:=b-axis*TERMINAL
	_broken=0.
	var spring:=0.
	if _state=="cut":
		_broken=smoothstep(.0,.212,_phase)
		spring=sin(_phase*19.)*exp(-4.9*_phase)*(1.-smoothstep(.71,1.,_phase))
	elif _state in ["severed","broken"]:
		_broken=1.
	elif _state=="repair":
		_broken=1.-smoothstep(.0,.954,_phase)
	if options.has("release"):
		_broken=clampf(options.release,.0,1.)
		spring=0.
	if _line:_line.extra_cull_margin=maxf(1.1,maxf(a.length(),b.length())+offset.length()+.29)
	# Curvature is integrated after the split. Recoil preserves every segment length.
	for i in SIDES:
		var start:=i*(BENDS+1)
		var sign_x:=1. if i==0 else -1.
		var origin:=l if i==0 else r
		var old:=origin
		_points[start]=origin
		var curl:=.458 if i==0 else -.341
		var swing:=1.22 if i==0 else 1.38
		if not hose:
			curl*=.81
			swing*=.897
		var elastic:=_broken*(1.+.294*spring)
		var flutter:=drift*.086*sin(clock*2.35+i*3.018+.12*wave)
		for j in range(1,BENDS+1):
			var f:=float(j)/BENDS
			var arc:=.5-.5*cos(PI*f)
			var unbroken:=origin+axis*(distance*.5*f*sign_x)+arc*(offset+twist*sin(PI*f)*sign_x)
			var segment:=unbroken-old
			old=unbroken
			if _broken>.00001:
				var k:=f-.5/BENDS
				segment=segment.rotated(depth,sign_x*(curl+flutter+.19*spring)*pow(k,1.65)*elastic)
				segment=segment.rotated(up,sign_x*(swing+flutter*.61)*pow(k,3.15)*elastic)
			_points[start+j]=_points[start+j-1]+segment
		for j in range(BENDS+1):
			var k:=start+j
			var tangent:=axis
			if j>0 and j<BENDS:tangent=_points[k-1].direction_to(_points[k+1])*sign_x
			if j==BENDS:
				var toward:=_points[k-1].direction_to(_points[k])*sign_x
				var flat:=axis-(twist*TAU/distance)
				tangent=flat.normalized().lerp(toward,_broken).normalized()
			# Shortest-arc transport keeps the moulded ID facing the same way.
			var roll:=Basis(Quaternion(axis,tangent))
			var frame:=Basis(tangent,roll*up,roll*depth).orthonormalized()
			_frames[k]=frame
			var key:=_keys[k]
			_bone(key,frame,_points[k]-_at[key])
		# Stripped conductors and strands retract inside the corresponding jacket.
		var amount:=1.-smoothstep(.08,.64,_broken)
		var target:=_points[start+BENDS]
		var rot:=_frames[start+BENDS]
		var reach:=(.021 if hose else .059)
		var chord:=target-_points[start+BENDS-2]
		var along:Vector3=(rot.x*sign_x).slerp(chord.normalized(),minf(1.,reach/chord.length()))
		var slide:=rot.transposed()*along
		var bend:=Basis(Quaternion(R*sign_x,slide))
		_bone("Fray"+str(i),Basis.IDENTITY.slerp(bend,amount),-slide*reach*amount)
		if not hose:
			# Insulated cores spread after leaving the restraint of the jacket.
			for j in 6:
				var angle:=TAU*(j+.24)/5.
				var radial:=U*sin(angle)-B*cos(angle)
				var deflect:=.191+.133*sin(j*2.073+.4*i)+.019*sin(clock*3.12+j)*drift
				if j==5:deflect=.11
				var spin:=Basis((R*sign_x).cross(radial),deflect*smoothstep(.47,1.,_broken)*(1.+spring*.57))
				_bone("Conductor%d_%d"%[i,j],spin)



