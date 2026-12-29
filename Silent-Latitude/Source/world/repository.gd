extends RefCounted
## The main recording is a two-channel copy. Compare a dispatch time with the family patch at the same tape coordinate.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func records() -> Deck:
	var p:=Deck.new("records","工程档案室","临界深度")
	p.index=24
	p.preset="midnight"
	p.climate="shelf"
	p.encounters.sea_level=-32.664
	p.weather_scale=.896
	p.bay("clerk","档案收发处","office",-10,7,-6,11,{"height":4.337,"wall":"wall_hab","tint":"warm","floor":"floor_ops"})
	p.bay("stacks","移动档案库","warehouse",-5,6,4,11,{"height":8.371,"floor":"floor_mesh","wall":"wall_lab","tint":"cold"})
	p.bay("number","签收索引室","office",5,6,10,11,{"height":6.141,"floor":"floor_lab","tint":"warm"})
	p.bay("tape","低温保存库","cold",5,0,10,5,{"height":6.397,"floor":"floor_drain","tint":"blue","relight":"seal","standby":.32})
	p.bay("holes","纸带校对间","lab",-5,0,4,5,{"height":5.944,"floor":"floor_ops","tint":"clean"})
	p.bay("switch","消磁工段","pump",-10,0,-6,6,{"height":9.144,"floor":"floor_mesh","wall":"wall_rib","tint":"cyan","relight":"erase","standby":.332})
	p.bay("connect","配线间","control",-10,-8,-6,-1,{"height":8.347,"floor":"floor_grate","wall":"wall_pipe","tint":"cold","relight":"link","standby":.37})
	p.bay("hall","预约登记处","office",-5,-6,-2,-1,{"height":4.217,"floor":"floor_ops","tint":"warm"})
	p.bay("listen","双轨复听室","cabins",-1,-5,1,-2,{"height":3.899,"floor":"floor_ops","wall":"wall_hab","tint":"warm","relight":"service","standby":.214,"automatic":false,"furnish":false})
	p.bay("observe","监听室","lab",2,-6,4,-1,{"height":4.31,"floor":"floor_ops","tint":"cyan"})
	p.bay("hallway","隔声廊","tunnel",-5,-9,4,-7,{"height":5.669,"floor":"floor_mesh","tint":"work"})
	p.bay("antenna","短波总台","control",5,-6,10,-1,{"height":6.42,"wall":"wall_lab","floor":"floor_ops","tint":"work","relight":"send","standby":.513})
	p.bay("lan","潜器控制室","control",5,-12,10,-7,{"height":6.141,"floor":"floor_ops","wall":"wall_hab","tint":"warm"})
	p.start(-9.584,10.849,N)
	p.passage("receiving",-6,9,E,"card")
	p.passage("digit",4,7,E,"open_24")
	p.passage("isolate",8,6,N,"index")
	p.passage("pass_e",5,1,W,"seal")
	p.passage("pass_s",-2,5,S,"holes")
	p.passage("pass_w",-5,4,W,"holes")
	p.passage("service_in",-7,7,N,"erase")
	p.passage("break",-9,0,N,"erase")
	p.passage("logs",-6,-5,E,"link")
	p.passage("sound",-2,-3,E,"service")
	p.passage("check",1,-3,E,"deck")
	p.passage("exit_e",4,-5,E,"deck")
	p.passage("exit_h",-5,-6,N,"deck")
	p.passage("exit_w",-6,-7,E,"deck")
	p.passage("upper",2,-6,N,"deck")
	p.passage("short",4,-8,E,"send")
	p.passage("ops",9,-6,N,"send")
	p.passage("bypass",7,-1,S,"send")
	p.view(-6,7,E,2,"wall_window")
	p.view(-4,5,S,2,"wall_glazed")
	p.view(-2,-5,E,2,"wall_glazed")
	p.view(1,-5,E,2,"wall_glazed")
	p.view(-9,6,S,2,"wall_window")
	p.view(8,-6,N,1,"wall_glazed")
	p.view(6,-1,S,1,"wall_window")
	p.view(7,-12,N,3,"wall_bridge")
	p.mandate("card","key","签收档案室钥匙",-10,8,W,"检查收发处的押物盘","登记簿旁留有一把应急钥匙。领走它，穿过移动档案库。",{"plate":"等候签收   /   四号","reward":"归档员临时证   /   24 号柜"})
	p.mandate("run","switch","挪开密集架",4,9,E,"找到 24 号柜的离合手柄","沿着两排档案架之间的过道，去东面靠墙的拨杆。拉开签收索引室门口的密集架。",{"plate":"24   /   物证","reward":"24 号柜开始移动   /   请让开黄线"})
	p.task("moving","等密集架让出入口","留意右侧的警示带，索引室在移动柜的背后。",{"kind":"flag","target":"open_24","point":p.point_at(3.737,7.483,1.27),"save":false})
	p.mandate("index","archive","调取留存表",10,8,E,"找出和纸带时间一致的档案","把打孔纸带送进索引室东侧的阅读器，输入纸带上最后一条指令的时与分。",{"plate":"按时刻检索","puzzle":"identity","data":{"code":"0417","note":"记录分站最后一行的时间为 04 时 17 分 03 秒。"},"reward":"库位  B6   /   低温库   3 架"})
	p.supply("sleeve",8.693,4.136,W,"从低温库找防潮带盒","低温库的 3 号架里有一个带着两道色标的密封盒。取走里面的带子。",[52,10,7,1,2,3])
	p.mandate("seal","valve","放掉低温库门封中的氮气",10,0,N,"打开通往校对间的气密门","东北角的门封失压了，松开调压手轮。注意绕过冷却管。",p.mechanism("pressure",3,14638,{"plate":"机柜   /   N2","reward":"门封泄压   /   西侧走道开放"}))
	p.mandate("holes","archive","补齐纸带上的折痕",-4,0,N,"恢复复听仪的计数标记","纸带折过两次，有一行孔重叠了。去校对间北墙的双列读数器上分开它们。",p.mechanism("echo",4,36619,{"plate":"双列校读","reward":"纸带展开   /   两个色标共用一个起点"}))
	p.mandate("erase","switch","切断消磁机",-10,3,W,"抢在消磁前拔掉清除器","从校对间往西，一直走到消磁工段的西墙。先停下正在收集原带的清除器。",{"plate":"手动停机","reward":"磁头退出   /   原带安全"})
	p.task("drawer","清除自动归档机","把消磁机附近还在工作的归档机停下来。",{"kind":"defeat","group":"sort"})
	p.survey("line","对照配线口的信号","进入北面的配线间，沿机架听取三条输入线的底噪。有一条来自台面下方。",5.117,[
		[-6.512,-1.622,1.471,"调度轨","400 Hz   /   A",.831],
		[-9.427,-4.114,1.471,"家属轨","60 Hz   /   B",.42],
		[-7.694,-7.242,1.471,"同步轨","锁定   /   运行",.692]])
	p.mandate("link","panel","接回两路监听线",-6,-8,N,"接通双轨复听室","在配线间北端接入调度与家属两个记录磁头，请勿关闭公共地线。",p.mechanism("feed",4,42817,{"plate":"TA–63","reward":"两路均已就绪   /   录音时间由纸带标定"}))
	p.mandate("service","switch","复位复听室电源",-3,-1,S,"让复听仪通电","通过配线间东门，到登记处南墙把最后一级电源推上去。",{"plate":"档案复听","reward":"TA–63 开机   /   磁带计数已校准"})
	p.device("deck","board","装入双轨磁带",.0,-4.624,S,{"spool":true,"focus":Vector3(-.033,1.142,.47),"duration":1.067,"take_at":.693,"pose":"terminal","reach":2.698,"reward":"封存原带   /   身份信息与调度指令不符"})
	p.encounters.deck={"p":p.markers.deck,"yaw":.0}
	p.task("deck","复听最后一盘磁带","在东边隔音室使用开盘机，按校对纸带核实四处标记。两条声轨共用一个计数器。")
	p.mandate("mail","archive","锁定下一条外发线路",4,-2,E,"选择优先发出的证据","从复听室东门进入监听室。短波天线只能向外转接一路信号。",{"choice":"archive","plate":"广播次序"})
	p.mandate("send","panel","调准短波发射机",10,-4,E,"把记录发给外面的人","到短波总台把天线指向指定的接收船。另一份随身带走。",p.mechanism("bearing",4,44233,{"plate":"长明站   /   短波","reward":"已收到确认   /   通信记录自动封存"}))
	p.mandate("join","key","带上深水接头",5,-9,W,"装好潜器的第二只接头","从短波总台的北门出去，进入潜器控制室。远端接头已从工具架弹出。",{"plate":"H-42   /   远端","reward":"备用脐带接头就位"})
	p.mandate("path","archive","接通远程驾驶席",10,-11,E,"回到海底","控制室东墙上有一块绿色屏幕。接管待命的潜器，沿着破裂的海缆去找井筒。",{"plate":"H-42","reward":"深水链路稳定"})
	_desk(p)
	_stack(p)
	_bins(p)
	_eraser(p)
	_lines(p)
	_studio(p)
	_radio(p)
	_letters(p)
	_sort(p)
	return p.finish()

static func _desk(p:Deck)->void:
	p.mark_sign("应急钥匙",-10,9,W,"KEY",2.953,2.677)
	p.mark_sign("消磁工段",-8,7,N,"ERASE",3.169,2.742)
	p.mark_sign("档案库",-6,10,E,"FILES",2.724,2.611)
	p.display_panel(-8,11,S,"预约时段",2)
	p.desk(-8.675,9.29,19.,"归档员   /   夜班",1,false)
	p.thing("wx_counter",-8.772,9.756,6.)
	p.thing("seat",-8.875,9.581,204.)
	p.thing("cart",-9.715,9.819,37.)
	p.series(-9.73,7.176,N,4)
	p.series(-9.842,11.358,S,2)
	p.things([["writing",-10.144,8.876,89.],["thermos",-10.14,9.02,84.,.781],
		["stool",-9.828,8.987,92.],["coffee",-9.002,9.786,69.,1.138],
		["mug",-8.745,9.864,6.,1.128],["openbag",-7.081,11.104,43.],
		["seat",-7.881,10.607,3.],["seat",-7.365,10.638,1.],["seat",-7.118,10.654,8.],
		["comms_rack",-6.215,7.214,-136.],["comms_rack",-6.04,7.025,-137.]])
	p.hooks(-5.634,10.226,E,2)
	p.hooks(-5.634,10.657,E,3)
	p.workshop("entry_kit",-6.752,7.836,W,2)
	p.cabling(-9.358,7.,S,5,3.814)
	p.fixture(-8.921,9.529,"warm",1.688,2.947,6.742)
	p.fixture(-6.882,9.026,"clean",1.273,3.416,5.887)
	p.thing("foundry/stripfeed",-8.923,7.687,19.,.0,1.,{"span":Vector3(1.341,1.76,.956)})
	p.thing("foundry/reel_box",-8.262,7.623,-22.,.0,1.,{"span":Vector3(.898,.59,.518)})
	p.thing("hose_hub",-8.157,7.913,24.)

static func _stack(p:Deck)->void:
	p.mark_sign("索引室",4,8,E,"CARDS    /    24",3.184,3.081)
	p.mark_sign("移动档案库",-5,8,W,"COMPACT   FILES",3.134,3.216)
	p.mark_sign("纸带校对",-1,6,N,"PUNCH   DATA",3.166,2.762)
	p.mark_sign("档案架开合",4,10,E,"SHELF   24",3.28,2.836)
	var row_id:=1
	for x in [-4.391,.192]:
		for z in [6.176,6.608,7.012,7.438,8.034,9.837,10.241,10.646]:
			for j in 3:
				var key:="compact_a" if (row_id+j)%3==0 else "compact_b"
				p.thing("foundry/"+key,x+j*.986,z,.0,.024,1.,{"span":Vector3(3.934,2.538,1.054)})
			var west:bool=x>.0
			var xx:float=x-.494 if west else x+2.466
			p.thing("foundry/file_label",xx,z,-90. if west else 90.,.014,1.,{"collision":false})
			p.signs.append({"text":"%02d"%row_id,"p":p.point_at(xx+(-.041 if west else .041),z,2.024),
				"face":W if west else E,"w":.867,"kind":"direction","caption":"B – 06","color":"white"})
			row_id+=1
		for u in [x-.381,x+.613,x+1.592,x+2.363]:
			for v in range(6,12):p.thing("foundry/file_track",u,v,.0,.0,1.,{"collision":false})
	for x in [3.84,4.234]:
		for z in range(6,9):p.thing("foundry/file_track",x,z,.0,.0,1.,{"collision":false})
	p.change(4,6,{"unwalkable":true})
	p.thing("railing",3.687,6.,90.)
	p.travel_piece("roll24","foundry/compact_a",4.14,7.074,E,.024,"run",Vector3(.0,.0,-4.272),2.612,.0,.173,"cage_lift")
	p.props[-1].sled_box=Vector3(3.935,2.536,1.057)
	p.encounters.motions[-1].finish="open_24"
	p.travel_piece("end24","foundry/file_24",4.14,7.568,S,.024,"run",Vector3(.0,.0,-4.272),2.612,.0,.173)
	p.things([["triangle",3.775,6.524,132.],["cart",3.056,6.014,45.],
		["powerdrum",3.186,11.014,93.],["comms_rack",4.177,10.768,-87.],["comms_rack",4.186,11.062,-87.],
		["seat",-5.139,7.369,42.],["writing",-5.222,7.101,87.],["chart",-5.196,7.086,92.,.775],
		["transit",-5.044,10.475,13.],["barrel",-4.926,10.846],["powerdrum",-2.096,11.167,161.],
		["comms_rack",-1.36,11.167,179.],["comms_rack",-1.073,11.16,180.],["comms_rack",-.815,11.166,178.]])
	p.kit_box("boxes",-.558,11.048,N)
	p.parts("catalogue",-4.547,8.537,2)
	p.thing("amber",3.623,5.576,.0,1.445,1.356)
	p.thing("lamp",4.337,8.44,-90.,1.786)
	p.fixture(3.813,8.383,"sodium",1.72,3.372,5.291)
	p.cabling(-5.,6.438,E,10,6.624)
	p.cabling(-5.,10.47,E,10,6.624)
	p.cabling(-5.,8.129,E,10,5.183)
	for x in [-3.671,-1.146,.671,3.643]:
		p.fret(x,6.,S,6,7.893,.64)
		p.light_strip(x,6.271,3,Vector2(.0,2.382),"warm" if x< -1. else "clean",4.684,2.153,8.932)
	p.thing("foundry/stripfeed",9.998,9.171,-93.,.0,1.,{"span":Vector3(1.341,1.76,.956)})
	p.thing("foundry/stripfeed",9.969,9.684,-91.,.0,1.,{"span":Vector3(1.341,1.76,.956)})
	p.mark_sign("库位查询",10,7,E,"TRACE",3.121,2.884)
	p.mark_sign("低温库",7,6,N,"COLD   STORE",3.141,2.814)
	p.desk(5.969,8.343,91.,"日索引",2)
	p.desk(5.947,9.089,88.,"月索引",1)
	p.desk(7.817,11.072,177.,"归还单",1)
	p.series(5.148,11.299,S,4)
	p.series(8.799,11.306,S,3)
	p.series(5.131,5.692,N,4)
	p.series(8.619,5.663,N,3)
	p.thing("foundry/compact_a",8.311,8.685,90.,.0,1.,{"span":Vector3(3.933,2.54,1.037)})
	p.thing("foundry/file_end",8.311,9.18,.0,.0,1.,{"collision":false})
	p.things([["writing",6.444,6.639,14.],["mug",6.236,6.682,9.,.774],
		["stool",6.527,6.927,27.],["cart",8.918,8.986,-34.],["comms_rack",10.189,6.862,-90.],
		["comms_rack",10.193,6.48,-90.],["comms_rack",10.192,6.213,-90.],["radio",6.083,8.463,74.,.82]])
	p.light_strip(5.786,7.432,4,Vector2(1.366,.0),"warm",4.017,1.433,6.936)
	p.light_strip(5.667,10.367,4,Vector2(1.482,.0),"clean",4.482,2.012,7.79)

static func _bins(p:Deck)->void:
	p.mark_sign("三号架",9,5,S,"B6  /  03",3.117,2.878)
	p.mark_sign("低温库",7,5,S,"DEEP   STORE",3.161,2.713)
	p.mark_sign("氮气门封",9,0,N,"SEAL  /  N2",3.213,2.697)
	p.mark_sign("校对间",5,2,W,"COLLATOR",3.149,2.687)
	p.cabling(5.18,-.232,E,5,3.44)
	p.conduit(5.678,5.124,N,3,true)
	p.conduit(10.216,1.012,S,4,true)
	p.things([["iced_air",6.211,.646,25.],["iced_air",6.651,.669,-17.],["cable_bin",9.243,4.696,177.],
		["comms_rack",10.094,4.693,187.],["comms_rack",9.837,4.697,-175.],
		["triangle",9.834,3.116,-44.],["stool",8.77,2.156,43.],["hose_hub",6.316,4.827,176.],
		["pressure",6.462,4.451],["pressure",6.288,4.539],["barrel",6.595,4.582]])
	p.mark_sign("低温机组",10,1,E,"STORAGE",2.517,2.442)
	p.thing("foundry/reel_box",8.696,4.132,-89.,.779,.815,{"collision":false})
	for i in 3:
		var x:=6.434+1.397*i
		p.thing("foundry/compact_a" if i!=1 else "foundry/compact_b",x,2.818,90.,0.,1.,{"span":Vector3(3.932,2.541,1.071)})
		p.thing("foundry/file_label",x,3.312,.0,.0,1.,{"collision":false})
		p.signs.append({"text":"03" if i==2 else "0"+str(i+1),"caption":"TEMP    04","p":p.point_at(x,3.356,2.007),"w":.873,"face":S,"kind":"direction","color":"white"})
		p.fixture(x+.564,2.366,"blue",1.711,3.64,6.471)
		p.cabling(x,.0,S,6,5.332)
		if i==1:p.heater(x+.07,1.143,S,4.817)
		elif i==2:p.heater(x+.07,1.143,S,4.127,true)
		p.emit_steam(x,1.114,1.516,Vector3(.14,-.462,.367),.943,.128)
	p.light_strip(5.987,4.671,3,Vector2(1.976,.0),"clean",3.863,1.655,8.318)
	p.fixture(9.621,.664,"work",1.619,3.471,7.689)
	p.fixture(8.797,4.073,"warm",.826,2.008,4.104)
	p.steam("defrost",10,2,E,4.367,"seal",1.097)
	p.winter(["tape"],27.4,"seal",true)
	p.mark_sign("消磁工段",-5,3,W,"ERASE",3.196,2.782)
	p.mark_sign("纸带校读",-3,0,N,"COLLATOR",3.084,2.742)
	p.display_panel(-1,0,N,"复听标记",2)
	p.display_panel(0,0,N,"B6  /  原件",1)
	p.display_panel(1,0,N,"外发次序",3)
	p.desk(-1.832,.241,-3.,"带速",2)
	p.desk(-1.131,.222,1.,"穿孔速度")
	p.desk(-.352,.244,8.,"符号表",1)
	p.desk(.486,.242,0.,"接收",3,false)
	p.desk(1.276,.238,-7.,"标头",0)
	for j in 3:
		var x:float=-3.713+j*2.862
		p.fret(x,.0,S,6,5.583,.34)
		p.cabling(x,.0,S,6,4.82)
		p.light_strip(x,.541,3,Vector2(.0,1.932),"clean" if j!=1 else "warm",3.737,1.662,8.783)
		for k in 5:
			var z:=1.698+k*.571
			p.thing("foundry/stripfeed",x,z,90. if j!=1 else -90.,.0,1.,{"span":Vector3(1.341,1.78,.954)})
			if k%2==1:p.thing("seat",x+(.274 if j!=1 else -.274),z+.021,-83.4 if j!=1 else 74.)
		p.thing("cable_bin",x-.066,4.977,177.)
		p.thing("cart",x+.477,3.225,-15.)
	p.thing("foundry/stripfeed",-4.632,.181,17.,.0,1.,{"span":Vector3(1.341,1.78,.954)})
	p.thing("foundry/stripfeed",-3.412,.084,-13.,.0,1.,{"span":Vector3(1.341,1.78,.954)})
	p.things([["comms_rack",3.671,-.199],["comms_rack",3.942,-.206],["comms_rack",4.196,-.21],
		["writing",4.184,3.911,-91.],["seat",3.895,3.934,79.],["writing",4.213,3.145,-91.],["stool",3.944,3.226,145.],
		["radio",4.207,4.111,-72.,.788],["webbing",4.157,3.136,42.,.776],
		["powerdrum",-4.921,1.238,56.],["powerdrum",-4.813,1.63,24.],["comms_rack",-5.232,2.206,90.],
		["comms_rack",-5.22,2.477,90.],["comms_rack",-5.228,2.746,90.],["cart",-4.436,4.747,39.]])
	p.series(2.472,5.273,S,3)
	p.kit_box("spindle",-5.121,4.918,E,1)
	p.parts("paper",4.197,3.285,2,.781)

static func _eraser(p:Deck)->void:
	p.mark_sign("消磁开关",-10,2,W,"DEMAGNETISE",3.221,2.713)
	p.mark_sign("配线间",-8,0,N,"PATCH   BAY",3.231,2.622)
	p.mark_sign("档案收发处",-8,6,S,"MAIL",3.284,2.836)
	p.mark_sign("纸带校对",-6,3,E,"COLLATOR",3.061,2.721)
	p.things([["gen_block",-8.311,2.106,88.,.0,.871,{"sleep":"erase","rpm":57.36}],
		["index_winder",-8.321,3.782,-181.,.0,1.471,{"sleep":"erase"}],
		["index_winder",-8.1,4.621,3.,.0,1.471,{"sleep":"erase"}],
		["cart",-9.731,4.611,-28.],["pressure",-9.673,4.911],["pressure",-9.509,5.022],
		["transit",-9.873,2.033,11.],["cable_bin",-10.019,.837,91.],
		["gen_bus",-6.536,-.199,-18.],["gen_bus",-7.151,-.199,13.],
		["gen_bus",-7.781,-.216,-2.],["surge_post",-6.921,.414,-23.],
		["relay_post",-6.259,1.017,-18.],["surge_post",-6.478,1.872,33.],
		["comms_rack",-6.069,2.271,-90.],["comms_rack",-6.079,2.534,-90.],
		["comms_rack",-6.065,2.788,-90.],["pressure",-7.283,3.317],
		["powerdrum",-9.443,5.789,11.],["powerdrum",-8.873,5.954,-44.],
		["cart",-6.973,5.543,37.],["freight",-6.111,5.827,23.]])
	p.hoist(-8.193,3.327,90.,8.643,4.09,"erase",-1.276)
	p.pillars([[-9.646,1.498],[-6.754,1.498],[-9.646,5.217],[-6.754,5.217]],8.734,.612)
	p.cabling(-9.614,.0,S,7,5.381)
	p.cabling(-6.792,.0,S,7,5.313)
	for z in [1.498,5.217]:
		p.fret(-10.,z,E,5,8.623,.626)
		p.light_strip(-9.82,z,3,Vector2(1.722,.0),"cold",4.824,2.341,10.132)
	for x in [-9.192,-7.271]:
		p.fixture(x,3.525,"red",1.946,3.027,6.443)
	p.leak("feed_cable",-7.312,2.714,1.316,"erase",1.116,"holes")
	p.steam("core",-8,0,N,4.692,"erase",2.137)
	p.emit_steam(-8.319,2.894,1.976,Vector3(-.312,1.873,-.04),.917,.072)
	p.kit_box("mailbox",-9.942,5.964,N,1)

static func _lines(p:Deck)->void:
	p.monitor_post(-6.512,-1.622,N,"A")
	p.monitor_post(-9.427,-4.114,E,"B")
	p.monitor_post(-7.694,-7.242,S,"S")
	p.mark_sign("预约处",-6,-4,E,"PLAYBACK",3.136,2.632)
	p.mark_sign("双轨监听",-7,-8,N,"PATCH   TWO",3.166,2.774)
	p.mark_sign("消磁工段",-8,-1,S,"ERASE",3.168,2.629)
	p.mark_sign("隔声廊",-6,-6,E,"CROSS   FEED",3.361,2.688)
	p.bank(-10.174,-7.865,W,13,"comms_rack",.247)
	p.bank(-10.183,-3.447,W,10,"comms_rack",.243)
	p.bank(-7.599,-.803,S,6,"gen_bus",.357)
	p.bank(-5.809,-3.719,E,6,"comms_rack",.242)
	for z in [-2.226,-4.874,-6.372]:
		p.fret(-10.,z,E,5,7.686,.877)
		p.light_strip(-9.379,z,3,Vector2(1.388,.0),"work" if z< -6. else "cyan",4.216,2.318,8.93)
		p.cabling(-10.,z,E,5,5.263)
	for x in [-8.713,-7.643]:
		p.bank(x,-4.183,W,7,"comms_rack",.232)
		p.bank(x-.292,-4.184,E,7,"comms_rack",.232)
		p.cabling(x,-8.,S,8,3.865)
		p.thing("surge_post",x-.111,-2.356)
		p.thing("gen_bus",x,-5.992,174.)
		p.thing("gen_bus",x,-5.643,0.)
		p.fixture(x-.121,-3.116,"cyan",.866,2.168,4.46)
		p.emit_steam(x-.131,-3.541,2.24,Vector3(-.027,.972,.457),.671,.048)
	p.things([["powerdrum",-9.477,-8.038,11.],["cable_bin",-8.713,-8.139],["transit",-8.13,-7.958,6.],
		["cart",-6.039,-5.791,42.],["relay_post",-6.896,-5.437],["surge_post",-6.682,-5.736],
		["cable_bin",-7.771,-1.293,166.],["pressure",-8.497,-1.971],["barrel",-8.629,-1.731]])
	p.parts("lugs",-9.711,-6.044,2)
	p.kit_box("patch_box",-6.291,-3.277,W)
	p.cabling(-5.,-7.128,E,10,3.623)
	p.cabling(-5.,-8.737,E,10,4.934)
	p.conduit(-4.313,-9.247,E,5)
	p.conduit(.352,-9.238,E,4,true)
	p.mark_sign("短波总台",4,-7,E,"SHORTWAVE",3.101,2.733)
	p.mark_sign("监听室",3,-7,S,"MONITOR",3.077,2.653)
	p.mark_sign("登记处",-4,-7,S,"RECEPTION",3.214,2.648)
	p.bank(-2.831,-6.82,S,7,"comms_rack",.248)
	p.bank(-.883,-6.824,S,5,"gen_bus",.409)
	p.light_strip(-4.352,-8.352,5,Vector2(1.879,.0),"work",3.738,1.517,7.861)
	p.things([["freight",-3.716,-7.279,17.],["transit",-3.241,-7.046,44.],["powerdrum",1.789,-8.78],
		["cart",2.736,-8.973,11.],["writing",.143,-7.517,172.],["stool",.243,-7.803,44.]])
	p.kit_box("detour",4.134,-8.967,S,2)

static func _studio(p:Deck)->void:
	p.mark_sign("复听室",-2,-2,E,"LISTENING",2.843,2.562)
	p.mark_sign("监听室",1,-2,E,"RADIO",2.637,2.637)
	p.mark_sign("声像登记",-4,-1,S,"CHECK   IN",3.152,2.62)
	p.desk(-3.659,-5.87,9.,"索引",1,false)
	p.thing("wx_counter",-3.611,-5.297,4.)
	p.thing("seat",-3.513,-5.582,198.)
	p.series(-3.271,-6.272,N,3)
	p.thing("coffee",-3.874,-5.219,13.,1.128)
	p.things([["writing",-4.927,-2.068,91.],["writing",-4.942,-1.397,88.],
		["stool",-4.65,-1.311,23.],["stool",-4.63,-2.381,17.],["mug",-4.99,-2.284,48.,.769],
		["coathooks",-2.022,-.621,180.,1.344],["cart",-1.974,-1.612,-90.],["transit",-2.371,-5.077,-43.],
		["comms_rack",-5.19,-2.971,90.],["comms_rack",-5.19,-3.253,90.]])
	p.fixture(.057,-4.328,"warm",1.337,2.467,4.35)
	p.fixture(-.876,-4.102,"clean",.873,2.824,4.177)
	p.fixture(.943,-4.37,"cyan",1.052,2.52,4.259)
	p.fixture(-.169,-2.253,"work",1.243,3.012,6.374)
	p.things([["comms_rack",-.621,-4.892,-12.],["comms_rack",-.872,-4.871,1.],
		["comms_rack",.733,-4.881,4.],["comms_rack",.975,-4.874,-8.],
		["gen_bus",.416,-4.917,-11.],["barrel",-1.189,-4.819],
		["writing",.73,-3.808,0.],["seat",.604,-3.528,137.],["radio",.482,-3.796,24.,.774],
		["headphones",.942,-3.824,-15.,.775],["mug",.689,-3.741,7.,.779],
		["writing",-1.105,-2.114,92.],["seat",-.787,-2.025,-64.],["headphones",-1.114,-2.303,-90.,.768],
		["thermos",-1.166,-2.014,44.,.767],["writing",.467,-1.841,181.],["seat",.434,-2.089,-7.],
		["openbag",.27,-1.798,133.,.774],["comms_rack",1.183,-2.016,-90.],
		["comms_rack",1.184,-2.268,-90.],["cart",1.062,-4.143,-81.],["surge_post",-1.017,-3.893,49.]])
	p.display_panel(0,-5,N,"档案备份",1,1.454)
	p.thing("amber",-.466,-5.406,.0,1.872)
	p.thing("lamp",.441,-5.407,.0,1.862)
	p.cabling(-1.,-5.214,E,3,3.417)
	p.cabling(-1.,-2.947,E,3,3.346)
	p.cabling(.615,-5.,S,4,3.419)
	p.desk(2.079,-4.214,91.,"电平",0)
	p.desk(2.083,-4.98,91.,"左右声道",1)
	p.service(4.126,-3.682,-90.,"外发预览",3)
	p.display_panel(4,-3,E,"天线排队",3)
	p.desk(3.162,-1.103,179.,"监听记录",1,false)
	p.thing("headphones",3.338,-1.164,190.,.818)
	p.bank(3.387,-6.217,N,4,"comms_rack",.223)
	p.bank(1.817,-1.927,W,5,"comms_rack",.216)
	p.desk(3.238,-5.846,12.,"接收中",1)
	p.seats(3.618,-.848,S)
	p.thing("coffee",3.521,-.836,177.,1.144)
	p.light_strip(3.087,-5.417,3,Vector2(-.121,1.691),"warm",3.774,1.175,6.661)

static func _radio(p:Deck)->void:
	p.mark_sign("短波广播",10,-5,E,"SW   2.182",3.155,2.687)
	p.mark_sign("潜器控制室",8,-6,N,"H–42",3.133,2.747)
	p.mark_sign("低温库",8,-1,S,"COLD   STORE",3.126,2.642)
	p.display_panel(6,-6,N,"港区",0)
	p.display_panel(7,-6,N,"公共",1)
	p.display_panel(8,-1,S,"家属",2)
	p.bank(5.418,-.894,S,4,"comms_rack",.248)
	p.bank(10.166,-3.113,E,6,"comms_rack",.227)
	p.plot(7.642,-3.536,12.,"卫星短波",3)
	p.plot(7.647,-4.387,189.,"家属转接",1)
	p.desk(5.67,-2.938,88.,"短波  /  1",0)
	p.desk(5.676,-2.146,93.,"短波  /  2",2)
	p.desk(9.117,-1.138,177.,"船队  /  3",3)
	p.seats(5.998,-5.824,N,3)
	p.seats(8.27,-1.246,S)
	p.things([["cart",6.884,-2.761,19.],["relay_post",5.911,-4.226],["surge_post",5.611,-4.409],
		["powerdrum",9.866,-6.032,-11.],["gen_bus",10.237,-5.346,-90.],["seat",8.271,-4.336,104.],
		["headphones",9.319,-1.174,64.,.815],["radio",9.238,-1.009,39.,.821],
		["writing",6.863,-2.183,22.],["seat",6.884,-1.874,-114.],
		["mug",6.661,-2.129,39.,.775],["comms_rack",10.104,-1.471,-90.]])
	p.mark_sign("远程接头",5,-10,W,"CABLE",3.097,2.739)
	p.mark_sign("潜器驾驶",10,-10,E,"H-42    DEEP",3.167,2.712)
	p.mark_sign("隔声廊",5,-7,W,"MONITOR",3.344,2.586)
	p.display_panel(10,-12,E,"电缆端面",1)
	p.display_panel(10,-9,E,"机械爪",3)
	p.display_panel(10,-8,E,"弯折限位",2)
	p.seats(7.172,-11.841,N,4)
	for x in [6.238,7.181,8.17,9.117]:
		p.thing("seat",x,-11.473,187.)
		p.fixture(x,-11.676,"cyan",.674,1.726,5.427)
	p.thing("foundry/reel_box",6.761,-9.111,14.,.775,.881,{"collision":false})
	p.things([["comms_rack",4.816,-7.086,90.],["comms_rack",4.812,-7.329,90.],["writing",6.756,-9.123,11.],["cart",6.157,-9.211,31.],
		["powerdrum",5.187,-10.694,39.],["cable_bin",5.694,-11.695,8.],["powerdrum",5.802,-11.124,17.],
		["triangle",5.713,-10.266,38.],["writing",7.277,-9.124,189.],["seat",7.247,-9.438,34.],
		["radio",7.424,-9.158,163.,.774],["cart",9.514,-8.817,31.],["headphones",7.121,-9.055,147.,.776],
		["powerdrum",9.991,-7.441,41.],["seat",8.224,-9.615,2.]])
	p.plot(8.834,-9.999,167.,"海床裂口",2)
	p.desk(7.726,-7.362,-167.,"待命   /   2",3)
	p.desk(6.794,-7.36,177.,"接头自检",1)
	for z in [-11.263,-9.137,-7.682,-5.381,-3.581,-1.327]:
		p.light_strip(5.686,z,3,Vector2(1.959,.0),"work" if z< -6. else "warm",3.77,1.796,7.658)
		p.cabling(5.,z,E,6,5.53)
	p.horizon("station_hab",21.046,-31.064,-.968,47.)
	p.horizon("yard_crane",-8.627,-32.286,-21.693,-77.)
	p.horizon("tower_relay",2.748,-31.722,-4.833,-53.)

static func _letters(p:Deck)->void:
	p.readout("relief",-10.119,8.816,.774,"二十七号格","收发处  /  失物登记","一件深蓝色毛衣，证明人说袖子上有一块白漆。第三天有两个潜水员来领，两件工服袖口竟然都有白漆。\n\n把毛衣平铺在柜台上，两人各抓一头。姐姐先笑了。\n\n两个人的名字都记在二十七号格。",E)
	p.readout("stripe",6.507,6.638,.783,"北纬七十二度","工程档案  /  潜水钟大修","橘色钟罩上的 72° N 是旧站的资产牌。拖来长明的时候，船东要求磨掉，贡纳没舍得。\n\n他在那座站干了十八年，说再磨一道，漆就不够厚了。订来的新牌一直搁在吊具间里，到今天还没拆封。",S)
	p.readout("hiss",-4.899,-1.359,.778,"磁粉","录音员  /  留给接班人","两条轨共用一卷带。橘线记调度，蓝线接家里的电话。\n\n有人问能不能把两次停顿剪掉，说这样听起来更像一份完整的报告。\n\n我答应了，交上去一份副本。原带没剪。",E)
	p.readout("night_duty",.156,-7.537,.774,"旁听权限","隔声廊  /  值班便条","孩子睡前等着听爸爸说晚安，线路却一直占着。\n\n我把话筒留给她，请她在桌上敲两下。对面敲了两下回来。此后他们每晚都这样报平安。\n\n值班守则说，转接后应该立即退出。我在门口多站了一会儿。",N)
	p.readout("listens",6.894,-2.231,.774,"天线借条","短波台  /  红隼号","借出天线时间六十秒，抵押物是一本没有封面的填字册，一串旧钥匙。\n\n艾达说她可以用六十秒找到一条船。我让她在这里签字，她把填字册剩下的空全填上了。",S)

static func _sort(p:Deck)->void:
	p.unit("spider",-3.838,8.878,W,"","card")
	p.unit("wisp",-.876,7.983,S,"","card")
	p.unit("cutter",1.834,9.227,W,"","card")
	p.unit("sentry",3.254,6.639,S,"","card")
	p.unit("spider",-1.263,7.081,S,"","card")
	p.unit("wisp",5.904,7.315,W,"","open_24")
	p.unit("sentry",9.347,9.357,N,"","open_24")
	p.unit("spider",7.054,8.227,W,"","open_24")
	p.unit("wisp",6.984,3.761,S,"","index")
	p.unit("sentry",6.896,1.437,S,"","index")
	p.unit("wisp",8.813,2.142,W,"","index")
	p.unit("spider",8.264,4.431,S,"","index")
	p.unit("cutter",3.356,2.312,E,"","seal")
	p.unit("spider",.347,1.226,E,"","seal")
	p.unit("wisp",-2.377,1.84,E,"","seal")
	p.unit("sentry",-4.264,1.142,E,"","seal")
	p.unit("wisp",-2.336,4.217,N,"","seal")
	p.unit("spider",-3.971,3.442,S,"","holes")
	p.unit("loader",-6.851,4.254,E,"sort","holes")
	p.unit("wisp",-9.664,2.68,E,"sort","holes")
	p.unit("cutter",-9.157,3.231,S,"sort","holes")
	p.unit("sentry",-9.231,.696,S,"","erase")
	p.unit("sentry",-9.778,-3.334,S,"","erase")
	p.unit("wisp",-9.116,-2.118,S,"","erase")
	p.unit("spider",-6.361,-4.538,W,"","erase")
	p.unit("cutter",-6.733,-6.767,S,"","erase")
	p.unit("wisp",-8.242,-7.413,E,"","erase")
	p.unit("spider",-8.027,-5.038,W,"","erase")
