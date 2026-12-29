extends RefCounted
## H42 bathymetric survey and intervention manifest. Metres, +Y up.
## A station's pose is the keel datum BEFORE the arm is deployed.
const U=Vector3.UP
const F=Vector3.BACK
const L=Vector3.RIGHT
const X_MIN:=-72
const Z_MIN:=-40
const NX:=145
const DEPTH:={"roadstead":8.,"array":44.,"belly":71.,"umbilical":102.,"suture":125.,"crown":151.}
const AIR:=0
const POWER:=1
const ELLIPSOID:=0
const BOX:=1
const HOLE:=2
const TUBE:=3
const LOAD:=4
const EARTH:=5
const PIPE:=6
const BELL_APPROACH:=Vector3(.0,1.305,-4.041)
const BELL_CONNECT:=Vector3(.0,1.305,-3.201)
const GRAB_PIN:=Vector3(.167,.22,1.407)
const CUT_POINT:=Vector3(-.162,.213,1.377)
const EYE:=Vector3(.0,.46,.0)
var id:String
var datum:=.0
var seed_id:=0
var z_end:=0
var nz:=0
var terrain:=PackedFloat32Array()
var ceilings:=PackedFloat32Array()
var channel:Array=[]
var stations:Array[Dictionary]=[]
var dressing:Array[Dictionary]=[]
var geology:Array[Dictionary]=[]
var beds:Array=[]
var obstacles:Array=[]
var bins:Dictionary={}
var leads:Array=[]
var curtains:Array=[]
var structures:Array=[]
var vents:Array=[]
var overhead:Array=[]
var drills:Array=[]
var markers:Array=[]
var records:Array=[]
var shelf:Array=[]
var vaults:Array=[]
var pulse_sites:Array=[]
var current_areas:Array=[]
var bell:=Vector3.INF
var dark:=false
var random:=RandomNumberGenerator.new()
var ceiling_ice:=false
var dock_choice:=-1
var handoff:=-1
var discharge:=-1
var entry_bearing:=.0
var fog_tint:Color
var water_tint:Color
var sun_color:Color
var ambient:=.0
var vis_m:=.0

func create(sector:String)->void:
	id=sector
	datum=DEPTH[id]
	seed_id=int(datum*239.+931.)
	random.seed=seed_id
	match id:
		"roadstead":_roadstead()
		"array":_array()
		"belly":_belly()
		"umbilical":_umbilical()
		"suture":_suture()
		"crown":_crown()
	z_end=ceili(stations.back().p.z)+40
	nz=z_end-Z_MIN+1
	entry_bearing=atan2(stations[0].p.x,stations[0].p.z)
	_place_stations()
	_grade()
	_debris()
	_cables()
	_register()

func _water(fog:String,sky:String,sun:String,fill:float,reach:float)->void:
	fog_tint=Color(fog)
	water_tint=Color(sky)
	sun_color=Color(sun)
	ambient=fill
	vis_m=reach

func _point(kind:String,p:Vector3,title:String,text:String,verb:String,
		face:=.0,opts:Dictionary={})->void:
	var source:=Vector3.ZERO if stations.is_empty() else Vector3(stations.back().p)
	var yaw:=deg_to_rad(face)
	var bends:Array=opts.get("via",[]).duplicate()
	var auto:bool=kind in ["listen","echo","pass","choice"]
	if not auto and kind not in ["signal","clip"]:
		var d:float=p.distance_to(source)
		bends.append(p-Basis(U,yaw)*F*minf(d*.4,7.2))
	var station:Dictionary={
		"k":kind,"p":p,"title":title,"note":text,"verb":verb,"yaw":yaw,
		"i":stations.size(),"via":bends,"ring":false,"beat":"","after":"","tag":"",
		"radius":(8. if kind=="listen" else 10. if kind=="echo" else 2.3 if kind=="pass" else 6. if kind=="choice" else 3.5),
		"bench":"","duration":.0,"cam":-.34,"scan":auto,"dial":false,"target":.0,
		"valid":0,"n":0,"socket":false,"keep":false,"ring_w":2.7,
		"visual":kind,"hint":"","action":"","snap":.0,"sweep":0,"locked":false,
		"pad":0.,"start_beat":"","high":false,"nudge":0.,"line":""
	}
	match kind:
		"bearing":station.merge({"dial":true,"cam":.073,"bench":"mast","action":"inspect","duration":1.02},true)
		"tune","valve":station.merge({"dial":true,"bench":"lock","action":"inspect","duration":1.02,"cam":-.237},true)
		"cut":station.merge({"duration":2.36,"action":"cut","bench":"net","cam":-.433},true)
		"collect":station.merge({"duration":2.65,"action":"grab","bench":"frame","cam":-.404},true);handoff=stations.size()
		"unload":station.merge({"duration":1.72,"action":"release","bench":"frame","cam":-.404},true);discharge=stations.size()
		"pair":station.merge({"duration":2.46,"action":"inspect","bench":"lead","cam":-.346,"n":2},true)
		"clip":station.merge({"duration":1.35,"action":"guide","bench":"tow","cam":-.273},true)
		"port":station.merge({"duration":3.94,"action":"dock","bench":"bell","cam":-.246,"socket":true},true)
		"signal":station.merge({"dial":true,"cam":-.099,"action":"docked","duration":.0,"keep":true,"locked":true},true)
		"release":station.merge({"duration":2.22,"action":"inspect","bench":"lock","cam":-.321},true)
		"choice":dock_choice=stations.size()
	station.merge(opts,true)
	stations.append(station)

func choose(shadow:bool)->void:
	dark=shadow
	if dock_choice<0:return
	var i:=dock_choice+1
	var d:Dictionary=stations[i]
	# Both paths exist in the same scene. A dark approach uses the
	# reflective chevrons on the opposite side of the stranded bell.
	d.p=Vector3(18.,-32.,271.) if shadow else Vector3(.0,-32.,270.)
	d.via=([Vector3(9.2,-31.,260.)] if shadow else [])
	d.title="沿背光面接近" if shadow else "检查明缆"
	d.note="示廓灯照向黄黑条。沿左侧的反光带绕到潜水钟背面。" if shadow else "从亮着灯的缆绳上方穿过，定位湿插口。"
	d.verb="复核背光侧通道" if shadow else "扫描纠缠物"
	d.hint="背面标识已确认" if shadow else "前方绳缆已排除"
	stations[i]=d
	stations[i+1].via=([Vector3(12.,-32.8,278.),Vector3(8.,-33.,282.)] if shadow else [Vector3(4.,-32.8,278.),Vector3(8.,-33.,282.)])

func _bed(p:Vector3,r:float,width:=2.55)->void:
	beds.append([p,r,width])

func _flow(center:Vector3,radius:float,force:Vector3,cycle:float)->void:
	current_areas.append([center,radius,force,cycle])

func _arch(p:Vector3,yaw:=.0,key:="mine_hoops")->void:
	var y:=deg_to_rad(yaw)
	var wreck:=key=="wreck_breach"
	var h:=4.1527 if wreck else 6.624
	var base:=p+EYE-U*h
	var length:=8.04 if wreck else 5.94
	_bed(base,6.6 if wreck else 5.7,4.)
	_fixture(key,base if wreck else p+EYE,y)
	_obstacle(HOLE,p+EYE,Vector3(6.46,2.803,length),y)
	if wreck:_obstacle(BOX,base+Basis(U,y)*Vector3(-1.,10.86,-2.),Vector3(3.85,2.55,2.74),y)
	structures.append([key,p+EYE,y])

func _sight(p:Vector3,resource:="abyss_marker",yaw:=.0)->void:
	var y:=deg_to_rad(yaw)
	var info:Dictionary={
		"abyss_marker":[Vector3(.0,1.047,.0),Vector3(.94,1.14,.931)],
		"wreck_anchor":[Vector3(.47,1.04,.26),Vector3(2.17,1.19,2.86)],
		"wreck_plate":[Vector3(.0,1.98,.0),Vector3(3.84,1.985,.84)],
		"bent_gantry":[Vector3(.0,1.73,.0),Vector3(4.32,1.7,1.61)],
		"cable_vault":[Vector3(.0,2.29,.0),Vector3(2.43,2.29,1.981)],
		"battery_bank":[Vector3(.0,2.34,.0),Vector3(3.96,2.47,1.912)],
		"bottom_tap":[Vector3(.28,1.51,.0),Vector3(1.63,1.59,1.96)],
		"smoker_spur":[Vector3(.0,1.73,.0),Vector3(1.53,2.01,1.34)],
		"black_smoker":[Vector3(.0,4.13,.0),Vector3(5.04,4.91,3.55)]
	}
	_fixture(resource,p,y)
	if info.has(resource):
		var c:Vector3=info[resource][0]
		var extent:Vector3=info[resource][1]
		_obstacle(ELLIPSOID if resource in ["smoker_spur","black_smoker","wreck_anchor"] else BOX,p+Basis(U,y)*c,extent,y)
		_bed(p,maxf(extent.x,extent.z),3.8)

func _vent(p:Vector3,high:=true,yaw:=.0)->void:
	var basis:=Basis(U,deg_to_rad(yaw))
	_sight(p,"black_smoker" if high else "smoker_spur",yaw)
	var jets:=[Vector3(-.731,9.252,.424),Vector3(2.054,6.342,-.710),Vector3(-2.83,4.587,1.151)] if high else [Vector3(.0,3.65,.0)]
	for i in jets.size():
		vents.append([p+basis*jets[i],1.0 if high and i==0 else .63 if high else .51,random.randf_range(.1,6.28)])
	_flow(p+U*(12. if high else 6.),8.,Vector3(.186,.63 if high else .31,-.152),2.9)

func _record(p:Vector3,head:String,body:String,key:="wreck_anchor",turn:=.0)->void:
	_sight(p,key,turn)
	records.append({"p":p+U*1.56,"title":head,"body":body,"key":key,"i":records.size()})

func _spot(base:Vector3)->void:
	_bed(base,3.2)
	_fixture("tower_truss",base,.0)
	_obstacle(BOX,base+U*4.,Vector3(2.,4.,2.))

func _fixture(name0:String,p:Vector3,yaw:=.0,resize:=Vector3.ONE)->void:
	dressing.append({"key":name0,"tf":Transform3D(Basis(U,yaw).scaled_local(resize),p)})

func _obstacle(kind:int,p:Vector3,r:Vector3,yaw:=.0,release:=-1,severity:=.8)->void:
	obstacles.append([kind,p,r,Basis(U,yaw),release,severity])

func _block(p:Vector3,radii:Vector3,yaw:=.0,skin:="basalt",collision:=true)->void:
	var y:=deg_to_rad(yaw)
	geology.append({"p":p,"r":radii,"yaw":y,"skin":skin,"n":random.randi_range(0,5)})
	if collision:_obstacle(ELLIPSOID,p,radii*.978,y,-1,1. if skin=="ice" else .82)

func _drill(base:Vector3,yaw:float,release:int,spin:=1.)->void:
	var a:=deg_to_rad(yaw)
	var frame:=Basis(U,a)
	_fixture("abyss_drill",base,a)
	_bed(base,8.3,5.)
	_obstacle(BOX,base+frame*Vector3(.0,3.95,-2.11),Vector3(6.75,4.45,3.91),a,-1,1.18)
	_obstacle(BOX,base+frame*Vector3(.0,11.96,2.95),Vector3(2.17,6.16,2.33),a,-1,1.02)
	drills.append([base+frame*Vector3(.0,8.912,3.75),a,release,spin])

func _pile(base:Vector3,yaw:=.0,levels:=3)->void:
	var rot:=Basis(U,yaw)
	_bed(base,4.5,3.)
	for n in levels:
		_fixture("pile_frame",base+U*float(n*8),yaw)
	_obstacle(BOX,base+U*float(levels*4),Vector3(3.66,float(levels*4),3.66),yaw,-1,1.1)
	for side in [-1.,1.]:
		_fixture("beam",base+rot*Vector3(2.*side,8.*levels,.0),yaw)

func _crane(p:Vector3,amplitude:float,cycle:float,seed_phase:float,release:=-1)->void:
	overhead.append([p,amplitude,cycle,seed_phase,release])

func _grid(base:Vector3,yaw:=.0)->void:
	var theta:=deg_to_rad(yaw)
	var b:=Basis(U,theta)
	_sight(base,"battery_bank",yaw)
	_fixture("bottom_cable",base+b*F*6.,theta)
	_sight(base+b*F*12.,"cable_vault",yaw)
	for i in [4.,8.]:_bed(base+b*F*i,2.1)



func _roadstead()->void:
	ceiling_ice=true
	_water("24586a","76b8c2","bce8ff",.515,43.)
	channel=[[-32,-1,-11],[0,0,-9],[25,3,-9],[54,-13,-12],[78,-11,-17],[108,14,-20],
		[132,18,-28],[162,-13,-24],[202,-22,-31],[233,4,-36],[282,18,-41],[310,15,-49]]
	_point("listen",Vector3(2.,-3.,26.),"定位橙色浮标","沿浮标链下潜，在八米内发出声呐脉冲。","读取浮标编号",
		.0,{"visual":"buoy","start_beat":"h42_launch","hint":"末次应答来自北岸渔场","after":"h42_floats"})
	_point("cut",Vector3(-14.,-6.,56.),"剪开废弃的网纲","靠近网眼下的黑色粗绳，用剪钳切开。","剪断黑色网纲",
		-8.,{"hint":"网纲已经松开","tag":"破网口"})
	_point("echo",Vector3(-12.,-13.,82.),"从悬冰下面穿过","看见蓝色冰脊就下潜，扫描冰底的反射器。","辨认冰底反射",
		.0,{"via":[Vector3(-13.,-11.,72.)],"visual":"ice","hint":"水深足够，右方有旧输送环"})
	_point("pass",Vector3(15.,-19.,119.),"穿过输送环","沿环内黄灯通过，保持艇身贴近中线。","记录断面",
		.0,{"via":[Vector3(11.,-16.,100.),Vector3(15.,-19.,110.)],"ring":true,"hint":"收到机械计时声","after":"h42_ring"})
	_point("listen",Vector3(-16.,-18.,166.),"找出被拖走的声标","渔船的拖网带着声标滚下斜坡。扫描锚爪旁的拖痕。","检查拖痕",
		.0,{"via":[Vector3(15.,-19.,130.),Vector3(-3.,-19.,145.)],"visual":"anchor","hint":"信号在礁石背后"})
	_point("collect",Vector3(-23.,-26.,202.),"取回求救声标","对准小匣顶部的提销，用左爪把它提起来。","夹住声标",
		4.,{"hint":"已夹紧。别让声标碰到底。","tag":"声标在手","after":"h42_pinger"})
	_point("echo",Vector3(4.,-29.,235.),"穿越横流","看侧流指针修正航向。把接收站从岩壁回声里分出来。","识别接收站",
		.0,{"via":[Vector3(-12.,-27.,221.)],"visual":"relay","hint":"找到有电的底座"})
	_point("unload",Vector3(18.,-35.,279.),"交给海底转接站","沿双芯电缆找到接收槽，把声标压入弹片。","放下声标",
		.0,{"hint":"水听器已经收到时标","after":"h42_clock"})
	_arch(Vector3(15.,-19.,119.))
	_block(Vector3(-.4,-.67,37.),Vector3(5.,8.,5.),-14.,"ice")
	_block(Vector3(-16.,-.9,78.),Vector3(13.,9.36,6.),32.,"ice")
	_block(Vector3(-2.,.32,86.),Vector3(8.2,8.8,4.1),-47.,"ice")
	_block(Vector3(4.,-18.,106.),Vector3(5.8,8.6,7.62),5.)
	_block(Vector3(-26.,-15.,153.),Vector3(7.34,12.1,13.5),23.)
	_block(Vector3(-13.,-27.,188.),Vector3(6.2,12.3,5.52),-28.)
	_block(Vector3(2.,-37.,213.),Vector3(9.4,14.8,6.34),-35.)
	_grid(Vector3(22.,-37.,290.),180.)
	_sight(Vector3(-35.,-28.,201.),"wreck_plate",-22.)
	_flow(Vector3(-14.,-5.,52.),17.,Vector3(-.228,.0,.03),3.6)
	_flow(Vector3(-5.,-29.,232.),28.,Vector3(.56,-.177,-.052),2.7)
	_record(Vector3(9.,-9.,19.),"旧锚印","锚爪上的刻线记着渔汛，从三月一直排到十月。")
	_record(Vector3(-.8,-24.,165.),"船名板","剥落的漆下又有一层字，原来的船名是“小雪”。","wreck_plate",34.)
	_record(Vector3(-33.,-31.,215.),"冻住的铰链","固定浮标的铰链断在两处，钢丝在裂口磨出一道亮痕。","bent_gantry",-51.)

func _array()->void:
	_water("174758","478397","9ad5f4",.422,48.)
	channel=[[-25,1,-7],[0,0,-8],[47,-13,-16],[88,10,-21],[118,29,-22],[147,11,-26],
		[176,-17,-26],[205,-25,-27],[241,-8,-30],[277,6,-33],[312,12,-39]]
	_point("listen",Vector3(-4.,-3.,23.),"拾取校时信号","扫一下黄色小声标。低沉长音来自钻机，找三个间隔很短的脉冲。","读取基准信号",
		.0,{"visual":"marker","start_beat":"h42_array","hint":"校时完成，三座塔可测向"})
	_point("bearing",Vector3(-13.,-7.,48.),"甲塔 · 听第一组敲击","上升到水听器旁。转动阵面，找出三道紧挨的脉冲。","接管甲塔",
		-21.,{"hint":"甲塔方位已记下","after":"h42_bearing","tag":"甲塔测向"})
	_point("listen",Vector3(10.,-13.,87.),"穿过热液带","绕过冒烟的矿柱，扫描乙塔脚下的电缆。","检查乙塔电源",
		.0,{"via":[Vector3(-3.,-11.,66.)],"visual":"relay","hint":"乙塔的隔离开关仍在断位"})
	_point("valve",Vector3(25.,-17.,111.),"恢复乙塔供电","对准刻线，把隔离开关推到送电位置。","转动隔离开关",
		28.,{"target":-1.61,"hint":"乙塔收听正常"})
	_point("bearing",Vector3(30.,-13.,122.),"乙塔 · 排除机泵声","双峰是机泵。跟着三个窄峰转动水听器。","接管乙塔",
		19.,{"via":[Vector3(30.,-14.,116.)],"hint":"两条方位线交在船尾","after":"h42_cross","tag":"乙塔测向"})
	_point("cut",Vector3(-17.,-19.,172.),"松开丙塔牵索","一股破网缠上了阵列转索。剪掉游离的绳头。","剪开网绳",
		-29.,{"via":[Vector3(14.,-16.,141.),Vector3(-4.,-17.,150.)],"hint":"转索已经松开"})
	_point("bearing",Vector3(-26.,-18.,205.),"丙塔 · 消除镜面反射","把最后一座塔转向脉冲，排除水面传回的假方位。","接管丙塔",
		-31.,{"hint":"方位交汇。去核对近场回声。","after":"h42_three","tag":"丙塔测向"})
	_point("echo",Vector3(7.,-26.,278.),"核对交汇点","离开塔群，越过热液口，从船底电缆里找出敲击声。","确认回声来源",
		.0,{"via":[Vector3(-13.,-22.,229.),Vector3(-2.,-24.,249.)],"visual":"plate","hint":"回声从沉船背后传来","after":"h42_hull"})
	var target:Vector3=stations.back().p
	for d in stations:
		if d.k=="bearing":
			var v:Vector3=target-d.p
			d.target=wrapf(atan2(v.x,v.z)-d.yaw,-PI,PI)
	_vent(Vector3(-13.,-19.,79.),true,-49.)
	_vent(Vector3(3.,-22.,91.),false)
	_vent(Vector3(22.,-22.,82.),true,74.)
	_vent(Vector3(5.,-26.,151.),true,45.)
	_vent(Vector3(-10.,-25.,171.),false)
	_vent(Vector3(-33.,-25.,164.),true,-42.)
	_vent(Vector3(-4.,-30.,225.),true)
	_vent(Vector3(-22.,-31.,249.),true)
	_vent(Vector3(6.,-30.,242.),false)
	_block(Vector3(-27.,-14.,64.),Vector3(6.,11.,8.92),-36.)
	_block(Vector3(21.,-18.,149.),Vector3(5.1,7.5,6.22),11.)
	_block(Vector3(-28.,-18.,222.),Vector3(7.,14.,6.92),-46.)
	_flow(Vector3(16.,-14.,140.),21.,Vector3(.41,.02,-.279),3.16)
	_flow(Vector3(-5.,-23.,248.),31.,Vector3(.472,-.072,.091),3.1)
	_record(Vector3(-20.,-15.,32.),"失准的表","对时盒的玻璃裂了。里面的游丝还在动。","cable_vault",-8.)
	_record(Vector3(39.,-21.,127.),"换岗签","有人在新电池的包装纸上记下了替班的两个人。","battery_bank",-169.)
	_record(Vector3(-14.,-30.,256.),"破舱壁","铆钉向外翻开，一束黑线穿过舷窗。","wreck_plate",-60.)

func _belly()->void:
	_water("193940","366269","b9d8cd",.363,36.)
	channel=[[-32,-6,-8],[0,0,-9],[35,-2,-11],[71,-21,-14],[108,-18,-13],[146,-15,-14],
		[174,8,-20],[205,22,-22],[230,21,-23],[260,15,-31],[290,-4,-34],[321,-12,-38]]
	_point("listen",Vector3(-2.,-4.,37.),"从船锚找起","绕到锚链尽头。声呐能把海泥里的黄色线套标出来。","寻找断缆",
		.0,{"visual":"anchor","start_beat":"h42_anchor","hint":"跟住铠装缆上的黄条"})
	_point("cut",Vector3(-22.,-6.,73.),"剪开打捞绳","捆甲板的钢丝勒住了电缆。只剪黑色的短索。","剪开短索",
		-7.,{"line":"steel","hint":"电缆通往船舱","after":"h42_breach","tag":"船首破口"})
	_point("listen",Vector3(-18.,-9.,109.),"驶进撕裂的船首","对准船壳里两盏蓝灯，减小推力，扫描舱内的引线。","读取舱内线号",
		.0,{"via":[Vector3(-18.,-9.,96.)],"visual":"interior","radius":2.82,"hint":"中段的过舱板卡住了"})
	_point("valve",Vector3(-18.,-9.,140.),"放开过舱板","沿船腹走到横梁前。转动机械锁，顺着箭头放开压板。","解锁压板",
		.0,{"via":[Vector3(-18.,-9.,121.)],"target":2.12,"visual":"gate","hint":"舱板已抬起","after":"h42_hold","tag":"穿出前舱"})
	_point("echo",Vector3(8.,-14.,175.),"沿黄线穿过货舱","电缆在舱体断开的地方分成了两股。扫描有脉冲的那股。","分辨回路",
		.0,{"via":[Vector3(-18.,-9.,149.),Vector3(-6.,-12.,161.)],"visual":"relay","hint":"有信号的一股从右舷走"})
	_point("listen",Vector3(22.,-18.,209.),"潜入翻扣的船尾","找到舷窗里的反光带。慢慢穿过去，别惊起底泥。","追踪引线",
		.0,{"via":[Vector3(22.,-18.,196.)],"visual":"interior","radius":2.56,"hint":"下一段在断桥下面","after":"h42_stern","tag":"船尾"})
	_point("release",Vector3(16.,-26.,253.),"移开压线轮","顺着电缆下潜，在折断的栈桥下顶开引线轮。","顶开轮架",
		-9.,{"via":[Vector3(22.,-18.,221.),Vector3(16.,-23.,236.)],"hint":"轮架归位，通话线有了底噪"})
	_point("echo",Vector3(-6.,-28.,291.),"在船尾外收听","避开垂下的链条，在船外重新扫一遍。","辨认远处的敲击",
		.0,{"visual":"marker","hint":"听见了。还有人在敲。","after":"h42_outer"})
	_arch(Vector3(-18.,-9.,109.),0.,"wreck_breach")
	_arch(Vector3(22.,-18.,209.),0.,"wreck_breach")
	_sight(Vector3(-15.,-13.,49.),"wreck_plate",-32.)
	_sight(Vector3(-23.,-13.,90.),"bent_gantry",-19.)
	_sight(Vector3(-7.,-14.,131.),"wreck_plate",-57.)
	_sight(Vector3(-30.,-13.,120.),"wreck_plate",68.)
	_sight(Vector3(-5.,-18.,175.),"wreck_anchor",-4.)
	_sight(Vector3(9.,-20.,193.),"wreck_plate",51.)
	_sight(Vector3(28.,-24.,235.),"bent_gantry",23.)
	_sight(Vector3(23.,-29.,254.),"bent_gantry",67.)
	_block(Vector3(7.,-15.,158.),Vector3(5.,11.,7.5),-24.)
	_block(Vector3(-7.,-25.,261.),Vector3(7.3,11.8,7.1),-17.)
	_flow(Vector3(-12.,-11.,157.),24.,Vector3(-.32,-.186,.19),2.17)
	_flow(Vector3(21.,-18.,215.),14.,Vector3(.117,.0,.193),3.7)
	_record(Vector3(9.,-12.,43.),"无主锚","链条已经切平。有人在沉船以后来过。")
	_record(Vector3(-34.,-13.,104.),"倒着的舷窗","船底朝上，窗框下沿挂着一圈厚厚的泥。","wreck_plate",37.)
	_record(Vector3(8.,-28.,238.),"回航索","折断的扶手上绕着几圈新的白绳。","bent_gantry",6.)


func _umbilical()->void:
	_water("112e3c","315367","94bad5",.297,34.)
	channel=[[-28,2,-8],[0,0,-8],[37,4,-10],[69,-20,-12],[109,-18,-17],
		[144,11,-24],[177,24,-29],[213,3,-31],[248,-7,-34],[273,7,-36],[290,8,-34],[325,11,-42]]
	_point("listen",Vector3(4.,-3.,36.),"辨认两根管线","扫过转接箱，看清管线从哪一面引出。","检查管路走向",
		.0,{"visual":"relay","start_beat":"h42_contact","hint":"一束供气，一束供电","after":"h42_oxygen"})
	_point("pair",Vector3(-21.,-7.,69.),"合上供气卡箍","橙色卡箍里的是供气管。照着卡箍找，别牵动旁边的电缆。","定位卡箍",
		-14.,{"valid":AIR,"hint":"卡箍复位，供气压力稳定","line":"air","tag":"供气修复","after":"h42_pressure"})
	_point("cut",Vector3(-18.,-12.,104.),"剪掉套在外面的旧绑带","在两根管线上方找独立的黑绳。不要动带橙色卡箍的管子。","切断旧绑带",
		.0,{"hint":"外层已经松开","line":"rope"})
	_point("pass",Vector3(11.,-18.,143.),"穿过下沉的管环","沿管环内侧的黄色引导灯进入低洼地带。","复核管环断面",
		.0,{"via":[Vector3(7.,-16.,123.),Vector3(11.,-18.,133.)],"ring":true,"hint":"远端供电绕过了阀组"})
	_point("pair",Vector3(24.,-24.,177.),"接回加热电缆","找到没有供气卡箍的黑色电缆，把它按回接线座。","定位断路接头",
		9.,{"via":[Vector3(11.,-18.,154.)],"valid":POWER,"line":"power","hint":"舱门加热回路有电了","after":"h42_heater","tag":"恢复供热"})
	_point("tune",Vector3(3.,-26.,212.),"恢复舱外通讯","转动信号转换器，按标记接到潜水钟的外接通道。","对正通讯接口",
		-19.,{"target":1.36,"hint":"舷窗下有微弱反光","after":"h42_window"})
	_point("choice",Vector3(-7.,-29.,248.),"下潜到舷窗以下","前方是舷窗。靠近黄灯，在进入可视距离前选择照明。","决定如何接近",
		.0,{"visual":"marker","tag":"舷窗外"})
	_point("listen",Vector3(.0,-32.,270.),"检查明缆","扫描前面的缆绳。","分辨缆绳",
		.0,{"visual":"both","hint":"接头在潜水钟背面","radius":7.,"tag":"找到湿插口"})
	bell=Vector3(8.,-33.,286.)-BELL_APPROACH
	_point("port",bell+BELL_APPROACH,"接通潜水钟","用双爪握住插座两边的横杆，送入中间的接头。","接入湿式插座",
		.0,{"hint":"双道锁舌闭合，舱内有应答","after":"h42_first_voice","tag":"潜水钟接通"})
	_point("signal",bell+BELL_CONNECT,"把敲击接到通话器","保持接通，转动收听盘，把三下敲击从底噪里分离出来。","确认通话",
		.0,{"target":-1.917,"hint":"通讯通道已打开"})
	choose(false)
	_grid(Vector3(9.,-11.,41.),-30.)
	_arch(Vector3(11.,-18.,143.))
	_sight(Vector3(-27.,-12.,72.),"bottom_tap",-9.)
	_sight(Vector3(-24.,-17.,108.),"cable_vault",-173.)
	_sight(Vector3(-4.,-27.,211.),"battery_bank",132.)
	_sight(Vector3(30.,-26.,177.),"cable_vault",-143.)
	_block(Vector3(.9,-14.,106.),Vector3(5.51,10.48,7.1),-19.)
	_block(Vector3(2.,-19.,153.),Vector3(5.18,11.,7.1),34.)
	_block(Vector3(28.,-20.,212.),Vector3(6.36,12.,10.5),42.)
	_block(Vector3(8.,-29.,247.),Vector3(6.11,9.,7.55),16.)
	_flow(Vector3(-19.,-12.,100.),21.,Vector3(.341,-.13,.02),3.9)
	_flow(Vector3(6.,-24.,199.),22.,Vector3(-.36,.186,.05),3.2)
	_berth()
	_record(Vector3(-5.,-10.,31.),"水下配线箱","盖内写着两行粉笔字，上一班给下一班留下了回路号。","cable_vault",-210.)
	_record(Vector3(9.,-28.,183.),"落下的护栏","这截栏杆来自升降井，底脚还留着白漆。","bent_gantry",22.)
	_record(Vector3(-20.,-35.,250.),"断索","摇臂的钢索挂在老锚上，末端只剩一个空绳圈。")

func _suture()->void:
	_water("153e45","42727e","a7dce0",.374,44.)
	channel=[[-30,-4,-11],[0,0,-11],[43,4,-12],[62,-4,-17],[83,-21,-31],[119,2,-52],
		[146,21,-42],[176,-2,-59],[203,-22,-46],[227,-5,-41],[256,13,-24],[299,3,-30],[336,1,-33]]
	_point("listen",Vector3(3.,-3.,21.),"查看断开的电源","扫描断口附近的备用线盘，找到带起吊销的接头。","检查线盘",
		.0,{"visual":"relay","start_beat":"h42_fissure","hint":"备用接头在高处的橙色框架上"})
	_point("collect",Vector3(4.,-6.,42.),"提起备用接头","左爪握住提销。拉出的电缆要逐段挂进沿途的滑轮。","提起接头",
		-6.,{"hint":"电缆跟着左爪放出，留意余量","after":"h42_reel","tag":"接头在手"})
	_point("clip",Vector3(-19.,-9.,93.),"第一段 · 带出崖口","从下方绕过崖边的矿柱，接近黄色挂架，让右爪送线入槽。","挂入首个托轮",
		-9.,{"via":[Vector3(-11.,-10.,73.)],"hint":"第一只托轮已经受力","tag":"西岸托轮"})
	_point("clip",Vector3(24.,-14.,151.),"第二段 · 穿过裂口","借上升流越过裂口。电缆绷紧就回到直线上，别绕柱子。","把电缆挂上中继架",
		24.,{"via":[Vector3(-5.,-11.,113.),Vector3(14.,-13.,132.)],"hint":"中继架稳定","after":"h42_midspan","tag":"裂口中继"})
	_point("clip",Vector3(-22.,-15.,204.),"第三段 · 在横流中挂线","朝远岸的黄灯横渡。避开烟流，贴着塔身完成最后一处挂线。","固定远岸托轮",
		-17.,{"via":[Vector3(7.,-17.,175.),Vector3(-12.,-16.,188.)],"hint":"最后一段可以放下了","tag":"远岸托轮"})
	_point("unload",Vector3(13.,-19.,258.),"送入远端基座","沿裂口爬上另一侧。将接头垂直放入电池组旁的插槽。","放下接头",
		16.,{"via":[Vector3(-8.,-19.,230.),Vector3(6.,-20.,244.)],"hint":"触点已经咬合","after":"h42_socket","tag":"远端接合"})
	_point("valve",Vector3(4.,-23.,304.),"给远端电源送电","沿铠装电缆到隔离开关，转到两道白线重合。","合闸送电",
		-5.,{"target":-2.225,"hint":"远端电流回到额定区间","after":"h42_online"})
	_grid(Vector3(12.,-12.,38.),0.)
	_grid(Vector3(20.,-23.,268.),171.)
	_grid(Vector3(-3.,-29.,314.),-179.)
	_vent(Vector3(-1.,-18.,71.),true,-9.)
	_vent(Vector3(-26.,-31.,103.),true,16.)
	_vent(Vector3(-12.,-22.3,121.),true,33.)
	_vent(Vector3(6.,-26.,161.),true,-17.)
	_vent(Vector3(3.,-25.,181.),true,-8.)
	_vent(Vector3(-18.,-28.,226.),true,25.)
	_vent(Vector3(-.7,-29.,244.),true,-59.)
	_vent(Vector3(.0,-31.,282.),false)
	_flow(Vector3(-7.,-13.,111.),30.,Vector3(.547,.179,-.092),2.88)
	_flow(Vector3(2.,-16.,173.),31.,Vector3(.071,-.259,.482),4.42)
	_flow(Vector3(-8.,-17.,228.),25.,Vector3(.412,-.172,.136),2.67)
	_record(Vector3(11.,-14.,62.),"高压警示牌","新牌的背面还贴着上一组电池的测试日期。","wreck_plate",58.)
	_record(Vector3(-1.,-30.,152.),"热液观测点","仪表零点停在上一次喷发前，探头被黑色沉积物封住。","bottom_tap",37.)
	_record(Vector3(-8.,-29.,277.),"临时接头","防水胶带上写着日期和一行小字，请明天再拧半圈。","battery_bank",68.)

func _crown()->void:
	_water("132f42","325e75","88c5e4",.317,41.)
	channel=[[-27,4,-9],[0,0,-10],[38,-15,-14],[74,-26,-14],[118,3,-10],[151,27,-6],
		[186,23,-4],[212,9,1],[238,-10,2],[267,-14,5],[289,2,12],[320,-3,8]]
	_point("listen",Vector3(-17.,-6.,37.),"核对钻台编号","顺着桩脚上的黄灯找到检修声标。避开转动的钻具。","读取钻台编号",
		.0,{"visual":"marker","start_beat":"h42_crown","hint":"钻机失控。急停在另一边。"})
	_point("valve",Vector3(-26.,-8.,75.),"停下钻头","从旋转刀头外沿绕过去，转动急停旁的泄压阀。","释放主油路",
		-16.,{"via":[Vector3(-15.,-7.,55.),Vector3(-23.,-8.,65.)],"target":1.823,"hint":"主钻头停止，吊钩还在动","after":"h42_hydraulic","tag":"钻机停转"})
	_point("release",Vector3(2.,-4.,118.),"抬起回收钩","看清吊钩摆幅，从下方潜过。松开检修制动器，让它回到高位。","松开制动器",
		18.,{"via":[Vector3(-10.,-10.84,92.),Vector3(-6.,-10.024,106.)],"hint":"第一组吊钩已收起","tag":"检修吊钩"})
	_point("collect",Vector3(28.,.0,155.),"取走保险扣","在升降架下夹住带橙色标记的保险扣。","夹紧保险扣",
		15.,{"via":[Vector3(15.,-2.,138.)],"hint":"保险扣固定在左爪上","after":"h42_backup","tag":"备用保险扣"})
	_point("echo",Vector3(22.,7.,196.),"从横梁下穿过","绕过第二组刀头，扫描吊架背面的旧标记。","核对保险座编号",
		.0,{"via":[Vector3(31.,3.5,174.),Vector3(27.,6.,187.)],"visual":"relay","hint":"另一面有安装座"})
	_point("unload",Vector3(-12.,8.,242.),"装上保险扣","贴着桩架内侧绕开摆钩，靠近缆索两侧的金属夹板。","把保险扣推入导轨",
		-17.,{"via":[Vector3(12.,4.46,210.),Vector3(-3.,4.73,223.)],"hint":"保险扣已落座","after":"h42_pin","tag":"保险到位"})
	_point("tune",Vector3(-12.,10.,264.),"校准回收绞盘","顺着导轨找到限位套，转动定位环，让两道标线对上。","锁定限位套",
		.0,{"target":-2.47,"hint":"绞盘已接管，去潜水钟背面。","after":"h42_hoist"})
	bell=Vector3(2.,16.,301.)-BELL_APPROACH
	_point("port",bell+BELL_APPROACH,"确认双重保险","回到潜水钟，把对接头送到底，确认两侧的锁舌都已扣紧。","接通最后一道保险",
		.0,{"via":[Vector3(-8.,13.,277.),Vector3(1.,16.,291.)],"hint":"两道保险全部闭合","after":"h42_latched"})
	_pile(Vector3(-5.,-12.,29.),.12)
	_pile(Vector3(-27.,-14.,41.),-.1)
	_drill(Vector3(-28.85,-14.,56.),90.,1)
	_drill(Vector3(15.5,-4.,176.),90.,-1,-1.)
	_drill(Vector3(13.,-7.,73.),-119.,1)
	_crane(Vector3(-9.,-5.1,96.),4.58,2.11,.84,2)
	_crane(Vector3(-2.,-4.37,106.),6.77,2.317,2.71,2)
	_crane(Vector3(23.,2.8,157.),4.1,1.579,1.63)
	_crane(Vector3(10.,10.2,211.),6.77,1.751,1.92)
	_crane(Vector3(-4.,11.54,224.),5.01,1.854,3.84)
	_crane(Vector3(-4.,15.1,282.),5.91,1.87,.573)
	for point in [Vector3(-24.,-14.,101.),Vector3(8.,-12.,97.),Vector3(16.,-10.,121.),Vector3(-12.,-10.,122.),
			Vector3(13.,-7.,150.),Vector3(37.,-7.,151.),Vector3(38.,-4.,179.),Vector3(30.,-2.,207.),
			Vector3(4.,.0,195.),Vector3(16.,.0,227.),Vector3(-14.,.0,222.),Vector3(-23.,1.,242.),Vector3(4.,2.,250.),Vector3(7.,7.,277.)]:
		_pile(point,.0,3)
	_flow(Vector3(-10.,-5.,96.),20.,Vector3(-.413,.12,.077),3.7)
	_flow(Vector3(17.,3.,164.),23.,Vector3(-.478,.144,-.158),4.1)
	_flow(Vector3(1.,6.,215.),29.,Vector3(.268,.0,.335),2.9)
	_berth()
	_record(Vector3(-1.,-13.,53.),"校准铭牌","最后一次停钻后的读数用红笔圈了起来。","bottom_tap",-28.)
	_record(Vector3(18.,-8.,132.),"坠落的吊桥","只有一端的螺栓还有剪切痕，另一端是从螺母里退出来的。","bent_gantry",28.)
	_record(Vector3(-24.,3.,268.),"旧缆轴","备用线圈上还写着潜水钟的最大载荷。","cable_vault",37.)

func _berth()->void:
	_bed(bell,5.6,4.)
	_obstacle(TUBE,bell+U*2.31,Vector3(1.88,2.31,1.88),.0,-1,.79)
	_vent(bell+Vector3(-15.,-1.8,-5.),false)
	_sight(bell+Vector3(8.,-.35,1.),"bottom_tap",-57.)
	_sight(bell+Vector3(-6.,-.49,7.),"bent_gantry",19.)
	_sight(bell+Vector3(11.,-1.42,-11.),"abyss_marker",14.)
	_block(bell+Vector3(-11.45,1.,-14.6),Vector3(3.6,5.,2.93),31.)


func _place_stations()->void:
	# A few working areas need flat ground under a precision tool.
	for d in stations:
		var p:Vector3=d.p
		var yaw:float=d.yaw
		var index:int=d.i
		var frame:=Basis(U,yaw)
		var forward:=frame.z
		var behind:=frame.x
		match d.bench:
			"mast":
				var feet:=p+forward*4.71-U*7.13
				_fixture("sounding_mast",feet,yaw+PI)
				_bed(feet,4.7)
				_obstacle(TUBE,feet+U*4.77,Vector3(1.66,4.77,1.66))
				_obstacle(TUBE,feet+U*1.08,Vector3(3.,1.1,3.))
				d.pivot=feet+U*7.642
				pulse_sites.append(d.pivot+U*1.63)
			"net":
				var width:=5.37
				var location:=p+frame*CUT_POINT
				var surface:=p+forward*1.704+U*.492
				_obstacle(BOX,surface,Vector3(width,3.79,.088),yaw,index,1.13)
				curtains.append([index,location,yaw,width])
				for s in [-1.,1.]:
					var peg:Vector3=p+forward*1.674+behind*width*s
					_obstacle(TUBE,peg+U*.44,Vector3(.21,4.16,.21))
			"lock","lead","frame":
				_obstacle(BOX,p+forward*1.84-U*.317,Vector3(1.42,.38,.513),yaw)
				if d.visual=="gate":
					_obstacle(BOX,p+forward*2.45+U*2.78,Vector3(4.,3.51,.32),yaw,index,1.27)
					for side in [-1.,1.]:
						var q:Vector3=p+forward*2.57+behind*side*4.16
						_obstacle(BOX,q+U*2.32,Vector3(.52,4.05,.66),yaw)
			"tow":
				var leg:=p+forward*1.43-behind*.49-U*.42
				_obstacle(BOX,leg-U*6.19,Vector3(.66,6.29,.45),yaw)
		if d.k in ["listen","echo","choice"]:
			match d.visual:
				"ice":
					markers.append([p+U*2.06,index,"ice"])
				"buoy":
					_fixture("rescue_buoy",Vector3(p.x,datum-.11,p.z),.0)
					_obstacle(TUBE,Vector3(p.x,datum-.11,p.z),Vector3(.52,1.36,.52))
					markers.append([p,index,"buoy"])
				"relay":
					var hut:Vector3=p+Vector3(-6.97,-2.76,3.61)
					if id=="umbilical":hut=p+Vector3(5.67,-2.76,3.61)
					if id=="crown":hut=p+Vector3(-3.85,-5.87,2.33)
					_sight(hut,"cable_vault",154.)
					markers.append([hut+Vector3(.0,3.19,-2.),index,"wall"])
				"anchor":
					var anch:=p+Vector3(-1.,-2.7,2.6)
					_sight(anch,"wreck_anchor",-145.)
					markers.append([anch+Vector3(.0,1.98,.0),index,"anchor"])
				"plate":
					_sight(p+Vector3(-2.,-2.92,3.6),"wreck_plate",154.)
					markers.append([p+Vector3(-2.,.0,3.1),index,"wall"])
				"interior":
					markers.append([p+Vector3(-2.39,.23,1.94),index,"bulkhead"])
				"both":
					markers.append([Vector3(-1.61,-32.,270.),index,"lit"])
					markers.append([Vector3(19.37,-32.,271.),index,"dark"])
				_:
					var base:=p+Vector3(.93,-2.09,1.57)
					_sight(base)
					markers.append([base+U*1.88,index,"lamp"])
		if not d.scan and d.k not in ["signal","port"]:markers.append([p+forward*1.473+U*.24,index,"arm"])

func _profile(depth:float)->Vector2:
	var start:Array=channel[0]
	for i in range(1,channel.size()):
		var next:Array=channel[i]
		if depth<=next[0]:
			var t:=clampf(inverse_lerp(start[0],next[0],depth),.0,1.0)
			return Vector2(start[1],start[2]).lerp(Vector2(next[1],next[2]),lerpf(t,smoothstep(0.,1.,t),.71))
		start=next
	return Vector2(start[1],start[2])

func _grade()->void:
	var rock:=FastNoiseLite.new()
	rock.seed=seed_id+7
	rock.frequency=.047
	rock.fractal_octaves=4
	rock.fractal_gain=.553
	var ripple:=FastNoiseLite.new()
	ripple.seed=seed_id+19
	ripple.frequency=.278
	ripple.fractal_octaves=3
	terrain.resize(nz*NX)
	ceilings.resize(nz*NX)
	for j in nz:
		var z:=float(Z_MIN+j)
		var line:=_profile(z)
		var islands:=[]
		for item:Array in beds:
			if absf(item[0].z-z)<item[1]+item[2]:islands.append(item)
		var width:=12.17+4.*sin(.112*z)+2.13*cos(.27*z)
		var bank:float=14.+7.*sin(.073*z)
		var edge_z:=minf(z-Z_MIN,z_end-z)
		for i in NX:
			var x:=float(X_MIN+i)
			var k:=NX*j+i
			var n:=rock.get_noise_2d(x*.93,z)
			var l:=ripple.get_noise_2d(x*.713,z)
			var t:=rock.get_noise_2d(x*1.09+341.,z*.634+891.)
			var far:=absf(x-line.x)
			var ridge:=smoothstep(width,width+26.,far+5.73*n)
			var escarpment:=smoothstep(.0,1.,1.-minf(72.-absf(x),edge_z)/21.)
			var vein:=.32*sin(x*.63+z*.187+n*6.1)+l*.339
			var h:=line.y+vein+n*2.87+(bank+8.13*t+7.46*n)*ridge+escarpment*21.
			if id=="roadstead":
				h+=.29*sin(z*.247+l)
			if id=="suture":
				h+=ridge*9.4+(ridge-.42)*4.8*t
			if id=="crown":h-=ridge*6.11
			for item:Array in islands:
				var centre:Vector3=item[0]
				var len:=Vector2(x-centre.x,z-centre.z).length()
				var influence:=1.-smoothstep(item[1],item[1]+item[2],len)
				h=lerpf(h,centre.y-.038+vein*.119,influence)
			terrain[k]=minf(h,datum-1.6)
			ceilings[k]=maxf(h+6.,maxf(12.,line.y+30.+t*4.12)) if not ceiling_ice else datum-.892+minf(.0,n*1.18+t*2.)-.231*absf(l)
	for d in stations:
		if d.k=="clip":continue
		force_clear(d.p,2.45)
		for wp:Vector3 in d.via:force_clear(wp,2.4)

func force_clear(p:Vector3,r:float)->void:
	var cx:=roundi(p.x)-X_MIN
	var cz:=roundi(p.z)-Z_MIN
	var w:=ceili(r+2.)
	for j in range(maxi(0,cz-w),mini(nz,cz+w+1)):
		for i in range(maxi(0,cx-w),mini(NX,cx+w+1)):
			var k:=j*NX+i
			var dist:=Vector2(i+X_MIN-p.x,j+Z_MIN-p.z).length()
			terrain[k]=minf(terrain[k],p.y-.331+maxf(.0,dist-r)*2.75)

func surface(x:float,z:float,above:=false)->float:
	var px:=clampf(x-X_MIN,.0,NX-1.001)
	var pz:=clampf(z-Z_MIN,.0,nz-1.001)
	var i:=floori(px)
	var j:=floori(pz)
	var a:=px-float(i)
	var b:=pz-float(j)
	var index:=j*NX+i
	var grid:=ceilings if above else terrain
	if a+b<1.:
		return grid[index]*(1.-a-b)+grid[index+1]*a+grid[index+NX]*b
	return grid[index+NX+1]*(a+b-1.)+grid[index+NX]*(1.-a)+grid[index+1]*(1.-b)

func bed(x:float,z:float)->float:
	return surface(x,z,false)

func floor_normal(x:float,z:float)->Vector3:
	return Vector3(surface(x-.38,z)-surface(x+.38,z),.76,surface(x,z-.38)-surface(x,z+.38)).normalized()

func _debris()->void:
	# Tall glacial scars and rock outcrops on both sides of the survey.
	# Keep the staked routes clear of random obstacles, even in strong water.
	var route:=PackedVector2Array([Vector2.ZERO])
	for d in stations:
		for b:Vector3 in d.via:route.append(Vector2(b.x,b.z))
		route.append(Vector2(d.p.x,d.p.z))
	if dock_choice>=0:
		route.append(Vector2(17.,271.))
		route.append(Vector2(11.,257.))
		route.append(Vector2(-7.,248.))
	for j in range(-21,z_end-2,6):
		var line:=_profile(j)
		for side in [-1.,1.]:
			for tier in 2:
				var z:=j+random.randf_range(-4.,5.)
				var span:=random.randf_range(1.55,5.52) if tier==0 else random.randf_range(3.74,10.14)
				var x:float=line.x+side*((8. if tier==0 else 24.)+random.randf_range(.0,20.))
				if absf(x)>65.:continue
				var gap:=Vector2(x,z)
				var free:=true
				for q in range(1,route.size()):
					if Geometry2D.get_closest_point_to_segment(gap,route[q-1],route[q]).distance_to(gap)<span*1.19+5.2:
						free=false
						break
				if not free:continue
				var h:=bed(x,z)
				var height:=span*random.randf_range(.51,2.04)
				var axes:=Vector3(span*random.randf_range(.61,1.),height,span*random.randf_range(.59,1.19))
				var style:="basalt" if id not in ["array","suture"] or random.randf()>.49 else "sulfide"
				_block(Vector3(x,h-height*.227,z),axes,random.randf_range(-94.,94.),style)
	if ceiling_ice:
		for j in range(-16,266,7):
			var x:float=_profile(j).x+random.randf_range(-35.,35.)
			var y:=datum-random.randf_range(.562,2.593)
			if j<66 and absf(x-_profile(j).x)<9.:continue
			_block(Vector3(x,y,j),Vector3(random.randf_range(2.,7.3),random.randf_range(2.,7.9),random.randf_range(2.,7.)),random.randf_range(-120.,120.),"ice")

func _cables()->void:
	var previous:=Vector3(.0,-.35,1.)
	for d in stations:
		var path:=PackedVector3Array([previous])
		for point:Vector3 in d.via:path.append(point)
		path.append(d.p)
		var lead:=PackedVector3Array()
		var shift:=1.24*sin(float(d.i)*7.76)+1.37
		var floating:bool=d.visual=="interior" or (d.i>0 and stations[d.i-1].visual=="interior")
		for idx in range(1,path.size()):
			var start:=path[idx-1]
			var finish:=path[idx]
			var n:=maxi(1,ceili(start.distance_to(finish)/1.17))
			var along:=(finish-start).normalized()
			for step in n:
				var p:=start.lerp(finish,float(step)/n)
				var s:=.87+.284*sin(p.z*.21) if floating else shift+.76*cos(p.z*.26)
				p+=Vector3(along.z,.0,-along.x)*s
				var y:=bed(p.x,p.z)+.104
				var clearance:=y
				if floating:
					for port:Array in structures:
						if port[0]!="wreck_breach":continue
						var u:Vector3=port[1]
						var f:=1.-smoothstep(7.85,15.,absf(p.z-u.z))
						clearance=maxf(clearance,lerpf(y,u.y-2.649,f))
				p.y=clearance
				lead.append(p)
		lead.append(Vector3(d.p.x,bed(d.p.x,d.p.z)+.126,d.p.z))
		leads.append(lead)
		previous=d.p

func _register()->void:
	for o:Array in obstacles:
		var p:Vector3=o[1]
		var r:Vector3=o[2]
		var length:=r.x+r.z+1.31
		for i in range(floori((p.z-length)*.125),floori((p.z+length)*.125)+1):
			if not bins.has(i):bins[i]=[]
			bins[i].append(o)

func drift(p:Vector3,seconds:float)->Vector3:
	var t:=seconds*.62
	var q:=p.z*.047+float(seed_id)*.17
	var result:=Vector3(.118*sin(q+t*.29)+.039*sin(p.x*.162-t),.045*cos(q*1.81+t*.384),.056*sin(q*1.32-t*.34))
	for entry:Array in current_areas:
		var sep:=p.distance_squared_to(entry[0])
		var size:float=entry[1]
		if sep>size*size:continue
		var gust:float=.79+.25*sin(t*entry[3]+p.z*.067)+.12*cos(t*1.42)
		result+=Vector3(entry[2])*gust*(1.-smoothstep(.12,1.,sep/(size*size)))
	return result

static func hook_location(motion:Array,seconds:float,cleared:int)->Vector3:
	var t:float=seconds*motion[2]+motion[3]
	var raised:bool=motion[4]>=0 and cleared>motion[4]
	return Vector3(motion[0])+Vector3(motion[1]*sin(.44*t),1.58*cos(t)+(.0 if not raised else 9.1),.59*sin(.63*t))

func route_distance()->float:
	var x:=Vector3.ZERO
	var length:=.0
	for d in stations:
		for point:Vector3 in d.via:
			length+=x.distance_to(point)
			x=point
		length+=x.distance_to(d.p)
		x=d.p
	return length








