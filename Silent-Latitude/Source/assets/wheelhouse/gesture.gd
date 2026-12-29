extends "res://assets/machines/performance.gd"
## Reversible staging on Kestrel. Rig guides are evaluated in boat-local space.
const VISOR=preload("res://assets/wheelhouse/divers.gdshader")
const Cue=preload("res://assets/wheelhouse/cues.gd")
const AHEAD:=Vector3.FORWARD
const ADA:=[
	[.0,.0,.367,-1.529,.128,0],
	[1.416,2.382,.353,-1.527,.183,0],
	[2.596,3.639,.175,-1.383,-.233,1],
	[3.753,4.878,-.207,-1.187,-.891,0],
	[4.878,5.924,-.51,-1.134,-.778,0],
	[6.024,6.911,-.551,-1.231,-.427,0],
	[8.724,9.686,-.524,-1.122,-1.194,1],
	[9.839,10.66,-.521,-1.157,-.935,0],
	[11.318,12.092,-.51,-1.106,-1.257,1],
	[13.769,14.764,-.576,-1.102,-1.428,0],
	[15.796,16.927,-.694,-1.152,-.829,0],
	[19.313,20.495,-.724,-1.238,-.292,0],
	[21.955,23.134,-.771,-1.159,-.643,1]]
const SONG:=[
	[.0,.0,.007,1.823,3.098,0],
	[1.182,1.967,.063,1.753,1.869,1],
	[1.967,2.754,.008,1.569,.028,0],
	[2.754,5.348,.297,-.84,.124,1],
	[5.348,6.424,.401,-1.157,.752,1],
	[6.694,7.41,.422,-1.219,.782,0],
	[8.056,8.926,.431,-1.182,.458,1],
	[9.032,9.949,.483,-1.147,1.177,0],
	[11.426,12.359,.497,-1.069,1.352,1],
	[14.153,15.185,.538,-1.169,.753,1],
	[15.185,16.635,.52,-1.48,.173,0],
	[18.777,19.691,.621,-1.511,-.097,1],
	[20.159,21.169,.645,-1.534,.011,0],
	[22.263,23.489,.559,-1.505,.022,0]]

var captain:=false
var at_time:=.0
var target:=Vector3.ZERO
var torso:=Transform3D.IDENTITY
var ignition:=Transform3D.IDENTITY
var anchors:=[Vector3.ZERO,Vector3.ZERO]
var held:=Vector2.ZERO
var arm_shortfall:=Vector2.ZERO
var travel_phase:=.0
var stride:=.0
var _side:=0
var _sign:=0.
var _wrist:=Transform3D.IDENTITY
var _pole:=Vector3.ZERO
var _grip:=.0
var _point:=.0
var _three:=.0
var _rigid:=.0
var _handling:=.0
var _pinch:=.0
var _shut:=.0
var _gap:=.0
var _radius:=.0

func dress(role:String)->void:
	captain=role=="ada"
	setup(role)
	_metal.shader=VISOR
	_metal.set_shader_parameter("brine",SALT)
	_metal.set_shader_parameter("stencils",SIGNS)
	_metal.set_shader_parameter("cast_labels",LABELS if captain else SUIT)

func prepare(t:float,item:Transform3D)->void:
	at_time=t
	ignition=item
	pose("idle",0.,0.,t,{"belt_open":1.})
	_metal.set_shader_parameter("power",Vector4(.039,.0,.0,.0))
	_metal.set_shader_parameter("bench_power",Cue.wake(t))
	if is_inside_tree():_metal.set_shader_parameter("bridge",(get_parent() as Node3D).global_transform.affine_inverse() if get_parent() is Node3D else Transform3D.IDENTITY)
	_body(t)
	torso=transform*joint_frame("Chest")

func respond(other:Vector3)->void:
	target=other
	_focus(at_time)
	held=Vector2.ZERO
	for i in 2:
		_start_arm(i,at_time)
		if captain:_command(i,at_time)
		else:_relief(i,at_time)
		_finish_arm()
	_last_grip=Vector2(-1.,-1.)

func _pass(a:Transform3D,b:Transform3D,u:float)->Transform3D:
	return a.interpolate_with(b,u*.64+.36*smoothstep(.0,1.,u))

func world(key:String)->Transform3D:
	return transform*joint_frame(key)

static func _station(item:Array)->Transform3D:
	return Transform3D(Basis(Vector3.UP,item[4]),Vector3(item[2],Cue.DECK,item[3]))

func _stance(t:float)->Array:
	var stances:=ADA if captain else SONG
	stride=.0
	travel_phase=.0
	var current:=_station(stances[0])
	var soles:=[current,current]
	var weight:=.0
	var rise:=.0
	var offset:=.0
	for j in range(1,stances.size()):
		var step:Array=stances[j]
		var t0:float=step[0]
		if t<=t0:break
		var t1:float=step[1]
		var next:=_station(step)
		var last:=_station(stances[j-1])
		if t>=t1:
			current=next
			soles=[next,next]
			continue
		var u:=(t-t0)/(t1-t0)
		if not captain and j==3:
			var count:=7
			var q:=u*count
			var beat:=floori(q)
			var phase:=q-beat
			current=_pass(last,next,u)
			stride=Cue.beat(t,step[0],step[0]+.419,step[1]-.412,step[1])
			travel_phase=q*PI
			for i in 2:
				var swing:=i==(beat%2)
				var start:=_pass(last,next,maxf(.0,(beat-1.)/count))
				var dest:=_pass(last,next,minf(1.,(beat+1.)/count))
				var planted:=_pass(last,next,float(beat)/count)
				var v:=smoothstep(.01,.98,phase)
				if swing:
					planted=start.interpolate_with(dest,v)
					planted.origin+=U*.102*sin(v*PI)
					planted.basis*=Basis(R,.317*sin(v*TAU))
				soles[i]=planted
			weight=.029*sin(travel_phase)
			offset=.047*(sin(phase*PI)-.64)
			break
		current=current.interpolate_with(next,smoothstep(.0,1.,u))
		for i in 2:
			var lead:bool=step[5]==i
			var v:=clampf((u-(.035 if lead else .499))/.457,.0,1.)
			var sole:=last.interpolate_with(next,smoothstep(.0,1.,v))
			var lift:=sin(v*PI)
			sole.origin+=U*lift*(.031+.022*last.origin.distance_to(next.origin))
			sole.basis=sole.basis*_rot(sin(v*TAU)*.085)
			soles[i]=sole
			weight+=lift*(1.-i*2)*.026
			rise+=lift*.012
		offset-=.016*pow(sin(u*TAU),2.)
		break
	transform=current
	var inv:=current.affine_inverse()
	for i in 2:
		var s:=float(i*2-1)
		var local:=Transform3D(_rot(0.,-.125*s),Vector3(s*(.147-.029*stride),.104,.013+s*(.038 if captain else -.034)))
		var foot:Transform3D=inv*soles[i]*local
		soles[i]=foot
		anchors[i]=current*foot.origin
	return [soles,weight,offset+rise]


func _body(t:float)->void:
	var gait:=_stance(t)
	var feet:Array=gait[0]
	var sec:=.0 if captain else 1.472
	var breath:=sin(t*2.092+sec)+.261*sin(t*3.541+sec)
	var x:float=gait[1]+sin(t*1.923+sec)*.0081+.012*sin(1.124*t+.264)
	var y:float=gait[2]+breath*.0045-.029
	var z:=sin(t*1.478+sec)*.008
	var chest:=Vector3.ZERO
	if captain:
		chest=Cue.v(t,[
			.0,Vector3(-.28,.191,.097),.977,Vector3(-.289,.15,.027),
			1.986,Vector3(-.274,.039,.048),2.87,Vector3(-.077,-.158,-.056),
			3.716,Vector3(-.057,-.51,.041),4.605,Vector3(-.098,-.461,.081),
			5.594,Vector3(-.279,-.141,-.087),6.517,Vector3(-.441,.179,.016),
			7.715,Vector3(-.512,.213,.062),8.449,Vector3(-.105,.24,.041),
			9.416,Vector3(-.029,-.249,.011),10.442,Vector3(-.43,.36,.127),
			10.951,Vector3(-.374,.381,.021),11.994,Vector3(-.146,.367,.024),
			12.782,Vector3(-.153,.391,.034),13.47,Vector3(-.103,.35,.044),
			14.621,Vector3(.019,.061,.056),15.765,Vector3(-.159,.027,-.039),
			17.626,Vector3(-.187,-.125,-.053),18.75,Vector3(-.071,-.199,.014),
			20.84,Vector3(-.124,.097,.044),22.191,Vector3(-.078,-.237,.042),
			23.514,Vector3(-.109,.147,-.024)])
		x+=Cue.f(t,[.0,-.075,2.21,.048,3.51,.018,5.017,-.03,6.617,-.051,7.778,.0,8.962,.02,10.614,-.082,11.441,-.051,13.16,-.072,14.71,.023,18.054,.077,20.534,-.016])
		var charting:=Cue.beat(t,5.243,6.397,7.869,8.445)
		var collect:=Cue.beat(t,9.679,10.513,11.104,11.903)
		y-=.074*collect+.059*charting+.042*(1.-Cue.ease(t,2.552,3.524))
		z-=.043*collect+.072*charting+.064*Cue.beat(t,11.628,12.308,13.651,14.558)
	else:
		chest=Cue.v(t,[
			.0,Vector3(-.245,.111,-.058),.82,Vector3(-.189,.088,-.021),
			1.654,Vector3(-.076,-.433,.069),2.531,Vector3(-.151,-.34,-.027),
			3.,Vector3(-.147,.042,-.034),4.892,Vector3(-.108,.11,.018),
			5.642,Vector3(-.122,.316,.066),6.933,Vector3(-.34,.178,.081),
			7.931,Vector3(-.316,.026,.083),8.813,Vector3(-.101,-.194,-.056),
			9.835,Vector3(-.023,.216,-.072),11.681,Vector3(-.141,.074,.058),
			12.581,Vector3(-.112,-.366,-.042),13.457,Vector3(-.093,-.413,.057),
			14.362,Vector3(-.017,-.046,.0),15.311,Vector3(-.182,.055,-.081),
			16.751,Vector3(-.43,.231,.116),17.756,Vector3(-.498,.212,.116),
			18.476,Vector3(-.438,.188,.078),19.701,Vector3(-.219,.069,.071),
			20.606,Vector3(-.272,-.046,-.032),21.716,Vector3(-.361,-.025,-.089),
			22.344,Vector3(-.318,.036,-.038),23.809,Vector3(-.235,-.058,.033)])
		chest+=stride*Vector3(.013*cos(travel_phase*2.),.151*cos(travel_phase),.037*sin(travel_phase))
		y-=.062*Cue.beat(t,15.504,16.972,18.513,19.529)+.031*Cue.beat(t,20.394,21.631,22.546,23.59)
		x+=Cue.f(t,[.0,-.029,1.753,.021,2.496,.0,5.642,.0,6.905,-.07,8.422,-.024,9.751,.0,12.817,.073,13.911,.062,15.737,.0,16.947,-.071,18.576,-.042,19.78,-.011,20.847,.049,21.792,.033,22.519,.018,23.971,.0])
		z-=.049*Cue.beat(t,12.141,12.967,13.84,14.471)+.044*Cue.beat(t,16.138,16.831,18.357,19.417)
	chest+=Vector3(breath*.01,sin(t*2.834+sec)*.012,sin(t*3.08+sec)*.006)
	var pelvis:=Basis.from_euler(chest*Vector3(.36,.366,.31))
	var delta:=Vector3(x,y,z)
	for i in 2:
		var limb:Dictionary=_legs[i]
		var foot:Transform3D=feet[i]
		var root_joint:Vector3=_at.Hips+pelvis*(limb.a-_at.Hips)
		var diff:Vector3=root_joint+delta-foot.origin
		var reach:float=limb.upper+limb.lower-.001
		var lim:=sqrt(maxf(.0,reach*reach-diff.x*diff.x-diff.z*diff.z))
		delta.y=minf(delta.y,lim+foot.origin.y-root_joint.y)
	_bone("Hips",pelvis,delta)
	_bone("Chest",pelvis.transposed()*Basis.from_euler(chest))
	for i in 2:
		var foot:Transform3D=feet[i]
		_ik(i,pelvis,_at.Hips,delta,foot.origin,foot.basis,foot.basis*AHEAD+R*((i*2-1)*.12))

func _eyes(pt:Vector3)->Vector3:
	var u:=torso.basis.transposed()*(pt-world("Head").origin-U*.112).normalized()
	var yaw:=atan2(-u.x,maxf(-u.z,.197))
	var turn:=clampf(.858*yaw,-1.013,1.013)
	var lift:=clampf(.797*asin(clampf(u.y,-1.,1.)),-.564,.516)
	return Vector3(lift,turn,.0)

func _attention(t:float,points:Array)->Vector3:
	var j:=Cue.between(t,points)
	var q:=_eyes(points[j+1])
	if j+2>=points.size():return q
	return q.lerp(_eyes(points[j+3]),smoothstep(points[j],points[j+2],t))

func _focus(t:float)->void:
	var chart:=Cue.chart(t)
	var lee:=Vector3(.761,2.714,-18.)
	var lock:=Cue.IGNITION
	var key:=ignition.origin
	var look:=Vector3.ZERO
	if captain:
		look=_attention(t,[.0,chart,1.186,chart,1.757,lee,2.254,lee,2.992,chart,
			3.268,chart,3.949,target,5.162,target,5.928,chart,7.746,chart,
			8.321,lee,8.939,lee,9.425,target,9.774,target,10.247,Cue.CLIP,11.319,key,
			11.901,target,12.395,target,12.816,key,13.671,key,14.189,target,
			15.527,target,16.213,lock,17.841,lock,18.639,target,19.298,lee,
			21.246,lee,21.703,target,22.169,target,22.71,lee,24.,lee])
		look.x-=.104*Cue.beat(t,14.487,14.728,14.762,15.118)
		look.z+=.049*Cue.beat(t,8.903,9.238,9.742,10.249)+.083*Cue.beat(t,12.457,13.127,14.41,15.657)
	else:
		look=_attention(t,[.0,Vector3(.0,2.661,2.49),.48,Cue.SWITCH,1.053,Cue.SWITCH,
			1.691,target,4.997,target,5.384,chart,7.981,chart,8.55,lee,9.074,lee,
			9.582,target,10.521,target,11.318,key,12.03,target,12.813,key,14.207,key,
			14.717,target,15.162,target,15.747,lock,18.324,lock,
			18.893,Cue.BANK+U*.211,19.431,lee,19.875,lee,20.46,Cue.THRUST,
			20.836,Cue.THRUST,21.238,lee,22.652,lee,
			23.074,Vector3(.573,2.244,-2.284),23.693,lee])
		look.x-=.172*Cue.beat(t,9.648,9.883,9.937,10.202)+.143*Cue.beat(t,14.701,14.887,14.92,15.19)
		look.z-=.072*Cue.beat(t,13.043,13.726,14.17,14.65)
	var offset:=.379 if captain else 2.417
	look+=Vector3(.009*sin(t*4.738+offset),.0156*sin(t*3.25+offset),.021*sin(t*2.632+offset))
	_bone("Head",Basis.from_euler(look))
	
# Finger direction and palm normal are specified in stage space.
func _palm(d:Vector3,n:Vector3)->Basis:
	d=d.normalized()
	var x:=(-_sign*n).slide(d).normalized()
	return Basis(x,-d,x.cross(-d))

func _start_arm(i:int,t:float)->void:
	_side=i
	_sign=float(i*2-1)
	var phase:=.4+(3.462 if captain else 6.924)+i*2.918
	var breath:=sin(t*2.282+phase)
	var sway:=sin(t*1.921+phase)*.021+.004*sin(t*3.431+phase)
	var elbow:=Vector3(_sign*.534,-.627,.884)
	var root:=world("Arm%d"%i).origin
	var delta:=Vector3(_sign*(.086+sway),-.499+breath*.024,-.141+sway)
	delta.z+=_sign*.171*cos(travel_phase)*stride
	delta.y+=.082*stride
	if captain:
		delta.z-=.067*Cue.beat(t,4.442,5.569,16.317,18.721)
	_pole=torso.basis*elbow
	_wrist=Transform3D(torso.basis*_rot(.142+breath*.067,.064*_sign,-.011*_sign),root+torso.basis*delta)
	if captain and _side==0:_wrist.origin.z+=.146*Cue.beat(t,2.683,3.725,5.226,5.936)
	_grip=.297+.061*breath
	_rigid=.0
	_pinching_reset()
	_point=.0
	_three=.0

func _reach(w:float,goal:Transform3D,pole:Vector3,g:float,index:=.0,three:=.0,arc:=Vector3.ZERO,turn:=0)->void:
	if w<=0.:return
	if turn:
		# Authored direction for turns through a half rotation. A shortest-arc
		# slerp can otherwise change side as an adjacent body pose changes.
		var q:=(_wrist.basis.transposed()*goal.basis).get_rotation_quaternion()
		if q.y*float(turn)<.0:q=-q
		var rot:=Basis(Quaternion.IDENTITY.slerpni(q,w))
		_wrist=Transform3D(_wrist.basis*rot,_wrist.origin.lerp(goal.origin,w))
	else:
		_wrist=_wrist.interpolate_with(goal,w)
	_wrist.origin+=arc*sin(w*PI)
	_pole=_pole.lerp(torso.basis*pole,w)
	_grip=lerpf(_grip,g,w)
	_point=lerpf(_point,index,w)
	_three=lerpf(_three,three,w)

func _shape(weight:float,p:Vector3,d:Vector3,n:Vector3,g:float,index:=.0,three:=.0,arc:=Vector3.ZERO,pole:=Vector3.ZERO,turn:=0)->void:
	if weight<=0.:return
	if pole==Vector3.ZERO:pole=Vector3(_sign*.693,-1.,.306)
	_reach(weight,Transform3D(_palm(d,n),p),pole,g,index,three,arc,turn)


func _pinching_reset()->void:
	_handling=.0
	_pinch=.0
	_shut=.0
	_gap=.0
	_radius=.0

func _elbow_turn()->float:
	if not captain and _side==0:
		return deg_to_rad(Cue.f(at_time,[12.344,.0,12.667,18.,13.389,16.,14.215,15.,14.888,-9.,15.432,-11.,17.745,-13.,18.168,-24.,18.698,-24.,19.211,.0]))
	return .0
func _finish_arm()->void:
	var i:=_side
	var inv:=transform.affine_inverse()
	var arm_dir:=world("Arm%d"%i).origin.direction_to(_wrist.origin)
	var ref:=_pole.slide(arm_dir).normalized()
	var desired:=_wrist.basis.y.slide(arm_dir)
	var adjusted:=_pole
	var amount:=_rigid
	if amount>.0001 and desired.length_squared()>.0001:
		var offset:=ref.signed_angle_to(desired.normalized(),arm_dir)
		var fade:=smoothstep(.012,.268,desired.length())*(1.-smoothstep(2.662,PI,absf(offset)))
		var blend:=1.-.734*Cue.beat(at_time,11.804,12.974,14.082,14.983)*_pinch
		if not captain and i==0:blend*=1.-.781*Cue.beat(at_time,14.439,14.92,15.148,15.645)
		var shift:=clampf(offset*.767*blend,-1.078,1.078)
		adjusted=ref.rotated(arm_dir,shift*fade*amount)
	adjusted=adjusted.rotated(arm_dir,_elbow_turn())
	_guided_hand(i,inv*_wrist.origin,inv.basis*_wrist.basis,inv.basis*adjusted)
	var key:=str(i)
	var arm:=joint_frame("Arm"+key)
	var elbow:=joint_frame("Forearm"+key)
	var hand:=joint_frame("Hand"+key)
	var axis:=elbow.origin.direction_to(hand.origin)
	var flexion:=axis.angle_to(-hand.basis.y)
	if flexion>1.029:
		var bend:=(flexion-1.029)/flexion*(1.-_rigid)
		hand.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(-hand.basis.y,axis),bend))*hand.basis
	var spin:=(hand.basis*elbow.basis.transposed()).get_rotation_quaternion()
	var turn:=wrapf(2.*atan2(Vector3(spin.x,spin.y,spin.z).dot(axis),spin.w),-PI,PI)
	var ratio:=1.-smoothstep(2.17,3.116,absf(turn))
	var wind:=clampf(turn*.58,-1.24,1.24)*ratio
	var fore:=Basis(axis,wind)*elbow.basis
	# Axial rotation belongs in the forearm. The wrist should hinge on the
	# knuckle line without a discontinuous half-turn across the thumb.
	var tangent:=elbow.basis.transposed()*axis
	var following:=Basis(Quaternion(hand.basis*tangent,axis))*hand.basis
	var free:=Cue.beat(at_time,11.711,12.333,15.437,16.31) if not captain and i==0 else .0
	fore=fore.slerp(following,free)
	_bone("Forearm"+key,arm.basis.transposed()*fore)
	_bone("Hand"+key,fore.transposed()*hand.basis)
	arm_shortfall[i]=world("Hand%d"%i).origin.distance_to(_wrist.origin)
	held[i]=_rigid
	_digits(i,_grip)
	if _handling>.001:_wrap(i)
	if _point>.001:
		var g:=clampf(_grip*.953,.0,1.)
		_bone("Digit"+key+"0",_rot(lerpf(-.0435,.0,_point),.0,-_sign*lerpf(.11+1.123*g,.0,_point)))
		_bone("Curl"+key+"0",_rot(.0,.0,-_sign*lerpf(.151+1.417*g,.0,_point)))
	if _pinch>.0001:
		_precision(i,_gap,_shut,_pinch)

func _wrap(id:int)->void:
	var thick:=clampf((_radius-.019)/.013,.0,1.)
	var near:=Vector4(.804,.932,.864,.768).lerp(Vector4(.755,.852,.783,.677),thick)
	var far:=Vector4(.877,.995,.889,.55).lerp(Vector4(.687,.741,.664,.407),thick)
	for j in 4:
		var normal:=clampf(.139*(.953+.039*j),.0,1.)
		var digit:=str(id)+str(j)
		_bone("Digit"+digit,_rot(.029*(j-1.5),.0,-_sign*lerpf(.11+1.123*normal,near[j],_handling)))
		_bone("Curl"+digit,_rot(.0,.0,-_sign*lerpf(.151+1.417*normal,far[j],_handling)))
	var init:=Vector3(-.081,.388*_sign,-1.161*_sign)
	var thumb:=Vector3(-.096+.046*thick,.487*_sign,-(.872+.155*thick)*_sign)
	var blend:=smoothstep(.0,.317,_handling)
	var rest:=_rot(-.224,_sign*.069,-.026*_sign)
	_bone("Thumb"+str(id),rest.slerp(Basis.from_euler(init.lerp(thumb,_handling)),blend))

func _power_grip(part:Transform3D,site:Vector3,normal:Vector3,span:float,grip:float,diameter:float,pole:Vector3,arc:=Vector3.ZERO,flip:=false)->void:
	if span<.0001:return
	var axis:=part.basis.z*(-1. if flip else 1.)
	var up:=normal.slide(axis).normalized()
	var b:=Basis(up.cross(axis),up,axis)
	var local:=Vector3(-_sign*(.03+diameter*.5),-.071,-.004)
	_reach(span,Transform3D(b,part*site-b*local),pole,.139+.519*grip,.0,.0,arc)
	_rigid=span
	_handling=grip
	_radius=diameter*.5

func _rim(w:float,close:float,degrees:float,tilt:float,arc:Vector3)->void:
	var hub:=Cue.wheels(at_time)
	var a:=deg_to_rad(degrees)
	var ray:=Vector3(cos(a),sin(a),.0)
	var axis:=hub.basis*Vector3(-ray.y,ray.x,.0)
	var up:=hub.basis.z.rotated(axis,deg_to_rad(tilt))
	var ref:=Transform3D(Basis(up.cross(axis),up,axis),hub*(ray*.21+B*.0025))
	_power_grip(ref,Vector3.ZERO,up,w,close,.039,Vector3(_sign*.764,-.821,.672),arc,axis.y>.0)
	var lift:=Cue.beat(at_time,2.331,2.488,2.59,2.899) if captain else Cue.beat(at_time,19.248,19.509,19.597,19.739)
	_wrist.origin+=hub.basis*ray*lift*.048

func _fob(t:float,approach:float,pinch:float,open:float)->void:
	if approach<.0001:return
	var item:=Cue.key(minf(t,14.012)) if captain else (Cue.key(12.945) if t<12.945 else ignition)
	var contact:=item*(Cue.HANDLE if captain else Cue.PIN)
	var face:=item.basis.y
	var side:=Vector3.LEFT.slide(face).normalized().rotated(face,_grip_rotation(t))
	if not captain:
		var pin:=_on_pin(t)
		side=item.basis.x*cos(pin)+item.basis.z*sin(pin)
	var b:=Basis(side,face,side.cross(face))
	var site:=Vector3(-_sign*.069,-.083,-.039)
	var pose0:=Transform3D(b,contact-b*site)
	var pole:=Vector3(_sign*.664,-1.,.397)
	var arc:=Vector3(-.036,.078,.113) if captain else Vector3(.015,.059,.128)
	_reach(approach,pose0,pole,.157+.411*pinch,.0,.0,arc,1 if captain and t>13.7 else 0)
	var share:=Cue.beat(t,11.716,12.966,14.041,14.986)
	_pole=_pole.lerp(Vector3(-_sign*.411,-1.02,.647),share)
	_rigid=approach
	_gap=Cue.TAG_SIZE if captain else Cue.PIN_SIZE
	_pinch=open
	_shut=pinch

func _on_pin(t:float)->float:
	return deg_to_rad(Cue.f(t,[12.333,69.,13.348,49.,13.749,48.,14.472,19.,15.635,67.,16.131,64.,17.075,29.,18.532,24.]))

func _grip_rotation(t:float)->float:
	if captain:
		return deg_to_rad(Cue.f(t,[10.576,-68.,11.318,-92.,11.906,-69.,12.567,-42.,13.989,-38.,14.683,-73.]))
	return deg_to_rad(Cue.f(t,[12.517,64.,12.967,42.,13.949,39.,14.651,77.,15.486,86.,16.429,116.,17.766,107.,18.669,103.,19.481,84.]))

func _point_at(w:float,site:Vector3,aim:Vector3,n:Vector3,pole:Vector3,arc:Vector3,press:=true)->void:
	if w<=.0001:return
	var b:=_palm(aim,n)
	var tip:=Vector3(.0,-.157,-.039)
	var dst:=site-b*tip
	if not press:
		var source:=world("Arm%d"%_side).origin
		dst=source+(dst-source).limit_length(.564)
	_reach(w,Transform3D(b,dst),pole,.766,1.,.0,arc)
	_rigid=w if press else .68*w

func _command(i:int,t:float)->void:
	var joint:=world("Arm%d"%i).origin
	var ripple:=Vector3(sin(t*4.57),cos(t*2.113),cos(t*4.78))*.009
	if i==0:
		var hover:=1.-Cue.ease(t,2.255,3.577)
		_shape(hover,Vector3(-.174,2.342,-1.562)+ripple,Vector3(-.21,-.354,-1.),Vector3(.13,-.875,.264),.233,.741,.0,Vector3(-.134,.029,.179))
		var rest:=Cue.beat(t,5.111,6.056,8.424,9.606)
		_shape(rest,Vector3(-.829,2.301,-1.511)+ripple*.22,Vector3(-.061,-.041,-1.),Vector3(.141,-.919,-.051),.168,.0,.0,Vector3(-.058,.123,.071))
		var rail:=Cue.ease(t,19.258,20.469)
		_shape(rail,Vector3(-.853,2.321,-1.514)+ripple*.307,Vector3(-.137,-.138,-1.),Vector3(.05,-.967,.064),.197,.0,.0,Vector3(-.109,.066,-.051))
		return
	_rim(1.-Cue.ease(t,2.41,3.196),1.-Cue.ease(t,2.278,2.686),52.,19.,Vector3(.013,.237,.089))
	var welcome:=Cue.beat(t,3.412,4.352,4.445,5.246)
	_shape(welcome,joint+torso.basis*Vector3(.086,-.212,-.28),torso.basis*Vector3(-.061,.081,-1.),Vector3(.089,1.,-.166),.231,.0,.0,Vector3(-.068,.067,-.077))
	var point:=Cue.beat(t,5.218,6.284,7.806,8.344)
	var spot:=Cue.chart(t)+U*(.0035+.027*Cue.beat(t,5.768,6.085,6.112,6.287))
	_point_at(point,spot,Vector3(.135,-.774,-.629),Vector3(-.744,-.415,.527),Vector3(.564,-.827,.512),Vector3(.023,.093,.051))
	var where:=Cue.beat(t,7.684,8.256,8.674,9.466)
	_point_at(where,Vector3(-.097,2.713,-1.992),Vector3(.374,.165,-1.),Vector3(-.844,-.161,-.052),Vector3(.78,-.193,.712),Vector3(.129,-.045,.072),false)
	_fob(t,Cue.beat(t,9.761,10.537,13.957,14.787),Cue.beat(t,10.406,10.684,13.667,13.971),Cue.beat(t,10.063,10.436,14.182,14.689))
	var ease:=Cue.beat(t,14.639,15.071,15.538,16.481)
	_shape(ease,joint+torso.basis*Vector3(.038,-.279,-.307),torso.basis*Vector3(-.161,.097,-1.),Vector3(-.118,.961,.271),.198,.0,.0,Vector3(.067,.051,-.019))
	var radio:=Cue.beat(t,17.806,18.807,20.818,22.219)
	var q:=torso*Vector3(.061,.247,-.334)+ripple
	_shape(radio,q,torso.basis*Vector3(-.912,.262,.077),torso.basis*B,.355,.0,.0,Vector3(.033,.08,-.086))

func _relief(i:int,t:float)->void:
	var joint:=world("Arm%d"%i).origin
	var ripple:=Vector3(sin(t*3.161),sin(t*4.73),cos(t*3.891))*.009
	if i==0:
		var joystick:=Transform3D(Basis(R,AHEAD,U),Vector3(.276,2.327,2.206))
		_power_grip(joystick,Vector3.ZERO,AHEAD,1.-Cue.ease(t,.943,1.589),1.-Cue.ease(t,.795,1.043),.041,Vector3(-.646,-.792,.389),Vector3(-.037,.058,-.106),true)
		var lean:=Cue.beat(t,5.477,6.496,8.517,9.714)
		var under:=joint+torso.basis*Vector3(-.092,-.221,-.343)+ripple
		_shape(lean,under,torso.basis*Vector3(-.437,-.182,-.809),Vector3(.218,-.987,-.128),.289,.271,.0,Vector3(.0,.079,.044))
		_fob(t,Cue.beat(t,11.942,12.945,18.661,19.481),Cue.beat(t,12.841,13.169,18.454,18.693),Cue.beat(t,12.34,12.743,18.851,19.293))
		_rim(Cue.ease(t,18.877,19.736),Cue.ease(t,19.578,19.913),125.,24.,Vector3(.028,.192,.128))
		return
	var stop:=1.-Cue.ease(t,1.068,1.958)
	var hover:=1.-Cue.ease(t,.218,.742)
	var spot:=Cue.SWITCH+Vector3(-.106*hover,.064*hover,-.0153-.031*hover+Cue.shuttle(t))
	_point_at(stop,spot,Vector3(.136,-.146,1.),Vector3(.805,-.414,.0),Vector3(.824,-.643,.568),Vector3(-.091,.069,-.115))
	var secure:=Cue.beat(t,5.944,6.879,9.61,10.846)
	var check:=Cue.beat(t,14.551,15.732,18.924,20.011)
	var chest:=torso*Vector3(.162,.191,-.339)+ripple
	_shape(secure,chest,torso.basis*Vector3(-.793,.103,-.171),torso.basis*B,.419,.0,.0,Vector3(.062,.057,-.116))
	var standby:=Cue.v(t,[14.566,Vector3(.813,2.177,-1.286),15.926,Vector3(.876,2.322,-1.641),18.43,Vector3(.902,2.39,-1.679),19.459,Vector3(.933,2.405,-1.68)])
	_shape(check,standby+ripple,Vector3(-.042,-.436,-1.),Vector3(-.211,-.673,.164),.373,.0,.0,Vector3(.059,.09,.066))
	var engage:=Cue.ease(t,19.336,20.364)
	var rod:=Cue.levers(t)
	var q:=Transform3D(rod.basis*Basis(U,B,R),rod*Vector3(.0,.171,.0))
	_power_grip(q,Vector3.ZERO,rod.basis*Vector3(.0,.332,.945),engage,Cue.ease(t,20.171,20.527),.061,Vector3(.692,-.666,.829),Vector3(.059,.261,.077))
