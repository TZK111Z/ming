extends "res://ui/canvas.gd"
const Mark=preload("wordmark.gd")
const ENTRIES:={"resume":"继续任务","new":"开始游戏","load":"读取进度","chapters":"章节选择","archive":"档案室","theatre":"过场回放","options":"设置","credits":"制作名单","quit":"退出游戏"}
var wordmark:=Mark.new()
var labels:=["new","options","credits","quit"]
var choice:=0
var target_y:=.0
var appears:=1.
var tip:=""
var info:={}
var mute:=false
var locked:=false
var marker:=0.
var next:=0.
var current:="new"
var walk:=.0
var hover:=-1
var status:=""
var focus_box:=Rect2()
var title_intro:=0.
var first:=true
var trace:=""
var number:=0

func set_archive(profile,keep:=false) -> void:
	var id:String=profile.automatic_id
	var last:=current if keep else ""
	labels=["new"]
	if id!="" and id in profile.pocket:
		labels.push_front("resume")
		info=profile.pocket[id]
		labels.append("load")
	if not profile.journal.opened.is_empty():labels.append("chapters")
	if not profile.journal.records.is_empty() or not profile.journal.awards.is_empty():labels.append("archive")
	if not profile.journal.get("films",{}).is_empty():labels.append("theatre")
	labels.append_array(["options","credits","quit"])
	choice=maxi(0,labels.find(last))
	current=labels[choice]
	next=choice
	marker=choice
	status=profile.error if not profile.can_write else ""
	queue_redraw()

func item_y(i:float) -> float:
	var gap:=clampf(443./maxf(1.,labels.size()-1.),56.,77.)
	var base:=509.-clampf((labels.size()-4.)*13.,0.,52.)
	return base+i*gap

func step(dir:int) -> void:
	focus_at(posmod(choice+dir,labels.size()))

func focus_at(i:int) -> void:
	if i<0 or i>=labels.size():return
	if i!=choice:walk=.0
	choice=i
	current=labels[i]
	next=i
	if reduced:marker=next
	queue_redraw()

func hit(p:Vector2) -> int:
	var a:=p-origin
	if a.x<108. or a.x>538.:return -1
	for i in labels.size():
		if absf(a.y-item_y(i))<minf(34.,(item_y(1)-item_y(0))*.5):return i
	return -1

func tick(delta:float) -> void:
	canvas_time+=delta
	marker=lerpf(marker,next,1.-exp(-22.*delta))
	walk=minf(1.,walk+delta*5.63)
	queue_redraw()

func _draw() -> void:
	start()
	gradient(Rect2(area.position.x-2.,area.position.y-2.,origin.x+1252.,area.size.y+4.),Color("030d18d2"),Color("07141e00"))
	gradient(Rect2(area.position.x-2.,area.end.y-421.,area.size.x+4.,424.),Color("000b1300"),Color("000a14a5"),false)
	gradient(Rect2(area.position.x-2.,area.position.y-2.,area.size.x+4.,142.),Color("03111c68"),Color("00132200"),false)
	alpha=appears
	if alpha<.001:return
	var hx:=143.
	var top:=190.
	wordmark.print_on(self,origin+Vector2(hx,top),1.41,col(PAPER),.85)
	draw_set_transform(origin)
	var gap:=(630.-tw("SILENT LATITUDE",28,NUMBERS))/14.
	tracked(hx+1,top+173.,"SILENT LATITUDE",28,gap,Color("c6d6dd"),NUMBERS)
	rect(hx+1.,top+212.,73.,3.,FLARE)
	var l:=item_y(marker)
	var c:=sin(canvas_time*2.64)*.5+.5 if not reduced else .36
	gradient(Rect2(hx-5.,l-28.,331.,56.),Color(.95,.26,.06,.148),Color(.95,.2,.04,0.))
	rect(hx-6.,l-24.,5.,48.,Color("ff6b38"))
	var gap2:=8.
	for i in labels.size():
		var sel:bool=i==choice
		var y:=item_y(i)
		var amount:=maxf(0.,1.-absf(marker-i))
		var x:=hx+2.+20.*amount
		var text_col:=WHITE if sel else Color("b9c8ce")
		var font:=BOLD if sel else MEDIUM
		var sz:=34 if sel else 29
		var w:=tracked(x,y,ENTRIES[labels[i]],sz,gap2,text_col,font)
		if sel:
			focus_box=Rect2(hx-8,y-31.,381.,62.)
			var v:=0. if reduced else 3.*c
			angle(x+w+29.+v,y+1.,9.,1,AMBER,2.8)
			if labels[i]=="resume" and info.has("zone"):
				label(x+w+72.,y,info.zone,24,GRAY)
	if not status.is_empty():
		body(145.,938.,status,960.,24,AMBER)
	_footer()

func _footer() -> void:
	var y:=1005.
	var x:=146.
	var c:=Color("91aab6")
	var w:=key_hint(x,y,"A" if pad else "Enter","确认",PAPER,21)
	if pad:key_hint(x+w+39.,y,"十字键","选择",GRAY,21)
	else:
		var at:=x+w+40.
		key_hint(at,y,"↑ ↓","选择",GRAY,21)
	var right:=1780.
	strip(right-319.,y+15.,right-319.,y-15.,Color("7794ab83"),1.)
	var q:=fposmod(canvas_time*.153,1.) if not reduced else .0
	circle(right-349.,y,3.2,AMBER)
	if q<.85:arc(right-349.,y,5.+q*25.,.0,TAU,Color(AMBER,(1.-q)*.63),1.28,44)
	tracked(right,y,"77° 08′ N   015° 21′ E",20,1.5,c,MONO,2)
