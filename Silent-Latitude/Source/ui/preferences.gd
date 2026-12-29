extends "res://ui/base_screen.gd"
var rebinding:=-1
var drag_key:=""
var before:Dictionary={}
var section_cursors:=[0,0,0,0,0]
var video_saved:={}
var wait_display:=.0
var displaced:=""
var last_preset:=-1
const NOTES={
	"vsync":"抑制画面撕裂。关闭后可降低输入延迟。",
	"cap":"较低的上限有助于降低耗电和发热。",
	"fov":"调整垂直视角。提高视角可看见更宽的视野，远景物体会变小。",
	"master":"控制所有声道。进入游戏后，耳机能帮助你辨明脚步、敲击和机械运转的方向。",
	"score":"剧情配乐、片头和战斗音乐的相对音量。",
	"voice":"救援频道、角色、广播和录音的相对音量。",
	"foley":"装备动作、机械、声呐与界面提示音。",
	"wind":"海浪、风雪及设施内的背景声。",
	"sens":"调整鼠标转向速度。精确瞄准时会有额外的减速。",
	"pad":"调整手柄右摇杆的转向速度。",
	"invert":"开启后，向上移动鼠标或推摇杆会向下看。",
	"toggle_aim":"选择持续按住，或在瞄准与常规视野间切换。",
	"toggle_crouch":"蹲伏能降低移动噪声，还能钻过低矮管道。",
	"toggle_run":"切换模式下，停止移动、蹲下或瞄准都会结束冲刺。",
	"caption":"显示中文对白和重要的声音提示。即使关闭，终端上仍会保留来电记录。",
	"caption_box":"给字幕增加深色底板，便于在雪地和明亮灯光下阅读。",
	"reticle":"调整工具准星的外观。",
	"shake":"降低受击、重型设备和后坐产生的镜头震动。",
	"bob":"调整行走和跑动时视角的上下起伏。",
	"color_mode":"改变引导标记和仪表强调色。警报和状态同时用形状与文字区分。",
	"ui_scale":"缩放作业提示、穿戴显示和终端正文。字幕大小可单独调整。",
	"tutorial":"显示初次操作教学和载具常用按键。必要的作业面板会保留。",
	"hold_time":"调整跳过过场动画所需的按住时间。"
}
const WIDTH:=967.
const LEFT:=144.
const X1:=556.
const X2:=886.
const ROW:=65.
const START:=337.

func open(id:String,data:Dictionary={}) -> void:
	super.open(id,data)
	video_saved={}
	wait_display=.0
	rebinding=-1
	drag_key=""
	section_cursors=[0,0,0,0,0]
	before=file.options.duplicate(true)
	set_tab(data.get("tab",0))

func set_tab(index:int) -> void:
	section_cursors[tab]=cursor
	tab=posmod(index,Profile.PANELS.size())
	cursor=section_cursors[tab]
	if tab==4:
		rows=Controls.DEFAULTS.keys()
		rows.erase(Controls.PAUSE)
		rows.erase(Controls.SKIP)
	else:rows=Profile.PANELS[tab]
	max_rows=10
	top=0
	align_focus()
	over=""
	areas.clear()
	queue_redraw()

func back() -> void:
	if not file.settings():note(file.error)
	emit_action("back")

func apply_key(key:String) -> void:
	if key=="binds":file.options.binds=keys.as_dict()
	use_options(file.options)
	keys.configure(file.options)
	requested.emit("setting",key)

func apply_video() -> void:
	if file.options.display==before.display and file.options.window==before.window:return
	video_saved={"display":before.display,"window":before.window}
	wait_display=14.
	apply_key("display")
	ask("保留当前显示方式？","若没有确认，将在 14 秒后自动恢复先前的显示方式。","keep_video",null,"保留","还原")
	yes=true

func restore_video() -> void:
	if video_saved.is_empty():return
	file.options.display=video_saved.display
	file.options.window=video_saved.window
	video_saved={}
	wait_display=.0
	modal={}
	apply_key("display")
	note("已恢复原显示方式。")

func on_confirm(id:String,value:Variant) -> void:
	if id=="keep_video":
		before.display=file.options.display
		before.window=file.options.window
		wait_display=.0
		video_saved={}
		sound.emit("accept")
	elif id=="defaults":
		if tab==4:
			keys.binds=Controls.DEFAULTS.duplicate()
			keys.index_binds()
			apply_key("binds")
		else:
			for k in rows:file.options[k]=Profile.DEFAULTS[k]
			apply_key("all")
			apply_video()
		sound.emit("accept")
		note("已恢复本页默认设置。")
	else:super.on_confirm(id,value)

func tick(dt:float) -> void:
	super.tick(dt)
	if wait_display>0. and not video_saved.is_empty():
		wait_display-=dt
		if wait_display<=0.:restore_video()
		elif not modal.is_empty():modal.question="若没有确认，将在 %d 秒后自动恢复先前的显示方式。"%ceili(wait_display)

func listen(e:InputEvent) -> bool:
	if not visible or rebinding<0:return false
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_B:rebinding=-1
		return true
	if not (e is InputEventKey or e is InputEventMouseButton) or not e.is_pressed():return true
	if e is InputEventKey and e.echo:return true
	var code:=Controls.physical(e)
	if code==KEY_ESCAPE:
		rebinding=-1
		sound.emit("back")
	elif keys.bind_key(rebinding,e):
		rebinding=-1
		apply_key("binds")
		sound.emit("accept")
		note("按键已更新。")
	else:
		sound.emit("deny")
		if Controls.can_bind(rebinding,code):
			note("不能把滚轮换给其他动作。请先选一个未占用的按键。")
		elif code in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN]:
			note("滚轮只能用于切换装备。")
		else:
			note("这个按键不可用，请选择其他按键。")
	queue_redraw()
	return true

func accept(token:String,pos:Vector2,has_pad:=false) -> void:
	if rebinding>=0:return
	if token=="release":
		drag_key=""
		return
	if token=="move" and drag_key!="":
		mouse=pos-origin
		adjust_to_mouse()
		return
	var was_video:=not video_saved.is_empty()
	super.accept(token,pos,has_pad)
	if was_video and modal.is_empty() and not video_saved.is_empty():restore_video()

func adjust_to_mouse() -> void:
	if drag_key=="":return
	var steps:Array=Profile.STEPS[drag_key]
	var amount:=clampf(inverse_lerp(X1,X2,mouse.x),0.,1.)
	var target:=snappedf(lerpf(float(steps[0]),float(steps[1]),amount),steps[2])
	target=clampf(target,steps[0],steps[1])
	if is_equal_approx(file.options[drag_key],target):return
	if file.options[drag_key] is int:file.options[drag_key]=roundi(target)
	else:file.options[drag_key]=target
	apply_key(drag_key)
	queue_redraw()

func act(id:String) -> void:
	if id.begins_with("tab."):
		set_tab(id.get_slice(".",1).to_int())
		sound.emit("focus");return
	if id in ["next","prev","tab"]:
		set_tab(tab+(-1 if id=="prev" else 1))
		sound.emit("focus");return
	if id=="back":back();return
	if id=="reset":
		ask("恢复默认设置","当前「"+Profile.CATEGORIES[tab]+"」页的所有改动都会丢失。","defaults",null,"恢复","取消")
		return
	if id=="adjust":
		drag_key=rows[cursor]
		adjust_to_mouse()
		return
	if id in ["accept","left","right"]:
		if tab==4:
			if id=="accept":rebinding=rows[cursor];sound.emit("prompt")
			return
		var key:String=rows[cursor]
		if key=="window" and file.options.display!=0:
			note("先切换到窗口模式。")
			sound.emit("deny")
			return
		if file.nudge(key,-1 if id=="left" else 1):
			if key in ["window","display"]:apply_video()
			else:apply_key(key)
			sound.emit("focus")
		return
	super.act(id)

func _draw() -> void:
	if not visible or file==null or rows.is_empty():return
	start()
	areas.clear()
	backdrop()
	band("设置","SYSTEM   /   "+str(tab+1).pad_zeros(2),"按键与设置自动保存")
	tabs(Profile.CATEGORIES,LEFT,240.,235.,tab)
	var val=rows[cursor]
	if tab==4:
		label(839.,299.,"键鼠",20,DIM,BOOK,1)
		label(1013.,299.,"手柄",20,DIM,BOOK,1)
	for i in range(top,mini(top+max_rows,rows.size())):
		var y:=START+(i-top)*ROW
		var active:=cell(LEFT,y,WIDTH,ROW-2.,i)
		if tab==4:
			var code:int=rows[i]
			label(LEFT+27.,y,Controls.LABELS[code],26,PAPER if active else GRAY,MEDIUM)
			label(839.,y,keys.hint(code,true),25,WHITE if active else GRAY,MEDIUM,1)
			label(1013.,y,Controls.PAD_NAMES.get(code,"—"),24,accent if code in Controls.PAD_NAMES else DIM,MEDIUM,1)
			continue
		var key:String=rows[i]
		var fixed:bool=key=="window" and file.options.display!=0
		var c:=DIM if fixed else (PAPER if active else GRAY)
		label(LEFT+27.,y,Profile.LABELS[key],26,c,MEDIUM)
		var number:bool=key in Profile.STEPS and not key in Profile.OPTIONS and key!="window"
		if number:
			var limits:Array=Profile.STEPS[key]
			var f:=inverse_lerp(limits[0],limits[1],file.options[key])
			var dot:=lerpf(X1,X2,f)
			rect(X1,y-2.5,X2-X1,5.,LINE)
			rect(X1,y-2.5,dot-X1,5.,accent if active else GRAY)
			rect(dot-3.5,y-9.,7.,18.,WHITE if active else GRAY)
			make_area(Rect2(X1-19.,y-27.,X2-X1+38.,54.),"adjust",i)
		label(983. if number else 870.,y,file.value_text(key),25,c,MEDIUM,1)
		if not fixed:
			var x:=501. if number else 699.
			angle(x,y,10.,-1,AMBER if active else MUTED,2.36)
			angle(1072.,y,10.,1,AMBER if active else MUTED,2.36)
			make_area(Rect2(x-29.,y-29.,58.,58.),"left",i)
			make_area(Rect2(1043.,y-29.,58.,58.),"right",i)
	slider(1127.,START-31.,3.,ROW*max_rows,rows.size(),max_rows,top)
	strip(1176.,315.,1176.,914.,RULE)
	var x:=1239.
	var caption:String=Controls.LABELS[val] if tab==4 else Profile.LABELS[val]
	label(x,350.,caption,33,PAPER,BOLD)
	var help_text:String=Profile.HELP.get(val,NOTES.get(val,""))
	if tab==4:help_text="按下新的键盘或鼠标按键。已分配的按键会互换，滚轮仅可切换装备。\n\nEsc 取消。手柄使用固定布局。"
	if tab!=4 and val=="caption_size":help_text="字幕会跟随播放自动换行。下方展示当前字号。"
	var bottom:=body(x,423.,help_text,520.,25,GRAY,40.)
	if tab!=4:
		var current=file.options[val]
		file.options[val]=Profile.DEFAULTS[val]
		var factory:=file.value_text(val)
		file.options[val]=current
		label(x,bottom+42.,"默认值",23,DIM)
		label(1750.,bottom+42.,factory,24,PAPER,MEDIUM,2)
		if val in ["caption_size","caption","caption_box"]:
			if file.options.caption_box:rect(1224.,743.,551.,98.,Color(0.,.014,.022,.86))
			label(1498.,788.,"你也听见了吗？",roundi(32*box_size),PAPER,MEDIUM,1,-1.,4)
		if val in ["color_mode","reticle","hud","ui_scale","guide","solid_hud"]:
			if val=="solid_hud":
				gradient(Rect2(x-16.,716.,533.,141.),Color("b3c2cf"),Color("445562"))
				if current:rect(x,744.,387.,84.,Color("03101bf3"))
				else:shade(Vector2(x+154.,786.),310.,83.,Color("071422b7"))
			hexagon(x+36,785.,23.,accent,false,PI*.5,2.7)
			circle(x+36,785.,4.7,accent)
			label(x+93.,785.,"南栈桥    46 m",roundi(25.*ui_scale),PAPER,MEDIUM)
		if val=="exposure":
			for i in 9:
				var g:=pow(float(i)/8.,1.71)
				rect(x+i*55.,758.,53.,66.,Color(g,g,g))
	if tab!=4 and val=="fov":label(x,752.,"默认纵向 71°",26,accent,MEDIUM)
	footer([["Esc","B","返回","back"],["Q / E","LB / RB","切换分类","next"],["Enter","A","改键" if tab==4 else "调整","accept"],["R","Y","恢复本页默认","reset"]])
	modal_box()
	if rebinding>=0:
		areas.clear()
		full(Color(.0,.01,.02,.81))
		label(960.,439.,"更改按键",33,accent,BOLD,1)
		label(960.,533.,"为「"+Controls.LABELS[rebinding]+"」按下新按键",40,PAPER,MEDIUM,1)
		label(960.,623.,"按 Esc 取消",25,GRAY,BOOK,1)
		if hint_time>0.:label(960.,711.,hint,24,AMBER,MEDIUM,1)
