extends "res://ui/base_screen.gd"
## Browsing an unlocked clip never activates a chapter or changes the campaign.
const Book=preload("res://story/repertory.gd")
var poster:Texture2D
var opened:=""
var total:=.0
var active_index:=""
var days:=[]
var available:=[]
var group:=-1
var preview_life:=.0

func open(id:String,data:Dictionary={}) -> void:
	super.open(id,data)
	max_rows=8
	available=Book.list(file.journal)
	active_index=data.get("movie",file.journal.get("latest_film",""))
	_rebuild()
	_load_card()

func _rebuild()->void:
	rows=available.duplicate()
	total=.0
	days=[]
	for i in rows.size():
		var m:Dictionary=rows[i]
		if m.chapter not in days:days.append(m.chapter)
		if m.key==active_index:cursor=i
		total+=m.length
	top=clampi(cursor-3,0,maxi(0,rows.size()-max_rows))
	align_focus()

func _load_card()->void:
	if rows.is_empty():return
	var m:Dictionary=rows[cursor]
	group=days.find(m.chapter)
	active_index=m.key
	if opened==m.clip and poster:return
	opened=m.clip
	var path:="res://ui/reels/"+opened+".png"
	poster=load(path) if ResourceLoader.exists(path) else null
	preview_life=.0

func tick(dt:float)->void:
	preview_life+=dt
	super.tick(dt)

func change(i:int)->bool:
	var changed:=super.change(i)
	if changed:_load_card()
	return changed

func act(token:String)->void:
	var initial:=cursor
	if token in ["menu","back"]:emit_action("back");return
	if rows.is_empty():return
	if token in ["accept","action"]:
		var play:=[active_index]
		if token=="action":
			for i in range(cursor+1,rows.size()):
				# The selected ending plays alone. Auto-play picks the newest one.
				if rows[cursor].clip=="home":break
				if rows[i].clip=="home":
					var finale:String=rows[i].key
					var latest:String=file.journal.get("last_projection","")
					if latest in file.journal.films and latest.begins_with("home."):finale=latest
					play.append(finale)
					break
				play.append(rows[i].key)
		emit_action("project",play)
		return
	if token.begins_with("chapter."):
		var destination:=token.get_slice(".",1).to_int()
		for i in rows.size():
			if rows[i].chapter==destination:change(i);break
	elif token in ["left","right","prev","next","tab"]:
		var destination:int=days[posmod(group+(-1 if token in ["left","prev"] else 1),days.size())]
		for i in rows.size():
			if rows[i].chapter==destination:change(i);break
	else:super.act(token)
	if initial!=cursor:sound.emit("focus")

func _time(seconds:float)->String:
	var s:=roundi(seconds)
	return "%02d:%02d"%[floori(s/60.),s%60]

func _draw()->void:
	if not visible:return
	start()
	areas.clear()
	backdrop(.967)
	band("过场回放","FILM   /   LOG","已收录    %02d    段       ·       %s"%[rows.size(),_time(total)])
	if rows.is_empty():
		label(960.,540.,"救援途中遇到的片段会保存在这里。",32,PAPER,MEDIUM,1)
		footer([["Esc","B","返回","back"]])
		return
	var m:Dictionary=rows[cursor]
	var dx:=620./maxi(4,days.size())
	for j in days.size():
		var x:=146.+dx*j
		var active:bool=days[j]==m.chapter
		var hit:=make_area(Rect2(x,221.,dx-4.,57.),"chapter."+str(days[j]))
		if active or hit:rect(x,221.,dx-4.,57.,Color(accent,.106 if active else .056))
		rect(x,275.,dx-4.,2.,accent if active else RULE)
		label(x+dx*.5-2.,249.,"第%d章"%days[j],22,PAPER if active else GRAY,MEDIUM,1)
	for j in mini(rows.size()-top,max_rows):
		var i:=top+j
		var e:Dictionary=rows[i]
		var y:=333.+j*77.
		var selected:=cell(146.,y,616.,73.,i)
		var tone:=PAPER if selected else GRAY
		label(171.,y,"%02d"%(i+1),22,AMBER if selected else DIM,NUMBERS)
		var subject:String=e.title if e.variant=="" else e.variant
		label(235.,y,subject,27 if selected else 25,tone,MEDIUM,0,386.)
		label(739.,y,_time(e.length),21,tone if selected else DIM,NUMBERS,2)
	slider(781.,300.,3.1,606.,rows.size(),max_rows,top)
	var art_x:=839.
	var art_y:=222.
	var w:=937.
	var h:=409.
	var black:=Color("021016")
	var rect0:=Rect2(art_x,art_y,w,h)
	var hi:=make_area(rect0,"accept")
	rect(art_x,art_y,w,h,black)
	if poster:
		var dims:=poster.get_size()
		var hh:=dims.x*h/w
		var region:=Rect2(.0,(dims.y-hh)*.5,dims.x,hh)
		var gain:=1. if reduced else .663+.337*smoothstep(.0,.174,preview_life)
		draw_texture_rect_region(poster,rect0,region,col(Color(1.,1.,1.,gain)))
	gradient(Rect2(art_x,art_y+h-126.,w,126.),Color("020c1100"),Color("020c11d7"),false)
	var btn:=Vector2(art_x+51.,art_y+h-48.)
	circle(btn.x,btn.y,26.,Color("05101aba"))
	circle(btn.x,btn.y,25.,WHITE if hi else PAPER,1.8)
	polygon(PackedVector2Array([btn+Vector2(-5.4,-10.),btn+Vector2(11.,.0),btn+Vector2(-5.4,10.)]),WHITE)
	label(btn.x+46.,btn.y,_time(m.length),22,PAPER,NUMBERS)
	outline(art_x,art_y,w,h,Color(WHITE,.76 if hi else .23),1.34)
	label(art_x,686.,"第%d章　%s     /     %s"%[m.chapter,m.chapter_name,m.location],24,accent,MEDIUM)
	label(art_x,752.,m.title,45,PAPER,BOLD,0,w)
	body(art_x+2.,819.,m.note,w,26,GRAY,40.)
	footer([["Esc","B","返回","back"],["↑ ↓","十字键","片段","down"],["Q / E","LB / RB","切换章节","next"],["Enter","A","播放","accept"],["F","X","从此连续播放","action"]])
