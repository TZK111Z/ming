extends "res://assets/machines/cast.gd"
## Cabin performance rig. Cast-compatible local -Z forward. The caller owns
## time, only the visible actor is articulated. Optional props stay external.
const DIVERS:={"song":1.42}
const SUIT=preload("res://assets/machines/song_ids.png")
const BEAT_SECONDS:={"ladder":1.48,"lean":4.12,"sit_down":2.53,"stand_up":2.42,
	"desk":3.2,"press":1.48,"brace":2.66,"hold":1.0,"talk":3.47,"walk_mark":4.33,
	"pick":2.51,"inspect_item":3.74,"put":2.31,"handoff":3.69,"carry_pair":1.81,
	"steady":2.85,"check_watch":2.52}
const CHAIR_Y:=.46
const TABLE_Y:=.76
const TABLE_EDGE:=-.51
const WALL_Z:=.414
const RUNG_SEP:=.294
const CABIN_SEP:=4./14.
const RUNG_FIRST:=Vector3(0.,-.088,.31)
const CLIMB_DEPTH:=.483
const RUNG_SEAT:=.027
const SWITCH:=Vector3(.187,1.327,-.526)
const BUTTON_TRAVEL:=.008
const PICK_TIME:=.458
const PUT_TIME:=.617
const KEY_CONTACT:=Vector3(.0,.06988,.0173)
const TAPE_CONTACT:=Vector3(.039,.00685,.019)
const TAPE_CENTER:=Vector3(.0,.00695,.0)
const KEY_HEIGHT:=.01612
const HAND_CLEAR:=.038
var _motion:=Transform3D.IDENTITY
var _prop:=Transform3D.IDENTITY
var _prop_side:=1
var _grasp:=false
var _detailed:=[false,false]
var _pressure:=.0
var _touch:=Vector3.ZERO
var _rest_point:=Vector3.ZERO
var _prop_kind:="cassette"
var _prop_lock:=.0
var _partner_offset:=Transform3D.IDENTITY

func equipment_types()->Dictionary:
	var options:=ROLES.duplicate()
	options.merge(DIVERS)
	return options

func setup(character:String="song")->void:
	_detailed=[false,false]
	_motion=Transform3D.IDENTITY
	super.setup(character)
	if not _skeleton:return
	if kind=="song":_metal.set_shader_parameter("cast_labels",SUIT)
	for mesh:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin=2.37

func clip_duration(action:String)->float:
	return BEAT_SECONDS.get(action,CLIP_SECONDS.get(action,1.0))

func _pose_attachment(options:Dictionary)->void:
	_skeleton.set_bone_pose(0,_skeleton.get_bone_rest(0))
	_pressure=.0
	_touch=Vector3.ZERO
	_rest_point=Vector3.ZERO
	_grasp=false
	_prop_lock=.0
	_prop_kind=options.get("prop","cassette")
	_prop=Transform3D.IDENTITY
	_motion=Transform3D.IDENTITY
	if _detailed[0] or _detailed[1]:
		_detailed=[false,false]
		_last_grip=Vector2(-1.,-1.)
	super._pose_attachment(options)
	if kind=="song":
		var axis:Vector3=(_at.Hand0-_at.Forearm0).normalized()
		var normal:=(-R).slide(axis).normalized()
		var bar:=clampf(options.get("air",.72),.0,1.)
		_bone("Meter",Basis(normal,4.43*(.51-bar)+.021*sin(_time*5.19)))
	if not _motion.is_equal_approx(Transform3D.IDENTITY) and not options.get("in_place",false):
		_skeleton.set_bone_pose(0,_motion*_skeleton.get_bone_rest(0))

func _story(options:Dictionary)->void:
	match _state:
		"ladder":_climb(options)
		"lean":_lean(options)
		"sit_down","stand_up","desk":_table(options)
		"press","hold","brace":_push(options)
		"talk":_talk(options)
		"check_watch":_watch(options)
		"walk_mark":_cross(options)
		"pick","inspect_item","put":_item(options)
		"handoff":_exchange(options)
		"carry_pair":_porter(options)
		"steady":_steady(options)
		_:super._story(options)

func root_motion()->Transform3D:
	return _motion

func item_transform()->Transform3D:
	return _prop

func has_item()->bool:
	return _grasp

func item_grip()->float:
	return _prop_lock

func press_fraction()->float:
	return _pressure

func action_contact()->Vector3:
	return _touch

func partner_transform()->Transform3D:
	return _partner_offset

func get_stride()->float:
	if _state=="ladder":return RUNG_SEP*2.
	if _state=="carry_pair":return 1.036
	return super.get_stride()

func _hold(index:int,amount:float)->void:
	if index==0:_left_grip=amount
	else:_right_grip=amount

func _weight(t:float,ai:float,bi:float,ao:float,bo:float)->float:
	return smoothstep(ai,bi,t)*(1.-smoothstep(ao,bo,t))

func _settle(root:Basis,shift:Vector3)->void:
	_bone("Hips",root,shift)
	_settle_feet(root,shift)

func _increment(i:int,axis:float)->float:
	return float(i*2-1)*axis

func _lean(options:Dictionary)->void:
	var t:=_time
	var rest:=sin(t*1.847+.316)
	var attention:=_weight(_phase,.142,.392,.677,.983)
	var fatigue:=.5+.5*cos(t*.831)
	var root:=_rot(.021,.046,-.031)
	var shift:=Vector3(-.042,-.079-.01*fatigue, .121 if kind=="ada" else -.012)
	_bone("Hips",root,shift)
	_bone("Chest",_rot(.031+.016*rest,.031+.077*attention,-.043))
	_bone("Head",_rot(-.291-.073*fatigue+.267*attention+.012*rest,
		-.061+options.get("look",.53)*attention+.016*sin(1.37*t),.065-.081*attention))
	for i in 2:
		var side:=float(i*2-1)
		var foot:=Vector3(.124,.104,-.218) if i==1 else Vector3(-.168,.229,.276)
		var boot:=_rot(-.564 if i==0 else .0,-side*.198)
		_ik(i,root,_at.Hips,shift,foot,boot,Vector3(.293*side,.0,-1.))
	_guided_hand(0,Vector3(-.047,1.024+.006*rest,-.226),_rot(.905,-1.367,-.286),Vector3(-.741,-.815,.147))
	_guided_hand(1,Vector3(-.056,1.181+.009*rest,-.201),_rot(1.238,1.196,.194),Vector3(.812,-.643,-.223))
	_left_grip=.47
	_right_grip=.31+.137*attention

func _talk(options:Dictionary)->void:
	_radio()
	var focus:=_weight(_phase,.114,.35,.723,.952)
	var tremor:=sin(17.24*_time+.438)+.44*sin(28.4*_time)
	var look:float=options.get("look",-.247)
	_bone("Head",_rot(-.053-.164*focus+.018*tremor*focus,look*focus+.027*sin(_time*2.4),.106*focus))
	var rest:=Vector3(-.17,1.115,-.189)
	var post:=Vector3(-.277,1.386,-.419)
	var support:=_weight(_phase,.175,.394,.656,.884)
	_guided_hand(0,rest.lerp(post,support),_rot(1.34+.838*support,-.208,-.71),Vector3(-.763,-.824,-.317),focus,Vector3(-.031,.071,-.097))
	_left_grip=lerpf(.45,.021,support)
	_touch=radio_position()

func _watch(_options:Dictionary)->void:
	var t:=_phase
	var active:=_weight(t,.069,.356,.726,.943)
	var test:=_weight(t,.282,.459,.64,.793)
	var push:=_weight(t,.457,.512,.548,.631)
	var delta:=Vector3(.012,-.015,-.016)*active
	_settle(Basis.IDENTITY,delta)
	_bone("Chest",_rot(-.16*active,-.133*active,-.066*active))
	_bone("Head",_rot(-.49*active-.061*push,.087*active,-.103*active))
	_guided_hand(0,Vector3(.037,1.26+.017*push,-.353),_rot(1.352,-1.23,-.451),Vector3(-.681,-.94,.082),active,Vector3(-.141,-.066,-.134))
	if kind=="song" and active>.001:
		var elbow:=joint_frame("Forearm0")
		var wrist0:=joint_frame("Hand0")
		var axis:=elbow.origin.direction_to(wrist0.origin)
		var now:Vector3=(anchor("Meter")-wrist0.origin).slide(axis).normalized()
		var aim:Vector3=(weakspot()-wrist0.origin).slide(axis).normalized()
		var twist:=clampf(now.signed_angle_to(aim,axis),-2.54,2.54)*active
		var revised:=Basis(axis,twist)*elbow.basis
		_bone("Forearm0",joint_frame("Arm0").basis.transposed()*revised)
		_bone("Hand0",revised.transposed()*wrist0.basis)
	var meter:=anchor("Meter") if kind=="song" else joint_frame("Forearm0")*Vector3(-.067,-.151,-.063)
	_touch=meter
	var dir:=Vector3(-.764,-.53,-.377).normalized()
	var finger_basis:=Basis.looking_at(dir,U)*_rot(PI*.5)
	var wrist:=meter+U*(.021-.02*push)-finger_basis*Vector3(.0,-.167,-.039)
	_guided_hand(1,wrist,finger_basis,Vector3(.89,-.67,.124),test,Vector3(.126,.018,-.066))
	if test>.001:
		_bone("Digit10",Basis.IDENTITY)
		_bone("Curl10",Basis.IDENTITY)
		_detailed[1]=true
	_left_grip=.46*active+.18
	_right_grip=.35*test+.17
	_pressure=push

## Align the visible mesh with the prebuilt ladders. Rung index counts
## down from the highest tread. Terminal root rises two steps per cycle.
static func ladder_transform(first_index:int,spacing:=RUNG_SEP,cycle:int=0)->Transform3D:
	var base:=RUNG_FIRST+Vector3(.0,RUNG_SEAT-spacing*(first_index-cycle*2),CLIMB_DEPTH)
	return Transform3D(Basis.IDENTITY,base)

func _rung(phase:float,index:int,spacing:float,arm:bool)->Vector2:
	# Alternating holds. Hands lead the opposing boot by seven percent.
	var x:=phase-(.5 if index==1 else .0)+(.059 if arm else .0)
	var n:=floorf(x)
	var t:=x-n
	var travel:=smoothstep(.013,.449,t)
	var clearance:=_weight(t,.0,.108,.343,.465)
	return Vector2((2.*(n+travel)+index)*spacing,clearance)

func _climb(options:Dictionary)->void:
	var rate:=clampf(options.get("spacing",RUNG_SEP),.25,.32)
	var t:=_phase
	var phase:=TAU*t
	var rise:=t*rate*2.
	_motion.origin=U*rise
	var sway:=sin(phase-.101)
	var effort:=.5+.5*cos(2.*phase-.314)
	var hips:=_rot(-.056,-.063*sway,.039*sway)
	var offset:=Vector3(.049*sway,-.088-.016*effort,.019*effort)
	_bone("Hips",hips,offset)
	_bone("Chest",_rot(-.093+.047*effort,.136*sway,-.063*sway))
	_bone("Head",_rot(.429+.043*cos(phase),.111*sin(phase+.792),.086*sway))
	for i in 2:
		var side:=float(2*i-1)
		var boot:=_rung(t,i,rate,false)
		var step:=Vector3(side*(.131+.021*boot.y),.104+boot.x-rise,-CLIMB_DEPTH+.168+.12*boot.y)
		var root_step:=boot.y*sin(phase-1.719)*-side
		var sole:=_rot(.082*boot.y+.02*root_step,-.024*side)
		_ik(i,hips,_at.Hips,offset,step,sole,Vector3(side*2.62,.0,-1.))
		var hand:=_rung(t,1-i,rate,true)
		var bar:=Vector3(side*(.177+.024*hand.y),rate*4.+hand.x-rise-RUNG_SEAT,-CLIMB_DEPTH)
		var wrist:=bar+Vector3(.0,.078+.013*hand.y,.075+.137*hand.y)
		var grip:=Basis(U*side,B,R*side)*_rot(-.023+.244*hand.y)
		_guided_hand(i,wrist,grip,Vector3(.861*side,-.699,.438))
		_hold(i,.316-.204*hand.y)
	_touch=joint_frame("Hand0")*Vector3(.038,-.064,.0)+_motion.origin

static func seat_transform(seat_height:=CHAIR_Y)->Transform3D:
	return Transform3D(Basis.IDENTITY,U*seat_height)

static func table_transform(height:=TABLE_Y,edge:=TABLE_EDGE)->Transform3D:
	return Transform3D(Basis.IDENTITY,Vector3(.0,height,edge))

func _table(options:Dictionary)->void:
	var height:=clampf(options.get("seat_height",CHAIR_Y),.404,.539)
	var table:=clampf(options.get("table_height",TABLE_Y),.69,.912)
	var edge:float=options.get("edge",TABLE_EDGE)
	var t:=1.-_phase if _state=="sit_down" else (_phase if _state=="stand_up" else .0)
	var sit:=1.-smoothstep(.319,.828,t)
	var push:=_weight(t,.084,.394,.593,.815)
	var feet:=smoothstep(.087,.308,t)
	var offset:=smoothstep(.189,.703,t)
	var time:=_time
	var breath:=sin(time*2.178)
	var body:=_rot(-.079*push,.024*push,.041*sin(PI*feet))
	var delta:=Vector3(.013*sin(t*PI),(.154+height-.931)*sit+.008*push,-.043*push-.266*offset)
	_bone("Hips",body,delta)
	_bone("Chest",_rot(-.088*sit-.243*push,.041*sit+.066*push,.019*push),U*(breath*.004))
	var turn:float=options.get("look",.097)
	_bone("Head",_rot(-.184*sit+.146*push+.021*breath,turn*sit-.083*push,.033*breath))
	var hold:=1.-smoothstep(.483,.917,t)
	for i in 2:
		var side:=float(2*i-1)
		var foot_t:=smoothstep(.084+.084*i,.236+.089*i,t)
		var foot:=Vector3(side*lerpf(.146,.123,foot_t),.104+.033*sin(PI*foot_t),lerpf(-.424+.021*side,-.252,foot_t))
		_ik(i,body,_at.Hips,delta,foot,_rot(-.103*sin(foot_t*PI),-.09*side),Vector3.FORWARD+R*.052*side)
		var hand:=Vector3(.286*side,table+.064+.002*sin(time*2.634+i)*sit,edge+.061)
		hand.x+=.054*push*side
		var normal:=Basis(U*side,B,R*side)
		_guided_hand(i,hand,normal*_rot(-.031*push,-.073*side),Vector3(.487*side,-.874,.211),hold,Vector3(.087*side,.204,.087))
		_hold(i,.185-.166*hold)
	_pressure=push
	_travel=Vector3(.0,.0,-.266*offset)

func _push(options:Dictionary)->void:
	var t:=_phase
	var open:=_state=="hold"
	var dual:=_state=="brace"
	var reach:=1. if open else _weight(t,.04,.39,.687,.973)
	var push:=1. if open else _weight(t,.388,.474,.56,.683)
	if dual:push=_weight(t,.388,.486,.728,.843)
	var sign_x:=float(options.get("hand",1))
	var index:=int(sign_x>0.)
	var side:=float(2*index-1)
	var place:Vector3=options.get("target",SWITCH)
	if not options.has("target"):
		place.x=.0 if dual else place.x*side
	var travel:float=options.get("travel",BUTTON_TRAVEL)
	var hip:=_rot(-.027*push,.047*reach*side)
	var shift:=Vector3(side*.011*reach,-.024*push,-.046*reach-.019*push)
	_settle(hip,shift)
	_bone("Chest",_rot(-.106*reach-.046*push,.143*side*reach if not dual else .0,-.054*push*side))
	_bone("Head",_rot(-.143*reach+.029*push,-.21*reach*side,.038*reach))
	_pressure=push
	_rest_point=place
	for i in 2:
		if i!=index and not dual:continue
		var direction:=float(2*i-1)
		var press:=place-B*(travel*push)
		if dual:press+=R*.211*direction
		var facing:=_rot(PI*.5)
		var fingertip:=Vector3(.0,-.167,-.039)
		if dual:
			facing=Basis(B*direction,-U,R*direction)
			fingertip=Vector3(-.039*direction,-.056,.0)
		var pad:=press-facing*fingertip
		var pole:=Vector3(direction*.609,-.761,.17)
		_guided_hand(i,pad,facing,pole,reach,Vector3(direction*.109,-.116,-.113))
		_hold(i,.0 if dual else lerpf(.18,.612,reach))
		if not dual and reach>.0001:
			var root:=str(i)+"0"
			_bone("Digit"+root,Basis.IDENTITY)
			_bone("Curl"+root,Basis.IDENTITY)
			_detailed[i]=true
		_touch=joint_frame("Hand"+str(i))*fingertip

func _digits(i:int,amount:float)->void:
	if _detailed[i]:
		# Restore custom forefinger after the other three close.
		var key:=str(i)+"0"
		var first:=_skeleton.get_bone_pose_rotation(_mounts["Digit"+key])
		var second:=_skeleton.get_bone_pose_rotation(_mounts["Curl"+key])
		var thumb:=_skeleton.get_bone_pose_rotation(_mounts["Thumb"+str(i)])
		super._digits(i,amount)
		_skeleton.set_bone_pose_rotation(_mounts["Digit"+key],first)
		_skeleton.set_bone_pose_rotation(_mounts["Curl"+key],second)
		if _state not in ["press","hold"]:_skeleton.set_bone_pose_rotation(_mounts["Thumb"+str(i)],thumb)
	else:super._digits(i,amount)
	if _state=="ladder":
		var side:=float(i*2-1)
		var rest:=Vector3(-.044*side,-.065,-.025)
		var bend:=Vector3(-.068*side,.009,-.044)
		_bone("Thumb"+str(i),Basis(Quaternion(rest.normalized(),bend.normalized())))

## A four-point grip. The table edge leaves the near end of the item
## overhanging, so the first finger can slide under it on pickup.
const THUMB_LOCAL:=Vector3(-.044,-.065,-.025)
const INDEX_LOCAL:=Vector3(.0,-.040986,.0)
const PINCH_LOCAL:=Vector3(-.069,-.083,-.039)
const TABLE_PICK_X:=.213
const PARTNER_SPACE:=1.046
const CASE_OFFSET:=.938
const CASE_HANDLE:=.195
const EXCHANGE_TIME:=.527

static func _key(prop:String)->bool:
	return prop.begins_with("key") or prop.begins_with("prop_key")

static func _width(prop:String,recipient:=false)->float:
	if not _key(prop):return .01395
	return .021 if recipient else .0312

static func _site(prop:String,side:int=1,recipient:=false)->Vector3:
	if _key(prop):
		return Vector3(.0,.0178,.008) if recipient else KEY_CONTACT
	return Vector3(float(side)*(.039 if not recipient else -.039),.00685,-.019 if recipient else .019)

static func parked_item(prop:String="cassette",side:int=1,table_height:float=TABLE_Y,edge:float=TABLE_EDGE)->Transform3D:
	var s:=1. if side>0 else -1.
	var face:=Basis(B,-s*PI*.5) if _key(prop) else Basis.IDENTITY
	var site:=_site(prop,side)
	var at:=Vector3(s*TABLE_PICK_X,table_height+(_width(prop)*.5 if _key(prop) else TAPE_CENTER.y),edge+.024)
	var p:=at-face*site
	p.y=table_height+(KEY_HEIGHT if _key(prop) else .0)
	return Transform3D(face,p)

static func handoff_partner()->Transform3D:
	return Transform3D(Basis(U,PI),-B*PARTNER_SPACE)

static func _pin(index:int)->Vector3:
	return Vector3((1.-2.*index)*.069,-.083,-.039)

func fingertip(side:=1)->Vector3:
	var key:="10" if side>0 else "00"
	return joint_frame("Curl"+key)*INDEX_LOCAL

func thumbtip(side:=1)->Vector3:
	var delta:=THUMB_LOCAL
	if side<0:delta.x=-delta.x
	return joint_frame("Thumb1" if side>0 else "Thumb0")*delta

func pinch_center(side:=1)->Vector3:
	var index:=int(side>0)
	if _state=="carry_pair":return joint_frame("Hand"+str(index))*Vector3(-.053*side,-.082,.0)
	return joint_frame("Hand"+str(index))*_pin(index)

func grip_error()->float:
	return pinch_center(_prop_side).distance_to(_touch)

func _precision(i:int,width:float,closure:float,blend:=1.)->void:
	var index:=str(i)
	var side:=float(i*2-1)
	var gap:=width+.031*(1.-closure)
	# Thumb tip sits exactly one tip radius above the top face.
	var v:=THUMB_LOCAL
	v.x*=side
	var thumb_y:=-.083+.014+.5*gap
	var h:=thumb_y+.027
	var x:=-side*sqrt(maxf(.0,v.length_squared()-h*h-.004*.004))
	var aim:=Vector3(x,h,-.004)
	var swing:=Basis(Quaternion(v.normalized(),aim.normalized()))
	var rest:=_rot(-.19,side*.198,-.057*side)
	_bone("Thumb"+index,rest.slerp(swing,blend))
	# First-finger power and distal joints form a planar, two-link arc.
	var a:=.040014
	var b:=.040986
	var drop:=.083+.01+.5*gap-.076
	var distance:=minf(a+b-.00002,Vector2(.069,drop).length())
	var phi:=atan2(.069,drop)-acos(clampf((a*a+distance*distance-b*b)/(2.*a*distance),-1.,1.))
	var curl:=acos(clampf((distance*distance-a*a-b*b)/(2.*a*b),-1.,1.))
	_bone("Digit"+index+"0",Basis(B,-side*lerpf(.288,phi,blend)))
	_bone("Curl"+index+"0",Basis(B,-side*lerpf(.331,curl,blend)))
	_detailed[i]=true
	_hold(i,lerpf(.2,.593+.115*closure,blend))

func _take(obj:Transform3D,hand:Basis,index:int,site:Vector3,closure:float,blend:float,passer:=false,arc:=Vector3.ZERO)->void:
	var side:=float(index*2-1)
	_touch=obj*site
	_prop=obj
	_prop_side=int(side)
	_prop_lock=closure
	if blend<.0001:return
	var wrist:=_touch-hand*_pin(index)
	_guided_hand(index,wrist,hand,Vector3(.761*side,-.766,.146),blend,arc)
	_precision(index,_width(_prop_kind,passer),closure,blend)

func _display(side:int,site:Vector3,seated:=false)->Transform3D:
	var s:=float(side)
	var frame:=_rot(.983,.162*s,-.226*s)
	var tilt:=Basis(B,-s*PI*.5) if _key(_prop_kind) else Basis.IDENTITY
	var held:=frame*tilt
	var p:=Vector3(s*.112,1.263-.298*float(seated),-.412)
	return Transform3D(held,p-held*site)

func _item(options:Dictionary)->void:
	var side:=1 if options.get("hand",1)>0 else -1
	var index:=int(side>0)
	var table:float=options.get("table_height",TABLE_Y)
	var edge:float=options.get("edge",TABLE_EDGE)
	var seated:bool=options.get("seated",false)
	var t:=_phase
	var site:=_site(_prop_kind,side)
	var park:Transform3D=options.get("park",parked_item(_prop_kind,side,table,edge))
	var show:Transform3D=options.get("display",_display(side,site,seated))
	var grip:=smoothstep(.339,PICK_TIME,t)
	var reach:=smoothstep(.012,.341,t)
	var lift:=smoothstep(PICK_TIME+.016,.913,t)
	var attention:=.0
	_grasp=t>=PICK_TIME
	if _state=="put":
		lift=1.-smoothstep(.054,PUT_TIME-.034,t)
		reach=1.-smoothstep(.757,.998,t)
		grip=1.-smoothstep(PUT_TIME,.745,t)
		_grasp=t<PUT_TIME
	elif _state=="inspect_item":
		reach=1.
		grip=1.
		lift=1.
		attention=_weight(t,.016,.372,.693,.992)
		_grasp=true
	var contact:=reach*(1.-lift)
	var bend:=reach*(1.-lift*.82)
	var weight:=sin(PI*lift)
	if seated:
		_table(options)
		_bone("Chest",_rot(-.146-.087*lift,.058*side,.017*side))
	else:
		var body:=_rot(-.065*bend,.044*side*bend)
		var offset:=Vector3(.021*side,-.088,-.072)*bend
		_settle(body,offset)
		_bone("Chest",_rot(-.297*bend-.039*weight,.123*side*bend,.021*side*bend))
	_bone("Head",_rot(-.34*contact-.253*lift+.059*attention,-.169*side*reach+.113*attention,.066*side*lift))
	var obj:=park.interpolate_with(show,lift)
	obj.origin+=Vector3(.033*side,.046,.021)*weight
	if attention>.0:
		var ref:=obj*site+Vector3(-.023*side,.041,-.023)*attention
		var tilt:=_rot(.273*attention,-.549*side*attention,.21*side*attention)
		obj.basis=tilt*obj.basis
		obj.origin=ref-obj.basis*site
	var hand:=obj.basis*(Basis(B,side*PI*.5) if _key(_prop_kind) else Basis.IDENTITY)
	var fly:=Vector3(.081*side,.184,.029)
	_take(obj,hand,index,site,grip,reach,false,fly)

func _exchange(options:Dictionary)->void:
	var recipient:bool=options.get("recipient",false)
	_partner_offset=handoff_partner()
	var partner:=_partner_offset.affine_inverse() if recipient else Transform3D.IDENTITY
	var t:=_phase
	var offer:=smoothstep(.067,.414,t)
	var accept:=smoothstep(.612,.956,t)
	var open:=smoothstep(.248,.457,t) if recipient else 1.-smoothstep(.649,.912,t)
	var lock:=smoothstep(.431,EXCHANGE_TIME,t) if recipient else 1.-smoothstep(EXCHANGE_TIME,.635,t)
	var handsite:=_site(_prop_kind,1,recipient)
	var turn:=Basis(B,-PI*.5) if _key(_prop_kind) else Basis.IDENTITY
	var initial:=_display(1,_site(_prop_kind))
	var middle:=Transform3D(turn,Vector3(-.042 if _key(_prop_kind) else .0,1.189,-PARTNER_SPACE*.5))
	var endsite:=_site(_prop_kind,1,true)
	var receiver:=handoff_partner()*_display(1,endsite)
	var tip:=receiver*endsite
	receiver.basis=receiver.basis*turn.transposed()*Basis(U,PI)*turn
	receiver.origin=tip-receiver.basis*endsite
	var prop:=initial.interpolate_with(middle,offer).interpolate_with(receiver,accept)
	prop.origin.y+=.034*(sin(PI*offer)+sin(PI*accept))
	var active:float=open
	var head:=_weight(t,.069,.337,.675,.898)
	_settle(_rot(-.023*active,.033*active),Vector3(.023,-.031,-.048)*active)
	_bone("Chest",_rot(-.136*active,.209*active,-.062*active))
	_bone("Head",_rot(-.18*active-.123*head,-.156*head,.047*active))
	var rotation:=prop.basis*turn.transposed()*(Basis(U,PI) if recipient else Basis.IDENTITY)
	_take(partner*prop,partner.basis*rotation,1,handsite,lock,open,recipient,Vector3(.129,-.074,-.181))
	_grasp=t>=EXCHANGE_TIME if recipient else t<EXCHANGE_TIME

func _mark_pose(step:float,angle:float,distance:float)->Transform3D:
	# Four planting steps, followed by three short steps around the mark.
	var u:=clampf(step/4.,.0,1.)
	var v:=clampf((step-4.)/3.,.0,1.)
	var pos:=B*distance*(1.-u)
	pos+=R*.029*sin(PI*v)
	return Transform3D(Basis(U,angle*v),pos)

func _cross(options:Dictionary)->void:
	var angle:=clampf(options.get("turn_angle",PI*.5),-1.77,1.77)
	var distance:=clampf(options.get("distance",1.4),.48,1.96)
	var t:=_phase
	var step:=clampf((t-.014)*8.965,.0,7.)
	var walk:=_weight(t,.0,.078,.411,.505)
	var swing:=sin(PI*step)*walk
	var stance:=_mark_pose(step,angle,distance)
	var crouch:=smoothstep(.771,.963,t)
	var pivot:=_weight(t,.386,.494,.674,.823)
	var direction:=signf(angle)
	var down:=.01*sin(3.3*_time)*crouch
	var body:=_rot(-.058*walk-.171*crouch,.079*swing+.049*direction*pivot,.023*swing)
	var delta:=Vector3(-.031*sin(step*PI)*walk+.047*crouch,-.05*walk-.024*absf(swing)-.439*crouch+down,.049*crouch)
	_bone("Hips",body,delta)
	_bone("Chest",_rot(-.087*walk-.353*crouch,.194*direction*pivot-.178*swing,.037*swing))
	_bone("Head",_rot(-.031*walk+.199*crouch,.317*direction*_weight(t,.32,.435,.633,.741),-.067*swing))
	for i in 2:
		var side:=float(i*2-1)
		var mark:=.0
		var lift:=.0
		for j in range(i,7,2):
			if step<j:break
			var previous:=maxf(.0,j-1.)
			var progress:=clampf((step-j)/.936,.0,1.)
			mark=lerpf(previous,7. if j==5 else float(j+1),smoothstep(.0,1.,progress))
			lift=(.109 if j<4 else .057)*pow(sin(PI*progress),2.)
		var world:=_mark_pose(mark,angle,distance)
		var local:=stance.affine_inverse()*world
		var pos:Vector3=local*_legs[i].c
		pos.y+=lift
		var crouch_foot:=Vector3(.173*side,.104,-.201 if i==1 else .14)
		var tuck:=smoothstep(.752+.032*i,.879+.027*i,t)
		pos=pos.lerp(crouch_foot,tuck)
		pos.y+=.032*sin(PI*tuck)
		var sole:=local.basis*_rot(-1.32*lift,-.112*side)
		_ik(i,body,_at.Hips,delta,pos,sole,sole*Vector3(.149*side,.0,-1.))
		_bone("Arm"+str(i),_rot(-.49*side*swing+.276*crouch,-.118*swing,-.067*side))
		_bone("Forearm"+str(i),_rot(.138+.207*walk+.473*crouch))
		_bone("Hand"+str(i),_rot(-.139))
	_motion=stance

func _porter(options:Dictionary)->void:
	var second:bool=options.get("partner",false)
	var side:float=-1. if second else 1.
	var i:=int(not second)
	_partner_offset=Transform3D(Basis.IDENTITY,R*side*CASE_OFFSET)
	var t:=_phase
	var wave:=sin(TAU*t)
	var level:=cos(TAU*2.*t)
	var root:=_rot(-.048,.034*wave,.026*wave)
	var shift:=Vector3(.017*wave,-.079+.014*level,.012)
	_bone("Hips",root,shift)
	_bone("Chest",_rot(-.089,.049*wave,-side*.016))
	_bone("Head",_rot(-.089+.029*wave,.139*side+.034*wave,.033*wave))
	for leg in 2:
		var f:=fposmod(t+leg*.5,1.)
		var s:=float(2*leg-1)
		var z:float=(f-.271)*1.036
		var lift:=.0
		if f>.542:
			var progress:=(f-.542)/.458
			z=lerpf(.281,-.281,smoothstep(.0,1.,progress))
			lift=.083*sin(PI*progress)
		var pos:=Vector3(.129*s,.104+lift,z)
		_ik(leg,root,_at.Hips,shift,pos,_rot(-lift*2.,-.103*s),Vector3.FORWARD+R*.08*s)
	var target:=Transform3D(_rot(.026*wave,.023*wave,.017*wave),Vector3(CASE_OFFSET*.5*side+.014*wave,.778+.013*level,-.126+.013*wave))
	_prop=target
	_grasp=true
	_prop_lock=1.
	_touch=target*Vector3(-side*CASE_HANDLE,.0,.0)
	_prop_side=int(side)
	var palm:=_rot(.246,.033*wave,.0)
	_guided_hand(i,_touch-palm*Vector3(-.053*side,-.082,.0),palm,Vector3(-.157*side,-.163,.984))
	_hold(i,.739)
	_bone("Arm"+str(1-i),_rot(.387*side*wave,.0,.117*side))

func _steady(options:Dictionary)->void:
	var patient:bool=options.get("partner",false)
	var t:=_phase
	var touch:=_weight(t,.059,.392,.696,.943)
	var slump:=_weight(t,.0,.326,.52,.981)
	_partner_offset=Transform3D(Basis(U,.514),Vector3(.941,.0,-.326))
	var hip:=Basis.IDENTITY
	if patient:
		var move:=Vector3(-.043*slump,-.167*slump,.039*slump)
		_settle(hip,move)
		_bone("Chest",_rot(-.24*slump,-.331*touch,.188*slump))
		_bone("Head",_rot(-.327*slump,.171*touch,-.124*slump))
		_guided_hand(1,Vector3(.069,1.061-.114*slump,-.216),_rot(.74,.803,.0),Vector3(.69,-.73,.31),touch)
		_right_grip=.347+.192*slump
		_touch=joint_frame("Arm0")*Vector3(-.088,.018,.0)
	else:
		_settle(hip,Vector3(.036,-.097,-.039)*touch)
		_bone("Chest",_rot(-.134*touch,-.496*touch,-.127*touch))
		_bone("Head",_rot(-.116*touch,-.389*touch,.078*touch))
		var target:Vector3=options.get("shoulder",_partner_offset*Vector3(-.315-.049*slump,1.428-.188*slump,.027))
		var orientation:=Basis(-R,B,U)
		_guided_hand(1,target-orientation*Vector3(-.047,-.067,-.011),orientation,Vector3(.77,-.63,-.336),touch,Vector3(.053,-.116,-.212))
		_touch=joint_frame("Hand1")*Vector3(-.047,-.067,-.011)
		_right_grip=.105+.036*touch

func camera_fov(shot:String)->float:
	return {"portrait":36.,"voice":38.,"watch":45.,"insert":44.,"display":37.,"ladder":46.,
		"rungs":42.,"wall":42.,"desk":44.,"chair":48.,"switch":35.,"mark":49.,
		"pair":45.,"handoff":32.,"carry":43.,"look":34.,"side":35.,"climb":50.}.get(shot,40.)

func camera_transform(shot:String)->Transform3D:
	var at:=Vector3(.0,1.33,.0)
	var pos:=Vector3(-.682,1.497,-1.467)
	match shot:
		"portrait":
			at=Vector3(.0,1.577,-.061)
			pos=Vector3(-.437,1.775,-.85)
		"voice":
			at=Vector3(.106,1.488,-.137)
			pos=Vector3(.549,1.632,-.789)
		"watch":
			at=Vector3(-.05,1.242,-.325)
			pos=Vector3(-.391,1.632,-.169)
		"insert":
			at=_touch
			pos=at+Vector3(.093,.164,-.351)
		"display":
			at=_touch
			pos=at+Vector3(-.268,.322,.066)
		"ladder":
			at=_motion*Vector3(.0,1.024,-.13)
			pos=at+Vector3(1.586,.193,2.517)
		"rungs":
			at=_motion*Vector3(.0,.482,-.261)
			pos=at+Vector3(1.039,.218,.699)
		"climb":
			at=_motion*Vector3(.12,1.391,-.143)
			pos=at+Vector3(.979,.382,.64)
		"wall":
			pos=Vector3(.915,1.316,-1.361)
			at=Vector3(.0,1.176,-.043)
		"desk":
			at=Vector3(.0,.991,-.192)
			pos=Vector3(-.893,1.282,-1.562)
		"chair":
			at=Vector3(.0,.93,-.138)
			pos=Vector3(2.19,1.163,-.683)
		"switch":
			at=_touch+Vector3(.0,.0,.066)
			pos=at+Vector3(.396,.142,.184)
		"mark":
			at=Vector3(.0,.97,.615)
			pos=Vector3(-2.236,1.441,-1.377)
		"pair":
			pos=Vector3(.377,1.537,-2.284)
			at=Vector3(.32,1.223,-.111)
		"handoff":
			pos=Vector3(-.055,1.764,-.526)
			at=Vector3(-.019,1.190,-.522)
		"carry":
			pos=Vector3(-.964,1.081,-2.338)
			at=Vector3(.446,1.018,-.017)
		"look":
			pos=Vector3(-.544,1.571,.581)
			at=Vector3(.0,1.519,-.254)
		"side":
			at=Vector3(.0,1.278,-.411)
			pos=Vector3(1.76,1.419,-.481)
	return Transform3D(Basis.looking_at(at-pos,U),pos)

