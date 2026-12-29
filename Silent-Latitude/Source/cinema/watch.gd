extends RefCounted
## Before the rescue. Song's uniform and the closed bell stay in the same
## coordinate system as the field when we cut to a station camera.
const Player=preload("res://assets/machines/performance.gd")
const Bell=preload("res://assets/machines/transfer.gd")
var r
var f
var t:=.0
var anchor:=.0
var actor:Player
var pod:Bell
var people:Array=[]
var booth:Node3D
var clip:=""
var previous:=-1
var shades:=[]
var film_env:Environment
var watchlight:OmniLight3D

func prepare(reel)->void:
	r=reel
	f=r.field
	clip=r.clip
	anchor=f.sector_seconds
	r.blackout=.427
	r.tail=.337
	match clip:
		"register":
			r.duration=10.91
			_position(Vector3(-1.522,.008,46.327),-.177)
			r.beats=[[1.191,"station_diagnostics_7"]]
			r.fx_chain([[.314,"relay",-8.,1.075],[.967,"clicker",-9.,1.117],[4.033,"link",-15.,.991],[7.416,"hinge",-11.,.927],[9.72,"link_low",-13.,.987]])
		"collar":
			r.duration=14.46
			_position(Vector3(16.879,.003,-62.522),.073)
			r.fx_chain([[.427,"hinge",-11.,.723],[2.917,"bolt",-14.,1.247],[5.643,"jangle",-15.,.916],[9.617,"plate",-10.,.817],[12.784,"relay",-14.,1.089]])
		"pressure":
			r.duration=13.472
			r.blackout=.792
			r.beats=[[2.288,"station_diagnostics_5"]]
			r.fx_chain([[.232,"gate_off",-10.,.711],[2.033,"relay",-12.,1.349],[5.176,"spray",-14.,.598],[7.742,"plate",-14.,.867],[10.066,"creak",-12.,.859],[12.141,"gate_on",-11.,.8]])
		"breath":
			r.duration=14.719
			r.fx_chain([[.12,"clicker",-9.,1.304],[1.889,"gate_on",-17.,.884],[3.217,"link_low",-14.,1.356],[11.431,"relay",-12.,1.217],[13.63,"clicker",-13.,1.268]])
			for j in 6:
				r.fx(4.162+j*1.061,"clicker",-14.,.943+j*.142)
				r.fx(4.263+j*1.061,"link",-24.,.717+j*.057)
			_bell()
		"reply":
			r.duration=13.123
			_position(Vector3(61.213,.012,40.436),-1.841)
			_bell()
			r.fx_chain([[.212,"link_low",-9.,.587],[1.482,"creak",-14.,.568],[4.689,"spray",-17.,.512],[11.887,"clicker",-15.,.817]])
			for k in 3:
				r.fx(1.939+.44*k,"tap_"+str(6+k),-10.,.759)
				r.fx(7.132+.44*k,"tap_"+str(3+k),-5.,1.)
		"weight":
			r.duration=12.756
			if not f.program.has("shifts"):f.program.shifts={}
			f.program.shifts.proof=anchor
			r.fx_chain([[.074,"gate_on",-7.,.758],[.437,"link_low",-7.,.684],[.772,"creak",-11.,.677],[2.023,"ignition",-13.,.733],[3.22,"spray",-11.,.779],[4.52,"surge",-9.,1.117],[5.708,"creak",-9.,.61],[6.914,"spray",-10.,.756],[7.918,"bolt",-8.,.882],[8.626,"gate_off",-7.,.712],[8.897,"plate",-8.,.78],[10.354,"link",-12.,.68]])
		"receiver":
			r.duration=12.24
			r.fx_chain([[.195,"gale",-14.,.932],[3.942,"creak",-11.,.769],[8.145,"relay",-11.,.753],[10.478,"clicker",-11.,1.151]])
		"kitchen":
			r.duration=40.63
			r.music="score_across"
			_position(Vector3(-20.121,8.008,8.593),1.192)
			_bell()
			r.fx_chain([[.121,"relay",-10.,1.155],[.579,"link_low",-12.,.99],[7.147,"creak",-18.,.868],[19.191,"plate",-17.,.614],[30.97,"creak",-17.,.784],[38.412,"clicker",-12.,.861],[39.237,"link_low",-13.,.934]])
			r.cues([1.923,8.177,13.813,20.972,24.544,32.807],"leah_games_")
		"reach":
			r.duration=14.829
			r.cues([1.418,7.268],"ada_wind_")
			r.fx_chain([[.182,"gale",-11.,.77],[2.84,"spray",-13.,.784],[5.982,"creak",-12.,.614],[9.886,"plate",-11.,.771],[12.33,"relay",-15.,.849]])
		"seats":
			r.duration=15.341
			r.fx_chain([[.147,"link",-11.,1.183],[1.411,"relay",-11.,1.114],[4.113,"clicker",-11.,.931],[9.233,"hinge",-13.,.838],[12.076,"link_low",-9.,.747],[14.013,"clicker",-12.,1.394]])

func _position(pos:Vector3,yaw:float)->void:
	actor=Player.new()
	f.add_child(actor)
	actor.setup("song")
	actor.transform=Transform3D(Basis(Vector3.UP,yaw),pos)
	watchlight=OmniLight3D.new()
	actor.add_child(watchlight)
	watchlight.position=Vector3(-.526,1.886,-.639)
	watchlight.light_color=Color("afdfff")
	watchlight.light_energy=.454
	watchlight.omni_range=2.427
	watchlight.light_specular=.403

func _bell()->void:
	booth=Node3D.new()
	r.add_child(booth)
	pod=Bell.new()
	booth.add_child(pod)
	pod.setup()
	pod.set_lights(.83 if clip=="kitchen" else (.632 if clip=="reply" else .413),clip!="kitchen")
	if clip=="reply":
		var practical:=OmniLight3D.new()
		booth.add_child(practical)
		practical.position=pod.window_transform(1)*Vector3(-.244,1.573,-.394)
		practical.light_color=Color("b9ebff")
		practical.light_energy=.156
		practical.light_specular=.559
		practical.omni_range=.868
		practical.omni_attenuation=.814
	for j in 6:
		var a:=Player.new()
		booth.add_child(a)
		a.setup("%02d"%(j+1))
		people.append(a)
	booth.visible=false
	film_env=Environment.new()
	film_env.background_mode=Environment.BG_COLOR
	film_env.background_color=Color("001322")
	film_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	film_env.ambient_light_color=Color("a6d4ef")
	film_env.ambient_light_energy=.184 if clip=="kitchen" else .111
	film_env.tonemap_mode=Environment.TONE_MAPPER_ACES
	film_env.tonemap_exposure=.976
	film_env.glow_enabled=r.fast
	film_env.glow_intensity=.577
	film_env.glow_bloom=.043
	film_env.glow_hdr_threshold=1.418
	film_env.ssao_enabled=r.fast
	film_env.ssao_radius=.388
	film_env.ssao_intensity=1.946
	film_env.ssao_power=1.487

func cleanup()->void:
	if actor:
		actor.visible=false
		actor.queue_free()
	if booth:booth.visible=false
	if clip=="weight":_rig(r.duration)
	r.titles.station_trace=""

func _u(a:float,b:float)->float:return clampf((t-a)/(b-a),0.,1.)

func _field()->void:
	if r.separate:r.show_world()

func _shot(n:int,label0:String,origin:Vector3,dest:Vector3,fov:float,blur:=.031)->void:
	_field()
	r.cut(n,label0)
	r._frame(origin,dest,r.frame_distance(fov),.0,blur)

func _portrait(n:int,key:String,progress:float,dist:=.958)->void:
	_field()
	r.cut(n,"Song "+key)
	var tf:=actor.global_transform*actor.camera_transform(key)
	r.mark(tf,actor.camera_fov(key),dist,.048,Vector3(-.051*progress,.0,-.091*progress))

func _twist(a,key:String,angles:Vector3)->void:
	var id:int=a._mounts[key]
	var tree:Skeleton3D=a._skeleton
	var q:=tree.get_bone_pose_rotation(id)
	var extra:Basis=a._back*Basis.from_euler(angles)*a._axis
	tree.set_bone_pose_rotation(id,(q*extra.get_rotation_quaternion()).normalized())

func _dive()->void:
	if r.separate!=booth:r.substage(booth)
	r.lens.environment=film_env
	r.lens.near=.014
	pod.pose("idle",.0,.0,t,{"hatch":.0,"pressure":4.6})
	for j in 6:
		pod.pose_passenger(people[j],j+1,"sit",.0,t+.762)
		var twist:=.061*sin(t*.736+.798*j)
		if clip=="kitchen":
			if j==0:
				var nod:=sin(t*2.176)*.04+.11*sin(t*.648)
				_twist(people[j],"Head",Vector3(nod-.16*_u(21.29,24.617),twist+.547*r._range(13.6,32.177,t,1.717),-.08))
				_twist(people[j],"Chest",Vector3(.041*cos(t*2.4),.127*r._range(13.722,31.499,t,1.43),.046))
			elif j==1:
				_twist(people[j],"Head",Vector3(.083,-.314*_u(13.,18.2)+.244*_u(24.181,26.213),-.117))
			elif j==2:
				_twist(people[j],"Head",Vector3(.267*r._range(7.975,12.956,t,.641),twist,.094))

func _cabin(n:int,which:int,travel:float,close:=true)->void:
	var chair:=pod.global_transform*pod.seat_transform(which)
	var x:float=(.272 if which%2==0 else -.272)+travel*.142
	var eye:=chair*Vector3(x,1.232+travel*.042,-.979+travel*.093)
	var at:=chair*Vector3(.0,1.154,-.076)
	if not close:
		eye=chair*Vector3(x*1.6,1.146,-1.345+travel*.152)
		at=chair*Vector3(.0,.975,-.062)
	r.cut(n,"B6 passenger "+str(which))
	r._frame(eye,at,r.frame_distance(44.414 if close else 68.362),.0,.054)

func sample(seconds:float)->void:
	t=seconds
	r.titles.station_trace=""
	match clip:
		"register":_register()
		"collar":_collar()
		"pressure":_pressure()
		"breath":_breath()
		"reply":_reply()
		"weight":_weight()
		"receiver":_receiver()
		"kitchen":_kitchen()
		"reach":_reach()
		"seats":_seats()
	if f.dressing.mechanics and not r.separate and clip!="weight":
		f.dressing.mechanics.advance(r.frame_time,f.sector_seconds+t,r.lens.global_position,f.flags,r.reduced)

func _register()->void:
	actor.pose("check_watch",_u(.489,3.413),.0,t,{"air":.777})
	if t<2.473:_portrait(0,"watch",_u(.0,2.473)-.5,.495)
	elif t<5.224:_portrait(1,"portrait",_u(2.473,5.224)-.5,1.111)
	elif t<8.968:
		var d:=_u(5.224,8.968)
		_shot(2,"entrance radio",Vector3(2.329,1.535,47.65).lerp(Vector3(2.927,1.164,48.192),d),Vector3(3.251,.863,48.979),33.,.056)
	else:
		var d:=smoothstep(8.968,10.91,t)
		r.cut(3,"approach")
		var spawn:Transform3D=r.start_pose
		spawn.origin+=Vector3(.0,.025,.646)*(1.-d)
		r.mark(spawn,lerpf(49.,f.player.base_fov,d),7.,.0)
	r.chip(1.048,5.024,"集合舱","NRS    /    01","人员返还登记    ·    读取失败",.587)
	if t>8.968:actor.visible=false

func _collar()->void:
	var tf:Transform3D=f.devices.collar.global_transform
	var d:=smoothstep(.0,4.348,t)
	actor.pose("check_watch",_u(7.731,11.489),.0,t,{"air":.685})
	var sp:=_u(1.83,10.143)
	_twist(actor,"Head",Vector3(-.296-.169*sp,.146-.188*d,.065))
	if t<3.643:
		_shot(0,"wash",tf*Vector3(1.644-.538*d,.796+.039*d,1.149-.297*d),tf*Vector3(-.349,.149,.034),40.,.041)
	elif t<6.415:
		var q:=_u(3.643,6.415)
		var aim:=tf*Vector3(-.641,.171,.0)
		var delta:=Vector3(.43,.899,.11).normalized()*(.989-.229*q)
		_shot(1,"collar",aim+delta,aim,32.,.037)
	elif t<9.747:
		var q:=_u(6.415,9.747)
		var aim:=tf*Vector3(-.77,.211,.0)
		_shot(2,"weight",aim+Vector3(.169+.045*q,.487-.086*q,.042-.045*q),aim,28.61,.031)
		r.note(6.832,9.652,"配重   /   4.0 kg",true)
	elif t<11.893:_portrait(3,"portrait",_u(9.747,11.893)-.5,1.003)
	else:
		var aim:=tf*Vector3(-.56,.231,.003)
		_shot(4,"training",aim+Vector3(.239,.483,.058+.053*_u(11.893,14.46)),aim,28.2,.048)
		r.note(12.059,14.349,"TRAINING     /     演习专用",true)

func _pressure()->void:
	if t<4.06:
		var q:=_u(.0,4.06)
		_shot(0,"motor hall",Vector3(1.629,5.871,-7.733).lerp(Vector3(2.667,4.811,-9.948),q),Vector3(-20.,1.714,-30.139),61.04,.017)
		r.chip(.919,3.926,"压载泵房","B–06    /    116","三台供气泵    ·    申报停机",.579)
	elif t<7.183:
		var p:=Vector3(-5.913*4.,1.388,-7.159*4.)
		var q:=_u(4.06,7.183)
		_shot(1,"blue line",p+Vector3(-1.054+.824*q,.476,1.715),p,39.89,.047)
	elif t<10.246:
		var d:=_u(7.183,10.246)
		_shot(2,"crank",Vector3(-25.929+d,2.354,-30.167),Vector3(-23.581,1.339,-33.128),47.2,.029)
	else:
		var p:=smoothstep(10.246,13.472,t)
		var spawn:Transform3D=r.start_pose
		spawn.basis*=Basis(Vector3.RIGHT,(1.-p)*.39)
		spawn.origin.y+=.19*(1.-p)
		r.cut(3,"lift")
		r.mark(spawn,lerpf(56.,f.player.base_fov,p),10.,.012)

func _breath()->void:
	if t<3.15:
		var q:=_u(.0,3.15)
		var dev=f.devices.cross
		var tf:Transform3D=dev.global_transform
		var target:Vector3=dev.use_point
		_shot(0,"shift",target+tf.basis*Vector3(.686-.429*q,.31-.171*q,1.807-.799*q),target,43.56,.03)
	elif t<10.868:
		var q:=_u(3.15,10.868)
		var p:=Vector3(15.044*4.,1.373,-8.953*4.)
		_shot(1,"return",p+Vector3(-1.867+.521*q,.247,-1.+1.924*q),p,45.7,.057)
		r.titles.station_trace="air"
		r.titles.trace_phase=t-3.15
		r.titles.stamp=r._range(3.15,10.868,t,.377)
	else:
		_dive()
		r.cut(2,"oxygen")
		r.mark(pod.global_transform*pod.camera_transform("panel",1),47.,.844,.027,Vector3(.0,.0,.109-.12*_u(10.868,14.719)))
		r.chip(10.924,14.556,"六路呼吸","B–06    /    LIVE","记录来源    ·    井下供气总管",.573)

func _reply()->void:
	var q:=_u(.0,3.966)
	actor.pose("check_watch",_u(.062,3.256),.0,t,{"air":.612})
	if t<3.347:
		var p:=Vector3(63.492,1.586,39.664)
		_shot(0,"junction",p+Vector3(-1.398,.673-.437*q,-1.356+.49*q),p,46.2,.026)
		r.note(1.722,3.238,"〔 金属敲击声 〕")
	elif t<5.708:_portrait(1,"portrait",_u(3.347,5.708)-.5,.986)
	elif t<9.095:
		_dive()
		pod.pose_passenger(people[0],1,"spoon",_u(6.452,8.852),t,{"window":1,"spoon":true})
		r.cut(2,"spoon")
		var tf:=pod.global_transform*pod.camera_transform("spoon",1)
		r.mark(tf,52.,.236,.045,Vector3(.001,-.008,.037-.033*_u(5.708,9.095)))
	else:
		actor.pose("talk",_u(9.095,13.123),.0,t,{"look":.171})
		_portrait(3,"voice",_u(9.095,13.123)-.5,.939)
		r.note(9.435,12.983,"〔 录制完毕   /   三次脉冲 〕")

func _rig(at:float)->void:
	f.program.shifts.proof=anchor-minf(at,9.928)
	f._scenic(.0)
	if f.dressing.mechanics:f.dressing.mechanics.advance(.0,f.sector_seconds,r.lens.global_position,f.flags,r.reduced)
	if f.harbor:f.harbor.update_pools(r.lens.global_position,f.sector_seconds,f.program.shifts,r.reduced)

func _weight()->void:
	_rig(t)
	var q:=_u(.0,8.736)
	var origin:=Vector3(4.964,.0,.0)
	var ht:=lerpf(1.617,7.291,smoothstep(.0,1.,q))
	if t<2.336:
		_shot(0,"proof drum",origin+Vector3(-2.887+1.13*q,10.376,4.152),origin+Vector3(.0,12.177,-.782),45.16)
	elif t<4.227:
		_shot(1,"surface",origin+Vector3(3.717,.537+q,-3.584),origin+Vector3(.0,.36,.0),49.29)
	elif t<6.749:
		_shot(2,"marked load",origin+Vector3(-4.59,1.166+1.837*q,5.488),origin+Vector3(.0,ht-4.913,.0),47.41)
	elif t<9.273:
		_shot(3,"suspended",origin+Vector3(6.24,3.832,-7.832),origin+Vector3(.0,ht-3.284,.0),50.864)
	else:
		var d:=_u(9.273,12.756)
		_shot(4,"batch",origin+Vector3(.814-.47*d,2.382,4.711-1.361*d),origin+Vector3(.0,2.163,1.276),33.176,.025)
		r.note(9.456,12.372,"〔 水声渐止 〕")

func _receiver()->void:
	if t<4.543:
		var d:=_u(.0,4.543)
		_shot(0,"north",Vector3(35.121-5.34*d,18.433+2.877*d,-26.742),Vector3(1.752,11.473,-51.452),47.,.018)
		r.chip(.743,4.333,"北岬天线","BEACON    /    HF–7","陆路终点以北    ·    短波盲区")
	elif t<7.278:
		var q:=_u(4.543,7.278)
		_shot(1,"signal",Vector3(-24.623,15.716,-47.671+4.05*q),Vector3(1.752,13.663,-51.452),32.,.034)
	elif t<9.862:
		var p:=Vector3(-20.527,8.975,12.828)
		_shot(2,"transmitter",p+Vector3(1.187,.293,.62-.654*_u(7.278,9.862)),p,43.,.039)
	else:
		var spawn:Transform3D=r.start_pose
		var q:=_u(9.862,12.24)
		spawn.origin+=Vector3(.154,.282,.692)*(1.-q)
		r.cut(3,"approach")
		r.mark(spawn,lerpf(53.,f.player.base_fov,q),11.,.0)

func _kitchen()->void:
	if t<4.847 or t>=35.638:
		actor.pose("talk",.247+.441*_u(.7,40.564)-.221*(1.-_u(.34,1.943))+.291*_u(37.78,40.494),.0,t,{"look":.168})
		if t<2.319:
			var p:=Vector3(-17.736,8.873,8.312)
			_shot(0,"portable",p+Vector3(1.171-.161*_u(.0,2.319),.454,.39),p,32.545,.052)
		elif t<4.847:_portrait(1,"voice",_u(2.319,4.847)-.5,.973)
		elif t<38.895:_portrait(12,"portrait",_u(35.638,38.895)-.5,.867)
		else:
			var p:=Vector3(-17.736,8.873,8.312)
			_shot(13,"open channel",p+Vector3(1.019,.507,-.378+.19*_u(38.895,40.63)),p,31.629,.051)
		return
	_dive()
	if t<8.244:_cabin(2,1,_u(4.847,8.244)-.5,false)
	elif t<11.816:_cabin(3,3,_u(8.244,11.816)-.5)
	elif t<14.077:_cabin(4,4,_u(11.816,14.077)-.5,false)
	elif t<16.705:_cabin(5,1,_u(14.077,16.705)-.5)
	elif t<20.743:_cabin(6,2,_u(16.705,20.743)-.5)
	elif t<23.814:_cabin(7,1,_u(20.743,23.814)-.5)
	elif t<27.924:
		var p:=pod.global_transform*pod.seat_transform(2)
		var from:=p*Vector3(.335,.977,-.761-.079*_u(23.814,27.924))
		r.cut(8,"hands")
		r._frame(from,p*Vector3(.04,.792,-.312),r.frame_distance(36.7),.0,.05)
	elif t<30.986:_cabin(9,1,_u(27.924,30.986)-.5,false)
	elif t<33.467:_cabin(10,2,_u(30.986,33.467)-.5,false)
	else:_cabin(11,1,_u(33.467,35.638)-.5)

func _reach()->void:
	var crane=f.derrick
	var tf:Transform3D=crane.anchor
	if t<4.893:
		var q:=_u(.0,4.893)
		_shot(0,"shelf",tf*Vector3(-20.831+q*6.238,10.558-2.014*q,38.727),tf*Vector3(.714,4.722,3.858),45.991,.013)
		r.chip(.654,4.721,"三号码头","QUAY    /    03","浮冰向南    ·    能见度不足五百米")
	elif t<8.144:
		var q:=_u(4.893,8.144)
		_shot(1,"jib",tf*Vector3(12.663,5.067+1.037*q,12.661),tf*Vector3(2.364,6.873,1.647),51.52)
	elif t<11.937:
		var rig=crane.rig
		r.cut(2,"package")
		r.mark(tf*rig.camera_transform("package"),rig.camera_fov("package"),4.713,.025,Vector3(.0,.0,-.31*_u(8.144,11.937)))
	else:
		var spawn:Transform3D=r.start_pose
		var q:=smoothstep(11.937,14.829,t)
		spawn.origin+=Vector3(.88,.394,.289)*(1.-q)
		r.cut(3,"warehouse")
		r.mark(spawn,lerpf(43.,f.player.base_fov,q),14.771,.014)

func _seats()->void:
	var room=f.optics.habitat
	room.pose(anchor+t)
	var cuts:=[.0,2.226,4.719,7.876,10.576,13.182,15.341]
	var keys:=["port","visitor","seated","beds","tea","station"]
	for j in keys.size():
		if t<cuts[j+1] or j==keys.size()-1:
			room.apply_camera(r.lens,keys[j],2,_u(cuts[j],cuts[j+1]),r.fast)
			r.cut(j,"H6 "+str(keys[j]))
			break
	r.chip(4.943,7.861,"接诊席 02","H6    /    RECEPTION","左踝受伤    ·    辅助入座",.466)
	r.note(10.943,13.112,"〔 六只杯子 〕")
