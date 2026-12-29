extends RefCounted
## Atmospheric deck. The outer passage is always sealed to the player.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func six() -> Deck:
	var p:=Deck.new("six","月池","天亮之前")
	p.index=31
	p.climate="interior"
	p.preset="midnight"
	p.bay("entry","潜水监督室","control",-4,-11,4,-6,{"floor":"floor_ops","height":4.94,"wall":"wall_lab","tint":"warm"})
	p.bay("tool","制动器维修间","warehouse",-11,-11,-5,-6,{"floor":"floor_drain","height":7.447,"wall":"wall_rib","tint":"sodium"})
	p.bay("oil","起吊油站","engine",-11,-5,-6,0,{"floor":"floor_mesh","height":8.73,"wall":"wall_pipe","tint":"cold","standby":.537,"relight":"dry"})
	p.bay("truss","绞车配电间","engine",-11,1,-6,6,{"floor":"floor_grate","height":8.443,"wall":"wall_rib","tint":"sodium","standby":.433,"relight":"brakes"})
	p.bay("lock","锁钩值守室","control",-11,7,-6,11,{"floor":"floor_ops","height":4.362,"wall":"wall_hab","tint":"cold"})
	p.bay("well","四号月池","warehouse",-5,-5,5,9,{"floor":"floor_ops","height":18.17,"wall":"wall_rib","tint":"cold","automatic":false})
	p.bay("oxygen","混合气站","engine",6,-5,11,0,{"floor":"floor_drain","height":9.82,"wall":"wall_pipe","tint":"cyan","standby":.647,"relight":"claw"})
	p.bay("test","压力检验间","lab",6,1,11,5,{"wall":"wall_lab","height":5.84,"floor":"floor_lab","tint":"clean"})
	p.bay("med","高压护理站","lab",6,6,11,11,{"wall":"wall_lab","height":5.438,"floor":"floor_lab","tint":"work"})
	p.bay("return","返航厅","cabins",-5,10,5,15,{"floor":"floor_ops","height":5.434,"wall":"wall_hab","tint":"warm","standby":.482,"relight":"unseal"})
	p.bay("sat","卫星电话","office",6,12,10,15,{"floor":"floor_ops","height":4.447,"wall":"wall_hab","tint":"warm"})
	p.start(.076,-11.023,S)
	_gates(p)
	_boxes(p)
	_orders(p)
	_life(p)
	_tally(p)
	_welcome(p)
	_brakes(p)
	_power(p)
	_west(p)
	_pool(p)
	_bridge(p)
	_eastern(p)
	_air(p)
	_ward(p)
	_home(p)
	_radio(p)
	_inserts(p)
	return p.finish()

static func _gates(p:Deck)->void:
	p.passage("main",0,-6,S,"mike")
	p.passage("store",-4,-9,W,"mike")
	p.passage("down",-10,-6,S,"dry")
	p.passage("oil_1",-6,-4,E,"brakes")
	p.passage("oil_2",-6,-1,E,"brakes")
	p.passage("wire",-9,0,S,"brakes")
	p.passage("bank",-6,3,E,"jumper")
	p.passage("check",-7,6,S,"lift_bell")
	p.passage("winch",-6,8,E,"lift_bell")
	p.passage("mix",5,-3,E,"claw")
	p.passage("rail",5,0,E,"claw")
	p.passage("gas",10,0,S,"bypass")
	p.passage("panel",5,4,E,"bypass")
	p.passage("firstaid",8,5,S,"equal")
	p.passage("approach",5,8,E,"equal")
	p.passage("entry_e",3,9,S,"unseal")
	p.passage("entry_w",-3,9,S,"unseal")
	p.passage("entry_s",0,9,S,"unseal")
	p.passage("observe_e",5,10,E,"unseal")
	p.passage("observe_w",-5,10,W,"unseal")
	p.passage("satcom",5,13,E,"mark")
	p.passage("satcom2",9,11,S,"mark")
	p.view(-4,-6,S,3,"wall_glazed")
	p.view(2,-6,S,3,"wall_glazed")
	p.view(-6,-3,E,2,"wall_glazed")
	p.view(-6,1,E,2,"wall_glazed")
	p.view(-6,4,E,2,"wall_glazed")
	p.view(-6,7,E,1,"wall_glazed")
	p.view(5,-2,E,2,"wall_glazed")
	p.view(5,1,E,2,"wall_glazed")
	p.view(5,5,E,3,"wall_glazed")
	p.view(-2,10,N,2,"wall_glazed")
	p.view(1,10,N,2,"wall_glazed")
	p.view(6,14,W,2,"wall_glazed")
	p.view(6,11,S,2,"wall_glazed")
	p.view(-11,-7,W,1,"wall_hvac")
	p.view(-11,4,W,1,"wall_hvac")
	p.view(-10,-11,N,2,"wall_hvac")
	p.view(11,2,E,1,"wall_hvac")
	p.view(-5,12,W,2,"wall_hvac")


static func _boxes(p:Deck)->void:
	# Common datum with the well in chapter 29. The passage is inaccessible at room pressure.
	p.thing("sl_fixture",.0,1.96,.0,.0,1.,{"span":Vector3(5.049,4.707,7.436)})
	p.thing("sl_fixture",.0,3.732,.0,.0,1.,{"span":Vector3(8.064,4.933,6.607)})
	p.thing("sl_fixture",.0,5.661,.0,.0,1.,{"span":Vector3(8.128,4.978,8.895)})
	p.thing("sl_fixture",.0,7.057,.0,.0,1.,{"span":Vector3(6.851,4.853,4.769)})
	for x in range(-1,2):
		for z in range(-1,2):
			p.change(x,z,{"pit":true,"furnish":false})
	p.thing("sl_fixture",.0,.0,.0,.0,1.,{"span":Vector3(12.36,3.015,12.36)})
	for k in [-1.,1.]:
		p.thing("sl_fixture",1.619*k,.0,.0,.0,1.,{"span":Vector3(1.797,4.033,12.397)})
	p.encounters.tally={"board":p.point_at(.0,15.427),"face":N,"end":true}
	p.thing("sl_fixture",.0,15.407,.0,.0,1.,{"span":Vector3(3.47,2.626,.164)})

static func _orders(p:Deck)->void:
	p.mandate("mike","archive","接管月池值班电话",3,-11,N,"接入潜水监督室","在监督室北墙接手月池的直通电话。要让下面的人听见。",{"plate":"潜水监督   /   04","reward":"水下通信   /   听筒进水"})
	p.mandate("dry","key","取下红柄检修栓",-8,-11,N,"取回两侧制动器的检修栓","去西侧的维修间取应急栓，准备移交起吊控制。",{"reward":"双头检修栓   /   WH–04"})
	p.on_wall("brake_a","valve","松开左轴油锁",-11,-4,W,{"reward":"A   /   手摇切换成功"})
	p.on_wall("brake_b","valve","松开右轴油锁",-11,-1,W,{"reward":"B   /   手摇切换成功"})
	p.group_task("brakes","切换绞车的两台制动器","从维修间进起吊油站。松开两只黄铜油锁，让制动器接受手动控制。",["brake_a","brake_b"])
	p.mandate("jumper","panel","连通 WH–04 的备用绕组",-10,6,S,"把最后一组电送到月池","穿过油站南门，给绞车电机接上备用绕组。",p.mechanism("feed",4,173531,{"plate":"转子   /   04","reward":"双绕组通电   /   绞车就绪"}))
	p.go_to("rim",-2.928,1.63,"下到四号井边","从配电间东门进月池。顺着防滑带走到井边，找橙色导轨。",3.627)
	p.ping_at("depth",-.862,-.937,-.326,"确认吊索张紧","在西岸靠近护栏，对准水下导轨发出声呐。确认钢索还承受着舱体重量。",10.81,{"vantage":p.point_at(-2.313,-.971),"aim":true})
	p.mandate("reply_tap","panel","从承重销送回脉冲",-3,-5,N,"回敲三下","沿月池往北。把探头接到起吊架上，用井下发回的波形校准回声。",p.mechanism("echo",3,573416,{"plate":"水下通话   /   B–6","reward":"回应   /   三下短音"}),{"outro":"knockback"})
	p.mandate("lift_bell","switch","提起六号潜水钟",2,-5,N,"把他们提上来","在北岸右侧的启升开关处，启动双索绞车。",{"plate":"上升   /   WH–04","duration":1.962,"reward":"上止点   /   安全扣就位"},{"outro":"surface_lift"})
	p.mandate("level_pin","archive","核准锁钩记号",-10,7,N,"确认两边的锁钩在同一高度","到西南面的值守室看锁钩相机。舱口之间还隔着一段距离。",{"plate":"显影   /   03","reward":"左  + 0.4 mm   /   右  + 0.6 mm"})
	p.mandate("claw","switch","伸出转运廊",-5,6,W,"接住六号钟","走出值守室，推上转运开关。让卡箍扣紧边缘，保持两扇隔离门关闭。",{"plate":"对接   /   TUP","duration":1.703,"reward":"密封就位   /   待均压"},{"outro":"connect"})

static func _life(p:Deck)->void:
	p.monitor_post(-1.817,1.867,W,"A   /   B6")
	p.monitor_post(1.817,1.867,E,"B   /   H6")
	p.survey("leak","探测两端的密封圈","检查转运廊两侧的拾音器。对准它们发出声呐，听一听有没有漏气。",5.36,[
		[-1.817,1.867,1.473,"钟端密封","正常   /   4.60 bar",.037],[1.817,1.867,1.473,"舱端密封","正常   /   4.60 bar",.062]])
	p.mandate("bank_e","valve","接通橙色储气瓶组",11,-4,E,"恢复转运廊的独立供气","去月池东北角的混合气站。用橙色瓶组给转运廊供气。",{"reward":"橙色管路   /   有压"})
	p.mandate("bypass","valve","关紧大气旁路",6,-5,N,"隔离大气旁路","关上混合气站北墙的排空阀。现在舱内和井边的压力不同。",{"reward":"排空阀关闭   /   压力检验间解锁"})
	p.mandate("equal","panel","均衡三段压力",11,4,E,"让转运廊升至 4.60 bar","绕过储气罐，从南门进压力检验间。调整进气阀，让转运廊与两边的舱室等压。",p.mechanism("pressure",4,642051,{"plate":"均压   /   4.60","reward":"4.60   /   4.60   /   4.60  bar"}),{"outro":"balance"})
	p.mandate("accept","archive","接收六人的监护记录",11,8,E,"让护理站接手","从检验间进入高压护理站，核对伤情。把靠近门口的位置留给伤员。",{"plate":"监护   /   H6","reward":"02   /   左踝受伤   /   需搀扶"})
	p.mandate("unseal","switch","开启两端内门",5,6,E,"带他们回家","回月池东岸，打开带压转运廊的内门。外侧气闸始终保持封闭。",{"plate":"内门   /   TUP","duration":1.677,"reward":"转运完成   /   六席有人"},{"outro":"handover"})

static func _tally(p:Deck)->void:
	var names:=["莉娅 · 沃德","费恩 · 沃德","马利克","伊内斯","耿岳","贡纳"]
	var posts:=["钟内操纵","见习技师","生命维护","潜水医护","水下测绘","吊索领班"]
	var tags:=[]
	for i in 6:
		var key:="ring_%d"%(i+1)
		tags.append(key)
		p.device(key,"tags","收回  %02d    %s"%[i+1,names[i]],.0,15.427,N,{"fixture":true,
			"focus":Vector3((float(i)-2.5)*.516,1.5033,.246),"duration":.552,"tip":"%s    /    已入舱"%posts[i],"reach":2.732,"take_at":.75})
	p.group_task("mark","亲自清点六个人","穿过月池南门，走到返航厅的铜环架前。对准每个人的名字，取下六只见证环。",tags)
	p.mandate("say","panel","分配最后一段卫星时间",10,13,E,"给红隼号回电","从返航厅往东走。卫星频道只剩下最后一段时间，该由谁先说？",{"choice":"ending","plate":"红隼   /   16"})
	p.mandate("finish","switch","发送更正后的名单",7,15,S,"把人数报给岸上","在卫星室的南墙打开话筒。告诉岸上的人，六十三人全部找到。",{"duration":1.462,"plate":"海岸电台   /   发报"},{"outro":"home"})

static func _welcome(p:Deck)->void:
	p.mark_sign("井底专线",3,-11,N,"HARD WIRE   /   06")
	p.mark_sign("检修",-4,-8,W,"SERVICE")
	p.mark_sign("月池",-1,-6,S,"WH–04")
	p.mark_sign("回收台",0,-11,N,"F–17")
	p.display_panel(1,-11,N,"各舱状态   /   1",0)
	p.display_panel(2,-11,N,"应答呼叫   /   3",2)
	p.display_panel(4,-9,E,"空气质量",2)
	p.bank(-3.871,-10.955,N,11,"comms_rack",.339)
	p.bank(-4.138,-7.622,W,7,"locker",.258)
	p.seats(3.973,-10.169,E,2)
	p.hooks(-4.272,-10.124,W,0)
	for k in [-1.,1.]:
		p.desk(k*2.371,-6.062,180.,"监看   /   WH–04",0)
		p.desk(k*3.022,-6.074,180.,"转运   /   H6",2)
		p.desk(k*1.732,-6.082,180.,"值班记录",1,false)
		p.thing("seat",k*1.769,-6.74,-k*31.)
		p.thing("locker",k*1.222,-5.929,180.)
		p.thing("cart",k*3.701,-6.562,48.*k)
		p.cabling(k*1.631,-10.873,S,5,4.067)
	p.plot(1.872,-8.396,3.,"月池载重   /   1.24",2)
	p.plot(-1.855,-8.37,-2.,"三段压力",0)
	p.pillars([[-3.292,-9.715],[-3.29,-7.061],[3.324,-9.639],[3.319,-7.214]],4.916,.561)
	p.bank(-2.128,-9.829,N,4,"reception",.818)
	p.bank(4.105,-8.259,E,3,"records_shelf",.556)
	p.things([["headphones",-2.014,-9.827,-23.,1.145],["radio",-1.776,-9.871,12.,1.145],
		["mug",-.741,-9.794,-24.,1.139],["chart",-.333,-9.858,6.,1.135],["tea",.619,-9.799,7.,1.143],
		["cart",-2.881,-10.217,104.],["cable_bin",-3.764,-8.271,99.],["parcel",-2.74,-6.939,19.],
		["triangle",3.713,-9.296,-36.],["duffel",2.837,-10.967,22.],["stool",-1.073,-9.567,55.],
		["writing",-3.745,-10.012,90.],["openbag",3.756,-8.724,-32.],["transit",-1.322,-6.194]])
	p.fixture(2.925,-10.753,"cyan",1.316,2.091,5.331)
	p.fixture(-3.044,-6.85,"warm",2.052,3.451,7.269)
	p.fixture(2.547,-7.285,"warm",1.493,3.317,6.764)

static func _brakes(p:Deck)->void:
	p.mark_sign("检修栓",-8,-11,N,"CLUTCH")
	p.mark_sign("库房交接",-5,-10,E,"HANDOVER")
	p.mark_sign("起吊油站",-9,-6,S,"LUBE   /   04")
	p.bank(-11.037,-10.497,W,4,"records_shelf",.576)
	p.bank(-10.313,-11.139,N,7,"locker",.26,4)
	p.bank(-6.984,-10.916,N,6,"battery_bank",.429)
	p.bank(-10.923,-7.863,W,3,"gen_bus",.458)
	p.pillars([[-10.533,-8.266],[-7.622,-9.417],[-5.841,-9.489],[-7.632,-6.823]],7.397,.703)
	p.hoist(-7.869,-8.229,90.,6.523,2.739)
	p.hoist(-6.035,-7.972,90.,6.523,4.876)
	p.winch(-8.231,-8.062,98.,"brakes",219.,.0,2.127,.846,"brake_hoist")
	p.winch(-6.796,-7.321,77.,"brakes",-201.,.0,2.114,.827,"brake_spare")
	p.things([["barrel",-6.476,-6.232],["barrel",-6.772,-6.227],["barrel",-6.727,-6.549],
		["pressure",-5.646,-9.913],["cablereel",-9.44,-9.716,11.],["pallet",-6.679,-8.57,23.],
		["powerdrum",-5.183,-7.813,-31.],["freight",-5.68,-6.208,-1.],["freight",-5.65,-6.212,1.,1.135],
		["cart",-5.46,-7.444,31.],["cable_bin",-11.019,-8.42],["cart",-9.448,-6.563,77.],
		["writing",-8.649,-6.041,178.],["transit",-8.034,-6.134,-12.],
		["openbag",-10.811,-6.626,18.],["hardhat",-10.667,-6.761,8.],["powerdrum",-9.568,-10.259,123.]])
	p.hooks(-5.902,-6.274,S,1)
	p.cabling(-10.376,-10.432,S,5,6.657)
	p.light_strip(-9.472,-9.874,3,Vector2(1.676,.0),"warm",4.441,2.949,8.537)
	p.light_strip(-9.779,-6.904,3,Vector2(1.775,.0),"cold",4.119,1.88,7.62)
	p.fixture(-8.145,-10.967,"sodium",1.782,2.247,4.112)
	p.emit_steam(-10.637,-7.721,1.283,Vector3(.42,.736,-.211),.945,.096)

static func _power(p:Deck)->void:
	p.mark_sign("左轴",-11,-4,W,"A   /   AXLE")
	p.mark_sign("右轴",-11,-1,W,"B   /   AXLE")
	p.mark_sign("配电",-10,0,S,"ROTOR")
	p.mark_sign("月池",-6,-5,E,"04   /   WEST")
	for z in [-4.,-1.]:
		p.thing("pump_skid",-8.848,z,90.)
		p.thing("pump_skid",-7.892,z,87.)
		p.thing("gen_stack",-6.863,z+(.638 if z< -3. else -.634),-90.)
		p.conduit(-9.844,z-.48,E,4,false,.293)
		p.conduit(-9.844,z+.482,E,4,true,.239)
		p.pillars([[-9.746,z+.769],[-7.117,z+.751]],8.679,.65)
		p.fixture(-10.648,z,"warm",1.787,2.163,4.312)
		p.fixture(-8.27,z,"cyan",2.461,3.723,8.279)
		p.emit_steam(-8.463,z,.911,Vector3(-.139,.777,.31),1.52,.112)
	p.bank(-11.063,-3.231,W,4,"gen_bus",.452)
	p.bank(-8.786,-4.994,N,5,"battery_bank",.517)
	p.cabling(-10.346,-4.916,S,6,7.913)
	p.cabling(-9.912,-4.916,S,6,7.367)
	p.cabling(-7.102,-4.916,S,6,7.37)
	p.things([["barrel",-10.915,-5.012],["barrel",-10.561,-5.172,9.],["barrel",-10.623,-4.868],
		["cart",-7.923,-2.287,111.],["triangle",-8.567,-2.104,37.],["pressure",-6.504,-2.906],
		["cable_bin",-10.956,-.008,84.],["powerdrum",-10.286,.066,-24.],["transit",-7.646,.113],
		["transit",-7.652,.132,-3.,.889],["openbag",-6.598,-.298,33.],["barrel",-6.163,.037]])
	p.light_strip(-9.953,-4.413,3,Vector2(0.,2.035),"work",4.344,1.713,8.457)
	p.mark_sign("备用绕组",-10,6,S,"ROTOR   /   02")
	p.mark_sign("锁钩",-8,6,S,"CONTROL")
	p.mark_sign("四号井",-6,2,E,"HOIST   /   04")
	p.display_panel(-11,6,W,"升降   /   就绪",1)
	p.thing("gen_block",-8.976,3.339,0.)
	p.thing("gen_block",-8.983,4.821,182.)
	p.thing("gen_stack",-9.934,3.413,90.)
	p.thing("gen_stack",-9.918,4.817,90.)
	p.bank(-10.983,1.122,W,8,"battery_bank",.532)
	p.bank(-7.988,1.058,N,7,"gen_bus",.398)
	p.bank(-7.812,3.719,W,5,"comms_rack",.371)
	p.bank(-6.547,3.753,E,5,"comms_rack",.366)
	p.cabling(-10.079,1.052,S,6,6.411)
	p.cabling(-8.519,1.044,S,6,6.327)
	p.hoist(-8.827,3.881,.0,7.532,3.277)
	p.pillars([[-10.316,1.882],[-7.599,1.962],[-10.312,5.521],[-7.512,5.614]],8.426,.742)
	p.things([["powerdrum",-10.626,5.091,41.],["powerdrum",-10.212,5.048,-3.],
		["cable_bin",-9.655,1.434],["cart",-8.223,5.746,86.],["barrel",-6.064,5.913],
		["transit",-6.916,1.798,11.],["pressure",-10.764,1.342],["pressure",-10.514,1.161],
		["triangle",-6.677,3.411,25.],["rations",-10.739,5.855,13.]])
	p.light_strip(-9.913,1.818,3,Vector2(.0,1.967),"cold",3.738,2.761,7.625)
	p.light_strip(-7.271,1.489,3,Vector2(.0,1.963),"sodium",4.219,2.184,7.039)
	p.fixture(-9.778,5.863,"blue",1.436,2.778,4.631)

static func _west(p:Deck)->void:
	p.mark_sign("锁钩相机",-10,7,N,"CLAWS   /   CCTV")
	p.mark_sign("返航厅",-6,11,E,"RETURN")
	p.mark_sign("月池",-6,9,E,"TRANSFER")
	p.mark_sign("配电",-8,7,N,"MOTOR")
	p.display_panel(-11,7,W,"左钩   /   0.4",2)
	p.display_panel(-11,8,W,"右钩   /   0.6",2)
	p.display_panel(-9,7,N,"吊具内倾",0)
	p.display_panel(-11,10,W,"旧录像",0)
	p.bank(-8.739,11.032,S,8,"comms_rack",.322)
	p.bank(-11.068,9.071,W,6,"locker",.257,3)
	p.desk(-6.035,7.217,-88.,"西侧制动",0)
	p.desk(-9.923,8.939,92.,"值班  /  1",0)
	p.desk(-9.917,9.623,91.,"值班  /  2",2)
	p.desk(-9.91,10.291,92.,"值班  /  3",0,false)
	p.desk(-7.85,8.264,177.,"操作员",1)
	p.things([["cart",-10.686,7.532,94.],["openbag",-8.764,7.085,21.],["cable_bin",-7.719,7.135,-4.],
		["stool",-7.69,8.826,6.],["rations",-8.516,9.056,37.],["seat",-8.609,10.684,44.],
		["writing",-10.,11.039,179.],["transit",-11.057,10.785],["transit",-10.937,11.068,-9.],
		["barrel",-6.809,10.679],["triangle",-6.597,9.577,41.]])
	p.seats(-7.789,9.918,S,2)
	p.hooks(-5.759,9.081,E,1)
	p.hooks(-5.776,9.506,E)
	p.fixture(-9.907,7.13,"cyan",1.531,2.198,5.462)
	p.fixture(-7.029,8.686,"work",1.924,3.623,6.184)
	p.fixture(-9.961,10.576,"warm",1.946,2.826,5.658)

static func _pool(p:Deck)->void:
	# Two complete maintenance galleries. All of the lights near the well
	# have a source outside the moving envelope of the travelling sheaves.
	var bare:={"collision":false}
	var points:=[]
	for n:Vector2i in [N,W,E,S]:
		var normal:=Deck.normal(n)
		var yaw:=rad_to_deg(Deck.yaw_facing(-n))
		var side:=Vector2(-n.y,n.x)
		var center:=Vector2(n)*(9.452 if n==S else 5.452)
		if n.x:center.y+=2.
		var count:=6 if n.x else 4
		for i in range(-count,count+1):
			var cell:=center+i*side
			p.thing("foundry/pit_gallery",cell.x,cell.y,yaw,4.154,1.,bare)
			p.thing("foundry/pit_gallery",cell.x,cell.y,yaw,11.374,1.,bare)
			if i%3!=0:p.thing("foundry/pit_plant",cell.x,cell.y,yaw,7.679,1.,bare)
			if i%2==0:
				var spot:=cell-Vector2(n)*.677
				p.fixture(spot.x,spot.y,"clean" if n.x else "sodium",3.724,4.266,9.779,{"distance":48.,"falloff":1.152,"haze":.391,"shadow":false})
				p.fixture(spot.x,spot.y,"warm",5.725,12.56,9.934,{"distance":51.,"falloff":1.197,"haze":.577,"shadow":false})
			if i%3==0:
				var support:=cell+side*.386
				p.thing("foundry/pit_support",support.x,support.y,yaw,3.757,.898,bare)
			if posmod(i+count,2)==0 and i<count:
				var a:=cell-Vector2(n)*.317
				var b:=a+side*1.943
				p.hang(Vector3(a.x,11.235,a.y),Vector3(b.x,11.193,b.y),1.026,.043)
				p.hang(Vector3(a.x,11.269,a.y),Vector3(b.x,11.217,b.y),1.257,.021)
		var corner:=center-Vector2(n)*.334+side*(count+1.098)
		points.append([corner.x,corner.y])
	p.pillars(points,17.826,1.372)
	for k in [-1.,1.]:
		for z in [-3.755,-1.165,2.826,6.444,8.142]:
			p.fixture(k*3.413,z,"work" if z<1. else "cold",5.913,7.151,13.496,{"falloff":1.087,"distance":38.,"specular":.527,"shadow":false})
		p.fixture(k*3.875,-2.674,"clean" if k>0 else "warm",86.134,15.739,34.375,{"haze":1.272,"falloff":1.266,"size":.362,"distance":56.,"cone":27.07,"aim":Vector3(-.795*k,-.781,.631),"softness":1.52})
		p.fixture(k*3.479,1.794,"cyan" if k<0 else "work",40.24,11.452,29.258,{"haze":1.213,"falloff":1.332,"distance":44.,"cone":32.23,"aim":Vector3(-.87*k,-.585,-.412),"softness":1.465})
		p.fixture(k*3.389,5.772,"warm",42.613,12.782,25.131,{"haze":.601,"falloff":1.34,"distance":43.,"cone":32.,"aim":Vector3(-.857*k,-.827,-.162),"softness":1.371})
		p.thing("gen_stack",k*4.117,-4.216,90. if k<0 else -90.)
		p.pillars([[k*3.947,-2.479],[k*4.066,2.413],[k*4.064,7.227]],17.793,.827)
		p.hoist(k*3.717,3.632,90.,9.834,3.662)
		p.winch(k*3.641,-1.158,-90.*k,"lift_bell",316.,.0,2.914,.883,"drum_w" if k<.0 else "drum_e")
		p.fixture(k*3.517,-.843,"sodium",3.628,2.974,6.328)
	for z in [-2.651,.0,2.739,5.614,8.005]:
		p.fixture(.0,z,"work" if z>2. else "cold",9.314,12.728 if z>2. else 16.346,19.411,{"falloff":1.189,"distance":48.,"specular":.617,"shadow":false})
	p.mark_sign("绞车",-3,-5,N,"04   /   SOUND")
	p.mark_sign("起吊",2,-5,N,"HOIST   /   WH–04")
	p.mark_sign("转运",-5,6,W,"TUP   /   LOCK")
	p.mark_sign("内门",5,6,E,"HATCH   /   TUP")
	p.mark_sign("返航",0,9,S,"RETURN   /   63",3.297,3.064)
	p.mark_sign("高压护理",5,9,E,"H6   /   WARD")
	p.mark_sign("监督室",1,-5,N,"SUPERVISOR")
	p.mark_sign("锁钩",-5,9,W,"CLAWS")

static func _bridge(p:Deck)->void:
	# Leave a wide clear path to every viewport of the hyperbaric habitat.
	for k in [-1.,1.]:
		p.bank(4.827*k,4.249,E if k>0. else W,3,"tank_industrial",.591)
		p.hang(Vector3(4.152*k,7.453,.123),Vector3(3.919*k,7.737,2.361),1.991,.046)
		p.hang(Vector3(4.091*k,7.304,.158),Vector3(3.958*k,7.776,2.338),1.687,.031)
		p.hang(Vector3(4.081*k,7.471,2.561),Vector3(4.039*k,7.731,7.327),2.821,.052)
		p.cabling(4.146*k,-4.921,S,15,12.869)
		p.cabling(3.951*k,-4.921,S,15,13.017)
		p.cabling(2.551*k,-4.921,S,15,15.781)
		p.pillars([[k*2.571,-4.931],[k*2.527,8.964]],17.911,.718)
		p.things([["powerdrum",k*4.312,-3.301,k*28.],["triangle",k*3.358,-3.698,37.],
			["freight",k*4.544,.553,k*3.],["pallet",k*4.653,.963,-3.],["pressure",k*4.928,1.416],
			["transit",k*3.833,.831,k*12.],["cart",k*4.596,1.836,k*28.],["barrel",k*4.452,2.148],
			["cable_bin",k*4.831,2.973,-87.],["barrel",k*4.279,4.129],["barrel",k*4.441,4.431],
			["powerdrum",k*3.734,4.916,77.],["cablereel",k*3.613,5.721,17.],
			["cart",k*4.427,7.739,k*26.],["stretcher",k*4.47,8.869,k*93.],["triangle",k*3.823,8.117,22.],
			["transit",k*1.641,9.053,k*3.],["openbag",k*1.614,9.046,k*151.,.877],
			["powerdrum",k*2.043,8.977,k*36.],["rations",k*2.294,8.764,k*23.],
			["cart",k*1.289,7.452,k*12.],["hardhat",k*1.426,7.242,97.]])
		p.fixture(k*1.826,6.862,"warm",1.893,2.653,6.87)
		p.fixture(k*2.211,3.052,"cold",1.668,3.452,7.699)
		p.fixture(k*1.664,4.539,"work",1.628,4.241,6.726)
	p.things([["barrel",-4.238,-4.937],["cart",-4.428,-4.648,77.],["barrel",3.612,-4.826],
		["cable_bin",4.337,-5.032,11.],["openbag",2.616,-4.799,84.],["transit",.629,-4.944,19.],
		["triangle",1.074,-4.686,-7.],["cart",-1.163,-4.824,-57.],["powerdrum",-1.592,-4.977,-7.]])
	p.display_panel(-5,-2,W,"导索   /   西",2)
	p.display_panel(5,-4,E,"导索   /   东",2)
	p.display_panel(5,1,E,"水深   /   6",1)
	p.display_panel(-5,1,W,"钟体重心",1)
	p.fixture(-3.126,-4.814,"blue",2.161,2.728,4.675)
	p.fixture(2.073,-4.699,"warm",2.325,2.632,4.788)
	p.emit_steam(-4.812,4.983,.904,Vector3(.213,.811,-.263),1.137,.089)
	p.emit_steam(4.847,4.436,1.127,Vector3(-.235,.728,.162),1.584,.092)

static func _eastern(p:Deck)->void:
	p.mark_sign("橙线",11,-4,E,"O₂   /   A")
	p.mark_sign("旁路",6,-5,N,"VENT")
	p.mark_sign("检验间",9,0,S,"TEST")
	p.mark_sign("月池",6,-4,W,"04   /   EAST")
	p.gas_bank(7.458,-5.034,N,5,.716)
	p.gas_bank(10.887,-3.078,E,4,.77)
	p.gas_bank(8.072,-3.132,W,4,.732)
	p.gas_bank(9.245,-3.116,E,4,.732)
	p.pillars([[7.237,-3.411],[7.227,-.578],[9.999,-3.446],[9.968,-.549]],9.779,.694)
	p.conduit(8.493,-4.09,S,5,false,.117)
	p.conduit(8.797,-4.09,S,5,true,.171)
	p.air(11.,-.078,-89.)
	p.cabling(6.741,-4.914,S,6,6.917)
	p.cabling(10.455,-4.914,S,6,6.919)
	p.cabling(8.931,-4.937,S,6,6.986)
	p.cabling(8.641,-4.937,S,6,6.986)
	p.hoist(7.047,-2.381,90.,8.865,4.671)
	p.hoist(10.189,-2.431,90.,8.824,4.712)
	p.things([["oxygen",6.252,-2.793],["oxygen",6.54,-2.644,-9.],["oxygen",6.276,-2.559,17.],
		["oxygen",6.266,-2.301,21.],["oxygen",6.536,-2.339,-35.],["cart",6.846,-3.913,-25.],
		["pressure",6.178,-1.173,23.],["powerdrum",7.196,-.034,47.],["cable_bin",6.536,-1.484,121.],
		["transit",11.063,-4.951],["transit",10.896,-4.675,73.],["openbag",11.061,-4.962,15.,.878],
		["triangle",9.224,-4.618,-15.],["writing",7.886,.053,179.]])
	p.light_strip(7.228,-3.931,3,Vector2(.0,1.745),"clean",4.747,2.661,8.164)
	p.light_strip(10.19,-4.034,3,Vector2(.0,1.746),"sodium",4.839,3.146,9.121)
	p.fixture(6.128,-4.828,"blue",1.251,2.484,4.956)
	p.fixture(10.839,-4.033,"sodium",2.436,2.635,5.367)
	p.emit_steam(9.466,-1.787,2.136,Vector3(.241,.661,.184),1.53,.114)
	p.emit_steam(7.976,-3.092,2.439,Vector3(-.39,.991,.119),1.166,.096)

static func _air(p:Deck)->void:
	p.mark_sign("均压",11,4,E,"EQUAL   /   TUP")
	p.mark_sign("护理站",9,5,S,"WARD")
	p.mark_sign("月池",6,5,W,"WH–04")
	p.mark_sign("混气",9,1,N,"GAS   /   2")
	p.display_panel(11,3,E,"B6   /   4.60",0)
	p.display_panel(11,5,E,"H6   /   4.60",0)
	p.display_panel(7,1,N,"检漏   /   2",1)
	p.display_panel(10,5,S,"转运顺序",1)
	p.pillars([[7.146,2.065],[9.771,2.062],[7.138,3.671],[9.772,3.642]],5.778,.538)
	p.air(8.311,1.196,.0)
	p.air(8.862,1.202,.0)
	p.air(11.043,.987,-92.)
	p.desk(6.208,1.921,88.,"送检   /   H6",1)
	p.desk(6.211,2.573,92.,"送检   /   B6",1)
	p.plot(8.376,3.681,180.,"平衡点  4.60",0)
	p.bank(8.063,2.231,N,4,"comms_rack",.37)
	p.bank(8.071,2.536,S,4,"comms_rack",.37)
	p.bank(9.101,5.074,S,4,"battery_bank",.441)
	p.cabling(7.393,1.116,S,5,4.935)
	p.cabling(9.417,1.136,S,5,4.917)
	p.things([["cart",7.152,1.451,1.],["transit",9.234,2.833,96.],["pressure",9.652,3.148,49.],
		["triangle",10.239,2.937,52.],["openbag",11.088,2.009,131.],["writing",10.964,2.406,-89.],
		["barrel",6.647,3.771],["oxygen",6.981,4.912],["transit",7.255,5.094,4.],
		["seat",8.479,3.072,79.],["cart",9.161,4.189,-27.],["oxygen",10.979,3.167,32.]])
	p.light_strip(7.262,2.047,2,Vector2(1.804,.0),"warm",3.691,2.062,6.215)
	p.light_strip(6.342,4.397,3,Vector2(1.743,.0),"work",3.958,1.866,6.742)
	p.fixture(10.838,3.873,"blue",1.886,2.439,5.356)

static func _ward(p:Deck)->void:
	p.mark_sign("伤病交接",11,8,E,"MEDICAL   /   H6")
	p.mark_sign("压力检验",9,6,N,"LAB")
	p.mark_sign("月池",6,7,W,"04   /   WEST")
	p.mark_sign("返航厅",6,11,W,"RETURN")
	p.mark_sign("电台",10,11,S,"UPLINK")
	p.display_panel(11,9,E,"两侧内门",0)
	p.display_panel(11,7,E,"监护通路",0)
	p.display_panel(10,6,N,"减压   /   48 h",1)
	p.ward_row(6.532,6.346,N,2,3,true,.922)
	p.ward_row(9.284,6.478,N,3,1,true,.869)
	p.ward_row(6.543,10.86,S,2,1,true,.914)
	p.bank(10.961,9.775,E,6,"locker",.263,4)
	p.bank(7.679,8.21,W,3,"reception",.83)
	p.air(11.044,7.523,-90.)
	p.air(9.979,11.043,179.)
	p.desk(9.562,8.043,-2.,"西侧舱窗",2)
	p.desk(9.55,8.793,179.,"东侧舱窗",0)
	p.desk(8.166,10.937,177.,"医务联络",0)
	p.plot(8.195,7.612,4.,"费恩 · 沃德",1)
	p.things([["stretcher",6.703,8.862,-3.],["ivstand",6.397,8.813,21.],["cart",6.134,9.323,22.],
		["oxygen",6.736,9.518,87.],["oxygen",6.794,9.853,56.],["stool",7.158,9.613,41.],
		["tea",7.738,8.287,12.,1.138],["radio",7.661,8.829,-97.,1.138],["mug",7.659,9.238,84.,1.138],
		["headphones",7.748,9.819,9.,1.138],["chart",7.693,9.523,-17.,1.138],
		["cart",10.513,7.463,-14.],["stretcher",10.002,10.136,-87.],["writing",9.661,10.769,-87.],
		["openbag",8.606,9.91,98.],["stool",8.391,9.375,77.],["rations",10.678,9.036]])
	p.fixture(10.731,7.986,"cyan",2.267,2.691,5.572)
	p.light_strip(6.694,7.234,3,Vector2(1.659,.0),"clean",3.876,2.071,7.839)
	p.light_strip(6.847,10.093,3,Vector2(1.587,.0),"warm",3.766,1.684,7.121)

static func _home(p:Deck)->void:
	p.mark_sign("返航清点",0,15,S,"MUSTER   /   RR–63",3.224,3.023)
	p.mark_sign("卫星电话",5,12,E,"UPLINK")
	p.mark_sign("四号月池",0,10,N,"MOON POOL",3.131,3.252)
	p.mark_sign("高压护理",5,11,E,"H6")
	p.mark_sign("锁钩室",-5,11,W,"TUP")
	p.display_panel(-5,12,W,"交接   /   零点班",2)
	p.display_panel(4,15,S,"船舶   /   红隼号",2)
	p.seats(-4.842,12.056,W,4)
	p.seats(-3.091,13.415,S,3)
	p.seats(1.876,13.427,S,3)
	p.seats(-3.092,13.183,N,3)
	p.seats(1.873,13.204,N,3)
	p.pillars([[-4.086,12.187],[-1.791,12.181],[4.09,12.189],[1.791,12.185]],5.421,.572)
	p.pillars([[-3.938,14.815],[-1.294,14.977],[3.938,14.815],[1.294,14.977]],5.39,.582)
	p.desk(-1.415,10.292,-4.,"值班登记",0)
	p.desk(-2.094,10.281,-3.,"人事查询",1)
	p.desk(1.587,10.281,-1.,"月池来电",1)
	p.desk(2.211,10.272,3.,"物品寄存",0)
	p.bank(-5.113,15.068,S,5,"records_shelf",.554)
	p.bank(1.79,15.068,S,8,"locker",.26,3)
	p.bank(4.868,13.772,E,4,"comms_rack",.32)
	for k in [-1.,1.]:
		p.bank(3.975*k-.443,10.319,N,2,"reception",.828)
		p.cabling(4.021*k,10.169,S,5,4.713)
		p.hooks(1.002*k,15.323,S)
		p.hooks(4.961*k,11.885,E if k>0 else W,1)
		p.light_strip(k*1.021,11.359,2,Vector2(k*2.927,.0),"work",3.886,1.773,6.258)
		p.light_strip(k*1.857,14.053,2,Vector2(k*2.295,.0),"warm",3.498,2.022,6.856)
		p.fixture(.364*k,14.962,"warm",.927,2.441,3.519)
	p.things([["radio",-3.717,10.368,14.,1.132],["radio",4.349,10.376,-6.,1.132],
		["mug",-3.938,10.386,38.,1.135],["headphones",-4.292,10.377,14.,1.134],
		["tea",4.012,10.347,-31.,1.138],["cart",-4.371,10.961,81.],["triangle",-4.472,11.59,27.],
		["stool",-1.039,10.897,65.],["writing",-4.12,11.451,-87.],["writing",4.04,11.442,93.],
		["duffel",3.99,10.899,32.],["stretcher",-1.072,12.347,51.],["openbag",3.055,13.725,22.],
		["transit",3.966,14.238,13.],["barrel",-4.161,13.25],["pressure",-4.21,13.587],
		["openbag",1.797,14.869,-11.],["rations",-3.479,14.478,13.],["thermos",-3.237,14.395,18.]])

static func _radio(p:Deck)->void:
	p.mark_sign("通话",10,13,E,"KESTREL   /   16")
	p.mark_sign("海岸电台",7,15,S,"SAT   /   TX")
	p.mark_sign("返航厅",6,14,W,"BEACON")
	p.display_panel(10,14,E,"有效时隙   /   28 秒",2)
	p.display_panel(8,15,S,"海岸电台   /   收听",0)
	p.display_panel(10,12,E,"卫星可视",0)
	p.desk(6.812,12.294,2.,"海岸台   /   收听",2)
	p.desk(7.477,12.292,1.,"救援频道",2)
	p.bank(9.297,15.02,S,4,"comms_rack",.283)
	p.bank(6.209,14.259,W,4,"locker",.259,1)
	p.desk(8.756,14.993,177.,"人数清单",1)
	p.plot(8.543,13.634,-90.,"卫星覆盖区",1)
	p.seats(6.324,13.839,W,1)
	p.seats(7.979,12.801,N,2)
	p.cabling(9.532,12.103,S,4,4.112)
	p.things([["cart",9.925,14.628,3.],["transit",10.11,12.075],["triangle",9.661,12.336,21.],
		["radio",8.201,13.882,28.,.038],["openbag",8.477,14.123,-33.],
		["duffel",6.863,14.361,16.],["rations",6.591,14.342,31.],["thermos",6.479,14.391],
		["writing",7.946,14.979,-179.],["stool",7.773,14.64]])
	p.fixture(9.865,12.949,"cold",1.316,2.719,5.391)
	p.fixture(6.995,14.779,"warm",1.981,2.021,4.637)
	p.fixture(8.211,13.496,"sodium",1.436,3.174,6.263)

static func _inserts(p:Deck)->void:
	p.readout("witness",-3.734,-9.993,.776,"见证环","潜水监督   /   值班手册","一个人在更衣室挂上他的环，井边就有人替他挂上另一只。同样的黄铜，同样的号。\n\n第二只环，只有看见他本人回来才许摘。有人说这规矩费事，既然有电子名单，留一套不就行了。\n\n你得明白，第二只环是记在你名下的。",E)
	p.readout("train",-8.646,-6.038,.776,"调小一格","备件申请   /   贡纳","请换一把短柄扳手，给我们那个左撇子。现在这把要是往左转，肘子就得搁在人家鼻梁上。\n\n如果买不到，我也可以继续给他当搭档。",N)
	p.readout("north_gate",-10.027,11.041,.776,"凌晨两点的机场","马利克   /   胶片袋","孩子一口咬定我们窗外有三座机场。我说那是同一条跑道，今天风向变了，飞机从另一边飞。\n\n他说爸爸你刚回来，你怎么知道只剩一座？\n\n我算了一下，这回出门一百四十六天。够盖一座了。",N)
	p.readout("soundings",7.892,.076,.776,"水深二十厘米","测绘员   /   耿岳","回去后的第一桩活，给院里那口金鱼池做一幅等深图。上次电话里闺女说，能不能在每条鱼睡觉的位置上画颗星。\n\n我说要先知道它们晚上睡哪儿。她说她等我回来一起看。",N)
	p.readout("address",9.663,10.788,.776,"新住址","护理交接   /   伊内斯","给费恩填出院联络人时，他报了姐姐的名字，又说她还不知道那条街。\n\n我撕了一张处方笺，叫他给她画张小地图。末尾两个字写得特别大：敲门。",W)
	p.readout("spare",-4.107,11.462,.776,"备用钥匙","衣物袋   /   莉娅","我弟弟小时候怕黑，每次停电，先把手电筒交给我，自己捂着眼睛走。\n\n上个月他给我寄了一小串钥匙。说是出门的时候顺手多配了一套。\n\n今年还没有去过他家。",W)
	p.readout("map_home",4.051,11.466,.776,"从车站往回走","返航厅失物   /   费恩","姐，出站别坐车。沿着面包店的外墙走，过了蓝色的院门，第三个路口拐进去。\n\n朝街边的窗是厨房。从那儿看过去，能看见我搭在外面晒的两双袜子。\n\n自己开门就行。",E)
	p.readout("press_to_talk",7.945,14.971,.776,"不许抢话","值班电话   /   红隼号","松手，听别人说完。\n\n这个开关只要按着，海岸台就只能听见你。",N)
