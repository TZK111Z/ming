extends RefCounted
## Isolation deck below the receiving station. Three short-range optical interlocks replace a corroded shutdown bus.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func carriage() -> Deck:
	var p:=Deck.new("carriage","带压转运廊","天亮之前")
	p.index=29
	p.preset="midnight"
	p.climate="interior"
	p.bay("foyer","救援换装室","lab",-15,9,-11,15,{"height":4.37,"wall":"wall_hab","tint":"warm","floor":"floor_ops"})
	p.bay("tutorial","灯具间","blackout",-10,9,-5,15,{"height":5.866,"floor":"floor_lab","tint":"cold","wall":"wall_lab","relight":"ray_a","standby":.055})
	p.bay("battery","应急电源室","engine",-4,10,4,15,{"height":7.67,"floor":"floor_grate","relight":"ray_a","standby":.117,"tint":"sodium"})
	p.bay("hall","二号校光厅","blackout",5,7,15,15,{"height":7.85,"wall":"wall_pipe","floor":"floor_ops","relight":"ray_b","standby":.059,"tint":"cyan"})
	p.bay("isolate","旁路机房","warehouse",11,1,15,6,{"height":9.761,"wall":"wall_pipe","floor":"floor_mesh","tint":"cold","relight":"cutoff","standby":.417})
	p.bay("testlab","氧压监护室","clinic",5,1,10,6,{"height":5.891,"wall":"wall_lab","floor":"floor_lab","tint":"clean"})
	p.bay("hab","六人带压生活舱","warehouse",-4,1,4,9,{"height":8.116,"wall":"wall_rib","floor":"floor_drain","tint":"work","relight":"ray_b","standby":.168})
	p.bay("bridge","试压台","control",-10,1,-5,8,{"height":6.478,"wall":"wall_lab","floor":"floor_ops","tint":"work","relight":"pressure","standby":.415})
	p.bay("intake","负压泵室","pump",-15,1,-11,8,{"height":8.567,"floor":"floor_grate","tint":"sodium","relight":"release","standby":.218})
	p.bay("bed","三号校光厅","blackout",-15,-12,-5,0,{"height":8.196,"floor":"floor_lab","wall":"wall_hab","relight":"ray_c","standby":.046,"tint":"cyan"})
	p.bay("gantry","起吊机检修台","warehouse",-4,-12,4,-4,{"height":11.837,"floor":"floor_grate","tint":"work","relight":"ray_c","standby":.26})
	p.bay("crew","转运值班室","office",5,-12,10,-6,{"height":4.883,"floor":"floor_lab","wall":"wall_hab","tint":"warm"})
	p.bay("signal","闸门控制室","control",5,-5,10,0,{"height":6.533,"floor":"floor_ops","wall":"wall_lab","tint":"blue","relight":"gate","standby":.27})
	p.bay("depot","回收台机库","warehouse",11,-12,15,0,{"height":10.338,"tint":"work","wall":"wall_rib","relight":"gate","standby":.396})
	p.start(-14.327,14.863,N)
	p.passage("dark_a",-11,13,E,"pupil")
	p.passage("ac",-5,11,E,"ray_a")
	p.passage("dark_b",4,14,E,"test")
	p.passage("noon",14,7,N,"ray_b")
	p.passage("over",7,7,N,"cutoff")
	p.passage("airlock",11,4,W,"cutoff")
	p.passage("reception",5,5,W,"tube")
	p.passage("backup",3,10,N,"tube")
	p.passage("compression",-4,2,W,"seat")
	p.passage("support",-4,7,W,"seat")
	p.passage("vac",-10,6,W,"balanced")
	p.passage("rescue",-5,9,N,"balanced")
	p.passage("spanner",-14,9,N,"balanced")
	p.passage("dark_c",-12,1,N,"release")
	p.passage("dark_cc",-8,1,N,"release")
	p.passage("lower",-5,-5,E,"ray_c")
	p.passage("lower_b",-5,-10,E,"ray_c")
	p.passage("brief",4,-9,E,"manual")
	p.passage("review",7,-6,S,"voice")
	p.passage("view_s",4,-4,E,"voice")
	p.passage("to_air",9,0,S,"gate")
	p.passage("end_a",10,-2,E,"gate")
	p.passage("end_b",10,-10,E,"gate")
	p.passage("back_e",14,1,N,"gate")
	p.view(-11,10,E,2,"wall_window")
	p.view(-11,14,E,2,"wall_glazed")
	p.view(-5,12,E,3,"wall_glazed")
	p.view(-2,10,N,4,"wall_glazed")
	p.view(4,8,E,2,"wall_glazed")
	p.view(4,2,E,3,"wall_bridge")
	p.view(4,6,E,1,"wall_medic")
	p.view(-4,4,W,3,"wall_bridge")
	p.view(-9,8,S,3,"wall_glazed")
	p.view(11,2,W,2,"wall_pano")
	p.view(-11,1,N,2,"wall_glazed")
	p.view(-7,1,N,3,"wall_window")
	p.view(-5,-9,E,3,"wall_glazed")
	p.view(-2,-4,S,4,"wall_buckle")
	p.view(5,-8,W,2,"wall_window")
	p.view(10,-9,E,3,"wall_bridge")
	p.view(10,-5,E,3,"wall_bridge")
	p.view(15,-8,E,4,"wall_hvac")
	p.mandate("pupil","key","拿取维修镜片",-15,10,W,"前往换装室的值班柜","转运廊的总线连着停机系统。拿上备用镜片，使用灯具间的光学信号器绕开总线。",{"plate":"EF–4   /   检修","reward":"右侧开门   /   声呐可以显示镜面方向"})
	_optics(p)
	p.task("ray_a","把光引向北面的接收器","跟着青色光束找到第一面镜子。靠近调整或直接射击镜框，每次旋转 45 度。让两面镜子把光送到北墙，声呐可以显示光路和下一步。",{"kind":"flag","point":p.markers["A01"]+Vector3.UP*1.495})
	p.supply("battery_box",-3.798,14.719,E,"取出干燥剂和备用熔断器","从灯具间进入电源室，打开南侧电池组旁的工具箱。",[48,12,6,2,1,3])
	p.mandate("test","switch","闭合二号镜组",2,10,N,"给第二组校光台送电","转到电池组的北面，在转运廊气密门左边送电。留意出风口的蒸汽。",{"plate":"引导   /   B","reward":"光学电源   /   36 V"})
	p.task("ray_b","接通二号校光厅","打开电源室东南角的门。沿着光束调整镜子，使蓝光抵达东墙。镜片侧面对着光时，光可以直穿过去。",{"kind":"flag","point":p.markers["B01"]+Vector3.UP*1.495})
	p.mandate("cutoff","valve","切断舱外旁路",15,2,E,"接上隔离阀","在厅北面的旁路机房把气路和回收台隔开。送气时，回收台必须与生活舱保持隔离。",p.mechanism("hydro",5,330096,{"plate":"回收台   /   旁路","reward":"舱外回路已关闭   /   解除监护室闭锁"}))
	p.task("dust","清除旁路机房的拆解机","把回收机拦在监护室外，保住刚刚分开的两条管线。",{"kind":"defeat","group":"bypass"})
	p.mandate("tube","archive","打印一份新的接诊单",9,1,N,"检查接诊单","去旁路机房西面的氧压监护室。核对急救登记，按原来的位置准备六个座位。",{"plate":"六人换班   /   A","reward":"首席领队，二席协助行走   /   防护门已解锁"})
	p.survey("seat","检查六只席位探头","生活舱是封闭的，沿舷窗从外面逐个检查接诊席。窗下的小型探头连着里面的心电监护仪。",4.9,[
		[1.214,5.157,.987,"02   费恩","协助入座   /   准备就绪",.451],
		[1.214,4.769,.987,"04   伊内斯","医护   /   准备就绪",.637],
		[1.214,4.381,.987,"06   贡纳","设备   /   准备就绪",.597],
		[-1.214,4.381,.987,"05   耿岳","管线   /   准备就绪",.614],
		[-1.214,4.769,.987,"03   马利克","联络   /   准备就绪",.541],
		[-1.214,5.157,.987,"01   莉娅","领队   /   准备就绪",.702]],{"outro":"seats"})
	p.mandate("pressure","panel","调平生活舱与潜水钟",-9,1,N,"让生活舱达到接收压力","到生活舱西面的试压台，参考独立压力表，平衡两边气压。转运闸暂时保持关闭。",p.mechanism("pressure",5,194632,{"plate":"生活舱   /   H–6","reward":"调节中   /   4.60 bar"}))
	p.task("balance","确认均压","留意舱外的计量表。两处指针一致后负压泵室会自动开门。",{"kind":"flag","point":p.point_at(-7.246,2.119,1.526),"target":"balanced","save":false,"after":"station_diagnostics_2"})
	p.mandate("release","valve","隔离真空罐",-15,3,W,"关掉多余的负压泵","穿过试压台西门，绕到泵背后，关闭连着吊具的抽气阀。",{"duration":1.714,"reward":"负压隔离   /   最后一组光学闭锁可操作"})
	p.task("ray_c","接通两端的安全光路","走进北边的校光厅，分别把光送到北墙和东墙的两个接收器。第一处亮绿灯后可以转动同一面镜子，换一条光路。",{"kind":"flag","point":p.markers["C01"]+Vector3.UP*1.495,"award":2})
	p.supply("mounting",-3.017,-6.244,E,"回收停机用的安全插销","进入东面的起吊机检修台。黄色箱子里应该还有一对能锁死回收台的插销。",[64,14,8,2,2,4])
	p.task("clear","腾出转运路线","清除轨道旁的回收机，别让它们带着插销离开。",{"kind":"defeat","group":"retire"})
	p.mandate("manual","switch","交出吊具控制权",3,-12,N,"让吊具留在月池","从起吊机检修台东北角拉下开关，给月池保留一部起吊机。",{"plate":"保留   /   WH–04","reward":"月池本地优先   /   远程请求被拒绝"})
	p.mandate("voice","archive","读取总回收台的工票",10,-7,E,"查出谁还在发布回收指令","去东面的值班室找最近的工票。裁撤值班员之后，仍然有设备在自动签发命令。",{"plate":"值班员   /   F–17","reward":"拆除 B6 号吊具   /   签发人  F–17"})
	p.mandate("gate","panel","截住回收台的调度信号",6,0,S,"阻断自动调度","进南面的闸门控制室，在发射头通电前切断 F–17 的调度线。",p.mechanism("feed",5,116939,{"reward":"远程调度中断   /   F–17 切换至本机作业"}))
	p.mandate("cage","elevator","上行至总回收台",15,-11,E,"接近总回收台","穿过机库北侧的检修道，搭乘东北角的升降机。到现场拔掉那台机器的电源。")
	_boxes(p)
	_first(p)
	_dark(p)
	_station(p)
	_cabinet(p)
	_port(p)
	_testlab(p)
	_intake(p)
	_west(p)
	_final(p)
	_intake_b(p)
	_stories(p)
	_duty(p)
	return p.finish()

static func _optics(p:Deck)->void:
	p.encounters.optics=[]
	_line(p,"ray_a","A",[-9.031,14.985,3],[[-9.031,11.681,1],[-6.126,11.681,0]],[[-6.126,8.949,1]])
	_line(p,"ray_b","B",[6.49,15.131,3],[[6.49,12.482,2],[10.715,12.482,0],[10.715,10.04,2],[7.859,10.04,3],[7.859,7.819,3],[10.715,7.819,2]],[[15.042,7.819,2]])
	_line(p,"ray_c","C",[-14.026,-.012,3],[[-14.026,-4.328,1],[-10.368,-4.328,1],[-10.368,-7.612,3],[-13.031,-7.612,2],[-13.031,-10.661,1],[-7.241,-10.661,3],[-7.241,-7.612,1]],[[-10.368,-12.025,1],[-5.043,-10.661,2]])

static func _line(p:Deck,key:String,letter:String,emitter:Array,plates:Array,receivers:Array)->void:
	var ef=preload("ef4.gd")
	var ports:=[]
	var x:float=emitter[0]
	var z:float=emitter[1]
	var d:int=emitter[2]
	p.thing("foundry/optic_laser",x,z,rad_to_deg(Deck.yaw_facing(ef.DIRS[d])),.0,1.,{"span":Vector3(1.132,2.143,.972)})
	ports.append({"p":p.point_at(x,z,ef.DECK),"dir":d,"kind":"source","number":letter+"00"})
	p.fixture(x+ef.DIRS[d].x*.38,z+ef.DIRS[d].y*.38,"blue",.593,2.441,3.781)
	for i in plates.size():
		var row:Array=plates[i]
		x=row[0]
		z=row[1]
		var handle:=letter+("%02d"%(i+1))
		var pos:=p.point_at(x,z,ef.DECK)
		p.thing("foundry/optic_stand",x,z,.0,.0,1.,{"span":Vector3(.733,1.121,.733)})
		p.device(handle,"mirror","转动 %s 镜  /  45°"%handle,x,z,S,{"bank":key,"repeat":true,"duration":.649,"take_at":.443,
			"locked":"光路已闭锁","tip":"镜框中弹也能让镜面旋转","focus":Vector3(.0,1.482,.0),"pose":"inspect","fixture":true,
			"hit_center":Vector3(.0,1.452,.0),"hit_size":Vector3(.813,.858,.813)})
		ports.append({"p":pos,"kind":"rotor","key":handle,"number":handle,"blade":row[2]})
	for j in receivers.size():
		var target:Array=receivers[j]
		x=target[0]
		z=target[1]
		d=target[2]
		var normal:Vector2i=ef.DIRS[d]
		p.thing("foundry/optic_terminal",x,z,rad_to_deg(Deck.yaw_facing(normal)),.0,1.,{"span":Vector3(1.132,2.143,.856)})
		var name0:="R"+str(j+1)
		ports.append({"p":p.point_at(x,z,ef.DECK),"dir":d,"kind":"collector","number":name0})
		p.signs.append({"text":"接收器","p":p.point_at(x,z,2.786)+Deck.normal(normal)*.068,"face":normal,"w":2.174,"kind":"direction","caption":"EF-4   /   "+name0,"color":"white"})
		p.thing("pillar",x,z,.0,2.137,1.,{"span":Vector3(.126,.871,.117),"stretch":Vector3(.223,.221,.227),"collision":false})
		p.fixture(x+normal.x*.391,z+normal.y*.391,"sodium",.615,2.417,3.49)
	p.encounters.optics.append({"key":key,"letter":letter,"points":ports,"n":plates.size()})

static func _boxes(p:Deck)->void:
	# Common datum with the well in chapter 31. The pressure vessel is sealed.
	p.thing("sl_fixture",.0,1.96,.0,.0,1.,{"span":Vector3(5.049,4.707,7.436)})
	p.thing("sl_fixture",.0,3.732,.0,.0,1.,{"span":Vector3(8.064,4.933,6.607)})
	p.thing("sl_fixture",.0,5.661,.0,.0,1.,{"span":Vector3(8.128,4.978,8.895)})
	p.thing("sl_fixture",.0,7.057,.0,.0,1.,{"span":Vector3(6.851,4.853,4.769)})
	for i in range(1,7):
		var side:=W if i%2==1 else E
		var z:float=[5.157,4.769,4.381][floori(float(i-1)/2.)]
		var x:=float(side.x)*1.214
		p.monitor_post(x,z,side,"%02d"%i,true)

static func _first(p:Deck)->void:
	p.mark_sign("更衣   /   带压区",-15,15,S,"LEAVE   SUITS   HERE")
	p.mark_sign("校光 A",-11,12,E,"LIGHT   LOCK",3.09,2.526)
	p.mark_sign("检修柜",-15,11,W,"EMERGENCY   KIT",3.04,2.666)
	p.display_panel(-14,9,N,"备用控制   /   EF–4",1,.651)
	p.desk(-14.307,9.584,2.5,"镜片领用",1)
	p.desk(-13.682,9.59,-3.2,"出勤   /   0",2,false,false)
	p.bank(-15.247,11.824,W,10,"locker",.276,4)
	p.bank(-12.329,15.207,S,6,"locker",.263,3)
	p.bank(-12.81,9.118,N,7,"locker",.275,1)
	p.seats(-14.061,13.67,E,2)
	p.seats(-13.837,13.663,W,2)
	for i in 2:p.hooks(-15.342,9.026+i*.412,W,i)
	for i in 4:p.hooks(-13.891+i*.374,15.342,S,i+3)
	p.shower(-12.217,11.639,177.)
	p.shower(-12.879,11.625,177.)
	p.shower(-11.552,11.632,177.)
	p.things([["duffel",-14.034,13.57,-78.,.439],["openbag",-13.804,14.079,73.,.448],
		["webbing",-13.723,14.196,62.],["bootrack",-13.33,11.63,-178.],["triangle",-13.246,11.126,163.],
		["terminal_row",-12.814,12.19,-3.],["terminal_row",-12.104,12.182,2.],["terminal_row",-11.476,12.19,1.],
		["rescue",-15.214,14.742,85.],["rescue",-15.212,15.051,93.],["divertags",-14.62,8.691,0.,1.29],
		["rations",-11.568,14.193,-7.],["powerdrum",-11.352,14.551,36.],["cablereel",-13.66,9.6,-4.,.812],
		["hardhat",-13.74,9.69,16.,.811],["cart",-11.837,9.984,-16.],["duffel",-11.456,9.966,23.]])
	p.cabling(-15.048,12.766,E,5,3.85)
	p.light_strip(-14.645,14.311,4,Vector2(.0,-1.38),"warm",3.491,1.491,6.134)
	p.fixture(-11.457,13.039,"cyan",1.137,2.451,5.772)
	p.fixture(-12.836,10.753,"clean",1.438,3.198,6.408)
	p.workshop("dress_kit",-10.861,11.784,W,1)
	p.parts("lint",-13.518,11.737,1)

static func _dark(p:Deck)->void:
	# In the three optical rooms all services crossing a beam run in ceiling trays.
	p.mark_sign("控制台 A",-10,9,N,"EF–4    /    LENS")
	p.mark_sign("配电",-5,10,E,"POWER")
	p.mark_sign("换装",-10,14,W,"LOCKERS")
	p.cabling(-10.131,9.245,E,6,4.178)
	p.cabling(-9.793,14.125,E,5,4.278)
	p.fret(-8.184,9.047,S,7,5.251)
	p.fret(-6.19,9.047,S,7,5.251)
	p.things([["comms_rack",-10.222,9.786,90.],["comms_rack",-10.211,10.063,90.],
		["comms_rack",-10.212,10.383,90.],["powerdrum",-10.078,10.727,59.],
		["roadblock",-7.742,13.819,7.],["cart",-7.22,13.962,-26.],["cable_bin",-6.538,14.626,5.],
		["transit",-5.954,14.76],["transit",-5.944,14.748,21.,.892],["cablereel",-5.649,14.627,21.],
		["pressure",-9.597,15.037,30.],["powerdrum",-9.962,14.805,-4.],
		["freight",-8.476,9.173,1.],["powerdrum",-8.039,9.255,17.],["cart",-7.805,9.112,-27.]])
	p.fixture(-9.083,11.488,"cyan",.441,3.228,6.973)
	p.fixture(-7.462,13.697,"sodium",.535,.481,5.213)
	p.fixture(-5.234,11.707,"sodium",.331,1.819,5.46)
	p.hang(Vector3(-8.184,5.326,12.845),Vector3(-6.19,5.326,14.094),1.408,.029)
	p.hang(Vector3(-8.184,5.326,12.798),Vector3(-6.19,5.326,14.123),1.731,.018)
	p.mark_sign("校光 B",6,7,N,"EF–4    /    BUS   II",3.298)
	p.mark_sign("旁路",15,7,N,"BYPASS")
	p.mark_sign("监护室",8,7,N,"RECEPTION")
	p.mark_sign("配电",5,13,W,"EMERGENCY")
	for x in [5.591,9.343,13.764]:
		p.fret(x,6.993,S,9,7.279,.53)
		p.cabling(x,7.048,S,9,6.545)
		p.hang(Vector3(x,6.52,8.218),Vector3(x,6.515,13.665),1.586,.038)
	p.conduit(15.024,14.628,N,6,false,.116)
	p.conduit(5.016,7.734,S,5,true,.246)
	for z in [8.899,11.268,14.108]:p.fret(5.036,z,E,11,6.925)
	p.things([["battery_bank",13.155,10.397,90.],["hot_air",13.67,9.165,2.],
		["cable_bin",13.686,11.67,2.],["cable_bin",14.332,12.038,-12.],["transit",13.758,12.212],
		["weather_rack",13.694,15.043,181.],["weather_rack",12.61,15.043,181.],["weather_rack",11.53,15.043,181.],
		["powerdrum",11.05,14.814,-18.],["powerdrum",10.724,14.815,21.],["powerdrum",10.344,14.827,26.],
		["transit",9.972,14.855,8.],["cart",9.64,14.127,34.],["comms_rack",6.103,9.156,92.],
		["comms_rack",6.081,9.452,92.],["comms_rack",6.067,9.75,92.],["powerdrum",6.061,10.117,-17.],
		["cart",7.914,14.395,9.],["roadblock",8.728,14.61,-66.],["barrel",8.023,14.716],
		["freight",11.856,8.984,-3.],["powerdrum",12.228,9.057,9.],["powerdrum",12.248,9.438,-7.]])
	p.light_strip(5.959,8.875,3,Vector2(.0,1.693),"blue",3.116,.53,6.442)
	p.light_strip(10.73,8.572,4,Vector2(.0,2.114),"cyan",3.391,.545,6.316)
	p.light_strip(14.714,8.031,3,Vector2(.0,3.316),"sodium",.873,.519,5.226)
	p.emit_steam(14.884,11.261,2.774,Vector3(-2.316,1.776,.683),.98,.092)
	p.parts("button_b",13.446,12.348,2)
	p.mark_sign("双端校验",-14,-12,N,"EF–4    /    MANIFOLD",3.137)
	p.mark_sign("安全接收",-5,-12,E,"R2    /    RELAY")
	p.mark_sign("吊机",-5,-4,E,"CRANE   HALL")
	p.mark_sign("吊机",-5,-11,E,"WH–04")
	for x in [-14.636,-11.826,-8.839,-5.788]:
		p.fret(x,-12.013,S,13,7.466,.711)
		p.cabling(x,-12.013,S,13,6.762)
		for z in [-10.189,-4.645]:p.hang(Vector3(x,6.937,z),Vector3(x,6.937,z+3.92),2.086,.044)
	for z in [-10.144,-6.238,-2.482]:p.fret(-15.032,z,E,11,7.134,.463)
	p.conduit(-14.946,-11.668,S,8,true,.134)
	p.conduit(-5.18,-.157,N,4,false,.317)
	p.series(-12.226,-.036,S,12,"comms_rack",.298)
	p.things([["cart",-7.899,-1.526,-12.],["cable_bin",-10.348,-1.951,-7.],
		["cable_bin",-9.436,-1.755,-8.],["powerdrum",-8.723,-1.704,4.],["powerdrum",-8.323,-1.796,-7.],
		["weather_rack",-6.73,-1.962,17.],["transit",-6.412,-1.428,-7.],["pressure",-6.127,-1.772,51.],
		["comms_rack",-8.787,-12.216],["comms_rack",-8.457,-12.216],["comms_rack",-8.127,-12.216],
		["transit",-7.668,-12.072,5.],["transit",-7.701,-12.07,-7.,.894],
		["powerdrum",-7.287,-12.059,-16.],["cart",-6.844,-12.012,-11.],
		["cable_bin",-14.047,-9.925,86.],["barrel",-14.043,-9.283],["barrel",-13.746,-9.151],
		["cart",-12.039,-11.943,3.],["transit",-12.478,-11.99,-7.],["transit",-12.887,-12.02,6.],
		["roadblock",-14.781,-6.96,91.],["transit",-14.893,-.195,2.],
		["powerdrum",-14.853,-.594,16.],["powerdrum",-14.809,-.978,27.]])
	p.light_strip(-14.417,-10.976,5,Vector2(.0,2.284),"blue",2.938,.396,6.476)
	p.light_strip(-10.786,-11.476,5,Vector2(.0,2.614),"cyan",3.516,.487,6.819)
	p.light_strip(-6.913,-10.098,4,Vector2(.0,2.836),"blue",3.916,.417,6.116)
	p.light_strip(-6.073,-9.289,3,Vector2(.0,2.755),"sodium",.738,.34,4.576)
	p.fixture(-11.038,-.89,"sodium",.537,2.617,6.937)
	p.emit_steam(-14.072,-9.84,2.571,Vector3(2.116,1.172,-.315),.734,.076)
	p.kit_box("spare_c",-5.974,-6.199,W,1)

static func _station(p:Deck)->void:
	p.mark_sign("灯具间",-4,12,W,"EF–4   /   I")
	p.mark_sign("校光厅",4,13,E,"EF–4   /   II")
	p.mark_sign("备份供电",0,15,S,"ISOLATION   BATTERY",3.256,3.051)
	p.mark_sign("转运舷窗",0,10,N,"HABITAT   /   H6",3.35,3.374)
	p.display_panel(-3,10,N,"本地切换",1)
	p.thing("battery_bank",-1.793,12.739)
	p.thing("battery_bank",1.207,12.781)
	p.thing("battery_bank",.31,14.734,180.)
	p.conduit(-3.884,14.055,N,3,false,.216)
	p.cabling(-3.991,13.815,E,9,5.868)
	p.cabling(2.953,10.032,S,6,5.856)
	p.pillars([[-3.178,12.899],[-.279,12.899],[2.887,12.899],[-3.224,14.169],[2.863,14.21]],7.645,.62)
	p.fret(-4.019,12.899,E,9,6.981,.613)
	p.fret(-4.019,14.19,E,9,6.981,.613)
	p.series(-2.89,15.061,S,6,"comms_rack",.303)
	p.series(4.172,10.577,E,7,"comms_rack",.319)
	p.service(3.219,10.887,135.,"电流   /   93 A",2)
	p.service(-2.632,10.312,11.,"负荷   /   19%",1)
	p.steam("vent_a",1,10,N,6.041,"test",.671,"ray_a")
	p.things([["cart",-3.262,14.342,47.],["barrel",-2.866,14.317],["powerdrum",-2.55,14.198,61.],
		["transit",1.948,15.112,-4.],["transit",1.95,15.096,5.,.893],["cable_bin",3.22,15.019,-2.],
		["powerdrum",3.76,14.941,23.],["cart",3.586,12.247,22.],["transit",3.67,12.614,2.],
		["powerdrum",3.468,12.925,-3.],["pressure",-2.734,11.759,37.],["cart",-1.924,11.945,115.]])
	p.fixture(-3.124,14.826,"warm",1.61,2.964,5.137)
	p.light_strip(-2.45,11.749,4,Vector2(1.711,.0),"sodium",3.146,1.113,6.128)
	p.light_strip(-1.56,13.794,4,Vector2(1.649,.0),"blue",2.673,.907,5.475)
	p.emit_steam(3.622,14.931,3.764,Vector3(-3.73,1.88,-.136),1.098,.128)
	# Bypass. Isolated after a verified dry pressure test.
	p.mark_sign("监护室",11,5,W,"TEST   &   INTAKE")
	p.mark_sign("校光厅",13,6,S,"EF–4   /   II")
	p.mark_sign("隔离",15,3,E,"V–79",3.016,2.731)
	p.gas_bank(11.147,1.183,N,5,.787)
	p.thing("brine_pump",13.414,3.751,-2.)
	p.thing("drying_tower",11.328,2.669,90.)
	p.conduit(14.938,3.226,S,4,true,.18)
	p.conduit(14.676,3.189,S,4,false,.347)
	p.cabling(12.874,1.011,S,6,5.498)
	p.cabling(11.206,4.961,E,5,6.114)
	p.pillars([[12.634,2.849],[12.663,4.821],[14.467,2.846]],9.681,.554)
	p.things([["powerdrum",12.131,2.947,-13.],["cable_bin",11.451,5.857,-4.],
		["cart",11.484,5.217,45.],["barrel",12.118,5.957],["transit",12.477,6.012,2.],
		["pressure",14.651,1.081,12.],["barrel",14.931,1.053],["hot_air",13.266,3.071,174.]])
	p.emit_steam(11.415,3.054,7.017,Vector3(3.14,1.427,.446),1.104,.145)
	p.emit_steam(14.741,5.716,2.616,Vector3(-2.916,2.711,.767),.883,.091)
	p.light_strip(12.259,5.539,3,Vector2(1.081,.0),"sodium",3.663,1.116,6.311)
	p.light_strip(13.949,1.645,3,Vector2(.0,1.916),"clean",3.616,1.227,6.371)
	p.kit_box("gauge",11.147,4.856,E,1)

static func _cabinet(p:Deck)->void:
	p.mark_sign("手动回转",2,-12,N,"WH–04",3.054,2.68)
	p.mark_sign("值班室",4,-8,E,"ROSTER")
	p.mark_sign("校光 C",-4,-4,W,"EF–4   /   III")
	p.mark_sign("校光 C",-4,-11,W,"EF–4   /   III")
	p.mark_sign("月池",0,-4,S,"LIFT   ONLY",3.354,4.824)
	p.mark_sign("操作柜",4,-12,E,"LOCAL")
	for z in [-11.534,-8.452,-5.538]:
		p.fret(-3.983,z,E,9,10.83,.814)
		p.fret(-3.986,z+.251,E,9,10.29,.42)
		p.cabling(-3.997,z,E,9,9.829)
		p.pillars([[-3.285,z],[3.273,z]],10.871,.924)
		p.hang(Vector3(-3.272,9.871,z),Vector3(.174,9.816,z),1.756,.056)
		p.hang(Vector3(.174,9.815,z),Vector3(3.261,9.871,z),2.261,.039)
		p.hang(Vector3(.174,9.815,z),Vector3(3.262,9.871,z),1.709,.043)
	for x in [-1.626,1.616]:p.fret(x,-12.044,S,9,9.672,.87)
	p.hoist(-1.649,-6.104,90.,9.576,5.392,"manual",-2.531)
	p.hoist(1.597,-9.832,90.,9.599,5.743,"manual",-2.113)
	p.winch(-2.031,-9.246,90.,"manual",114.,2.237,3.747)
	p.winch(-.683,-6.883,-90.,"manual",151.,1.272,3.264)
	p.rail("track",1,-12,S,8,"ray_c","manual",.016,17.86)
	p.steam("line_c",-4,-8,W,7.221,"manual",.119,"ray_c")
	p.thing("shutter",-.582,-12.262)
	p.thing("mill_bed",3.131,-10.465,90.)
	p.thing("sled",-2.191,-11.086,43.)
	p.thing("wagon",-.483,-4.536,0.)
	p.thing("shutter",4.253,-6.697,-90.)
	p.conduit(-4.171,-9.124,S,3,true,.217)
	p.things([["cable_bin",-2.169,-5.117,7.],["powerdrum",-2.662,-5.144,9.],
		["transit",-3.694,-6.751,-7.],["transit",-3.712,-6.719,11.,.888],
		["pressure",-3.386,-6.675,17.],["powerdrum",-2.313,-6.696,-12.],
		["pipe_burst",-2.222,-7.463,-93.],["powerdrum",-1.654,-7.777,12.],["powerdrum",-1.886,-7.902,27.],
		["cable_bin",2.864,-7.226,-6.],["pressure",2.438,-6.818,-6.],["barrel",2.874,-6.798],
		["cart",3.681,-8.006,-52.],["cart",3.096,-4.272,71.],["powerdrum",2.701,-4.173,21.],
		["cable_bin",1.93,-4.198,-3.],["freight",-2.378,-4.374,5.],["barrel",-2.683,-4.388],
		["roadblock",2.443,-11.284,-54.],["roadblock",-.037,-11.556,7.],["barrel",.456,-10.93]])
	p.light_strip(-2.981,-10.117,3,Vector2(.0,2.997),"sodium",3.876,1.577,7.187)
	p.light_strip(3.189,-11.652,4,Vector2(.0,2.284),"blue",3.748,1.25,6.53)
	p.light_strip(.428,-10.89,3,Vector2(.0,2.747),"work",4.876,1.493,7.783)
	p.fixture(-2.701,-6.179,"warm",1.364,2.71,5.137)
	p.emit_steam(-2.896,-8.237,5.644,Vector3(5.698,3.172,1.015),1.375,.178)
	p.emit_steam(3.89,-5.028,3.478,Vector3(-4.137,3.712,-.19),1.151,.137)
	p.kit_box("toolbelt",3.916,-4.814,W,1)
	p.parts("lockpin",-3.061,-6.947,1,.0)

static func _port(p:Deck)->void:
	p.mark_sign("监护",4,1,E,"TRIAGE")
	p.mark_sign("试压",-4,3,W,"H6    /    EQUALISE")
	p.mark_sign("试压",-4,8,W,"H6    /    EQUALISE")
	p.mark_sign("禁止解锁",0,1,N,"TRANSFER   UNDER   PRESSURE",3.617,5.843)
	p.mark_sign("非授权勿入",2,9,S,"CLEAN   AREA",3.413,2.762)
	for z in [2.271,5.119,7.526]:
		p.fret(-4.038,z,E,9,7.134,.713)
		p.hang(Vector3(-2.832,7.164,z),Vector3(-.884,7.164,z),.883,.037)
		p.hang(Vector3(2.832,7.164,z),Vector3(.884,7.164,z),1.216,.032)
	for x in [-2.792,2.792]:
		p.cabling(x,1.,S,9,6.421)
		p.fret(x,1.,S,9,6.732,.547)
		p.light_strip(x*.68,2.774,3,Vector2(.0,2.471),"work",4.285,1.341,6.566)
	p.pillars([[-2.792,2.271],[-2.792,7.526],[2.792,2.271],[2.792,7.526]],7.92,.77)
	p.fixture(.068,8.214,"sodium",1.215,3.364,5.739)
	p.fixture(-1.289,1.374,"sodium",1.713,3.431,5.666)
	p.fixture(1.296,1.418,"sodium",1.419,3.431,5.666)
	p.light_strip(-2.428,5.554,2,Vector2(4.856,.0),"warm",.721,.516,4.592)
	p.conduit(-3.761,1.042,E,3,true,.272)
	p.conduit(1.674,1.058,E,3,false,.277)
	p.conduit(-4.019,3.576,S,3,false,.214)
	p.gas_bank(3.744,6.646,E,3,.847)
	p.gas_bank(-3.772,8.78,S,3,.799)
	p.air(4.048,2.564,-90.)
	p.air(4.047,3.344,-90.)
	p.air(-3.587,5.974,90.)
	p.service(-2.942,3.41,91.,"生命保障   /   Ⅰ",1)
	p.service(-2.942,3.954,91.,"生命保障   /   Ⅱ",1)
	p.service(3.372,5.96,-94.,"呼吸用气   /   备用",2)
	p.things([["stretcher",2.717,3.968,81.],["stretcher",3.241,3.956,91.],
		["medkit",3.457,4.123,17.],["cart",2.681,3.457,31.],["cart",2.364,3.668,77.],
		["oxygen",3.092,6.712,17.],["hot_air",2.409,7.553,156.],
		["flatwheel",2.298,7.973,17.],["powerdrum",2.197,8.365,17.],["cart",1.952,8.115,27.],
		["cable_bin",-1.561,8.967,-3.],["pressure",-1.459,8.514,35.],["transit",-3.682,3.187],
		["cart",-3.014,4.427,-7.],["cart",-3.472,4.564,69.],["medkit",-3.776,3.197,24.,.889],
		["terminal_row",-2.786,6.481,90.],["terminal_row",-2.784,5.761,90.],["bootrack",-3.09,5.327,-19.],
		["triangle",-2.21,2.141,87.],["triangle",2.196,2.213,-91.]])
	p.kit_box("dry_pack",-3.147,8.063,N,1)

static func _testlab(p:Deck)->void:
	p.mark_sign("接诊",5,6,W,"H6   /   PORTS")
	p.mark_sign("校光厅",8,6,S,"EF–4   /   II")
	p.mark_sign("旁路",10,5,E,"BYPASS")
	p.mark_sign("医护台",8,1,N,"VITALS")
	p.display_panel(6,1,N,"接诊登记   /   名单",1)
	p.display_panel(7,1,N,"主舱氧分压",1)
	p.desk(6.487,1.518,0.,"床位分配",0)
	p.desk(7.164,1.511,0.,"医疗保障",1)
	p.desk(7.831,1.512,0.,"接诊员",2,false)
	p.bank(5.278,1.087,N,2,"sample_fridge",.532)
	p.bank(10.084,1.595,E,4,"sample_fridge",.52)
	p.ward_row(8.811,5.663,S,2,1,true,.985)
	p.ward_row(5.512,3.365,W,2,0,true,.951)
	p.air(8.78,6.196,178.)
	p.air(9.752,6.19,179.)
	p.air(4.837,3.446,90.)
	p.air(4.837,4.314,90.)
	p.seats(6.193,6.178,S)
	p.series(6.824,3.218,N,3,"reception",.792)
	p.seats(6.971,3.849,S,2)
	p.things([["medkit",6.632,3.21,-17.,1.137],["scraps",7.304,3.206,6.,1.135],
		["chart",8.626,3.202,13.,1.138],["cart",8.906,2.873,-15.],["ivstand",9.154,2.517,12.],
		["tray",7.688,1.627,7.,.816],["coffee",8.03,1.571,3.,.808],
		["stretcher",7.953,4.599,-7.],["cart",7.57,4.719,-36.],
		["oxygen",8.374,4.592,4.],["oxygen",8.399,4.681,-16.],["cart",9.016,4.833,75.],
		["openbag",7.621,3.841,-138.,.457],["hardhat",7.518,3.676,26.],
		["bootrack",5.318,5.977,36.],["coverall",5.048,6.309,180.,.443],["coathooks",5.08,6.368,180.,1.354]])
	p.light_strip(6.028,2.271,3,Vector2(1.413,.0),"work",3.534,1.488,6.984)
	p.light_strip(5.598,4.943,3,Vector2(1.856,.0),"clean",3.47,1.396,6.511)
	p.fixture(9.637,5.06,"warm",1.284,2.917,5.248)
	p.cabling(5.03,2.767,E,6,4.918)
	p.cabling(5.03,4.167,E,6,4.918)
	p.fret(7.812,1.004,S,6,5.378)
	p.parts("tabs",5.975,5.887,1)

static func _intake(p:Deck)->void:
	p.mark_sign("试压台",-8,1,N,"H6   /   4.60 BAR")
	p.mark_sign("负压泵室",-10,5,W,"PUMPS    4–9")
	p.mark_sign("接诊",-5,3,E,"HABITAT")
	p.mark_sign("更衣",-5,8,S,"SUITS")
	p.display_panel(-7,1,N,"转运压力",1)
	p.display_panel(-6,1,N,"舱外压力",1)
	p.plot(-7.238,2.106,.0,"压力平衡   /   H6",1)
	p.service(-7.959,2.641,43.,"调节泵",0)
	p.service(-6.485,2.624,-39.,"温度   /   B6",1)
	p.desk(-5.635,4.297,-90.,"压力曲线",2)
	p.desk(-5.633,4.967,-90.,"护理记录",1,false)
	p.seats(-9.992,3.037,W,3)
	p.series(-10.171,6.981,W,5,"comms_rack",.294)
	p.series(-7.52,7.74,S,6,"comms_rack",.287)
	p.plot(-7.621,5.976,16.,"吊具接口   /   9B",0)
	p.things([["seat",-7.75,6.523,164.],["seat",-8.338,6.064,51.],["headphones",-6.855,5.843,-34.],
		["tea",-7.259,6.451,7.],["stool",-6.87,5.667,117.],["cart",-8.693,3.377,21.],
		["chart",-5.756,4.998,-16.,.812],["openbag",-6.548,4.138,-52.],
		["duffel",-9.975,3.616,31.,.441],["barrel",-9.522,7.867],["powerdrum",-9.263,7.916,-9.],
		["barrel",-9.519,7.529],["pressure",-8.982,7.713,18.],["cart",-7.482,7.226,35.]])
	p.cabling(-9.827,3.782,E,6,5.817)
	p.cabling(-9.827,7.482,E,6,5.817)
	p.light_strip(-8.926,2.248,3,Vector2(1.728,.0),"blue",3.418,1.376,6.532)
	p.light_strip(-9.356,6.846,4,Vector2(1.394,.0),"work",3.513,1.293,6.326)
	p.workshop("analogue",-9.871,1.841,E,2)
	p.parts("comboard",-6.728,7.381,1)

static func _west(p:Deck)->void:
	p.mark_sign("试压",-11,7,E,"H6")
	p.mark_sign("校光 C",-13,1,N,"EF–4   /   III")
	p.mark_sign("负压",-15,2,W,"B–8   /   AUX")
	p.conduit(-15.011,4.174,S,4,true)
	p.conduit(-14.695,4.153,S,4,false,.288)
	p.conduit(-11.094,1.159,S,4,false,.211)
	p.cabling(-14.937,2.941,E,5,6.221)
	p.cabling(-14.941,5.546,E,5,6.221)
	p.thing("brine_pump",-13.936,3.398,90.)
	p.thing("brine_pump",-12.362,4.143,-90.)
	p.thing("tank_industrial",-14.982,1.474,13.)
	p.thing("tank_industrial",-14.157,1.504,-7.)
	p.thing("pump_skid",-12.887,6.892)
	p.thing("pump_skid",-11.631,6.886)
	p.hoist(-13.816,3.396,90.,7.317,1.93,"release",-.72)
	p.hoist(-12.351,4.136,.0,7.386,2.07)
	p.rail("return",-14,8,N,3,"balanced","release",.333,14.46)
	p.steam("machine",-11,5,E,7.419,"release",.896,"balanced")
	p.gas_bank(-12.902,8.026,S,3,.797)
	p.things([["transit",-14.948,7.958,11.],["transit",-14.936,7.938,17.,.895],["barrel",-15.069,7.542],
		["pressure",-14.788,7.54,6.],["powerdrum",-11.729,3.518,-16.],["powerdrum",-11.424,3.715,-27.],
		["cart",-12.183,1.743,-25.],["cart",-13.448,2.011,32.],["barrel",-13.195,1.366],
		["barrel",-13.573,1.02],["powerdrum",-12.861,1.338,-21.]])
	p.emit_steam(-12.636,4.427,4.416,Vector3(2.914,2.389,-1.641),1.097,.134)
	p.emit_steam(-14.639,6.342,2.663,Vector3(1.723,4.246,.128),1.031,.143)
	p.light_strip(-13.889,1.982,4,Vector2(.0,1.782),"sodium",3.774,1.37,6.927)
	p.light_strip(-11.448,1.76,3,Vector2(.0,2.319),"cyan",3.311,1.124,6.044)
	p.kit_box("backfeed",-11.052,5.697,W,0)

static func _final(p:Deck)->void:
	p.mark_sign("检修台",5,-10,W,"WH–04")
	p.mark_sign("查票",10,-6,E,"DAILY   ORDERS")
	p.mark_sign("闸控",8,-6,S,"GATE   CTRL")
	p.mark_sign("机库",10,-11,E,"R–17")
	p.display_panel(6,-12,N,"作业请求   /   回收",2)
	p.display_panel(8,-12,N,"值守名册   /   自动",1)
	p.series(5.048,-11.84,W,3,"records_shelf",.732)
	p.series(5.361,-5.989,S,3,"records_shelf",.71)
	p.series(10.133,-11.927,E,2,"locker",.296)
	p.seats(10.037,-9.177,E,3)
	p.desk(6.135,-11.178,0.,"签发   /   27",2)
	p.desk(6.802,-11.176,0.,"退回   /   0",1)
	p.desk(7.964,-11.176,1.,"接收台",2,false)
	p.desk(8.651,-11.168,-1.,"备用校验",1)
	p.meals(6.424,-7.582,3.,2)
	p.meals(7.297,-7.547,-4.,3)
	p.seats(5.272,-7.778,W,2)
	p.bank(8.15,-5.947,S,4,"locker",.284,0)
	p.hooks(9.609,-5.677,S,1)
	p.plot(7.956,-9.55,0.,"工票   /   复核",1)
	p.workshop("press_station",9.44,-11.743,S,2)
	p.things([["galley",5.686,-6.911,177.],["galley",6.281,-6.889,178.],
		["coffee",5.819,-6.866,177.,.928],["bootrack",9.754,-6.346,6.],["cart",7.077,-9.181,-116.],
		["scraps",7.948,-11.106,11.,.813],["cablereel",8.126,-11.189,-25.,.813],
		["transit",9.645,-7.973,-8.],["duffel",9.635,-7.981,11.,.884],["seat",8.432,-8.952,-113.],
		["seat",7.81,-9.001,166.],["rations",6.838,-6.733,-4.],["rations",6.851,-6.755,24.,.508]])
	p.light_strip(6.481,-10.268,3,Vector2(1.438,.0),"clean",3.193,1.276,6.37)
	p.light_strip(5.939,-7.054,3,Vector2(1.796,.0),"warm",3.132,1.174,6.338)
	p.cabling(5.027,-8.944,E,6,4.296)
	p.cabling(5.024,-11.443,E,6,4.296)
	p.mark_sign("值班",6,-5,N,"ORDERS")
	p.mark_sign("机库",10,-1,E,"R–17")
	p.mark_sign("接诊",8,0,S,"RETURN")
	p.display_panel(5,-3,W,"交通管制",2)
	p.display_panel(5,-2,W,"月池   /   禁入",2)
	p.plot(7.637,-2.147,-18.,"调度代理   /   F–17",2)
	p.desk(6.021,-2.118,90.,"值班",0)
	p.desk(6.021,-2.769,90.,"远程授权",1)
	p.desk(8.719,-3.98,0.,"二级回路",2)
	p.desk(9.37,-3.969,-2.,"作业明细",0)
	p.bank(4.973,-1.016,W,4,"comms_rack",.293)
	p.bank(10.167,-1.02,E,4,"comms_rack",.293)
	p.service(7.219,-.725,178.,"呼叫台",2)
	p.service(7.822,-.712,178.,"吊具操作",1)
	p.things([["pressure",8.803,-4.82,-7.],["transit",9.11,-4.816,-4.],
		["cablereel",9.088,-4.813,6.,.895],["transit",9.492,-4.812,8.],["seat",8.347,-2.647,-31.],
		["barrel",5.514,-4.947],["powerdrum",5.785,-4.738,-17.],["cart",6.573,-3.7,31.],
		["headphones",8.735,-3.887,4.,.816],["mug",8.996,-3.845,0.,.819]])
	p.light_strip(5.871,-3.534,3,Vector2(1.577,.0),"work",3.271,1.152,6.488)
	p.light_strip(5.834,-1.042,3,Vector2(1.775,.0),"blue",2.774,1.153,6.214)
	p.parts("headset",9.438,-4.263,2)

static func _intake_b(p:Deck)->void:
	p.mark_sign("上行",15,-12,E,"F–17   ACCESS",3.097,2.746)
	p.mark_sign("回收台",14,-12,N,"CRANE   MASTER",3.253,2.27)
	p.mark_sign("控制室",11,-3,W,"GATE")
	p.mark_sign("值班",11,-9,W,"ORDERS")
	p.mark_sign("气体旁路",13,0,S,"BYPASS")
	p.thing("shutter",12.179,-12.259)
	p.thing("shutter",12.277,.272,180.)
	p.thing("twin_bed",12.246,-7.993,90.)
	p.thing("twin_bed",12.206,-5.736,90.)
	p.thing("gen_block",14.867,-2.625,178.)
	p.thing("sled",12.877,-2.953,-41.)
	p.thing("sled",12.519,-10.829,33.)
	p.thing("cable_vault",11.483,-1.051,0.)
	p.conduit(15.101,-9.372,S,6,false,.19)
	p.conduit(14.748,-9.353,S,6,true,.447)
	p.hoist(12.384,-10.927,.0,8.516,3.741,"gate",-1.673)
	p.rail("intake",14,-11,S,9,"gate","",.736,14.53)
	p.steam("last",15,-6,E,6.249,"",.312,"gate")
	p.pillars([[10.946,-8.224],[10.944,-4.856],[14.437,-3.933],[14.353,-9.941]],10.083,.794)
	for z in [-10.721,-7.387,-4.884,-2.474]:
		p.fret(11.,z,E,5,9.672,.628)
		p.hang(Vector3(11.069,9.616,z),Vector3(14.793,9.622,z),2.247,.053)
	p.cabling(14.108,-12.016,S,13,7.27)
	p.things([["transit",11.226,-3.639,7.],["powerdrum",11.62,-3.637,6.],["powerdrum",11.726,-3.913,-19.],
		["cable_bin",12.653,-4.417,-4.],["barrel",11.952,-4.383],["barrel",12.189,-4.056],
		["cart",13.032,-9.549,-33.],["pressure",11.984,-9.35,14.],
		["cable_bin",11.182,-11.166,84.],["transit",11.318,-11.78,1.],["transit",11.299,-11.78,9.,.893],
		["barrel",13.165,-11.945],["barrel",12.876,-11.782],["powerdrum",14.763,-9.989,-19.],
		["powerdrum",14.747,-9.674,41.],["roadblock",13.069,-1.178,-12.],["cart",13.364,-7.973,31.]])
	p.emit_steam(12.444,-7.836,7.568,Vector3(3.112,1.847,-1.252),1.177,.174)
	p.emit_steam(12.379,-5.806,7.531,Vector3(3.711,1.534,1.147),1.082,.116)
	p.light_strip(11.669,-10.377,4,Vector2(.0,2.632),"work",3.444,1.32,6.52)
	p.light_strip(14.438,-11.267,5,Vector2(.0,2.633),"sodium",3.324,1.566,6.499)
	p.kit_box("last_box",14.982,-11.913,S,2)

static func _stories(p:Deck)->void:
	p.thing("writing",-13.242,9.064,0.)
	p.readout("by_hand",-13.216,9.066,.776,"玻璃上的手印","器材科   /   镜片领用须知","调一次四十五度，镜子沿顺时针方向转动。要是转过了头，别拧回去。继续转，四下就能绕回来。\n\n再有谁拿着保温杯在镜面上捂手印，年底就把这套检修镜寄给他当新年礼物。",S)
	p.thing("writing",-1.487,10.064,0.)
	p.readout("old_load",-1.473,10.076,.776,"第七把椅子","转运廊   /   配电班记事","原本给生活舱里面接了六部电话。谁在外面陪夜，就坐到第七把椅子上，戴副耳机。\n\n值班室裁撤那天，伊内斯把这把椅子搬进了泵房。她说有个人一听见外面有人咳嗽，就能睡着。",S)
	p.thing("writing",9.575,2.068,180.)
	p.readout("hazel",9.591,2.069,.775,"左脚","伊内斯   /   接诊班","费恩左脚踝的伤没好透。过闸时帮他托一下左边，他会说不需要。不要和他争，就说是让他帮忙扶着你。\n\n药在靠门那只绿色袋子里，眼镜也在里面。",N)
	p.thing("writing",-9.908,4.907,90.)
	p.readout("proof_test",-9.908,4.926,.775,"给白班","最后一班试压员   /   耿岳","均压到了，可能两边的针都不动。去摸一下窗框。舱里的人看得见你的手。\n\n昨晚我也试过一遍。女儿在外面举着手，好像在打招呼。出来才知道，她在窗上找谁的手指最长。",E)
	p.thing("writing",8.894,-7.537,-90.)
	p.readout("delegation",8.891,-7.514,.777,"授权人","站务   /   未发出的回函","值班员离站，作业申请将转发至最近的维护设备。此前的问题已经解决，机器能够自行确认回收对象。\n\n还剩一件小事。申请清除吊具的机器，恰好就是负责批准这份申请的那一台。\n\n请在首班船出航前回电。",W)

static func _duty(p:Deck)->void:
	p.unit("spider",-2.863,11.162,S,"feed","ray_a")
	p.unit("wisp",2.672,13.248,W,"feed","ray_a",[[2.117,11.321],[-1.674,12.224]])
	p.unit("cutter",11.734,5.272,N,"bypass","cutoff")
	p.unit("spider",12.154,1.614,E,"bypass","cutoff")
	p.unit("loader",14.961,4.819,N,"bypass","cutoff")
	p.unit("sentry",-13.122,5.214,S,"vacuum","balanced")
	p.unit("spider",-11.816,2.454,S,"vacuum","balanced")
	p.unit("condor",2.113,-7.917,W,"retire","mounting")
	p.unit("spider",-.111,-5.082,W,"retire","mounting")
	p.unit("cutter",-.774,-10.233,W,"retire","mounting")
	p.unit("bulwark",2.576,-6.176,N,"retire","mounting")
	p.unit("wisp",14.686,-4.443,W,"door","gate",[[12.47,-8.77],[13.786,-2.481]])
	p.unit("spider",14.121,-10.632,S,"door","gate")
