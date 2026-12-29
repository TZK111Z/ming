extends RefCounted
## Film catalogue. A ticket retains staging cues only. No save slot, RNG,
## inventory, player, progress, or component of a live session is restored.
const Journey=preload("res://story/journey.gd")
const ORDER:=[
	["dock","arrival","驶入长明站","浮冰向北移，红隼号在南栈桥靠泊。"],
	["muster","register","最后一班","集合舱的播音器还留着值班时的点名。"],
	["muster","roll","见证环","有人把铜环挂在了错误的一边。"],
	["muster","footage","三号艇","存储卡 A–04 里的最后一次转运。"],
	["muster","collar","空衣领","在冲洗台上检查一套送回训练室的潜水服。"],
	["ballast","pressure","压载水","一台仍在运转的泵，和不该出现的压力。"],
	["ballast","breath","呼吸曲线","断开的演练服务器之外，六个通道先后亮起。"],
	["ballast","reply","隔着舱壁","宋澈停下来，等管线深处的回答。"],
	["winding","lesson","工作灯","莉娅把她在收放间上的一堂课留给弟弟。"],
	["winding","weight","试吊","两只卷筒同时绷紧，吊架离地。"],
	["traveller","departure","冰原公路","爬进 K–26，准备在风雪里出发。"],
	["pylon","receiver","北岬","无线电塔在风中转向。"],
	["pylon","kitchen","厨房的声音","莉娅教费恩在记忆里摆一张早餐桌。"],
	["derrick","reach","冰脊","赶在海面封冻前，把吊臂伸到红隼号上方。"],
	["roadstead","splash","透光层","吊具脱开，工作灯照亮水下的第一段航程。"],
	["umbilical","contact","有人在敲窗","从供气管的另一端，追到一把茶匙。"],
	["refuge","pilot","交班","在红隼号的驾驶室里，艾达交出了钥匙。"],
	["records","trace","修订日志","回到霍尔特录下那份供述的桌边。"],
	["crown","descent","回收程序","钻台基座下，回收钩还在摆动。"],
	["lee","lift","冰崩","北向航道中断，红隼号开始转舵。"],
	["carriage","seats","六个座位","检查转运廊另一端的加压舱。"],
	["mercy","last_stand","最后一道命令","总回收台等待执行封存指令。"],
	["mercy","press","冲压井","检修机 F–17 开始了下一轮试压。"],
	["six","surface","月池","从岸台望向升降井底。"],
	["six","knockback","听见了","三次应答，沿承重销送回冰下。"],
	["six","surface_lift","起吊","六号钟终于越过了水面。"],
	["six","connect","抱箍","转运廊伸向潜水钟的侧门。"],
	["six","balance","等压","三段压力逐渐吻合。"],
	["six","handover","交接","门打开了。六名乘员依次进入加压舱。"],
	["six","receipt_1","点名  /  01   莉娅","宋澈隔窗确认了莉娅的身份，取下对应的铜环。"],
	["six","receipt_2","点名  /  02   费恩","宋澈隔窗确认了费恩的身份，取下对应的铜环。"],
	["six","receipt_3","点名  /  03   马利克","宋澈隔窗确认了马利克的身份，取下对应的铜环。"],
	["six","receipt_4","点名  /  04   伊内斯","宋澈隔窗确认了伊内斯的身份，取下对应的铜环。"],
	["six","receipt_5","点名  /  05   耿岳","宋澈隔窗确认了耿岳的身份，取下对应的铜环。"],
	["six","receipt_6","点名  /  06   贡纳","宋澈隔窗确认了贡纳的身份，取下对应的铜环。"],
	["six","home","第六十三个人","更正后的名单发往北岸。"]
]

static func remember(book,id:String,field,seconds:float)->void:
	var decisions:Dictionary=book.tool.decisions.duplicate()
	var key:=id
	if id=="home":
		key+="."+decisions.get("ending","crew")+"."+decisions.get("archive","public")
		book.file.journal.last_projection=key
	var record:={"choices":decisions,"duration":seconds}
	if field and id!=book.place.film:
		record.flags=field.flags.duplicate()
		record.used=field.used.duplicate()
		record.act=field.act
		record.seconds=field.sector_seconds
	book.file.journal.films[key]=record
	book.file.journal.latest_film=key
	book.dirty=true

static func list(journal:Dictionary)->Array:
	var found:Dictionary=journal.get("films",{})
	var rows:=[]
	for entry in ORDER:
		var keys:=[entry[1]]
		if entry[1]=="home":
			keys=[]
			for ending in ["crew","station"]:
				for choice in ["public","private"]:keys.append("home."+ending+"."+choice)
		for key in keys:
			if not found.get(key) is Dictionary:continue
			var item:Dictionary=found[key]
			var story:=Journey.entry(entry[0])
			if story.is_empty() or not entry[1] in Journey.FILMS:continue
			var title:String=entry[2]
			var note:String=entry[3]
			var variant:=""
			if entry[1]=="home":
				var side:="莉娅" if ".crew." in key else "霍尔特"
				var first:="公开指令" if key.ends_with(".public") else "家属通话"
				variant=side+"   /   "+first
				note+="\n"+variant
			rows.append({"key":key,"clip":entry[1],"title":title,"note":note,"variant":variant,
				"map":entry[0],"location":story.title,"chapter":story.chapter,"chapter_name":story.chapter_name,
				"length":float(item.get("duration",.0))})
	return rows

static func select(journal:Dictionary,key:String)->Dictionary:
	for m in list(journal):
		if m.key==key:return m
	return {}

static func stage(field,ticket:Dictionary,clip:String="")->void:
	if not ticket.has("flags"):return
	field.flags.clear()
	field.flags.merge(ticket.flags)
	field.used.clear()
	field.used.merge(ticket.get("used",{}))
	# Playback follows the numbered call sheet, even after a free-order rescue.
	if clip.begins_with("receipt_"):
		var last:=int(clip.right(1))
		for number in range(1,7):
			var ring:="ring_"+str(number)
			if number<=last:
				field.flags[ring]=true
				field.used[ring]=true
			else:
				field.flags.erase(ring)
				field.used.erase(ring)
		if last<6:field.flags.erase("mark")
		else:field.flags.mark=true
	field.act=clampi(int(ticket.get("act",0)),0,field.data.tasks.size()-1)
	field.sector_seconds=float(ticket.get("seconds",0.))
	field._update_task(false)
	field.refresh()
	field._scenic(.0)
