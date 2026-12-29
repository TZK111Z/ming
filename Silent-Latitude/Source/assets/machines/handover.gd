extends RefCounted
## B6 → TUP-04 → H6. Six distinct performances, no scene ownership.
## Sample with the lock already docked and open. t is local, seconds is
## the continuous clock for breathing and instruments, even on the last hold.

const U:=Vector3.UP
const B:=Vector3.BACK
const END:=55.20
const ENTER:=25.52
const ENTRY_Z:=11.78
const PACE:=.70
const LINKED_STEP:=.986
const NORMAL_STEP:=1.42
const RELEASE:=[1.04,2.43,8.15,11.18,14.064,18.221]
const RISE:=[3.12,3.93,3.04,2.92,2.925,2.874]
const DELAY:=[0.,0.,3.034,5.23,7.463,9.662]
const LAG:=[.0,.0,1.24,1.662,2.36,2.83]
const OFFSET:=Vector3(-.038,.0,-.801)
const STEP_OFF:=9.25
const ACCEL:=1.22
const LINK_Z:=.818
const LINK_AT:=[7.662,8.423]
const ANGLES:=[52.,106.8,155.5,204.5,253.2,308.]

var _lock
var _pod
var _ward
var _people:Array
var _start:Array[Transform3D]=[]
var _arrivals:=PackedFloat64Array()
var _lens_fx:CameraAttributesPractical

func setup(berth,bell,habitat,people:Array)->void:
	assert(people.size()==6)
	_lock=berth
	_pod=bell
	_ward=habitat
	_people=people.duplicate()
	_ward.pre_guided=true
	_start.clear()
	_arrivals.clear()
	for i in 6:
		var stand:Transform3D=_pod.standing_transform(i+1)
		stand.origin.y=.0
		_start.append(stand)
		_arrivals.append(ENTER+DELAY[i]+_ward.arrival_duration(i+1,_column(i),PACE))

func duration()->float:
	return END

func seated_count(t:float)->int:
	var count:=0
	for at in _arrivals:
		if t>=at:count+=1
	return count

func seat_time(number:int)->float:
	return _arrivals[clampi(number,1,6)-1]

func _column(i:int)->int:
	return i+1 if i<2 else 0

func _rise_end(i:int)->float:
	return RELEASE[i]+RISE[i]

func _line(i:int,t:float)->float:
	var direct:float=ENTRY_Z+(t-ENTER-DELAY[i])*PACE
	return direct-LAG[i]*PACE*(1.-smoothstep(3.711,10.657,direct))

func _link(t:float)->float:
	var s:=t-STEP_OFF
	if s<=.0:return LINK_Z
	if s>=ACCEL:return _line(0,t)
	return LINK_Z+.5*PACE*s*s/ACCEL

func _finish_z(i:int)->float:
	if i<2:return LINKED_STEP*1.56
	return NORMAL_STEP*(1.035 if i==5 else .535)

func _finish(i:int)->float:
	return ENTER+DELAY[i]+LAG[i]+(_finish_z(i)-ENTRY_Z)/PACE

func _pulse(a:float,b:float,c:float,d:float,t:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _at(i:int,t:float)->Transform3D:
	# Lead with the free foot. Turn away from the neighbouring bottles before
	# swinging the occupied side around. All travel resolves to a double stance.
	var f:=_start[i]
	var a:=_rise_end(i)
	if t<=a:return f
	var r:float=deg_to_rad(ANGLES[i])
	if i==0:a=5.592
	var q:=clampf((t-a)/((LINK_AT[i] if i<2 else _finish(i))-a),.0,1.)
	var p:=f.origin
	if i<2:
		var goal:=Vector3(.0,.0,_link(t))
		if i==1:goal+=OFFSET
		p=p.lerp(goal,smoothstep(.04,.962,q))
		p.z+=(.056 if i==0 else -.007)*sin(PI*q)
		r=lerpf(r,PI,smoothstep(.0,.93,q))
	else:
		var stretch:=_finish(i)-a
		p.x*=1.-smoothstep(.019,.736,q)
		if i==2:p.x+=.172*sin(PI*q)
		if i==3:p.x+=.202*sin(PI*q)
		if i==4:p.x+=.108*sin(PI*q)
		p.z=lerpf(p.z,_finish_z(i),smoothstep(.0,1.,q))+PACE*stretch*q*q*(q-1.)
		r=lerpf(r,PI,smoothstep(.012,.648,q))
	return Transform3D(Basis(U,r),p)

func _twist(actor,key:String,angles:Vector3)->void:
	var id:int=actor._mounts[key]
	var tree:Skeleton3D=actor._skeleton
	var q:=tree.get_bone_pose_rotation(id)
	var delta:Basis=actor._back*Basis.from_euler(angles)*actor._axis
	tree.set_bone_pose_rotation(id,(q*delta.get_rotation_quaternion()).normalized())

func _unstrap(i:int,actor,t:float,clock:float)->void:
	# Cross-fade out of each passenger's personal rest pose before the hand
	# crosses the body. Move the root with the pelvis, never teleport on rise.
	var k:float=clampf((t-RELEASE[i])/RISE[i],.0,1.)
	var w:=smoothstep(.0,.165,k)
	var saved:Array[Transform3D]=[]
	if w<1.:
		_pod.pose_passenger(actor,i+1,"sit",.0,clock)
		if w>.0:saved=_ward._bones(actor._skeleton)
	if w>.0:
		var place:Transform3D=_pod.seat_transform(i+1)
		place=place.translated_local(Vector3(.0,.0,-.297*smoothstep(.382,.854,k)))
		actor.global_transform=_pod.global_transform*place
		actor.pose("unbuckle",k,.0,clock,{"cabin":true,"in_place":true})
		if w<1.:_ward._blend(actor,saved,w)
		var press:=_pulse(.148,.251,.299,.384,k)
		if press>.0:
			var palm:Transform3D=actor.joint_frame("Hand1")
			actor._guided_hand(1,palm.origin+Vector3(-.013,.001,.004),palm.basis,Vector3(.821,-.547,.481),press)
		_pod.set_seat(i+1,.0,actor.belt_release())
		if k>.902:
			saved=_ward._bones(actor._skeleton)
			actor.pose("idle",.0,.0,clock,{"belt_open":1.})
			_ward._blend(actor,saved,smoothstep(.902,.994,k))
	if i==0:
		var look:=_pulse(.03,.564,1.04,1.614,t)
		_twist(actor,"Head",Vector3(-.091,-.916,.038)*look)
	if i==1:
		var look:=_pulse(.148,1.097,2.207,3.112,t)
		_twist(actor,"Head",Vector3(.118,1.106,-.055)*look)
		var pain:=_pulse(.393,.598,.761,1.,k)
		_twist(actor,"Head",Vector3(-.267,.091,.051)*pain)
	else:
		var look:=_pulse(.018,.493,.719,1.,k)
		_twist(actor,"Head",Vector3(-.037,.043,-.012)*look)

func _shoe(i:int,leg:int,at:float)->Transform3D:
	var actor=_people[i]
	var side:=float(leg*2-1)
	var step:Vector3=actor._legs[leg].c
	var yaw:=-side*.105
	if at>=_finish(i)-.0001:
		var stride:=LINKED_STEP if i<2 else NORMAL_STEP
		var duty:=.617 if i<2 else .57
		var cycle:=fposmod(_finish_z(i)/stride+.5*leg,1.)
		step.z+=(cycle-duty*.5)*stride
		if i<2:
			step.x+=.009*(-1. if i==0 else 1.)+.011*side
			yaw=-side*.086
	return _at(i,at)*Transform3D(Basis(U,yaw),step)

func _plant(i:int,leg:int,t:float,frame:Transform3D)->Transform3D:
	var a:=5.592 if i==0 else _rise_end(i)
	var b:float=LINK_AT[i] if i<2 else _finish(i)
	var spans:=[6,4,5,5,5,6]
	var total:int=spans[i]
	var last:=1 if i!=5 else 0
	var dt:=(b-a)/total
	if i<2 and t>=b:
		# They stop together. The hurt foot comes forward first, then the
		# supporting leg makes a longer step over the threshold.
		a=STEP_OFF
		total=2
		b=_finish(i)
		dt=(b-a)*.5
	var left:float=minf(a,LINK_AT[i]) if i<2 else a
	var right:=left
	var weight:=.0
	var lift:=.0
	for j in range(total):
		if (last+total-1-j)%2!=leg:continue
		var mark:=a+j*dt
		if t<mark:break
		left=right
		right=mark+dt*1.487
		if j>=total-2:right=b
		weight=smoothstep(.026,.965,(t-mark)/dt)
		lift=sin(PI*weight)*(.049 if i<2 else .082)
		if i==1 and leg==0:lift*=.66
	var foot:=_shoe(i,leg,left).interpolate_with(_shoe(i,leg,right),weight)
	foot.origin.y+=lift
	foot.origin+=frame.basis.x*((2*leg-1)*lift*.276)
	foot.basis=foot.basis*Basis(Vector3.RIGHT,-.728*lift)
	return frame.affine_inverse()*foot

func _soles(i:int,actor,t:float,frame:Transform3D)->void:
	var hips:Transform3D=actor.joint_frame("Hips")
	for leg in 2:
		var foot:=_plant(i,leg,t,frame)
		var pole:Vector3=foot.basis*Vector3.FORWARD
		pole=pole.lerp(Vector3.FORWARD,.484)
		pole.x+=.047*float(2*leg-1)
		actor._ik(leg,hips.basis,actor._at.Hips,hips.origin-actor._at.Hips,foot.origin,foot.basis,pole)

func _turn(i:int,actor,t:float,clock:float)->void:
	var frame:=_at(i,t)
	actor.global_transform=_lock.global_transform*frame
	var a:=5.592 if i==0 else _rise_end(i)
	var b:float=LINK_AT[i] if i<2 else _finish(i)
	var k:=clampf((t-a)/(b-a),.0,1.)
	var swinging:=_pulse(.0,.171,.662,1.,k)
	var direction:=1. if i in [0,1,2] else -1.
	var phase:=k*PI*float([6,4,5,5,5,6][i])
	var shift:=Vector3(.027*sin(phase)*direction,-.039-.009*cos(phase),-.019)
	var pose:Basis=actor._rot(-.042*swinging,.013*swinging*sin(phase),.026*swinging*cos(phase))
	actor.pose("idle",.0,.0,clock,{"belt_open":1.})
	actor._bone("Hips",pose,shift*swinging)
	_twist(actor,"Chest",Vector3(-.061,.133*direction,.024*direction)*swinging)
	_twist(actor,"Head",Vector3(-.148,.413*direction,-.014)*swinging)
	for hand in 2:
		var s:=float(hand*2-1)
		var goal:=Vector3(s*.233,.968+.036*sin(phase)*s,-.292)
		if i==1 and hand==0:goal+=Vector3(-.054,.124,-.053)
		actor._guided_hand(hand,goal,actor._rot(.592,.243*s,-.185*s),Vector3(.47*s,-1.,.287),swinging)
	if i<2:
		var join:=smoothstep(7.558 if i==0 else 7.556,8.63,t)
		if join>.0:
			var saved:Array[Transform3D]=[]
			if join<1.:saved=_ward._bones(actor._skeleton)
			var z:=_link(t)
			var step:=fposmod(z/LINKED_STEP,1.)
			actor.pose("assist",step,PACE,clock,{"assisted":i==1,"belt_open":1.,"column":true,"cabin":true})
			_ward.guide_pair(actor,i+1,z,step)
			if join<1.:_ward._blend(actor,saved,join)
		if i==0:
			var look:=_pulse(6.337,7.641,8.89,10.438,t)
			var offer:=_pulse(4.16,4.74,5.792,6.562,t)
			_twist(actor,"Chest",Vector3(-.186,-.33,.018)*offer)
			_twist(actor,"Head",Vector3(-.072,1.312,-.033)*look+Vector3(-.267,-.848,.033)*offer)
		else:
			var look:=_pulse(6.511,7.632,8.799,9.828,t)
			_twist(actor,"Head",Vector3(.18,-.283,-.088)*look)
	else:
		var join:=smoothstep(.465,.996,k)
		if join>.0:
			var saved:Array[Transform3D]=[]
			if join<1.:saved=_ward._bones(actor._skeleton)
			actor.pose("walk",fposmod(frame.origin.z/NORMAL_STEP,1.),PACE,clock,{"belt_open":1.})
			if join<1.:_ward._blend(actor,saved,join)
	_soles(i,actor,t,frame)

func _favour_left(actor,t:float)->void:
	# Shorter support on the left. The other boot remains planted through the
	# weight transfer. Resolve the ankle over each sill after changing stance.
	var pair:=_pulse(10.89,11.42,29.19,29.906,t)
	var solo:=_pulse(31.41,32.17,39.33,39.93,t)
	var weight:=pair+solo
	if weight<=.0:return
	var z:=_line(1,t)
	var phase:=fposmod(z/(LINKED_STEP if pair>.0 else NORMAL_STEP),1.)
	var duty:=.617 if pair>.0 else .57
	var lift:=.088 if pair>.0 else .137
	var load:=_pulse(.008,.178,.26,.489,phase)
	var delta:=Vector3(.029+.016*load,-.014-.026*load,.0)*weight
	var base:=actor.joint_frame("Hips") as Transform3D
	var shift:Vector3=base.origin-actor._at.Hips+delta
	actor._bone("Hips",base.basis,shift)
	var tree:Skeleton3D=actor._skeleton
	var chest:int=actor._mounts.Chest
	var absorb:=.97 if pair>.0 else .173
	var fix:Vector3=actor._back*base.basis.transposed()*delta*absorb
	tree.set_bone_pose_position(chest,tree.get_bone_pose_position(chest)-fix)
	for leg in 2:
		var s:=float(leg*2-1)
		var support:=lerpf(duty,.512 if leg==0 else .694,weight)
		var height:=lerpf(lift,.051 if leg==0 else .109,weight)
		var cycle:=phase+.5*leg
		var travel:Vector3=actor._step(cycle,height,support)
		# Keep the old heel targets on the ground during both crossfades.
		travel.z+=(support-duty)*.5*(LINKED_STEP if pair>.0 else NORMAL_STEP)
		var foot:Vector3=actor._legs[leg].c+travel
		if pair>.0:foot.x+=.009+.011*s
		var yaw:=(-.086 if pair>.0 else -.105)*s
		if leg==0:yaw+=.105*weight
		var shoe:Basis=actor._rot(-travel.y*(.81 if pair>.0 else .984),yaw)
		actor._ik(leg,base.basis,actor._at.Hips,shift,foot,shoe,Vector3.FORWARD+Vector3.RIGHT*.039*s)
	if pair>.0:_ward._ankles(actor,_lock.global_transform.affine_inverse()*actor.global_transform,1.,_lock)
	else:
		_twist(actor,"Chest",Vector3(-.139,-.04,-.099)*solo)
		_twist(actor,"Head",Vector3(-.119*load,.141,.051)*solo)
		actor._guided_hand(0,Vector3(-.161,.871,-.278),actor._rot(.462,.137,.113),Vector3(-.364,-.813,.348),solo)

func _underarm(actor,t:float,palm:Transform3D)->void:
	# Follow the forearm with the heel of an upturned glove. Releasing through
	# this neutral orientation avoids a shortest-path flip on the wrist.
	var contact:=_pulse(7.829,8.812,29.638,30.263,t)
	var lift:=_pulse(7.694,8.141,8.493,8.891,t)
	var target:=palm.origin+Vector3(.016,-.015,-.026)*contact-U*.067*lift
	var reach:=_pulse(7.443,8.352,29.77,30.55,t)
	actor._guided_hand(0,target,palm.basis,Vector3(-.447,-1.,-.185),reach)
	var axis:=Vector3(.521,.843,-.022).normalized()
	var down:=Vector3(.093,-.038,-1.).slide(axis).normalized()
	var cup:=Basis(axis,down,axis.cross(down))
	var inner:Basis=actor._rot(-.117,.087,.039)
	var roll:=_pulse(7.526,8.497,29.832,31.328,t)
	var orient:=inner.slerp(cup,roll)
	var arm:Transform3D=actor.joint_frame("Forearm0")
	var actual:Transform3D=actor.joint_frame("Hand0")
	var hold:=_pulse(7.359,7.663,31.282,31.712,t)
	if hold<1.:orient=actual.basis.orthonormalized().slerp(orient,hold)
	actor._bone("Hand0",arm.basis.transposed()*orient)
	actor._digits(0,lerpf(actor._left_grip,.198,reach)-.083*lift)

func _support(i:int,actor,t:float)->void:
	# The outer glove sits just above the elbow seam. Narrow to clear the
	# bronze shoe of the bell hatch, then drift back to the corridor centre.
	var z:=_link(t)
	var entrance:=_pulse(.78,1.24,2.354,3.582,z)
	if entrance>.0:
		actor.global_position-=_lock.global_basis.x*(.029*entrance)
	var palm:Transform3D=actor.joint_frame("Hand0")
	if i==1:
		var lift:=_pulse(7.487,8.139,8.321,8.737,t)
		actor._guided_hand(0,Vector3(-.414,1.472,-.364),actor._rot(.94,-.162,.204),Vector3(-.959,-.438,.188),lift)
		palm=actor.joint_frame("Hand0")
		var brace:=_pulse(8.357,8.75,29.69,30.441,t)
		actor._guided_hand(0,palm.origin+Vector3(.009,-.004,-.012),palm.basis,Vector3(-.937,-.877,.219),brace)
		var tuck:=_pulse(8.844,9.878,11.487,13.094,t)
		actor._guided_hand(1,Vector3(.132,.947,-.268),actor._rot(.917,-.613,.356),Vector3(.38,-1.,.121),tuck)
	else:
		_underarm(actor,t,palm)

func _character(i:int,actor,t:float,clock:float)->void:
	# Reactions to the same three sills are intentionally staggered. A final
	# silent glance passes from right to left across the aisle in H6.
	var z:=_line(i,t)-(.801 if i==1 else .0)
	var duck:=_pulse(.66,1.27,1.863,2.711,z)
	var look:=_pulse(3.261,3.986,4.591,5.406,z)+.78*_pulse(9.788,10.435,10.928,11.775,z)
	if i==1:_favour_left(actor,t)
	if i<2 and t>=7.34 and t<31.72:_support(i,actor,t)
	if t>=_rise_end(i):
		var active:=smoothstep(9.21,10.14,t) if i<2 else 1.
		_twist(actor,"Head",Vector3(-.243*duck-.173*look,.024*sin(1.23*t)*duck,.018*duck)*active)
	var seated:=smoothstep(_arrivals[i]-.126,_arrivals[i]+1.246,t)
	match i:
		0:
			var check:=_pulse(16.447,17.633,18.078,19.315,t)
			check+=_pulse(29.438,30.489,31.325,32.613,t)
			var trust:=_pulse(39.346,40.461,41.627,42.805,t)
			_twist(actor,"Head",Vector3(-.081,1.029,.067)*check+Vector3(.037,-.511,.063)*trust)
			var count:=_pulse(50.439,51.677,52.732,53.693,t)
			var exhale:=_pulse(53.393,54.296,54.55,55.693,t)
			_twist(actor,"Head",Vector3(.057+.183*count-.283*exhale,-.856*count,.071*count+.031*exhale)*seated)
			_twist(actor,"Chest",Vector3(-.051*exhale,-.112*count,.0)*seated)
		1:
			var reply:=_pulse(5.233,5.898,6.261,6.914,t)
			_twist(actor,"Head",Vector3(.085,.622,-.088)*reply)
			var step:=fposmod(_line(i,t)/LINKED_STEP,1.)
			var pain:=_pulse(.002,.207,.261,.483,step)*_pulse(9.728,10.496,29.422,31.625,t)
			var answer:=_pulse(29.583,30.603,31.382,32.57,t)
			_twist(actor,"Head",Vector3(-.123,.045,-.023)*pain+Vector3(.224,-.361,-.087)*answer)
			var lift:=_pulse(46.157,47.692,51.139,54.867,t)
			_twist(actor,"Head",Vector3(.259,.341,-.045)*lift)
			var recover:=smoothstep(46.587,47.953,t)
			actor._guided_hand(1,Vector3(.164,.709+.004*sin(1.474*clock),-.374),
				actor._rot(.97,.473,-.415),Vector3(.37,-1.,.194),recover,Vector3(.046,.082,-.145))
			var stretch:=smoothstep(45.972,47.134,t)
			if stretch>.0:
				var hips:Transform3D=actor.joint_frame("Hips")
				var foot:Vector3=actor._seat_foot(0,true)+Vector3(-.019,.0,-.168)*stretch
				foot.y+=.022*sin(stretch*PI)
				actor._ik(0,hips.basis,actor._at.Hips,hips.origin-actor._at.Hips,foot,actor._rot(.0,-.044+.199*stretch),Vector3.FORWARD-Vector3.RIGHT*.048)
		2:
			var release:=_pulse(10.103,10.545,11.424,12.152,t)
			actor._guided_hand(1,Vector3(.162,.88,-.236),actor._rot(.949,-.176,-.13),Vector3(.222,-1.,.301),release)
			var protect:=_pulse(13.162,14.472,19.485,21.124,t)
			actor._guided_hand(1,Vector3(.161,1.261,-.279),actor._rot(2.101,-.372,.279),Vector3(.474,-1.,.277),protect,Vector3(.083,.0,-.054))
			_twist(actor,"Head",Vector3(-.091,-.224,.061)*protect)
		3:
			var watch:=_pulse(17.034,18.485,19.221,20.665,t)
			_twist(actor,"Head",Vector3(.016,-1.013,.026)*watch)
			_twist(actor,"Head",Vector3(-.232,.241,.059)*seated)
			var behind:=_pulse(34.231,35.135,35.605,36.697,t)
			_twist(actor,"Chest",Vector3(.036,-.245,.007)*behind)
			_twist(actor,"Head",Vector3(-.093,-.903,.074)*behind)
		4:
			var guard:=_pulse(20.181,21.331,25.614,27.425,t)
			actor._guided_hand(0,Vector3(-.159,1.118+.009*sin(clock*2.17),-.237),actor._rot(1.788,.517,.098),Vector3(-.315,-1.,.229),guard,Vector3(-.048,.0,-.026))
			_twist(actor,"Head",Vector3(-.29,.191,-.047)*guard)
			var nod:=_pulse(35.367,35.998,36.075,36.791,t)
			_twist(actor,"Head",Vector3(-.364,-.122,.013)*nod)
		5:
			# Draw in the right boot while the injured passenger passes seat six.
			var tuck:=_pulse(7.141,7.957,11.74,12.369,t)
			if tuck>.0:
				var hips:Transform3D=actor.joint_frame("Hips")
				var foot:Vector3=actor._seat_foot(1,true)
				foot+=Vector3(-.052,.0,.119)*tuck+U*(.031*sin(PI*tuck))
				actor._ik(1,hips.basis,actor._at.Hips,hips.origin-actor._at.Hips,foot,actor._rot(.0,.044+.129*tuck),Vector3.FORWARD+Vector3.RIGHT*.019)
			var glance:=_pulse(22.853,23.518,24.165,25.701,t)
			_twist(actor,"Chest",Vector3(.056,.299,.0)*glance)
			_twist(actor,"Head",Vector3(.027,1.015,.061)*glance)
			_twist(actor,"Head",Vector3(.212,-.113,-.041)*seated)

func _help_rise(t:float)->void:
	# The seated diver pushes through the rail. The pilot catches the upper
	# sleeve before the injured foot takes weight, then clears the turn.
	var hold:=_pulse(4.023,4.737,5.598,6.177,t)
	if hold<=.0:return
	var lead=_people[0]
	var other=_people[1]
	var local:Transform3D=lead.global_transform.affine_inverse()*_lock.global_transform
	var frame:Transform3D=_lock.global_transform.affine_inverse()*other.global_transform
	var high:Vector3=frame*other.anchor("Arm0")
	var low:Vector3=frame*other.anchor("Forearm0")
	var wrist:=high.lerp(low,.139)+Vector3(.05,.114,.103)
	var x:=Vector3(.0,.748,.651).normalized()
	var y:=Vector3(.977,.112,-.108).slide(x).normalized()
	var press:=Basis(x,y,x.cross(y))
	var bend:=Vector3(.677,-.411,.91)
	var from:Transform3D=lead.joint_frame("Hand1")
	var axis:=Basis(U,.786)
	var grip:=axis.slerp(press,_pulse(4.047,4.702,5.604,6.085,t))
	var edge:=_pulse(4.023,4.464,5.925,6.177,t)
	var desired:Basis=from.basis.orthonormalized().slerp((local.basis*grip).orthonormalized(),edge)
	lead._guided_hand(1,local*wrist,from.basis,local.basis*bend,hold,local.basis*Vector3(.066,.113,.066))
	var forearm:Transform3D=lead.joint_frame("Forearm1")
	lead._bone("Hand1",forearm.basis.transposed()*desired)
	lead._digits(1,lerpf(lead._right_grip,.286,hold))

func pose(t:float,seconds:float)->void:
	t=clampf(t,.0,END)
	_ward.pose(seconds)
	for i in 6:
		var actor=_people[i]
		# Restore unit scale before IK. Interpolating a series of already blended
		# bases accumulates round-off on the hands after long reverse scrubs.
		actor._skeleton.reset_bone_poses()
		actor._last_grip=Vector2(-1.,-1.)
		var arrival:float=t-(ENTER+DELAY[i])
		var rise:=_rise_end(i)
		if t<rise:
			_unstrap(i,actor,t,seconds)
		else:
			_pod.set_seat(i+1,smoothstep(rise+.133,rise+1.195,t),1.)
			if t<_finish(i):
				_turn(i,actor,t,seconds)
			elif arrival<.0:
				var z:=_line(i,t)
				var phase:=fposmod(z/(LINKED_STEP if i<2 else NORMAL_STEP),1.)
				_ward.pose_approach(_lock,actor,_column(i),z,phase,seconds,PACE)
			else:
				_ward.pose_passenger(actor,i+1,arrival,seconds,_column(i),PACE)
		if arrival<.0:_ward.clear_feet(i+1)
		_ward.set_station(i+1,t>=_arrivals[i])
		_character(i,actor,t,seconds)
	_help_rise(t)

# Each cut is an editorial boundary only. Nothing in pose() branches on it.
const CUTS:=[.0,1.59,2.683,4.46,6.52,8.156,9.91,12.551,15.233,16.923,19.561,
	22.147,24.614,26.792,29.698,32.363,34.213,36.551,38.515,40.834,43.124,
	45.771,48.143,50.418,52.271,END]

func shot_at(t:float)->int:
	for j in CUTS.size()-1:
		if t<CUTS[j+1]:return j
	return CUTS.size()-2

func _take(t:float,k:int)->Array:
	var q:=clampf((t-CUTS[k])/(CUTS[k+1]-CUTS[k]),.0,1.)
	var ease:=smoothstep(.0,1.,q)
	var u:=lerpf(q,ease,.32)
	var z:=_line(0,t)
	var home:=""
	var number:=1
	# Every mark is in the station frame, in metres. z tracks the pair.
	match k:
		0:
			return [Vector3(-.311+.072*u,1.194,.208+.129*u),Vector3(.718,1.192,.122+.111*u),49.,.044]
		1:
			var seat:=Transform3D(_start[0].basis,_start[0].origin+_start[0].basis.z*.297)
			return [seat*Vector3(-.295+.081*u,.958-.056*u,-.694),seat*Vector3(.028,.679,-.164),36.8,.084]
		2:
			var y:=smoothstep(2.531,4.188,t)
			return [Vector3(-.384,1.157+.239*u,.493+.164*u),Vector3(.676-.167*u,1.136+.446*y,.309),48.,.041]
		3:
			var y:=smoothstep(4.372,6.087,t)
			return [Vector3(-.546,1.649-.116*u,.006-.141*u),Vector3(.711-.148*y,1.222+.263*y,.132),49.6,.049]
		4:
			return [Vector3(-.771,1.517,.211+.219*u),Vector3(.153-.151*ease,1.515,.341),58.1,.061]
		5:
			return [Vector3(.917+.12*u,1.365,.047+.105*u),Vector3(.32,1.268,.341+.09*u),47.8,.072]
		6:
			return [Vector3(-.331-.233*u,1.542-.139*u,3.434+.586*u),Vector3(.028,1.266+.207*u,z+.163),47.,.053]
		7:
			return [Vector3(-.703+.308*u,1.511,3.083+.514*u),Vector3(.014,1.389,_line(2,t)),45.,.027]
		8:
			return [Vector3(.859,.337,3.311+.751*u),Vector3(.035,.263,z-.591),46.3,.031]
		9:
			return [Vector3(.817+.136*u,1.473+.112*u,z+.821),Vector3(.177,1.444,z-.286),50.,.059]
		10:
			return [Vector3(-1.979,1.465,7.784+.158*u),Vector3(.141,1.321,7.871),47.,.029]
		11:
			return [Vector3(-.53,1.471,4.257+.59*u),Vector3(.022,1.398,_line(5,t)),46.,.061]
		12:
			return [Vector3(.459-.23*u,1.338,14.099+.486*u),Vector3(-.097,1.343,z-.239),43.,.036]
		13:
			return [Vector3(1.068+.196*u,1.351-.041*u,z-.438),Vector3(.236,1.293,z-.401),43.4,.064]
		14:
			return [Vector3(.848+.261*u,1.483,z+.977),Vector3(.062,1.503,z-.291),46.,.041]
		15:
			home="station"
		16:
			var turn:=smoothstep(.324,.927,q)
			return [Vector3(-.931+.096*u,1.637-.214*u,15.268+.276*u),
				Vector3(.046,1.558-.146*turn,_line(3,t)-.366-1.153*turn),52.7,.048]
		17:
			home="window"
		18:
			home="turn"
		19:
			home="together"
		20:
			home="settle"
		21:
			home="face"
			number=2
		22:
			return [Vector3(.138-.213*u,1.443+.326*u,15.024-.817*u),Vector3(.0,1.079,18.865+.538*u),61.,.022]
		23:
			home="roll"
		_:
			home="face"
	var unit:Transform3D=_ward.camera_transform(home,number,u)
	var gap:float=_ward.camera_focus(home,number,u)
	var fov:float=_ward.camera_fov(home)
	if k==18:unit.basis=unit.basis*Basis(Vector3.RIGHT,.056)
	if k==20:fov=54.
	var blur:=.067 if home in ["roll","face"] else .034
	return [unit.origin,unit.origin-unit.basis.z*gap,fov,blur]

func _frames(t:float)->Array:
	var k:=shot_at(t)
	var mark:=_take(t,k)
	var now:=t+.811*k
	var damp:float=(1.-smoothstep(54.393,END,t))*(.61 if k in [1,5,21,23,24] else 1.)
	var eye:Vector3=mark[0]
	var aim:Vector3=mark[1]
	var gap:=eye.distance_to(aim)
	var offset:=Vector3(.007*sin(now*1.91)+.002*sin(now*5.743),
			.009*sin(now*2.311)+.0017*sin(now*9.51),.005*cos(now*2.714))*damp
	var hand:=Vector3(.0021*cos(now*5.03),.0026*sin(now*3.91)+.0007*cos(now*12.63),.0046*sin(now*1.327))*damp
	var frame:=Basis.looking_at(aim-eye,U)*Basis.from_euler(hand)
	return [Transform3D(frame,eye+frame*offset),gap,mark[2],mark[3]]

func apply_camera(lens:Camera3D,t:float,quality:int)->void:
	var take:=_frames(clampf(t,.0,END))
	var size:=lens.get_viewport().get_visible_rect().size
	var ratio:=clampf(size.x/maxf(size.y,1.),1.26,2.52)
	lens.global_transform=_lock.global_transform*take[0]
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.near=.013
	lens.far=94.
	lens.fov=rad_to_deg(2.*atan(tan(deg_to_rad(take[2]*.5))*(16./9.)/ratio))
	if _lens_fx==null:_lens_fx=CameraAttributesPractical.new()
	if lens.attributes!=_lens_fx:lens.attributes=_lens_fx
	var z:float=take[1]
	var dof:=quality>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	_lens_fx.dof_blur_near_enabled=dof
	_lens_fx.dof_blur_far_enabled=dof
	_lens_fx.dof_blur_near_distance=z*.687
	_lens_fx.dof_blur_near_transition=z*.594
	_lens_fx.dof_blur_far_distance=z*1.294
	_lens_fx.dof_blur_far_transition=z*.938
	_lens_fx.dof_blur_amount=take[3]
