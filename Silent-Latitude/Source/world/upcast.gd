extends RefCounted
## Pumping station 6. The glassed-in high side is 34 m above the entrance.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func riser() -> Deck:
	var p:=Deck.new("riser","上升管廊","临界深度")
	p.index=23
	p.preset="amber"
	p.encounters.climb=true
	p.bay("intake","下层换鞋间","cabins",-12,9,-7,13,{"height":4.69,"floor":"floor_drain","wall":"wall_hab"})
	p.bay("lower","进汽箱","engine",-12,4,-7,8,{"height":10.46,"floor":"floor_grate","tint":"cyan"})
	p.bay("start","上行发车台","warehouse",-6,4,4,10,{"height":11.395,"floor":"floor_mesh","tint":"sodium","relight":"bus","standby":.42})
	p.bay("idle","牵引电机房","engine",5,4,11,10,{"height":9.666,"floor":"floor_grate","tint":"cold","relight":"bus","standby":.28})
	p.bay("verify","无损检测室","lab",5,11,11,14,{"height":6.417,"floor":"floor_drain"})
	p.bay("cart","回收轨道","tunnel",-6,11,4,14,{"height":7.418,"floor":"floor_grate","tint":"work"})
	p.bay("shaft","六号检修井","engine",-3,-3,3,3,{"height":44.,"wall":"wall_rib","automatic":false,"furnish":false})
	p.bay("face","上行到达台","warehouse",-4,-9,5,-4,{"y":34.,"height":10.,"floor":"floor_grate","tint":"work"})
	p.bay("ring","高压输送环","pump",-12,-9,-5,-4,{"y":34.,"height":11.78,"relight":"discharge","standby":.532})
	p.bay("loop","回流罐","engine",-12,-17,-5,-10,{"y":34.,"height":12.8,"floor":"floor_mesh","wall":"wall_rib","tint":"cyan"})
	p.bay("slide","高压干道","tunnel",-4,-17,5,-15,{"y":34.,"height":6.648,"floor":"floor_mesh","tint":"cold"})
	p.bay("surge","应急冷却舱","control",-4,-14,5,-10,{"y":34.,"height":7.36,"floor":"floor_ops","wall":"wall_lab","tint":"clean"})
	p.bay("hot","定压组","engine",6,-17,12,-9,{"y":34.,"height":13.666,"floor":"floor_grate","wall":"wall_rib","tint":"sodium"})
	p.bay("elect","记录分站","office",6,-8,12,-4,{"y":34.,"height":6.317,"floor":"floor_ops","tint":"warm"})
	p.passage("shoes",-11,9,N)
	p.passage("base",-7,5,E,"low")
	p.passage("transfer",-6,10,S,"train")
	p.passage("train_e",4,13,E,"train")
	p.passage("volt",10,11,N,"bus")
	p.passage("motor_w",5,6,W,"bus")
	p.passage("loop_w",5,10,W,"bus")
	p.passage("well",0,4,N,"clutch")
	p.passage("high",0,-3,N,"landed")
	p.passage("red",-4,-5,W,"blind")
	p.passage("ring_a",-11,-9,N,"blind")
	p.passage("ring_b",-6,-9,N,"discharge")
	p.passage("slide",-5,-16,E,"discharge")
	p.passage("swap",-5,-12,E,"cold")
	p.passage("cold",1,-15,S,"discharge")
	p.passage("feed",5,-16,E,"discharge")
	p.passage("limit",5,-11,E,"cold")
	p.passage("return",1,-10,S,"cold")
	p.passage("station_2",5,-6,E,"lock")
	p.passage("station_1",9,-9,S,"lock")
	p.view(-7,10,E,2,"wall_bridge")
	p.view(-4,10,S,3,"wall_glazed")
	p.view(7,10,S,3,"wall_glazed")
	p.view(2,-9,N,3,"wall_bridge")
	p.view(-4,-10,S,2,"wall_bridge")
	p.view(8,-8,N,1,"wall_window")
	p.view(6,-7,W,1,"wall_window")
	p.start(-7.688,12.65,W)
	p.mandate("tag","card","登记检修台班",-12,11,W,"找到上行检修班的卡片","换鞋间西墙留着上一次检修的记录。拿上检修卡，去进汽箱。",{"plate":"进井登记","reward":"六号井   /   检修   34.00 米"})
	p.mandate("low","valve","关断换热排气",-9,4,N,"截断喷到轨道上的蒸汽","北侧的泄压管冻裂了。关掉进汽箱的排气手轮，让轨道上的回收车退回来。",{"plate":"废汽回收","reward":"止回阀关闭   /   回收线恢复运行","duration":1.84},{"after":"station_winter_3"})
	p.supply("train",-5.742,8.221,E,"取出发车用的熔芯","穿过发车台。在起重装置边取回维修箱里的熔芯，带到南面的轨道上。",[52,11,6,2,1,4])
	p.ping_at("lost",3.198,14.137,1.299,"查找检修车上的线圈","沿回收轨道往东走，监听靠着尽头南墙的成卷电缆。小心向西开的检修车。",5.436)
	p.mandate("bus","circuit","更换断路器的熔芯",11,13,E,"向上行站送电","东边的检测室有一台励磁柜。将从车上取下来的线圈和新熔芯装好。",p.mechanism("feed",4,7634,{"plate":"井筒母线","reward":"牵引电机已带电"}))
	p.on_wall("fly_l","switch","复位西牵引轮",6,4,N,{"plate":"牵引轮   /   西"})
	p.on_wall("fly_r","valve","打开东轮的闸瓦",11,8,E,{"plate":"牵引轮   /   东","duration":1.537})
	p.group_task("fly","松开两只牵引轮","在电机房的东侧打开闸瓦，再去西北角复位另一只牵引轮。",["fly_l","fly_r"])
	p.task("clear","清除闸瓦边的自动机","从检修井退下来的机器还在切割制动管，阻止它们。",{"kind":"defeat","group":"motor"})
	p.mandate("clutch","lever","合上检修离合器",3,4,N,"将升降台切到手动","回到发车台北墙，扳下离合器，开启通向六号井的门。",{"plate":"上行   /   点动","reward":"升降台停靠   /   北向"},{"after":"station_diagnostics_4"})
	p.go_to("board",.0,.0,"登上六号升降台","沿检修栈桥走上升降台。平台上行后入口会关闭，要补充弹药的话现在就去。",1.517)
	p.task("ascend","解除沿途的六道联锁","停车时瞄准黄色标记处的联锁器，射击或发出定向声呐。只有指示灯亮起的联锁才会响应。",{"kind":"flag","target":"landed","point":Vector3(0.,34.,-2.)})
	p.mandate("blind","switch","关停巡检通报",-4,-8,W,"切断上层回收机的追踪信号","升降井里的联锁已经惊动了回收机。关掉到达台西侧的识别天线。",{"plate":"识别   /   主站","reward":"上行台   /   停止广播"})
	p.supply("fit",-11.719,-5.915,E,"在输送环的弯头取备用夹片","穿过高压输送环，找到西边的阀件箱。留意积水和热汽。",[56,10,6,2,2,2])
	p.survey("leaks","定位受损的回流罐","沿着钢罐周围的排水管，朝三只听音器发出脉冲，比较回水的温度。",5.817,[
		[-10.817,-11.427,1.414,"热端","27.08 °C    /    450 L",.713],
		[-6.117,-13.517,1.416,"冷端","9.76 °C    /    30 L",.11],
		[-10.131,-16.274,1.417,"低位","4.11 °C    /    30 L",.028]])
	p.mandate("discharge","valve","排出冷凝水",-6,-17,N,"把冷水从底部放掉","将夹片装在回流罐东北角的放水阀上。把温度最低的水放掉，给暖水留出空间。",p.mechanism("pressure",4,867162,{"plate":"低位排水   /   P-03","reward":"低位排水开启   /   正在补水"}))
	p.mandate("cold","panel","隔离应急冷却室",-2,-10,S,"查清阀门重复关闭的原因","沿上层北侧的高压干道往东，进应急冷却舱。查出是谁在退回指令。",{"plate":"命令冲突","reward":"发现叠加信号   /   04:17 之后执行了 518 次"})
	p.task("army","阻止切断暖水的回收组","进入定压组。拆解机正沿着平台向南走，不要让它们把阀体锯开。",{"kind":"defeat","group":"saw"})
	p.mandate("lock","panel","把定压组锁在本地",12,-12,E,"夺回定压组的控制权","在定压组东墙，用暖井的远程钥匙改换指令来源。让所有阀门只听本地控制。",p.mechanism("sync",4,107743,{"plate":"远程禁用","reward":"本地锁定   /   最后指令源为工程档案室"}),{"after":"station_winter_5"})
	p.mandate("strip","tags","剪下收报纸带",12,-6,E,"带走最后一张收报纸","记录分站里有人把指令抄在了打孔纸上。带去档案室，就能找到对应的录音。",{"plate":"收报机   /   TA-63","reward":"截取的纸带   /   04:17:03"})
	p.mandate("leave","exit","推开档案室的防火门",7,-4,S,"进入工程档案室","记录分站南侧是一道旧的防火门。档案管理员在下面留了条缝。")
	_well(p)
	_departure(p)
	_motor(p)
	_arrival(p)
	_ring(p)
	_relay(p)
	_memos(p)
	_watch(p)
	return p.finish()

static func _well(p:Deck)->void:
	for z in range(-3,4):
		if z<0:p.change(0,z,{"y":34.,"height":10.})
		if z!=0:
			p.opening(0,z,W,"water_edge")
			p.opening(0,z,E,"water_edge")
			for x in [-.409,.409]:
				p.thing("beam",x,z,90.,-.6,1.,{"collision":false})
				p.thing("pillar",x,z+.382,.0,-5.3 if z>0 else -39.3,1.,{"collision":false,"stretch":Vector3(.7,1.269 if z>0 else 9.763,.7)})
		else:p.change(0,0,{"car":true,"floor":""})
		for x in range(-3,4):
			if x:p.change(x,z,{"pit":true})
			p.thing("floor_grate",x,z,.0,-39.24 if x==0 and z<0 else -5.24,1.,{"collision":false})
			if absi(x)==3 or absi(z)==3:
				var dir:=E if x==-3 else W if x==3 else N if z==3 else S
				var is_high:=x==0 and z==-3
				var xx:float=x-dir.x*.469
				var zz:float=z-dir.y*.469
				p.thing("wall_rib",xx,zz,rad_to_deg(Deck.yaw_facing(dir)),-39.38 if is_high else -5.38,1.,{"collision":false,"stretch":Vector3(1.,9.86 if is_high else 1.368,1.)})
	for s in [-1,1]:
		for b in [-1,1]:
			for j in range(-1,11):
				p.thing("foundry/skip_rail",s*.6275,b*.396,-90.*s,4.*j,1.,{"collision":false})
				p.thing("artery_riser" if s==b else "artery_chilled",s*3.11,b*2.614,90.*s,4.*j,1.,{"collision":false})
				p.thing("artery_riser",s*2.67,b*3.08,180.*s,4.*j,1.,{"collision":false})
			p.thing("pillar",s*.707,b*.398,.0,-4.417,1.,{"stretch":Vector3(.7,12.11,.7),"collision":false})
			for j in 6:
				var y:=4.051+j*7.598
				p.fret(-3. if s<0 else 1.,1.76*b,E,3,y)
				p.thing("lamp" if s==b else "amber",s*1.581,b*1.684,180. if b>0 else .0,y-.133,1.65)
				p.fixture(s*1.572,b*1.47,"cold" if s==b else "sodium",1.67,y+1.22,9.63)
				if b==1:p.thing("beam",s*.682,.0,90.,y+.114,.854,{"collision":false})
				if j%2==1:p.emit_steam(s*2.971,b*2.257,y,Vector3(-1.213*s,.527,-.364*b),1.56,.126)
		p.thing("turbine_body",2.02*s,.0,90.,-5.26,.813,{"collision":false,"wake":"clutch"})
		for j in 4:
			p.thing("artery_chilled",s*1.236,-3.239,90.,-3.25+12.*j,1.,{"collision":false,"stretch":Vector3(1.,3.,1.)})
	p.fixture(.0,.114,"sodium",1.917,2.421,10.87)
	p.fixture(.0,-2.081,"clean",1.671,3.642,9.661)
	p.fixture(.0,2.192,"work",1.707,4.138,10.346)
	var i:=0
	for row in [[-2.377,-.708,E,6.4],[2.337,.767,W,14.53],[.964,-2.886,S,14.53],[-.926,-2.731,S,22.65],[-1.217,2.678,N,29.5],[2.461,-.826,W,29.5]]:
		i+=1
		var id:="pin"+str(i)
		var d:Vector2i=row[2]
		var a:=rad_to_deg(Deck.yaw_facing(d))
		var y:float=row[3]+.874
		var x:float=row[0]
		var z:float=row[1]
		p.device(id,"target","解除联锁  %02d"%i,x,z,d,{"focus":Vector3(0,1.46,.221),"lift":y,"need":"x"+id,"manual":false})
		p.thing("pillar",x-d.x*.139,z-d.y*.139,a,-5.18,1.,{"stretch":Vector3(2.38,12.298,1.73),"collision":false})
		p.thing("amber",x,z,a,y+2.662,1.34)
		p.fixture(x+d.x*.418,z+d.y*.418,"work",2.14,y+2.39,6.96)
		p.thing("lamp",x,z,a,y-.778,1.08)

static func _departure(p:Deck)->void:
	p.bank(-10.353,8.821,S,7,"locker",.263,4)
	p.bank(-10.721,9.891,N,7,"locker",.263,4)
	p.bank(-10.721,10.091,S,7,"locker",.263,2)
	p.bank(-8.676,13.314,S,8,"locker",.264,5)
	p.bank(-10.934,11.889,S,6,"stool",.383)
	p.bank(-12.314,9.457,W,4,"locker",.282,2)
	p.bank(-12.317,11.683,W,6,"locker",.267,3)
	for j in 4:p.hooks(-6.594,9.633+.353*j,E,j)
	p.hooks(-8.497,8.647,N,3)
	p.hooks(-11.734,8.627,N,0)
	p.mark_sign("上行登记",-12,10,W,"LIFT   REGISTER",3.346,2.482)
	p.mark_sign("更衣室",-11,8,S,"LOCKERS",2.396,2.644)
	p.mark_sign("蒸汽总管",-10,4,N,"HEADER",3.328,2.672)
	p.desk(-10.343,13.136,-178.,"上下井登记",1)
	p.things([["writing",-11.031,13.181,181.],["radio",-11.185,13.19,164.,.777],
		["openbag",-11.125,11.837,-66.],["duffel",-10.192,11.889,-133.,.502],["stool",-11.072,12.876,11.],
		["cart",-9.33,12.817,47.],["desk",-7.343,9.004],["powerdrum",-7.976,9.124,11.],
		["bootrack",-7.415,9.342,28.],["webbing",-8.613,11.264,156.],
		["powerdrum",-11.892,9.591,19.],["rescue",-11.721,13.014,180.],["thermos",-9.191,11.842,23.,.514]])
	p.light_strip(-11.569,10.681,4,Vector2(1.367,.0),"warm",3.17,1.435,5.841)
	p.workshop("service",-7.153,10.916,W,2)
	p.thing("hose_hub",-6.973,11.726,-132.)
	p.thing("hose_hub",-7.427,11.913,-159.)
	p.parts("silver",-7.876,9.464,1)
	p.thing("pump_skid",-11.426,5.188,88.,.0,1.064,{"wake":"low"})
	p.thing("pump_skid",-11.29,6.817,90.,.0,1.015,{"wake":"low"})
	p.thing("pump_skid",-7.994,7.321,-86.,.0,1.193,{"wake":"low"})
	p.conduit(-12.218,4.034,S,4,true)
	p.conduit(-7.456,8.216,W,3,false)
	p.pillars([[-10.624,4.711],[-10.617,7.443],[-8.707,7.441],[-8.692,4.719]],9.83,.864)
	for z in [4.722,7.442]:
		p.fret(-12.,z,E,6,9.83,.775)
		p.cabling(-12.,z+.12,E,6,6.163)
		p.light_strip(-11.564,z,3,Vector2(1.734,0.),"work",3.675,1.981,8.467)
	p.thing("ram_horizontal",-8.06,4.076,4.)
	p.thing("tank_industrial",-7.216,6.293,74.)
	p.thing("iced_air",-11.227,4.098,-96.)
	p.thing("surge_post",-10.212,8.033,38.)
	p.thing("cart",-9.432,4.119,5.)
	p.thing("comms_rack",-7.266,7.264,-90.)
	p.steam("leaker",-9,8,S,5.117,"low",1.483)
	p.emit_steam(-11.512,5.336,2.151,Vector3(.758,1.283,-.161),1.392,.139)
	p.mark_sign("检修发车台",-7,6,E,"BOARDING",3.086,3.226)
	p.hoist(-2.442,7.184,.0,10.813,5.437,"bus",2.052)
	p.pillars([[-4.411,5.236],[-4.411,9.084],[-.592,5.236],[-.592,9.084],[2.569,5.236],[2.569,9.084]],10.77,.863)
	p.fret(-6.,5.239,E,11,10.522,.994)
	p.fret(-6.,9.082,E,11,10.522,.994)
	for x in [-4.411,-.592,2.569]:
		p.cabling(x,4.,S,7,5.153)
		p.light_strip(x+.267,5.317,3,Vector2(.15,1.919),"sodium",4.919,2.516,9.95)
		p.fret(x,4.,S,7,10.333,.848)
	p.mark_sign("六号井",1,4,N,"SKIP   06",3.387,3.108)
	p.mark_sign("牵引电机",4,5,E,"MOTOR   ROOM",3.363,2.55)
	p.mark_sign("检修车道",-5,10,S,"SOUTH   TRACK",3.266,2.627)
	p.mark_sign("上行",2,4,N,"34.00  m",2.78,1.993)
	p.things([["iso_blue",-2.919,7.754,18.],["barrel",-2.312,6.411],["barrel",-2.168,6.578],["pressure",-2.313,6.781],
		["cable_bin",-5.829,6.984,83.],["transit",-5.99,6.445],["transit",-5.634,6.341,-46.],
		["cable_bin",-4.381,6.929,12.],["freight",-4.041,8.474,23.],["hose_hub",-4.443,8.541,61.],
		["cart",-3.938,9.417,-23.],["station_pedestal",-.523,4.117,17.],
		["shutter",-3.25,3.746],["freight",-3.673,4.457,-2.],["freight",-3.153,4.454,4.],["freight",-2.663,4.517,-5.],
		["hose_hub",.738,3.899,16.],["surge_post",1.269,4.322,12.],["surge_post",1.551,4.313,9.],
		["gen_bus",3.957,4.122,-18.],["gen_bus",2.251,4.098,21.],["cart",3.742,5.37,-25.],
		["iso_red",1.136,7.478,-14.],["iso_blue",1.533,8.679,-4.],["freight",1.213,6.637,32.],["barrel",2.222,6.193],
		["pressure",1.826,6.397],["barrel",2.457,6.522],["powerdrum",1.869,9.656,37.],
		["iso_blue",-2.327,9.808,183.],["locker",3.217,10.149,176.],["locker",3.473,10.163,181.]])
	p.kit_box("replenish",1.818,4.419,S,2)

static func _motor(p:Deck)->void:
	p.rail("recover",3,12,W,8,"low","bus",.238,12.12)
	p.mark_sign("回收轨道",-5,11,N,"MAINT   RAIL",3.138,2.638)
	p.mark_sign("检测室",4,14,E,"TEST   BAY",3.254,2.657)
	p.mark_sign("西行车辆",-2,11,N,"TRACK   CLEAR",3.12,2.836)
	p.cabling(-6.,11.054,E,11,4.788)
	p.cabling(-6.,11.447,E,11,5.066)
	p.cabling(-6.,14.047,E,11,3.739)
	for x in [-4.191,-2.311,-.461,1.393,3.214]:
		p.pillars([[x,10.793],[x,14.372]],6.823,.616)
		p.fret(x,11.,S,4,6.838,.612)
		p.fixture(x,12.186,"work",2.089,3.947,8.533)
		p.thing("amber",x,10.92,.0,1.368,1.119)
		p.thing("amber",x,14.245,180.,1.368,1.119)
		p.thing("gen_bus",x+.311,14.297,180.)
	p.things([["powerdrum",3.192,13.946,37.],["cable_bin",2.576,14.086,-2.],["powerdrum",2.946,14.23,-13.],
		["hose_hub",-.895,14.032,-51.],["transit",-1.543,14.098,-175.],
		["iso_red",-4.008,13.73,6.],["pressure",-2.855,13.648],["transit",-5.173,13.992,55.],
		["gen_bus",3.792,10.746,16.],["powerdrum",3.507,10.884,-1.],["barrel",2.517,10.867]])
	p.parts("line",3.247,13.811,2)
	p.display_panel(6,11,N,"绝缘测试",1)
	p.display_panel(7,11,N,"励磁电流",2)
	p.mark_sign("电机房",9,11,N,"MOTOR   ROOM",3.166,2.711)
	p.mark_sign("熔断保护",11,12,E,"FIELD   BUS",3.121,2.632)
	p.desk(5.968,11.166,-5.,"交流电压")
	p.desk(6.682,11.154,7.,"供电监视",2)
	p.desk(7.583,11.141,1.,"车底监控",1)
	p.things([["cart",8.234,11.265,11.],["comms_rack",8.616,10.817,2.],["comms_rack",8.853,10.815],
		["writing",9.324,14.22,181.],["tray",9.149,14.223,136.,.774],["radio",9.413,14.27,165.,.766],
		["seat",9.273,13.948,33.],["writing",8.534,14.168,175.],["webbing",8.371,14.199,114.,.783],
		["seat",8.592,13.856,-16.],["powerdrum",10.678,14.062,43.],["gen_bus",11.279,13.823,-90.],
		["gen_bus",11.271,12.461,-90.],["comms_rack",11.193,11.867,-90.],["comms_rack",11.186,11.563,-90.],
		["blood_row",7.728,11.229,14.,.812],["cable_bin",6.851,14.163,-11.]])
	p.series(5.347,14.31,S,2,"records_shelf")
	p.light_strip(5.438,12.561,4,Vector2(1.673,.0),"clean",4.143,1.761,7.663)
	p.cabling(5.,13.944,E,7,5.743)
	p.light_strip(6.131,5.314,3,Vector2(1.923,.0),"cold",5.112,2.361,9.65)
	p.light_strip(6.131,8.946,3,Vector2(2.283,.0),"sodium",5.367,2.472,9.41)
	p.genset(7.41,6.173,N,9.7,"bus",164.)
	p.genset(9.23,6.173,N,9.7,"bus",144.)
	for z in [4.867,7.927,9.526]:
		p.fret(5.,z,E,7,8.313,.786)
		p.cabling(5.,z,E,7,6.617)
		p.pillars([[5.248,z],[10.874,z]],8.416,.762)
	p.conduit(11.217,4.361,S,3)
	p.mark_sign("出井离合",5,5,W,"CLUTCH",3.079,2.827)
	p.mark_sign("牵引制动",11,9,E,"BRAKES",3.147,2.687)
	p.mark_sign("西牵引轮",7,4,N,"WEST   DRIVE",3.121,2.717)
	p.things([["index_winder",7.151,8.593,-9.,.0,1.,{"wake":"fly_l"}],["index_winder",9.188,8.593,4.,.0,1.,{"wake":"fly_r"}],
		["comms_rack",10.216,3.875,-8.],["comms_rack",10.47,3.871,3.],["surge_post",5.32,3.916,-13.],
		["powerdrum",8.778,3.897,24.],["powerdrum",9.18,4.012,-7.],["gen_bus",8.111,3.796,-12.],
		["cart",5.897,9.473,-64.],["barrel",8.059,9.97],["pressure",8.313,9.832],["pressure",8.137,9.779],
		["triangle",7.236,4.432],["triangle",6.418,7.281,48.],["triangle",10.914,7.14,124.]])
	p.leak("motor_oil",6.184,7.974,1.86,"fly",.232,"bus")
	p.emit_steam(7.453,6.093,3.42,Vector3(-.419,.815,-.07),.89,.084)
	p.emit_steam(9.372,5.985,3.25,Vector3(-.254,.954,-.075),1.16,.123)
	p.kit_box("test_box",10.913,9.833,N)

static func _arrival(p:Deck)->void:
	p.mark_sign("六号上行井",-1,-4,S,"SHAFT   06",3.24,2.92)
	p.mark_sign("输送环",-4,-6,W,"HP   RING",3.19,2.586)
	p.mark_sign("记录分站",5,-5,E,"FAX   ROOM",3.16,2.606)
	p.mark_sign("冷却室",2,-9,N,"VENTS",3.361,3.083)
	p.display_panel(-3,-9,N,"吊次统计",3)
	p.display_panel(-2,-9,N,"闭锁器",1)
	p.pillars([[-2.116,-7.732],[-2.113,-5.644],[2.068,-7.731],[2.068,-5.644],[4.326,-7.731],[4.326,-5.644]],9.61,.864)
	for z in [-7.732,-5.644]:
		p.fret(-4.,z,E,10,9.16,.933)
		p.cabling(-4.,z-.202,E,10,5.395)
		p.light_strip(-3.318,z,4,Vector2(2.321,.0),"work" if z< -6. else "warm",4.167,2.13,9.477)
	p.thing("shutter",-2.52,-3.779,180.,.0,.927)
	p.thing("shutter",3.581,-3.779,180.,.0,.927)
	p.things([["comms_rack",-4.207,-8.813,90.],["comms_rack",-4.213,-8.566,90.],
		["freight",-3.176,-4.663,156.],["freight",-2.753,-4.632,181.],["freight",-2.375,-4.664,179.],
		["cart",-3.143,-5.714,-126.],["barrel",-2.286,-6.437],["pressure",-2.384,-6.215],
		["cable_bin",4.297,-4.543,174.],["cable_bin",3.516,-4.483,181.],["transit",2.93,-4.411,-25.],
		["iso_blue",3.271,-6.583,11.],["iso_blue",3.312,-8.228,177.],
		["barrel",1.133,-4.121,16.],["triangle",.681,-4.617,201.],["surge_post",1.396,-4.184,180.],
		["powerdrum",4.481,-8.289,-24.],["powerdrum",-1.394,-4.427,4.],["cart",-.881,-4.137,156.],
		["writing",-3.334,-8.984,9.],["seat",-3.346,-8.674,134.],["headphones",-3.48,-8.938,13.,.779]])
	p.service(-2.728,-9.119,.0,"维修队列",3)
	p.service(-2.269,-9.119,.0,"报告",1)
	p.kit_box("steps",-1.258,-8.677,S,1)
	p.thing("relay_post",-3.014,-7.449,85.)
	p.thing("relay_post",-2.693,-7.788,112.)
	p.thing("surge_post",-2.673,-7.449,-36.)
	p.thing("surge_post",-3.024,-7.779,223.)
	p.fixture(-2.789,-7.534,"red",1.557,3.216,5.37)
	p.parts("relays",-2.998,-7.01,1)

static func _ring(p:Deck)->void:
	p.mark_sign("回流罐",-10,-9,N,"BUFFER",3.207,2.826)
	p.mark_sign("阀件箱",-12,-7,W,"VALVE   KIT",3.161,2.745)
	p.mark_sign("热端",-8,-4,S,"HOT   FEED",3.133,2.693)
	p.conduit(-11.245,-4.026,E,6)
	p.conduit(-8.974,-9.24,E,3,true)
	p.conduit(-11.217,-7.811,E,3,true)
	p.conduit(-8.142,-5.437,E,3)
	p.thing("pump_skid",-10.147,-5.784,-46.,.0,1.,{"wake":"discharge"})
	p.thing("pump_skid",-8.118,-7.508,21.,.0,1.,{"wake":"cold"})
	p.thing("tank_industrial",-5.594,-7.879,-75.,.0,1.37)
	p.thing("tank_industrial",-11.977,-8.791,16.,.0,1.157)
	for x in [-11.722,-9.755,-7.36,-5.724]:
		p.cabling(x,-9.,S,6,7.443)
		p.fret(x,-9.,S,6,10.584,.813)
		p.light_strip(x,-8.184,3,Vector2(.0,1.854),"cyan",4.723,2.167,9.72)
		p.pillars([[x,-4.533],[x,-8.514]],10.942,.697)
	p.things([["cart",-11.208,-5.315,-45.],["hardhat",-11.21,-5.311,32.,.831],
		["triangle",-9.486,-6.849,91.],["triangle",-8.861,-6.24,91.],
		["hose_hub",-8.456,-4.883,192.],["surge_post",-5.681,-4.392,144.],["webbing",-8.901,-5.067,122.],
		["tank_industrial",-10.317,-8.838,21.,0.,.916],["barrel",-8.266,-8.703],["pressure",-8.546,-8.751]])
	p.steam("south_leg",-7,-4,S,6.782,"discharge",.319)
	p.steam("west_leg",-12,-7,W,6.029,"discharge",1.714)
	p.leak("skid",-9.385,-6.291,2.184,"discharge",3.217)
	p.monitor_post(-10.817,-11.427,E,"H")
	p.monitor_post(-6.117,-13.517,W,"C")
	p.monitor_post(-10.131,-16.274,S,"L")
	p.mark_sign("低位排水",-7,-17,N,"LV   03",3.174,2.725)
	p.mark_sign("高压干道",-5,-15,E,"MAIN   LINE",3.124,2.616)
	p.mark_sign("冷却室",-5,-11,E,"RELIEF",3.235,2.634)
	p.tank(-10,-15,-8,-13,1.877)
	p.things([["tank_industrial",-6.743,-11.452,19.,.0,1.75],["tank_industrial",-8.684,-11.429,-11.,.0,1.75],
		["tank_industrial",-6.749,-14.792,22.,.0,1.32],["tank_industrial",-11.613,-14.72,-34.,.0,1.233],
		["surge_post",-11.222,-11.342,112.],["ram_horizontal",-11.198,-16.946,-41.],
		["barrel",-6.733,-12.481],["barrel",-6.914,-12.555],["barrel",-6.853,-12.329],
		["pump_skid",-8.416,-16.785,188.,.0,1.,{"wake":"discharge","rpm":173.}],
		["comms_rack",-4.839,-13.388,-90.],["comms_rack",-4.836,-13.083,-90.],["powerdrum",-5.116,-14.264,35.],
		["ram_horizontal",-7.114,-9.977,178.],["hose_hub",-9.666,-10.336,147.],["transit",-5.82,-11.132,-34.]])
	p.kit_box("loop_supply",-11.834,-13.412,E,1)
	p.conduit(-12.235,-10.932,N,4)
	p.conduit(-11.375,-17.213,E,3,true)
	p.thing("hose_hub",-4.969,-10.13,175.)
	p.emit_steam(-9.367,-13.553,-1.779,Vector3(.467,1.035,.07),2.808,.091)
	p.emit_steam(-7.799,-14.719,-1.729,Vector3(.312,1.225,.057),2.099,.116)
	for x in [-11.681,-9.493,-7.281,-5.288]:
		p.fret(x,-17.,S,8,11.153,.846)
		p.cabling(x,-17.,S,8,9.789)
		p.pillars([[x,-16.562],[x,-10.184]],11.375,.766)
		p.light_strip(x,-16.264,4,Vector2(.0,1.842),"cyan",4.842,1.886,9.33)
		p.fixture(x,-14.68,"warm",3.313,10.177,10.61)
	p.hoist(-8.817,-14.087,90.,10.913,6.166,"discharge",1.517)

static func _relay(p:Deck)->void:
	p.rail("north_cart",-3,-17,E,7,"discharge","cold",.347,13.65)
	p.light_strip(-3.66,-16.115,5,Vector2(2.025,.0),"work",3.362,1.981,8.371)
	p.cabling(-4.,-16.71,E,10,5.566)
	p.cabling(-4.,-15.447,E,10,5.723)
	p.conduit(-3.898,-14.875,E,4,true)
	p.conduit(2.441,-14.818,E,3,true)
	p.mark_sign("应急冷却",0,-15,S,"COOLANT",3.026,3.561)
	p.mark_sign("定压组",5,-15,E,"SURGE",3.076,3.615)
	p.mark_sign("回流罐",-4,-17,W,"BUFFER",3.073,3.651)
	p.mark_sign("定压组",5,-10,E,"P-03",3.346,2.638)
	p.mark_sign("指令冲突",-1,-10,S,"CONFLICT",2.841,2.689)
	p.mark_sign("到达台",0,-10,S,"LANDING",3.14,2.667)
	p.desk(-3.782,-10.731,88.,"回流压力",1)
	p.desk(-3.866,-11.547,93.,"热侧流量",3,false)
	p.desk(.031,-12.241,-88.,"插入时间",3)
	p.desk(.477,-12.241,92.,"指令源",1)
	p.desk(.032,-11.438,-88.,"波形",3,false)
	p.desk(.477,-11.438,91.,"滤波",1,false)
	p.seats(-2.743,-14.09,N,4)
	p.seats(2.622,-14.09,N,4)
	p.plot(2.912,-11.736,-98.,"潜水钟  /  入水",3)
	p.display_panel(-3,-14,N,"冷却回路",1)
	p.display_panel(-2,-14,N,"温差补偿",1)
	p.display_panel(-1,-14,N,"热侧流量",1)
	p.display_panel(3,-14,N,"命令来源",3)
	p.display_panel(4,-14,N,"重复次数",3)
	for z in [-13.131,-10.981]:
		p.fret(-4.,z,E,10,6.931,.341)
		p.light_strip(-3.446,z,5,Vector2(1.973,.0),"warm" if z> -12. else "clean",3.861,1.836,8.424)
	p.things([["comms_rack",-3.862,-14.141],["comms_rack",-3.587,-14.143],["transit",1.795,-13.734,7.],
		["writing",-1.334,-10.125,182.],["seat",-1.343,-10.358,33.],["coffee",-1.164,-10.107,169.,.778],
		["screen",3.967,-11.511,87.],["cart",3.617,-10.283,-47.],["battery_bank",4.836,-12.922,90.,.0,.807]])
	p.parts("plates",4.634,-10.551,2)
	for x in [6.873,11.042]:
		p.pillars([[x,-15.383],[x,-13.103],[x,-10.582]],12.643,.857)
		p.cabling(x,-17.,S,9,9.521)
		p.light_strip(x-.341,-16.139,4,Vector2(.0,2.073),"sodium",4.671,2.219,9.323)
	p.conduit(12.227,-10.762,N,2)
	p.conduit(10.792,-17.141,W,4,true)
	p.conduit(12.238,-16.883,S,4)
	for z in [-15.383,-13.103,-10.582]:
		p.fret(6.,z,E,7,12.886,.825)
		p.fixture(9.41,z,"cold",2.918,7.377,12.143)
	p.thing("turbine_body",8.911,-14.656,.0,.0,1.112,{"sleep":"lock","rpm":141.})
	p.thing("pump_skid",7.868,-11.349,-7.,.0,1.28,{"wake":"lock"})
	p.thing("pump_skid",10.117,-11.359,13.,.0,1.29,{"wake":"lock"})
	p.thing("battery_bank",6.219,-13.655,90.,.0,.734)
	p.mark_sign("控制权",12,-13,E,"MANUAL",3.362,2.746)
	p.mark_sign("记录分站",8,-9,S,"FAX   ROOM",3.331,2.733)
	p.mark_sign("高压干道",6,-17,W,"MAIN   LINE",3.077,2.77)
	p.things([["gen_bus",11.834,-11.194,-72.],["hose_hub",11.63,-12.787,-66.],["hose_hub",7.023,-9.104,-162.],
		["cart",7.29,-12.161,-82.],["transit",9.543,-9.233,16.],["surge_post",10.214,-8.928,147.],
		["powerdrum",11.791,-9.377,-33.],["barrel",7.353,-13.421],["barrel",7.388,-13.602],["pressure",7.53,-13.44],
		["triangle",8.537,-16.142,-19.],["triangle",9.433,-16.143,-19.],["triangle",10.391,-16.17,8.]])
	p.kit_box("diode",6.064,-10.154,E,2)
	p.steam("blast",9,-17,N,4.77,"lock",.644,"cold")
	p.emit_steam(9.427,-15.64,4.538,Vector3(.886,1.336,.447),1.984,.128)
	p.emit_steam(9.687,-15.23,2.583,Vector3(.651,1.593,.671),1.711,.132)
	p.mark_sign("工程档案室",8,-4,S,"ARCHIVES",3.275,2.713)
	p.mark_sign("原始纸带",12,-5,E,"PAPER   TAPE",3.171,2.716)
	p.display_panel(7,-8,N,"TA-63",3)
	p.series(10.231,-8.344,N,4)
	p.series(10.118,-6.083,N,2)
	p.series(10.119,-5.893,S,2)
	p.series(9.936,-3.679,S,4)
	p.desk(7.169,-7.871,9.,"收报检索",3)
	p.desk(6.102,-7.517,89.,"未发消息",1,false)
	p.desk(7.897,-5.536,-94.,"接收",1)
	p.desk(8.29,-5.544,86.,"发送",3)
	p.things([["writing",8.981,-3.857,182.],["seat",8.987,-4.17,14.],["radio",8.787,-3.843,168.,.769],
		["comms_rack",12.208,-7.446,-90.],["comms_rack",12.211,-7.721,-90.],["comms_rack",12.213,-7.157,-90.],
		["powerdrum",11.166,-7.865,33.],["stool",10.816,-7.497,17.],["cart",11.681,-4.314,-98.]])
	p.light_strip(6.671,-6.657,4,Vector2(1.639,.0),"warm",3.709,1.875,8.37)
	p.cabling(6.,-4.493,E,7,4.921)

static func _memos(p:Deck)->void:
	p.readout("toast",-11.008,13.161,.769,"新人第一次下井","工会小组  /  贡纳","签字以后请先把靴子换了。用厨房的秤称过体重，就把秤擦干净，别让厨师找上来。\n\n从这周起，回来的人可以在茶里加一勺朗姆。我已经向仓库申领了六人份。\n\n下边还有一行铅笔字。\n费恩喝苹果汁。",N)
	p.readout("sixth",-3.321,-8.994,.769,"第六个位置","检修班  /  点检本","去年升降井有个脾气，闸门一合上就闷头往下掉。修好后，每次开工都得把六个停车开关试一遍。\n\n我的办法是给它们起名字。上个月新人轮值，六个人各领一个。\n\n刚才我往上看，六盏灯亮着。好一会儿我以为他们都在。",S)
	p.readout("copy",9.053,-3.864,.773,"副本只有一页","记录分站  /  电话便条","工程组要的是整盘录音。站长说两种带子用的都是同一种磁粉，收在一个盒子里也分不清。\n\n能分清。蓝带上有他们的家里人，橘带上只有值班席。这张副本的折痕刚好压住了两个时间。\n\n我把折痕中的字描黑了，放在机器旁边。",N)

static func _watch(p:Deck)->void:
	p.unit("spider",-10.278,8.047,S,"","tag")
	p.unit("wisp",-8.731,6.674,W,"","tag")
	p.unit("cutter",-9.331,5.661,W,"","tag")
	p.unit("sentry",-4.738,4.333,S,"","low")
	p.unit("wisp",-3.232,6.156,W,"","low")
	p.unit("spider",-4.987,5.854,W,"","low")
	p.unit("loader",-.744,6.822,W,"","low")
	p.unit("spider",-1.538,9.227,W,"","low")
	p.unit("wisp",-3.803,13.031,W,"","train")
	p.unit("sentry",-.696,11.207,W,"","train")
	p.unit("spider",.336,12.244,W,"","train")
	p.unit("sentry",7.612,13.465,W,"","lost")
	p.unit("wisp",9.276,12.539,W,"","train")
	p.unit("cutter",7.676,12.341,W,"","lost")
	p.unit("loader",6.164,6.826,S,"motor","bus")
	p.unit("wisp",9.687,7.542,S,"motor","bus")
	p.unit("spider",8.672,9.362,E,"motor","bus")
	p.unit("sentry",8.312,4.821,S,"motor","bus")
	p.unit("wisp",10.496,5.943,S,"","bus")
	p.unit("spider",-.853,-7.812,S,"","landed")
	p.unit("wisp",1.173,-6.426,W,"","landed")
	p.unit("sentry",3.194,-4.929,W,"","landed")
	p.unit("cutter",-2.963,-6.298,E,"","landed")
	p.unit("sentry",-6.368,-6.449,E,"","blind")
	p.unit("wisp",-7.117,-8.174,E,"","blind")
	p.unit("spider",-8.652,-6.933,S,"","blind")
	p.unit("wisp",-10.226,-6.683,S,"","blind")
	p.unit("cutter",-11.522,-11.864,S,"","fit")
	p.unit("spider",-10.662,-12.664,S,"","fit")
	p.unit("condor",-8.177,-15.831,W,"","fit")
	p.unit("spider",-6.036,-10.697,N,"","fit")
	p.unit("wisp",-5.984,-12.514,W,"","fit")
	p.unit("spider",-2.113,-15.687,W,"","discharge")
	p.unit("wisp",-.597,-16.298,W,"","discharge")
	p.unit("sentry",3.314,-15.633,W,"","discharge")
	p.unit("bulwark",7.163,-16.184,W,"saw","cold")
	p.unit("cutter",11.021,-12.41,W,"saw","cold")
	p.unit("wisp",7.134,-12.56,W,"saw","cold")
	p.unit("spider",8.118,-10.167,W,"","cold")
	p.unit("spider",9.277,-10.371,W,"","cold")
	p.unit("sentry",4.43,-10.361,N,"","discharge")
	p.unit("wisp",-2.941,-12.764,E,"","discharge")
	p.unit("spider",-2.197,-12.229,E,"","discharge")
	p.unit("wisp",8.017,-7.71,E,"","lock")
	p.unit("spider",11.198,-6.928,W,"","lock")
