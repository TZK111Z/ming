extends RefCounted
## The jaws have no override. Routing a live lift through the recovery press makes three physical contacts accessible.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func mercy() -> Deck:
	var p:=Deck.new("mercy","总回收台","天亮之前")
	p.index=30
	p.climate="interior"
	p.preset="midnight"
	p.bay("clock","派工室","office",-2,12,3,15,{"floor":"floor_ops","tint":"warm","wall":"wall_hab","height":4.86})
	p.bay("south","电缆存放处","warehouse",-9,11,-3,15,{"height":9.514,"floor":"floor_grate","tint":"work"})
	p.bay("weights","配重中转库","warehouse",-15,8,-10,15,{"height":12.477,"wall":"wall_pipe","floor":"floor_drain","tint":"sodium"})
	p.bay("left","吊具防冻站","engine",-15,1,-7,7,{"height":9.947,"wall":"wall_pipe","floor":"floor_grate","relight":"hitch","standby":.388,"tint":"cyan"})
	p.bay("clean","除油间","lab",-9,8,-7,10,{"height":5.94,"wall":"wall_lab","floor":"floor_lab","tint":"clean"})
	p.bay("safety","观摩厅","office",-6,7,6,10,{"height":6.852,"wall":"wall_lab","floor":"floor_ops","tint":"blue"})
	p.extend_bay("safety",-2,11,3,11)
	p.bay("monitor","机电控制室","control",4,11,10,15,{"height":5.435,"wall":"wall_hab","floor":"floor_lab","tint":"clean"})
	p.bay("outlet","备用控制间","engine",11,11,15,15,{"height":7.345,"wall":"wall_pipe","floor":"floor_mesh","relight":"offload","standby":.494})
	p.bay("right","随车维修站","warehouse",7,3,15,10,{"height":10.797,"wall":"wall_rib","floor":"floor_grate","relight":"trucks","standby":.516,"tint":"sodium"})
	p.bay("press","F–17   冲压井","warehouse",-6,-6,6,6,{"height":23.351,"wall":"wall_rib","floor":"floor_ops","tint":"work","automatic":false})
	p.encounters.press=[[-13.544,8.266],[13.544,8.266],[.0,-13.94]]
	p.bay("west","西侧维护台","warehouse",-15,-6,-7,0,{"height":8.695,"wall":"wall_pipe","floor":"floor_drain","tint":"cold","relight":"retired","standby":.237})
	p.bay("east","东侧维护台","warehouse",7,-6,15,2,{"height":10.74,"wall":"wall_rib","floor":"floor_mesh","tint":"work","relight":"retired","standby":.261})
	p.bay("winder","双联绞盘室","engine",8,-15,15,-7,{"height":11.676,"wall":"wall_pipe","floor":"floor_grate","tint":"sodium","relight":"drain","standby":.453})
	p.bay("north","月池接驳厅","warehouse",-7,-15,7,-7,{"height":12.841,"wall":"wall_rib","floor":"floor_ops","tint":"work","relight":"sync","standby":.427})
	p.bay("ward","深潜备勤室","lab",-15,-15,-8,-7,{"height":6.774,"wall":"wall_hab","floor":"floor_lab","tint":"clean"})
	p.start(-.893,15.086,N)
	_gates(p)
	_requests(p)
	_pressure(p)
	_service(p)
	_article(p)
	_charge(p)
	_bearing(p)
	_room(p)
	_fuses(p)
	_cage(p)
	_tower(p)
	_pass(p)
	_lab(p)
	_north(p)
	_diary(p)
	_workers(p)
	return p.finish()

static func _gates(p:Deck)->void:
	p.passage("start_w",-2,13,W,"claim")
	p.passage("parts",-9,14,W,"jig")
	p.passage("forklift",-11,8,N,"nose")
	p.passage("showers",-10,9,E,"steam")
	p.passage("ramp_w",-8,7,S,"steam")
	p.passage("kit",-7,9,E,"clean")
	p.passage("over_s",1,11,S,"record")
	p.passage("shop",3,13,E,"record")
	p.passage("shop_b",5,10,S,"record")
	p.passage("eastside",10,14,E,"canopy")
	p.passage("rolling",13,11,N,"offload")
	p.passage("rolling_n",8,11,N,"trucks")
	p.passage("lobby",6,9,E,"trucks")
	p.passage("clamp",-8,11,N,"clean")
	p.passage("arena",0,7,N,"siren")
	p.passage("egress",-5,7,N,"retired")
	p.passage("egress_b",5,7,N,"retired")
	p.passage("maintenance_w",-6,-2,W,"retired")
	p.passage("maintenance_e",6,-2,E,"retired")
	p.passage("transverse_w",-13,0,S,"stall")
	p.passage("transverse_e",14,2,S,"stall")
	p.passage("route_n",9,-6,N,"drain")
	p.passage("route_f",14,-6,N,"drain")
	p.passage("route_g",8,-10,W,"sync")
	p.passage("ward_n",-8,-9,E,"sync")
	p.passage("ward_s",-10,-6,N,"sync")
	p.passage("wheel",0,-6,N,"sync")
	p.passage("post",-7,-14,W,"sync")
	p.view(-2,12,N,3,"wall_glazed")
	p.view(-15,8,N,3,"wall_glazed")
	p.view(-7,14,S,1,"wall_hvac")
	p.view(-9,12,W,2,"wall_glazed")
	p.view(-6,7,N,1,"wall_bridge")
	p.view(-4,7,N,4,"wall_bridge")
	p.view(1,7,N,4,"wall_bridge")
	p.view(6,7,N,1,"wall_bridge")
	p.view(-7,2,E,4,"wall_glazed")
	p.view(7,4,W,3,"wall_glazed")
	p.view(6,11,N,1,"wall_medic")
	p.view(7,11,N,3,"wall_bridge")
	p.view(11,11,N,2,"wall_glazed")
	p.view(13,3,N,2,"wall_window")
	p.view(-6,-6,W,3,"wall_glazed")
	p.view(6,-6,E,3,"wall_glazed")
	p.view(6,-1,E,3,"wall_glazed")
	p.view(-6,-1,W,2,"wall_glazed")
	p.view(-6,-6,N,5,"wall_glazed")
	p.view(2,-6,N,4,"wall_glazed")
	p.view(-13,-7,S,2,"wall_bridge")
	p.view(-8,-12,E,3,"wall_glazed")
	p.view(-8,-8,E,2,"wall_glazed")
	p.view(8,-14,W,3,"wall_glazed")
	p.view(-3,-15,N,6,"wall_hvac")
	p.view(-15,-15,W,2,"wall_hvac")

static func _requests(p:Deck)->void:
	p.mandate("claim","archive","撤销回收委托",3,15,S,"抢在工票生效前撤销委托","派工室南墙的终端连着 F–17。先用随身的检修钥匙试一次。",{"plate":"07   /   派工","reward":"拒绝撤销   /   六人吊具已标为废料"})
	p.supply("jig",-7.786,11.979,S,"找出两根牵引索","配重有两个独立锁臂。去西边的电缆存放处，取两根钢芯牵引索。",[54,15,6,2,1,3])
	p.on_wall("clamp_1","switch","套上第一道牵引索",-15,14,W,{"plate":"左臂","duration":1.63,"reward":"左臂已归位"})
	p.on_wall("clamp_2","switch","套上第二道牵引索",-13,8,N,{"plate":"右臂","duration":1.63,"reward":"右臂已归位"})
	p.group_task("nose","保住月池吊具的配重","在配重库找两道橙色锁臂，把牵引索套上去。配重底下有检修车通过。",["clamp_1","clamp_2"])
	p.mandate("hitch","valve","松开吊钩的油锁",-15,2,W,"恢复吊具防冻站的油压","进入北面的泵房，在西端给油锁泄压。维修机在管线周围巡逻。",p.mechanism("hydro",4,213195,{"reward":"吊具回转受限   /   防冻阀恢复"}))
	p.task("secure","清除吊具下的割炬","别让检修机再靠近吊钩。用场内的立柱隔开它们。",{"kind":"defeat","group":"torch"})
	p.mandate("steam","switch","把蒸汽通入预热管",-7,5,E,"打开预热阀","往东走到观摩窗旁，接上防冻管。热蒸汽会冲过回程的通道。",{"plate":"蒸汽   /   WH–04","reward":"预热中   /   除油间解锁"})
	p.mandate("clean","key","拿取保险罩钥匙",-9,8,N,"找到保险罩的钥匙","除油间在吊具防冻站的东南角。钥匙挂在防护服上方。",{"reward":"红柄   /   保险罩"})
	p.mandate("record","archive","调出以往停机记录",-3,10,S,"查看观摩厅的事故记录","检查冲压井南面的记录柜。上次冲压机意外停机时，井底出现了三个凹坑。",{"plate":"作业事故   /   R–03","reward":"原因   /   冲头误触三处断路盘"})
	p.mandate("canopy","panel","解开底盘联锁",8,15,S,"先打开断路盘的保险罩","从观摩厅东门进入机电控制室，接通三块压盘的控制线。用钥匙撤去保护罩。",p.mechanism("feed",5,606661,{"plate":"释放盖板   /   R","reward":"底盘外露   /   断路盘  1   2   3"}))
	p.mandate("offload","switch","拔出锁销",15,11,E,"关闭场边的维修车道","从控制室进东面的备用控制间，在东墙找到总闸。关上它，让外面的轨道车停下来。",{"plate":"车库   /   制动","reward":"维修门开放   /   轨道断电"})
	p.supply("tools",13.987,3.969,S,"领取声诱饵和救援装备","穿过北面的车道，找到维修站里用于调试机械听觉的声诱饵。",[72,19,11,3,5,4])
	p.task("trucks","切断维修站增援","清掉随车维修站里的护卫机。回观摩厅的西门会自动解锁。",{"kind":"defeat","group":"escorts"})
	p.mandate("siren","switch","接管冲压井照明",1,7,N,"从观摩厅进入冲压井","从维修站西门返回观摩厅，打开井门。黄色圆盘是断路触头，想办法让冲头砸上去。",{"reward":"离开边沿后会激活 F–17   /   过门前补齐装备"})
	p.go_to("enter",.0,4.962,"进入冲压井","走到白线以内，让冲头听见你的脚步。冲头锁定目标后先变红再落下。",2.471,{"outro":"press"})
	p.task("strike_i","让冲头压坏第一处触头","踩住任意一个黄色圆盘。等追踪圈变红，马上冲刺躲开。也可以把声诱饵投到圆盘上。",{"kind":"flag","point":p.point_at(-3.386,2.066,.216)})
	p.task("strike_ii","再断开一条回路","找一处还亮着黄灯的触头。红圈亮起后，机械臂就不会再跟着你移动。",{"kind":"flag","point":p.point_at(.0,-3.485,.217)})
	p.task("strike_iii","压断最后一条回路","还剩一条回路。冲头会更快合拢，听到锁定提示就跑开。",{"kind":"flag","point":p.point_at(3.386,2.066,.217)})
	p.task("retired","离开冲头下方","等冲头收回。两侧的维护门将在电网断开后开启。",{"kind":"flag","point":p.point_at(.0,-5.936,2.469),"save":false,"after":"station_winter_4"})
	p.supply("breaker_box",-5.894,-5.877,E,"打开破拆箱","冲头失去动力，地面回收机准备接管。拿上冲压井西北角的破拆工具。",[97,18,16,3,3,3])
	p.task("stall","阻止 A–91 接手作业","击穿瞄准镜下方的观察窗。注意横扫和震荡波。冲压井两侧的维护台还有物资。",{"kind":"defeat","group":"handler","award":4})
	p.mandate("drain","panel","排空回收机的蓄能器",15,-5,E,"隔离液压回路","穿过东面的维护门，从外墙断开蓄能器，收回被占用的吊索。",p.mechanism("pressure",4,149346,{"reward":"月池吊具   /   解除征用"}))
	p.winder("sync",12.417,-12.844,S,5,"收齐牵引索","把空吊具转交给月池","去北面的双联绞盘室。让两道银线一起对准基准，防止吊具拧转。",{"award":2})
	p.mandate("test","valve","打开主泵回流阀",-4,-15,N,"给主泵排气","向西进入月池接驳厅。在北侧的红色回流阀旁，把试压池的冷水排进压舱柜，观察中间的试重框能否升起。",{"duration":1.953,"reward":"回流正常   /   正在提升试重框"})
	p.ping_at("observe",.656,-10.57,1.463,"检查试重框","靠近试压池，等试重框离开水面，用声呐确认框底的标识。",15.76,{"vantage":p.point_at(-2.177,-10.449),"motion":"recovered","settle":6.314})
	p.supply("bags",-14.112,-12.154,E,"带上六套保温毯","进西侧备勤室，取出门边成套封好的保温毯。不要拆开，月池有专用的递物闸。",[28,6,2,2,1,2])
	p.mandate("pool","elevator","下行至月池",-12,-15,N,"前往月池","从深潜备勤室北门乘梯下行。这里可以直接看到正在上升的潜水钟。")

static func _pressure(p:Deck)->void:
	# Dispatch. The foreman's orders are still printed on the original shift rail.
	p.mark_sign("单据归档",2,15,S,"CLAIMS",3.045,2.535)
	p.mark_sign("存放处",-2,12,W,"CABLE   STORE")
	p.mark_sign("机电室",3,12,E,"ELECTRICAL")
	p.mark_sign("观摩厅",2,12,N,"GALLERY")
	p.display_panel(-2,14,W,"配重   /   分开",2)
	p.display_panel(3,14,E,"在途工票   /   27",2)
	p.desk(.769,12.521,-2.,"派工   /   1",2)
	p.desk(.057,12.516,-2.,"派工   /   2",0)
	p.desk(1.893,13.812,-87.,"月池交接",1,false)
	p.desk(-1.526,13.926,91.,"收件",2,false)
	p.series(.066,15.041,S,4,"locker",.297)
	p.series(-2.151,14.993,W,1,"records_shelf",.632)
	p.series(-.729,13.349,N,3,"reception",.818)
	p.hooks(-1.543,15.332,S,1)
	p.hooks(-1.832,15.326,S,0)
	p.seats(-.071,13.934,N,2)
	p.things([["divertags",1.535,15.357,180.,1.325],["cart",.992,14.678,16.],["cart",2.309,14.007,-17.],
		["chart",-.432,13.349,8.,1.138],["radio",-.128,13.342,-19.,1.143],["headphones",.017,13.35,-7.,1.139],
		["mug",.156,13.308,17.,1.138],["scraps",.486,13.303,-18.,1.138],["cablereel",.782,13.364,43.,1.143],
		["openbag",.394,13.91,-18.,.45],["duffel",.744,13.833,25.],["bootrack",2.887,14.391,82.],
		["rations",2.547,13.75,-12.],["transit",2.271,12.117,-6.],["transit",2.285,12.116,17.,.894],
		["medkit",1.907,12.143,-38.],["seat",1.622,14.048,104.],["seat",-.418,12.604,46.]])
	p.cabling(-1.906,13.027,E,6,4.046)
	p.light_strip(-1.205,13.041,3,Vector2(1.762,.0),"work",3.342,1.227,6.16)
	p.light_strip(-1.374,14.614,3,Vector2(1.869,.0),"warm",3.412,1.188,6.424)
	p.fixture(2.669,14.65,"sodium",1.03,2.146,4.033)
	p.workshop("supplyroom",-1.896,12.164,E,2)
	# Cable stores are small enough for the replacement capstan only.
	p.mark_sign("派工",-3,14,E,"CLAIMS")
	p.mark_sign("配重",-9,15,W,"BALLAST")
	p.mark_sign("牵引索",-7,11,N,"REPLACEMENT",3.39,2.77)
	p.mark_sign("除油",-9,11,N,"CLEAN")
	p.winch(-5.849,13.514,85.,"jig",147.,-1.729,3.297,.667)
	p.hoist(-5.744,13.551,90.,8.576,3.684,"jig",-1.946)
	p.hoist(-8.203,12.311,0.,8.689,4.798)
	p.fret(-8.047,10.977,S,5,8.477,.751)
	p.cabling(-7.911,11.077,S,5,7.735)
	p.fret(-9.047,13.531,E,7,8.567,.638)
	p.pillars([[-7.118,12.911],[-7.117,14.817],[-4.535,12.912],[-4.481,14.819]],8.484,.574)
	p.bank(-5.375,10.935,N,7,"gen_bus",.409)
	p.thing("gen_stack",-6.323,15.146,180.)
	p.thing("gen_stack",-5.499,15.146,180.)
	p.things([["cable_bin",-8.452,11.349,-8.],["transit",-7.733,11.174,3.],
		["barrel",-7.426,11.207],["pressure",-7.003,11.114,37.],["cable_bin",-6.149,11.066,4.],
		["powerdrum",-6.541,11.633,-37.],["powerdrum",-6.19,11.623,9.],
		["transit",-8.933,12.237],["transit",-8.926,12.235,14.,.891],["powerdrum",-8.891,12.661,-24.],
		["cable_bin",-8.34,14.991,3.],["cable_bin",-7.455,15.065,-3.],
		["pressure",-8.237,14.579,69.],["cart",-7.696,14.578,-21.],
		["transit",-4.176,14.957,-7.],["transit",-3.696,14.968,11.],["cart",-3.311,14.731,28.],
		["powerdrum",-4.131,11.723,24.],["barrel",-3.862,11.98],["powerdrum",-3.616,11.707,17.]])
	p.emit_steam(-5.486,14.961,3.793,Vector3(-.78,3.749,-2.712),.953,.08)
	p.light_strip(-8.347,12.689,4,Vector2(1.586,.0),"sodium",3.627,1.365,7.275)
	p.light_strip(-8.371,14.389,3,Vector2(1.998,.0),"clean",4.157,1.647,7.41)
	p.parts("tensioner",-4.767,11.824,2)

static func _service(p:Deck)->void:
	# Counterweights on an overhead line. The loading track crosses both stops.
	p.mark_sign("存放处",-10,15,E,"STORE")
	p.mark_sign("防冻站",-10,8,N,"OIL   BATTERY")
	p.mark_sign("牵引左臂",-15,13,W,"C–1   /   FAST")
	p.mark_sign("牵引右臂",-14,8,N,"C–2   /   FAST")
	p.mark_sign("除油",-10,10,E,"DEGREASE")
	p.thing("shutter",-12.612,15.269,180.)
	p.thing("twin_bed",-14.217,11.371,90.)
	p.thing("twin_bed",-10.865,11.177,-90.)
	p.thing("gen_block",-14.548,9.58,-2.)
	p.thing("sled",-10.612,12.828,22.)
	p.pillars([[-13.55,9.449],[-13.559,14.022],[-11.962,9.446],[-11.93,14.104]],11.623,.731)
	for x in [-13.556,-11.959]:
		p.fret(x,7.996,S,8,11.654,.737)
		p.cabling(x,7.996,S,8,11.091)
	p.fret(-15.,9.431,E,6,10.897,.698)
	p.fret(-15.,14.063,E,6,10.896,.698)
	p.hoist(-13.587,12.892,90.,11.426,7.431,"clamp_1",-2.487)
	p.hoist(-11.906,10.227,90.,11.426,6.984,"clamp_2",-2.027)
	p.davit(-14.461,12.967,90.,"clamp_1",-88.,2.139,-1.183)
	p.davit(-11.954,8.354,1.,"clamp_2",-56.,2.147,-1.167)
	p.rail("tram",-13,15,N,6,"jig","nose",.347,13.245)
	p.things([["barrel",-14.609,15.079],["barrel",-14.907,14.902],["transit",-14.277,15.126,-8.],
		["barrel",-14.911,10.595],["powerdrum",-14.899,10.964,41.],["pressure",-14.876,12.297,89.],
		["powerdrum",-14.665,13.683,17.],["cart",-14.441,13.976,-11.],["cable_bin",-11.098,14.879,-5.],
		["barrel",-10.482,14.863],["barrel",-10.127,14.961],["powerdrum",-11.313,14.324,51.],
		["cart",-11.629,13.817,-7.],["powerdrum",-10.212,11.836,-9.],["pressure",-10.234,11.52],
		["cable_bin",-10.551,10.028,5.],["cart",-10.946,9.662,43.],["barrel",-10.298,8.251]])
	p.emit_steam(-10.931,11.264,7.497,Vector3(-2.617,3.717,-.634),1.058,.14)
	p.emit_steam(-14.185,11.454,7.841,Vector3(4.312,3.046,1.463),1.088,.131)
	p.light_strip(-14.202,14.27,3,Vector2(.0,-2.753),"work",3.793,1.527,6.551)
	p.light_strip(-11.602,14.948,4,Vector2(.0,-2.047),"sodium",3.638,1.536,6.136)
	p.fixture(-12.219,12.536,"clean",10.423,8.626,16.333,{"cone":41.,"falloff":1.29})
	p.fixture(-12.549,9.112,"cold",8.33,8.265,15.617,{"cone":42.,"falloff":1.26})
	p.kit_box("couplings",-13.818,8.125,S,1)
	p.parts("leftovers",-10.781,15.181,2)

static func _article(p:Deck)->void:
	p.mark_sign("配重",-10,7,S,"WEIGHTS")
	p.mark_sign("除油",-9,7,S,"DEGREASE")
	p.mark_sign("维护台",-12,1,N,"WEST   REPAIR")
	p.mark_sign("油锁",-15,1,W,"LOCK   /   A")
	p.mark_sign("解冻",-7,6,E,"THAW   /   B")
	p.thing("thermal_cage",-13.198,3.922,90.)
	p.thing("thermal_cage",-10.235,3.936,-90.)
	p.pillars([[-13.943,5.387],[-11.487,5.396],[-9.186,5.389],[-13.92,2.325],[-11.493,2.317],[-9.184,2.318]],9.675,.819)
	for z in [2.317,5.389]:
		p.fret(-15.023,z,E,9,8.998,.723)
		p.cabling(-15.013,z,E,9,8.388)
		p.hang(Vector3(-13.944,8.512,z),Vector3(-11.486,8.512,z),2.626,.043)
		p.hang(Vector3(-11.486,8.512,z),Vector3(-9.187,8.512,z),1.73,.039)
	p.conduit(-15.03,3.232,S,4,false,.34)
	p.conduit(-14.657,3.239,S,4,true,.466)
	p.conduit(-14.869,1.059,E,3,true,.41)
	p.conduit(-11.417,1.124,E,5,false,.508)
	p.gas_bank(-7.053,1.482,E,4,.813)
	p.thing("brine_pump",-8.568,2.977,0.)
	p.thing("pump_skid",-13.81,6.461,.0)
	p.thing("pump_skid",-12.547,6.483,.0)
	p.things([["pressure",-8.843,1.944],["barrel",-8.447,1.696],["powerdrum",-8.149,1.697,18.],
		["cart",-7.872,3.96,24.],["barrel",-8.862,4.588],["powerdrum",-9.129,4.683,47.],
		["powerdrum",-9.216,6.032,-29.],["transit",-9.589,6.113,-11.],["transit",-9.593,6.115,9.,.889],
		["barrel",-11.487,6.749],["pressure",-13.962,4.633,23.],["transit",-14.057,2.992,5.],
		["powerdrum",-14.023,3.373,-27.],["powerdrum",-13.715,3.041,47.],
		["roadblock",-11.692,3.111,14.],["cable_bin",-10.496,1.679,4.],["barrel",-11.273,1.736]])
	p.steam("thermal_a",-15,5,W,7.81,"hitch",.722,"nose")
	p.steam("thermal_b",-7,3,E,7.17,"steam",.247,"hitch")
	p.steam("thermal_c",-9,7,S,7.716,"clean",.614,"steam")
	p.emit_steam(-13.247,3.429,6.474,Vector3(-2.34,2.783,.748),1.076,.16)
	p.emit_steam(-10.178,4.22,6.179,Vector3(3.17,2.623,.417),1.126,.141)
	p.light_strip(-14.119,2.632,4,Vector2(1.883,.0),"sodium",3.475,1.474,6.472)
	p.light_strip(-14.011,5.708,4,Vector2(2.017,.0),"cyan",3.43,1.214,6.438)
	p.fixture(-7.573,5.473,"clean",1.919,3.413,6.511)
	p.fixture(-13.786,1.663,"sodium",1.657,2.516,5.268)
	p.kit_box("oil_access",-9.896,6.942,N,1)
	p.parts("heatsink",-8.766,3.855,1)
	# A clean threshold between heavy machinery and the inspection walk.
	p.shower(-8.926,10.023,178.)
	p.shower(-8.463,10.034,184.)
	p.shower(-8.039,10.039,181.)
	p.thing("rinse_table",-7.203,8.079,-2.)
	p.hooks(-9.324,8.532,W,1)
	p.hooks(-9.319,8.106,W,2)
	p.thing("bootrack",-7.119,10.104,173.)
	p.thing("rescue",-7.537,10.131,177.)
	p.fixture(-8.03,8.826,"clean",1.47,3.637,6.636)

static func _charge(p:Deck)->void:
	p.mark_sign("冲压井",-1,7,N,"F–17   /   STAND   CLEAR")
	p.mark_sign("维修站",6,8,E,"TRUCKS")
	p.mark_sign("机电室",4,10,S,"ELECTRICAL")
	p.mark_sign("除油",-6,8,W,"WASH")
	p.mark_sign("记录柜",-4,10,S,"INCIDENTS")
	p.mark_sign("派工室",0,11,S,"CLAIMS")
	p.series(-5.483,9.698,S,3,"records_shelf",.731)
	p.series(-5.483,8.813,S,3,"terminal_row",.727)
	p.series(-2.733,8.813,S,3,"terminal_row",.727)
	p.series(1.48,8.814,S,4,"terminal_row",.727)
	p.series(1.48,9.576,S,4,"terminal_row",.729)
	p.bank(1.481,10.867,S,2,"locker",.29,0)
	p.series(-1.59,10.916,S,4,"locker",.299)
	p.service(-3.047,7.497,180.,"护栏   /   解除",2)
	p.service(2.118,7.51,180.,"作业烟尘",1)
	p.service(2.666,7.51,180.,"回转半径",2)
	p.plot(-4.442,7.911,181.,"历年事故   /   19",0)
	p.desk(5.093,7.839,-174.,"安全示范",1)
	p.desk(4.458,7.821,-179.,"急停",2,false)
	p.things([["openbag",-4.812,8.804,27.,.454],["duffel",2.867,9.593,177.,.446],
		["hardhat",-1.426,8.832,157.,.447],["thermos",1.773,9.514,71.],
		["cart",-3.168,9.385,-43.],["stool",-3.472,7.311,21.],["mug",-3.093,7.484,-14.,1.034],
		["seat",2.162,7.885,14.],["cart",3.438,7.544,-42.],["stool",3.091,9.887,8.],
		["radio",5.124,7.717,131.,.818],["bootrack",5.938,10.058,-84.],["coverall",6.206,10.014,-90.,.467]])
	p.cabling(-5.963,8.269,E,13,5.843)
	p.cabling(-5.976,9.896,E,13,5.866)
	p.fret(-5.99,7.172,E,13,6.113,.483)
	p.light_strip(-5.124,8.34,6,Vector2(2.045,.0),"work",3.641,1.413,6.412)
	p.light_strip(-5.393,9.864,5,Vector2(2.589,.0),"blue",3.649,.84,5.819)
	p.fixture(.14,7.677,"sodium",1.982,3.622,6.471)
	p.workshop("review_shop",3.042,10.871,N,2)
	p.kit_box("decal",-1.921,10.091,E,1)

static func _bearing(p:Deck)->void:
	# Triple-circuit protection and the old shunt room.
	p.mark_sign("派工",4,12,W,"DISPATCH")
	p.mark_sign("观摩",4,11,N,"GALLERY")
	p.mark_sign("备用",10,13,E,"AUX")
	p.mark_sign("保险罩",9,15,S,"R   /   BYPASS")
	p.mark_sign("维修站",9,11,N,"TRUCKS")
	p.display_panel(5,15,S,"冲压记录",2)
	p.display_panel(6,15,S,"工作负荷",0)
	p.display_panel(10,12,E,"电网",1)
	p.desk(5.259,14.523,179.,"井下操作",0)
	p.desk(5.926,14.521,178.,"开合   /   Ⅰ",1)
	p.desk(6.584,14.527,179.,"平移   /   Ⅱ",2,false)
	p.desk(7.207,11.724,2.,"高温作业",0)
	p.desk(6.578,11.742,3.,"风机站",1,false)
	p.plot(8.035,13.372,-2.,"F–17   /   闭锁图",2)
	p.bank(4.291,11.347,W,3,"comms_rack",.294)
	p.bank(4.021,14.021,W,4,"comms_rack",.312)
	p.bank(8.834,15.074,S,4,"locker",.322,2)
	p.seats(5.563,12.796,W,2)
	p.seats(9.525,12.241,E,2)
	p.hooks(4.789,15.343,S,0)
	p.things([["cart",6.784,12.678,16.],["cablereel",6.704,14.504,28.,.816],
		["openbag",9.459,12.726,-13.,.446],["seat",8.489,13.911,-146.],["seat",7.721,13.935,126.],
		["headphones",7.167,11.857,43.,.815],["cart",8.822,11.926,73.],["rations",9.27,11.467,-18.],
		["transit",9.911,11.189],["transit",9.914,11.18,18.,.889],["hardhat",10.16,11.472],
		["pressure",7.321,14.931],["radio",5.766,14.444,188.,.817],["cart",9.247,14.377,6.]])
	p.light_strip(5.247,12.204,4,Vector2(1.433,.0),"clean",3.24,1.275,6.341)
	p.light_strip(5.128,14.646,4,Vector2(1.399,.0),"warm",3.118,1.343,6.213)
	p.cabling(4.072,12.707,E,7,4.614)
	p.cabling(4.079,14.939,E,7,4.614)
	p.parts("datecode",9.237,11.743,1)
	p.mark_sign("机电室",11,15,W,"CONTROL")
	p.mark_sign("车库",12,11,N,"TRUCKS")
	p.mark_sign("制动",15,12,E,"CLUTCH")
	p.thing("gen_block",12.611,12.613,.0)
	p.thing("gen_block",13.915,12.641,.0)
	p.thing("gen_stack",12.625,11.193,0.)
	p.bank(11.178,11.247,W,6,"gen_bus",.443)
	p.bank(15.023,13.312,E,4,"gen_bus",.453)
	p.conduit(11.769,15.081,E,4,false,.216)
	p.cabling(11.042,13.954,E,5,5.341)
	p.steam("charge",13,15,S,7.126,"offload",.145,"canopy")
	p.light_strip(11.842,14.163,3,Vector2(1.339,.0),"sodium",3.592,1.609,6.393)
	p.light_strip(11.784,11.413,3,Vector2(1.431,.0),"work",3.442,1.598,6.476)
	p.emit_steam(13.646,12.223,3.17,Vector3(-3.139,3.446,-.084),1.116,.148)
	p.things([["cart",11.639,13.561,61.],["cable_bin",14.823,14.892,-3.],
		["powerdrum",14.771,14.441,-31.],["powerdrum",14.442,14.571,17.],["barrel",12.027,14.64],
		["pressure",11.681,12.11,61.],["barrel",14.766,12.316],["cart",14.777,12.764,-46.]])
	p.kit_box("chargers",12.009,11.228,S,1)

static func _room(p:Deck)->void:
	# Rail rests Y20.18. All inner catwalks and X bracing finish below 18.28.
	var fixed:={"collision":false}
	for n:Vector2i in [N,E,S,W]:
		var normal:=Deck.normal(n)
		var yaw:=rad_to_deg(Deck.yaw_facing(-n))
		var sideways:=Vector2(n.y,-n.x)
		var mid:=Vector2(n)*6.452
		var sign_post:=mid if n.y!=0 else mid+sideways*1.26
		p.thing("foundry/pit_brand",sign_post.x,sign_post.y,yaw,9.917,1.,fixed)
		p.fixture(sign_post.x-n.x*.524,sign_post.y-n.y*.524,"warm",6.742,13.07,6.752,{"distance":52.,"falloff":1.04,"shadow":false,"haze":.974})
		for i in range(-5,6):
			var a:Vector2=mid+sideways*i
			p.thing("foundry/pit_gallery",a.x,a.y,yaw,4.128,1.,fixed)
			p.thing("foundry/pit_gallery",a.x,a.y,yaw,14.974,1.,fixed)
			if i%2==0:
				var b:=a-Vector2(n)*.634
				p.fixture(b.x,b.y,"sodium" if n.x else "clean",4.682,4.89,10.477,{"distance":43.,"falloff":1.2,"shadow":false,"specular":.467})
				p.fixture(b.x,b.y,"sodium",7.415,15.316,10.851,{"distance":53.,"shadow":false,"specular":.516})
				if absi(i)==2:
					p.fixture(b.x,b.y,"clean" if i>0 else "warm",67.48,14.819,34.635,{"distance":49.,"cone":34.1,"aim":-normal+Vector3.DOWN*.519,"softness":1.33,"haze":1.18,"falloff":1.38,"size":.313})
		for f in [-5.793,-3.483,-1.496,1.496,3.483,5.793]:
			if n.x and absf(f-1.496)<.1:continue
			var a:Vector2=mid+sideways*f
			p.thing("foundry/pit_support",a.x,a.y,yaw,4.016,1.,fixed)
		for i in [-5,-4,-3,-2,3,4,5]:
			var a:Vector2=mid+sideways*i
			p.thing("foundry/pit_plant",a.x,a.y,yaw,7.899,1.,fixed)
		for i in [-5.,-3.,-.54,2.77]:
			var a:Vector2=mid+sideways*i-Vector2(n)*.217
			var b:Vector2=mid+sideways*(i+2.)-Vector2(n)*.217
			p.hang(Vector3(a.x,14.987,a.y),Vector3(b.x,14.992,b.y),1.239,.062)
			p.hang(Vector3(a.x,14.946,a.y),Vector3(b.x,14.966,b.y),1.48,.037)
		var corner:=mid-sideways*6.093-Vector2(n)*.378
		p.pillars([[corner.x,corner.y]],18.038,1.17)
		p.fixture(corner.x-n.x*.62,corner.y-n.y*.62,"work",5.544,4.263,11.028,{"falloff":1.17,"distance":46.})
	for x in [-3.,.0,3.]:
		for z in [-3.,.0,3.]:
			p.fixture(x,z,"cold" if x==.0 else "work",9.825,9.746,18.13,{"size":.385,"falloff":1.186,"haze":.717,"shadow":false,"distance":46.})
	p.kit_box("hatch_a",-5.793,3.119,E,1)
	p.kit_box("hatch_b",5.917,3.049,W,1)
	p.kit_box("hatch_c",5.754,-5.876,W,2)
	p.mark_sign("观摩厅",1,6,S,"WATCH")
	p.mark_sign("西侧补给",-6,-3,W,"WEST   /   KIT")
	p.mark_sign("东侧补给",6,-3,E,"EAST   /   KIT")
	p.mark_sign("接驳大厅",-1,-6,N,"MOON   POOL")
	p.things([["roadblock",-6.002,4.214,83.],["roadblock",6.004,4.198,93.],
		["roadblock",-6.005,-.357,97.],["roadblock",6.003,-.357,86.],
		["barrel",6.131,5.032],["barrel",5.792,4.995],["pressure",-6.033,5.014],
		["cable_bin",-4.175,6.022,3.],["cable_bin",4.017,5.989,-3.],
		["barrel",3.381,6.028],["barrel",-3.541,6.044],["cart",-5.973,2.513,127.],
		["transit",-5.976,-5.274,-3.],["transit",-5.967,-5.258,14.,.893],["cart",-5.272,-5.922,82.],
		["powerdrum",5.166,-5.922,-14.],["cart",5.776,-5.148,14.],["roadblock",5.91,-4.163,101.],
		["powerdrum",-5.98,-4.815,-19.],["powerdrum",-5.988,-4.507,41.],
		["barrel",6.058,-3.652],["barrel",-6.147,-4.219],["cable_bin",6.007,1.752,87.],
		["transit",-3.261,-6.086,-4.],["transit",-2.917,-6.074,9.],["pressure",-2.551,-6.06],
		["pressure",3.049,-6.103],["powerdrum",3.389,-6.049,51.],["barrel",3.858,-6.087]])
	p.emit_steam(-5.885,-3.721,11.36,Vector3(4.21,2.221,.952),1.35,.114)
	p.emit_steam(5.877,4.689,8.739,Vector3(-4.176,3.413,-.461),1.153,.161)
	p.emit_steam(3.584,-5.934,12.173,Vector3(.107,1.982,3.819),1.268,.139)
	p.emit_steam(-3.432,5.834,3.771,Vector3(.213,1.766,-2.139),1.156,.122)

static func _fuses(p:Deck)->void:
	# A pair of parked service chassis flank a dead trolley line.
	p.mark_sign("备用",12,10,S,"AUX")
	p.mark_sign("观摩厅",7,8,W,"GALLERY")
	p.mark_sign("东侧维护台",15,3,N,"EAST")
	p.mark_sign("声诱饵",14,3,N,"LOCATORS")
	p.thing("shutter",10.946,2.773,.0)
	p.thing("shutter",15.212,8.536,-90.)
	p.thing("k26",9.338,5.839,148.)
	p.thing("k26",8.564,5.141,146.)
	p.thing("wagon",10.017,9.456,0.)
	p.thing("mill_bed",14.203,8.331,-90.)
	p.thing("gen_block",14.702,5.354,-4.)
	p.thing("weather_rack",8.343,2.977,4.)
	p.thing("weather_rack",9.412,2.965,4.)
	p.pillars([[7.663,5.556],[7.663,8.427],[11.041,5.553],[11.037,8.414],[13.558,5.535],[13.531,8.44]],10.452,.863)
	p.fret(7.091,5.55,E,9,9.655,.736)
	p.fret(7.096,8.44,E,9,9.655,.736)
	p.cabling(7.027,5.551,E,9,9.031)
	p.cabling(7.025,8.44,E,9,9.03)
	p.cabling(11.023,3.02,S,8,8.031)
	p.cabling(13.524,3.014,S,8,8.046)
	p.hoist(9.021,5.587,.0,9.686,5.625,"tools",-1.426)
	p.hoist(12.287,8.464,.0,9.671,6.416,"trucks",-2.023)
	p.winch(11.962,3.859,173.,"offload",61.,.461,3.079,.646)
	p.rail("tram_s",12,10,N,5,"canopy","offload",.329,14.578)
	p.conduit(7.169,3.651,S,4,false,.317)
	p.thing("sled",8.411,7.763,91.)
	p.things([["barrel",14.763,3.322],["powerdrum",14.432,3.11,-26.],["pressure",14.013,4.951,111.],
		["cable_bin",13.778,5.944,2.],["cable_bin",13.696,6.471,-14.],["cart",13.487,6.923,-46.],
		["roadblock",11.182,6.891,8.],["pressure",10.436,6.986,49.],["transit",10.227,6.692,22.],
		["powerdrum",10.011,5.967,27.],["powerdrum",10.313,5.786,-37.],["cart",10.079,5.419,43.],
		["barrel",9.265,4.079],["pressure",9.683,4.047],["powerdrum",8.761,6.442,27.],["powerdrum",8.33,6.239,-31.],
		["cable_bin",9.087,8.241,-2.],["transit",8.391,8.367,-7.],["transit",8.391,8.365,8.,.892],
		["barrel",10.778,8.854],["barrel",10.454,8.781],["pressure",10.135,8.689],
		["cart",11.263,9.236,41.],["cable_bin",14.427,9.661,-1.],["powerdrum",13.818,9.836,21.],
		["hot_air",11.546,5.343,-33.],["foundry/lane_beacon",8.726,9.136,19.,.0,1.,{"collision":false}],["foundry/lane_beacon",7.975,8.672,7.,.0,1.,{"collision":false}]])
	p.emit_steam(14.794,5.23,3.02,Vector3(-3.743,2.861,.997),1.242,.127)
	p.emit_steam(11.723,7.18,2.353,Vector3(-.257,3.341,-2.189),1.127,.146)
	p.light_strip(7.936,9.451,4,Vector2(1.882,.0),"work",4.036,1.788,6.619)
	p.light_strip(8.041,6.943,4,Vector2(1.874,.0),"blue",3.471,1.586,6.624)
	p.light_strip(7.998,4.138,4,Vector2(1.934,.0),"sodium",4.021,1.771,6.724)
	p.fixture(13.73,3.783,"clean",1.968,3.342,5.421)
	p.kit_box("jaws",7.417,6.896,E,2)
	p.parts("chassis",9.194,8.653,1)

static func _cage(p:Deck)->void:
	# Optional western refuge reached during the ground-machine fight.
	p.mark_sign("冲压井",-7,-1,E,"F–17")
	p.mark_sign("备勤",-9,-6,N,"CREW")
	p.mark_sign("防冻",-14,0,S,"PUMP")
	p.mark_sign("补给",-11,-6,N,"SERVICE   /   1")
	p.thing("gen_block",-11.862,-3.565,90.)
	p.thing("gen_block",-12.327,-2.469,90.)
	p.thing("gen_stack",-13.818,-3.347,91.)
	p.thing("battery_bank",-8.854,-4.573,-1.)
	p.thing("pump_skid",-14.519,-4.179,88.)
	p.thing("pump_skid",-14.517,-2.773,90.)
	p.thing("pump_skid",-14.541,-1.311,90.)
	p.bank(-10.489,-.119,S,6,"gen_bus",.436)
	p.series(-7.026,-4.641,E,4,"comms_rack",.321)
	p.conduit(-15.062,-5.983,E,5,false,.11)
	p.conduit(-15.069,-5.67,E,5,true,.239)
	p.cabling(-14.939,-5.057,E,9,6.771)
	p.cabling(-14.939,-1.843,E,9,6.654)
	p.pillars([[-10.069,-2.917],[-13.679,-2.933],[-13.678,-4.941],[-10.062,-4.938]],8.516,.68)
	p.hoist(-12.072,-3.596,.0,7.706,2.496)
	p.hoist(-14.372,-1.455,90.,7.736,3.274)
	p.things([["powerdrum",-9.176,-1.188,-13.],["powerdrum",-9.511,-1.132,33.],
		["cart",-9.844,-1.446,47.],["cart",-7.167,-.297,-7.],["pressure",-10.465,-1.371,27.],
		["transit",-10.066,-3.763],["transit",-10.056,-3.744,9.,.893],
		["cable_bin",-8.423,-.917,5.],["barrel",-8.217,-3.754],["powerdrum",-8.597,-3.697,-24.],
		["cart",-13.925,-.167,14.],["cart",-14.826,-.258,36.],["pressure",-11.193,-.079,53.]])
	p.light_strip(-13.93,-1.901,4,Vector2(1.952,.0),"warm",3.744,1.744,6.748)
	p.light_strip(-13.88,-4.717,4,Vector2(1.867,.0),"blue",3.618,1.237,6.334)
	p.emit_steam(-14.488,-2.687,3.452,Vector3(4.06,2.67,.306),1.099,.105)
	p.workshop("shopwest",-11.259,-.684,N,2)
	p.kit_box("west_case",-8.293,-2.917,S,2)
	p.kit_box("west_pod",-12.126,-4.809,S,2)
	p.parts("relay_c",-8.549,-1.449,2)

static func _tower(p:Deck)->void:
	# Eastern accumulator hall. Power is mechanically isolated on the far side.
	p.mark_sign("冲压井",7,-1,W,"F–17")
	p.mark_sign("维修",15,2,S,"TRUCKS")
	p.mark_sign("绞盘",10,-6,N,"HOIST")
	p.mark_sign("绞盘",13,-6,N,"HOIST")
	p.mark_sign("蓄能器",15,-4,E,"BLEED   /   OIL")
	p.thing("drying_tower",10.216,-4.216,89.)
	p.thing("drying_tower",10.233,-2.693,90.)
	p.thing("drying_tower",10.232,-1.196,90.)
	p.thing("breathing_sphere",8.078,-5.019,-7.)
	p.thing("breathing_sphere",11.753,-4.627,11.)
	p.thing("breathing_sphere",12.268,-1.359,0.)
	p.thing("brine_pump",11.073,.923,4.)
	p.gas_bank(15.063,-2.873,E,6,.811)
	p.conduit(7.413,1.785,E,6,true,.216)
	p.conduit(7.412,2.137,E,6,false,.393)
	p.cabling(7.067,-4.589,E,9,8.84)
	p.cabling(7.036,-1.906,E,9,8.87)
	p.cabling(9.324,-5.983,S,9,9.697)
	p.pillars([[9.362,-4.578],[9.37,-1.881],[12.939,-4.572],[12.944,-1.919]],10.281,.786)
	for z in [-4.58,-1.911]:
		p.fret(6.99,z,E,9,9.891,.608)
		p.hang(Vector3(9.366,9.924,z),Vector3(12.941,9.924,z),2.572,.065)
	p.steam("accum",15,1,E,8.106,"drain",.615,"stall")
	p.steam("oil",11,-6,N,7.237,"drain",.278,"stall")
	p.things([["barrel",8.13,-3.768],["barrel",8.474,-3.811],["powerdrum",7.797,-3.614,-19.],
		["transit",9.298,-.074,4.],["transit",9.317,-.079,13.,.895],["cart",9.723,.312,23.],
		["cable_bin",8.566,.916,-3.],["pressure",8.228,.37,17.],["powerdrum",7.721,.844,19.],
		["powerdrum",9.189,1.054,16.],["barrel",10.067,-5.786],["cart",10.296,-5.545,61.],
		["cart",11.444,-3.565,16.],["powerdrum",11.879,-3.612,-6.],["powerdrum",12.256,-3.626,17.],
		["roadblock",13.933,-3.957,23.],["pressure",13.511,-4.439,9.],
		["powerdrum",12.34,.792,18.],["powerdrum",12.741,.784,28.],["cart",12.883,1.299,36.],
		["freight",13.258,.741,2.],["transit",13.638,.701,-7.],["pressure",14.406,.96,11.]])
	p.light_strip(8.201,-5.498,4,Vector2(.0,2.112),"work",3.519,1.327,6.486)
	p.light_strip(11.656,-5.747,4,Vector2(.0,2.154),"blue",3.516,1.311,6.451)
	p.light_strip(14.222,-5.133,4,Vector2(.0,2.123),"sodium",3.711,1.698,6.738)
	p.emit_steam(10.206,-1.192,8.197,Vector3(3.951,1.618,2.863),1.174,.135)
	p.emit_steam(11.387,.644,3.899,Vector3(-3.064,2.503,-.962),.992,.113)
	p.kit_box("east_case",8.482,-1.027,W,1)
	p.parts("coupler",9.157,-.139,1)

static func _pass(p:Deck)->void:
	p.mark_sign("东维护台",10,-7,S,"AUX")
	p.mark_sign("接驳厅",8,-9,W,"POOL")
	p.mark_sign("双轴校准",12,-15,N,"D–04   /   INDEX")
	p.thing("shutter",9.574,-15.209)
	p.thing("shutter",15.237,-11.477,-90.)
	p.winch(10.278,-12.216,93.,"sync",127.,1.687,4.023,.846)
	p.winch(13.672,-9.514,-86.,"sync",-136.,1.713,4.021,.807)
	p.hoist(10.461,-12.41,90.,10.41,4.621,"sync",-2.412)
	p.hoist(13.642,-9.214,90.,10.411,5.143,"sync",-2.691)
	p.pillars([[8.856,-13.738],[8.853,-10.747],[11.644,-10.75],[11.626,-13.739],[14.964,-10.744],[14.962,-7.992]],11.368,.718)
	p.fret(7.93,-13.743,E,8,10.783,.834)
	p.fret(7.929,-10.746,E,8,10.782,.834)
	p.fret(7.935,-7.99,E,8,10.779,.834)
	p.cabling(8.034,-13.556,E,8,9.486)
	p.cabling(8.028,-10.717,E,8,9.493)
	for x in [9.093,13.438]:
		p.hang(Vector3(x,10.712,-13.688),Vector3(x,10.714,-10.742),1.936,.059)
		p.hang(Vector3(x,10.71,-10.742),Vector3(x,10.713,-8.006),2.593,.047)
	p.conduit(8.022,-9.397,S,3,false,.273)
	p.conduit(11.942,-14.749,E,4,true,.21)
	p.conduit(11.983,-15.081,E,4,false,.396)
	p.series(14.844,-14.017,E,4,"comms_rack",.291)
	p.service(13.348,-12.788,-9.,"卷筒平衡",1)
	p.thing("cable_bin",10.387,-8.396,-4.)
	p.thing("cable_bin",9.472,-8.343,-3.)
	p.things([["barrel",10.912,-8.319],["powerdrum",11.261,-8.191,51.],["pressure",11.717,-7.993,17.],
		["transit",12.123,-7.321,4.],["transit",12.143,-7.338,16.,.889],["transit",12.51,-7.338,2.],
		["pressure",13.008,-7.306,33.],["cart",9.036,-9.771,-46.],["barrel",10.587,-9.423],
		["powerdrum",10.987,-9.467,61.],["powerdrum",11.293,-9.404,13.],
		["transit",8.111,-12.636,8.],["transit",8.168,-12.629,-8.,.881],["pressure",8.337,-13.151,13.],
		["cart",8.243,-13.551,28.],["cable_bin",8.983,-14.671],["powerdrum",9.684,-14.486,19.],
		["powerdrum",10.108,-14.572,-44.],["roadblock",10.972,-14.019,11.],
		["cable_bin",13.586,-13.792,3.],["cart",14.13,-13.779,-7.],["barrel",14.376,-13.177],
		["cablereel",13.214,-12.792,13.,1.049],["cart",14.637,-11.772,-28.],["powerdrum",14.242,-11.671,-13.]])
	p.light_strip(9.188,-13.834,3,Vector2(2.117,.0),"work",4.24,1.86,7.239)
	p.light_strip(9.182,-11.318,3,Vector2(2.249,.0),"sodium",4.269,1.736,7.514)
	p.light_strip(9.126,-8.696,4,Vector2(1.819,.0),"work",4.149,1.681,7.24)
	p.fixture(12.519,-12.013,"clean",1.865,2.641,5.038)
	p.emit_steam(14.422,-14.623,1.371,Vector3(-4.16,4.075,-.247),1.218,.129)
	p.kit_box("sync_kit",8.178,-11.347,E,1)
	p.parts("rag",10.641,-8.814,2)

static func _lab(p:Deck)->void:
	# All six blankets are wrapped before transfer.
	p.mark_sign("月池",-11,-15,N,"B–6   /   LIFT")
	p.mark_sign("接驳厅",-8,-8,E,"POOL   STAIRS")
	p.mark_sign("接驳厅",-8,-13,E,"PUMP   DECK")
	p.mark_sign("西维护台",-11,-7,S,"WEST")
	p.mark_sign("无菌物资",-15,-12,W,"WARMTH",3.368,2.414)
	p.display_panel(-13,-15,N,"护理指引",1)
	p.display_panel(-14,-15,N,"加压计划",1)
	p.desk(-13.752,-14.18,-4.,"转运 / 乘员",1)
	p.desk(-13.021,-14.219,1.,"浸泡时间",2,false)
	p.desk(-9.443,-9.214,-90.,"补齐   /   6",1)
	p.desk(-9.46,-8.453,-90.,"通讯",0,false)
	p.bank(-14.797,-7.085,S,8,"locker",.296,2)
	p.bank(-11.422,-14.985,N,4,"locker",.305,0)
	p.ward_row(-14.472,-10.836,W,4,0,true,.892)
	p.ward_row(-12.812,-10.836,E,4,1,true,.893)
	p.series(-14.983,-13.373,W,4,"sample_fridge",.49)
	p.series(-12.477,-11.944,S,4,"reception",.794)
	p.series(-10.702,-10.376,W,4,"terminal_row",.663)
	p.series(-10.423,-10.396,E,4,"terminal_row",.662)
	p.air(-14.943,-10.661,90.)
	p.air(-14.943,-9.561,90.)
	p.air(-14.949,-8.465,90.)
	p.thing("stretcher",-14.095,-13.318,-91.)
	p.thing("stretcher",-9.011,-12.618,79.)
	p.thing("stretcher",-9.494,-12.614,82.)
	p.seats(-8.336,-11.578,E,3)
	p.things([["cart",-11.68,-9.428,13.],["cart",-12.047,-10.558,69.],["medkit",-12.481,-11.944,2.,1.137],
		["openbag",-12.046,-11.941,-8.,1.138],["tray",-11.631,-11.96,7.,1.137],
		["radio",-11.388,-11.897,-24.,1.132],["chart",-10.888,-11.979,8.,1.136],
		["rations",-10.109,-11.947,17.,1.138],["rations",-9.938,-11.951,-2.,1.135],
		["screen",-10.427,-12.78,-93.],["screen",-12.823,-12.957,-79.],
		["seat",-13.069,-13.775,-173.],["duffel",-10.449,-8.321,-26.,.455],
		["openbag",-10.716,-9.763,63.,.448],["oxygen",-9.775,-9.074,37.],["cart",-9.841,-9.871,47.],
		["terminal_row",-8.146,-14.917,3.],["transit",-8.89,-15.012,-4.],["medkit",-8.851,-14.994,24.,.889],
		["chart",-9.516,-8.366,19.,.813],["stool",-9.398,-8.016,7.],["cart",-11.416,-13.147,9.],
		["cart",-14.951,-14.339,31.],["rations",-14.769,-14.013,7.],["rations",-14.732,-14.016,-12.,.51]])
	for i in 6:
		var a:=4.*float((i*17)%5-2)
		p.thing("duffel",-14.471+i*.215,-11.671,a)
		p.thing("webbing",-14.471+i*.215,-11.64,a,.313)
	p.things([["table",-11.687,-8.174,-83.],["tea",-11.665,-8.241,-24.,.782],
		["seat",-11.348,-8.241,-102.],["duffel",-11.318,-8.216,93.,.489],["swingnote",-11.679,-8.09,126.,.78]])
	for z in [-13.325,-10.733,-8.617]:
		p.cabling(-14.994,z,E,8,5.69)
		p.light_strip(-14.219,z,4,Vector2(1.744,.0),"work" if z==-13.325 else "clean",3.451,1.421,6.593)
	p.fret(-12.169,-14.977,S,9,6.063,.639)
	p.fret(-9.106,-14.994,S,9,6.067,.642)
	p.fixture(-14.165,-12.419,"warm",1.267,2.983,4.958)
	p.fixture(-11.837,-8.32,"warm",.984,2.372,4.311)
	p.kit_box("warmth",-8.817,-10.991,W,2)

static func _north(p:Deck)->void:
	# Chill water for the main lift is displaced by seating its proof collar.
	p.mark_sign("冲压井",-1,-7,S,"F–17")
	p.mark_sign("绞盘",7,-11,E,"WINCHES")
	p.mark_sign("备勤室",-7,-13,W,"DIVE   TEAM")
	p.mark_sign("备勤室",-7,-10,W,"DIVE   TEAM")
	p.mark_sign("回流",-5,-15,N,"WH–04   /   MAIN")
	p.proof_pool(-1,-12,3,-9,1.376,"recovered",.972,-10.57,11.774,"test",7.494,1.514,6.582)
	p.davit(-2.258,-11.846,90.,"test",64.,1.381,-1.213)
	p.davit(3.991,-9.562,-90.,"test",-41.,2.115,-1.711)
	p.pillars([[-2.744,-13.458],[4.622,-13.458],[-2.746,-7.714],[4.628,-7.714]],12.237,1.071)
	p.cabling(-2.747,-14.997,S,9,9.446)
	p.cabling(4.625,-14.993,S,9,9.475)
	for z in [-13.458,-10.756,-7.716]:
		p.fret(-7.,z,E,15,11.763,.946)
		p.cabling(-7.,z,E,15,10.754)
		p.hang(Vector3(-2.745,11.799,z),Vector3(.417,11.796,z),1.713,.067)
		p.hang(Vector3(1.649,11.799,z),Vector3(4.616,11.796,z),1.469,.049)
	p.fret(-2.741,-14.998,S,9,11.492,.754)
	p.fret(4.627,-14.999,S,9,11.484,.754)
	p.thing("shutter",5.797,-15.297,.0)
	p.thing("shutter",-5.533,-6.723,180.)
	p.thing("mill_bed",-4.929,-11.206,89.)
	p.thing("brine_pump",-4.912,-13.349,.0)
	p.thing("brine_pump",-6.334,-11.979,-3.)
	p.thing("pump_skid",-5.172,-8.732,-1.)
	p.thing("pump_skid",-3.91,-8.747,0.)
	p.thing("gen_block",5.842,-8.228,91.)
	p.thing("gen_block",5.839,-9.212,91.)
	p.conduit(-2.684,-14.989,E,7,true,.236)
	p.conduit(-2.645,-14.636,E,7,false,.454)
	p.service(-3.483,-10.113,95.,"排水量   /   主泵",1)
	p.service(4.794,-11.733,-81.,"对接座   /   B6",1)
	p.service(4.799,-12.286,-87.,"吊重   /   Ⅰ",2)
	p.thing("sled",5.856,-13.423,-29.)
	p.thing("wagon",1.216,-13.664,.0)
	p.things([["cart",4.127,-13.717,-29.],["transit",3.489,-13.783,9.],["pressure",3.168,-13.849,12.],
		["transit",-.753,-13.808,4.],["powerdrum",-.931,-13.383,31.],["powerdrum",-1.226,-13.549,-17.],
		["cable_bin",6.632,-11.777,7.],["barrel",7.223,-12.137],["cart",7.046,-12.45,13.],
		["pressure",5.539,-12.513,24.],["cart",6.009,-11.436,-56.],["cart",5.438,-7.467,41.],
		["powerdrum",5.797,-7.129,-18.],["powerdrum",6.184,-7.042,26.],
		["cable_bin",3.368,-7.147,4.],["transit",2.42,-7.282,3.],["transit",2.429,-7.283,-8.,.892],
		["roadblock",-1.438,-7.618,-16.],["pressure",-2.156,-7.221,12.],["barrel",-3.832,-7.632],
		["cart",-4.492,-7.687,-21.],["transit",-5.967,-7.761,6.],["powerdrum",-6.364,-7.656,23.],
		["barrel",-6.383,-9.643],["pressure",-6.436,-10.087,46.],["cart",-5.783,-9.758,14.],
		["powerdrum",-4.613,-12.093,-37.],["powerdrum",-4.284,-12.199,28.],
		["barrel",-5.136,-14.649],["barrel",-5.48,-14.597],["cable_bin",-6.046,-15.083,-3.]])
	p.light_strip(-6.287,-13.94,6,Vector2(2.446,.0),"sodium",4.456,2.082,8.718)
	p.light_strip(-6.463,-9.618,2,Vector2(2.173,.0),"blue",4.633,2.469,8.817)
	p.light_strip(4.566,-9.609,2,Vector2(1.924,.0),"work",4.638,2.329,8.727)
	p.light_strip(-5.879,-7.678,5,Vector2(2.452,.0),"work",4.142,1.776,7.963)
	p.fixture(.486,-11.724,"work",34.46,9.177,17.13,{"cone":41.23,"aim":Vector3(.13,-1.,.48),"falloff":1.46})
	p.fixture(.746,-9.467,"clean",23.18,8.434,15.117,{"cone":47.5,"aim":Vector3(.0,-.7,-.78),"falloff":1.48})
	p.emit_steam(-4.887,-13.527,4.172,Vector3(3.518,3.976,-1.647),1.248,.149)
	p.emit_steam(-5.23,-8.712,3.043,Vector3(-2.522,3.387,-2.313),1.213,.119)
	p.emit_steam(5.865,-9.327,2.897,Vector3(1.476,4.374,-2.226),1.353,.122)
	p.parts("buckle",6.607,-13.011,2)

static func _diary(p:Deck)->void:
	p.thing("writing",2.903,12.127,-90.)
	p.readout("ticket",2.899,12.099,.776,"无人认领","派工室   /   最后一次班前会","请每个人把自己的名牌取下来带走。柜子也要拆，所有没有名字的东西一律交给回收台。\n\n门后面还有一台给狗缝衣服用的小缝纫机。它一直在这儿，有谁知道是谁的吗？",W)
	p.thing("writing",-12.367,7.999,0.)
	p.readout("red_thread",-12.386,8.027,.777,"棉线","实习周记   /   费恩","发下来的手套有点大，姐姐说先用红线把里边收一下。我缝完发现食指伸不进去，拆了才想起我原来把手套套反了。\n\n她一只手举着手电，也不吭声。等我缝第二遍，才听到她笑。",S)
	p.thing("writing",5.854,9.868,180.)
	p.readout("three_marks",5.864,9.877,.776,"三处压痕","事故摘录   /   观摩厅","第一处在西南，第二处在东南。第三处在北面。冲头每撞上一个触头，就会切掉一组电容，三组都断开以后主臂才会垂下来。\n\n警报变红才跑。要是跑早了，它会跟着你的脚步移动。\n\n把回收台吵醒的那只扳手，至今还被压在机座下面。",N)
	p.thing("writing",7.817,4.572,90.)
	p.readout("locator",7.813,4.555,.775,"助听器","回收班   /   测试员的工作簿","小东西的蜂鸣声在棚里能来回弹好几次。放在圆盘上，趁它响，走到五米外。冲头一旦锁住它，就听不到你的脚步了。\n\n我们试过用旧闹钟代替。效果挺好。闹钟拿不回来了。",E)
	p.thing("writing",-9.872,-14.779,0.)
	p.readout("service_cross",-9.888,-14.78,.779,"六份","深潜备勤室   /   夜班交接","我找了六条洗过的毯子。小储物柜里有第七条，已经用了很多年，角上缝着一颗星星，是留给救援员的。\n\n他上次来之前，从水里拖上去两个人。有人给他递了杯热茶，茶一直端在手里，半个多钟头也没喝。",S)

static func _workers(p:Deck)->void:
	p.unit("spider",-12.437,10.613,S,"pods","jig")
	p.unit("wisp",-11.453,13.764,W,"pods","jig",[[ -12.321,12.359],[-14.73,10.426]])
	p.unit("loader",-10.728,5.762,S,"torch","nose")
	p.unit("cutter",-12.152,1.721,E,"torch","nose")
	p.unit("cutter",-7.61,6.024,W,"torch","hitch")
	p.unit("spider",-13.878,4.542,S,"torch","hitch")
	p.unit("bulwark",12.424,7.112,S,"escorts","offload")
	p.unit("spider",8.987,8.361,E,"escorts","offload")
	p.unit("wisp",10.731,4.998,E,"escorts","offload")
	p.unit("loader",14.55,6.923,N,"escorts","tools")
	p.unit("boss",-.072,-4.123,S,"handler","breaker_box",[],{"title":"A–91    /    深底回收台"})
	p.unit("sentry",12.284,-2.131,W,"ci","stall")
	p.unit("spider",13.913,.839,W,"ci","stall")
	p.unit("condor",11.438,-8.972,S,"ci_n","drain")
	p.unit("cutter",14.191,-13.883,W,"ci_n","drain")
