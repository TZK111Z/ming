extends "res://ui/base_screen.gd"
const Mark=preload("wordmark.gd")
const NAMES={"back":"继续","retry":"从检查点继续","restart":"重新开始本节","resume":"继续任务","skip":"跳过过场","photo":"摄影模式","device":"随身终端","lower":"切换到故事难度并重试","save":"保存进度","load":"读取进度","difficulty":"调整难度","options":"设置","gallery":"返回过场列表","forward":"下一段","leave":"返回主菜单","quit":"退出游戏"}
const DIFFICULTY=[
	["故事","SURVEY","专注于发现和救援。","防护服承受的伤害降低 42%。机械单位的耐久更低，攻击间隔更长。适合想轻松探索的玩家。",58,82],
	["救援","RESPONSE","在探索和交火之间保持警觉。","标准难度。利用声呐定位故障和机械弱点，注意控制声响，准备好备用弹药。",100,100],
	["极夜","WHITEOUT","精确行动，给自己留下退路。","受到的伤害提高 36%。机械单位更耐打，正面交火代价高。优先破坏传感器，绕过不必要的冲突。",136,112]
]
const CREDITS=[
	["出品","沉默纬线","SILENT LATITUDE","原创单人剧情游戏","为这一场十三小时的制作挑战创作。"],
	["故事与制作","长明站救援行动","BEACON STATION","剧情、美术、声音与程序","由 OpenAI Codex 与协作代理完成。场景模型、作业设备及动画在 Blender 中制作。"],
	["角色","救援频道","CHANNEL 16","宋澈  ·  艾达  ·  莉娅  ·  霍尔特","英语对白采用合成配音，附中文字幕。对白、部分声音素材与配乐由 OpenAI Sound 生成。"],
	["技术","Godot Engine 4.8","ENGINE & TOOLS","Godot Engine   /   Blender   /   FFmpeg","部分环境纹理由 OpenAI 生成。引擎及第三方组件的许可证随游戏一同提供。"],
	["致谢","致每一位守夜人","TO THE NIGHT WATCH","谢谢你接听这通来电。",""]
]
var mark:=Mark.new()
var selection:={}
var entries:Array=[]
var chapter:=0
var dead:=false
var credit_page:=0
var credit_time:=.0
var stop_roll:=false
var game_running:=false
var changes:={}
var can_save:=true
var sfx_time:=.0
var extra_continue:=false
var startup:=false

func open(id:String,data:Dictionary={}) -> void:
	super.open(id,data)
	dead=page=="dead"
	game_running=data.get("active",false)
	can_save=data.get("save",true)
	credit_time=.0
	stop_roll=false
	credit_page=0
	match page:
		"new","difficulty":
			rows=DIFFICULTY
			cursor=clampi(data.get("difficulty",1),0,2)
		"pause":
			rows=["back"]
			if supplied.get("film",false):rows.append("skip")
			else:
				if can_save:rows.append("save")
				if supplied.get("can_retry",false) or file.pocket.has("auto") or file.memory.has("auto"):rows.append("retry")
			if not file.pocket.is_empty():rows.append("load")
			if not supplied.get("film",false):
				if data.get("device",false):rows.append("device")
				if data.get("photo",false):rows.append("photo")
				rows.append("difficulty")
			rows.append_array(["options","leave","quit"])
			if supplied.get("projection",false):
				rows=["back"]
				if supplied.get("another",false):rows.append("forward")
				rows.append_array(["gallery","options","quit"])
		"dead":
			rows=["retry"]
			if not file.pocket.is_empty():rows.append("load")
			if data.get("difficulty",1)>0:rows.append("lower")
			rows.append_array(["options","leave"])
		"save":
			rows=Profile.TAGS.slice(2)
			for i in rows.size():
				if not file.pocket.has(rows[i]):
					cursor=i;break
		"load":
			rows=Profile.TAGS.duplicate()
			cursor=maxi(0,rows.find(file.automatic_id))
		"chapters":
			entries=data.get("entries",[])
			max_rows=8
			rows=entries
			for i in entries.size():
				if entries[i].id==file.journal.last_map and file.journal.opened.has(entries[i].id):cursor=i
			align_focus()
		"credits":
			rows=CREDITS
		"confirm":
			ask(data.title,data.question,data.action,data.get("value",null),data.get("positive","确认"))
	if data.has("remember"):
		cursor=clampi(data.remember,0,maxi(0,rows.size()-1))
		align_focus()

func tick(dt:float) -> void:
	super.tick(dt)
	if page=="credits" and not stop_roll and modal.is_empty():
		credit_time+=dt
		if credit_time>=6.6:
			if cursor==CREDITS.size()-1:
				emit_action("back")
				credit_time=0.
			else:
				credit_time=.0
				cursor+=1

func run_modal(token:String) -> void:
	var close:=page=="confirm" and (token in ["back","no"] or (token=="accept" and not yes))
	super.run_modal(token)
	if close:requested.emit("back",null)

func act(id:String) -> void:
	if page=="confirm":return
	if page=="credits":
		match id:
			"accept","next","right","down","scroll_down":
				if cursor>=rows.size()-1 and id=="accept":emit_action("back");return
				credit_time=.0
				move(1)
			"prev","up","left","scroll_up":credit_time=.0;move(-1)
			"action":stop_roll=not stop_roll
			"back","menu":emit_action("back")
		return
	if id in ["menu","back"]:
		if not dead:emit_action("back")
		return
	if id=="photo" and page=="pause" and "photo" in rows:emit_action("photo");return
	if id=="tab" and page=="pause" and "device" in rows:emit_action("device");return
	if id in ["next","prev"] and page=="chapters":
		jump_chapter(1 if id=="next" else -1)
		return
	if id in ["left","right"] and page in ["new","difficulty"]:move(1 if id=="right" else -1);return
	if id!="accept":
		super.act(id)
		return
	if rows.is_empty():return
	match page:
		"new":
			if file.pocket.has("auto"):
				ask("开始新的救援？","将从序章出发并更新自动检查点。手动存档与已收集的档案会保留。","begin",cursor,"开始游戏")
			else:emit_action("begin",cursor)
		"difficulty":emit_action("difficulty",cursor)
		"pause","dead":
			match rows[cursor]:
				"quit":ask("退出游戏？","检查点仅在内存中，退出后会丢失。建议先手动保存。" if file.pending_auto else "尚未保存的进度会丢失。","quit",null,"退出")
				"leave":ask("返回主菜单？","尚未保存的进度会丢失。","home",null,"返回主菜单")
				"skip":ask("跳过这段演出？","将直接进入下一个场景。","skip",null,"跳过")
				"retry":
					if dead:emit_action("retry")
					else:ask("回到检查点？","将恢复这次任务中最近的检查点。读档后尚未到达新检查点时，会回到读档位置。","retry",null,"读取")
				"lower":emit_action("ease")
				_:emit_action(rows[cursor])
		"load":
			var key:String=rows[cursor]
			if not key in file.pocket:sound.emit("deny");note("这个槽位尚未使用。");return
			if game_running:ask("读取进度？","当前尚未保存的进度会丢失。","load_slot",key,"读取")
			else:emit_action("load_slot",key)
		"save":
			var key:String=rows[cursor]
			if key in file.pocket:ask("覆盖已有的存档？",Profile.SLOT_NAMES[Profile.TAGS.find(key)]+"  ·  "+str(file.pocket[key].get("zone",""))+"  ·  "+str(file.pocket[key].get("time","")),"save_slot",key,"覆盖")
			else:emit_action("save_slot",key)
		"chapters":
			var data:Dictionary=rows[cursor]
			if data.id not in file.journal.opened:
				sound.emit("deny");note("到达该地点后即可从这里重玩。");return
			ask("从这里重新开始？","将恢复首次进入「"+data.title+"」时的装备与抉择，并更新自动检查点。手动存档不受影响。","entry",data.id,"出发")

func jump_chapter(dir:int) -> void:
	if rows.is_empty():return
	var i:=cursor
	var old:int=rows[i].chapter
	for j in rows.size():
		i=posmod(i+dir,rows.size())
		if rows[i].chapter!=old:break
	while i>0 and rows[i-1].chapter==rows[i].chapter:i-=1
	change(i)

func _draw() -> void:
	if not visible or file==null:return
	start()
	areas.clear()
	match page:
		"new","difficulty":difficulty()
		"pause","dead":pause_box()
		"load","save":saves()
		"chapters":chapters()
		"credits":credits()
		"confirm":pass
	modal_box()

func difficulty() -> void:
	backdrop(.78)
	band("选择难度" if page=="new" else "调整难度","MISSION PROFILE","可在暂停菜单调整难度")
	var info:Array=DIFFICULTY[cursor]
	for i in 3:
		var y:=342.+i*183.
		var active:=cell(145.,y,721.,152.,i)
		var c:=AMBER if active else GRAY
		for j in range(i+1):
			var x:=185.+j*22.
			var y1:=y+.0
			polygon(PackedVector2Array([px(x,y1+12.),px(x+20,y1-13.),px(x+32,y1-13.),px(x+12,y1+12.)]),c)
		label(307.,y-16.,DIFFICULTY[i][0],38,PAPER if active else GRAY,BOLD)
		tracked(309.,y+40.,DIFFICULTY[i][1],21,3.35,c,MONO)
		if i==1:
			outline(726.,y-23.,94.,46.,Color(c,.72))
			label(773.,y,"推荐",21,c,MEDIUM,1)
		if active:angle(864.,y,13.,1,AMBER,3.5)
	var x:=1002.
	label(x,287.,"0"+str(cursor+1),25,AMBER,MONO)
	strip(x+72.,286.,x+152.,286.,Color(AMBER,.56),2.)
	label(x,357.,info[2],37,PAPER,BOLD)
	body(x,438.,info[3],700.,26,GRAY,44.)
	for i in 2:
		var y:=637.+i*87.
		var value:int=info[4+i]
		label(x,y,["受到伤害","敌方耐久"][i],24,PAPER)
		label(1718.,y,"%d%%"%value,25,accent,NUMBERS,2)
		rect(x+168.,y-3.,410.,5.,LINE)
		rect(x+168.,y-3.,410.*value/150.,5.,accent)
		rect(x+439.,y-12.,2.,23.,Color(PAPER,.84))
	footer([["Esc","B","返回","back"],["↑ ↓","十字键","切换","down"],["Enter","A","出发" if page=="new" else "确认","accept"]])

func pause_box() -> void:
	full(Color(.008,.021,.038,.34 if not dead else .64))
	gradient(Rect2(area.position.x-2.,area.position.y-2.,minf(area.size.x,1465.+origin.x),area.size.y+4.),Color("03101bea"),Color("080e1700"))
	gradient(Rect2(area.position.x-2.,area.end.y-358.,area.size.x+4.,360.),Color("020a1200"),Color("010b13ce"),false)
	var x:=148.
	var y:=119.
	if dead:
		tracked(x,y-40.,"SIGNAL LOST",22,4.2,RED,MONO)
		label(x,y+36.,"救援中断",62,PAPER,BOLD)
	else:
		tracked(x,y-40.,"STAND BY",22,4.2,accent,MONO)
		label(x,y+36.,"暂停",58,PAPER,BOLD)
	rect(x+1.,y+109.,76.,4.,FLARE)
	var gap:=minf(77.,586./maxi(1,rows.size()-1))
	for i in rows.size():
		var py:=309.+i*gap
		var sel:=i==cursor
		var active:bool=make_area(Rect2(x-18.,py-gap*.5,579.,gap), "accept",i)
		if sel:
			gradient(Rect2(x-8.,py-27.,432.,54.),Color(FLARE,.226),Color(FLARE,.0))
			rect(x-8.,py-25.,4.,50.,AMBER)
		var nx:=x+22. if sel else x
		var text:String=NAMES.get(rows[i],rows[i])
		var w:=tracked(nx,py,text,32 if sel else 28,4.21,WHITE if sel else GRAY,BOLD if sel else MEDIUM)
		if sel:angle(nx+w+35.,py,10.,1,AMBER,2.58)
	var right:=1742.
	var objective:String=supplied.get("objective","")
	var zone:String=supplied.get("zone","")
	if not zone.is_empty():
		gradient(Rect2(890.,637.,890.,274.),Color("02101a00"),Color("02101aae"))
		label(right,685.,zone,39,PAPER,BOLD,2)
		if not objective.is_empty():body(right,748.,objective,690.,26,GRAY,39.,MEDIUM,2)
		if supplied.get("projection",false):
			var at:float=supplied.get("seconds",.0)
			var len0:=maxf(.001,supplied.get("length",.0))
			var bar:=clampf(at/len0,.0,1.)
			rect(1198.,843.,544.,3.,Color("647884ae"))
			rect(1198.,842.,544.*bar,5.,accent)
			circle(1198.+544.*bar,844.,6.3,PAPER)
			label(right,887.,Profile.duration(at).right(5)+"   /   "+Profile.duration(roundf(len0)).right(5),23,PAPER,NUMBERS,2)
		elif supplied.has("seconds"):label(right,860.,Profile.DIFFICULTIES[clampi(int(supplied.get("difficulty",1)),0,2)]+"   /   "+Profile.duration(supplied.seconds),23,PAPER,MONO,2)
	if dead:
		var cause:String=supplied.get("cause","声呐可以短暂标记检修机的弱点。试着在它转身时攻击。")
		label(1062.,385.,"现场记录",25,AMBER,MEDIUM)
		body(1060.,449.,cause,610.,30,PAPER,46.)
	footer([["Esc","B","继续","back"],["Enter","A","确认","accept"]] if not dead else [["Enter","A","确认","accept"],["↑ ↓","十字键","选择","down"]])

func saves() -> void:
	backdrop()
	band("保存进度" if page=="save" else "读取进度","FIELD RECORDER","本机存档")
	var focused:String=rows[cursor]
	for i in rows.size():
		var y:=290.+i*114.
		var active:=cell(144.,y,918.,106.,i)
		var k:String=rows[i]
		var info:Dictionary=file.pocket.get(k,{})
		var slot_name:String=Profile.SLOT_NAMES[Profile.TAGS.find(k)]
		if k=="auto" and file.pending_auto:slot_name="临时检查点"
		var c:=PAPER if active else GRAY
		label(176.,y,slot_name,27,c,MEDIUM)
		if not info.is_empty():
			label(423.,y-17.,info.get("zone",""),28,c,MEDIUM,0,397.)
			label(423.,y+23.,info.get("time",""),22,DIM,MONO)
			label(1022.,y,Profile.duration(info.get("seconds",0.)),25,c,MONO,2)
		else:label(423.,y,"空槽位",24,DIM)
	var x:=1187.
	var entry:Dictionary=file.pocket.get(focused,{})
	if entry.is_empty():
		label(x,284.,"尚无进度",35,PAPER,BOLD)
		if page=="save":body(x,376.,"保存当前的装备、任务、位置与调查结果。",544.,25,GRAY,41.)
	else:
		var subtitle:String=entry.get("chapter","")
		if focused=="auto" and file.pending_auto:subtitle="仅在内存中，退出游戏后将丢失"
		tracked(x,273.,"LOG    "+str(Profile.TAGS.find(focused)+1).pad_zeros(2),23,3.5,accent,MONO)
		label(x,348.,entry.get("zone",""),41,PAPER,BOLD)
		label(x,426.,subtitle,24,accent,MEDIUM)
		body(x,493.,entry.get("step",""),558.,26,GRAY,41.)
		var info:=[["难度",Profile.DIFFICULTIES[clampi(int(entry.get("difficulty",1)),0,2)]],["防护服",str(entry.get("hp",0))],["游戏时间",Profile.duration(entry.get("seconds",0.))]]
		for i in info.size():
			var yy:=678.+i*72.
			strip(x,yy-36.,1756.,yy-36.,RULE)
			label(x,yy,info[i][0],24,GRAY)
			label(1756.,yy,info[i][1],26,PAPER,MEDIUM,2)
	footer([["Esc","B","返回","back"],["↑ ↓","十字键","选择","down"],["Enter","A","保存" if page=="save" else "读取","accept"]])

func chapters() -> void:
	backdrop()
	band("章节选择","EXPEDITION LOG","已抵达 %d / %d 个地点"%[file.journal.opened.size(),rows.size()])
	for i in range(top,mini(top+max_rows,rows.size())):
		var y:=275.+i*84.-top*84.
		var entry:Dictionary=rows[i]
		var active:=cell(144.,y,844.,77.,i)
		var avail:bool=file.journal.opened.has(entry.id)
		label(183.,y,"%02d.%02d"%[int(entry.chapter),int(entry.get("number",1))],24,accent if avail else DIM,MONO)
		label(325.,y,entry.title if avail else "未抵达",29,(PAPER if active else GRAY) if avail else DIM,MEDIUM)
		if avail:label(955.,y,entry.get("type_label",""),22,GRAY,MEDIUM,2)
		else:
			outline(935.,y-3.,18.,14.,DIM,1.7)
			arc(944.,y-3.,6.,PI,2*PI,DIM,1.8)
	slider(1008.,237.,3.,665.,rows.size(),max_rows,top)
	if cursor<rows.size():
		var item:Dictionary=rows[cursor]
		var x:=1114.
		var available:bool=file.journal.opened.has(item.id)
		tracked(x,280.,"CHAPTER   "+str(item.chapter).pad_zeros(2),22,3.,AMBER,MONO)
		label(x,360.,item.get("chapter_name","") if available else "未抵达",42,PAPER,BOLD)
		body(x,461.,item.get("description","") if available else "继续行动，抵达新地点后可在这里重新出发。",623.,27,GRAY,44.)
		if available:
			strip(x,795.,1719.,795.,RULE)
			label(x,853.,item.title,28,PAPER,MEDIUM)
			angle(1701.,853.,12.,1,AMBER)
	footer([["Esc","B","返回","back"],["↑ ↓","十字键","选择地点","down"],["Q / E","LB / RB","切换章节","next"],["Enter","A","出发","accept"]])

func credits() -> void:
	backdrop(.69)
	var chapter_info:Array=rows[cursor]
	var stage_y:=age
	var k:=1. if reduced or stop_roll else minf(.25+.75*smoothstep(.0,.52,credit_time),1.-smoothstep(6.31,6.6,credit_time)*.68)
	var x:=153.
	alpha=k
	tracked(x+3.,242.,"0"+str(cursor+1)+"    /    "+chapter_info[2],23,4.8,accent,MONO)
	if cursor==0:
		mark.print_on(self,origin+Vector2(x,315.),1.338,col(PAPER),.67)
		draw_set_transform(origin)
	else:label(x,374.,chapter_info[1],60,PAPER,BOLD)
	rect(x+3.,475.,71.,4.,AMBER)
	label(x,564.,chapter_info[3],30,PAPER,MEDIUM)
	body(x,659.,chapter_info[4],830.,26,GRAY,42.)
	alpha=1.
	for i in CREDITS.size():
		var x0:=151.+i*112.
		rect(x0,889.,98.,3.,RULE)
		if i<cursor:rect(x0,889.,98.,3.,accent)
		elif i==cursor:rect(x0,889.,98.*clampf(credit_time/6.6,0.,1.),3.,AMBER)
	footer([["Esc","B","返回","back"],["← →","十字键","翻页","next"],["F","X","继续" if stop_roll else "暂停","action"]])
