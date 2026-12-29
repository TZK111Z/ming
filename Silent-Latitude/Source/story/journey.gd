extends RefCounted
## The itinerary is the shared index for streaming, chapter replay, saves and titles.
const Watch=preload("res://world/first_watch.gd")
const Upper=preload("res://world/upper.gd")
const Medical=preload("res://world/medical.gd")
const Roll=preload("res://world/roll.gd")
const Freight=preload("res://world/freight.gd")
const Pumphouse=preload("res://world/pumphouse.gd")
const Caisson=preload("res://world/caisson.gd")
const Powerplant=preload("res://world/powerplant.gd")
const Capstan=preload("res://world/capstan.gd")
const Breaker=preload("res://world/breaker.gd")
const Synoptic=preload("res://world/synoptic.gd")
const Foreland=preload("res://world/foreland.gd")
const Skidway=preload("res://world/skidway.gd")
const Recuperator=preload("res://world/recuperator.gd")
const Upcast=preload("res://world/upcast.gd")
const Repository=preload("res://world/repository.gd")
const Lookout=preload("res://world/lookout.gd")
const Recovery=preload("res://world/recovery.gd")
const Foundry=preload("res://world/foundry.gd")
const Moonpool=preload("res://world/moonpool.gd")
const Plan=preload("res://world/plan.gd")
const TITLES:=["","三下敲击","黑水机房","沿冰脊向北","听见她","临界深度","天亮之前"]
const KINDS:={"field":"站内作业","driving":"雪地履带车","ocean":"遥控潜器","sea":"海上航行"}
const LIST:=[
	[1,"dock","南栈桥","field","登上无人应答的长明站，接通岸电，调查值班室里最后一张签出单。","arrival"],
	[1,"bridge","指挥廊","field","赶在航行记录机完成覆写之前，接入撤离名册。"],
	[1,"wards","医务甲板","field","夜班的采血整整少了一排。沿治疗区检查通往隔离室的管线。"],
	[1,"muster","集合舱","field","找到最后六套潜水服的去向，检查救生艇吊架。","register"],
	[1,"lower","零号货梯","field","打通下层的运送通道，取回维修班留在货梯里的工具。"],
	[2,"ballast","压载泵房","field","找出暗中运转的那一台泵，恢复远端测压口。","pressure"],
	[2,"shore","沉箱外壁","field","从海浪拍打的支柱间通过，检查沉箱的旁路出口。"],
	[2,"alternator","发电厅","field","平衡两套独立供电回路，让老旧的柴油机重新并网。"],
	[2,"winding","收放间","field","对准两只卷筒上的银线。莉娅曾把一段检修课录给费恩。","lesson"],
	[2,"scrap","拆解车间","field","叫停拆解程序，沿压缩机走廊上到冰面车库。"],
	[3,"traveller","冰原公路","driving","驾驶 K-26 前往中继站，在雪墙之间寻找尚未熄灭的路标。","departure"],
	[3,"repeater","风向标","field","进入旧气象站，将备用发射塔转到遇险频率。"],
	[3,"quarry","砾石谷","driving","回收遗失的供电卷盘，沿山谷迂回到北岬。"],
	[3,"pylon","北岬天线","field","修好绕过卫星的短波链路。有人在听。","receiver"],
	[3,"moraine","盐白峡道","driving","穿过封闭的矿区，把器材运到岸边吊机。"],
	[3,"derrick","绞车平台","field","松开回转制动器，伸出吊臂，把潜器下放到海里。","reach"],
	[4,"roadstead","近岸暗礁","ocean","从渔网和悬冰间下潜，操纵机械爪取走声标。","splash"],
	[4,"array","水听器阵列","ocean","借助三座深水观测塔，找出规律敲击的方向。"],
	[4,"belly","倾覆的船","ocean","跟随散落在海沟里的电缆，穿过翻扣的运载船。"],
	[4,"umbilical","冰下的六号钟","ocean","在黑暗里分辨供气卡箍和电缆。不要刺到他们的眼睛。","contact"],
	[4,"refuge","避风锚地","sea","艾达把红隼号交给你。从浮冰之间穿到北面作业区。","pilot"],
	[5,"thermal","暖井入口","field","追踪逐步关闭的供热闸门，取回维护站的远程钥匙。"],
	[5,"riser","上升管廊","field","铺好上行的路，阻止自动机把管线重新隔离。"],
	[5,"records","工程档案室","field","复原停机那一刻的记录。在有人来得及删除它之前，决定将证据交给谁。","trace"],
	[5,"suture","海床裂口","ocean","带着接头穿越裂口，接回埋在海底的远端电源。"],
	[5,"crown","钻台基座","ocean","绕开钻头和回收钩，给潜水钟装上最后一道保险。","descent"],
	[6,"lee","背风航线","sea","计量潮水和浮冰的空隙，把红隼号送到升降井旁。","lift"],
	[6,"nightwatch","封锁区","field","绕过警戒哨，修复调压舱的生命支持系统。"],
	[6,"carriage","带压转运廊","field","为转移乘员配置安全的密闭通道，沿途接通应急照明。"],
	[6,"mercy","总回收台","field","终止自动回收作业，夺回起吊设备。","last_stand"],
	[6,"six","月池","field","把潜水钟锁上带压转运座，亲手清点六个人。","surface"]
]
const FILMS:=["arrival","roll","surface","knockback","surface_lift","connect","balance","handover","receipt_1","receipt_2","receipt_3","receipt_4","receipt_5","receipt_6","home","register","collar","pressure","breath","reply","weight","receiver","kitchen","reach","seats","lesson","lift","trace","last_stand","press","departure","contact","descent","footage","splash","pilot"]
static func index_of(id:String) -> int:
	for i in LIST.size():
		if LIST[i][1]==id:return i
	return -1

static func entry(id:String) -> Dictionary:
	var i:=index_of(id)
	if i<0:return {}
	var spec:Array=LIST[i]
	var chapter:int=spec[0]
	var number:=1
	for k in i:
		if LIST[k][0]==chapter:number+=1
	return {"id":id,"index":i+1,"title":spec[2],"chapter":chapter,"number":number,
		"chapter_name":TITLES[chapter],"description":spec[4],"mode":spec[3],"type_label":KINDS[spec[3]],
		"film":spec[5] if spec.size()>5 else "","music":"score_convoy" if spec[3] in ["driving","sea"] else "score_fathom" if spec[3]=="ocean" else "score_porous"}

static func entries() -> Array:
	var a:=[]
	for s in LIST:a.append(entry(s[1]))
	return a

static func after(id:String) -> String:
	var i:=index_of(id)
	return LIST[i+1][1] if i>=0 and i<LIST.size()-1 else ""

static func get_map(id:String) -> Plan:
	var place:Plan
	match id:
		"dock":place=Watch.dock()
		"bridge":place=Upper.bridge()
		"wards":place=Medical.wards()
		"muster":place=Roll.muster()
		"lower":place=Freight.lower()
		"ballast":place=Pumphouse.ballast()
		"shore":place=Caisson.shore()
		"alternator":place=Powerplant.alternator()
		"winding":place=Capstan.winding()
		"scrap":place=Breaker.scrap()
		"repeater":place=Synoptic.repeater()
		"pylon":place=Foreland.pylon()
		"derrick":place=Skidway.derrick()
		"thermal":place=Recuperator.thermal()
		"riser":place=Upcast.riser()
		"records":place=Repository.records()
		"nightwatch":place=Lookout.nightwatch()
		"carriage":place=Recovery.carriage()
		"mercy":place=Foundry.mercy()
		"six":place=Moonpool.six()
	if place:
		var e:=entry(id)
		place.index=e.index
		place.subtitle=e.chapter_name
		place.title=e.title
	return place

static func title_for(id:String) -> String:
	var e:=entry(id)
	return "%02d   /   %s"%[e.chapter,e.chapter_name] if not e.is_empty() else ""

const AWARDS:={
	"power":["短暂的白昼","接通南栈桥的岸电。"],
	"pencil":["数人","读到交接单下方的铅笔字。"],
	"resonance":["三角定位","在一次行动中发出二十次声呐。"],
	"eyes":["目光所及","在一次行动中，击中弱点使十二台检修机停机。"],
	"tinker":["手艺人","在一次行动中完成五次装配。"],
	"lesson":["手电筒归我","将两只卷筒都调到基准位置。"],
	"snow":["风把路吹走了","用 K-26 抵达北岬天线。"],
	"light":["温柔的光","在不惊动费恩的情况下接通潜水钟。"],
	"kitchen":["窗外的树","找出莉娅留下的厨房游戏。"],
	"sound":["回音地图","一次行动中找回十二份现场档案。"],
	"curator":["离岸保管","保存从工程档案室提取的原始记录。"],
	"silent":["没有闯入者","穿过封锁区，全程没有触发探照塔警报。"],
	"bell":["逐人确认","将六名潜水员带进带压转运廊。"],
	"missing":["回家","完成长明站救援。"],
	"north":["漫长的极夜","全程在极夜难度完成救援。"]
}

const DECISIONS:={
	"power_route":{
		"title":"仅剩一路备用电源",
		"question":"主配电柜已经烧毁。把电送到除冰系统，能让你更安全地通过沉箱。供给工位，则能修好一整箱装备。下次并网前无法改接。",
		"options":[
			{"id":"heat","title":"打开沉箱除冰器","detail":"降低通过沉箱时的冻伤风险，并开启侧门。"},
			{"id":"stores","title":"恢复装配工位","detail":"获得装甲和元件。沉箱外侧将维持低温。"}
		]},
	"headlight":{
		"title":"舷窗那边","question":"费恩正背对着舷窗。你可以先关掉探照灯，沿底座背光的一侧接入，也可以让光柱照亮前面的纠缠物。",
		"options":[{"id":"dark","title":"关灯靠近","detail":"沿潜水钟外的黄黑标贴摸到接头，保留微弱的示廓灯。"},{"id":"lit","title":"保持照明","detail":"从正面检查缆绳，尽快插上接头。"}]},
	"archive":{
		"title":"没有删节的记录","question":"这里有两份录音。一份是下放指令，另一份是乘员与家人的私人通话。救援频道只能发出一个包，剩余内容会封存在你带走的磁带里。",
		"options":[
			{"id":"public","title":"先播出下放指令","detail":"所有正在监听的船只都会听到。原始录音随船交还家属。"},
			{"id":"private","title":"先接通家属","detail":"建立短波私密频道。由乘员决定是否公开下放指令。"}
		]},
	"ending":{
		"title":"第六十三个人","question":"交接已经完成。艾达可以把最后一段卫星时间给你。你想让谁先在公开频道里开口？",
		"options":[{"id":"crew","title":"交给莉娅","detail":"让六名潜水员自己报出名字。"},{"id":"station","title":"交给霍尔特","detail":"让签字的人重新清点，留下更正声明。"}]}
}

static func decision_data(id:String,zone:String) -> Dictionary:
	var page:Dictionary=DECISIONS.get(id,{}).duplicate(true)
	if not page.is_empty():page.zone=zone
	return page

static func labels() -> Dictionary:
	var x:={}
	for k in DECISIONS:
		var p:Dictionary=DECISIONS[k]
		var d:={"title":p.title,"labels":{}}
		for q in p.options:d.labels[q.id]=q.title+"\n\n"+q.detail
		x[k]=d
	return x

static func medals(got:Dictionary) -> Array:
	var a:=[]
	for id in AWARDS:a.append({"title":AWARDS[id][0],"text":AWARDS[id][1],"earned":got.has(id)})
	return a
