extends "res://ui/canvas.gd"
## Common layout language for non-diegetic panels, focus and enclosed modal input.
const Profile=preload("res://app/profile.gd")
const Controls=preload("res://core/controls.gd")
const Kit=preload("res://core/loadout.gd")
const RULE=Color("b2d9eb34")
const LINE=Color("bbdeef61")
signal requested(key:String,detail:Variant)
signal sound(id:String)
var file:Profile
var keys:Controls
var page:=""
var supplied:Dictionary={}
var cursor:=0
var tab:=0
var top:=0
var rows:Array=[]
var topic:=""
var subtitle:=""
var hint:=""
var hint_time:=.0
var over:=""
var hover_box:=Rect2()
var areas:Array=[]
var steps:=0
var age:=.0
var modal:Dictionary={}
var last:=""
var yes:=false
var locked:=false
var hold_code:=0
var slide:=.0
var y_scroll:=0.
var max_rows:=9
var no_anim:=false
var limit_at:=.0
var icon_pad:=.0
var transitioning:=false
var art:=Rect2(145.,222.,1630.,681.)
var head_t:=.0
var stamp:=Color("ff8442")
var field_name:=""
var caption_override:=""
var focus_changed:=.0

func setup(profile:Profile,control:Controls) -> void:
	file=profile
	keys=control
	use_options(file.options)

func open(id:String,data:Dictionary={}) -> void:
	page=id
	supplied=data
	cursor=0
	tab=0
	top=0
	over=""
	rows=[]
	steps=0
	modal={}
	yes=false
	age=.0
	slide=.0
	hold_code=0
	hint=""
	hint_time=.0
	y_scroll=.0
	max_rows=9
	locked=false
	areas.clear()
	visible=true
	mouse=Vector2(-999.,-999.)
	queue_redraw()

func exit() -> void:
	visible=false
	page=""
	modal.clear()
	areas.clear()
	hold_code=0
	supplied={}


func ask(title:String,question:String,action:String,extra:Variant=null,positive:="确认",negative:="取消") -> void:
	modal={"title":title,"question":question,"action":action,"value":extra,"positive":positive,"negative":negative}
	yes=false
	areas.clear()
	over=""
	sound.emit("prompt")
	queue_redraw()

func note(t:String,duration:=3.4) -> void:
	hint=t
	hint_time=duration
	queue_redraw()

func tick(dt:float) -> void:
	canvas_time+=dt
	age+=dt
	focus_changed+=dt
	hint_time=maxf(0.,hint_time-dt)
	queue_redraw()

func make_area(r:Rect2,key:String,focus:=-1) -> bool:
	areas.append([r,key,focus])
	return over==key and r.has_point(mouse)

func change(i:int) -> bool:
	if i<0 or i>=rows.size() or i==cursor:return false
	cursor=i
	align_focus()
	focus_changed=.0
	sound.emit("focus")
	queue_redraw()
	return true

func move(step:int,loop:=true) -> bool:
	if rows.is_empty():return false
	var i:=posmod(cursor+step,rows.size()) if loop else clampi(cursor+step,0,rows.size()-1)
	return change(i)

func align_focus() -> void:
	top=min(top,cursor)
	top=max(top,cursor-max_rows+1)
	top=clampi(top,0,maxi(0,rows.size()-max_rows))

func slider(x:float,y:float,w:float,h:float,n:int,visible_rows:int,offset:int) -> void:
	if n<=visible_rows:return
	var length:=h*visible_rows/n
	rect(x,y,w,h,RULE)
	var f:=float(offset)/float(n-visible_rows)
	rect(x,y+(h-length)*f,w,length,Color(accent,.81))
	var k:=maxf(13.,w)
	make_area(Rect2(x-k,y,w+k*2.,h*offset/n),"scroll_up")
	make_area(Rect2(x-k,y+(h-length)*f+length,k*2.+w,h*(n-visible_rows-offset)/n),"scroll_down")

func position_hit(pos:Vector2,click:bool) -> String:
	mouse=pos-origin
	over=""
	for i in range(areas.size()-1,-1,-1):
		var slot:Array=areas[i]
		if slot[0].has_point(mouse):
			over=slot[1]
			hover_box=slot[0]
			if not modal.is_empty():
				if over in ["yes","no"]:
					var val:=over=="yes"
					if val!=yes:sound.emit("focus")
					yes=val
			elif slot[2]>=0:change(slot[2])
			break
	queue_redraw()
	return over if click else ""

func emit_action(id:String,value:Variant=null) -> void:
	sound.emit("back" if id=="back" else "accept")
	requested.emit(id,value)

func run_modal(token:String) -> void:
	match token:
		"left","right","up","down","prev","next","tab":
			yes=not yes
			sound.emit("focus")
		"back","no":
			modal={}
			areas.clear()
			yes=false
			sound.emit("back")
		"yes","accept":
			if yes:
				var data:=modal
				modal={}
				yes=false
				areas.clear()
				on_confirm(data.action,data.value)
			else:
				modal={}
				areas.clear()
				sound.emit("back")
	queue_redraw()

func on_confirm(id:String,value:Variant) -> void:
	emit_action(id,value)

func accept(token:String,pos:Vector2,has_pad:=false) -> void:
	if not visible or page.is_empty() or locked or token in ["","release"]:return
	pad=has_pad
	var id:=token
	if token in ["click","move"]:
		id=position_hit(pos,token=="click")
		if id.is_empty():return
	else:over=""
	if not modal.is_empty():run_modal(id);return
	act(id)
	queue_redraw()

func act(id:String) -> void:
	match id:
		"up","scroll_up":move(-1,id=="up")
		"down","scroll_down":move(1,id=="down")
		"home":change(0)
		"end":change(rows.size()-1)
		"back":emit_action("back")

func backdrop(strength:=.94) -> void:
	full(Color(.009,.026,.043,strength*.68))
	gradient(area.grow(2.),Color(.025,.065,.098,strength),Color(.033,.098,.133,strength*.54))
	gradient(area.grow(2.),Color(.0,.0,.0,.0),Color(.003,.013,.021,.68),false)
	if age<.194 and not reduced:alpha=.47+smoothstep(.0,.194,age)*.53

func band(title:String,code:String,side_text:="",x:=142.) -> void:
	tracked(x+4.,71.,code,20,4.1,accent,MONO)
	label(x,128.,title,54,PAPER,BOLD)
	rect(x+2.,186.,1776.-x,1.5,LINE)
	rect(x+2.,184.,68.,4.5,FLARE)
	if not side_text.is_empty():label(1775.,138.,side_text,25,GRAY,MEDIUM,2)

func tabs(titles:Array,x:float,y:float,w:float,selected:int) -> void:
	for i in titles.size():
		var active:=i==selected
		var region:=Rect2(x+i*w,y-29.,w-1.,61.)
		var hi:=make_area(region,"tab."+str(i))
		if active or hi:
			rect(region.position.x,region.position.y,region.size.x,region.size.y,Color(accent,.128 if active else .071))
			rect(region.position.x,y+30.,region.size.x,2.4,accent if active else Color(accent,.35))
		label(region.get_center().x,y,str(titles[i]),26,WHITE if active else GRAY,MEDIUM,1)
	strip(x,y+33.,x+w*titles.size(),y+33.,RULE,1.)

func cell(x:float,y:float,w:float,h:float,i:int,token:="accept",disabled:=false) -> bool:
	var active:=i==cursor
	var r:=Rect2(x,y-h*.5,w,h)
	if not disabled:make_area(r,token,i)
	if active:
		gradient(r,Color(FLARE,.219),Color(FLARE,.052))
		rect(x,y-h*.5,4.3,h,AMBER)
	else:
		rect(x,y+h*.5-.82,w,1.,RULE)
	return active

func footer(controls:Array,start_x:=144.) -> void:
	rect(144.,953.,1632.,1.,LINE)
	var x:=start_x
	for item in controls:
		var icon:String=item[1] if pad else item[0]
		if icon=="":continue
		var y:=1006.
		var w:=key_hint(x,y,icon,item[2],PAPER,22)
		if item.size()>=4 and item[3]!="":
			var hi:=make_area(Rect2(x-11.,y-26.,w+22.,52.),item[3])
			if hi:rect(x,y+25.,w,2.3,AMBER)
		x+=w+44.
	if hint_time>0. and not hint.is_empty():
		var prev_alpha:=alpha
		alpha*=minf(1.,hint_time*5.)
		var w:=tw(hint,23,MEDIUM)
		if x+w<1760.:label(1775.,1006.,hint,23,AMBER,MEDIUM,2)
		else:
			rect(1760.-w,890.,w+32.,49.,DEEP)
			label(1775.,913.,hint,23,AMBER,MEDIUM,2)
		alpha=prev_alpha

func modal_box() -> void:
	if modal.is_empty():return
	areas.clear()
	alpha=1.
	full(Color(.004,.008,.019,.739))
	var lines:=wrap_lines(modal.question,27,846.)
	var h:=269.+float(lines.size())*43.
	var y:=540.-h*.5
	rect(476.,y,968.,h,Color("0d202b"))
	rect(476.,y,968.,2.,Color(accent,.75))
	rect(476.,y,105.,5.,AMBER)
	label(536,y+67.,modal.title,37,PAPER,BOLD)
	var j:=y+137.
	for t in lines:
		label(536.,j,t,27,GRAY)
		j+=43.
	for i in 2:
		var active:=yes==(i==1)
		var x:=973.+i*217.
		var text:String=modal.negative if i==0 else modal.positive
		var r:=Rect2(x,y+h-101.,193.,59.)
		make_area(r,"no" if i==0 else "yes")
		if active:draw_rect(r,col(AMBER if i else accent))
		else:draw_rect(r,col(LINE),false,1.5)
		label(x+96.,y+h-71.,text,25,INK if active else GRAY,MEDIUM,1)
	key_hint(536.,y+h-71.,"B" if pad else "Esc","返回")
