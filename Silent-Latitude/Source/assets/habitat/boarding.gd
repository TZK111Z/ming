extends Node3D
## H6 人员通路。坐标、步相和闸口高度接续 TUP-04，-Z 为角色前方。
const ENTRY:=11.78
const SEAT_X:=1.971
const SEAT_Z:=[20.628,19.076,17.524]
const DECK:=.068
const RADIUS:=1.114
const FORWARD_CLEAR:=.342
const TURN_TIME:=2.323
const BACK_TIME:=1.384
const REST_TIME:=2.413
const STOP_METRES:=.248
const SINGLE:=0
const HELPER:=1
const FOLLOWER:=2
const FOLLOW_OFFSET:=Vector3(.038,.0,.801)
const STEP_M:=.986
const SPLAY:=.227
var pre_guided:=false
const U:=Vector3.UP

func _side(index:int) -> float:
	return -1. if clampi(index,1,6)%2 else 1.

func _row(index:int) -> float:
	return SEAT_Z[(clampi(index,1,6)-1)>>1]

func seat_transform(index:int) -> Transform3D:
	var side:=_side(index)
	return Transform3D(Basis(U,side*PI*.5),Vector3(side*SEAT_X,DECK,_row(index)))

func standing_transform(index:int) -> Transform3D:
	return seat_transform(index).translated_local(Vector3(.0,.0,-FORWARD_CLEAR))

func path_height(z:float) -> float:
	if z<11.376:
		return .025*(1.-smoothstep(11.245,11.376,z))+.015*(1.-smoothstep(.341,.424,absf(z-10.92)))
	if z<=ENTRY:return 0.
	if z<13.337:return .062*(z-ENTRY)/(13.337-ENTRY)
	return lerpf(.062,DECK,clampf((z-13.337)/.271,.0,1.))

func passage_transform(z:float,assisted:=false) -> Transform3D:
	var turn:=Basis(U,PI)
	var p:=Vector3(.0,.0,z)
	if assisted:p+=turn*FOLLOW_OFFSET
	p.y=path_height(p.z)
	return Transform3D(turn,p)

func _ahead(column:int) -> float:
	return ENTRY-(FOLLOW_OFFSET.z if column==FOLLOWER else .0)

func _run(index:int,column:int) -> float:
	return _row(index)-_ahead(column)+(PI*.5-1.)*RADIUS

func _walk_time(index:int,column:int,speed:float) -> float:
	return (_run(index,column)+STOP_METRES)/clampf(speed,.18,1.55)

func arrival_duration(index:int,column:=SINGLE,speed:=.7) -> float:
	return _walk_time(index,column,speed)+TURN_TIME+BACK_TIME+REST_TIME

func _approach(index:int,column:int,distance:float) -> Transform3D:
	var side:=_side(index)
	var z:=_ahead(column)+distance
	var corner:=_row(index)-RADIUS
	var merged:=-FOLLOW_OFFSET.x if column==FOLLOWER else .0
	var split:=lerpf(merged,side*SPLAY,smoothstep(4.823,5.717,distance))
	if z<=corner:
		var p:=Vector3(.0,path_height(z),z)
		if column!=SINGLE:
			p.x=split
		return Transform3D(Basis(U,PI),p)
	var a:=clampf((z-corner)/RADIUS,.0,PI*.5)
	var point:=Vector3(side*RADIUS*(1.-cos(a)),DECK,corner+RADIUS*sin(a))
	var yaw:=a
	if column!=SINGLE:
		var c:=maxf(.0,cos(a))
		point.x+=split*c*c
		yaw=atan2(sin(a)*(RADIUS-2.*split*side*c),RADIUS*c)
	return Transform3D(Basis(U,PI+side*yaw),point)

func _walk_distance(index:int,column:int,t:float,speed:float) -> float:
	var distance:=maxf(.0,t)*clampf(speed,.18,1.55)
	var limit:=_run(index,column)
	if distance<=limit-STOP_METRES:return distance
	var v:=clampf((distance-limit+STOP_METRES)/(.0+2.*STOP_METRES),.0,1.)
	return limit-STOP_METRES*pow(1.-v,2.)

func _pivot(index:int,f:float) -> Transform3D:
	var s:=_side(index)
	var a:=smoothstep(.0,1.,f)
	var p:=Vector3(s*(RADIUS+.051*sin(a*PI)),DECK,_row(index)+.071*sin(a*PI))
	return Transform3D(Basis(U,PI+s*(.5-a)*PI),p)

func _retreat(index:int,k:float) -> Transform3D:
	var seat:=seat_transform(index)
	var z:=lerpf(RADIUS-SEAT_X,-FORWARD_CLEAR,smoothstep(.0,1.,k))
	return seat.translated_local(Vector3(.0,.0,z))

func _settle(index:int,k:float) -> Transform3D:
	var seat:=seat_transform(index)
	var f:=smoothstep(.121,.787,k)
	return seat.translated_local(Vector3(.0,.0,-FORWARD_CLEAR*(1.-f)))

func arrival_transform(index:int,elapsed:float,column:=SINGLE,speed:=.7) -> Transform3D:
	var t:=elapsed-_walk_time(index,column,speed)
	if t<.0:return _approach(index,column,_walk_distance(index,column,elapsed,speed))
	if t<TURN_TIME:return _pivot(index,t/TURN_TIME)
	t-=TURN_TIME
	if t<BACK_TIME:return _retreat(index,t/BACK_TIME)
	return _settle(index,(t-BACK_TIME)/REST_TIME)

func walk_path(index:int,column:=SINGLE) -> PackedVector3Array:
	var points:=PackedVector3Array()
	var total:=arrival_duration(index,column)
	for i in range(101):
		var q:=arrival_transform(index,total*float(i)/100.,column).origin
		if points.is_empty() or q.distance_squared_to(points[points.size()-1])>1.e-9:points.push_back(q)
	return points

func _bones(tree:Skeleton3D) -> Array[Transform3D]:
	var saved:Array[Transform3D]=[]
	for i in tree.get_bone_count():saved.append(tree.get_bone_pose(i))
	return saved

func _blend(actor,initial:Array[Transform3D],fraction:float) -> void:
	var tree:Skeleton3D=actor._skeleton
	for i in tree.get_bone_count():
		tree.set_bone_pose(i,initial[i].interpolate_with(tree.get_bone_pose(i),fraction))
	actor._last_grip=Vector2(-1.,-1.)

func _walkway(z:float,berth) -> float:
	if z<11.283 and berth!=null:return berth.path_height(z)
	if z<11.28:return path_height(z)
	if z<11.479:
		var face:=maxf(.001,.038-.037*clampf((z-11.292)/.187,.0,1.))
		return maxf(path_height(z),face)
	if z<ENTRY:return .001
	var seam:=.0044*smoothstep(11.69,11.883,z)*(1.-smoothstep(13.424,13.904,z))
	return path_height(z)+.001*(1.-smoothstep(11.78,13.337,z))+seam

func _ankles(actor,frame:Transform3D,alpha:float,berth=null) -> void:
	# Sample the contact patches under each boot, including the heel as the
	# back foot steps down from the sill and the toe first meets the ramp.
	if alpha<.0001:return
	var feet:Array[Transform3D]=[]
	var gaps:=Vector2.ZERO
	var hips:Transform3D=actor.joint_frame("Hips")
	for k in 2:
		var f:Transform3D=actor.joint_frame("Foot"+str(k))
		var on_ground:=1.-smoothstep(.107,.196,f.origin.y)
		var shoe:=frame*f
		var front:=(shoe*Vector3(.0,-.104,-.2)).z
		var heel:=(shoe*Vector3(.0,-.104,.084)).z
		var y0:=_walkway(heel,berth)
		var y1:=_walkway(front,berth)
		var pitch:=atan((y1-y0)/.284)*on_ground*alpha
		f.basis=Basis(Vector3.RIGHT,pitch)*f.basis
		shoe=frame*f
		var high:=-1.
		for sample in [-.2,-.159,-.114,-.069,-.023,.025,.084]:
			var p:=shoe*Vector3(.0,-.104,sample)
			high=maxf(high,_walkway(p.z,berth)-p.y)
		gaps[k]=high
		feet.append(f)
	var grounded:=minf(.0,maxf(gaps.x,gaps.y))
	for k in 2:
		var f:=feet[k]
		f.origin.y+=alpha*(maxf(gaps[k],.0)+grounded)
		var leg:Vector3=actor._legs[k].a
		var start:Vector3=hips*(leg-actor._at.Hips)
		var knee:Vector3=actor.joint_frame("Shin"+str(k)).origin
		var direction:=start.direction_to(f.origin)
		var pole:=(knee-start).slide(direction)
		if pole.length()<.019:pole=Vector3.FORWARD+Vector3.RIGHT*.039*(k*2.-1.)
		actor._ik(k,hips.basis,actor._at.Hips,hips.origin-actor._at.Hips,f.origin,f.basis,pole)

func pose_approach(berth,actor,column:int,z:float,phase:float,seconds:float,speed:=.7) -> void:
	# Optional continuation inside TUP-04 for the linked pair. This keeps the
	# forearm clear of the cylinder frame already on the incoming side.
	pre_guided=true
	var frame:Transform3D=berth.passage_transform(z,column==FOLLOWER)
	if column==SINGLE:
		actor.global_transform=berth.global_transform*frame
		actor.pose("walk",phase,speed,seconds,{"belt_open":1.})
	else:
		berth.pose_passenger(actor,z,phase,seconds,column==FOLLOWER,true,speed)
	_ankles(actor,frame,1.,berth)
	var grade:float=berth.path_height(z)-berth.path_height(z-FOLLOW_OFFSET.z)
	guide_pair(actor,column,z,phase,1.,.0,grade)

func guide_pair(actor,column:int,z:float,phase:float,amount:=1.,withdraw:=.0,slope:=INF) -> void:
	# The traveller's glove rests on the shoulder, outside the emergency tank.
	# On release, the forearm clears the bottle cage before the guide steps away.
	if column==SINGLE or amount<.00001:return
	var floor_step:=path_height(z)-path_height(z-FOLLOW_OFFSET.z) if is_inf(slope) else slope
	var sway:=.027*sin(TAU*phase)
	var dip:=.028*absf(cos(TAU*phase))
	if column==FOLLOWER:
		var target:=Vector3(-.369+sway,1.379-dip+floor_step,.287)-FOLLOW_OFFSET
		target+=Vector3(-.067,.034,.182)*withdraw
		actor._guided_hand(0,target,actor._rot(.741,-.191,.197),Vector3(-.937,-.877,.219),amount)
	else:
		var target:=Vector3(-.374+sway,1.180-dip-.41*floor_step,.432)
		target+=Vector3(-.04,-.093,-.018)*withdraw
		actor._guided_hand(0,target,actor._rot(-.511,1.173,-1.887),Vector3(-.447,-1.,-.185),amount)

func _travel(actor,index:int,column:int,elapsed:float,speed:float,clock:float) -> void:
	var s:=clampf(speed,.18,1.55)
	var d:=_walk_distance(index,column,elapsed,s)
	var ease:=clampf((_walk_time(index,column,speed)-elapsed)*s/(2.*STOP_METRES),.0,1.)
	var velocity:=ease*(minf(s,.341)+maxf(.0,s-.341)*smoothstep(.91,1.,ease))
	var options:={"assisted":column==FOLLOWER,"belt_open":1.,"column":true,"cabin":true}
	var phase:=fposmod((ENTRY+d)/STEP_M,1.)
	var release:=smoothstep(3.075,4.134,d) if column!=SINGLE else 1.
	var saved:Array[Transform3D]=[]
	if release<1.:
		actor.pose("assist",phase,velocity,clock,options)
		if release<=.0:
			guide_pair(actor,column,ENTRY+d,phase,1. if pre_guided else smoothstep(.0,.487,d),smoothstep(2.94,3.635,d))
			return
		saved=_bones(actor._skeleton)
	var stride_phase:=fposmod((ENTRY+d)/1.42,1.)
	actor.pose("walk",stride_phase,velocity,clock,{"belt_open":1.})
	if release<1.:
		_blend(actor,saved,release)
		guide_pair(actor,column,ENTRY+d,phase,1.-smoothstep(3.398,4.119,d),smoothstep(2.94,3.635,d))

func _foot_key(index:int,f:float,turn:bool) -> Transform3D:
	return _pivot(index,f) if turn else _retreat(index,f)

func _mark_steps(actor,index:int,f:float,clock:float,turn:bool) -> void:
	# Six planted turns and three backward steps. A planted shoe keeps its own
	# world transform until the opposite leg has begun bearing weight.
	var steps:=6 if turn else 3
	var t:=f*steps
	actor.pose("idle",.0,.0,clock,{"belt_open":1.})
	var frame:=_foot_key(index,f,turn)
	var local:=frame.affine_inverse()
	var weight:=sin(PI*f)
	var start_leg:=0 if index%2 else 1
	var body:Basis=actor._rot(-.028*weight,.035*sin(PI*t)*weight,.034*cos(PI*t)*weight)
	var delta:=Vector3(.007*sin(clock*1.034)+.036*weight*sin(PI*t)*_side(index),-.034*weight,.0)
	actor._bone("Hips",body,delta)
	actor._bone("Chest",actor._rot(-.077*weight,.028*sin(clock*.86)-.121*_side(index)*weight,.018*weight))
	actor._bone("Head",actor._rot(.013*sin(clock*2.03)-.096*weight,.144*sin(clock*.859)+.06*sin(clock*2.319)-.01904*sin(clock*.86)-_side(index)*.321*weight,.021*sin(clock*2.03)))
	for i in 2:
		var foot_slot:=0 if i==start_leg else 1
		var key:=floori((t-foot_slot)*.5)*2+foot_slot
		var a:=clampf((key-1.)/steps,.0,1.)
		var b:=clampf((key+1.)/steps,.0,1.)
		if key>=steps-2:b=1.
		var ft:=clampf(t-key,.0,1.)
		if key<0:a=.0;b=.0
		var moment:=lerpf(a,b,smoothstep(.0,1.,ft))
		var leg:=local*_foot_key(index,moment,turn)
		var ankle:Vector3=leg*actor._legs[i].c
		var s:=float(i*2-1)
		var lift:=.068*pow(sin(PI*ft),2.) if b>a else .0
		ankle+=Vector3(lift*.36*s,lift,.0)
		actor._ik(i,body,actor._at.Hips,delta,ankle,leg.basis*actor._rot(-.649*lift,-.105*s),Vector3.FORWARD+Vector3.RIGHT*.047*s)

func _sit(actor,index:int,f:float,clock:float) -> void:
	var low:=smoothstep(.164,.91,f)
	actor.pose("idle",.0,.0,clock,{"belt_open":1.})
	var saved:=_bones(actor._skeleton)
	actor.pose("sit",.0,.0,clock,{"belt_open":1.,"cabin":true,"seat_style":index})
	_blend(actor,saved,low)
	var lean:=sin(PI*smoothstep(.003,.977,f))
	var sway:=sin(1.034*clock)*.007
	var body:Basis=actor._rot(-.101*lean)
	var shift:=Vector3(sway,-.386*low-.021*lean,-.038*lean)
	actor._bone("Hips",body,shift)
	var chest:int=actor._skeleton.find_bone("Chest")
	var delta:Transform3D=actor._skeleton.get_bone_pose(chest)
	delta.basis=delta.basis*actor._rot(-.289*lean)
	actor._skeleton.set_bone_pose(chest,delta)
	var seat_depth:=FORWARD_CLEAR*(1.-smoothstep(.121,.787,f))
	for i in 2:
		var s:=i*2.-1.
		var step:=smoothstep(.0+.193*i,.259+.193*i,f)
		var leg:Vector3=actor._legs[i].c
		var target:Vector3=actor._seat_foot(i,true)
		var foot:=leg.lerp(target+Vector3.BACK*FORWARD_CLEAR,step)
		foot.z+=seat_depth-FORWARD_CLEAR
		foot.y+=.029*sin(PI*step)
		var offset:=Vector3.FORWARD+Vector3.RIGHT*s*lerpf(.047,.018,low)
		actor._ik(i,body,actor._at.Hips,shift,foot,actor._rot(.0,lerpf(-.105,.044,step)*s),offset)

func pose_passenger(actor,index:int,elapsed:float,seconds:float,column:=SINGLE,speed:=.7) -> bool:
	## true when seated. "seconds" drives breathing, not traversal. The pair
	## uses one shared elapsed value from the instant its leader reaches 11.78.
	if not is_instance_valid(actor) or not is_instance_valid(actor._skeleton):return false
	index=clampi(index,1,6)
	var t:=maxf(0.,elapsed)-_walk_time(index,column,speed)
	var placement:=arrival_transform(index,elapsed,column,speed)
	if actor.get_parent()==self:actor.transform=placement
	else:actor.global_transform=global_transform*placement
	if t<.0:
		_travel(actor,index,column,maxf(.0,elapsed),speed,seconds)
		if placement.origin.z<16.123:
			var fade:=(1.-smoothstep(15.919,16.123,placement.origin.z))
			_ankles(actor,placement,fade*(1. if pre_guided else smoothstep(.0,.061,elapsed)))
	elif t<TURN_TIME:
		_mark_steps(actor,index,t/TURN_TIME,seconds,true)
	elif t<TURN_TIME+BACK_TIME:
		_mark_steps(actor,index,(t-TURN_TIME)/BACK_TIME,seconds,false)
	elif t<TURN_TIME+BACK_TIME+REST_TIME:
		_sit(actor,index,(t-TURN_TIME-BACK_TIME)/REST_TIME,seconds)
	else:
		actor.pose("sit",.0,.0,seconds,{"cabin":true,"seat_style":index,"belt_open":1.})
		return true
	return false
