extends "res://assets/machines/rig.gd"
## Polar-station story cast. The named crew use the same root, metres and walk phase as crew.
const ROLES := {"leah":1.42,"ada":1.42,"holt":1.42,"night":1.42}
const LABELS = preload("res://assets/machines/crew_ids.png")
const WATCH := [Color("bf4617"),Color("b98020"),Color("316b76"),Color("914432"),Color("77838a"),Color("6b7150")]
const KNOCK_DURATION := 2.4
const KNOCK_TIMES := [.68,1.12,1.56]
const DEFAULT_WALL := .525
var number := 0
var _left_grip := .0
var _right_grip := .0
var _release := .0
var _travel := Vector3.ZERO
var _last_grip := Vector2(-1.,-1.)

func equipment_types() -> Dictionary:
	return ROLES

func setup(machine_kind:String) -> void:
	var value := machine_kind.to_lower()
	number = 0
	if value.is_valid_int():
		number=clampi(value.to_int(),1,6)
		value="leah" if number==1 else "night"
	elif value=="leah":number=1
	elif value=="night":number=2
	_last_grip=Vector2(-1.,-1.)
	super.setup(value)
	if not _skeleton:return
	_metal.set_shader_parameter("cast_labels",LABELS)
	if number>0:
		var j:=number-1
		_metal.set_shader_parameter("number_offset",Vector2((j%4)*.25,floori(j*.25)*.125))
		if number>1:set_livery(WATCH[j])

func set_number(watch:int) -> void:
	watch=clampi(watch,1,6)
	if watch==number:return
	if kind!="night" or watch==1:
		setup(str(watch))
	else:
		number=watch
		var j:=number-1
		_metal.set_shader_parameter("number_offset",Vector2((j%4)*.25,floori(j*.25)*.125))
		set_livery(WATCH[j])

func grip_point(side:int) -> Vector3:
	return anchor("Palm0" if side<0 else "Palm1")

func knock_point() -> Vector3:
	if _holds_tool:return _utensil.transform*_utensil.weakspot()
	return anchor("Knuckle0")

func radio_position() -> Vector3:
	return anchor("Mic")

func rise_offset() -> Vector3:
	return _travel

func belt_release() -> float:
	return _release

func _pose_attachment(options:Dictionary) -> void:
	_crew()
	_travel=Vector3.ZERO
	_left_grip=.19+.093*_move
	_right_grip=.19+.089*_move
	if _state in ["prone","death","wave","console","listen"]:
		_left_grip=.104
		_right_grip=.095
	var crush:=1. if _state=="prone" else _drop
	_bone("Mic",Basis.IDENTITY,B*.023*crush)
	_release=clampf(options.get("belt_open",0.),.0,1.)
	_set_belt(_release,0.)
	_prepare_tool(options.get("spoon",false) or _state=="spoon")
	_story(options)
	if _holds_tool:_move_tool()
	if _state!="knock":_bone("Knuckle0",Basis.IDENTITY,Vector3(.043,-.003,-.001))
	if not _last_grip.is_equal_approx(Vector2(_left_grip,_right_grip)):
		_digits(0,_left_grip)
		_digits(1,_right_grip)
		_last_grip=Vector2(_left_grip,_right_grip)

func _digits(i:int, amount:float) -> void:
	var sign_x:=float(2*i-1)
	for j in 4:
		var key:=str(i)+str(j)
		var grip:=clampf(amount*(.953+.039*j),.0,1.)
		_bone("Digit"+key,_rot(.029*(j-1.5),0.,-sign_x*(.11+1.123*grip)))
		_bone("Curl"+key,_rot(0.,0.,-sign_x*(.151+1.417*grip)))
	_bone("Thumb"+str(i),_rot(-.143-.611*amount,sign_x*.44*amount,-sign_x*.14*amount))

func _set_belt(amount:float, push:float) -> void:
	for i in 2:
		var sign_x:=float(i*2-1)
		_bone("Belt"+str(i),_rot(-.079*amount,sign_x*.879*amount,.371*sign_x*amount),
			Vector3(.121*sign_x,-.018,.043)*amount+B*.015*(1. if _state=="prone" else _drop))
	_bone("Release",Basis.IDENTITY,B*.007*push)




const ASSIST_SEPARATION := .627
const ASSIST_STRIDE := .986
const CLIP_SECONDS := {"knock":KNOCK_DURATION,"radio":2.74,"unbuckle":2.96,"curl":3.41,"look":1.92,"assist":1.42,"turn":2.24}

func get_stride() -> float:
	return ASSIST_STRIDE if _state=="assist" else super.get_stride()

func joint_frame(key:String)->Transform3D:
	if not _mounts.has(key):return Transform3D.IDENTITY
	var frame:=_skeleton.get_bone_global_pose(_mounts[key])
	frame.basis=frame.basis*_back
	return frame

func _put(key:String,parent_name:String,point:Vector3,orientation:Basis)->void:
	var parent:=joint_frame(parent_name)
	var delta:Vector3=parent.affine_inverse()*point-(_at[key]-_at[parent_name])
	_bone(key,parent.basis.transposed()*orientation,delta)

func _guided_hand(i:int,point:Vector3,orientation:Basis,pole:Vector3,weight:=1.,arc:=Vector3.ZERO)->void:
	if weight<=.0:return
	var parent:=joint_frame("Chest")
	var frame:=parent.basis
	var delta:Vector3=parent.origin-_at.Chest
	var arm:=_legs[i+2]
	if weight<1.:
		var wrist:=joint_frame(arm.ankle)
		var shoulder:=anchor(arm.hip)
		var axis:=shoulder.direction_to(wrist.origin)
		var bend:=(anchor(arm.knee)-shoulder).slide(axis).normalized()
		point=wrist.origin.lerp(point,weight)+arc*sin(weight*PI)
		orientation=wrist.basis.slerp(orientation,weight)
		pole=bend.slerp(pole.normalized(),weight)
	_ik(i+2,frame,_at.Chest,delta,point,orientation,pole)

func _settle_feet(parent:Basis,delta:Vector3)->void:
	for i in 2:
		var s:=float(i*2-1)
		_ik(i,parent,_at.Hips,delta,_legs[i].c,_rot(0.,-.105*s),Vector3.FORWARD+R*.047*s)

func _story(options:Dictionary)->void:
	match _state:
		"knock","spoon":
			if _holds_tool:_spoon_tap(options)
			else:_knock(options)
		"sit":
			if options.get("cabin",false):
				_cabin_seated()
				_seat_character(options.get("seat_style",1))
		"radio":_radio()
		"unbuckle":_unbuckle(options)
		"curl":_curl()
		"look":_look(options)
		"assist":_assist(options)
		"turn":_turn_aboard(options)

func _knock(options:Dictionary)->void:
	var sec:=_phase*KNOCK_DURATION
	var wall:=clampf(options.get("door_distance",DEFAULT_WALL),.468,.559)
	var reach:=smoothstep(.033,.473,sec)*(1.-smoothstep(1.89,2.367,sec))
	var brace:=smoothstep(.0,.45,sec)*(1.-smoothstep(1.825,2.344,sec))
	var jab:=.0
	for beat:float in KNOCK_TIMES:
		var diff:=sec-beat
		var pulse:=pow(clampf((diff+.194)/.194,.0,1.),1.922)*(1.-smoothstep(.003,.167,diff))
		jab=maxf(jab,pulse)
	var shift:=Vector3(.013,-.023,-.068)*brace+Vector3(-.012,-.009,-.027)*jab
	_bone("Hips",Basis.IDENTITY,shift)
	_settle_feet(Basis.IDENTITY,shift)
	_bone("Chest",_rot(-.121*brace-.031*jab,-.169*reach+.037*jab,.059*reach))
	_bone("Head",_rot(.051*reach,.203*reach+.036*jab,.102*reach))
	# Off hand contacts the door on its middle knuckle. The other hand braces flat.
	var knuckle:=Vector3(-.222+.011*sin(sec*7.22),1.447+.018*cos(sec*5.53),-wall+.146*(1.-jab))
	var orient:=_rot(PI*.5-.292*(1.-jab),.114*(1.-jab),-.213*(1.-jab))
	var pad:=Vector3(.043,-.003,-.001)
	_bone("Knuckle0",Basis.IDENTITY,pad)
	var wrist:Vector3=knuckle-orient*(_at.Knuckle0-_at.Hand0+pad)
	_guided_hand(0,wrist,orient,Vector3(-.747,-1.,.491),reach,Vector3(-.096,.026,-.107))
	var right:=Vector3(.309,1.275,-wall+.063)
	_guided_hand(1,right,Basis(B,-U,R),Vector3(.603,-1.,.267),brace,Vector3(.059,0.,-.082))
	_left_grip=lerpf(_left_grip,.987,reach)
	_right_grip=lerpf(_right_grip,.043,brace)

func _radio()->void:
	var hold:=smoothstep(.013,.208,_phase)*(1.-smoothstep(.827,.985,_phase))
	var lift:=smoothstep(.225,.402,_phase)*(1.-smoothstep(.636,.811,_phase))
	var talk:=lift*sin(_time*11.932)
	_bone("Chest",_rot(-.028*hold,.085*hold,-.045*lift))
	_bone("Head",_rot(-.107*hold+.028*talk,-.167*hold,.066*lift))
	var home:=joint_frame("Mic")
	var receiver:=Vector3(.119,1.545+.007*talk,-.337)
	var at:=home.origin.lerp(receiver,lift)+Vector3(.054,.032,-.071)*sin(lift*PI)
	var face:=home.basis.slerp(_rot(-.101,.291,.132),lift)
	_put("Mic","Chest",at,face)
	# A gloved power grip rolls from the outer case edge onto the push-to-talk switch.
	var wrist:=at+face*Vector3(.018,-.032,-.077)
	var palm:=Basis(-B,R,-U)
	_guided_hand(1,wrist,face*palm,Vector3(.914,-.86,-.557),hold,Vector3(.132,-.018,-.117))
	_right_grip=lerpf(_right_grip,.839+.012*talk,smoothstep(.112,.226,_phase)*(1.-smoothstep(.787,.915,_phase)))

func _unbuckle(options:Dictionary)->void:
	var t:=_phase
	var release:=smoothstep(.284,.407,t)
	var reach:=smoothstep(.025,.221,t)*(1.-smoothstep(.352,.543,t))
	var push:=smoothstep(.212,.26,t)*(1.-smoothstep(.27,.317,t))
	var rise:=smoothstep(.547,.922,t)
	var seated:=1.-rise
	var forward:=sin(smoothstep(.346,.933,t)*PI)
	var root:=_rot(-.084*forward)
	var shift:=smoothstep(.382,.854,t)
	_travel=-B*.297*shift
	var step:=Vector3.ZERO if options.get("in_place",false) else _travel
	var offset:=Vector3(.0,-.386*seated-.017*forward,-.061*forward)+step
	_bone("Hips",root,offset)
	_bone("Chest",_rot(-.063*seated-.132*reach-.396*forward,.071*reach,.021*forward))
	_bone("Head",_rot(-.047*seated-.51*reach+.207*forward,-.071*reach,.014*forward))
	_release=release
	_set_belt(release,push)
	for i in 2:
		var s:=float(2*i-1)
		var tuck:=smoothstep(.272+.136*i,.497+.136*i,t)
		var compact:bool=options.get("cabin",false)
		var foot:=_seat_foot(i,compact).lerp(_legs[i].c-B*.297,tuck)+step-_travel
		foot.y+=.034*sin(tuck*PI)
		_ik(i,root,_at.Hips,offset,foot,_rot(-.165*sin(tuck*PI),s*lerpf(.044 if compact else -.105,-.105,tuck)),Vector3.FORWARD+R*.047*s)
		var k:=str(i)
		var rest:=1.-smoothstep(.618,.924,t)
		_bone("Arm"+k,_rot(.453*rest,.221*rest*s,(-.084-.096*rest+.408*forward)*s))
		_bone("Forearm"+k,_rot(.69*rest-.202*forward))
		_bone("Hand"+k,_rot(-.117-.443*rest,(-.087+.267*rest)*s))
	# Press, part the tongue, move the hand clear, then transfer weight to the feet.
	var latch:=anchor("Release")
	var palm:=Basis(-B,R,-U)
	var wrist:=latch+Vector3(.126,-.029,-.101+.015*push)
	_guided_hand(1,wrist,palm,Vector3(.821,-.547,.481),reach,Vector3(.071,.069,-.052))
	_right_grip=lerpf(_right_grip,.429,reach)
	_left_grip=lerpf(_left_grip,.162,seated)
	if options.get("cabin",false):
		var rail:=smoothstep(.35,.531,t)*(1.-smoothstep(.774,.945,t))
		var lift:=smoothstep(.667,.884,t)
		for i in 2:
			var s:=float(i*2-1)
			var hold:=Vector3(.286*s,.621,-.066).lerp(Vector3(.328*s,.854,-.229),lift)
			_guided_hand(i,hold+step-_travel if options.get("in_place",false) else hold,_rot(.824-.78*lift,.066*s,-.063*s),Vector3(.379*s,.14,1.),rail,Vector3(.011*s,.022,.019))
		_left_grip=lerpf(_left_grip,.44,rail)
		_right_grip=lerpf(_right_grip,.43,rail)

func _curl()->void:
	# Sitting on the deck, shoulders close over the knees with two uneven breathing cycles.
	var breath:=.5+.5*sin(_time*2.677+.31*sin(_time*3.413))
	var shake:=sin(_time*18.7)*.003
	var root:=_rot(.098,-.031,.029)
	var offset:=Vector3(.012,-.766,.069)
	_bone("Hips",root,offset)
	_bone("Chest",_rot(-.443-.108*breath,.117,.105+shake),U*(.009*breath))
	_bone("Head",_rot(-.387+.051*breath,-.229,.158+shake))
	for i in 2:
		var s:=float(i*2-1)
		var foot:=Vector3(.159*s,.109,-.388-.087*i)
		_ik(i,root,_at.Hips,offset,foot,_rot(.043,-s*.153),Vector3(.13*s,1.,-.112))
		var knee:=anchor("Shin"+str(i))
		var target:=knee+Vector3(.089*s,.021+.022*breath,-.153)
		var hand:=Basis(R*.445-B*.893*s,R*s*.893+B*.445,-U).orthonormalized()
		_guided_hand(i,target,hand,Vector3(s*.79,-.71,.059))
	_left_grip=.217
	_right_grip=.213

func _look(options:Dictionary)->void:
	var amount:=smoothstep(.024,.389,_phase)
	if options.get("return_gaze",true):
		amount*=1.-smoothstep(.694,1.,_phase)
	var yaw:=clampf(options.get("look_yaw",.956),-1.39,1.39)
	var pitch:=_pitch
	if options.has("look_target"):
		var direction:Vector3=options.look_target-anchor("Head")
		yaw=clampf(atan2(-direction.x,-direction.z),-1.39,1.39)
		pitch=asin(clampf(direction.normalized().y,-.96,.96))
	var chest:=smoothstep(.147,.531,_phase)*amount
	var tilt:=sin(_time*2.1)*.014
	_bone("Chest",_rot(tilt,yaw*.289*chest,.0))
	_bone("Head",_rot(clampf(pitch,-.527,.464)*amount+.035*sin(_phase*TAU*2.)*amount,yaw*(amount-.289*chest),-.065*yaw*amount))

func _assist(options:Dictionary)->void:
	# Both roots face -Z. The supported person travels on the helper's -X side.
	var injured:bool=options.get("assisted",false)
	var s:=1. if injured else -1.
	var move:=smoothstep(.0,.23,_speed)
	var gait:=sin(TAU*_phase)
	var sway:=.027*gait*move
	var distance:=clampf(options.get("separation",ASSIST_SEPARATION),.542,.635)
	var dip:=.028*absf(cos(_phase*TAU))*move
	var sink:=-.089 if injured else -.042
	var offset:=Vector3(sway+.019*s,sink-dip,.009)
	var main:=_rot(-.058 if injured else -.026,.025*gait*move,-s*.069)
	_bone("Hips",main,offset)
	_bone("Chest",_rot(-.097 if injured else -.028,-.042*s,-s*.091))
	_bone("Head",_rot(-.23 if injured else -.063,.275*s+.092*s*gait,.084*s))
	_move=move
	for i in 2:
		var x:=float(2*i-1)
		var travel:=_step(_phase+.5*i,.088 if injured else .115,.617)
		var foot:Vector3=_legs[i].c+travel
		foot.x+=.009*s+.011*x
		_ik(i,main,_at.Hips,offset,foot,_rot(-travel.y*.81,-.086*x),Vector3.FORWARD+R*.039*x)
	if options.get("column",false):
		_single_file(injured,sway,dip,gait)
		return
	if injured:
		var hand:=Vector3(distance-.144+sway,1.369-dip,-.131)
		_guided_hand(1,hand,_rot(.33,.07,.128),Vector3(.38,.9,.035))
		_bone("Arm0",_rot(.183*gait*move,-.106,.107))
		_bone("Forearm0",_rot(.46))
		_right_grip=.51
	else:
		var hand:=Vector3(-distance+.167+sway,1.156-dip,.399)
		_guided_hand(0,hand,Basis(-B,R,-U),Vector3(-.361,.021,.936))
		_bone("Arm1",_rot(-.242*gait*move,.084,-.104))
		_bone("Forearm1",_rot(.233))
		_left_grip=.247

## Cabin performance modes keep the original crew API and the normal bare-handed clip.
const SPOON = preload("res://assets/machines/spoon.gd")
const WINDOW_REACH := .568
const TOOL_GRIP := Vector3(.0358,-.067,-.005)
const TOOL_ROLL := .47
const COLUMN_OFFSET := Vector3(.038,0.,.801)
var _utensil
var _holds_tool:=false
func spoon_frame()->Transform3D:
	var frame:=joint_frame("Hand0")
	return frame*Transform3D(Basis(B,TOOL_ROLL),TOOL_GRIP)

func _prepare_tool(enabled:bool)->void:
	_holds_tool=enabled
	if enabled and not _utensil:
		_utensil=SPOON.new()
		_utensil.name="MessSpoon"
		add_child(_utensil)
		_utensil.setup("spoon")
	if _utensil:_utensil.visible=enabled

func _move_tool()->void:
	_left_grip=.967
	var frame:=spoon_frame()
	frame.origin-=frame.basis*_utensil.muzzle()
	_utensil.transform=frame

func _spoon_tap(options:Dictionary)->void:
	var sec:=_phase*KNOCK_DURATION
	var wall:=clampf(options.get("door_distance",WINDOW_REACH),.501,.601)
	var rim:=clampf(options.get("rim_depth",.041),0.,.118)
	var brace:=smoothstep(.0,.428,sec)*(1.-smoothstep(1.855,2.311,sec))
	var reach:=smoothstep(.043,.477,sec)*(1.-smoothstep(1.912,2.356,sec))
	var jab:=.0
	for beat:float in KNOCK_TIMES:
		var diff:=sec-beat
		var pulse:=pow(clampf((diff+.177)/.177,.0,1.),1.78)*(1.-smoothstep(.001,.177,diff))
		jab=maxf(jab,pulse)
	var shift:=Vector3(.017,-.043,-.066)*brace+Vector3(-.008,-.006,-.016)*jab
	_bone("Hips",Basis.IDENTITY,shift)
	_settle_feet(Basis.IDENTITY,shift)
	_bone("Chest",_rot(-.141*brace-.018*jab,-.139*reach+.047*jab,.057*reach))
	_bone("Head",_rot(-.087*reach+.024*jab,.254*reach-.014*jab,.096*reach))
	var aim:=Vector3(-.146+.011*sin(sec*7.22),1.382+.018*cos(sec*5.53),-wall+.124*(1.-jab))
	var orient:=_rot(.77+.41*(1.-jab),.132*(1.-jab),-.14*(1.-jab))
	var offset:Vector3=TOOL_GRIP+Basis(B,TOOL_ROLL)*_utensil.grip_to_tip()
	var wrist:=aim-orient*offset
	_guided_hand(0,wrist,orient,Vector3(-.748,-1.,.571),reach,Vector3(-.118,.032,-.133))
	var support:=Vector3(options.get("brace_x",.369),1.246,-wall+rim+.063)
	_guided_hand(1,support,Basis(B,-U,R),Vector3(.611,-1.,.268),brace,Vector3(.061,0.,-.097))
	_right_grip=lerpf(_right_grip,.043,brace)

func _seat_foot(i:int,compact:bool)->Vector3:
	var s:=float(2*i-1)
	if compact:return Vector3(.128*s,.104,-.337+s*.013)
	return Vector3(.166*s,.104,-.442+s*.053)

func _cabin_seated()->void:
	for i in 2:
		var s:=float(2*i-1)
		_ik(i,Basis.IDENTITY,_at.Hips,anchor("Hips")-_at.Hips,_seat_foot(i,true),
			_rot(.0,.044*s),Vector3.FORWARD+R*.018*s)

func _seat_character(place:int)->void:
	if place<2 or place>6:return
	var p:=place-2
	var breath:=sin(_time*(1.22+.218*p)+1.76*p)
	var flutter:=sin(_time*2.71+.86*p)
	var pitch:float=[-.142,-.406,.104,-.222,-.147][p]
	var yaw:float=[-.327,.036,-.417,.28,.116][p]
	var lean:float=[-.093,-.18,-.085,-.135,-.089][p]
	var tilt:float=[.063,-.093,-.048,.023,.066][p]
	_bone("Chest",_rot(lean+.019*breath,.063*yaw,tilt*.41),U*(.0042*breath))
	_bone("Head",_rot(pitch+.026*breath,yaw+.049*flutter,tilt+.021*breath))
	match place:
		2:
			_guided_hand(1,Vector3(.181,1.031+.004*flutter,-.16),_rot(2.43,-.511,.18),
				Vector3(.24,-1.,.511))
			_right_grip=.521
		3:
			for i in 2:
				var s:=float(i*2-1)
				var target:=Vector3(.082*s,.699-.021*s+.005*breath,-.418)
				_guided_hand(i,target,_rot(.67,.788*s,-.303*s),Vector3(.34*s,-.71,.43))
			_left_grip=.643
			_right_grip=.33
		4:
			_guided_hand(0,Vector3(-.161,.821+.012*breath,-.233),_rot(1.73,.26,-.833),Vector3(-.254,-1.,-.411))
			_left_grip=.641
		5:
			_guided_hand(1,Vector3(.197,.699+.009*breath,-.357),_rot(1.193,.673,-.516),Vector3(.267,-1.,.84))
			_right_grip=.147
		6:
			_guided_hand(0,Vector3(.001,.784+.006*breath,-.329),_rot(.073,-.05,-1.31),Vector3(-.39,-.791,.43))
			_guided_hand(1,Vector3(.073,.739+.006*breath,-.387),_rot(.739,.293,-.476),Vector3(.217,-1.,.52))
			_right_grip=.381
			_left_grip=.42

## Actor-local swing-foot targets are supplied by the transfer bell. Between
## steps a planted sole keeps its previous world frame while the body turns.
func _turn_aboard(options:Dictionary)->void:
	var t:=_phase
	var lead:=smoothstep(.0,.227,t)*(1.-smoothstep(.711,.978,t))
	var active:=smoothstep(.115,.313,t)*(1.-smoothstep(.807,1.,t))
	var weight:=sin(t*5.*TAU)*.018*active
	var delta:=Vector3(weight,-.052*active-.013*absf(sin(5.*PI*t))*active,.0)
	var hips:=_rot(-.032*active,.011*weight,weight*.657)
	_bone("Hips",hips,delta)
	_bone("Chest",_rot(-.051*active,-.243*lead,.024*active))
	_bone("Head",_rot(-.171*lead,-.411*lead,-.044*lead))
	var feet:Array=options.get("steps",[Transform3D.IDENTITY,Transform3D.IDENTITY])
	for i in 2:
		var key:=str(i)
		var side:=float(i*2-1)
		var frame:Transform3D=feet[i]
		var foot:Vector3=frame*_legs[i].c
		var sole:=frame.basis*_rot(-frame.origin.y*.698,-side*.105)
		var pole:=Basis.IDENTITY.slerp(frame.basis,.53)*Vector3.FORWARD+R*side*.037
		_ik(i,hips,_at.Hips,delta,foot,sole,pole)
		_bone("Arm"+key,_rot(.019*active,-side*.019,-.084*side))
		_bone("Forearm"+key,_rot(.039*active))
		_bone("Hand"+key,_rot(-.117,-side*.087))
	# Keep the wrists away from the neighbouring oxygen racks.
	var left:=smoothstep(.0,.232,t)*(1.-smoothstep(.809,1.,t))
	var right:=smoothstep(.041,.31,t)*(1.-smoothstep(.761,.969,t))
	_guided_hand(0,Vector3(-.177,.935+.057*active,-.281),_rot(.619,.158,-.137),Vector3(-.409,-1.,.127),left,Vector3(-.011,.0,-.053))
	_guided_hand(1,Vector3(.186,.98,-.258),_rot(.741,.235,-.318),Vector3(.341,-1.,.327),right,Vector3(.027,.033,-.057))
	_right_grip=lerpf(_right_grip,.417,right)

func _single_file(injured:bool,sway:float,dip:float,gait:float)->void:
	# The following passenger rests an arm on the leading rescuer's shoulder.
	# The rescuer reaches back underneath that forearm to guide the wrist.
	if injured:
		var target:=Vector3(-.222+sway,1.387-dip,.236)-COLUMN_OFFSET
		_guided_hand(0,target,_rot(.768,.098,.211),Vector3(-.24,-1.,.15))
		_left_grip=.39
	else:
		var target:=Vector3(-.344+sway,1.104-dip,.477)
		_guided_hand(0,target,_rot(-.511,1.173,-1.887),Vector3(-.147,-1.,-.185))
		_left_grip=.344
	_bone("Arm1",_rot(-.184*gait*_move,.116,-.076))
	_bone("Forearm1",_rot(.32))













