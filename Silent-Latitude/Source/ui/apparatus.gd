extends "res://ui/base_screen.gd"
## Maintenance unit. The input layer calls the actual board API for every operation.
const Board=preload("res://core/puzzle.gd")
const WIRING=Color("131f28")
const PANEL=Color("0b1820")
const TRACE=Color("415d68")
const LIVE=Color("83dec4")
const CABLE=Color("90a6ae")
const STEEL=Color("496272")
const PASS=Color("8bf3c8")
const OCHRE=Color("e39a4e")
const ITEM={"bearing":"记录交点","sync":"合上断路器","feed":"闭合电路","hydro":"恢复循环","pressure":"固定阀位","echo":"锁定信号","identity":"确认编号"}
const GROUP={"bearing":"DIRECTION FINDER","sync":"BUS TIE","feed":"POWER","hydro":"THERMAL","pressure":"JUNCTION","echo":"RECEIVER","identity":"WATCH"}
const FUNCTION={"bearing":"已锁定","sync":"已同步","feed":"已通电","hydro":"已接入","pressure":"已平衡","echo":"已重合","identity":"已核对"}
const AREA=Rect2(169.,219.,1024.,712.)
const VIRTUAL=Vector2(681,575)
var preview_rig:=false
var board:Board
var clue:=Vector2i(-1,0)
var turn_index:=-1
var turn_clock:=.0
var direction:=1
var finished:=.0
var submitted:=false
var warning:=.0
var notice:=""
var instruction:=""
var show_hints:=true
var cursor_pad:=false
var diagram:=false
var palette:=LIVE
var bpm:=.0
var accepted_time:=.0
var glow_at:=.0
var age_effect:=.0
var last_frame:={}
var update_counter:=0
var preview:=PackedInt32Array()

func open(id:String,data:Dictionary={}) -> void:
	super.open(id,data)
	preview_rig=false
	board=Board.new()
	board.build(data)
	rows=Array(board.cells)
	max_rows=rows.size()
	cursor=board.chosen
	clue=Vector2i(-1,0)
	preview=board.cells.duplicate()
	diagram=board.kind in ["hydro","feed"]
	palette=accent if board.kind!="hydro" else OCHRE
	warning=0.
	submitted=false
	accepted_time=.0
	turn_index=-1
	turn_clock=.0
	show_hints=file.options.hints
	instruction=board.directions
	last_frame={}
	queue_redraw()

func tick(dt:float) -> void:
	if not visible or board==null:return
	super.tick(dt)
	board.step(dt)
	turn_clock=maxf(0.,turn_clock-dt)
	warning=maxf(0.,warning-dt)
	bpm+=dt
	if submitted:
		accepted_time+=dt
		if accepted_time>.44:
			locked=true
			submitted=false
			requested.emit("solved",board.serialize())

func listen(e:InputEvent) -> bool:
	if not visible or board==null:return false
	if locked or submitted:return true
	if e is InputEventMouseButton and e.is_pressed() and e.button_index==MOUSE_BUTTON_RIGHT:
		position_hit(e.position,false)
		if over.begins_with("cell") or over=="add" or over=="minus":
			turn(-1)
			return true
	if board.kind!="identity" or not e is InputEventKey or e.echo or not e.is_pressed():return false
	var code:=int(e.keycode)
	var n:=-1
	if code>=KEY_0 and code<=KEY_9:n=code-KEY_0
	if code>=KEY_KP_0 and code<=KEY_KP_9:n=code-KEY_KP_0
	if n<0:return false
	var diff:=n-board.cells[cursor]
	if diff!=0:turn(diff)
	if cursor<board.width-1:point(cursor+1)
	return true

func point(i:int) -> void:
	if i<0 or i>=board.cells.size():return
	board.chosen=i
	cursor=i
	queue_redraw()

func change(i:int) -> bool:
	var shifted:=super.change(i)
	if board:board.chosen=cursor
	return shifted

func turn(n:int) -> void:
	var was:=board.solved
	preview=board.cells.duplicate()
	if not board.turn(cursor,n):
		sound.emit("deny")
		note("固定接头不能转动。" if diagram else "已到限位。",1.86)
		return
	clue=Vector2i(-1,0)
	turn_index=cursor
	turn_clock=.153 if not reduced else .0
	direction=signi(n)
	if board.solved and not was:
		sound.emit("linked")
		glow_at=board.elapsed
		hint_time=0.
	else:sound.emit("turn")
	queue_redraw()

func attempt() -> void:
	if board.submit():
		submitted=true
		locked=true
		sound.emit("engage")
		glow_at=board.elapsed
	else:
		sound.emit("deny")
		warning=2.36
		notice={"bearing":"检查三座天线的信号强度。","index":"两只卷筒都要对准楔块。","sync":"尚未同步，检查三只仪表。","feed":"断路，检查未点亮的接头。","echo":"波形尚未对齐。","pressure":"液位仍有偏差。","hydro":"检查管道的开口方向。","identity":"编号无效，请重新核对。"}[board.kind]

func help_turn() -> void:
	if not show_hints:note("可在辅助设置中开启提示。",2.5);return
	clue=board.hint()
	if clue.x<0:note("已就绪，可以提交。",2.4);return
	point(clue.x)
	sound.emit("focus")
	board.hint_after=8.
	warning=.0
	queue_redraw()

func rewind() -> void:
	if board.history.is_empty():note("尚无操作可撤销。",2.);return
	board.undo()
	clue=Vector2i(-1,0)
	point(board.chosen)
	turn_clock=.0
	sound.emit("reverse")
	warning=0.

func act(id:String) -> void:
	if submitted or board==null:return
	if id.begins_with("cell."):
		point(id.get_slice(".",1).to_int())
		if diagram:turn(1)
		else:sound.emit("focus")
		return
	if id in ["left","right","up","down"]:
		var dx:=int(id=="right")-int(id=="left")
		var dy:=int(id=="down")-int(id=="up")
		if dy and not diagram:turn(-dy);return
		board.chosen=cursor
		board.move_cursor(dx,dy)
		cursor=board.chosen
		sound.emit("focus")
		return
	match id:
		"prev","minus","scroll_down":turn(-1)
		"next","add","scroll_up":turn(1)
		"accept":
			if board.solved or not diagram:attempt()
			else:turn(1)
		"submit":attempt()
		"undo","action":rewind()
		"reset":
			board.reset()
			clue=Vector2i(-1,0)
			turn_clock=.0
			warning=.0
			point(board.chosen)
			sound.emit("reset")
		"hint","help","inspect":help_turn()
		"menu","back":emit_action("abort")
		_:
			super.act(id)

func _draw() -> void:
	if board==null or not visible:return
	start()
	areas.clear()
	if board.kind=="index":
		winders()
		return
	backdrop(.928)
	band(board.title,"STATION   /   "+GROUP[board.kind],board.label)
	rect(AREA.position.x,AREA.position.y,AREA.size.x,AREA.size.y,Color("03111bb3"))
	corner(AREA.position.x,AREA.position.y,AREA.size.x,AREA.size.y,25.,Color(STEEL,.96),2.2)
	for i in range(0,9):
		var x:=AREA.position.x+i*128.
		strip(x,AREA.position.y-1.,x,AREA.position.y+7.,LINE)
		strip(x,AREA.end.y+1.,x,AREA.end.y-7.,LINE)
	match board.kind:
		"feed","hydro":network()
		"pressure":pumps()
		"echo":scope()
		"bearing":bearing()
		"sync":generators()
		"identity":schedule()
	notes()
	var controls:=[["Esc","B","断开","back"],["方向键","十字键","选择" if diagram else "选择 / 调节","right"],["Q / E","LB / RB","旋转" if diagram else "调节","next"],["Z","X","撤销","undo"],["R","Y","重置","reset"]]
	if show_hints:controls.append(["H","LS","提示","hint"])
	controls.append(["Enter","A","提交" if board.solved or not diagram else "转动","accept"])
	footer(controls)
	if submitted:
		var opacity:=smoothstep(.0,.19,accepted_time)
		full(Color(.0,.04,.06,opacity*.19))

func notes() -> void:
	var left:=1269.
	var heading:=223.
	var c:=PASS if board.solved else accent
	label(left,heading+23.,"维护指令",28,PAPER,BOLD)
	var next_line:=body(left,heading+87.,instruction,493.,roundi(25.*ui_scale),GRAY,38.*ui_scale)
	if not board.note.is_empty() and board.kind!="identity":
		next_line=body(left,next_line+17.,board.note,485.,roundi(21.*ui_scale),AMBER,34.*ui_scale)
	if diagram:
		var y:=maxf(466.,next_line+15.)
		circle(left+10.,y,6.3,palette)
		label(left+35.,y,"有流量" if board.kind=="hydro" else "已接通",22,GRAY)
		_diagram_lock(px(left+219.,y),CABLE,1.06)
		label(left+246.,y,"固定接头",22,GRAY)
	if board.kind=="sync":
		label(left,464.,"转速会影响电压和相位。",22,AMBER)
		label(left,507.,"调速后再检查另外两只仪表。",22,GRAY)
	if board.kind=="pressure":
		label(left,451.,"当前旋钮   "+str(cursor+1).pad_zeros(2),24,accent)
		for i in board.width:
			var s:=int(board.valves[cursor][i])
			label(left+i*94.+10.,502.,("%+d"%s) if s else "—",23,AMBER if s<0 else GRAY,MONO)
	if board.kind=="echo":
		strip(left,466.,left+53.,466.,accent,3.)
		label(left+77.,466.,"接收信号",22,GRAY)
		for i in 3:strip(left+241.+i*20.,466.,left+251.+i*20.,466.,PAPER,2.)
		label(left+310.,466.,"参考录音",22,GRAY)
	strip(left,557.,1766.,557.,RULE)
	label(left,600.,FUNCTION[board.kind],25,GRAY,MEDIUM)
	label(1764.,600.,"%02d  /  %02d"%[board.connected,board.maximum],27,c,MONO,2)
	rect(left,645.,490.,5.,TRACE)
	rect(left,645.,490.*board.connected/maxi(1,board.maximum),5.,c)
	var text:=""
	var tint:=GRAY
	if board.solved:
		text="信号已锁定。" if board.kind=="echo" else "校验通过。"
		tint=PASS
	elif warning>0.:text=notice;tint=AMBER
	elif board.hint_after>0. and clue.x>=0:
		if diagram:
			var row:=1+floori(float(clue.x)/board.width)
			text="第 %d 行、第 %d 列，%s转一格。"%[row,clue.x%board.width+1,"顺时针" if clue.y>0 else "逆时针"]
		else:text="将第 %d 项%s一格。"%[clue.x+1,"调高" if clue.y>0 else "调低"]
		tint=AMBER
	else:text="已操作   %d   次"%board.moves
	body(left,710.,text,490.,23,tint,34.)
	var r:=Rect2(left,811.,492.,84.)
	var hover:=make_area(r,"submit")
	if board.solved:
		var k:=1.-smoothstep(0.,.681,board.elapsed-glow_at)
		draw_rect(r,col(PASS.lerp(WHITE,k*.32)))
	elif hover:
		draw_rect(r,col(Color(accent,.12)))
		draw_rect(r,col(accent),false,2.)
	else:draw_rect(r,col(LINE),false,1.7)
	var colour:=INK if board.solved else GRAY
	label(left+39.,853.,ITEM[board.kind] if not submitted else "已完成",27,colour,MEDIUM)
	if not diagram or board.solved:cap(1646.,853.,"A" if pad else "Enter",colour,20,false)

func _diagram_lock(p:Vector2,c:Color,s:float) -> void:
	arc(p.x,p.y-1.*s,6.*s,PI,TAU,c,2.*s,15)
	rect(p.x-8.*s,p.y-1.3*s,16.*s,11.*s,c)
	rect(p.x-1.2*s,p.y+2.*s,2.4*s,4.*s,PANEL)

func _centre(i:int,pitch:float) -> Vector2:
	var q:=px(float(i%board.width),floori(i/float(board.width)))
	return VIRTUAL+pitch*(q-Vector2(board.width-1,board.height-1)*.5)

func network() -> void:
	var hydrated:=board.kind=="hydro"
	var k:=minf(minf((AREA.size.x-224.)/board.width,(AREA.size.y-67.)/board.height),206.)
	var n:=board.width*board.height
	var half:=k*.5
	var left:=_centre(board.inlet,k)-Vector2(half,0.)
	var right:=_centre(board.outlet,k)+Vector2(half,0.)
	for i in n:
		var p:=_centre(i,k)
		var lit:=bool(board.active[i])
		var selected:=cursor==i
		var guide:=clue.x==i and board.hint_after>0.
		var sn:=k*.925
		var target:=Rect2(p-Vector2.ONE*sn*.5,Vector2.ONE*sn)
		make_area(target,"cell."+str(i),i)
		draw_rect(target,col(Color(palette,.118 if lit else .038)))
		draw_rect(target,col(Color(palette,.24 if lit else .095)),false,1.3)
		if selected:
			draw_rect(target,col(Color(AMBER,.093)))
			corner(target.position.x,target.position.y,sn,sn,sn*.169,AMBER,3.)
		if guide:
			var ratio:=.59+.41*absf(sin(board.elapsed*3.74)) if not reduced else .78
			draw_rect(target,col(Color(AMBER,ratio)),false,2.1)
		var angle0:=.0
		if turn_clock>0. and i==turn_index:angle0=-signf(direction)*PI*.5*pow(turn_clock/.153,3.)
		var band_width:=k*(.09 if hydrated else .058)
		var fill:=palette if lit else CABLE
		for d in 4:
			if not (board.cells[i]&(1<<d)):continue
			var v:=Vector2(Board.DIRS[d]).rotated(angle0)
			var join:=bool(board.links[i]&(1<<d))
			var a:=p+v*half*(1.02 if join else .856)
			draw_line(p,a,col(Color("020e13")),band_width+6.,true)
			draw_line(p,a,col(fill if join else (OCHRE if lit else CABLE)),band_width,true)
			if hydrated:
				draw_line(p,a,col(Color(PANEL,.73)),band_width*.42,true)
				if lit and not reduced:
					var drop:=p.lerp(a,fposmod(board.elapsed*1.94+i,1.))
					circle(drop.x,drop.y,band_width*.178,PAPER)
			elif not join:circle(a.x,a.y,k*.036,fill)
			if join:
				var b:=p+v*half*.856
				draw_line(b+v.orthogonal()*band_width*.86,b-v.orthogonal()*band_width*.86,col(fill),2.3,true)
		var r:=k*.114
		if lit:glow(p,r*1.9,Color(fill,.37),5)
		circle(p.x,p.y,r,PANEL)
		arc(p.x,p.y,r*.853,0.,TAU,fill,2.6)
		if lit:
			circle(p.x,p.y,r*.43,palette)
			circle(p.x-r*.13,p.y-r*.14,r*.2,WHITE)
		else:circle(p.x,p.y,r*.33,STEEL)
		if board.frozen[i]:_diagram_lock(p-Vector2.ONE*k*.326,GRAY,k*.0065)
	for i in 2:
		var p:=left if i==0 else right
		var outward:=-1. if i==0 else 1.
		var a:=p+Vector2(outward*64.,0.)
		var c:=palette if i==0 or bool(board.links[board.outlet]&2) else STEEL
		draw_line(p,a,col(c),5.51,true)
		circle(a.x,a.y,18.,PANEL)
		arc(a.x,a.y,18.,0.,TAU,c,2.)
		angle(a.x,a.y,10.,1,c)
		label(a.x,a.y+43.,"入口" if i==0 else "出口",20,PAPER,MEDIUM,1)

func pumps() -> void:
	var pitch:=minf(258.,(AREA.size.x-93.)/board.width)
	var foot:=684.
	var h:=362.
	var w:=minf(pitch*.455,123.)
	for i in board.width:
		var x:=VIRTUAL.x+(float(i)-(board.width-1)*.5)*pitch
		var selected:=cursor==i
		var target:=board.target_values[i]
		var present:=board.readings[i]
		var fine:=present==target
		var c:=PASS if fine else (AMBER if selected else palette)
		label(x,274.,"V   "+str(i+1).pad_zeros(2),23,GRAY,MONO,1)
		var point:=px(x-w*.5,foot-h)
		var outer:=Rect2(point,Vector2(w,h))
		make_area(outer.grow(19.),"cell."+str(i),i)
		rect(x-w*.5-8.,foot-h-7.,w+16.,h+14.,Color("152d38"))
		outline(x-w*.5-8.,foot-h-7.,w+16.,h+14.,Color(STEEL,.93))
		draw_rect(outer,col(Color("031218")))
		var y0:=foot-h*present/40.
		if turn_clock>0. and not reduced:
			var previous:=board.read_levels(preview)
			y0=lerpf(y0,foot-h*previous[i]/40.,smoothstep(.0,.152,turn_clock))
		var y1:=foot-h*target/40.
		gradient(Rect2(x-w*.5+2.,y0,w-4.,foot-y0),Color(c,.76),Color(c,.221),false)
		rect(x-w*.5+2.,y0,w-4.,3.,c)
		for j in range(0,41,2):
			var size0:=14. if j%10==0 else 6.
			strip(x-w*.5+1.,foot-h*j/40.,x-w*.5+size0,foot-h*j/40.,Color(PAPER,.66),1.44)
		strip(x-w*.5-9.,y1,x+w*.5+9.,y1,INK,6.)
		strip(x-w*.5-9.,y1,x+w*.5+9.,y1,PAPER,2.5)
		label(x,735.,"%02d / %02d"%[present,target],25,PAPER,MONO,1)
		var amount:=board.cells[i]
		var wheel:=px(x,830.)
		knob(i,wheel,amount,7.,selected,c,str(amount))
		if fine:
			strip(x-8.,793.,x-3.,798.,PASS,2.4)
			strip(x-3.,798.,x+8.,785.,PASS,2.4)

func knob(i:int,p:Vector2,amount:float,limit:float,selected:bool,c:Color,value:String) -> void:
	var r:=36.
	var key:="cell."+str(i)
	make_area(Rect2(p.x-41.,p.y-41.,82.,82.),key,i)
	var span:=PI*1.6
	var start_angle:=-PI*1.3
	if selected:
		arc(p.x,p.y,r+12.,start_angle,start_angle+span,AMBER,2.8,48)
	if clue.x==i and board.hint_after>0.:
		arc(p.x,p.y,r+18.,start_angle,start_angle+span,AMBER,2.1,48)
	draw_circle(p,r,col(WIRING),true,-1.,true)
	arc(p.x,p.y,r,start_angle,start_angle+TAU,Color("597887"),1.9,60)
	for j in int(limit+1):
		var v:=Vector2.from_angle(start_angle+span*j/limit)
		var b:=p+v*r
		draw_line(b,b+v*6.,col(Color(GRAY,.84)),1.55,true)
	var u:=Vector2.from_angle(start_angle+span*amount/limit)
	draw_line(p+u*22.,p+u*r,col(c),4.3,true)
	label(p.x,p.y,value,23,c,NUMBERS,1)
	for j:int in [-1,1]:
		var x:=p.x+65.*j
		var cellkey:="minus" if j<0 else "add"
		var hover:=make_area(Rect2(x-18.,p.y-28.,36.,56.),cellkey,i)
		var ink:=WHITE if hover else (AMBER if selected else DIM)
		strip(x-7.,p.y,x+7.,p.y,ink,2.39)
		if j>0:strip(x,p.y-7.,x,p.y+7.,ink,2.39)

func _wave(v:PackedInt32Array,t:float) -> float:
	var u:=(.91+float(v[0])*.276)*TAU*t
	var a:=.147+.061*float(v[1])
	var p:=float(v[2])*TAU/12.
	return a*(sin(u+p)+.298*cos(2.*u-.206+p)+.132*sin(3.*u+p*.341))

func scope() -> void:
	var frame:=Rect2(229.,306.,900.,347.)
	rect(frame.position.x-9.,frame.position.y-9.,frame.size.x+18.,frame.size.y+18.,WIRING)
	draw_rect(frame,col(Color("021115")))
	for i in 25:
		var x:=frame.position.x+frame.size.x*i/24.
		strip(x,frame.position.y,x,frame.end.y,Color(accent,.25 if i%4==0 else .09),1.54 if i%4==0 else 1.)
	for i in 11:
		var y:=frame.position.y+frame.size.y*i/10.
		strip(frame.position.x,y,frame.end.x,y,Color(accent,.31 if i==5 else .139))
	if not reduced:
		var sweep:=frame.position.x+fposmod(board.elapsed*.337,1.)*frame.size.x
		var w:=minf(100.,sweep-frame.position.x)
		if w>.0:gradient(Rect2(sweep-w,frame.position.y,w,frame.size.y),Color(accent,.0),Color(accent,.13))
		strip(sweep,frame.position.y,sweep,frame.end.y,Color(accent,.36),1.48)
	var trace:=PackedVector2Array()
	var reference:=PackedVector2Array()
	for i in 451:
		var f:=i/450.
		var x:=frame.position.x+frame.size.x*f
		var c:=frame.get_center().y
		var v:=_wave(board.cells,f)
		if turn_clock>0.:v=lerpf(v,_wave(preview,f),turn_clock/.153)
		reference.append(px(x,c-150.*_wave(board.solution,f)))
		trace.append(px(x,c-150.*v))
	for i in range(0,reference.size()-1):
		if i%10<6:draw_line(reference[i],reference[i+1],col(Color(PAPER,.85)),2.5,true)
	draw_polyline(trace,col(Color(palette,.14)),10.,true)
	draw_polyline(trace,col(PASS if board.solved else palette),3.28,true)
	tracked(233.,259.,"HYDROPHONE    07",20,3.,accent,MONO)
	label(1134.,258.,"2 s  /  48 kHz",22,GRAY,MONO,2)
	var titles:=["频率","增益","相位"]
	for i in 3:
		var x:=381.+i*298.
		var lit:=board.cells[i]==board.solution[i]
		var c:=AMBER if i==cursor else GRAY
		if lit:c=PASS
		var y:=738.
		label(x,y,titles[i],25,c,MEDIUM,1)
		knob(i,px(x,835.),board.cells[i],11.,i==cursor,c,str(board.cells[i]).pad_zeros(2))
		if lit:circle(x+52.,y,4.,PASS)


func bearing()->void:
	var p:=px(531.,574.)
	var r:=261.
	var source:Vector2=p+board.cues.source*r
	var sites:PackedVector2Array=board.cues.sites
	var colors:=[accent,AMBER,Color("9fb7eb")]
	circle(p.x,p.y,r+18.,Color("06151e"))
	tracked(211.,253.,"DF   /   2182 kHz",19,2.,PAPER,MONO)
	label(812.,253.,"TRUE   N",18,GRAY,MONO,2)
	strip(850.,257.,850.,884.,Color(STEEL,.72))
	# Polar chart. Bearings increase clockwise from true north.
	for i in range(1,6):
		arc(p.x,p.y,r*i/5.,.0,TAU,Color(TRACE,.83 if i==5 else .59),1.73 if i==5 else 1.,128)
	for i in 72:
		var d:=Vector2.UP.rotated(TAU*i/72.)
		var inner:=r-(11. if i%3==0 else 5.)
		draw_line(p+d*inner,p+d*(r+2.),col(GRAY if i%3==0 else TRACE),1.84,true)
		if i%9==0:draw_line(p,p+d*inner,col(Color(TRACE,.66)),1.,true)
		if i%6==0:
			var pos:=p+d*(r+31.)
			var value:=str(i*5).pad_zeros(3)
			if i%18==0:value=["N","E","S","W"][i/18]
			label(pos.x,pos.y,value,19,PAPER if i%18==0 else GRAY,MONO,1)
	if not reduced and not board.solved:
		var sweep:=p+Vector2.UP.rotated(board.elapsed*.907)*r
		draw_line(p,sweep,col(Color(accent,.115)),1.7,true)
	for i in 3:
		var origin:Vector2=p+sites[i]*r
		var target_angle:=TAU*board.cells[i]/24.
		if turn_clock>0. and turn_index==i:
			target_angle=lerp_angle(target_angle,TAU*preview[i]/24.,smoothstep(.0,.153,turn_clock))
		var d:=Vector2.UP.rotated(target_angle)
		var delta:=origin-p
		var b:=delta.dot(d)
		var distance:=-b+sqrt(maxf(.0,b*b+r*r-delta.length_squared()))
		var c:Color=colors[i]
		var selected:=i==cursor
		var lit:=board.cells[i]==board.solution[i]
		var strength:=board.receiver_db(i)
		draw_line(origin,origin+d*distance,col(Color(c,.126 if selected else .048)),11.,true)
		draw_line(origin,origin+d*distance,col(Color(c,1. if lit or selected else .61)),3. if selected else 2.,true)
		for j:int in [-1,1]:
			draw_line(origin,origin+d.rotated(j*.098)*minf(distance*.8,77.),col(Color(c,.55)),1.41,true)
		circle(origin.x,origin.y,13.8,PANEL)
		arc(origin.x,origin.y,14.,0.,TAU,c,2.3,32)
		if selected:arc(origin.x,origin.y,19.,0.,TAU,Color(c,.61),1.5,32)
		label(origin.x,origin.y,["A","B","C"][i],18,c,BOLD,1)
		make_area(Rect2(origin.x-24.,origin.y-24.,48.,48.),"cell."+str(i),i)
		var x:=1018.
		var y:=349.+213.*i
		if selected:rect(x-136.,y-98.,272.,198.,Color(c,.054))
		label(x-111.,y-72.,["A","B","C"][i],24,c,BOLD)
		label(x+112.,y-72.,"%d dBm"%strength,21,PASS if lit else GRAY,MONO,2)
		var bars:=16 if lit else clampi(16-roundi((-31.-i*2.-strength)/2.8),1,15)
		for j in 16:
			rect(x-112.+j*14.,y+71.,10.,9.,(PASS if lit else c) if j<bars else TRACE)
		knob(i,px(x,y+3.),board.cells[i],23.,selected,PASS if lit else c,"%03d"%int(board.cells[i]*15))
	if board.solved:
		circle(source.x,source.y,5.,PASS)
		arc(source.x,source.y,12.,.0,TAU,PASS,2.,48)
		arc(source.x,source.y,22.,.0,TAU,Color(PASS,.58),1.5,48)
		rect(source.x+19.,source.y-55.,83.,34.,Color("061313f2"))
		label(source.x+60.,source.y-38.,"SOS",22,PASS,BOLD,1)

func schedule() -> void:
	var y:=300.
	var left:=266.
	var right:=1099.
	tracked(left,y,"ID   /   "+str(board.width).pad_zeros(2),20,3.,accent,MONO)
	label(right,y,"交接记录",24,GRAY,MEDIUM,2)
	strip(left,y+43.,right,y+43.,RULE)
	var reference:String=board.note
	if reference.is_empty():
		var code:=""
		for n in board.solution:code+=str(n)
		reference="临时通行编号    "+code
	var type_size:=roundi(29.*ui_scale)
	var lines:=wrap_lines(reference,type_size,813.,MEDIUM)
	while type_size>19 and lines.size()>4:
		type_size-=1
		lines=wrap_lines(reference,type_size,813.,MEDIUM)
	var step:=minf(44.,160./maxi(1,lines.size()))
	for i in lines.size():label(left,y+85.+i*step,lines[i],type_size,PAPER,MEDIUM)
	var pitch:=minf(156.,832./maxi(1,board.width))
	var width:=pitch*.84
	y=678.
	for i in board.width:
		var x:=VIRTUAL.x+(i-(board.width-1)*.5)*pitch
		var a:=i==cursor
		var c:=AMBER if a else GRAY
		var cell_area:=Rect2(x-width*.5,y-79.,width,158.)
		make_area(cell_area,"cell."+str(i),i)
		if a:draw_rect(cell_area,col(Color(AMBER,.14)))
		else:draw_rect(cell_area,col(WIRING))
		draw_rect(cell_area,col(AMBER if a else RULE),false,2.)
		label(x,y,str(board.cells[i]),74,PAPER,NUMBERS,1)
		for j:int in [-1,1]:
			var cy:=y+j*111.
			var hover:=make_area(Rect2(x-width*.5,cy-32.,width,64.),"minus" if j>0 else "add",i)
			var col0:=WHITE if hover else c
			strip(x-12.,cy-7.*j,x,cy+4.*j,col0,2.8)
			strip(x+12.,cy-7.*j,x,cy+4.*j,col0,2.8)
	label(681.,873.,"可直接按数字键输入" if not pad else "左右选择编号位，上下调节数字",23,DIM,BOOK,1)

func generators() -> void:
	tracked(225.,263.,"SYNCHROSCOPE",21,3.,accent,MONO)
	label(1141.,263.,"50.00 Hz   /   3 PH",22,GRAY,MONO,2)
	rect(211.,303.,942.,381.,Color("20313d"))
	rect(216.,308.,932.,371.,Color("142733"))
	for x in [230.,1134.]:
		for y in [322.,665.]:
			circle(x,y,5.4,Color("5e7179"))
			strip(x-2.8,y+2.8,x+2.8,y-2.8,Color("213444"),1.74)
	var prev:=board.panel_values(preview)
	var slippage:int=board.readings[0]-1500
	for i in 3:
		var x:=376.+i*304.
		var light:=board.readings[i]==board.target_values[i] and (i!=2 or slippage==0)
		var c:=AMBER if i==cursor else GRAY
		if light:c=PASS
		var centre:=px(x,468.)
		var port:=Rect2(x-139.,327.,278.,336.)
		if make_area(port,"cell."+str(i),i) or i==cursor:
			corner(port.position.x,port.position.y,port.size.x,port.size.y,16.,Color(c,.81),1.96)
		_meter(centre,i,prev,light,slippage)
		var value:=(str(board.readings[i])+" rpm" if i==0 else str(board.readings[i])+" V" if i==1 else "%+d°"%board.readings[i])
		if i==2 and slippage!=0:value="快   +" if slippage>0 else "慢   −"
		rect(x-92.,608.,184.,42.,Color("06151c"))
		label(x,629.,value,25,PASS if light else AMBER,MONO if not (i==2 and slippage!=0) else MEDIUM,1)
		var names:=["调速器","励磁电压","相位微调"]
		label(x,736.,names[i],26,c,MEDIUM,1)
		knob(i,px(x,836.),board.cells[i],11.,i==cursor,c,"%02d"%board.cells[i])
		if light:circle(x+76.,736.,4.36,PASS)

func _meter(p:Vector2,i:int,prev:PackedInt32Array,light:bool,slip:int) -> void:
	var face_color:=Color("d4d5c5")
	var dial:=Color("20272a")
	var needle:=Color("a33322")
	var brass:=Color("90a4a5")
	var span:=TAU if i==2 else PI*1.365
	var a:=-PI*.5-span*.5
	var tick_count:=48 if i==2 else 40
	circle(p.x,p.y+6.,131.,Color("081015"))
	circle(p.x,p.y,130.,Color("101c24"))
	arc(p.x,p.y,126.,0.,TAU,brass,3.,90)
	arc(p.x,p.y,123.,PI,TAU,Color("e2e3d6"),2.,54)
	circle(p.x,p.y,119.,dial)
	circle(p.x,p.y,112.,face_color)
	arc(p.x,p.y,110.,PI*.89,PI*2.11,Color("b7bbae"),3.7,68)
	arc(p.x,p.y,98.,-PI*.5-.082,-PI*.5+.082,Color("279473"),14.,12)
	if i<2:arc(p.x,p.y,99.,a+span*.88,a+span,needle,6.5,19)
	for k in tick_count+(0 if i==2 else 1):
		var v:=Vector2.from_angle(a+span*k/float(tick_count))
		var marked:=k%(4 if i==2 else 5)==0
		var t:=p+v*104.
		draw_line(t,t-v*(13. if marked else 6.),col(dial),2.54 if marked else 1.27,true)
		if (i==2 and k%12==0) or (i!=2 and k%10==0):
			var pos:=p+v*72.5
			var cap0:=str(1480+k) if i==0 else str(400+k*2) if i==1 else str(absi(k-24)*15/2)
			label(pos.x,pos.y,cap0,15,dial,MONO,1)
	var centre_text:String=["r/min","V","Δ"][i]
	label(p.x,p.y+39.,centre_text,19,dial,MONO,1)
	var v0:=float(board.readings[i])
	var v1:=float(prev[i])
	var trail:=smoothstep(.0,.153,turn_clock)
	var theta:=-PI*.5
	if i==2:
		theta+=lerp_angle(deg_to_rad(v0),deg_to_rad(v1),trail)
		if not reduced:theta+=board.clock
	elif i==1:theta+=clampf((lerpf(v0,v1,trail)-440.)/80.,-.5,.5)*span
	else:theta+=clampf((lerpf(v0,v1,trail)-1500.)/40.,-.5,.5)*span
	if not reduced and not light and i!=2:
		theta+=.0042*sin(board.elapsed*18.21+i)
	var out:=Vector2.from_angle(theta)
	var side:=out.orthogonal()
	var shaft:=PackedVector2Array([p+out*97.,p+side*3.4-out*17.,p-side*3.4-out*17.])
	draw_line(p+Vector2(2.,3.),p+Vector2(2.,3.)+out*95.,col(Color(dial,.225)),3.4,true)
	draw_colored_polygon(shaft,col(needle))
	circle(p.x,p.y,10.,dial)
	circle(p.x,p.y,6.,brass)
	circle(p.x,p.y,2.5,dial)
	if i==2 and slip!=0:
		arc(p.x,p.y,46.,.01,.617,needle,2.1,25)
		arc(p.x,p.y,46.,2.525,3.13,needle,2.1,25)

# The physical drums are visible through a live opening in the HUD. The schematic
# is also used in the workshop trainer or when a scene has no physical model.
func winders()->void:
	if not preview_rig:
		backdrop(.96)
		_schematic()
	var navy:=Color("07111afa")
	var clear:=Color("06111b00")
	gradient(Rect2(area.position.x,area.position.y,area.size.x,222.-area.position.y),navy,Color("06111bc9"),false)
	gradient(Rect2(area.position.x,222.,area.size.x,113.),Color("06111bc9"),clear,false)
	gradient(Rect2(area.position.x,677.,area.size.x,121.),clear,navy,false)
	rect(area.position.x,798.,area.size.x,area.end.y-798.,navy)
	gradient(Rect2(area.position.x,221.,507.-area.position.x,511.),Color("04101bed"),clear)
	gradient(Rect2(1414.,221.,area.end.x-1414.,511.),clear,Color("04101bed"))
	band(board.title,"STATION    /    WINCH      06",board.label)
	var hint0:="把两道银色刻线同时转到正上方，对齐黄色楔块。"
	var tint:=PAPER
	if board.solved:
		hint0="两侧都已归零。可以锁定离合器。"
		tint=PASS
	elif warning>0.:
		hint0=notice
		tint=AMBER
	elif board.hint_after>0. and clue.x>=0:
		hint0="选择%s，%s一格。"%["同步" if clue.x==0 else "差动","向右调" if clue.y>0 else "向左调"]
		tint=AMBER
	rect(463.,718.,994.,54.,Color("05111ddb"))
	label(960.,745.,hint0,roundi(25.*ui_scale),tint,MEDIUM,1)
	for j in 2:
		var degrees:=board.readings[j]*15
		var ready0:=degrees==0
		var x:=158.+1431.*j
		var y:=413.
		var c:=PASS if ready0 else PAPER
		var previous:="左卷筒" if j==0 else "右卷筒"
		tracked(x,y,"PORT" if j==0 else "STBD",19,3.24,accent,MONO)
		label(x,y+47.,previous,26,c,MEDIUM)
		label(x,y+112.,str(absi(degrees))+"°",54,c,NUMBERS)
		label(x,y+171.,"对齐" if ready0 else ("偏右" if degrees>0 else "偏左"),23,PASS if ready0 else AMBER)
		strip(x,y+211.,x+153.,y+211.,TRACE,2.54)
		strip(x,y+211.,x+153.*(1.-absf(degrees)/180.),y+211.,PASS if ready0 else accent,2.54)
		var gx:=175.+j*573.
		var active0:=cursor==j
		var key:="cell."+str(j)
		var line1:=accent if active0 else GRAY
		var hover:=make_area(Rect2(gx,801.,536.,122.),key,j)
		if hover or active0:rect(gx,801.,536.,122.,Color(accent,.087))
		outline(gx,801.,536.,122.,line1 if active0 else TRACE,2.1 if active0 else 1.)
		label(gx+31.,837.,"同步" if j==0 else "差动",32,line1,BOLD)
		label(gx+31.,886.,"两只同向转动" if j==0 else "两只反向转动",21,GRAY)
		knob(j,Vector2(gx+407.,862.),12.+board.cells[j],24.,active0,line1,("%+d"%board.cells[j]) if board.cells[j]!=0 else "0")
	var slot:=Rect2(1357.,801.,399.,122.)
	var over_button:=make_area(slot,"submit")
	if board.solved:draw_rect(slot,col(PASS))
	else:draw_rect(slot,col(accent if over_button else TRACE),false,1.821)
	var color0:=INK if board.solved else GRAY
	label(1394.,862.,"锁定离合器" if not submitted else "已锁定",29,color0,MEDIUM)
	cap(1641.,862.,"A" if pad else "Enter",color0,19,false)
	var controls:=[["Esc","B","断开","back"],["← / →","十字键","选择","right"],["Q / E","LB / RB","向左 / 向右","next"],["Z","X","撤销","undo"],["R","Y","重置","reset"]]
	if show_hints:controls.append(["H","LS","提示","hint"])
	controls.append(["Enter","A","锁定","accept"])
	footer(controls)

func _schematic()->void:
	for i in 2:
		var at:=Vector2(712.+496.*i,514.)
		var a:float=deg_to_rad(board.readings[i]*15.-90.)
		var base:=PASS if board.readings[i]==0 else PAPER
		circle(at.x,at.y,193.,Color("101a22"))
		arc(at.x,at.y,185.,0.,TAU,TRACE,3.,90)
		arc(at.x,at.y,173.,0.,TAU,STEEL,11.,90)
		for k in 24:
			var v:=Vector2.from_angle(k*PI/12.)
			draw_line(at+v*152.,at+v*164.,col(STEEL),2.52,true)
			if k%3:continue
			v=v.rotated(a)
			draw_line(at+v*75.,at+v*141.,col(WIRING),18.,true)
		var q:=Vector2.from_angle(a)
		draw_line(at+q*84.,at+q*183.,col(base),12.65,true)
		circle(at.x,at.y,74.,STEEL,5.)
		circle(at.x,at.y,64.,WIRING)
		circle(at.x,at.y,21.,STEEL)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-23,-232),at+Vector2(23,-232),at+Vector2(0,-199)]),col(AMBER))
