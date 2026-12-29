extends RefCounted
## North station. The two heat banks are off the shared feed. Each rotating store becomes a pocket of warm air.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func thermal() -> Deck:
	var p:=Deck.new("thermal","暖井入口","临界深度")
	p.index=22
	p.climate="shelf"
	p.preset="amber"
	p.weather_scale=1.116
	p.encounters.sea_level=-2.137
	p.bay("pier","北作业区浮台","deck",-14,3,-10,11,{"floor":"floor_drain"})
	p.bay("bow","排海护堤","deck",-14,-13,-10,2,{"floor":"floor_grate"})
	p.bay("hood","安全岛","control",-9,5,-5,11,{"height":5.764,"floor":"floor_ops","wall":"wall_hab","tint":"warm"})
	p.bay("batch","清洗间","lab",-9,-2,-5,4,{"height":6.417,"wall":"wall_lab","floor":"floor_drain","wet":true,"relight":"coil_a","standby":.467})
	p.bay("red","西蓄热厅","warehouse",-4,1,5,11,{"height":11.397,"floor":"floor_grate","wall":"wall_pipe","tint":"cyan","relight":"coil_a","standby":.274})
	p.bay("blue","东蓄热厅","warehouse",6,1,14,11,{"height":11.397,"floor":"floor_grate","wall":"wall_rib","tint":"cold","relight":"coil_b","standby":.367})
	p.bay("inlet","清灰水道","pump",-4,-2,14,0,{"height":7.668,"floor":"floor_drain","tint":"work","relight":"turn","standby":.268})
	p.bay("pool","余热沉淀池","pump",-9,-13,-2,-3,{"height":11.72,"floor":"floor_grate","tint":"sodium","relight":"feed","standby":.277})
	p.bay("mix","配气井","engine",-1,-13,9,-3,{"height":14.644,"floor":"floor_mesh","wall":"wall_rib","tint":"warm","relight":"steam","standby":.26})
	p.bay("tube","灰渣输送管","pump",10,-13,14,-3,{"height":8.527,"floor":"floor_grate","relight":"mix","standby":.331})
	p.downhill("steps","传动轴楼梯",13,-14,N)
	p.bay("gallery","监视廊","warehouse",-1,-18,14,-16,{"height":8.6,"y":4.,"floor":"floor_mesh","tint":"cyan","relight":"mix","standby":.283})
	p.extend_bay("gallery",-1,-15,9,-14)
	p.bay("master","暖井调度室","office",-8,-18,-2,-14,{"height":6.713,"y":4.,"wall":"wall_lab","floor":"floor_ops","tint":"warm"})
	p.tank(-7,-10,-5,-6,1.82)
	p.tank(2,-10,5,-7,2.11)
	p.link(-14,3,N,5)
	p.link(-1,-14,S,11,"gallery")
	p.link(-8,-14,S,7,"gallery")
	p.passage("lobby",-10,9,E)
	p.passage("east",-5,7,E,"coat")
	p.passage("wash",-8,5,N,"coat")
	p.passage("defrost",-9,0,W,"turn")
	p.passage("hose",-5,2,E,"coat")
	p.passage("run",5,9,E,"coat")
	p.passage("fly",5,3,E,"coat")
	p.passage("tube_a",-2,1,N,"turn")
	p.passage("tube_b",9,1,N,"turn")
	p.passage("tube_c",14,1,N,"turn")
	p.passage("chem",-4,-1,W,"turn")
	p.passage("chute",12,-2,N,"mix")
	p.passage("bay_b",10,-6,W,"mix")
	p.passage("bay_a",10,-12,W,"steam")
	p.passage("cistern",-8,-2,N,"turn")
	p.passage("spout",-9,-5,W,"turn")
	p.passage("link_a",-2,-11,E,"feed")
	p.passage("link_b",-2,-4,E,"feed")
	p.passage("port",4,-2,N,"feed")
	p.passage("booth",-1,-17,W,"mix")
	p.view(-9,6,W,3,"wall_bridge")
	p.view(-9,10,W,2,"wall_glazed")
	p.view(-9,2,W,3,"wall_medic")
	p.view(-8,11,S,2,"wall_bridge")
	p.view(-3,11,S,6,"wall_bridge")
	p.view(6,11,S,6,"wall_window")
	p.view(5,5,E,3,"wall_hvac")
	p.view(14,3,E,4,"wall_hvac")
	p.view(14,-12,E,5,"wall_buckle")
	p.view(-9,-11,W,4,"wall_glazed")
	p.view(-1,-18,N,8,"wall_bridge")
	p.view(-6,-18,N,4,"wall_bridge")
	p.view(14,-18,E,2,"wall_bridge")
	p.view(-8,-17,W,3,"wall_glazed")
	p.view(-1,-9,W,3,"wall_pano")
	p.start(-13.636,8.433,E)
	p.winter(["red","blue","pier","bow","inlet"],25.3,"feed",true)
	p.heater(-11.276,9.057,W,5.88)
	p.heater(-13.118,4.411,N,6.129)
	p.heater(-11.448,-2.397,N,6.244)
	p.heater(-11.111,-9.512,S,5.925)
	p.heater(5.967,6.352,S,6.141,true)
	p.setpieces.append({"type":"boat","key":"rescue_boat","id":"tender","p":Vector3(-62.367,-2.137,33.817),"yaw":PI})
	p.setpieces.append({"type":"boat","key":"rescue_buoy","p":Vector3(-76.164,-2.137,45.912),"yaw":1.738,"id":"anchor"})
	p.setpieces.append({"type":"boat","key":"work_rib","p":Vector3(-61.788,-2.137,-15.973),"yaw":-.274,"id":"sled"})
	p.setpieces.append({"type":"field","p":Vector3(-78.342,-2.137,-11.792),"count":39,"length":25.,"width":17.})
	p.supply("boot",-12.438,8.017,W,"卸下红隼号的保温箱","有人在这里做过临时接线。把船上捞起的保温箱搬到岸上，取出备用密封件。",[44,10,5,2,1,2])
	p.mandate("coat","key","取出防冻工作证",-5,10,E,"进入暖井安全岛","先到浮台东面的安全岛，取下挂在防护柜旁的工作证，有人用它临时进过暖井。",{"plate":"热工   /   夜班","reward":"防冻工作证   /   11 月 04 日 02:06"})
	p.survey("intake","检查失温报警","进安全岛北面的清洗间。比较洗涤池旁的温度探头，找出海水倒灌的位置。",4.97,[
		[-7.877,2.97,1.566,"阀前温度","4.8 °C   /   正向",.312],
		[-5.471,1.427,1.566,"密封水","0.7 °C   /   结霜",.11],
		[-7.599,-1.086,1.566,"出口回流","−1.6 °C   /   倒流",.013]])
	p.mandate("prime","switch","送入密封水",-5,-2,N,"截断灌进来的海水","在清洗间北墙上扳动水封开关，先把机架解冻。",{"plate":"水封","reward":"止回阀动作   /   蓄热厅开放"})
	p.on_wall("coil_a","valve","启动西侧热轮",3,11,S,{"plate":"西   /   H-16","reward":"西侧热轮启动   /   靠近暖风口能升温","duration":1.682})
	p.on_wall("coil_b","valve","启动东侧热轮",14,2,E,{"plate":"东   /   H-16","reward":"东侧热轮启动   /   东厅恢复供暖","duration":1.682})
	p.group_task("turn","启动两组蓄热轮","从清洗间向东走进两座机房，分别打开回流阀。两个机房都在失温，靠近转起来的轮芯可以取暖。",["coil_a","coil_b"],{"award":1})
	p.mandate("drain","panel","转接疏水阀",13,-2,N,"把积水送回沉淀池","进东厅北边的清灰水道，把机架里排出来的水送到西侧沉淀池。避开泄压的蒸汽。",p.mechanism("hydro",4,73247,{"plate":"疏水器","reward":"集水槽排空   /   泵房仍在结冰"}))
	p.ping_at("pulse",-11.327,-8.9,1.32,"找出多余的回水","沿水道往西，回到户外。在排海护堤上听北侧那根贴着海面的钢管。",6.617)
	p.mandate("feed","valve","把回水改送加热回路",-14,-12,W,"收回流进海里的热水","护堤尽头还有一只旁通手轮。转动它，直到两边的压力表平衡。",p.mechanism("pressure",3,762129,{"plate":"冷凝水回收","reward":"回水转送   /   加热回路升温"}),{"after":"station_diagnostics_6"})
	p.supply("box",-8.762,-7.873,E,"从沉淀池边取高温垫圈","回到排海管南面的门内。在沉淀池西边的黄箱里找高温密封垫。",[53,12,6,1,1,2])
	p.mandate("steam","switch","接通配气井",-3,-13,N,"打开配气井的闸门","沿着池边的走道往北，找到监视廊下面的主蒸汽开关。",{"reward":"井口阀门开启   /   回收联锁启动"})
	p.task("brake","拦住拆卸阀门的回收机","守住配气井，清除靠近压力阀的三台回收机。",{"kind":"defeat","group":"hot"})
	p.mandate("mix","panel","调平混合器",8,-13,N,"让热量抵达潜水钟","在配气井东北角恢复混合器。回流和供气两条管路都不能超压。",p.mechanism("pressure",4,93387,{"reward":"下行热水   /   24.3 °C · 26 升每分"}))
	p.mandate("drive","switch","分离输送链",14,-4,E,"停下灰渣输送车","进入东边的输送管。看准车尾经过的时间，顺着轨道向南跑，拉下靠墙的分离开关。",{"plate":"检修制动","reward":"脱开驱动链   /   巡视通道可通行"})
	p.mandate("trace","archive","读取热负荷曲线",5,-18,N,"上楼查清加热器的用电记录","沿输送管往北尽头上楼。监视廊的记录仪能看到供热系统最后一次关闭的时间。",{"plate":"供热记录","reward":"04:17 手动切断   /   来自工程档案室"})
	p.mandate("remote","key","取走远程钥匙",-8,-18,N,"取得维护站的远程钥匙","去西头的调度室，取下暖井的远程启闭钥匙。只有它能接管上方的关闭程序。",{"reward":"维护站钥匙   /   上升管廊"})
	p.mandate("riser","elevator","上行至管廊",-2,-15,E,"去上方的管廊","从调度室东墙进升降机。带上钥匙，在自动机把供热关掉前截住它们。")
	_breakwater(p)
	_prep(p)
	_hall(p)
	_frost(p)
	_flow(p)
	_basin(p)
	_spine(p)
	_walkway(p)
	_booth(p)
	_letters(p)
	_salvage(p)
	return p.finish()
static func _breakwater(p:Deck)->void:
	p.plinth(-14.,-12.,W,"冷凝水回收","DRAIN  01",2.69)
	p.monitor_post(-11.327,-8.9,W,"B")
	p.mark_sign("安全岛",-10,10,E,"SAFE    HOUSE",3.147,2.631)
	p.mark_sign("清洗间",-10,-1,E,"WASH    BAY",3.111,2.597)
	p.mark_sign("沉淀池",-10,-4,E,"BASIN",3.166,2.682)
	p.mark_sign("排海口",-10,-8,E,"OUTFALL   01",3.149,2.479)
	p.mark_sign("换热站",-10,6,E,"H-16  PLANT",3.23,2.876)
	p.horizon("ore_works",-28.079,-24.622,.892,-81.)
	p.horizon("yard_crane",27.148,23.651,2.7,129.)
	p.horizon("tower_relay",24.125,-15.661,1.113,104.)
	p.horizon("station_hab",-3.38,31.271,2.18,-176.)
	p.setpieces.append({"type":"high","p":p.point_at(-11.02,11.13),"yaw":.347,"light":true})
	p.setpieces.append({"type":"high","p":p.point_at(-13.94,-5.892),"yaw":-.846,"light":true})
	p.setpieces.append({"type":"high","p":p.point_at(-10.298,-12.737),"yaw":1.454,"light":true})
	p.turbine(-28.39,19.43,3.,1.043)
	p.turbine(-43.77,21.69,6.,1.121)
	p.antenna("pilot",-6.45,6.978,84.,"coat",67.,"turn",115.,false,.607,5.812)
	p.things([["mooring_bitts",-14.184,10.335,-90.],["mooring_bitts",-14.184,6.236,-90.],["mooring_bitts",-14.184,-3.236,-90.],
		["mooring_bitts",-14.184,-10.538,-90.],["hose_hub",-14.041,7.232,78.],["barrel",-13.773,6.702,13.],["pressure",-13.926,6.967,12.],
		["transit",-12.324,7.524,33.],["transit",-12.117,7.765,13.],["rations",-12.321,7.532,-2.,.889],["cable_bin",-13.781,10.873,4.],
		["transit",-13.318,11.152,3.],["cart",-12.934,10.764,81.],["weather_rack",-12.079,10.811,12.],["barrel",-12.021,10.131],
		["barrel",-11.787,10.189],["powerdrum",-11.127,10.113,42.],["freight",-10.132,10.897,-8.],
		["transit",-9.965,8.059,3.],["flatwheel",-9.912,7.782,4.],["transit",-10.062,6.344,3.],["weather_rack",-11.283,6.828,8.],
		["transit",-11.831,6.465,11.],["barrel",-11.536,6.47],["pressure",-11.749,6.93,14.],
		["iso_red",-11.634,4.222,-3.],["cart",-10.092,4.573,-23.],["powerdrum",-10.449,4.169,2.],
		["hose_hub",-10.141,3.171,-90.],["weather_rack",-11.525,2.315,51.],["barrel",-12.054,2.522,7.],["pressure",-12.345,2.543],
		["pressure",-12.004,2.182],["powerdrum",-13.964,1.283,1.],["powerdrum",-13.981,.762,7.],
		["transit",-13.853,.314,7.],["powerdrum",-12.891,-1.32,94.],["transit",-12.372,-1.467,-6.],["freight",-13.24,-2.002,-6.],
		["iso_blue",-10.303,-3.488,91.],["cart",-10.534,-4.298,21.],["barrel",-11.433,-3.23,3.],
		["pressure",-11.683,-3.334],["barrel",-10.884,-4.222,3.],["barrel",-10.694,-4.305,16.],
		["brine_pump",-10.458,-7.383,269.],["hose_hub",-10.728,-6.56,-90.],["transit",-10.24,-6.202,9.],
		["freight",-12.737,-7.282,2.],["cable_bin",-12.661,-7.882,13.],["pressure",-13.084,-7.681],
		["cart",-12.713,-6.722,81.],["pipe_burst",-12.248,-9.409,3.],
		["pressure",-12.943,-9.283],["pressure",-12.817,-9.426],["barrel",-13.441,-9.263],
		["transit",-10.266,-12.096,1.],["transit",-10.326,-12.429,6.],["transit",-10.269,-12.077,14.,.886],
		["powerdrum",-11.127,-12.123,41.],["cart",-11.449,-12.561,-16.],["barrel",-12.282,-12.617,1.],["hose_hub",-13.128,-13.171,14.]])
	p.parts("thermometer",-12.101,7.759,1,.889)
	p.kit_box("vest",-13.527,5.669,E,0)
	p.parts("boots",-10.076,6.333,1,.907)
	p.kit_box("moored",-13.814,-2.41,E,1)
	p.kit_box("hot",-10.033,-9.733,S,1)
	p.parts("spire",-10.238,-6.182,1,.89)
	p.overwash("bow_surge",-14,-6.82,W,11.913,6.112,12.7,.31,"feed")
	p.overwash("lee_surge",-14,2.41,W,10.84,6.127,11.617,.77,"feed")
	p.steam("condensate",-10,-11,E,10.969,"feed",.355,"turn")
	p.conduit(-10.073,-12.916,S,5,false,2.084)
	p.conduit(-10.381,-12.919,S,6,true,1.886)
	p.conduit(-12.042,-10.344,E,3,false,.516)
	p.conduit(-12.083,-10.78,E,3,true,.684)
	p.conduit(-10.137,-8.374,S,3,false,1.442)
	p.conduit(-13.803,-8.304,S,3,true,.111)
	p.pole(-13.427,10.837,3.27,"warm")
	p.pole(-11.27,7.53,3.191,"work")
	p.pole(-10.336,9.678,3.026,"warm")
	p.pole(-11.239,2.174,3.149,"cold")
	p.pole(-11.111,-1.317,3.147,"warm")
	p.pole(-13.823,-3.082,3.318,"sodium")
	p.pole(-10.377,-6.153,3.013,"clean")
	p.pole(-10.683,-8.684,3.176,"warm")
	p.pole(-13.709,-12.87,3.149,"warm")
	p.pole(-10.651,-12.577,3.01,"work")
	p.emit_steam(-12.348,-9.285,2.887,Vector3(-2.471,2.641,.618),.837,.191)
	p.emit_steam(-10.163,-6.821,7.976,Vector3(-3.112,3.237,.652),1.13,.121)
	p.emit_steam(-10.231,2.236,6.884,Vector3(-3.861,2.334,.842),1.113,.107)
	p.emit_steam(-4.497,-10.188,12.81,Vector3(-4.064,5.173,.683),1.654,.137)
static func _prep(p:Deck)->void:
	p.monitor_post(-7.877,2.97,E,"A")
	p.monitor_post(-5.471,1.427,W,"B")
	p.monitor_post(-7.599,-1.086,S,"C")
	p.mark_sign("清洗间",-9,5,N,"WASH",3.03,2.54)
	p.mark_sign("排海护堤",-9,1,W,"SEAWALL",3.145,2.65)
	p.mark_sign("蓄热厅",-5,8,E,"H-16   WEST",3.12,2.611)
	p.mark_sign("蓄热厅",-5,3,E,"H-16   WEST",3.13,2.56)
	p.mark_sign("清灰水道",-5,0,E,"RINSE",3.006,2.67)
	p.mark_sign("防冻装备",-5,11,E,"COLD   STORE",2.969,2.62)
	p.mark_sign("水封开关",-6,-2,N,"FREEZE   SEAL",3.126,2.622)
	p.desk(-8.447,6.819,92.,"访客记录",1)
	p.desk(-8.459,7.728,89.,"值班表",0,false)
	p.things([["comms_rack",-9.164,7.813,90.],["comms_rack",-9.164,7.581,90.],["comms_rack",-9.133,6.947,90.],
		["coffee",-8.42,7.821,98.,.774],["mug",-8.384,7.51,74.,.774],["stool",-8.069,7.564,53.],
		["writing",-6.392,6.214,180.],["writing",-6.397,6.731,0.],["cart",-6.964,6.247,3.],
		["seat",-6.536,7.014,-145.],["seat",-6.316,5.913,17.],["openbag",-6.338,6.248,193.,.772],["hardhat",-6.231,6.698,9.,.779],
		["webbing",-6.562,6.277,71.,.784],["thermos",-6.491,6.713,1.,.782],["mug",-6.378,6.638,5.,.774],
		["oxygen",-6.648,6.44,11.],["duffel",-6.278,6.421,4.],
		["bootrack",-5.101,9.381,-90.],["duffel",-5.238,9.61,77.],["transit",-5.091,8.803,6.],["stool",-5.411,9.32,14.],
		["writing",-7.634,10.67,180.],["thermos",-7.724,10.598,17.,.779],["mug",-7.646,10.665,71.,.776],["seat",-7.511,10.356,-17.],
		["cable_bin",-8.921,10.145,91.],["barrel",-8.876,10.66,3.],["barrel",-9.142,10.461],["powerdrum",-9.062,10.989,21.]])
	p.series(-7.049,4.778,N,2)
	p.bank(-9.012,4.82,N,3)
	p.bank(-6.972,11.183,S,6)
	p.hooks(-4.643,9.518,E,2)
	p.hooks(-4.646,9.129,E,3)
	p.hooks(-4.647,10.554,E,1)
	p.seats(-7.62,11.176,S,2)
	p.seats(-5.051,5.616,E,2)
	p.plot(-7.821,8.851,13.,"余热监控",1)
	p.fixture(-5.229,10.158,"warm",1.917,3.36,5.742)
	p.fixture(-6.424,6.472,"warm",2.6,3.124,6.477,{"shadow":true})
	p.light_strip(-8.752,8.743,3,Vector2(1.631,.0),"work",4.413,1.771,7.328)
	p.workshop("repair",-7.814,6.319,W,2)
	p.parts("thermal_pack",-5.069,8.787,1,.889)
	p.kit_box("lounge",-8.853,5.686,E,0)
	p.shower(-8.948,2.937,90.)
	p.shower(-8.943,2.17,90.)
	p.shower(-8.947,1.403,90.)
	p.things([["rinse_table",-8.139,2.233,84.],["duffel",-8.616,3.714,136.],["bootrack",-8.811,3.891,90.],
		["rinse_table",-6.549,3.796,181.],["rinse_table",-5.664,3.815,181.],["cart",-5.221,3.721,71.],
		["screen",-7.028,2.338,91.],["ivstand",-6.916,2.117,16.],["oxygen",-6.619,2.411],["oxygen",-6.617,2.231],["transit",-6.708,2.618,-18.],
		["cart",-5.314,.244,73.],["barrel",-5.48,.627],["barrel",-5.221,.657],["pressure",-5.332,.879],
		["hose_hub",-5.248,1.067,-90.],["transit",-6.382,-1.443,4.],["powerdrum",-6.711,-1.682,13.],
		["pump_skid",-6.982,.113,-90.,0.,1.,{"wake":"prime","rpm":63.}],
		["pipe_burst",-8.871,-1.028,80.],["barrel",-7.264,-1.751],["hose_hub",-7.198,-2.152,7.],["transit",-8.858,-1.985,41.]])
	p.hooks(-6.431,4.357,S,1)
	p.hooks(-5.92,4.352,S,2)
	p.hooks(-9.369,3.836,W,3)
	p.cabling(-9.,4.153,E,5,5.37)
	p.cabling(-8.694,-2.,S,7,5.56)
	p.cabling(-5.374,-2.,S,7,5.138)
	p.conduit(-9.,-2.17,E,4,true,2.413)
	p.conduit(-9.198,-2.,S,6,false,2.432)
	p.fret(-9.,.812,E,5,4.91,.472)
	p.fret(-9.,3.984,E,5,4.861,.484)
	p.light_strip(-8.155,3.993,4,Vector2(0.,-1.816),"cold",3.95,2.146,7.143)
	p.fixture(-5.279,-1.715,"warm",2.236,3.089,6.347)
	p.fixture(-5.873,1.417,"cyan",2.046,3.024,5.652)
	p.emit_steam(-8.718,-1.174,1.942,Vector3(.745,1.879,1.34),.572,.138)
	p.parts("cleaner",-6.693,2.619,1,.887)
	p.parts("pump",-6.36,-1.419,2,.894)
	p.kit_box("gloves",-7.01,3.874,S,0)
static func _hall(p:Deck)->void:
	p.exchanger("a1",-2.068,3.769,S,"coil_a",4.726)
	p.exchanger("a2",1.479,3.769,S,"coil_a",-4.317)
	p.exchanger("a3",-1.879,8.271,N,"coil_a",5.239)
	p.exchanger("a4",1.583,8.271,N,"coil_a",-4.782)
	p.exchanger("b1",7.532,3.882,S,"coil_b",4.911)
	p.exchanger("b2",11.653,3.882,S,"coil_b",-4.758)
	p.exchanger("b3",7.756,8.192,N,"coil_b",4.635)
	p.exchanger("b4",11.663,8.192,N,"coil_b",-5.474)
	var bank:=[[ -2.068,3.769,1.],[1.479,3.769,1.],[-1.879,8.271,-1.],[1.583,8.271,-1.],[7.532,3.882,1.],[11.653,3.882,1.],[7.756,8.192,-1.],[11.663,8.192,-1.]]
	for v in bank:
		var f:float=v[2]
		var x:float=v[0]
		var z:float=v[1]
		var a:=.0 if f>0. else 180.
		var depth:=((z-.5) if f>0. else (11.5-z))*4.
		p.thing("foundry/thermal_flue",x,z,a,0.,1.,{"collision":false,"stretch":Vector3(1,1,(depth+.082)/13.429)})
		p.thing("hose_hub",x+.684,z-.825*f,a+21.)
		p.thing("triangle",x+.771,z+.723*f,a+12.)
		p.thing("triangle",x-.771,z+.723*f,a-13.)
		p.thing("barrel",x-.791,z-.773*f,41.)
		p.thing("barrel",x-.577,z-.924*f,17.)
		p.emit_steam(x-.473,z-.571*f,5.279,Vector3(-.72,2.621,-1.215*f),.417,.098)
		p.conduit(x-.41,z-1.262*f,N if f>0. else S,2,true,2.943)
		p.conduit(x+.422,z-1.262*f,N if f>0. else S,2,false,2.926)
	p.fret(-4.,2.059,E,10,6.568,.724)
	p.fret(-4.,9.948,E,10,6.547,.73)
	p.fret(6.,2.064,E,9,6.59,.722)
	p.fret(6.,9.914,E,9,6.541,.746)
	for x in [-.28,3.75,9.616,13.49]:
		p.fret(x,1.,S,11,10.179,.774)
		p.pillars([[x,2.053],[x,4.419],[x,7.463],[x,9.949]],10.631,.673)
	for x in [-.93,4.33,9.095,13.74]:
		p.cabling(x,1.,S,11,9.535)
		p.thing("relay_post",x-.14,4.463,117.)
		p.thing("relay_post",x-.12,7.898,66.)
		p.fixture(x,5.937,"clean",2.946,5.482,9.938)
		p.fixture(x,1.975,"warm",2.347,5.011,8.129)
		p.fixture(x,10.183,"cyan",2.611,4.967,8.273)
	p.light_strip(-3.627,6.77,7,Vector2(2.636,0.),"warm",4.71,1.811,7.874)
	p.mark_sign("西蓄热轮",4,11,S,"HEAT    A",3.094,2.712)
	p.mark_sign("东蓄热轮",14,3,E,"HEAT    B",3.064,2.641)
	p.mark_sign("清洗间",-4,1,W,"PREHEAT",3.112,2.71)
	p.mark_sign("安全岛",-4,8,W,"BUNKER",3.086,2.719)
	p.mark_sign("东蓄热厅",5,2,E,"THERMAL   B",3.088,2.689)
	p.mark_sign("东蓄热厅",5,8,E,"THERMAL   B",3.09,2.688)
	p.mark_sign("西蓄热厅",6,4,W,"THERMAL   A",3.128,2.694)
	p.mark_sign("清灰水道",8,1,N,"RINSE",3.065,2.712)
	p.mark_sign("清灰水道",13,1,N,"RINSE",3.105,2.74)
	p.mark_sign("清灰水道",-3,1,N,"RINSE",3.107,2.684)
	p.fixture(3.019,10.985,"sodium",2.949,3.336,6.475)
	p.fixture(14.013,1.978,"warm",2.684,3.359,6.216)
	p.steam("pump_a",0,1,N,7.996,"coil_a",.58,"prime")
	p.steam("pump_b",10,11,S,9.253,"coil_b",.71,"prime")
	p.leak("red",-3.498,5.715,1.963,"coil_a",.34,"prime")
	p.leak("blue",9.465,6.228,2.444,"coil_b",.13,"prime")
	p.steam("cross_a",5,5,E,7.495,"turn",.17,"prime")
	p.steam("cross_b",6,7,W,7.145,"turn",.83,"prime")
	p.things([["ram_horizontal",4.587,1.037,3.],["powerdrum",4.043,1.27,16.],["barrel",4.29,1.477],["barrel",4.756,1.513],["cart",4.958,2.017,-6.],["transit",5.147,2.448,5.],
		["cart",-3.899,4.378,6.],["pressure",-3.816,4.581],["transit",-4.149,4.705,9.],["cable_bin",-3.943,3.791,-86.],["cart",-3.967,1.36,137.],
		["freight",.39,5.664,-24.],["transit",.666,5.384,-6.],["cable_bin",1.038,5.796,13.],["barrel",.249,6.084],["barrel",.479,6.181],["barrel",.313,6.291],
		["comms_rack",4.164,11.119,180.],["comms_rack",4.947,11.184,180.],["transit",4.561,10.934,6.],["transit",5.087,10.721,16.],["pressure",5.131,10.426],
		["freight",-3.866,11.039,4.],["powerdrum",-3.454,10.747,23.],["pressure",-3.061,11.033,2.],["barrel",-2.8,11.08,23.],["flatwheel",-2.412,10.987,1.],
		["transit",8.039,6.357,13.],["transit",8.236,6.593,3.],["pressure",8.197,6.148],["transit",8.053,6.356,7.,.89],["cart",7.797,6.481,-23.],
		["pump_skid",6.739,10.879,181.],["flatwheel",7.562,10.912,4.],["transit",7.948,11.019,8.],["cart",8.916,11.127,64.],["pressure",8.599,11.016],
		["comms_rack",14.147,3.467,-90.],["comms_rack",14.147,3.693,-90.],["hose_hub",14.217,4.209,-90.],["transit",14.007,4.767,4.],["barrel",13.956,5.216],
		["cart",14.072,7.098,82.],["barrel",14.166,7.514],["ram_horizontal",14.116,8.326,90.],["transit",13.644,8.153,7.],["powerdrum",14.017,9.184,-3.],
		["freight",11.69,5.963,14.],["powerdrum",11.098,5.814,45.],["transit",11.8,6.324,17.],["pressure",12.227,5.929],["transit",12.431,6.181,3.],
		["brine_pump",13.735,10.828,167.],["pressure",13.376,10.054],["barrel",13.619,10.129]])
	p.kit_box("radiator",-3.799,8.929,E,1)
	p.kit_box("drying",12.617,11.12,N,1)
	p.kit_box("window",5.142,1.104,W,0)
	p.parts("heater",13.983,4.802,1,.886)
	p.parts("scrape",.682,5.368,1,.916)
static func _frost(p:Deck)->void:
	p.mark_sign("分配器",7,-13,N,"COUPLER",3.172,2.329)
	p.mark_sign("余热池",-1,-10,W,"RECLAIM",3.129,2.599)
	p.mark_sign("输送管",9,-5,E,"SKIP   RAIL",3.161,2.693)
	p.mark_sign("输送管",9,-11,E,"SKIP   RAIL",3.181,2.657)
	p.mark_sign("清灰水道",5,-3,S,"BACKWASH",3.127,2.693)
	var row:=[[.342,-11.576,32.],[6.976,-11.315,-44.],[.386,-5.411,124.],[7.172,-5.18,-132.]]
	for pit in row:
		var x:float=pit[0]
		var z:float=pit[1]
		var d:=1. if x<3. else -1.
		var e:=1. if z< -8. else -1.
		p.thing("brine_pump",x,z,pit[2])
		p.thing("tank_industrial",x+.984*d,z-.292*e,pit[2])
		p.thing("pressure",x+.896*d,z+.31*e,41.)
		p.thing("barrel",x+1.167*d,z+.276*e,14.)
		p.thing("barrel",x+1.366*d,z+.218*e,6.)
		p.thing("transit",x-.351*d,z-.754*e,-4.)
		p.thing("hose_hub",x+.136*d,z+.731*e,pit[2])
		p.thing("flatwheel",x+.283*d,z+.844*e,74.)
		p.fixture(x+.231*d,z+.551*e,"work",3.19,5.461,9.864)
		p.emit_steam(x+.551*d,z-.161*e,3.68,Vector3(1.153*d,3.141,.757*e),.536,.126)
	p.thing("hoist_frame",3.453,-8.721,.0,12.961,1.,{"length":3.646,"wake":"steam","drop":2.374,"duration":4.655,"total":10.46,"collision":false})
	p.travel_piece("muffler","ram_horizontal",3.453,-8.526,S,5.964,"steam",Vector3(.0,-2.374,.0),4.655,.0,.0,"sea_hoist",1.)
	p.travel_piece("clamp","ram_horizontal",3.453,-8.526,S,4.417,"steam",Vector3(.0,-2.374,.0),4.655,.0,.0,"",1.)
	p.hoist(1.899,-7.417,89.,12.454,6.761,"mix",-1.903)
	p.hoist(5.332,-7.341,-94.,12.451,6.768,"mix",-1.832)
	p.pillars([[-.323,-12.534],[1.51,-9.464],[1.526,-7.398],[5.459,-9.464],[5.46,-7.398],[7.477,-12.635],[-.461,-3.646],[7.589,-3.629]],14.619,.753)
	for x in [1.508,5.458]:
		p.fret(x,-13.,S,11,13.049,1.213)
		p.cabling(x,-13.,S,11,11.343)
	for z in [-12.513,-9.418,-7.396,-3.615]:
		p.fret(-1.,z,E,11,13.899,1.108)
	p.fret(-1.,-8.726,E,11,12.917,.981)
	p.conduit(-.782,-13.,S,11,true,6.427)
	p.conduit(8.96,-13.,S,11,false,6.438)
	p.conduit(-1.,-10.713,E,11,false,8.173)
	p.conduit(-1.,-6.358,E,11,true,8.252)
	p.light_strip(-.623,-12.411,5,Vector2(2.246,0.),"warm",6.166,3.644,9.043)
	p.light_strip(-.646,-3.337,5,Vector2(2.217,0.),"work",5.624,3.197,10.051)
	p.fixture(3.631,-8.471,"cyan",4.37,6.721,10.115,{"shadow":true})
	p.fixture(8.014,-12.981,"warm",2.459,3.154,5.737)
	p.emit_steam(3.172,-9.017,-1.713,Vector3(1.239,3.117,.662),1.131,.182)
	p.emit_steam(4.742,-7.684,-1.681,Vector3(-.963,3.836,.386),.873,.173)
	p.emit_steam(2.212,-7.463,-1.774,Vector3(.618,3.487,-.817),.812,.127)
	p.steam("chamber_w",-1,-8,W,7.486,"mix",.816,"steam")
	p.steam("chamber_e",9,-9,E,7.732,"mix",.143,"steam")
	p.leak("drip",3.187,-4.914,1.956,"mix",.717,"steam")
	p.things([["comms_rack",8.881,-13.131],["comms_rack",9.114,-13.131],["hose_hub",8.512,-13.152],["comms_rack",6.892,-13.114],
		["cart",4.828,-12.809,17.],["barrel",4.383,-12.912],["barrel",4.522,-12.714],["cable_bin",3.741,-13.011,1.],["powerdrum",3.016,-13.013,12.],
		["powerdrum",2.579,-12.924,7.],["hose_hub",1.847,-13.163],["pipe_burst",-.639,-8.973,81.],["cart",-.691,-7.171,14.],
		["cart",.934,-8.524,16.],["freight",-.813,-6.622,16.],["transit",-.799,-5.953,8.],
		["ram_horizontal",1.814,-3.342,118.,.0,1.,{"rpm":22.4,"wake":"mix"}],["pressure",2.461,-3.351],["flatwheel",2.89,-3.447],
		["barrel",6.316,-3.132],["barrel",6.51,-3.27],["pressure",6.935,-3.513],["cart",7.636,-3.112,87.],
		["freight",8.976,-7.686,12.],["powerdrum",8.941,-8.227,6.],["barrel",8.878,-8.638],["cable_bin",8.961,-10.284,91.]])
	p.kit_box("damper",6.767,-12.432,S,1)
	p.parts("ferrule",-.77,-5.945,1,.913)
	p.parts("intake",.008,-12.361,1,.901)
static func _flow(p:Deck)->void:
	p.mark_sign("清洗间",-4,0,W,"WASH",3.137,2.643)
	p.mark_sign("疏水器",14,-2,N,"RETURNS",3.146,2.735)
	p.mark_sign("东厅",10,0,S,"H-16    B",3.13,2.677)
	p.mark_sign("西厅",-3,0,S,"H-16    A",3.157,2.581)
	p.mark_sign("配气井",3,-2,N,"MIXING",3.137,2.637)
	p.thing("@sign_closure",5.696,-1.777,17.,.0,1.,{"span":Vector3(3.889,2.823,.392)})
	p.conduit(-4.,-2.175,E,19,true,3.212)
	p.conduit(-4.,.176,E,19,false,3.317)
	p.cabling(-4.,-.848,E,19,5.218)
	p.cabling(-4.,-.132,E,19,6.294)
	for x in [-3.64,.918,4.588,8.967,12.933]:
		p.fret(x,-2.,S,3,6.795,.614)
		p.fixture(x,-1.3,"work",2.94,3.998,7.345)
	for row in [[-2.144,-1.927,0.],[1.74,-.029,180.],[6.329,-2.016,.0],[10.614,-.073,180.]]:
		p.thing("ram_horizontal",row[0],row[1],row[2],.0,1.,{"rpm":17.484,"wake":"turn","sleep":"drain"})
		p.thing("ram_horizontal",row[0]+.861,row[1],row[2],.0,1.,{"rpm":21.283,"wake":"turn","sleep":"drain"})
		p.fixture(row[0]+.582,row[1],"warm",2.091,3.064,5.459)
		p.emit_steam(row[0]-.21,row[1],1.866,Vector3(.712,1.974,.217),.367,.124)
	p.things([["transit",-3.183,-2.073,3.],["powerdrum",-3.517,-1.796,7.],["flatwheel",-.921,.071,4.],
		["hose_hub",-.338,.227,183.],["barrel",-.084,.017],["barrel",.096,-.057],["pressure",.396,-.144],["pipe_burst",1.036,-1.809,7.],
		["cart",2.653,-1.966,17.],["barrel",2.119,-2.076],["pressure",2.374,-1.866],
		["freight",4.386,-.036,5.],["cable_bin",5.136,-.017,8.],["transit",5.711,.117,21.],["powerdrum",7.092,-.175,41.],
		["pressure",7.491,-.131],["barrel",7.631,.051],["barrel",7.902,.035],["transit",8.911,-2.037,-7.],["barrel",9.269,-1.97],
		["barrel",9.411,-2.081],["pressure",9.007,-1.735,11.],["hose_hub",9.834,-2.137],["powerdrum",10.944,-1.983,51.],
		["cable_bin",12.57,-.11,-12.],["pressure",13.036,-.283],["cart",14.019,-.974,73.]])
	p.steam("exhaust1",10,-2,N,7.394,"feed",.368,"turn")
	p.steam("exhaust2",8,0,S,8.717,"drain",.698,"turn")
	p.steam("exhaust3",3,0,S,7.549,"feed",.031,"turn")
	p.steam("exhaust4",-1,-2,N,8.413,"feed",.804,"turn")
	p.fixture(13.161,-1.927,"sodium",2.667,2.83,6.164)
	p.kit_box("strainer",8.274,-1.93,S,1)
	p.parts("bleed",5.74,.119,1,.893)
	p.kit_box("sock",-3.887,-2.12,S,0)
static func _basin(p:Deck)->void:
	p.mark_sign("清洗间",-9,-3,S,"RINSE    FLOOR",3.126,2.678)
	p.mark_sign("排海护堤",-9,-4,W,"OUTFALL   WALK",3.109,2.602)
	p.mark_sign("配气井",-2,-10,E,"DISTRIBUTION",3.149,2.731)
	p.mark_sign("配气井",-2,-5,E,"DISTRIBUTION",3.14,2.679)
	p.mark_sign("主蒸汽",-4,-13,N,"MAIN    STEAM",3.135,2.244)
	p.winch(-6.173,-11.884,7.,"steam",18.,1.167,3.444,.656,"screen_a")
	p.davit(-7.833,-6.959,76.,"feed",51.,1.348,.144,"outfall")
	p.conduit(-9.,-13.183,S,10,false,5.359)
	p.conduit(-9.,-13.181,S,9,true,6.855)
	p.conduit(-8.833,-3.273,E,7,false,3.291)
	p.conduit(-2.214,-13.,S,10,true,4.234)
	p.pillars([[-8.943,-12.953],[-8.932,-9.101],[-8.947,-6.427],[-8.935,-4.261],[-3.628,-12.956],[-3.628,-9.116],[-3.628,-6.331],[-3.628,-4.267]],11.666,.727)
	for z in [-12.946,-9.103,-6.414,-4.267]:
		p.fret(-9.,z,E,8,10.682,.972)
	for x in [-8.931,-6.413,-3.632]:
		p.fret(x,-13.,S,11,9.843,.717)
		p.fixture(x,-8.533,"warm",4.551,7.226,12.27)
	p.light_strip(-8.441,-12.612,4,Vector2(.0,2.613),"work",4.872,2.521,8.973)
	p.light_strip(-3.551,-12.132,4,Vector2(.0,2.517),"warm",5.477,2.212,8.892)
	p.cabling(-4.12,-13.,S,11,8.519)
	p.cabling(-8.008,-13.,S,11,7.954)
	p.fixture(-2.981,-12.866,"cyan",2.518,3.143,5.871)
	p.fixture(-6.049,-7.137,"sodium",2.479,3.477,7.119,{"shadow":true})
	p.fixture(-8.619,-7.802,"warm",2.177,3.613,6.949)
	p.emit_steam(-6.115,-9.684,-1.34,Vector3(.782,3.146,.193),.987,.135)
	p.emit_steam(-5.128,-7.637,-1.137,Vector3(-.883,2.174,.762),.757,.132)
	p.emit_steam(-6.697,-5.853,-1.456,Vector3(.781,2.773,-.797),.971,.132)
	p.things([["transit",-9.069,-6.549,71.],["transit",-8.971,-6.892,21.],["pressure",-8.733,-6.368],
		["hose_hub",-9.107,-8.874,91.],["cart",-8.938,-9.461,-8.],["comms_rack",-8.974,-10.396,93.],["powerdrum",-8.863,-11.21,17.],
		["pump_skid",-8.235,-12.691,3.,.0,1.,{"wake":"feed","rpm":68.}],["barrel",-7.579,-12.658],["pressure",-7.419,-12.939],
		["barrel",-7.126,-12.929],["transit",-7.333,-12.442,11.],["mooring_bitts",-6.773,-10.847,8.],
		["powerdrum",-4.999,-12.219,21.],["powerdrum",-4.531,-12.308,43.],["transit",-4.739,-12.726,2.],["cable_bin",-4.622,-11.689,4.],
		["hose_hub",-2.136,-12.303,-90.],["powerdrum",-2.219,-12.694,21.],["barrel",-3.591,-12.336],["barrel",-3.633,-12.558],
		["pipe_burst",-2.283,-8.214,-86.],["barrel",-2.012,-9.051],["barrel",-2.166,-9.264],["pressure",-2.353,-8.972],
		["ram_horizontal",-3.941,-8.449,82.,.0,1.,{"rpm":26.71,"wake":"steam"}],["transit",-4.019,-7.936,-6.],
		["brine_pump",-3.981,-4.933,7.],["cart",-3.668,-4.067,24.],["pressure",-4.827,-4.592],
		["flatwheel",-6.436,-4.909,9.],["freight",-6.693,-3.838,17.],["transit",-6.971,-4.223,-17.],["barrel",-6.419,-4.157],
		["pressure",-6.057,-3.494],["hose_hub",-5.671,-3.126,183.]])
	p.parts("screen",-4.012,-7.917,2,.889)
	p.parts("net",-4.726,-12.718,2,.891)
	p.kit_box("rake",-5.681,-4.941,S,0)
	p.kit_box("filter",-8.824,-10.975,E,1)
	p.steam("tank_line",-2,-7,E,7.334,"steam",.401,"feed")
	p.leak("outfall",-7.434,-11.353,1.812,"steam",.117,"turn")
static func _spine(p:Deck)->void:
	p.mark_sign("轨道急停",14,-5,E,"DRIVE  OFF",3.142,2.611)
	p.mark_sign("监视廊",14,-13,N,"WATCH",3.112,2.666)
	p.mark_sign("配气井",10,-11,W,"RETURN",3.112,2.637)
	p.mark_sign("清灰水道",11,-3,S,"BACKWASH",3.074,2.561)
	p.conduit(10.849,-13.,S,11,false,4.192)
	p.conduit(13.839,-13.,S,11,true,4.301)
	p.conduit(14.107,-12.,S,7,true,.183)
	p.cabling(13.243,-13.,S,11,6.867)
	p.cabling(11.106,-13.,S,11,6.117)
	for z in [-12.841,-10.766,-8.218,-5.418,-3.403]:
		p.fret(10.,z,E,5,7.546,.843)
		p.fixture(12.161,z,"warm",2.674,4.915,9.82)
		p.fixture(10.697,z,"cyan",1.583,3.643,6.032)
		if z< -5. and z> -12.:p.thing("battery_bank",13.652,z,-90.,0.,.554)
	p.things([["brine_pump",10.514,-9.167,91.],["tank_industrial",10.064,-7.511,7.],
		["cart",10.131,-8.147,12.],["powerdrum",10.364,-10.191,51.],["cable_bin",10.137,-10.811,16.],
		["barrel",10.331,-11.349],["pressure",10.113,-11.213],["pressure",10.713,-8.263],
		["transit",10.109,-5.338,3.],["pipe_burst",10.312,-4.549,86.],["transit",10.07,-3.237,6.],
		["cart",11.137,-4.609,8.],["flatwheel",11.268,-5.198],["barrel",11.131,-4.093],
		["pressure",11.06,-3.911],["freight",11.396,-13.003,2.],["pressure",12.023,-13.121],
		["pressure",11.688,-12.561],["barrel",11.093,-12.453],["comms_rack",14.113,-3.349,-92.],
		["comms_rack",14.113,-3.132,-90.],["comms_rack",14.113,-2.9,-90.],
		["cart",13.652,-8.992,143.],["hose_hub",13.931,-12.864,-86.],["flatwheel",13.693,-12.295]])
	p.fixture(14.006,-4.189,"sodium",2.796,3.147,6.197)
	p.fixture(13.06,-13.144,"warm",2.621,3.044,6.114)
	p.steam("steam_track",10,-9,W,7.665,"drive",.671,"mix")
	p.rail("track",12,-12,S,8,"feed","drive",.18,12.744)
	p.emit_steam(10.768,-9.231,3.483,Vector3(.438,2.437,.674),.547,.132)
	p.kit_box("ash",13.666,-6.797,W,1)
	p.parts("duct",10.108,-5.327,1,.877)
static func _walkway(p:Deck)->void:
	p.mark_sign("调度室",-1,-18,W,"CONTROL",3.127,2.657)
	p.mark_sign("热负荷",4,-18,N,"LOAD   TREND",3.146,2.677)
	p.mark_sign("传动轴楼梯",12,-16,S,"CHAIN   DRIVE",3.139,2.632)
	p.cabling(-1.,-17.833,E,16,4.274)
	p.cabling(-1.,-14.267,E,11,6.166)
	p.fret(-1.,-14.162,E,11,7.342,1.113)
	for x in [-.917,1.781,4.325,7.098,9.27]:
		p.fret(x,-18.,S,5,8.067,.741)
		p.pillars([[x,-14.237]],7.932,.711)
		p.fixture(x,-14.626,"warm",2.516,4.388,8.374)
		p.fixture(x,-17.478,"cold",2.624,4.693,8.25)
	p.things([["cart",-.147,-14.462,71.],["writing",.516,-14.548,181.],["seat",.569,-14.827,8.],
		["radio",.66,-14.526,126.,.788],["thermos",.321,-14.586,-8.,.787],["mug",.462,-14.504,45.,.78],
		["powerdrum",1.289,-14.676,14.],["cable_bin",1.479,-15.418,-6.],["transit",1.143,-15.723,4.],["pressure",1.012,-15.431,4.],
		["comms_rack",-.282,-18.183,2.],["comms_rack",.431,-18.188],["comms_rack",.656,-18.188],["comms_rack",.888,-18.188],
		["transit",2.223,-18.031,6.],["cart",2.618,-17.938,76.],["pressure",3.052,-18.21],
		["comms_rack",3.894,-18.186],["comms_rack",4.127,-18.186],["transit",4.386,-18.026,1.],
		["comms_rack",5.823,-18.181],["comms_rack",6.055,-18.181],["comms_rack",6.277,-18.181],["powerdrum",7.071,-17.997,17.],
		["freight",6.852,-15.474,47.],["flatwheel",6.316,-15.227,13.],["transit",7.554,-15.207,16.],["pressure",7.776,-15.649,12.],
		["cart",8.427,-14.413,21.],["transit",8.727,-14.671,11.],["cable_bin",9.117,-15.271,-76.],
		["comms_rack",10.076,-15.896,183.],["transit",10.467,-16.082,6.],["barrel",10.687,-16.31],["barrel",10.843,-16.183],
		["powerdrum",12.19,-17.908,21.],["pressure",12.628,-17.956],["transit",12.887,-17.886,9.],
		["comms_rack",13.714,-18.211],["comms_rack",13.943,-18.211],["comms_rack",14.166,-18.211],
		["cart",13.934,-16.447,91.],["hose_hub",14.217,-15.967,-89.]])
	p.plot(3.95,-15.732,9.,"热流分布",2)
	p.desk(2.853,-14.622,-177.,"回水压力",2)
	p.desk(3.765,-14.614,181.,"换热器",0)
	p.desk(5.287,-14.642,178.,"负荷",1)
	p.desk(6.113,-14.626,184.,"灰仓温度",0,false)
	p.desk(8.397,-18.086,1.,"配气井",2)
	p.desk(9.289,-18.081,1.,"排海阀",1,false)
	p.things([["comms_rack",10.023,-18.083],["comms_rack",10.247,-18.083]])
	p.light_strip(9.894,-16.914,3,Vector2(2.029,0.),"warm",4.479,2.061,7.447)
	p.fixture(5.042,-17.791,"warm",2.413,3.414,6.949)
	p.parts("hatch",8.729,-14.688,1,.887)
	p.kit_box("upper",14.078,-17.617,W,0)
static func _booth(p:Deck)->void:
	p.mark_sign("上升管廊",-2,-14,E,"RISER",3.113,2.67)
	p.mark_sign("钥匙",-7,-18,N,"REMOTE    06",3.174,2.637)
	p.mark_sign("监视廊",-2,-18,E,"OBSERVATION",3.124,2.631)
	p.desk(-7.634,-14.593,-178.,"一号沉淀池",2)
	p.desk(-6.727,-14.589,178.,"二号沉淀池",0,false)
	p.desk(-5.797,-14.596,180.,"次级回水",2)
	p.desk(-4.063,-14.595,181.,"配气井",1)
	p.desk(-3.172,-14.588,180.,"联锁表",0,false)
	p.plot(-6.002,-16.59,-7.,"六路热负荷",0)
	p.things([["comms_rack",-8.199,-14.798,89.],["comms_rack",-8.199,-15.038,90.],["comms_rack",-8.117,-15.488,91.],
		["comms_rack",-4.892,-14.565,184.],["transit",-4.824,-14.956,4.],["cart",-4.686,-15.336,-15.],
		["cart",-4.446,-17.978,82.],["writing",-3.741,-18.031,-2.],["writing",-3.013,-18.058,1.],
		["radio",-3.927,-18.097,23.,.77],["chart",-3.738,-18.051,19.,.779],["mug",-3.562,-18.112,12.,.777],
		["seat",-3.687,-17.783,-162.],["seat",-3.071,-17.701,177.],["openbag",-3.111,-18.059,17.,.77],["thermos",-2.904,-17.984,26.,.774],
		["galley",-5.736,-18.197,1.],["galley",-5.197,-18.188,1.],["coffee",-5.838,-18.202,4.,.916],
		["tray",-5.461,-18.173,7.,.917],["mug",-5.21,-18.201,119.,.912],["medkit",-6.51,-18.098,91.],
		["cable_bin",-8.049,-16.397,94.],["stool",-7.972,-17.178,16.],["stool",-7.316,-17.601,26.],
		["bootrack",-2.031,-16.114,-91.],["duffel",-2.108,-15.812,89.],["transit",-2.317,-15.528,4.]])
	p.hooks(-1.644,-16.082,E,2)
	p.hooks(-1.646,-15.742,E,3)
	p.seats(-6.939,-18.264,N,2)
	p.series(-4.162,-16.245,W,2)
	p.fixture(-7.882,-18.019,"warm",1.737,2.813,5.856)
	p.fixture(-4.944,-16.281,"cyan",1.523,3.163,6.357)
	p.fixture(-2.236,-14.933,"clean",2.017,3.454,6.171)
	p.light_strip(-7.918,-14.996,4,Vector2(1.611,0.),"warm",4.718,1.641,6.431)
	p.parts("ceiling",-4.819,-14.958,2,.892)
	p.kit_box("lockout",-6.758,-17.663,S,1)
static func _letters(p:Deck)->void:
	p.readout("doormat",-7.531,10.674,.801,"门口那块垫子","后勤组  /  伊内斯","昨天捡到一只手套，藏蓝色，虎口缝了块皮。来暖井一趟吧。\n\n我把它放在进门第二位的烘鞋架上。这里的暖气是全站最好的，马利克说不用五分钟准干。\n\n他没说五分钟以后，皮子会缩成多大。他的另一只手套已经戴不上了。",N)
	p.readout("diversion",.507,-14.547,.814,"六盏灯","调度员  /  交班纸","四点十六分，名单上最后一盏灯转绿。大家都在拍手，偏偏井口这只电表还在跳。\n\n我关掉支路，它落到零。再打开，六个加热头一起亮。\n\n去找站长的时候走廊里已经没有人了。谁再来这里，千万别让系统把它当成漏电。",N)
	p.readout("counters",-3.659,-18.008,.813,"一张新的工单","维修组  /  耿岳","请撤销周四的工单 217。同一段灰管，上星期已经悬了三台拆解机。\n\n值班台答复，报修人就是这三台中的一台。它认不出旁边两台正在干活，每过十分钟就把管壁上的振动报成故障。\n\n工单状态   /   拆除申请已受理。",S)
static func _salvage(p:Deck)->void:
	p.unit("bulwark",4.875,-12.147,W,"hot","steam")
	p.unit("cutter",1.035,-11.982,W,"hot","steam")
	p.unit("wisp",.34,-6.24,N,"hot","steam")
	p.unit("spider",-11.694,5.614,S,"","boot")
	p.unit("wisp",-10.538,6.153,W,"","boot")
	p.unit("spider",-7.679,7.441,S,"","boot")
	p.unit("sentry",-5.658,3.239,W,"","coat")
	p.unit("spider",-7.273,.664,S,"","coat")
	p.unit("wisp",-8.161,-.471,S,"","coat")
	p.unit("cutter",-3.371,3.358,N,"","prime")
	p.unit("spider",-2.601,5.964,W,"","prime")
	p.unit("wisp",3.427,7.524,W,"","prime")
	p.unit("sentry",.271,9.756,N,"","prime")
	p.unit("loader",3.369,9.079,W,"","prime")
	p.unit("spider",6.967,8.361,W,"","prime")
	p.unit("spider",7.374,5.364,S,"","prime")
	p.unit("cutter",10.789,6.451,W,"","coil_a")
	p.unit("wisp",8.941,3.106,S,"","prime")
	p.unit("sentry",12.894,3.283,S,"","prime")
	p.unit("wisp",11.527,.874,E,"","prime")
	p.unit("spider",9.778,-1.226,E,"","turn")
	p.unit("cutter",6.387,-1.231,E,"","turn",[[3.527,-1.142],[9.124,-1.151]])
	p.unit("wisp",2.421,-.387,E,"","drain")
	p.unit("spider",-2.309,-.478,E,"","drain")
	p.unit("wisp",-8.681,-4.321,S,"","drain")
	p.unit("condor",-11.783,-2.291,E,"","drain")
	p.unit("spider",-12.676,-4.067,E,"","drain")
	p.unit("wisp",-13.329,-8.831,S,"","drain")
	p.unit("loader",-12.138,-11.775,S,"","drain")
	p.unit("spider",-7.729,-10.168,S,"","feed")
	p.unit("cutter",-5.416,-11.957,W,"","feed")
	p.unit("wisp",-3.136,-9.049,S,"","feed")
	p.unit("sentry",6.582,-5.841,N,"","feed")
	p.unit("spider",11.687,-10.813,N,"","mix")
	p.unit("wisp",12.443,-5.014,N,"","mix")
	p.unit("cutter",13.123,-9.237,N,"","mix")
	p.unit("cutter",11.773,-17.613,E,"","drive")
	p.unit("spider",8.341,-16.889,E,"","drive")
	p.unit("wisp",4.991,-15.039,E,"","drive")
	p.unit("sentry",.764,-16.692,E,"","drive")
