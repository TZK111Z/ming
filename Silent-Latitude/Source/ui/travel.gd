extends "res://ui/canvas.gd"
## One layout for route guidance, notices and the instrument cluster across vehicles.
const Voyage=preload("res://travel/voyage.gd")
const Controls=preload("res://core/controls.gd")
const Profile=preload("res://app/profile.gd")
const WASH=Color("030c14d7")
const GLASS=Color("030c149e")
var trip:Voyage
var keys:Controls
var profile:Profile
var mode:=1
var guide:=1
var show_keys:=true
var smoothed:=-1.
var last_task:=""
var task_fade:=0.
var compass_time:=0.

func attach(stage:Voyage,file:Profile,control:Controls) -> void:
	trip=stage
	profile=file
	keys=control
	use_options(profile.options)

func use_options(opt:Dictionary) -> void:
	super.use_options(opt)
	mode=int(opt.get("hud",1))
	guide=int(opt.get("guide",1))
	show_keys=opt.get("tutorial",true)

func tick(dt:float) -> void:
	if trip==null:return
	pad=keys.use_pad
	canvas_time+=dt
	smoothed=lerpf(smoothed,absf(trip.speed),1.-exp(-dt*11.)) if smoothed>=0. else absf(trip.speed)
	task_fade=maxf(0.,task_fade-dt)
	compass_time=maxf(0.,compass_time-dt)
	if last_task!=trip.objective:
		last_task=trip.objective
		task_fade=6.8
	if trip.guide_for>0.:compass_time=trip.guide_for
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(trip) or trip.finished:return
	start()
	var working:=has_work_panel()
	var requested:=trip.manual_guide>.0
	if mode!=2 or (requested and not working):
		if mode!=0 or maxf(compass_time,task_fade)>0.:_heading()
		if is_instance_valid(trip.camera):
			for symbol in trip.symbols:_project(symbol.p,symbol.text,symbol.type,false)
			if trip.marker.is_finite() and (guide==2 or requested or (guide==1 and compass_time>.0)):
				_project(trip.marker,_distance(trip.range_m),1,true)
		if mode!=0 or trip.integrity<35. or compass_time>.0:_gauge()
		if working or (show_keys and (mode!=0 or compass_time>.0)):_buttons()
		instruments()
		start()
	elif working:
		_buttons()
		instruments()
		start()
	_status()
	_action()

func has_work_panel() -> bool:return false
func instruments() -> void:pass

func _distance(m:float) -> String:
	if m<.0 or not is_finite(m):return ""
	if m>=1000.:return "%.2f km"%(m*.001)
	return "%d m"%ceili(m)

func _heading() -> void:
	var start_x:=64.
	var head_y:=74.
	var l:=int(21*ui_scale)
	var lines:=wrap_lines(trip.detail,l,526.,MEDIUM)
	var h:=99.+lines.size()*32.
	var grow:=smoothstep(0.,.37,6.8-task_fade)
	var x:=start_x if reduced else start_x-28.*(1.-grow)
	if solid_hud:rect(x-24.,head_y-31.,589.,h+14.,Color("03101bed"))
	else:gradient(Rect2(x-27.,head_y-34.,745.,h+14.),Color(WASH,.82),Color(WASH,0.))
	rect(x,head_y-8.,4.,20.,AMBER)
	var ind:="%02d / %02d"%[trip.ordinal,trip.total] if trip.total>0 else "%02d"%int(trip.info.index)
	label(x+21.,head_y,ind,20,AMBER,MONO,0,-1.,2)
	label(x+131.,head_y,trip.info.title,20,GRAY,MEDIUM,0,-1.,3)
	label(x,head_y+43.,trip.objective,roundi(30.*ui_scale),WHITE,BOLD,0,-1.,4)
	var y:=head_y+84.
	for t in lines:
		label(x,y,t,l,PAPER,MEDIUM,0,-1.,3)
		y+=32.

func _gauge() -> void:
	var v:=smoothed if trip.kind=="ocean" else smoothed*3.6
	var top:=860.
	var x:=62.
	var strong:=trip.kind=="sea" or trip.kind=="driving"
	if solid_hud:rect(x-22.,top-10.,369.,136.,Color("03101bed"))
	elif strong:
		rect(x-19.,top-9.,334.,136.,Color(WASH,.89))
		gradient(Rect2(x+315.,top-9.,59.,136.),Color(WASH,.89),Color(WASH,0.))
		gradient(Rect2(area.position.x,top-9.,x-19.-area.position.x,136.),Color(WASH,0.),Color(WASH,.89))
	else:gradient(Rect2(x-22.,top-10.,454.,136.),Color(WASH,.84),Color(WASH,0.))
	var name0:String={"driving":"K-26","sea":"KESTREL","ocean":"H42"}.get(trip.kind,"SL")
	var lc:=RED if trip.integrity<26 else AMBER if trip.integrity<55 else accent
	var dec:="%.1f"%v if trip.kind=="ocean" else "%02d"%roundi(v)
	label(x,top+19.,name0,21,accent,NUMBERS,0,-1.,2)
	label(x+171.,top+19.,"机体  %03d"%roundi(trip.integrity),19,lc,MEDIUM,0,-1.,2)
	rect(x,top+41.,275.,2.,Color(GRAY,.45))
	rect(x,top+41.,275.*clampf(trip.integrity*.01,0.,1.),3.,lc)
	label(x,top+80.,dec,50,WHITE,NUMBERS,0,-1.,3)
	label(x+tw(dec,50,NUMBERS)+9.,top+91.,"m/s" if trip.kind=="ocean" else "km/h",20,GRAY,NARROW,0,-1.,2)
	if trip.range_m>=0.:
		rect(x+151.,top+62.,1.6,42.,Color(GRAY,.55))
		label(x+174.,top+81.,_distance(trip.range_m),28,PAPER,NUMBERS,0,-1.,2)

func _buttons() -> void:
	var x:=64.
	var y:=1016.
	var i:=0
	for pair in trip.hints:
		var b:String=keys.hint(pair[0]) if typeof(pair[0])==TYPE_INT else str(pair[0])
		var t:=str(pair[1])
		if b=="" or x>1305. or i>=5:continue
		var w:=cap(x,y,b,WHITE,19)+10.
		label(x+w,y,t,21,PAPER,MEDIUM,0,-1.,3)
		x+=w+tw(t,21,MEDIUM)+27.
		i+=1

func _project(world:Vector3,t:String,index:int,primary:bool) -> void:
	if not world.is_finite():return
	var cam:=trip.camera
	var off:=cam.is_position_behind(world)
	var p:=C if off else cam.unproject_position(world)-origin
	var c:Color=[accent,AMBER,RED,GREEN][clampi(index,0,3)]
	var bounds:=area.grow_individual(-103.,-150.,-103.,-208.)
	if off or not bounds.has_point(p):
		if not primary:return
		var v:=cam.global_transform.affine_inverse()*world
		var h:=Vector2(v.x,-v.y)
		if v.z>0.:
			h.x=maxf(absf(v.x),v.z)*(-1. if v.x<0. else 1.)
		if h.length_squared()<.001:return
		h=h.normalized()
		var n:=h.orthogonal()
		var far:=minf((area.size.x*.5-90.)/maxf(.001,absf(h.x)),(area.size.y*.5-152.)/maxf(.001,absf(h.y)))
		p=C+h*far
		circle(p.x,p.y,21.,WASH)
		polygon(PackedVector2Array([p+h*13.,p-h*8.+n*9.,p-h*4.,p-h*8.-n*9.]),c)
		return
	var r:=12.5*ui_scale if primary else 7.*ui_scale
	if primary and p.distance_to(C)<23.:p.y-=48.
	circle(p.x,p.y,r+3.,GLASS)
	hexagon(p.x,p.y,r,c,false,PI*.5,2.15)
	if primary:circle(p.x,p.y,2.8,c)
	label(p.x,p.y-r-16.,t,22 if primary else 19,PAPER,NUMBERS if primary else MEDIUM,1,-1.,3)

func _status() -> void:
	var y:=144.
	for line in trip.notices:
		alpha=minf(1.,float(line[1])*4.)
		var t:=str(line[0])
		var w:=tw(t,22,MEDIUM)+52.
		gradient(Rect2(1855.-w-85.,y-21.,w+85.,42.),Color(WASH,0.),WASH)
		rect(1852.,y-21.,3.,42.,RED if line[2] else accent)
		label(1829.,y,t,22,AMBER if line[2] else PAPER,MEDIUM,2,-1.,2)
		y+=51.
	alpha=1.

func _action() -> void:
	if trip.interaction=="":return
	var t:=trip.interaction
	var key:=keys.hint(trip.use_button)
	var sz:=roundi(24.*ui_scale)
	var w:=tw(t,sz,MEDIUM)+maxf(31.,tw(key,21,MEDIUM)+16.)+16.
	var x:=C.x-w*.5
	gradient(Rect2(x-64.,719.,64.,57.),Color(WASH,0.),WASH)
	rect(x,719.,w,57.,WASH)
	gradient(Rect2(x+w,719.,64.,57.),WASH,Color(WASH,0.))
	var key_width:=cap(x,748.,key,accent,21,false)
	label(x+key_width+16.,748.,t,sz,PAPER,MEDIUM)
