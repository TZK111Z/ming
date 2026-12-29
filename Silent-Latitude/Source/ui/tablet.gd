extends "res://ui/base_screen.gd"
## Personal terminal. The archive shows all found material. A character in the
## field only has the entries recovered during their current expedition.
const Field=preload("res://core/expedition.gd")
const Chart=preload("chart.gd")
const Machines=preload("res://core/automaton.gd")
const Route=preload("res://travel/voyage.gd")
const NAMES={"voyage":"航程","map":"地图","suit":"装备","log":"现场档案","radio":"通讯","guide":"手册","awards":"成就","bench":"装备改装","make":"耗材装配","report":"行动记录"}
const TOPICS=[
	["救援须知","每一处设备都有自己的检修铭牌。靠近时看向按钮、转轮或铭牌，看到操作提示后按下交互键。\n\n橙色六边形标记当前目标，内侧箭头表示途经点。看不到路线时，使用定位功能。需要看清布局时可随时打开地图。"],
	["声呐与潜行","按一下声呐键，脉冲会沿舱壁传播。接收到回声的机械会短暂显示型号、耐久和弱点。\n\n脉冲也会暴露位置。准备好退路再发射。没有被发现时可以蹲下绕过检修机，或从背后近战。"],
	["对付检修机","先观察传感器朝向。发亮的传感器通常比较薄弱。移动瞄准，趁机械刚刚出手时还击。\n\n有些机器的正面装甲可以挡下铆钉。横移绕到侧面，或用连续冲击使它失衡。注意装甲落下时露出的机芯。"],
	["声诱饵","把声诱饵扔到岔道、隔间或遮挡物后方。听到声响的巡逻机会偏离原先的路线。\n\n已经看见你时，机械不会轻易放弃追踪。先脱离视线，再利用声音甩开追兵。"],
	["防护服与补给","白条是耐久，青色细条是替换装甲。装甲可优先承受部分普通冲击。急救剂能修补耐久。\n\n奔跑和跳跃会消耗体力。体力耗尽后需要短暂休息。\n\n在补给箱中寻找电气元件，到工位改装装备或制作耗材。"],
	["工具的使用","D-12 铆钉枪适合点射，持续开火的后坐力会推高枪口。\n\nB-6 破拆器适合近距离，散射弹片能同时伤到多个部件。\n\nL-4 磁轨矛蓄满后自动发射，可以穿透一条直线上的多台机械。按住发射键蓄力，提前松手即可取消。"],
	["危险区域","圆形警示表示抛射物的预计落点。离开圆心，利用立柱和转角遮挡。\n\n重型设备砸地后会产生冲击波，在波前接近时起跳。屏幕边缘的尖角提示正在蓄力的攻击方向。"],
	["维护屏","电路和管网需要连接输入与输出，检查所有尚未亮起的接头。带锁的部分不能旋转。\n\n调压时留意旋钮旁的增减说明。匹配声呐回波时先确认周期，再调整振幅与相位。\n\n每次操作均可撤销。可以在辅助设置中关闭单步提示。"],
	["K-26 履带车","松开油门滑行，在转弯前刹车。横风和冰面会延长制动距离。靠近作业点时留意停车框，停稳以后再操作。\n\n吊装时让卷盘留在右后方，车尾绞盘会接管对位。遇到雪墙遮挡视线可以扫描导标，偏离路面时可以让履带回正。"],
	["H42 遥控潜器","左右转动镜头改变航向。抬头或低头只改变视角，前进时同时按上浮或下潜键调整深度。停在作业点旁，用操作键对位，发射键伸爪。\n\n左右移动调节阀轮，按住近摄键可以微调。遇到两根管线时先切换卡箍，再用声呐检查标记。水听器调准后，每次能听到三下敲击。"],
	["红隼号救援船","船开动后，水流会继续推动船身。开阔水面可用快航。靠近吊机、漂浮物和泊位前，把船头对正，反推到安全速度再收放缆绳。\n\n靠近浮冰时扫描。先看雷达上冰隙的移动方向，再根据预估位置修正航向。如果搁浅，按住脱困键返回安全水域。"],
	["存档与重玩","目标推进后会在安全时自动记录。暂停菜单中可以存入四个独立槽位，快速保存另占一个槽位。\n\n选择重玩章节会替换自动检查点。重玩前建议保留一份手动存档。已找回的档案可以在主菜单的档案室查看。"]
]
const KIT_DETAILS=[
	["D-12 铆钉枪","每秒可打出数枚复合铆钉，适合轻型机械和传感器。短点射更稳定。"],
	["B-6 破拆器","近距离冲开装甲。弹片随距离散开，适合走廊、舱门和转角。"],
	["L-4 磁轨矛","按住蓄力，蓄满自动发射。提前松手可取消。能穿透一条直线上的多台机械。"]
]
var chart:=Chart.new()
var strip_clip:=Control.new()
var mission:Field
var trip:Route
var suit:Kit
var page_tabs:=[]
var branch:=""
var indexes:={}
var log_entries:=[]
var calls:=[]
var locked_camera:=false
var selected_item:={}
var owners:Dictionary={}
var text_scroll:=0
var max_scroll:=0
var line_space:=42.
var dragging:=false
var last_mouse:=Vector2.ZERO
var map_tools:=false
var playing:=""
var focused:=""
var appearance:=""
var category:=""
var read_time:=0.
var right_box:=Rect2(776.,305.,979.,577.)
var hover_name:=""
var lower_edge:=883.
var marks:Dictionary={}
var purchase:=false

func _ready() -> void:
	super._ready()
	add_child(strip_clip)
	strip_clip.clip_contents=true
	strip_clip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip_clip.add_child(chart)
	strip_clip.visible=false
	_position_chart()
	resized.connect(_position_chart)

func _position_chart() -> void:
	if not strip_clip:return
	strip_clip.position=origin+chart.crop.position
	strip_clip.size=chart.crop.size
	chart.position=Vector2.ZERO
	chart.size=chart.crop.size
	chart.accent=accent
	chart.queue_redraw()

func open(id:String,data:Dictionary={}) -> void:
	super.open(id,data)
	mission=data.get("mission")
	trip=data.get("trip")
	suit=mission.gear if mission else data.get("kit")
	text_scroll=0
	max_scroll=0
	playing=data.get("playing","")
	dragging=false
	indexes={}
	branch=""
	page_tabs=[]
	log_entries=[]
	calls=[]
	focused=""
	_position_chart()
	strip_clip.visible=false
	if mission:chart.read_field(mission)
	for key in file.journal.records:
		if page=="archive" or not suit or key in suit.artifacts:
			log_entries.push_front(file.journal.records[key])
	calls=data.get("calls",[]).duplicate()
	calls.reverse()
	match page:
		"tablet":
			if mission:page_tabs.append("map")
			if trip:page_tabs.append("voyage")
			if suit and not trip:page_tabs.append("suit")
			page_tabs.append_array(["log","radio","guide","report"])
		"archive":page_tabs=["log","radio","guide","awards","report"]
		"bench":page_tabs=["bench","make"]
		"record":
			branch="record"
			rows=[supplied.get("entry",{})]
		"decision":
			branch="decision"
			rows=supplied.get("options",[]).duplicate()
	max_rows=8
	if not page_tabs.is_empty():
		var start:=page_tabs.find(data.get("tab","map"))
		section(maxi(0,start))
	queue_redraw()

func exit() -> void:
	strip_clip.visible=false
	chart.mission=null
	mission=null
	trip=null
	suit=null
	super.exit()

func run_modal(id:String) -> void:
	super.run_modal(id)

func on_confirm(id:String,value:Variant) -> void:
	if id=="purchase":
		if purchase_item(value):sound.emit("linked")
		else:sound.emit("deny")
	elif id=="decide":emit_action("decide",value)
	else:super.on_confirm(id,value)

func section(i:int) -> void:
	if branch!="":indexes[branch]=cursor
	tab=posmod(i,page_tabs.size())
	branch=page_tabs[tab]
	top=0
	max_rows=8
	max_scroll=0
	text_scroll=0
	dragging=false
	over=""
	areas.clear()
	rows=[]
	strip_clip.visible=branch=="map"
	match branch:
		"map":
			_position_chart()
			chart.queue_redraw()
		"voyage":
			rows=trip.passage()
			indexes.voyage=rows.size()-1
		"log":rows=log_entries
		"radio":rows=calls
		"guide":
			rows=TOPICS.duplicate(true)
			rows.push_front(["操作一览",""])
		"suit":
			for q in 3:
				if suit.guns[q]:rows.append(["tool",q])
			for q in Kit.PARTS.size():
				if suit.upgrades.has(Kit.PARTS[q]):rows.append(["part",q])
			rows.append(["bag",0])
		"report":
			rows=[["当前行动" if suit else "历次行动",""]]
			if suit:
				for key in suit.decisions:rows.append(["decision",key])
		"awards":
			rows=supplied.get("awards",[])
		"bench":rows=Kit.PART_NAMES
		"make":rows=Kit.DEPOT
	cursor=clampi(indexes.get(branch,0),0,maxi(0,rows.size()-1))
	align_focus()
	queue_redraw()

func change(i:int) -> bool:
	var ok:=super.change(i)
	if ok:
		text_scroll=0
		max_scroll=0
	return ok

func _within(pos:Vector2) -> bool:return chart.crop.has_point(pos-origin)

func accept(token:String,pos:Vector2,has_pad:=false) -> void:
	if not visible:return
	if branch=="map" and page=="tablet" and modal.is_empty():
		var here:=pos-origin-chart.crop.position
		if token=="release":
			dragging=false
			return
		if token=="move":
			chart.pointer=here
			chart.queue_redraw()
			if dragging:chart.pan(last_mouse-here)
			last_mouse=here
			if dragging:return
		if token in ["scroll_up","scroll_down"]:
			chart.scale_view(1. if token=="scroll_up" else -1.,here if _within(pos) else chart.size*.5)
			return
		if token=="click" and _within(pos):
			dragging=true
			last_mouse=here;return
	if token in ["scroll_up","scroll_down"] and (branch=="record" or right_box.has_point(pos-origin)) and max_scroll>0:
		text_scroll=clampi(text_scroll+(2 if token=="scroll_down" else -2),0,max_scroll)
		queue_redraw()
		return
	super.accept(token,pos,has_pad)

func act(id:String) -> void:
	if id in ["back","tab","menu"]:
		emit_action("back")
		return
	if id.begins_with("tab."):
		section(id.get_slice(".",1).to_int())
		sound.emit("focus")
		return
	if not page_tabs.is_empty() and id in ["next","prev"]:
		section(tab+(-1 if id=="prev" else 1))
		sound.emit("focus")
		return
	if branch=="map":
		match id:
			"left":chart.pan(px(-58.,0.))
			"right":chart.pan(px(58.,0.))
			"up":chart.pan(px(0.,-58.))
			"down":chart.pan(px(0.,58.))
			"action","in":chart.scale_view(1.,chart.size*.5)
			"inspect","out":chart.scale_view(-1.,chart.size*.5)
			"reset":chart.locate("full")
			"hint","locate":chart.locate("actor")
			"goal":chart.locate("goal")
			"accept":emit_action("track")
		return
	if id in ["right","left","pgdown","pgup"] and max_scroll>0:
		text_scroll=clampi(text_scroll+(5 if id in ["right","pgdown"] else -5),0,max_scroll)
		return
	if page=="record" and id in ["up","down"]:
		text_scroll=clampi(text_scroll+(2 if id=="down" else -2),0,max_scroll)
		return
	if page=="decision" and id in ["left","right"]:
		move(1 if id=="right" else -1);return
	if id in ["accept","action"]:
		if page=="record":
			emit_action("back");return
		if rows.is_empty():return
		match branch:
			"voyage":emit_action("track")
			"decision":
				var q:Dictionary=rows[cursor]
				ask("确认选择",q.get("confirm",q.title),"decide",q.id,"确定")
			"radio","log":
				var rec:Dictionary=rows[cursor]
				if rec.get("voice","")!="":
					playing="" if playing==rec.voice else str(rec.voice)
					emit_action("replay",playing)
				elif branch=="log":emit_action("read",rec)
			"bench","make":order_item()
			"suit":
				if rows[cursor][0]=="tool":emit_action("equip",rows[cursor][1])
				else:note("已装配在防护服上。")
			_:
				if max_scroll>0:
					text_scroll=0 if text_scroll==max_scroll else mini(max_scroll,text_scroll+6)
				else:move(1)
		return
	if id=="map" and "map" in page_tabs:section(page_tabs.find("map"));return
	super.act(id)

func order_item() -> void:
	var mod:=branch=="bench"
	var installed:bool=mod and suit.upgrades.has(Kit.PARTS[cursor])
	var cost:int=Kit.COSTS[cursor] if mod else Kit.PRICE[cursor]
	if installed or not mod and suit.supply_free(cursor)<=0:
		note("已安装。" if mod else ("尚未获得对应工具。" if cursor>=3 and not suit.guns[cursor-3] else "携带量已满。"))
		sound.emit("deny")
		return
	if suit.parts<cost:
		note("还缺 %d 个电气元件。"%(cost-suit.parts))
		sound.emit("deny")
		return
	var item:="「"+str(rows[cursor])+"」"
	ask("安装改件" if mod else "装配耗材","消耗 %d 个电气元件%s%s？"%[cost,"安装" if mod else "装配",item],"purchase",cursor,"确认")

func purchase_item(index:int) -> bool:
	if not suit:return false
	if branch=="bench":
		if not suit.craft(index):return false
		note(Kit.PART_NAMES[index]+"已安装。")
	else:
		var amount:=suit.assemble(index)
		if amount<1:return false
		note(Kit.DEPOT[index]+"    + "+str(amount))
	requested.emit("crafted",{"branch":branch,"index":index})
	return true

func _draw() -> void:
	if not visible or file==null:return
	start()
	areas.clear()
	backdrop(.951)
	if page=="record":
		dossier()
	elif page=="decision":
		decision()
	else:
		var head:="随身终端" if page=="tablet" else ("改装工位" if page=="bench" else "档案室")
		var by:="电气元件   "+str(suit.parts) if page=="bench" else (str(mission.data.title) if mission else str(trip.info.title) if trip else "长明站")
		band(head,"BEACON   /   "+branch.to_upper(),by)
		var labels:=[]
		for k in page_tabs:labels.append(NAMES[k])
		tabs(labels,144.,240.,minf(253.,1630./maxi(1,page_tabs.size())),tab)
		if branch=="map":level_map()
		else:
			listing()
			if not rows.is_empty():
				match branch:
					"log","radio":paper()
					"guide":manual()
					"voyage":voyage_status()
					"suit","bench","make":equipment()
					"awards":badges()
					"report":report()
			var footers:=[["Esc","B","返回","back"],["Q / E","LB / RB","分类","next"],["↑ ↓","十字键","选择","down"]]
			if max_scroll>0:footers.append(["← →","左右","翻页","pgdown"])
			if branch in ["log","radio"] and not rows.is_empty():
				if rows[cursor].get("voice","")!="":
					var say:bool=playing==str(rows[cursor].voice)
					footers.append(["Enter","A","停止回放" if say else "播放录音","accept"])
				elif branch=="log":footers.append(["Enter","A","阅读全文","accept"])
			if branch=="voyage":footers.append(["Enter","A","定位当前目标","accept"])
			if branch in ["bench","make"]:footers.append(["Enter","A","装配","accept"])
			if branch=="suit" and not rows.is_empty() and rows[cursor][0]=="tool":footers.append(["Enter","A","装备","accept"])
			footer(footers)
	modal_box()

func voyage_status() -> void:
	var item:Array=rows[cursor]
	var x:=807.
	var active:=cursor==rows.size()-1
	var title_text:String=trip.info.type_label+"    /    %02d — %02d"%[cursor+1,trip.total]
	label(x,327.,title_text,23,accent,MEDIUM)
	label(1755.,327.,"进行中" if active else "已完成",23,AMBER if active else GREEN,MEDIUM,2)
	var sz:=34
	while sz>24 and tw(item[0],sz,BOLD)>922.:sz-=1
	label(x,392.,item[0],sz,PAPER,BOLD)
	body(x,458.,item[1],906.,roundi(24.*ui_scale),GRAY,39.)
	var by:Dictionary={
		"driving":[[Controls.JUMP,"刹车"],[Controls.INTERACT,"作业"],[Controls.BASH,"切换视角"],[Controls.SCAN,"扫描导标"],[Controls.LIGHT,"切换车灯"],[Controls.LOAD,"履带回正"]],
		"sea":[[Controls.JUMP,"反推稳船"],[Controls.INTERACT,"缆绳作业"],[Controls.RUN,"快航"],[Controls.SCAN,"扫描"],[Controls.BASH,"切换视角"],[Controls.LOAD,"长按脱困"]],
		"ocean":[[Controls.JUMP,"上浮"],[Controls.CROUCH,"下潜"],[Controls.RUN,"加推"],[Controls.SCAN,"声呐检查"],[Controls.LIGHT,"切换灯光"],[Controls.LOAD,"长按脱困"]]
	}
	var bindings:Array=by[trip.kind]
	if trip.kind=="ocean":
		bindings.append_array([[Controls.INTERACT,"对位或确认"],[Controls.FIRE,"操作机械爪"],[Controls.AIM,"近摄或微调"]])
	else:bindings.append_array([[Controls.PING,"定位目标"],[Controls.FORWARD,"前进"],[Controls.BACK,"后退"]])
	strip(x,578.,1753.,578.,RULE)
	for i in bindings.size():
		var key:int=bindings[i][0]
		var mark:=keys.hint(key)
		var xx:=x+float(i%3)*316.
		var yy:=628.+floorf(i/3.)*62.
		var width:=cap(xx,yy,mark,PAPER,20)
		label(xx+width+14.,yy,bindings[i][1],22,GRAY,MEDIUM)
	strip(x,810.,1753.,810.,RULE)
	label(x,868.,"机体  %d%%" % roundi(trip.integrity),24,AMBER if trip.integrity<36. else PAPER,MEDIUM)
	label(x+302.,868.,"航程  %.2f km" % (trip.distance*.001),24,PAPER,MEDIUM)
	label(1753.,868.,"用时  %02d:%02d"%[floori(trip.elapsed/60.),floori(trip.elapsed)%60],24,PAPER,MEDIUM,2)

func level_map() -> void:
	var x:=1262.
	var y:=341.
	label(x,y,mission.section.get("title","长明站"),34,PAPER,BOLD)
	var title0:String=mission.current.get("label","当前地点已完成")
	label(x,y+82.,title0,28,AMBER,MEDIUM)
	body(x,y+143.,mission.current.get("detail",""),496.,roundi(24.*ui_scale),GRAY,36.)
	strip(x,y+254.,1765.,y+254.,RULE)
	var legends:=[["当前位置","作业目标"],["门锁","可通行"],["现场档案","物资"]]
	for j in 3:
		for i in 2:
			var p:=px(x+12.+i*253.,y+319.+j*57.)
			match j*2+i:
				0:polygon(PackedVector2Array([p+px(0.,-13.),p+px(-9.,9.),p+px(0.,5.),p+px(9.,9.)]),accent)
				1:hexagon(p.x,p.y,10.9,AMBER,false,PI*.5,2.4);circle(p.x,p.y,3.9,AMBER)
				2:rect(p.x-9.,p.y-2.6,18.,5.2,RED)
				3:rect(p.x-9.,p.y-1.,18.,2.,GREEN)
				4:outline(p.x-6.,p.y-8.,12.,16.,GRAY);strip(p.x-3.,p.y-3.,p.x+3.,p.y-3.,GRAY);strip(p.x-3.,p.y+2.,p.x+3.,p.y+2.,GRAY)
				5:rect(p.x-8.,p.y-1.5,16.,3.,PAPER);rect(p.x-1.5,p.y-8.,3.,16.,PAPER)
			label(p.x+32.,p.y,legends[j][i],23,GRAY)
	for i in 4:
		var col0:=[["−","out"],["+","in"],["定位","locate"],["目标","goal"]][i] as Array
		var bx:float=x+[0.,69.,164.,325.][i]
		var w:=52. if i<2 else 133.
		var hi:=make_area(Rect2(bx,829.,w,53.),col0[1])
		outline(bx,829.,w,53.,accent if hi else Color("648191"))
		label(bx+.5*w,855.,col0[0],22,PAPER,MEDIUM,1)
	footer([["Tab","B","返回","back"],["Q / E","LB / RB","分类","next"],["方向键","十字键","平移",""],["F / X","X / RS","缩放","in"],["R","Y","复位","reset"],["Enter","A","显示路线","accept"]])

func _name(item:Variant) -> String:
	match branch:
		"log","radio","awards":return item.get("title",item.get("speaker",""))
		"bench","make":return str(item)
		"report":
			if item[0]=="decision":return supplied.get("decisions",{}).get(item[1],{}).get("title",item[1])
			return item[0]
		"suit":
			match item[0]:
				"tool":return Kit.NAMES[item[1]]
				"part":return Kit.PART_NAMES[item[1]]
				_:return "物资清单"
		_:return item[0]

func listing() -> void:
	if rows.is_empty():
		var generic:="通讯频道还没有新的内容。" if branch=="radio" else "在长明站调查文件、录音机和个人物品，找到的档案会保存在这里。"
		if branch=="awards":generic="尚未获得行动勋章。"
		label(960.,507.,"暂无记录",37,PAPER,BOLD,1)
		body(960.,598.,generic,741.,26,GRAY,42.,BOOK,1)
		return
	var s:=75.
	for i in range(top,mini(rows.size(),top+max_rows)):
		var y:=345.+s*(i-top)
		var item=rows[i]
		var active:=cell(144.,y,541.,s-3.,i)
		var c:=PAPER if active else GRAY
		label(176.,y,"%02d"%(i+1),22,AMBER if active else DIM,MONO)
		var title0:=_name(item)
		var width:=370. if not branch in ["radio","log"] else 408.
		if tw(title0,25,MEDIUM)>width:
			while tw(title0+"…",25,MEDIUM)>width and title0.length()>1:title0=title0.left(-1)
			title0+="…"
		label(241.,y,title0,25,c,MEDIUM)
		match branch:
			"bench":
				if suit.upgrades.has(Kit.PARTS[i]):label(644.,y,"已装",21,GREEN,MEDIUM,2)
				else:label(645.,y,str(Kit.COSTS[i]),24,c,MONO,2)
			"make":label(644.,y,str(Kit.PRICE[i]),24,c,MONO,2)
			"suit":
				if item[0]=="tool" and suit.selected==item[1]:circle(639.,y,5.,accent)
			"voyage":
				if i<rows.size()-1:
					strip(635.,y,641.,y+6.,GREEN,2.)
					strip(641.,y+6.,654.,y-7.,GREEN,2.)
				else:hexagon(644.,y,9.,AMBER,false,PI*.5,2.)
			"awards":
				if item.get("earned",false):hexagon(644.,y,8.,AMBER)
			"log","radio":
				if str(item.get("voice",""))!="" and str(item.voice)==playing:
					for j in 4:
						var h:=11.+10.*sin(canvas_time*8.9+j*.82)
						rect(639.+j*5.,y-h*.5,3.,h,accent)
	slider(694.,309.,3.,s*max_rows,rows.size(),max_rows,top)
	strip(742.,311.,742.,911.,RULE)

func scroll_body(t:String,x:float,y:float,w:float,h:float,font:=26,colour:=PAPER) -> void:
	var sz:=roundi(font*ui_scale)
	var lead:=sz*1.614
	var capacity:=maxi(1,floori(h/lead))
	var lines:=wrap_lines(t,sz,w)
	max_scroll=maxi(0,lines.size()-capacity)
	text_scroll=clampi(text_scroll,0,max_scroll)
	for i in range(text_scroll,mini(text_scroll+capacity,lines.size())):
		label(x,y+(i-text_scroll)*lead,lines[i],sz,colour)
	if max_scroll>0:
		var length:=h*capacity/lines.size()
		var q:=x+w+29.
		var a:=y-sz*.5
		rect(q,a,4.,h,RULE)
		rect(q,a+(h-length)*text_scroll/max_scroll,4.,length,accent)
		make_area(Rect2(q-14.,a,32.,h*.5),"pgup")
		make_area(Rect2(q-14.,a+h*.5,32.,h*.5),"pgdown")

func paper() -> void:
	var entry:Dictionary=rows[cursor]
	var x:=822.
	var name0:String=entry.get("title",entry.get("speaker",""))
	var source:String=entry.get("from",entry.get("zone",""))
	var voice:String=entry.get("voice","")
	var has_audio:=voice!=""
	tracked(x,349.,"AUDIO   /   "+str(cursor+1).pad_zeros(2) if has_audio else "FIELD NOTE   /   "+str(cursor+1).pad_zeros(2),21,2.6,accent,MONO)
	label(x,424.,name0,36,PAPER,BOLD,0,889.)
	label(x,484.,source,22,DIM,MEDIUM)
	strip(x,522.,1720.,522.,RULE)
	scroll_body(entry.get("body",entry.get("text","")),x,588.,876.,264. if has_audio else 330.,26,GRAY)
	if has_audio:
		waveform(x,866.,773.,voice,playing==voice)
		if not entry.has("seconds"):return
		label(1718.,866.,str(ceili(entry.seconds))+" s",22,PAPER,MONO,2)

func waveform(x:float,y:float,w:float,voice:String,active:bool) -> void:
	var r:=RandomNumberGenerator.new()
	r.seed=absi(voice.hash())+8
	var n:=117
	var at:=fposmod(canvas_time*.123,1.)
	for i in n:
		var phase:=float(i)/n
		var h:=3.+51.*r.randf_range(.18,1.)*(.2+.8*absf(sin(phase*21.)*cos(phase*11.86)))
		if active and not reduced:h*=.82+.39*sin(canvas_time*7.+i*.14)
		var c:=accent if active else DIM
		if active and absf(phase-at)<.086:c=PAPER
		rect(x+i*w/n,y-h*.5,w/n*.54,h,c)

func dossier() -> void:
	var entry:Dictionary=rows[0]
	var left:=388.
	var w:=1129.
	rect(left-63.,81.,w+126.,848.,Color("132632d9"))
	rect(left-63.,81.,119.,5.,AMBER)
	tracked(left,149.,"BEACON  /  FIELD NOTE",21,3.4,accent,MONO)
	label(left+w,149.,entry.get("from","长明站"),23,GRAY,MEDIUM,2)
	label(left,233.,entry.get("title","记录"),41,PAPER,BOLD)
	strip(left,293.,left+w,293.,LINE)
	scroll_body(entry.get("body",""),left,361.,w,501.,27,PAPER)
	var footers:=[["Esc","B","收起","back"]]
	if max_scroll>0:footers.append(["↑ ↓","十字键","滚动","pgdown"])
	footers.append(["Enter","A","继续","accept"])
	footer(footers)

func manual() -> void:
	var x:=819.
	var item:Array=rows[cursor]
	label(x,355.,item[0],37,PAPER,BOLD)
	strip(x,417.,1748.,417.,RULE)
	if cursor:
		scroll_body(item[1],x,478.,882.,423.,26,GRAY)
		return
	var table:=Controls.DEFAULTS.keys()
	var tt:=""
	var a:=0
	while a<table.size():
		var key:int=table[a]
		var info:=Controls.describe(keys.binds[key])
		var pad_name:String=Controls.PAD_NAMES.get(key,"—")
		tt+=Controls.LABELS[key]+"     "+info+"    /    "+pad_name
		a+=1
		if a<table.size():tt+="\n"
	scroll_body(tt,x,462.,856.,451.,24,GRAY)

func equipment() -> void:
	var item=rows[cursor]
	var title0:=_name(item)
	var desc:=""
	var kind:=""
	var right:=""
	var cost:=0
	var category_title:=""
	var fields:=[]
	var installed:=false
	var note0:=""
	var x:=823.
	match branch:
		"suit":
			if item[0]=="tool":
				var i:int=item[1]
				kind="TOOL   /   0"+str(i+1)
				category_title="作业工具"
				desc=KIT_DETAILS[i][1]
				right="当前装备" if suit.selected==i else "可更换"
				fields=[["装填",str(suit.mags[i])+" / "+str(suit.magazine(i))],["备弹",str(suit.rounds[i])+" / "+str(Kit.SPEC[i].reserve)],["弹药类型",Kit.AMMO_NAMES[i]],["有效射程",str(Kit.SPEC[i].range)+" m"]]
			elif item[0]=="part":
				kind="SUIT   /   UPGRADE"
				category_title="已安装改件"
				desc=Kit.EFFECTS[item[1]]
				right="已生效"
				installed=true
			else:
				kind="INVENTORY"
				category_title="随身装备"
				desc="在补给点恢复防护服的耐久，或用回收元件装配新的耗材。"
				fields=[["防护服耐久","%d / %d"%[ceili(suit.hp),int(suit.cap())]],["装甲",str(ceili(suit.plates))+" / 50"],["急救剂",str(suit.kits)+" / 5"],["声诱饵",str(suit.lures)+" / 5"],["电气元件",str(suit.parts)]]
		"bench":
			kind="WORKSHOP   /   0"+str(cursor+1)
			category_title=["工具改件","防护服改件","声呐与屏蔽"][floori(cursor/3.)]
			desc=Kit.EFFECTS[cursor]+"。"
			installed=suit.upgrades.has(Kit.PARTS[cursor])
			cost=Kit.COSTS[cursor]
			if installed:right="已安装"
			elif suit.parts<cost:right="元件不足"
			else:right="可安装"
		"make":
			kind="ASSEMBLY   /   0"+str(cursor+1)
			category_title="消耗品"
			var qty:=mini(Kit.RESTORE[cursor],suit.supply_free(cursor))
			cost=Kit.PRICE[cursor]
			desc=["修补防护服，当前每剂恢复 %d 点耐久。"%int(suit.heal_amount()),"制造可被检修机感知的声音，吸引它们偏离原路线。","装甲覆盖在外层，受到冲击时优先吸收伤害。","补充铆钉枪的复合铆钉。","补充 B-6 使用的近距破拆弹。","补充磁轨矛穿透弹。"][cursor]
			if cursor>=3 and not suit.guns[cursor-3]:right="缺少对应工具"
			elif qty<=0:right="已满"
			elif suit.parts<cost:right="元件不足"
			else:right="可装配"
			note0="本次装配    + %d"%qty
	tracked(x,345.,kind,21,3.2,accent,MONO)
	label(1735.,345.,category_title,24,DIM,MEDIUM,2)
	label(x,426.,title0,38,PAPER,BOLD)
	label(1735.,426.,right,24,GREEN if installed else AMBER,MEDIUM,2)
	strip(x,478.,1735.,478.,RULE)
	var bottom:=body(x,540.,desc,882.,roundi(27.*ui_scale),PAPER,39.*ui_scale)
	if not fields.is_empty():
		for i in fields.size():
			var q:=642.+i*54.
			label(x,q,fields[i][0],23,GRAY)
			label(1726.,q,fields[i][1],24,PAPER,MEDIUM,2)
			strip(x,q+28.,1730.,q+28.,RULE)
	elif branch in ["bench","make"]:
		if note0!="":label(x,640.,note0,25,GRAY,MEDIUM)
		for i in cost:
			var v:=x+24.+i*57.
			hexagon(v,755.,17.,accent if not installed and suit.parts>i else DIM,false,PI/2.,2.4)
			if suit.parts>i and not installed:hexagon(v,755.,8.,accent,true,PI/2.)
		label(x,830.,"需要电气元件    %d"%cost,23,GRAY)
		var r:=Rect2(1428.,724.,302.,88.)
		make_area(r,"accept")
		var possible:=right in ["可安装","可装配"]
		if possible:draw_rect(r,col(accent))
		else:draw_rect(r,col(RULE),false,1.9)
		label(r.get_center().x,r.get_center().y,"确认装配" if possible else right,26,INK if possible else DIM,MEDIUM,1)

func badges() -> void:
	var item:Dictionary=rows[cursor]
	var earned:bool=item.get("earned",false)
	var x:=1282.
	var c:=AMBER if earned else DIM
	hexagon(x,479.,87.,c,false,PI/2.,3.)
	hexagon(x,479.,76.,c,false,PI/2.,1.)
	if earned:
		strip(x-34.,480.,x-10.,505.,c,6.)
		strip(x-10.,505.,x+35.,452.,c,6.)
	else:
		outline(x-24.,474.,48.,34.,c,2.6)
		arc(x,474.,17.,PI,TAU,c,2.6)
	label(x,652.,item.title,35,PAPER,BOLD,1)
	body(x,737.,item.get("text",""),772.,25,GRAY,38.,MEDIUM,1)
	label(x,860.,"已获得" if earned else "未获得",24,c,MEDIUM,1)

func report() -> void:
	var list:=[]
	if cursor!=0 and suit:
		var key:String=rows[cursor][1]
		var decision0:Dictionary=supplied.get("decisions",{}).get(key,{})
		var option:String=str(suit.decisions.get(key,""))
		label(818.,364.,decision0.get("title","现场决定"),35,PAPER,BOLD)
		body(818.,478.,decision0.get("labels",{}).get(option,option),866.,26,GRAY,43.)
		return
	if suit:
		list=[["到访地点",str(suit.history.size())],["已调查档案",str(suit.artifacts.size())],["发出声呐",str(int(suit.totals.scans))],["解除机械威胁",str(int(suit.totals.kills))],["整备次数",str(int(suit.totals.craft))],["步行距离","%.2f km"%(suit.totals.distance*.001)],["行动时间",Profile.duration(suit.seconds)]]
	else:
		var j:=file.journal
		list=[["抵达地点",str(j.opened.size())],["收集档案",str(j.records.size())],["行动勋章",str(j.awards.size())],["执行任务次数",str(j.trips)],["完成结局",str(j.endings.size())],["累计行动时间",Profile.duration(j.playtime)]]
	var x:=824.
	for i in list.size():
		var y:=369.+i*78.
		label(x,y,list[i][0],26,GRAY)
		label(1716.,y,list[i][1],28,PAPER,MEDIUM,2)
		strip(x,y+39.,1718.,y+39.,RULE)

func decision() -> void:
	var hd:String=supplied.get("title","现场决定")
	band(hd,"RESCUE  /  CHANNEL 16",supplied.get("zone",""))
	body(168.,286.,supplied.get("question",""),1492.,roundi(30.*ui_scale),PAPER,46.)
	var n:=maxi(rows.size(),1)
	var step:=minf(184.,443./n)
	for i in rows.size():
		var row:Dictionary=rows[i]
		var y:=486.+step*(i+.5)
		var active:=cell(167.,y,1533.,step-14.,i)
		label(210.,y,"0"+str(i+1),28,AMBER if active else DIM,MONO)
		label(303.,y-24.,row.title,31,PAPER if active else GRAY,BOLD)
		label(303.,y+31.,row.get("detail",""),24,GRAY)
		if active:angle(1643.,y,13.,1,AMBER)
	footer([["Esc","B","暂时离开","back"],["↑ ↓","十字键","选择","down"],["Enter","A","确认","accept"]])
