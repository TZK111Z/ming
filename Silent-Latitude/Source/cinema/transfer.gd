extends RefCounted
## Late watch. The cameras use the same hoist, seals, divers and numbered
## hardware the player has been inspecting on deck. All tracks are seekable.
const Watch=preload("res://world/turnout.gd")
const Hearth=preload("res://assets/window/window.gd")
const FOOTFALLS:=[[5.9,1,0,0.21],[6.24,1,1,0.24],[6.59,1,0,0.21],[6.8,2,0,0.12],[6.93,1,1,0.24],[7.28,1,0,0.21],[7.62,1,1,0.24],[7.83,2,0,0.12],[8.36,2,1,0.15],[9.97,1,0,0.09],[10.79,1,1,0.09],[11.49,1,0,0.66],[11.7,3,1,0.2],[12.21,2,1,0.67],[12.92,1,0,0.41],[13.42,3,0,0.18],[13.62,1,1,0.57],[14.08,3,1,0.14],[14.32,1,0,0.71],[14.56,4,1,0.21],[15.03,2,1,0.67],[15.59,4,1,0.2],[15.9,1,0,0.05],[16.1,4,0,0.22],[16.43,2,1,0.67],[16.7,4,1,0.14],[17.14,1,0,0.57],[17.31,2,0,0.16],[17.46,5,1,0.19],[17.71,4,0,0.15],[17.85,2,1,0.48],[17.98,5,0,0.2],[18.1,3,1,0.15],[18.55,1,0,0.57],[18.96,3,0,0.22],[19.25,2,1,0.67],[19.73,4,0,0.15],[19.96,1,0,0.57],[20.66,2,1,0.67],[20.78,3,0,0.19],[21.37,1,0,0.49],[21.48,4,0,0.23],[21.64,3,1,0.17],[21.79,6,0,0.28],[22.07,2,1,0.67],[22.52,6,0,0.27],[22.78,1,0,0.41],[23.21,4,0,0.17],[23.36,3,1,0.16],[23.48,2,1,0.67],[24.03,4,1,0.17],[24.18,1,0,0.59],[24.89,1,1,0.85],[25.09,5,1,0.18],[25.56,1,0,0.5],[25.88,2,0,0.47],[26.05,3,0,0.16],[26.29,2,1,0.66],[26.53,5,1,0.19],[26.67,6,0,0.27],[26.97,1,0,0.39],[27.28,5,0,0.19],[27.52,6,1,0.19],[27.68,1,1,0.57],[28.04,5,1,0.18],[28.25,4,0,0.22],[28.41,1,0,0.57],[28.82,5,0,0.18],[28.96,3,1,0.23],[29.11,2,1,0.64],[29.24,4,1,0.14],[29.6,6,0,0.2],[29.82,1,0,0.57],[29.98,3,0,0.23],[30.33,6,1,0.19],[30.44,1,1,0.61],[30.68,1,0,0.33],[31.16,4,1,0.23],[31.47,5,1,0.14],[31.87,6,1,0.17],[32.07,2,1,0.21],[32.18,4,0,0.22],[32.47,5,0,0.17],[32.71,6,0,0.19],[33.08,2,0,0.22],[33.39,5,1,0.23],[33.67,6,1,0.14],[34.09,2,1,0.2],[34.41,5,0,0.23],[34.66,6,0,0.18],[35.11,2,0,0.22],[35.32,4,1,0.15],[35.59,6,1,0.23],[36.12,2,1,0.2],[36.34,4,0,0.14],[36.61,6,0,0.24],[37.14,2,0,0.22],[37.36,4,1,0.17],[37.56,5,1,0.14],[37.72,6,1,0.13],[38.15,2,1,0.2],[38.37,4,0,0.17],[38.57,5,0,0.14],[38.74,6,0,0.14],[39.17,2,0,0.22],[39.39,4,1,0.17],[39.59,5,1,0.17],[39.78,1,0,0.26],[40.17,1,1,0.24],[40.4,4,0,0.17],[40.6,3,0,0.24],[40.77,6,0,0.14],[40.94,1,1,0.27],[41.31,2,0,0.27],[41.42,4,1,0.17],[41.7,2,1,0.25],[42.09,2,0,0.23],[42.35,4,0,0.09],[42.48,2,1,0.21],[42.63,1,1,0.23],[42.86,2,0,0.26],[42.99,3,0,0.21],[43.18,4,0,0.26],[43.32,2,1,0.19],[43.45,3,1,0.21],[43.57,4,1,0.24],[43.78,2,0,0.2],[43.97,5,1,0.26],[44.15,1,1,0.09],[44.34,4,1,0.27],[44.58,6,0,0.1],[44.73,4,0,0.25],[45.01,6,1,0.24],[45.2,5,0,0.21],[45.4,6,0,0.22],[45.66,5,1,0.22],[45.78,6,1,0.27],[46.17,6,0,0.25],[46.56,6,1,0.24],[46.69,4,0,0.1],[46.95,6,0,0.22],[47.17,5,1,0.1],[47.4,6,1,0.21],[47.86,6,0,0.22],[48.32,6,1,0.22],[48.91,6,0,0.09],[49.37,6,1,0.1]]
const ROLL_CALL:=[5.35,7.80,10.25,12.70,15.15,17.60]
const RADIO="res://assets/radioroom/radioroom.gd"
var r
var h:Watch
var i:=1
var base:=.0
var house:Hearth
var wireless
var crew:=false
var total:=0
var time:=.0

func prepare(reel)->void:
	r=reel
	h=r.field.turnout
	r.blackout=.217
	r.tail=.206
	i=r.clip.right(1).to_int() if r.clip.begins_with("receipt") else 1
	base=r.field.sector_seconds+h.credits
	for n in Watch.IDS:
		if r.field.flags.get(n,false):total+=1
	match r.clip:
		"roll":
			r.duration=18.76
			r.cues([.83,6.07,11.394],"song_locker_")
			r.fx_chain([[.647,"hinge",-15.,1.33],[4.436,"jangle",-18.,.866],[10.83,"creak",-19.,.779],[15.73,"link_low",-18.,.731]])
		"surface":
			r.blackout=1.03
			r.duration=14.648
			r.fx_chain([[.114,"surge",-12.,.693],[3.651,"creak",-17.,.775],[4.499,"gate_off",-9.,.695],[6.174,"relay",-13.,1.13],[9.137,"link_low",-10.,.74],[11.224,"spray",-12.,.672]])
		"knockback":
			r.duration=11.215
			r.fx_chain([[.217,"relay",-7.,.863],[3.407,"creak",-14.,.585],[8.281,"link_low",-12.,.817]])
			for k in 3:
				r.fx(.83+.44*k,"tap_"+str(k),-3.963,.879)
				r.fx(5.42+.44*k,"tap_"+str(k+3),-2.82,1.)
		"surface_lift":
			r.duration=11.06
			base-=r.duration
			r.music="score_convoy"
			r.fx_chain([[.072,"gate_on",-7.,.713],[.481,"link_low",-6.,.637],[1.016,"bolt",-12.,.687],[1.305,"creak",-5.,.453],[1.431,"ignition",-13.,.726],[2.341,"relay",-10.,.617],[2.761,"surge",-5.,.748],[3.158,"spray",-6.,.697],[4.018,"surge",-5.,.573],[4.891,"spray",-9.,.476],[5.872,"link_low",-10.,.696],[6.974,"spray",-7.,.882],[7.881,"creak",-11.,.718],[8.427,"surge",-12.,1.117],[9.493,"gate_off",-5.,.567],[9.794,"plate",-8.,.772],[10.116,"bolt",-8.,.717]])
		"connect":
			r.duration=6.64
			base-=r.duration
			r.fx_chain([[.145,"relay",-9.,.825],[.278,"gate_on",-7.,.534],[1.931,"creak",-11.,.678],[2.052,"link_low",-12.,.556],[3.487,"plate",-11.,.516],[4.286,"gate_off",-6.,.577],[4.591,"bolt",-5.,.717],[5.281,"link",-7.,.676],[5.728,"link_low",-6.,.652],[5.977,"relay",-10.,1.109]])
		"balance":
			r.duration=5.86
			base-=r.duration
			r.fx_chain([[.229,"relay",-9.,.815],[.52,"gate_on",-11.,.773],[1.042,"spray",-15.,.687],[2.155,"creak",-14.,.732],[3.714,"link",-9.,.743],[4.336,"gate_off",-7.,.777],[4.944,"relay",-8.,1.071],[5.316,"clicker",-11.,.932]])
		"handover":
			r.duration=61.27
			r.music="score_across"
			base-=r.duration
			r.fx_chain([[.143,"link_low",-6.,.722],[.311,"bolt",-6.,.726],[.867,"hinge",-8.,.625],[1.514,"gate_on",-6.,.797],[2.622,"plate",-7.,.668],[2.861,"gate_on",-9.,.657],[3.793,"gate_off",-9.,.852],[4.721,"gate_off",-7.,.748],[4.958,"link",-9.,.887]])
			_transfer_sound()
		"home":
			r.duration=84.55
			r.music="score_across"
			r.carry_music=true
			r.tail=2.611
			crew=r.doc.get("ending","crew")=="crew"
			r.fx_chain([[.181,"clicker",-7.,.788],[.411,"link_low",-11.,.78],[1.317,"relay",-11.,1.04],[3.096,"plate",-8.,.947],[4.417,"clicker",-9.,1.126],[35.672,"relay",-18.,.762],[46.996,"jangle",-22.,1.173],[65.878,"creak",-21.,1.193],[72.427,"creak",-24.,1.121],[78.962,"creak",-26.,1.163]])
			r.beats=[[63.069,"leah_games_6"]]
			house=Hearth.new()
			r.add_child(house)
			house.setup()
			house.visible=false
			if ResourceLoader.exists(RADIO):
				wireless=load(RADIO).new()
				r.add_child(wireless)
				wireless.setup()
				wireless.visible=false
			_radio_sound()
		_:
			r.duration=5.58
			r.blackout=.096
			r.tail=.156
			base-=r.duration
			r.fx_chain([[.685,"hinge",-17.,1.389],[1.036,"jangle",-11.,.981],[1.595,"link",-10.,1.213],[1.962,"plate",-12.,1.427],[2.179,"clicker",-9.,.981],[2.424,"jangle",-12.,1.213],[3.228,"hinge",-18.,1.087]])
			if total==6:r.fx(3.508,"relay",-9.,.957)

func _transfer_sound()->void:
	const OFFSET:=5.07
	for a in [[1.848,1.09],[3.448,.922],[8.847,1.127],[11.912,.882],[14.843,1.027],[18.949,.988]]:
		r.fx(OFFSET+a[0],"clicker",-9.,a[1])
	r.fx_chain([[2.184,"jangle",-11.,.806],[4.114,"hinge",-14.,.707],[4.74,"creak",-10.,.812],[5.6,"bolt",-11.,1.085],[6.054,"plate",-15.,.705],[8.55,"hinge",-14.,1.194],[8.89,"jangle",-15.,1.125],[12.688,"bolt",-15.,.779],[14.691,"link_low",-14.,.772],[17.778,"creak",-15.,1.072],[19.735,"plate",-13.,.924],[23.826,"hinge",-15.,.782],[25.529,"link_low",-14.,.948],[29.7,"jangle",-14.,.766],[34.726,"creak",-17.,.988],[39.772,"hinge",-16.,.768],[42.796,"plate",-14.,.867],[50.771,"relay",-10.,.887],[53.226,"clicker",-15.,1.057]],OFFSET)
	for a in FOOTFALLS:
		var foot:int=int(a[2])
		var actor:int=int(a[1])
		var which:=(int(a[0]*56.)+actor*3+foot)%12
		var db:float=-23.+minf(7.2,a[3]*12.)+(3.6 if actor<=2 else .0)
		if a[0]>33. and actor>=4:db+=2.94
		r.fx(OFFSET+a[0],"boot_"+str(which),db,.851+(.042 if foot>0 else -.023)+.014*actor)
	for z in [45.045,46.189,45.862,48.058,48.073,50.272]:r.fx(OFFSET+z,"hinge",-13.,.623+fposmod(z,.261))

func _radio_sound()->void:
	for at in [1.28,2.891,4.4,6.85,9.30,11.75,14.20,16.65,19.234,20.628,22.176]:
		for j in 9:
			r.fx(4.36+at+.094*j,"clicker",-22.4+1.834*sin(float(j*3)),1.642+.067*cos(float(j*41)))
		r.fx(4.36+at+.914,"relay",-19.,1.146)
		r.fx(4.36+at+1.031,"hinge",-23.,1.426)
	r.fx(28.081,"jangle",-15.,1.09)

func cleanup()->void:
	if h:
		h.last_reg=-1.
		h.last_time=-1.
		h.display(r.field,1.)
	if house:house.visible=false
	if wireless:wireless.visible=false

func sample(seconds:float)->void:
	time=seconds
	match r.clip:
		"roll":_register()
		"surface":_arrival()
		"knockback":_signal()
		"surface_lift":_haul()
		"connect":_reach()
		"balance":_pressure()
		"handover":_transfer()
		"home":_home()
		_:_receipt()

func _u(a:float,b:float)->float:return clampf((time-a)/maxf(.01,b-a),.0,1.)

func _board(key:String,n:int,idx:int,zoom:=.0,depth:=.946)->void:
	var aim:Transform3D=h.board.global_transform*h.board.camera_transform(key,n)
	r.cut(idx,"register "+key)
	r.mark(aim,h.board.camera_fov(key,n),depth,.024,Vector3(0.,0.,zoom))

func _dome(key:String,idx:int,n:=1,travel:=.0,depth:=1.375)->void:
	var aim:Transform3D=h.bell.global_transform*h.bell.camera_transform(key,n)
	if key=="seat":aim.basis*=Basis(Vector3.RIGHT,.207)
	if key=="panel":aim.basis*=Basis(Vector3.RIGHT,.045)
	if key=="tap":aim.basis*=Basis(Vector3.RIGHT,.126)
	r.cut(idx,"B6 "+key)
	r.mark(aim,h.bell.camera_fov(key),depth,.039,Vector3(0.,0.,travel))

func _ward(key:String,n:int,idx:int,a:float,b:float)->void:
	r.cut(idx,"H6 "+key+" "+str(n))
	h.ward.apply_camera(r.lens,key,n,_u(a,b),r.fast)

func _shaft(key:String,idx:int,seconds:float,focus:=8.,manual:=-1.)->void:
	var span:=h.well.camera_range(key)
	var q:=clampf(inverse_lerp(span.x,span.y,seconds),.0,1.) if manual<.0 else manual
	r.cut(idx,"WH-04 "+key)
	r.mark(h.well.global_transform*h.well.camera_transform(key,q),h.well.camera_fov(key),focus,.015)

func _tup(key:String,idx:int,depth:=2.7,z:=.0)->void:
	r.cut(idx,"TUP "+key)
	var aim:=h.dock.global_transform*h.dock.camera_transform(key)
	if key=="panel":aim.basis*=Basis(Vector3.RIGHT,.238)
	r.mark(aim,h.dock.camera_fov(key),depth,.025,Vector3(.0,.0,z))

func _register()->void:
	var t:=time
	h.board.pose(base+t,h.count(r.field.flags))
	if t<3.224:_board("full",1,0,-.484*_u(.0,3.224),3.581)
	elif t<5.921:_board("pair",1,1,.119*(.5-_u(3.224,5.921)),1.063)
	elif t<10.827:
		var alpha:=_u(5.921,10.827)
		var shift:=alpha*5.
		var idx:=clampi(roundi(shift),0,5)
		var aim:=h.board.camera_transform("slot",idx+1)
		aim.origin.x+=(shift-idx)*.516
		aim.origin.z+=.131+.045*cos(alpha*TAU)
		r.cut(2,"six names")
		r.mark(h.board.global_transform*aim,38.4,.919,.046)
	elif t<13.142:_board("counter_side",1,3,.076*(.5-_u(10.827,13.142)),.689)
	elif t<15.817:_board("staff",1,4,.103*_u(13.142,15.817),1.94)
	else:_board("night",1,5,.267*_u(15.817,18.76),2.501)

func _arrival()->void:
	var t:=time
	h.present(-2.6,t-61.,t-165.)
	h.board.pose(base+t,h.count(r.field.flags))
	if t<4.174:
		_ward("station",1,0,.0,4.174)
		r.chip(.643,4.094,"月池","BEACON     /     04","带压转运舱    ·    预压完成",.484)
	elif t<6.631:
		_ward("monitor",2,1,4.174,6.631)
		r.note(4.272,6.557,"B6   /   远程监护已接通",true)
	elif t<9.823:_tup("deep",2,5.387,-.234*_u(6.631,9.823))
	elif t<12.386:_shaft("gear",3,.1,8.2,_u(9.823,12.386))
	else:_shaft("approach",4,-1.3,9.819,_u(12.386,14.648))

func _signal()->void:
	var t:=time
	h.present(-2.6,base+t,t-155.)
	if t<3.181:
		_shaft("wire",0,-.2,13.213,.57*_u(.0,3.181))
		r.note(.617,2.963,"〔 探头把三下脉冲送进钢索 〕")
	elif t<7.281:
		h.bell.pose_passenger(h.cast[0],1,"spoon",_u(4.74,7.14),base+t,{"window":1,"spoon":true})
		if t<5.112:_dome("tap",1,1,.051*(1.-_u(3.181,5.112)),.528)
		else:_dome("spoon",2,1,.026*_u(5.112,7.281),.237)
		r.note(5.423,7.092,"〔 一只茶匙敲了回来 〕")
	elif t<9.403:_dome("seat",3,2,.126*(.5-_u(7.281,9.403)),1.375)
	else:_shaft("approach",4,-1.2,8.673,_u(9.403,11.215))

func _haul()->void:
	var t:=time
	var s:=.0
	if t<1.217:s=lerpf(-2.6,.0,_u(.0,1.217))
	elif t<3.115:s=lerpf(.0,.937,_u(1.217,3.115))
	elif t<6.649:s=lerpf(.937,1.996,_u(3.115,6.649))
	else:s=lerpf(1.996,4.,smoothstep(6.649,10.213,t))
	h.present(s,base+t,s)
	if t<1.314:_shaft("approach",0,s,11.)
	elif t<2.872:_shaft("drum",1,s,4.4)
	elif t<4.929:_shaft("impact",2,s,5.37)
	elif t<6.313:_shaft("shoulder",3,s,3.171)
	elif t<8.118:_shaft("breach",4,s,6.515)
	elif t<9.684:_shaft("pin",5,s,2.622)
	else:_shaft("wide",6,s,10.783)
	r.note(1.417,3.183,"〔 绞车开始收索 〕")
	r.note(9.632,10.977,"〔 上止点锁定 〕")

func _reach()->void:
	var t:=time
	var s:=lerpf(4.,7.1,_u(.183,4.314)) if t<4.314 else lerpf(7.1,8.26,_u(4.314,5.966))
	h.present(s,base+t,27.+t)
	if t<1.565:_shaft("bridge",0,s,6.178)
	elif t<2.944:_tup("ram",1,2.309,.115*(.5-_u(1.565,2.944)))
	elif t<4.287:_shaft("dock",2,s,4.65)
	elif t<5.803:_tup("claw",3,1.39)
	else:_tup("hatch",4,2.116,-.079*_u(5.803,6.64))
	r.note(4.613,6.54,"〔 锁爪抱紧 〕")

func _pressure()->void:
	var t:=time
	var s:=lerpf(8.26,11.4,smoothstep(.362,4.431,t))
	h.present(s,base+t,t+96.)
	if t<1.624:_dome("panel",0,1,-.073*_u(.0,1.624),.846)
	elif t<4.377:_tup("panel",1,.923,.064*(.6-_u(1.624,4.377)))
	else:_tup("latch",2,1.44,.065*(.4-_u(4.377,5.86)))
	r.note(.362,4.228,"〔 转运廊充气 〕")
	r.note(4.262,5.848,"〔 三舱等压 〕")

func _transfer()->void:
	var t:=time
	var s:=lerpf(11.4,15.6,_u(.06,5.07)) if t<5.07 else 15.6+(t-5.07)
	h.present(s,base+t,121.+t)
	if t<1.144:_dome("wheel",0,1,.064*(.5-_u(.0,1.144)),.856)
	elif t<2.611:_tup("hatch",1,1.966,-.098*_u(1.144,2.611))
	elif t<3.862:_tup("latch",2,1.217)
	elif t<5.07:_ward("entry",1,3,3.862,5.07)
	else:
		var roll:=clampf(t-5.07,.0,55.2)
		h.group.apply_camera(r.lens,roll,r.quality)
		r.cut(4+h.group.shot_at(roll),"transfer "+str(h.group.shot_at(roll)))
	r.note(.724,3.147,"〔 舱内锁销缩回 〕")
	r.note(6.885,9.066,"〔 安全带解开 〕")
	r.note(13.31,15.993,"〔 莉娅扶住费恩 〕")
	r.note(54.214,56.298,"〔 六席全部接通 〕")

func _receipt()->void:
	var t:=time
	h.receipt(i,t,r.field)
	if t<3.56:
		var focus:=h.arm.focus_distance(i,t)
		r.mark(h.board.global_transform*h.arm.camera_transform(i,t),h.arm.camera_fov(i,t),focus,.0)
		r.cut(0,"ring "+str(i))
		r.glass.dof_blur_far_enabled=r.fast
		r.glass.dof_blur_far_distance=focus+.052
		r.glass.dof_blur_far_transition=.224
		r.glass.dof_blur_amount=.085*smoothstep(2.179,2.623,t)*(1.-smoothstep(2.992,3.214,t))
	else:
		h.present(70.8,base+t,184.+t)
		_ward("face" if i in [1,4,5] else "seated",i,1,3.56,5.58)
		r.chip(3.548,5.549,Watch.SEATS[i-1],"H6     /     %02d"%i,Watch.JOBS[i-1]+"    ·    平安",.224)

func _home()->void:
	var t:=time
	if t<46.283:
		if t<4.36:
			h.board.pose(base+t,h.count(r.field.flags))
			if t<2.162:_board("counter",1,0,.13*(.5-_u(.0,2.162)),.847)
			else:_board("farewell",1,1,.174*_u(2.162,4.36),1.654)
		elif t<32.36:_air(t-4.36)
		else:
			if r.separate:r.show_world()
			h.present(70.8,base+t,201.+t)
			if t<36.814:
				_ward("window",1,25,32.36,36.814)
				r.chip(32.537,36.523,"六十三人","BEACON     /     CORRECTION","五十七人已撤离    ·    六人进入带压舱",.58)
			elif t<41.178:
				_ward("roll",1,26,36.814,41.178)
				if r.doc.get("archive","public")=="public":
					r.chip(36.932,41.17,"下放指令","EVIDENCE     /     A","三艘船留下了副本。私人录音交还家属。",.39)
				else:
					r.chip(36.932,41.17,"家属专线","EVIDENCE     /     B","通话没有外传。六人联名提交了下放指令。",.39)
			else:
				_ward("couple",1,27,41.178,46.283)
				r.chip(41.244,45.729,"两天后","H6     /     00:00","减压结束。最后一个出来的人叫费恩。",.538)
				r.titles.film_black=smoothstep(44.517,46.183,t)
	else:
		if r.separate!=house:r.substage(house)
		var end_time:=t-46.283
		var id:=0
		const CUTS:=[.0,5.25,10.8,19.30,27.65,36.9]
		for j in range(1,5):
			if end_time>=CUTS[j]:id=j
		var q:=clampf(inverse_lerp(CUTS[id],CUTS[id+1],end_time),.0,1.)
		if id==4:q=minf(1.,q*1.39)
		house.pose(end_time)
		house.apply_camera(r.lens,id,q,r.quality)
		r.cut(28+id,"home "+str(id))
		r.chip(47.543,51.242,"次年六月","JUNE     /     2039","费恩的家",.68)
		r.titles.film_black=maxf(r.titles.film_black,1.-smoothstep(.0,1.933,end_time))

func _air(local:float)->void:
	var passenger:=0
	var start:=.0
	for j in 6:
		if local>=ROLL_CALL[j] and local<ROLL_CALL[j]+1.5:
			passenger=j+1
			start=ROLL_CALL[j]
	if passenger>0:
		if r.separate:r.show_world()
		h.present(70.8,base+time,203.+time)
		_ward("face" if passenger in [2,3,6] else "seated",passenger,4+2*passenger,4.36+start,5.86+start)
		r.note(4.36+start,5.86+start,"%02d     %s     /     %s"%[passenger,Watch.SEATS[passenger-1],Watch.JOBS[passenger-1]],true)
	elif wireless:
		if r.separate!=wireless:r.substage(wireless)
		wireless.pose(local,crew)
		wireless.apply_camera(r.lens,local,r.quality)
		r.cut(2+wireless.shot_at(local),"radio")
	else:
		h.present(70.8,base+time,203.+time)
		_ward("monitor" if local<11.75 else "together",1,2,4.36,32.36)
	if crew:
		r.chip(4.446,8.049,"莉娅 · 沃德","KESTREL     /     16","六人联报    ·    公开频道",.558)
	else:
		r.chip(4.446,8.049,"站长霍尔特","KESTREL     /     16","撤离更正    ·    公开频道",.558)
