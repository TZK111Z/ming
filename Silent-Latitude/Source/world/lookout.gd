extends RefCounted
## Two independent clearances. A private message gives the catering route, an open transmission retires tower two.
const Deck=preload("layout.gd")
const N:=Deck.N
const S:=Deck.S
const W:=Deck.W
const E:=Deck.E

static func nightwatch() -> Deck:
	var p:=Deck.new("nightwatch","封锁区","天亮之前")
	p.index=28
	p.preset="midnight"
	p.climate="shelf"
	p.weather_scale=1.216
	p.encounters.sea_level=-2.371
	p.bay("fore","四号浮台","deck",-16,12,-5,16,{"floor":"floor_drain"})
	p.bay("gate","守夜间","office",-4,12,0,16,{"height":5.397,"floor":"floor_ops","tint":"warm","wall":"wall_hab"})
	p.bay("court","冷藏箱堆场","deck",-16,1,0,11,{"floor":"floor_grate"})
	p.bay("pantry","卸货台","warehouse",1,12,5,16,{"height":7.857,"wall":"wall_rib","floor":"floor_grate","tint":"sodium"})
	p.bay("galley","配餐间","cabins",1,5,5,11,{"height":5.266,"floor":"floor_drain","tint":"warm","wall":"wall_hab"})
	p.bay("night","夜班餐室","office",1,1,5,4,{"height":4.557,"floor":"floor_lab","tint":"warm","wall":"wall_hab"})
	p.bay("decon","消毒间","lab",1,-3,5,0,{"height":5.047,"floor":"floor_drain","tint":"clean","wall":"wall_lab"})
	p.bay("receive","入区检查站","lab",-9,-3,0,0,{"height":5.937,"floor":"floor_lab","tint":"cyan","relight":"admit","standby":.34})
	p.bay("row","进气过滤室","pump",-16,-3,-10,0,{"height":7.416,"floor":"floor_mesh","relight":"dry","standby":.412,"tint":"sodium"})
	p.bay("reserve","储气罐区","deck",-16,-14,-5,-4,{"floor":"floor_drain"})
	p.bay("dryers","干燥塔列","deck",-4,-14,5,-4,{"floor":"floor_grate"})
	p.bay("lock","气体分析室","lab",-16,-19,-9,-15,{"height":6.416,"floor":"floor_ops","tint":"clean","relight":"dry","standby":.563})
	p.bay("scrub","吸收塔大厅","warehouse",-8,-19,0,-15,{"height":13.827,"floor":"floor_grate","tint":"cold","wall":"wall_rib","relight":"compound","standby":.466})
	p.bay("control","调压舱监控室","control",1,-19,5,-15,{"height":6.414,"floor":"floor_ops","tint":"work","wall":"wall_lab","relight":"blind","standby":.317})
	p.start(-15.614,14.21,E)
	p.link(-16,12,N,12,"rail")
	p.link(-5,-14,E,11)
	p.passage("checkpoint",-5,14,E)
	p.passage("front",-3,12,N,"permit")
	p.passage("foyer",0,15,E,"permit")
	p.passage("maildoor",3,12,N,"archive/private",{"locked":"送餐门密码已交给乘员家属","label":"送餐通道"})
	p.passage("return",1,7,W,"admit",{"locked":"请先通过入区检查"})
	p.passage("bread",4,5,N)
	p.passage("breakfast",2,1,N)
	p.passage("side",1,-1,W,"archive/private",{"locked":"仅限送餐通道内部进入"})
	p.passage("quarantine",-6,0,S,"permit")
	p.passage("quarantine_b",-1,0,S,"permit")
	p.passage("process",-9,-2,W,"admit")
	p.passage("north",-14,-3,N,"dry")
	p.passage("north_b",-7,-3,N,"dry")
	p.passage("access",0,-3,N,"isolate")
	p.passage("air",-11,-14,N,"bypass")
	p.passage("air_b",-15,-14,N,"bypass")
	p.passage("liquid",-9,-18,E,"tester")
	p.passage("liquid_b",-9,-15,E,"tester")
	p.passage("yard_b",-4,-15,S,"compound")
	p.passage("yard_a",-1,-15,S,"compound")
	p.passage("cabin",3,-14,N,"isolate")
	p.passage("scrub_in",0,-17,E,"isolate")
	p.view(-4,12,W,2,"wall_glazed")
	p.view(-4,15,W,2,"wall_glazed")
	p.view(-2,12,N,3,"wall_bridge")
	p.view(-4,16,S,3,"wall_window")
	p.view(-9,0,S,3,"wall_bridge")
	p.view(-5,0,S,4,"wall_window")
	p.view(1,1,W,3,"wall_glazed")
	p.view(5,6,E,4,"wall_medic")
	p.view(5,-2,E,2,"wall_bridge")
	p.view(-16,-3,W,4,"wall_hvac")
	p.view(-16,-19,W,3,"wall_medic")
	p.view(-13,-15,S,2,"wall_bridge")
	p.view(-8,-19,N,9,"wall_window")
	p.view(1,-15,S,2,"wall_bridge")
	p.view(4,-15,S,2,"wall_bridge")
	p.view(5,-19,E,3,"wall_bridge")
	p.winter(["court","reserve","dryers"],36.9,"isolate",true)
	p.supply("kit",-14.563,13.745,W,"补充船上带来的诱饵","从红隼号的储备箱拿走声诱饵。探照塔会跟踪落地的诱饵，尽量把它扔到远离你的一侧。",[49,9,6,2,3,2])
	p.mandate("permit","key","取走夜班的通行牌",0,13,E,"穿过灯束，进入守夜间","关掉头灯，借货箱遮挡，或对准探照灯发出声呐。塔底的保险盒也能打坏。浮台东头的守夜间里有通行牌。",{"plate":"值守   /   四号"})
	p.mandate("admit","panel","核对封锁区的名单",-7,-3,N,"进入堆场北面的检查站","去堆场北边有蓝色灯带的入口。守夜间旁边还有一条送餐通道，家属知道密码。",{"puzzle":"identity","data":{"code":"0057","note":"核对实际撤离人数，使用四位数字。六十三套救生服中有六套只装了配重。"},"plate":"实到人数","reward":"57 名已撤离   /   6 名仍在作业区"})
	p.mandate("dry","valve","接通备用进气口",-16,-1,W,"恢复调压舱的进气","进西侧的过滤室，找到新风管背后的红色手轮。关闭被海水淹过的进气口，换到备用管。",p.mechanism("hydro",4,61267,{"plate":"过滤   /   备用","reward":"备用进气口打开   /   罐区门禁解除"}))
	p.survey("tanks","测量三个储气罐的余量","出北门，在球罐旁边找到三根测量柱。比较供气表，记下哪一根是空管。",5.718,[
		[-13.726,-6.697,1.562,"西南罐","12.4 MPa   /   供气",.775],
		[-11.548,-11.483,1.562,"西北罐","0.0 MPa   /   隔离",.01],
		[-6.427,-8.434,1.562,"东罐","13.3 MPa   /   供气",.809]])
	p.mandate("bypass","valve","关闭西北空罐",-13,-14,N,"在总管上隔离空罐","西北罐压力已归零。到气体分析室门外找到红色手轮，把那条支管从供气回路断开。",{"plate":"隔离   /   B","reward":"余量充足   /   需要重新检查混合气","duration":1.76})
	p.mandate("tester","panel","送检储气罐样本",-16,-18,W,"打开气体分析仪","进北面的分析室。送检供气样本，重新校准仪器。",p.mechanism("echo",4,488724,{"plate":"GA–9   /   样本","reward":"气体合格   /   再生回路停转"}))
	p.supply("spares",-9.821,-15.446,N,"领取两块新滤芯","东南角的便携箱里还有没用过的二氧化碳吸收剂。带着它们进东面的大厅。",[50,14,7,2,3,2])
	p.task("defend","阻止回收机搬走吸收塔","把正在拆活性床的自动机赶出大厅。尽量利用两座吸收塔分隔它们。",{"kind":"defeat","group":"beds"})
	p.on_wall("new_a","switch","更换西床滤芯",-7,-19,N,{"plate":"活性床   /   A","duration":1.49,"reward":"西床接回了回路"})
	p.on_wall("new_b","switch","更换东床滤芯",0,-15,S,{"plate":"活性床   /   B","duration":1.49,"reward":"东床接回了回路"})
	p.group_task("compound","换好两块滤芯","在大厅北墙和南墙找到开口的滤筒。把两块新滤芯都装上去，完成后穿过南门。",["new_a","new_b"],{"award":1})
	p.mandate("isolate","panel","接上干燥塔",3,-4,S,"重建回风循环","到干燥塔列的东南角，在送餐间的北墙外侧接回电源。留意头顶的五号灯。",p.mechanism("feed",4,133733,{"plate":"干燥   /   再生","reward":"回风正常   /   监控室解锁"}))
	p.mandate("blind","switch","切断探照塔回路",5,-16,E,"关闭封锁区警戒","从四号塔和五号塔之间向北，进入有玻璃窗的监控室。把东墙上的值守钥匙拧到本地。",{"plate":"警戒   /   本地"},{"after":"station_winter_5"})
	p.mandate("lungs","panel","启动调压舱",4,-19,N,"给调压舱充气","在监控室北墙查看调压舱的供气表，打开通往旋转接头的管线。",p.mechanism("pressure",5,318247,{"plate":"H–6   /   气路","reward":"六席待命   /   等待带压连接"}))
	p.mandate("transfer","elevator","下降到转运廊",1,-19,N,"下楼检查带压转运廊","控制台左侧的升降梯通往转运廊。潜水钟还在井下，先把走廊两端接通。")
	_towers(p)
	_wharf(p)
	_freight(p)
	_hut(p)
	_dining(p)
	_filters(p)
	_battery(p)
	_plant(p)
	_north(p)
	_cold_room(p)
	_papers(p)
	_squads(p)
	return p.finish()

static func _towers(p:Deck)->void:
	p.encounters.watch=[]
	for spec in [[-5.749,15.771,W,19.607,-.344,.447,15.83,2.286],
		[-9.657,1.487,S,22.331,.084,.853,13.311,.77],
		[-1.033,6.273,W,22.217,.036,.775,12.613,1.326],
		[-15.675,-10.782,E,23.557,-.253,.688,11.677,3.587],
		[4.283,-5.065,W,26.479,-.529,.614,14.779,5.382]]:
		var x:float=spec[0]
		var z:float=spec[1]
		var face:Vector2i=spec[2]
		var id:int=p.encounters.watch.size()+1
		p.encounters.watch.append({"id":id,"p":p.point_at(x,z),"yaw":Deck.yaw_facing(face),"range_m":spec[3],"bias":spec[4],"arc":spec[5],"period":spec[6],"phase":spec[7]})
		p.thing("sl_fixture",x,z,rad_to_deg(Deck.yaw_facing(face)),.0,1.,{"span":Vector3(3.238,6.825,2.552),"offset":Vector3(0.,.0,-.124)})
		p.device("breaker"+str(id),"target","切断探照塔 %02d"%id,x,z,face,{"manual":false,"focus":Vector3(-.565,1.198,1.491),"fixture":true,"hit_center":Vector3(-.286,1.371,1.365),"hit_size":Vector3(1.353,1.749,.316)})
		p.fixture(x+face.x*.658,z+face.y*.658,"sodium",.841,2.25,3.869)

static func _wharf(p:Deck)->void:
	p.setpieces.append({"type":"boat","key":"rescue_boat","id":"tender","p":Vector3(-69.817,-2.371,56.818),"yaw":PI})
	p.setpieces.append({"type":"boat","key":"rescue_buoy","id":"buoy","p":Vector3(-86.417,-2.371,66.742),"yaw":.774})
	p.setpieces.append({"type":"boat","key":"work_rib","id":"patrol","p":Vector3(-69.842,-2.371,-15.026),"yaw":-.316})
	p.setpieces.append({"type":"field","p":Vector3(-89.276,-2.371,18.619),"count":42,"length":39.,"width":17.})
	p.horizon("ore_works",-33.058,-31.376,.423,-77.)
	p.horizon("yard_crane",-7.481,35.735,2.56,179.)
	p.horizon("tower_relay",26.716,23.362,.618,103.)
	p.horizon("station_hab",23.873,-9.622,2.124,-117.)
	p.horizon("ore_works",9.561,-38.968,1.519,33.)
	p.turbine(-35.511,9.37,119.,1.1)
	p.turbine(-45.621,17.22,121.,1.)
	p.antenna("beacon",-1.6,13.281,-20.,"permit",74.,"blind",146.,false,.584,5.41)
	p.mark_sign("守夜间",-5,13,E,"GUARD  04",3.116,2.362)
	p.mark_sign("堆场入口",-5,15,E,"COLD  STORE",3.165,2.433)
	p.setpieces.append({"type":"high","p":p.point_at(-16.078,11.973),"yaw":-2.166,"light":true})
	p.setpieces.append({"type":"high","p":p.point_at(-16.178,-7.187),"yaw":2.514,"light":true})
	p.things([["mooring_bitts",-16.21,15.882,-90.],["mooring_bitts",-16.225,12.883,-90.],["hose_hub",-16.146,12.297,90.],
		["cable_bin",-15.461,12.178,3.],["weather_rack",-14.183,12.137,1.],["transit",-14.477,12.403,7.],["cart",-14.732,12.561,28.],
		["transit",-14.468,12.412,-7.,.884],["webbing",-14.49,12.398,13.,1.767],["transit",-14.164,13.711,4.],
		["duffel",-14.153,13.692,21.,.886],["transit",-14.637,15.62,74.],["transit",-14.262,15.677,1.],
		["barrel",-15.072,15.733,47.],["pressure",-15.288,15.823,33.],["hose_hub",-15.714,16.172,180.],
		["cable_bin",-13.585,16.074,180.],["iso_blue",-12.161,13.164,-8.],["transit",-12.397,12.584,-7.],
		["barrel",-12.909,12.634,-8.],["pressure",-13.246,12.701,13.],["powerdrum",-11.487,12.468,4.],
		["transit",-11.042,12.517,-6.],["weather_rack",-10.978,11.806,.0],
		["roadblock",-13.318,14.976,-72.],["rations",-13.11,14.572,17.],
		["iso_red",-10.126,15.697,177.],["barrel",-11.233,15.631],["powerdrum",-11.253,15.114,84.],
		["freight",-9.788,15.172,-6.],["cart",-9.217,14.958,-37.],["transit",-9.124,16.079,16.],
		["weather_rack",-8.132,16.214,178.],["transit",-7.956,15.932,171.],["powerdrum",-7.372,15.929,-27.],
		["iso_blue",-8.116,12.962,7.],["transit",-8.243,13.472,8.],["pressure",-9.108,12.824],["barrel",-9.224,12.529],
		["powerdrum",-7.504,12.215,.0],["weather_rack",-8.372,11.79,1.],["transit",-6.948,13.012,7.],
		["pressure",-6.585,12.941,17.],["roadblock",-6.662,12.328,91.],["transit",-6.291,11.891],
		["weather_rack",-4.931,12.146,270.],["barrel",-4.914,13.086],["cart",-5.287,12.681,224.]])
	p.parts("raft",-14.238,15.674,2,.894)
	p.kit_box("spoolbox",-9.099,12.156,W,0)
	p.heater(-7.431,15.171,E,5.537)
	p.pole(-14.411,13.006,3.194,"warm")
	p.pole(-13.724,15.768,3.683,"clean")
	p.pole(-10.325,12.366,2.783,"sodium",2.224,1.119,5.364)
	p.pole(-8.778,15.147,3.639,"cold",3.018,1.188,5.425)
	p.pole(-5.72,13.649,3.28,"warm")
	p.hang(Vector3(-14.411,3.138,13.006),Vector3(-10.325,2.766,12.366),.934,.029)
	p.hang(Vector3(-10.325,2.766,12.366),Vector3(-5.72,3.218,13.649),.877,.03)
	p.hang(Vector3(-13.724,3.647,15.768),Vector3(-8.778,3.596,15.147),1.163,.031)
	p.emit_steam(-5.066,16.189,3.679,Vector3(-4.061,3.311,.773),.81,.105)

static func _freight(p:Deck)->void:
	p.mark_sign("入区检查",-5,1,N,"QUARANTINE",3.351,2.579)
	p.mark_sign("气样分析",-2,1,N,"GAS  CONTROL",3.152,2.737)
	p.mark_sign("送餐入口",0,8,E,"NIGHT   SHIFT",3.145,2.466)
	p.mark_sign("守夜间",-2,11,S,"PILOT  04",3.114,2.448)
	p.mark_sign("入区检查",-7,1,N,"QUARANTINE",3.346,2.617)
	p.light_strip(-6.71,.963,3,Vector2(.71,.0),"blue",3.457,1.563,6.623)
	p.light_strip(-1.541,.952,3,Vector2(.556,.0),"blue",3.419,1.517,6.427)
	p.heater(-11.574,8.813,E,6.194)
	p.heater(-4.613,6.392,W,5.279)
	p.heater(-8.093,1.054,S,5.991)
	p.screenwall(-16.145,2.012,W,4)
	p.screenwall(-16.155,8.065,W,3)
	# The heaviest boxes face the sea. Their upper tiers break the direct sight
	# line from station two, leaving a much darker northern route round the end.
	for r in [[-14.581,9.417,180.,3],[-14.615,8.591,.0,2],[-12.453,10.293,-3.,2],[-14.594,1.563,1.,2],
		[-13.638,4.761,91.,2],[-12.72,4.724,90.,3],[-10.415,8.711,91.,2],[-9.448,8.624,91.,1],[-9.353,4.675,-4.,1],
		[-7.179,8.656,90.,1],[-5.752,4.081,9.,1],[-3.338,8.586,12.,2],[-2.418,3.247,90.,1],[-.448,10.816,4.,1]]:
		var x:float=r[0]
		var z:float=r[1]
		for j in r[3]:
			p.thing("iso_red" if posmod(roundi(x*10.)+j,3)==1 else "iso_blue",x,z,r[2],j*2.558,1.,{"collision":true})
	p.park("carrier",-12.047,7.061,W)
	p.park("carrier_b",-15.493,3.487,S)
	p.davit(-15.811,6.77,90.,"permit",38.,.55,1.33)
	p.things([["mooring_bitts",-16.209,6.027,90.],["powerdrum",-15.33,6.133,43.],["transit",-15.25,6.562,6.],["pressure",-14.849,6.391],
		["barrel",-14.671,6.543,16.],["transit",-14.539,7.119,-8.],["transit",-14.578,7.109,-27.,.89],
		["cart",-15.672,7.516,245.],["barrel",-12.467,2.546,5.],["transit",-12.179,2.257,4.],
		["transit",-11.773,2.207,-4.],["transit",-11.717,2.207,13.,.883],["weather_rack",-11.374,.882,1.],
		["barrel",-11.046,1.438],["pressure",-10.792,1.303],["powerdrum",-10.643,1.742,4.],
		["freight",-12.073,4.304,6.],["cart",-12.067,4.936,24.],["freight",-12.17,5.52,124.],
		["transit",-10.255,4.817,19.],["transit",-10.238,4.818,8.,.891],["pressure",-9.915,5.193],
		["roadblock",-11.961,3.457,-74.],["cable_bin",-14.48,10.869,2.],["pressure",-13.778,10.762],
		["roadblock",-10.545,10.343,83.],["transit",-9.917,10.471,3.],["freight",-8.932,10.934,-4.],
		["transit",-8.688,8.335,-11.],["transit",-8.762,8.356,.0,.891],["barrel",-8.273,8.524],
		["transit",-7.109,7.494,15.],["freight",-7.065,9.741,22.],["powerdrum",-6.462,9.799,87.],
		["weather_rack",-6.847,10.891,.0],["cart",-6.137,10.845,241.],["hose_hub",-7.671,10.772],
		["roadblock",-5.536,9.023,-71.],["pressure",-5.846,7.364],["barrel",-6.155,7.477],["powerdrum",-6.022,7.735,32.],
		["cable_vault",-3.276,6.105,91.],["hose_hub",-3.581,6.967,-14.],["transit",-2.811,6.928,-7.],
		["transit",-3.976,8.976,13.],["barrel",-3.977,9.289],["pressure",-3.689,9.413],["transit",-2.271,8.484,17.],
		["transit",-1.816,8.525,-2.],["transit",-1.864,8.514,16.,.89],["powerdrum",-1.171,8.692,-92.],
		["weather_rack",.146,8.421,90.],["freight",-.266,8.253,-11.],["cart",-.437,8.643,84.],
		["barrel",-3.618,10.997],["pressure",-4.413,10.927],["transit",-4.022,10.953,-14.],
		["transit",-3.972,10.982,5.,.882],["freight",-1.869,10.837,11.],["weather_rack",.084,3.526,-91.],
		["cart",-.261,3.683,13.],["pressure",-.395,4.094],["transit",-2.143,4.338,7.],["powerdrum",-2.554,4.489,81.],
		["transit",-2.257,2.211,-21.],["barrel",-2.719,2.247],["weather_rack",-3.721,.949,1.],["hose_hub",-3.924,1.271,17.],
		["roadblock",-3.558,3.183,-89.],["pressure",-4.084,4.361],["transit",-4.552,4.451,9.],
		["transit",-6.256,4.576,-15.],["barrel",-6.789,4.287],["powerdrum",-7.636,3.88,12.],["cart",-7.552,4.573,67.]])
	p.parts("fork",-10.263,4.824,2,1.768)
	p.workshop("mobile",-12.811,7.714,S,2)
	p.kit_box("haul",-8.456,5.411,S,1)
	p.kit_box("bottle",-3.754,1.898,S,0)
	p.parts("fit",-1.862,8.498,1,1.785)
	p.pole(-13.893,9.91,3.884,"warm",3.659)
	p.pole(-10.883,7.507,3.41,"clean",2.778)
	p.pole(-11.712,2.982,3.277,"warm",2.811)
	p.pole(-7.437,9.869,3.676,"cold",3.23)
	p.pole(-4.216,7.921,3.031,"warm",2.613)
	p.pole(-6.884,4.704,3.613,"cold",3.114)
	p.pole(-1.593,9.836,3.227,"work",2.977)
	p.pole(-2.979,3.938,3.6,"sodium",2.819)
	p.pole(-3.12,10.741,3.474,"warm",2.838)
	p.pole(-10.158,5.626,3.054,"work",2.697)
	p.emit_steam(-6.918,.803,5.636,Vector3(-4.154,4.072,.543),1.732,.146)
	p.emit_steam(-15.687,2.156,3.607,Vector3(-3.537,2.86,.541),1.148,.136)
	p.emit_steam(-3.363,6.184,4.716,Vector3(-3.236,1.557,.557),.814,.114)
	p.hang(Vector3(-13.893,3.864,9.91),Vector3(-10.883,3.361,7.507),.869,.033)
	p.hang(Vector3(-10.883,3.361,7.507),Vector3(-11.712,3.237,2.982),1.121,.027)
	p.hang(Vector3(-4.216,2.997,7.921),Vector3(-6.884,3.553,4.704),.607,.021)
	p.hang(Vector3(-6.884,3.553,4.704),Vector3(-2.979,3.549,3.938),.723,.029)

static func _hut(p:Deck)->void:
	p.desk(-2.922,13.213,179.,"巡更   /   04",1)
	p.desk(-2.225,13.227,178.,"航道封锁",2,false)
	p.plot(-.673,15.718,180.,"北岸浮台   /   末班",2)
	p.workshop("quartermaster",-.011,16.153,N,2)
	p.seats(-4.169,15.242,W,2)
	p.bank(-1.619,16.147,S,2,"locker",.287)
	p.hooks(-1.976,16.34,S,1)
	p.hooks(-2.373,16.34,S,0)
	p.hooks(-3.836,16.34,S,1)
	p.bank(-1.381,11.949,N,5,"locker",.282,1)
	p.display_panel(0,14,E,"塔位校验",2)
	p.display_panel(-4,13,W,"北向警戒",1)
	p.mark_sign("堆场",-4,12,N,"COLD   LOT")
	p.mark_sign("夜宵",0,16,E,"GALLEY   06")
	p.mark_sign("浮台",-4,15,W,"KESTREL")
	p.light_strip(-3.451,15.317,3,Vector2(.77,0.),"warm",2.832,1.154,5.135)
	p.cabling(-4.027,12.36,E,5,4.794)
	p.cabling(-3.175,16.018,E,4,4.372)
	p.things([["mug",-3.221,15.84,17.,.779],["seat",-3.164,15.542,24.],["thermos",-3.866,15.988,211.],
		["coffee",-2.142,13.197,181.,.811],["headphones",-2.667,13.294,44.,.813],["seat",-3.727,12.247,85.],
		["terminal_row",-1.636,13.081,-94.],["cart",-3.814,13.438,27.],["transit",-3.928,13.128,4.],
		["medkit",-3.89,13.115,-17.,.887],["triangle",-.314,12.564,234.],["powerdrum",-1.179,14.666,24.],
		["transit",-1.742,14.783,-5.],["transit",-1.753,14.801,7.,.889],["radio",-1.738,14.793,-24.,1.782]])
	p.kit_box("signal_box",-.743,12.733,W,1)
	p.parts("dusk",-3.697,12.681,1)
	p.thing("evidence_camera",-3.647,12.606,27.)
	p.fixture(-3.317,15.137,"warm",1.148,2.318,4.535)
	p.fixture(-1.777,13.958,"work",1.246,3.386,5.081)

static func _dining(p:Deck)->void:
	p.mark_sign("夜间送餐",2,12,N,"HOT   MEALS")
	p.mark_sign("通行证",1,16,W,"WATCH")
	p.display_panel(4,12,N,"送餐门禁",2)
	p.light_strip(1.493,12.764,3,Vector2(1.307,.0),"sodium",3.136,1.513,6.769)
	p.bank(1.021,12.066,N,4,"sample_fridge",.491)
	p.series(5.246,12.333,E,5,"records_shelf",.647)
	p.series(2.349,16.252,S,5,"records_shelf",.659)
	p.things([["transit",.997,13.823,76.],["barrel",.961,13.517,81.],["transit",1.327,13.983,24.],
		["duffel",1.337,13.997,-61.,.884],["transit",2.087,13.453,1.],["freight",2.111,13.997,4.],
		["freight",2.481,14.031,-4.],["rations",2.108,13.437,4.,.887],["rations",1.893,13.474,-2.,.0],
		["barrel",2.466,13.655,75.],["powerdrum",3.677,13.546,27.],["transit",4.163,13.311,7.],
		["cart",4.327,13.597,133.],["cable_bin",4.319,14.034,94.],["freight",3.632,14.823,-4.],
		["freight",3.988,14.864,-5.],["transit",2.639,15.633,-8.],["cooler",2.995,15.618,7.],["cooler",3.309,15.592,11.],
		["rations",3.018,15.62,32.,.779],["cart",5.011,15.585,41.],["weather_rack",5.123,15.997,173.]])
	p.kit_box("supplies",1.459,15.991,N,2)
	p.parts("mail",4.169,13.311,1,.891)
	p.mark_sign("配餐",1,11,S,"KITCHEN")
	p.mark_sign("夜班用餐",3,5,N,"NIGHT  SHIFT")
	p.mark_sign("送餐",1,8,W,"SIDE   DOOR")
	p.bank(5.175,5.573,E,11,"galley",.516)
	p.bank(1.106,5.114,N,5,"galley",.513)
	p.bank(.83,7.817,W,6,"sample_fridge",.455)
	p.bank(3.637,11.196,S,4,"sample_fridge",.429)
	p.things([["galley",2.018,10.294,-90.],["galley",2.018,9.777,-90.],["galley",2.018,9.26,-90.],["galley",2.018,8.743,-90.],
		["galley",3.932,10.319,90.],["galley",3.932,9.802,90.],["galley",3.932,9.285,90.],["galley",3.932,8.768,90.],
		["galley",2.127,6.474,-2.],["galley",2.648,6.483,-1.],["galley",3.171,6.487,1.],["galley",3.69,6.486,.0],
		["cart",4.444,7.047,11.],["cart",2.101,7.82,83.],["transit",1.867,7.998,-32.],["rations",1.851,7.967,17.,.891],
		["rations",3.986,10.743,-61.],["rations",4.235,10.743,77.],["rations",4.217,10.517,-27.],
		["rations",4.022,10.749,72.,.502],["duffel",1.053,10.783,257.],["cart",2.428,10.856,237.]])
	p.light_strip(2.937,6.425,4,Vector2(.0,1.314),"warm",3.075,1.429,6.381)
	p.hooks(1.427,11.336,S)
	p.hooks(1.871,11.341,S,1)
	p.cabling(4.738,5.139,S,7,4.477)
	p.cabling(2.412,5.037,S,7,4.758)
	p.meals(1.621,3.65,87.,1)
	p.meals(2.879,3.639,90.,0)
	p.meals(4.154,3.649,89.,2)
	p.meals(3.544,2.031,5.,1)
	p.meals(4.608,2.044,-6.,3)
	p.seats(2.871,.872,N,4)
	p.bank(5.248,2.899,E,3,"galley",.515)
	p.bank(.793,1.052,W,2,"galley",.523)
	p.display_panel(3,1,N,"零点班   /   6 人",2)
	p.mark_sign("洗消",1,1,N,"WASH")
	p.light_strip(1.223,2.269,3,Vector2(1.441,.0),"warm",2.476,1.744,5.723)
	p.fixture(1.417,2.432,"clean",1.11,2.457,3.381)
	p.things([["seat",1.032,2.051,-27.],["duffel",1.848,2.639,36.],["tray",1.314,2.522,74.,.779],
		["mug",1.281,2.303,139.,.78],["thermos",1.326,2.539,-37.,.787],["cart",4.829,1.169,-77.]])
	p.shower(5.243,-.138,270.)
	p.shower(5.24,-.647,270.)
	p.shower(5.233,-1.172,270.)
	p.shower(5.231,-1.681,270.)
	p.bank(2.635,.252,S,6)
	p.ward_row(2.564,-3.057,N,2,1,true,1.37)
	p.bank(.818,-3.019,W,4)
	p.things([["rinse_table",3.678,-.793,178.],["medkit",3.676,-.824,-32.,.763],["screen",3.739,-1.721,.0],
		["surgical",1.36,-3.038,-9.],["oxygen",1.714,-2.976,-8.],["ivstand",4.089,-1.217,26.]])
	p.mark_sign("入区检查",1,0,W,"EXIT")
	p.kit_box("decon_masks",1.557,-2.277,E,1)

static func _filters(p:Deck)->void:
	p.bank(-9.149,-3.107,N,6,"locker",.279,2)
	p.desk(-6.092,-2.887,2.,"实到人次   /   57",2)
	p.desk(-5.397,-2.94,.0,"拒绝   /   06",2,false)
	p.display_panel(-6,-3,N,"通行记录  58",1,1.98)
	p.display_panel(-8,0,S,"排队位置",1)
	p.bank(-4.357,-3.109,N,3,"sample_fridge",.441)
	p.bank(-.299,-3.082,N,2,"locker",.281)
	p.seats(-4.722,-.063,S,4)
	p.seats(-8.151,-.764,W,2)
	p.service(-6.638,-1.217,179.,"出入登记",2)
	p.service(-3.264,-1.276,179.,"通行检查",1)
	p.thing("terminal_row",-4.871,-1.347,181.)
	p.hooks(.322,-2.397,E,1)
	p.hooks(.332,-1.744,E,0)
	p.mark_sign("过滤室",-9,-1,W,"INTAKE")
	p.mark_sign("送餐门",0,0,E,"CATERING")
	p.mark_sign("储气区",-8,-3,N,"STORAGE   A")
	p.light_strip(-8.218,-2.273,5,Vector2(1.638,.0),"work",3.462,1.371,6.421)
	p.cabling(-8.139,-2.717,E,9,5.245)
	p.cabling(-8.322,-.226,E,9,5.016)
	p.things([["cart",-8.833,-.324,7.],["transit",-8.328,-.167,5.],["openbag",-8.342,-.167,24.,.897],
		["headphones",-5.923,-2.862,17.,.817],["evidence_camera",-7.653,-2.813,-10.],
		["screen",-7.068,-.957,91.],["seat",-6.513,-1.541,3.],["terminal_row",-5.413,-1.308,178.],
		["terminal_row",-4.269,-1.339,182.],["seat",-3.387,-1.545,31.],["screen",-2.819,-1.139,91.],
		["transit",-2.296,-2.991,-3.],["transit",-2.326,-2.981,3.,.887],["barrel",-2.351,-2.636],
		["coffee",-1.936,-2.902,-7.,.777],["seat",-1.758,-2.653,193.],["cart",-.983,-3.016,11.],
		["cooler",-.738,-2.121,-8.],["medkit",-.711,-2.122,19.,.783]])
	p.kit_box("air_sample",-2.107,-.126,N,1)
	p.conduit(-15.782,.021,E,5,true,1.064)
	p.conduit(-15.729,.325,E,5,false,.937)
	p.conduit(-10.141,-.117,W,3,false,2.831)
	p.conduit(-10.822,-2.884,W,3,true,1.061)
	p.conduit(-14.681,-2.948,W,3,false,.368)
	p.pillars([[-14.881,-1.801],[-12.767,-1.014]],7.427,.64)
	p.service(-15.576,-2.551,-28.,"进气切换",1)
	p.light_strip(-15.849,-1.381,5,Vector2(1.363,.0),"sodium",4.566,1.397,5.011)
	p.steam("seep",-12,0,S,7.911,"dry",.437,"admit")
	p.things([["pump_skid",-13.868,-1.526,89.],["pump_skid",-11.262,-1.04,183.],
		["index_winder",-10.529,-2.887,2.],["barrel",-10.326,-.499],["transit",-10.586,-.123,8.],
		["pressure",-12.231,-2.322],["barrel",-12.521,-2.191],["cart",-12.327,-1.878,47.],
		["pressure",-13.124,-1.336],["barrel",-13.169,-1.124],["powerdrum",-14.876,-.561,93.],
		["transit",-15.737,-.318,181.],["hose_hub",-16.175,-2.292,92.],["cart",-15.482,-1.426,17.]])
	p.parts("drawer",-10.576,-.119,2,.893)
	p.emit_steam(-12.876,-1.87,2.479,Vector3(.539,2.198,.672),.717,.19)
	p.mark_sign("储气罐",-15,-3,N,"RESERVE")

static func _battery(p:Deck)->void:
	var tanks:=[[-12.431,-6.276,90.],[-11.437,-12.797,.0],[-6.691,-9.679,-10.]]
	for row in tanks:
		var x:float=row[0]
		var z:float=row[1]
		p.thing("breathing_sphere",x,z,row[2])
		p.fixture(x,z,"sodium",.777,10.645,3.897)
		p.emit_steam(x+.11,z-.066,10.397,Vector3(-3.127,2.867,.871),.986,.094)
		p.fixture(x+.376,z+1.126,"clean",1.63,1.947,5.191)
	p.monitor_post(-13.726,-6.697,W,"A")
	p.monitor_post(-11.548,-11.483,S,"B")
	p.monitor_post(-6.427,-8.434,S,"C")
	p.mark_sign("气体分析",-12,-14,N,"TEST   BAY",3.138,2.539)
	p.mark_sign("气体分析",-14,-14,N,"TEST   BAY",3.134,2.605)
	p.mark_sign("过滤室",-15,-4,S,"INTAKE  04",3.23,2.564)
	p.mark_sign("入区检查",-8,-4,S,"CREW   57",3.138,2.622)
	p.hang(Vector3(-12.438,9.349,-6.573),Vector3(-6.708,9.349,-9.984),1.316,.047)
	p.hang(Vector3(-11.458,9.387,-13.109),Vector3(-6.701,9.349,-9.984),1.528,.041)
	p.hang(Vector3(-11.458,9.387,-13.109),Vector3(-12.438,9.349,-6.573),1.768,.041)
	p.hang(Vector3(-12.438,9.268,-6.573),Vector3(-6.708,9.268,-9.984),1.527,.033)
	p.hang(Vector3(-11.458,9.299,-13.109),Vector3(-6.701,9.268,-9.984),1.761,.039)
	p.conduit(-15.78,-4.627,N,5,true,.23)
	p.conduit(-16.128,-4.615,N,5,false,.412)
	p.conduit(-10.189,-4.328,N,4,false,.338)
	p.conduit(-9.858,-4.307,N,4,true,.596)
	p.conduit(-8.864,-10.856,N,4,false,.371)
	p.conduit(-9.277,-10.85,N,4,true,.587)
	p.conduit(-5.387,-3.943,N,4,true,.031)
	p.conduit(-5.696,-3.949,N,4,false,.432)
	p.light_strip(-15.859,-9.23,5,Vector2(2.12,.0),"blue",.41,.397,4.837)
	p.steam("frost_a",-16,-9,W,8.544,"bypass",.317,"dry")
	p.steam("frost_b",-9,-4,S,7.067,"bypass",.718,"dry")
	p.heater(-14.721,-8.076,E,5.972)
	p.heater(-9.473,-8.671,W,6.614)
	p.heater(-5.828,-12.636,W,5.429)
	p.things([["weather_rack",-13.113,-4.066,.0],["powerdrum",-12.487,-4.146,27.],["powerdrum",-12.083,-4.087,-24.],
		["cart",-14.937,-4.679,-36.],["pressure",-15.217,-4.478,3.],["freight",-15.181,-5.116,-3.],
		["transit",-15.146,-7.686,4.],["transit",-15.136,-7.676,14.,.896],["pressure",-14.641,-7.672,93.],
		["weather_rack",-14.993,-8.447,-4.],["cable_bin",-14.138,-8.283,8.],["barrel",-13.685,-8.097],
		["pipe_burst",-12.563,-8.337,-87.],["cable_bin",-10.869,-8.772,83.],["barrel",-10.613,-9.375],
		["barrel",-10.967,-9.411],["pressure",-10.58,-9.072],["transit",-9.143,-8.672,-8.],["transit",-8.855,-8.668,6.],
		["weather_rack",-14.011,-12.958,3.],["barrel",-14.419,-12.667],["cart",-14.218,-12.317,28.],
		["pressure",-14.527,-12.404],["transit",-15.765,-12.193,4.],["freight",-15.814,-12.732,8.],
		["transit",-12.533,-13.983,1.],["cart",-13.679,-13.322,44.],["weather_rack",-8.672,-4.192,1.],
		["transit",-8.596,-4.543,-4.],["pressure",-8.226,-4.592],["powerdrum",-7.902,-5.041,-22.],
		["roadblock",-7.266,-6.911,7.],["barrel",-7.673,-6.587],["freight",-5.273,-8.872,7.],
		["cart",-5.373,-9.387,62.],["transit",-5.068,-9.343,6.],["pressure",-5.147,-10.312],
		["cable_bin",-5.721,-11.719,-4.],["weather_rack",-5.377,-12.634,97.],["barrel",-6.347,-12.47],
		["barrel",-6.582,-12.573],["pressure",-6.401,-12.213],["transit",-6.939,-12.522,6.],
		["powerdrum",-6.324,-13.87,37.],["powerdrum",-6.728,-13.833,-31.],["weather_rack",-6.747,-14.178,-4.]])
	p.pole(-15.226,-6.14,3.41,"sodium",2.734)
	p.pole(-11.295,-7.119,3.276,"work",2.713)
	p.pole(-8.673,-5.817,3.121,"cyan",2.76)
	p.pole(-5.472,-7.244,3.683,"warm",3.116)
	p.pole(-13.412,-11.531,3.014,"work",2.398)
	p.pole(-15.727,-13.763,3.122,"blue",2.797)
	p.pole(-12.366,-13.767,2.912,"warm",2.413)
	p.pole(-7.377,-11.974,3.151,"clean",2.726)
	p.pole(-5.063,-10.945,3.133,"sodium",2.681)
	p.kit_box("regulator",-10.917,-11.114,S,0)
	p.kit_box("tanktools",-8.949,-5.378,E,1)
	p.parts("chain",-8.829,-8.677,1,.887)
	p.emit_steam(-12.403,-8.338,2.474,Vector3(-3.173,2.146,.661),1.216,.172)
	p.emit_steam(-6.155,-13.84,4.676,Vector3(-5.681,3.197,.155),1.37,.129)

static func _plant(p:Deck)->void:
	for row in [[-2.763,-11.896,-11.],[-2.757,-9.014,-10.],[-2.755,-6.188,-14.],[1.172,-11.842,141.],[1.166,-9.054,157.],[1.152,-6.163,147.]]:
		var x:float=row[0]
		var z:float=row[1]
		p.thing("drying_tower",x,z,row[2])
		p.emit_steam(x,z,10.46,Vector3(-3.872,3.39,.644),.84,.118)
		p.fixture(x+.198,z+.165,"sodium",1.61,8.931,6.137)
	for x in [-2.763,1.154]:
		p.hang(Vector3(x,9.76,-11.896),Vector3(x,9.76,-9.034),.561,.061)
		p.hang(Vector3(x,9.76,-9.041),Vector3(x,9.76,-6.226),.512,.063)
	for z in [-11.896,-9.034,-6.183]:
		p.hang(Vector3(-2.763,8.347,z),Vector3(1.154,8.347,z),.85,.033)
		p.hang(Vector3(-2.763,8.177,z),Vector3(1.154,8.177,z),1.071,.03)
	p.mark_sign("监控室",2,-14,N,"H-6   PANEL",3.211,2.627)
	p.mark_sign("吸收塔",-3,-14,N,"SCRUBBER",3.126,2.638)
	p.mark_sign("干燥塔",2,-4,S,"DRYER   C",3.178,2.646)
	p.conduit(4.923,-8.273,N,6,true,.472)
	p.conduit(4.583,-8.327,N,6,false,.374)
	p.conduit(2.001,-11.73,S,4,false,.54)
	p.conduit(-3.597,-11.786,S,4,true,.528)
	p.heater(-2.416,-13.631,E,5.761)
	p.heater(.257,-6.644,W,6.276)
	p.heater(4.139,-10.474,W,6.187)
	p.pole(-3.542,-5.593,3.161,"work",2.661)
	p.pole(-2.099,-9.772,3.876,"sodium",3.176)
	p.pole(-3.374,-13.637,3.417,"blue",2.938)
	p.pole(.337,-12.653,3.183,"clean",2.581)
	p.pole(2.756,-13.74,3.736,"warm",3.127)
	p.pole(3.949,-9.483,3.438,"cold",2.634)
	p.pole(.304,-4.992,3.241,"work",2.876)
	p.pole(2.583,-4.626,2.666,"warm",2.431)
	p.steam("drying",-4,-12,W,8.136,"isolate",.235,"compound")
	p.steam("drying_b",5,-7,E,9.417,"isolate",.735,"compound")
	p.things([["transit",-2.067,-13.868,3.],["barrel",-2.788,-13.535],["pressure",-3.168,-13.426],
		["cart",-2.008,-12.821,73.],["pressure",-1.774,-12.39,17.],["cable_bin",-3.599,-7.712,19.],
		["transit",-3.786,-6.334,-8.],["transit",-3.728,-6.308,3.,.884],["roadblock",-2.117,-7.609,87.],
		["weather_rack",-2.763,-4.116,-3.],["barrel",-2.187,-4.412],["powerdrum",-2.594,-4.409,94.],
		["transit",-.775,-4.192,15.],["barrel",-.614,-4.576],["weather_rack",1.299,-4.036,-5.],["pressure",1.718,-4.419],
		["pressure",2.019,-4.481],["powerdrum",1.372,-4.614,-4.],["cart",.582,-4.424,117.],
		["weather_rack",.677,-10.686,27.],["cart",.163,-10.117,27.],["transit",-.071,-10.667,-17.],
		["roadblock",.47,-8.486,81.],["pressure",.311,-7.818],["transit",2.049,-6.327,8.],
		["weather_rack",2.482,-5.754,87.],["cable_bin",2.583,-6.737,82.],["barrel",4.704,-6.568],["pressure",4.722,-7.619],
		["transit",4.037,-8.531,-8.],["barrel",4.013,-8.113],["powerdrum",3.982,-8.941,89.],["transit",3.977,-11.08,-7.],
		["weather_rack",4.389,-13.729,-7.],["cart",3.826,-13.49,-43.],["powerdrum",4.434,-13.274,-19.],["pressure",4.856,-13.399]])
	p.kit_box("drier",.127,-11.717,W,1)
	p.parts("driercoil",-3.724,-6.327,2,1.775)
	p.emit_steam(5.114,-7.816,3.34,Vector3(-4.116,2.957,.916),.742,.137)

static func _north(p:Deck)->void:
	p.mark_sign("吸收塔",-9,-17,E,"SCRUBBER")
	p.mark_sign("吸收塔",-9,-16,E,"SCRUBBER")
	p.mark_sign("储气罐",-12,-15,S,"GAS   BANK")
	p.mark_sign("液氮",-16,-17,W,"N2   /   04")
	p.air(-16.176,-16.154,90.)
	p.air(-14.947,-19.183,.0)
	p.bank(-13.638,-19.149,N,3,"sample_fridge",.456)
	p.bank(-10.661,-19.162,N,6)
	p.seats(-14.046,-14.812,S,3)
	p.seats(-13.827,-16.037,N,3)
	p.plot(-10.714,-17.223,-76.,"气密性   /   074",1)
	p.desk(-13.251,-17.681,2.,"A–C  气样",1)
	p.desk(-12.576,-17.671,2.,"GA–9",2,false)
	p.workshop("chlorine",-15.626,-19.085,S,2)
	p.display_panel(-14,-19,N,"气体分析",1,2.342)
	p.display_panel(-9,-16,E,"H  /  06",1,1.713)
	p.cabling(-15.772,-18.994,E,7,5.816)
	p.cabling(-15.815,-18.689,E,7,5.794)
	p.light_strip(-15.736,-17.97,5,Vector2(1.412,.0),"clean",4.176,1.297,5.083)
	p.light_strip(-14.166,-15.283,3,Vector2(2.168,.0),"warm",2.917,1.371,4.736)
	p.things([["mug",-12.259,-18.939,7.,.784],["seat",-12.072,-18.682,212.],["stretcher",-15.941,-14.981,91.],
		["cart",-13.973,-18.429,266.],["ivstand",-13.798,-18.613,-29.],["chart",-12.381,-17.638,11.,.814],
		["transit",-14.423,-17.194,-8.],["cooler",-14.727,-17.186,2.],["oxygen",-14.816,-16.984,23.],
		["medkit",-14.397,-17.191,33.,.886],["cooler",-11.438,-17.631,4.],["cooler",-11.419,-17.625,-12.,.788],
		["screen",-11.983,-16.559,87.],["cart",-12.406,-16.446,84.],["surgical",-10.157,-15.028,181.],
		["transit",-10.196,-15.522,8.],["freight",-9.879,-14.872,13.],["cart",-9.138,-16.981,83.],
		["terminal_row",-9.176,-17.438,269.],["cooler",-9.231,-16.038,16.],["transit",-9.239,-15.772,3.]])
	p.parts("scope",-10.202,-15.523,2,.886)
	p.kit_box("sealant",-14.344,-16.43,E,1)
	p.thing("twin_bed",-6.372,-17.046,3.)
	p.thing("twin_bed",-2.148,-16.623,179.)
	p.thing("drying_tower",-4.073,-17.993,96.)
	p.hoist(-6.429,-17.059,7.,12.569,10.627,"new_a",1.711)
	p.hoist(-2.177,-16.631,179.,12.578,10.594,"new_b",1.744)
	p.pillars([[-7.911,-16.633],[-5.091,-18.634],[-3.057,-15.184],[-.159,-18.921]],13.747,.714)
	p.fret(-8.,-17.728,E,9,12.926,.643)
	p.fret(-8.,-15.972,E,9,12.957,.672)
	p.conduit(-2.717,-18.963,E,4,false,1.247)
	p.conduit(-2.691,-19.267,E,4,true,1.473)
	p.conduit(-7.846,-14.941,E,3,true,.947)
	p.conduit(-7.832,-14.681,E,3,false,.716)
	p.gas_bank(-7.841,-19.038,N,1)
	p.light_strip(-7.648,-18.317,4,Vector2(2.157,.0),"cold",6.199,1.863,8.677)
	p.light_strip(-6.791,-16.192,4,Vector2(2.118,.0),"work",3.353,1.583,6.162)
	p.fixture(-6.38,-17.912,"warm",2.223,8.337,7.516)
	p.fixture(-2.271,-15.929,"sodium",2.114,8.127,7.344)
	p.emit_steam(-6.843,-16.569,7.966,Vector3(.61,2.873,.819),.787,.089)
	p.emit_steam(-1.854,-17.318,7.811,Vector3(.56,2.629,-.544),.821,.113)
	p.mark_sign("调压舱",0,-18,E,"H-6  /  HAB")
	p.mark_sign("塔列",-3,-15,S,"EAST   YARD")
	p.mark_sign("活性床 A",-6,-19,N,"ADSORPTION")
	p.mark_sign("活性床 B",0,-16,E,"ADSORPTION")
	p.mark_sign("送检",-8,-17,W,"ANA   09")
	p.things([["powerdrum",-7.776,-17.471,3.],["pressure",-7.713,-17.173,23.],["barrel",-7.458,-17.132],
		["transit",-5.552,-18.916,6.],["pressure",-5.057,-18.019],["powerdrum",-5.33,-15.223,23.],
		["cart",-5.328,-16.328,9.],["freight",-3.746,-16.45,17.],["transit",-3.835,-16.013,5.],
		["pressure",-2.724,-17.778],["barrel",-2.49,-17.692],["powerdrum",-1.04,-17.898,-73.],
		["weather_rack",-.681,-18.418,17.],["pressure",-.758,-15.832,63.],["transit",-.394,-15.821,6.]])
	p.kit_box("scrub_pack",-5.776,-18.323,S,1)
	p.parts("pellet",-3.831,-16.025,1,.894)

static func _cold_room(p:Deck)->void:
	p.light_strip(1.466,-16.04,3,Vector2(1.736,.0),"warm",2.417,1.531,5.933)
	p.light_strip(1.33,-18.33,3,Vector2(1.79,.0),"work",3.211,1.376,5.313)
	p.mark_sign("转运廊",2,-19,N,"TRANSFER")
	p.mark_sign("本地控制",5,-15,E,"ISOLATE")
	p.mark_sign("吸收塔",1,-18,W,"SCRUBBER")
	p.display_panel(5,-17,E,"生命支持",1)
	p.display_panel(5,-18,E,"回风   /   再生",1)
	p.display_panel(3,-19,N,"六席待命",2)
	p.display_panel(1,-16,W,"风速   /   29",2)
	p.desk(1.113,-15.369,177.,"T–01   /   T–02",1,false)
	p.desk(1.812,-15.37,179.,"T–03   /   T–04",1)
	p.plot(2.787,-17.181,17.,"H–6 调压舱",1)
	p.service(3.726,-17.675,-17.,"管路压力",1)
	p.service(2.112,-18.147,63.,"呼吸支持",1)
	p.air(5.165,-18.905,-90.)
	p.bank(.879,-16.121,W,3)
	p.seats(5.021,-17.928,E,3)
	p.hooks(3.718,-14.649,S)
	p.things([["duffel",1.289,-16.174,27.],["coffee",1.956,-15.39,183.,.819],["terminal_row",1.114,-18.791,97.],
		["transit",2.142,-16.702,-23.],["medkit",2.114,-16.683,-27.,.884],["seat",3.733,-17.431,136.],
		["seat",4.136,-15.274,-33.],["mug",4.362,-15.024,-21.,.778],["cart",4.816,-15.223,74.],
		["headphones",1.118,-15.394,73.,.813]])
	p.kit_box("locker_06",3.611,-15.223,N,2)
	p.cabling(3.892,-19.074,S,5,5.761)
	p.cabling(4.224,-19.055,S,5,5.814)

static func _papers(p:Deck)->void:
	p.thing("writing",-3.327,15.817,180.)
	p.readout("signals",-3.366,15.823,.778,"校灯","值守交接   /   新来的看一眼","灯扫到甲板边缘，先把自己的头灯拧灭。橘色保险盒在塔的正面。要是检修机又来拧走扶手，朝灯头打个声呐脉冲，趁它重启换班。\n\n讲到这里，昨晚有人问我是不是演过间谍。我说我演过码头上扛煤气瓶的那个。",N)
	p.thing("writing",1.293,2.407,90.)
	p.readout("supper",1.302,2.42,.778,"零点过五分","夜班送餐单   /   伊内斯的笔迹","六人份。照例要一个素的。费恩说自己不会晕，拿了两盒。\n\n有一只勺子留在钟里了，请别算丢失，明早一起交。\n\n单子下方，配餐员又添了一行。\n\n饭放回了保温柜。什么时候都能来。",E)
	p.thing("writing",-1.821,-2.897,0.)
	p.readout("transfer_sheet",-1.814,-2.893,.779,"交班格","入区检查站   /   旧值班表","以前走送餐通道的人要在表里签名。后来改成只刷卡，夜里拿面包也会被记成一次正式交班。\n\n上个月我值过最长的一班，持续了整整十六秒。",S)
	p.thing("writing",-12.138,-18.924,0.)
	p.readout("scissors",-12.115,-18.911,.775,"剪刀","气体分析室   /   失物招领","三号送检箱内夹了一把红柄小剪子。马利克领回去，说每次带女儿剪纸，自己总把这把落在袖袋里。\n\n他把手伸到窗前比划了一只兔子。等他换好衣服出来，我才告诉他，兔子的耳朵忘了剪。",S)
	p.thing("writing",4.247,-15.008,180.)
	p.readout("guideline",4.26,-15.034,.775,"反着写","调压舱监控室   /   随手记","教新来的把名字反着写在透明胶带上，贴到窗玻璃内侧。这样站在外面的人一抬头就能叫对你的名字。\n\n耿岳的字写得最清楚。霍尔特问其他人能不能也这样写。耿岳把笔递给他，等他试。",N)

static func _squads(p:Deck)->void:
	p.unit("wisp",-5.288,12.641,W,"gate","alarm1")
	p.unit("spider",-7.891,15.82,W,"gate","alarm1")
	p.unit("wisp",-15.263,6.953,E,"lot","alarm2")
	p.unit("loader",-12.627,2.368,S,"lot","alarm2")
	p.unit("cutter",-.198,9.723,W,"yard","alarm3")
	p.unit("spider",-1.26,3.21,W,"yard","alarm3")
	p.unit("wisp",-12.76,-.511,E,"dust","admit",[[-11.513,-1.786],[-15.311,-2.691]])
	p.unit("wisp",-15.233,-13.624,S,"tanks","alarm4")
	p.unit("sentry",-8.34,-12.941,S,"tanks","alarm4")
	p.unit("cutter",-7.882,-5.268,W,"tanks","alarm4")
	p.unit("spider",-5.499,-15.634,W,"beds","spares")
	p.unit("loader",-3.974,-18.57,W,"beds","spares",[[-3.895,-15.34],[-1.148,-15.561],[-.478,-18.639]])
	p.unit("bulwark",-.62,-17.331,W,"beds","spares")
	p.unit("sentry",3.857,-12.014,S,"last","alarm5")
	p.unit("spider",.058,-4.116,N,"last","alarm5")
	p.unit("wisp",-3.711,-10.681,E,"last","alarm5")
