extends RefCounted
## The recording room and foreman's hall use the same rigs as their playable scenes.
const Performer=preload("res://assets/machines/performance.gd")
const Blanking=preload("res://cinema/grind.gd")
const F17=preload("res://world/f17.gd")
const Part=preload("res://world/blank.gd")
const Cassette=preload("res://assets/equipment/prop_cassette.glb")
const Meter=preload("res://story/meters.gd")
var r
var f
var g:F17
var stamp:Blanking
var actor:Performer
var level:=.0
var t:=.0
var clip:=""
var lamp:OmniLight3D
var tape:Node3D
var curve:=PackedByteArray()
var memory:Dictionary
var room:=Transform3D.IDENTITY
var active:=false
var park:=Transform3D.IDENTITY
const VOICE:="holt_log1_1"

func prepare(reel)->void:
	r=reel
	f=r.field
	g=f.hammer
	clip=r.clip
	level=f.sector_seconds
	r.blackout=.503
	r.tail=.444
	match clip:
		"last_stand":
			r.duration=16.73
			r.beats=[[4.213,"station_winter_2"]]
			r.fx_chain([[.124,"creak",-12.,.657],[2.393,"plate",-15.,.673],[3.87,"relay",-11.,.813],[6.892,"link_low",-14.,.753],[8.136,"hinge",-17.,.739],
				[10.524,"gate_on",-10.,.728],[12.365,"clicker",-11.,.961],[14.69,"relay",-12.,1.307],[15.14,"link",-15.,1.277]])
		"press":
			r.duration=24.21
			r.music="score_convoy"
			r.blackout=.298
			r.tail=.132
			stamp=Blanking.new()
			r.add_child(stamp)
			stamp.setup(Part.LOC,r.quality==0,g.gentle)
			var p:Vector3=f.player.global_position
			if p.z>25.42 or absf(p.x)>4.1:p=Vector3(.144,.011,19.92)
			var frame:=Transform3D(Basis.IDENTITY,p)
			frame=frame.looking_at(Vector3(-.611,p.y,-6.81))
			_actor("song",frame)
			r.fx_chain([[.183,"boot_5",-9.,.744],[.488,"boot_3",-11.,.761],[1.548,"gate_on",-8.,.791],[2.728,"creak",-9.,.721],
				[3.699,"relay",-9.,.659],[4.391,"link_low",-9.,.614],[5.425,"ignition",-8.,.566],[6.108,"plate",-10.,.834],
				[7.122,"creak",-9.,.586],[7.849,"gate_off",-8.,.754],[8.267,"bolt",-8.,.779],[8.397,"plate",-8.,.871],
				[9.547,"gate_on",-11.,.854],[10.887,"clicker",-8.,.641],[11.486,"relay",-8.,.854],[11.758,"link",-9.,.637],
				[12.012,"creak",-8.,.798],[12.691,"bolt",-9.,.667],[12.946,"ignition",-8.,.658],[13.038,"gate_off",-9.,.512],
				[13.646,"spray",-9.,.761],[13.886,"hinge",-8.,.679],[14.105,"plate",-6.,.608],[14.193,"bolt",-2.,.546],
				[14.248,"plate",-3.,.729],[14.291,"surge",-10.,.669],[14.37,"jangle",-6.,.736],[14.81,"bolt",-11.,.854],
				[15.275,"plate",-11.,1.476],[15.627,"creak",-9.,.681],[16.396,"gate_on",-10.,.793],[17.229,"spray",-9.,1.017],
				[17.489,"clicker",-10.,.976],[18.872,"link",-13.,.976],[20.441,"link",-13.,1.213],[21.867,"plate",-10.,.617],
				[22.058,"link",-12.,1.358],[23.221,"creak",-13.,.746]])
		"trace":
			r.duration=24.545
			r.blackout=.948
			r.tail=.614
			r.beats=[[6.427,VOICE]]
			_actor("holt",Transform3D(Basis.IDENTITY,Vector3(3.231,.006,-14.414)))
			park=Performer.parked_item("cassette",1,.76285,-.546)
			tape=Cassette.instantiate()
			r.add_child(tape)
			tape.global_transform=actor.global_transform*park
			var system=f.recorder
			memory=system.hardware.snapshot()
			room=system.global_transform
			curve=Marshalls.base64_to_raw(Meter.DATA[VOICE].env)
			lamp.light_energy=.977
			lamp.position=Vector3(-.261,1.756,-1.115)
			lamp.light_color=Color("ffd1a3")
			lamp.omni_range=3.37
			r.fx_chain([[.476,"creak",-15.,.651],[2.63,"plate",-17.,.799],[4.106,"clicker",-11.,.926],[5.876,"link_low",-15.,.865],
				[6.091,"relay",-14.,1.341],[10.929,"clicker",-11.,.961],[12.287,"boot_10",-18.,.864],[13.001,"tap_10",-16.,1.331],
				[13.339,"jangle",-19.,.814],[16.534,"link_low",-18.,.646],[18.553,"creak",-18.,.93],[20.763,"plate",-16.,.654],
				[22.317,"gate_off",-14.,.979],[23.678,"clicker",-10.,1.075]])

func _actor(name0:String,place:Transform3D)->void:
	actor=Performer.new()
	r.add_child(actor)
	actor.setup(name0)
	actor.global_transform=place
	lamp=OmniLight3D.new()
	actor.add_child(lamp)
	lamp.position=Vector3(-.658,2.102,-.735)
	lamp.light_color=Color("9ed7ff")
	lamp.omni_range=2.833
	lamp.light_energy=.363
	lamp.light_specular=.39

func _u(a:float,b:float)->float:return clampf((t-a)/(b-a),.0,1.)
func _walk(a:float,b:float)->float:return smoothstep(a,b,t)

func _shot(i:int,key:String,origin:Vector3,point:Vector3,angle:float,bokeh:=.03,tilt:=.0)->void:
	r.cut(i,key)
	r._frame(origin,point,r.frame_distance(angle),.0 if r.reduced else tilt,bokeh)

func _face(i:int,key:String,dist:float,amount:float)->void:
	var tf:=actor.global_transform*actor.camera_transform(key)
	r.cut(i,"performer "+key)
	r.mark(tf,actor.camera_fov(key),dist,.052,Vector3(.049*amount,.0,.092*amount))

func sample(at:float)->void:
	t=at
	match clip:
		"last_stand":_queue()
		"press":_press()
		"trace":_trace()
	if f.dressing.mechanics:f.dressing.mechanics.advance(r.frame_time,level+t,r.lens.global_position,f.flags,r.reduced)

func cleanup()->void:
	if actor:actor.visible=false
	if tape:tape.visible=false
	if stamp:stamp.visible=false
	if g:g.display(f,1.)
	if clip=="trace":
		f.recorder.hardware.restore(memory)
		f.recorder.hardware.set_power(.12)
		f.recorder.lamp.visible=false

func _start(i:int,a:float,duration:float,offset:=Vector3.ZERO)->void:
	var q:=smoothstep(a,duration,t)
	var out:Transform3D=r.start_pose
	out.origin+=offset*(1.-q)
	r.cut(i,"handoff")
	r.mark(out,lerpf(51.729,f.player.base_fov,q),9.,.0)

func _queue()->void:
	if t<4.051:
		var q:=_u(.0,4.051)
		var eye:=Vector3(-9.036+.983*q,2.336-.418*q,3.25+2.173*q)
		_shot(0,"rail",eye,Vector3(-3.1,11.448,-9.44),33.74,.027)
		r.chip(.823,3.938,"总回收台","F–17     /     07","最后一批    ·    月池设备",.566)
	elif t<7.732:
		var q:=_u(4.051,7.732)
		_shot(1,"lane",Vector3(.89+2.314*q,.288+.966*q,12.512-5.136*q),Part.LOC+Vector3.UP*.824,43.428,.051)
	elif t<10.309:
		var q:=_u(7.732,10.309)
		var p:=Vector3(7.572,1.106,55.248)
		_shot(2,"handover",p+Vector3(-2.118+.334*q,.424,.712+1.051*q),p,44.854,.027)
	elif t<14.232:
		var dev=f.devices.claim
		var p:Vector3=dev.use_point
		var q:=_u(10.309,14.232)
		_shot(3,"ticket",p+dev.global_basis*Vector3(-.538+q*.433,.423-.301*q,1.436-.174*q),p,44.361,.032)
		r.chip(10.524,14.126,"第 07 号工票","RETURN     /     ACTIVE","待回收    ·    B6 起吊装置",.515)
	else:_start(4,14.232,16.73,Vector3(.495,.616,.41))

func _motion()->void:
	# Visual demonstration only. The lower cylinder, target index, alarms
	# and machine logic are left at the beginning of the player's turn.
	var state:Dictionary=g.q
	g.q=state.duplicate()
	var t0:=Part.LOC
	var start:=g.point()
	var dest:=Vector2(t0.x,t0.z)
	var approach:=_walk(5.097,8.462)-_walk(17.314,22.678)
	var rail:Vector2=start.lerp(dest,approach)
	g.q.x=rail.x
	g.q.z=rail.y
	var draw:=.106*_walk(4.22,8.296)+.117*_walk(11.309,13.019)
	var grip:=.327-.267*_walk(6.84,10.834)
	var col:=.178*_walk(2.644,4.717)+.366*_walk(7.554,10.925)+.456*_walk(11.241,11.723)
	var impact:=14.227
	var b:=_u(13.024,impact)
	var loss:=(Part.LOW+t0.y)/8.4
	draw+=b*b*(1.404-.404*b)*(.777-loss)
	draw*=1.-_walk(15.378,17.462)
	grip+=.123*_walk(13.598,14.196)+.628*_walk(14.364,15.332)-.491*_walk(15.479,17.197)
	g.q.grip=grip
	g.q.drop=draw
	g.q.warning=col*(1.-_walk(14.319,17.848))
	g.q.hold=1.789
	g.q.step=maxf(.0,t-11.236)
	g.q.mode="idle"
	if t>=4.657:g.q.mode="track"
	if t>=11.236:
		g.q.mode="lock"
		g.q.step=minf(g.q.step,g.q.hold)
	if t>=13.024:
		g.q.mode="drop"
		g.q.step=F17.DIVE*b
	if t>=impact:
		g.q.mode="crush"
		g.q.step=t-impact
	if t>=15.378:
		g.q.mode="rise"
		g.q.step=t-15.378
	if t>=17.462:g.q.mode="track"
	f.sector_seconds=level+t
	g.display(f,1.)
	for l in g.labels:l.visible=false
	var depth:float=8.4*(1.-draw)-t0.y
	g.sample.height(Part.LOW if t>=impact else depth)
	f.sector_seconds=level
	g.q=state

func _head(index:int,key:String,progress:float,distance:float,pan:=.116)->void:
	var tf:=g.press.global_transform*g.press.camera_transform(key)
	r.cut(index,"press "+key)
	r.mark(tf,g.press.camera_fov(key),distance,.037,Vector3(progress*pan,.0,-.21*progress))

func _press()->void:
	_motion()
	var point:=Part.LOC
	var k:=.0 if r.reduced or g.gentle else 1.
	actor.visible=t<21.449
	actor.pose("check_watch",_u(.025,1.672),.0,level+t,{"air":.524})
	var look:=smoothstep(.446,2.852,t)
	var i:int=actor._mounts.Head
	var old:Quaternion=actor._skeleton.get_bone_pose_rotation(i)
	var tilt:Basis=actor._back*Basis.from_euler(Vector3(.424*look,-.141*look,.084*sin(t*1.366)))*actor._axis
	actor._skeleton.set_bone_pose_rotation(i,(old*tilt.get_rotation_quaternion()).normalized())
	if t<2.417:
		var p:=actor.global_transform
		var d:=_u(.0,2.417)
		_shot(0,"footfall",p*Vector3(.737,.66+.511*d,.76+.29*d),Vector3(-.84,5.529+1.763*d,1.158),48.416,.018)
	elif t<3.944:
		_face(1,"portrait",.932,.466-_u(2.417,3.944))
	elif t<5.732:
		_head(2,"face",_u(3.944,5.732)-.5,2.096,.474)
	elif t<7.191:
		_head(3,"cables",_u(5.732,7.191)-.5,2.716,.317)
	elif t<8.751:
		var q:=_u(7.191,8.751)
		_shot(4,"move",Vector3(11.735+1.191*q,2.774,-1.323),Vector3(.0,11.147,-1.861+4.857*q),55.42,.015)
	elif t<11.487:
		var q:=_u(8.751,11.487)
		_shot(5,"stencil",point+Vector3(1.052-.769*q,1.391-.976*q,1.953-.116*q),point+Vector3.UP*.76,47.341,.048)
	elif t<13.019:
		var q:=_u(11.487,13.019)
		_shot(6,"lock",point+Vector3(-3.892+.223*q,5.984-.643*q,5.312),point+Vector3.UP*.32,49.71,.022)
	elif t<13.856:
		_head(7,"hydraulic",_u(13.019,13.856)-.5,3.785,.313)
	elif t<15.428:
		var q:=_u(13.856,15.428)
		var after:=maxf(.0,t-14.227)
		var force:=exp(-after*9.547)*k if t>=14.227 else .0
		var v:=Vector3(sin(after*87.)*.072,.057*cos(76.*after),.09*sin(92.*after))*force
		_shot(8,"flatten",point+Vector3(.327-.433*q,.343+.129*q,3.659-.368*q)+v,point+Vector3(.0,.856-.139*q,.0),39.218,.029,.056*force*sin(after*63.))
	elif t<17.445:
		var q:=_u(15.428,17.445)
		_shot(9,"clear",point+Vector3(-3.436-.857*q,.889+.317*q,4.917),point+Vector3(.0,1.046-1.017*q,.0),36.171,.025)
	elif t<19.183:
		var q:=_u(17.445,19.183)
		var target:=g.position_at(0)
		_shot(10,"pin 1",target+Vector3(3.339-.49*q,1.676+.788*q,3.746),target+Vector3.UP*.291,43.866,.036)
		r.chip(17.551,19.11,"断路触头","R–01     /     03","外罩已打开",.229)
	elif t<20.712:
		var q:=_u(19.183,20.712)
		var target:=g.position_at(1)
		_shot(11,"pin 2",target+Vector3(-4.126,2.89+.967*q,4.81-.786*q),target,47.093,.031)
		r.chip(19.213,20.645,"断路触头","R–02     /     03","外罩已打开",.226)
	elif t<22.24:
		var q:=_u(20.712,22.24)
		var target:=g.position_at(2)
		_shot(12,"pin 3",target+Vector3(2.481+.721*q,4.269,5.487-.91*q),target,44.34,.024)
		r.chip(20.75,22.198,"断路触头","R–03     /     03","外罩已打开",.214)
	else:
		var p:=actor.global_position+Vector3.UP*1.532
		var front:=Transform3D(Basis.looking_at(p.direction_to(Vector3(-2.733,10.631,-8.442))),p)
		var q:=smoothstep(22.818,24.21,t)
		r.cut(13,"range")
		var out:Transform3D=front.interpolate_with(r.start_pose,q)
		if r.start_pose.origin.z>26.:out=front
		r.mark(out,lerpf(39.976,f.player.base_fov,q),13.449,.0)
	stamp.at(t-14.112,r.lens)

func _deck(i:int,key:String,q:float,z:float)->void:
	var d=f.recorder.hardware
	r.cut(i,"TA63 "+key)
	var tf:Transform3D=room*d.camera_transform(key)
	r.mark(tf,d.camera_fov(key),z,.041,Vector3(q*.078,.0,-.066*q))

func _trace()->void:
	var deck=f.recorder
	var both:=t>=4.141 and t<19.241
	actor.visible=both
	tape.visible=both
	deck.lamp.visible=true
	deck.lamp.light_energy=.259 if both else .156
	var head=deck.hardware
	var envelope:=.0
	var point:=floori((t-6.427)*40.)
	if point>=0 and point<curve.size():envelope=float(curve[point])/255.
	var velocity:=_walk(4.11,4.581)*(1.-_walk(10.727,11.148))
	head.set_power(.159+.969*_walk(4.066,4.442)*(1.-_walk(19.01,19.413)))
	head.set_search(.0)
	head.transport(.3836+clampf((t-6.427)/120.,-.01647,.03747),velocity,"A",envelope,t)
	if t<11.682:
		actor.pose("talk",_u(4.38,11.676),.0,t,{"look":.271})
		tape.global_transform=actor.global_transform*park
	elif t<14.316:
		actor.pose("pick",_u(11.682,14.316),.0,t,{"park":park,"prop":"cassette","table_height":.76285,"edge":-.546})
		tape.global_transform=actor.global_transform*actor.item_transform()
	else:
		actor.pose("inspect_item",_u(14.316,19.24),.0,t,{"prop":"cassette"})
		tape.global_transform=actor.global_transform*actor.item_transform()
	if t<4.141:
		var q:=_u(.0,4.141)
		_shot(0,"stacks",Vector3(-13.993+4.332*q,1.387+.244*q,35.737),Vector3(10.147,1.797,35.613),52.61,.021)
		r.chip(.848,4.054,"工程档案室","TA–63    /    MASTER","两条声轨    ·    同一卷带",.512)
	elif t<6.223:_deck(1,"reels",_u(4.141,6.223)-.5,1.298)
	elif t<9.143:
		_face(2,"voice",.909,.5-_u(6.223,9.143))
		r.chip(6.28,9.118,"霍尔特","04:10:00     /     A","长明站站长    ·    本地录音",.336)
	elif t<11.468:_deck(3,"vu",_u(9.143,11.468)-.5,.511)
	elif t<12.664:_face(4,"portrait",.933,.53-_u(11.468,12.664))
	elif t<14.338:
		r.cut(5,"collection")
		var q:=_u(12.664,14.338)
		var a:Vector3=tape.global_position
		var origin:=a+Vector3(.293+.073*q,.364-.259*q,-.403)
		r._frame(origin,a,r.frame_distance(34.327),.0,.039)
	elif t<16.452:
		_face(6,"display",.326,.5-_u(14.338,16.452))
	elif t<19.241:
		var q:=_u(16.452,19.241)
		var a:=actor.global_position
		_shot(7,"admission",a+Vector3(.796-.323*q,1.428+.116*q,-.846),a+Vector3(.119,1.452,-.169),42.973,.05)
		r.note(16.855,19.095,"〔 录音中断 〕")
	elif t<22.182:
		_deck(8,"phone",_u(19.241,22.182)-.5,.689)
		r.chip(19.375,22.156,"等待校对","04:17:03    /    B","家属转接线    ·    载波留存",.319)
	else:_start(9,22.182,24.545,Vector3(.321,.232,.13))
