extends "res://ui/canvas.gd"
const Plan=preload("res://world/plan.gd")
const Field=preload("res://core/expedition.gd")
const INCOMPLETE=Color("17303c")
const OUTLINE=Color("577282")
const ACCEPT=Color("77dbc6")
const DISC=Color("405867")
const GRID=Color("8ecbde19")
const GRADIENT=Color("183340")
var crop:=Rect2(148.,309.,1038.,581.)
var map:Plan
var mission:Field
var frame_origin:=Vector2.ZERO
var frame_size:=Vector2.ONE
var offset:=Vector2.ZERO
var factor:=1.
var zoom:=1.
var focus:=Vector2.ZERO
var grid_pos:=Vector2.ZERO
var map_center:=Vector2.ZERO
var anchor:=Vector2.ZERO
var center_on_actor:=true
var draw_labels:=true
var pal:={}
var title:=""
var line:=""
var p0:=Vector2.ZERO
var regions:=[]
var metric:=1.
var hot:=""
var motion:=Vector2.ZERO
var pointer:=Vector2(-9999,-9999)
var target_name:=""
var region_data:={}
var frame:=Rect2()
var placements:Array=[]
var marker_only:=false
var north:=Vector2.UP
var nav_visible:=true
var marker_info:Dictionary={}
var highlight:=Vector2.ZERO

func _ready() -> void:
	fonts()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true

func position_in(s:Control) -> void:
	position=s.origin+crop.position
	size=crop.size
	accent=s.accent
	queue_redraw()

func read_field(level:Field) -> void:
	mission=level
	map=level.data
	metric=Plan.UNIT
	frame_origin=Vector2(map.bounds.position)-Vector2.ONE*.5
	frame_size=Vector2(map.bounds.size)
	factor=minf((size.x-110.)/frame_size.x,(size.y-81.)/frame_size.y)
	map_center=frame_origin+frame_size*.5
	zoom=1.
	focus=map_center
	region_data={}
	for section in map.sections:
		if not map.tags.has(section):continue
		var cells:Array=map.tags[section]
		if cells.is_empty():continue
		var v:=Vector2.ZERO
		for c in cells:v+=Vector2(c)
		v/=cells.size()
		var best:=INF
		var nearest:=v
		for c in cells:
			var d:=Vector2(c).distance_squared_to(v)
			if d<best:nearest=Vector2(c);best=d
		region_data[section]=v if best<.8 else nearest
	queue_redraw()

func _unit(p:Vector3) -> Vector2:return Vector2(p.x,p.z)/metric
func screen(v:Vector2) -> Vector2:return (v-focus)*factor*zoom+size*.5
func coordinates(v:Vector2) -> Vector2:return (v-size*.5)/(factor*zoom)+focus
func project(p:Vector3) -> Vector2:return screen(_unit(p))

func scale_view(dir:float,around:Vector2) -> void:
	var prior:=coordinates(around)
	zoom=clampf(zoom*pow(1.31,dir),1.,6.6)
	focus+=(prior-coordinates(around))
	clamp_view()
	queue_redraw()

func clamp_view() -> void:
	if zoom<=1.01:
		focus=map_center
		return
	var r:=frame_size*.55*(1.-1./zoom)
	focus=focus.clamp(map_center-r,map_center+r)

func pan(v:Vector2) -> void:
	if zoom<=1.01:zoom=1.54
	focus+=v/(factor*zoom)
	clamp_view()
	queue_redraw()

func locate(mode:String) -> void:
	if mode=="actor" and mission:
		focus=_unit(mission.player.position)
		zoom=clampf(69./factor,1.69,4.38)
	elif mode=="goal" and mission:
		focus=_unit(mission.marker)
		zoom=clampf(69./factor,1.69,4.38)
	else:
		zoom=1.;focus=map_center
	clamp_view()
	queue_redraw()

func under(v:Vector2) -> String:
	if not map:return ""
	if not Rect2(Vector2.ZERO,size).has_point(v):return ""
	var c:=Vector2i(coordinates(v).round())
	for entry in placements:
		if entry[0].distance_to(v)<14.:return entry[1]
	if c in map.cells:
		var region:Dictionary=map.cells[c]
		return region.title+"   /   "+region.tag
	return ""

func _draw() -> void:
	if not visible or not map or not mission:return
	alpha=1.
	frame=Rect2(Vector2.ZERO,size)
	color_field()
	placements.clear()
	var actor:=project(mission.player.position)
	var target:=project(mission.marker)
	grid_pos=screen(Vector2.ZERO)
	var pitch:=factor*zoom
	var radius:=pitch*.5
	var bounds:=Rect2(-Vector2.ONE*pitch,size+Vector2.ONE*pitch*2.)
	var spacing:=pitch
	while spacing<37.:spacing*=2.
	for i in range(ceili(size.x/spacing)):
		var x:=fposmod(grid_pos.x,spacing)+i*spacing
		strip(x,0.,x,size.y,GRID,1.)
	for j in range(ceili(size.y/spacing)):
		var y:=fposmod(grid_pos.y,spacing)+j*spacing
		strip(0.,y,size.x,y,GRID,1.)
	for cell in map.cells:
		var p:=screen(Vector2(cell))
		if not bounds.has_point(p):continue
		var info:Dictionary=map.cells[cell]
		var present:bool=mission.visits.has(str(cell.x)+","+str(cell.y))
		var tone:=INCOMPLETE if not mission.seen.has(info.key) else (DISC if present else Color("2b4855"))
		if info.open:tone=tone.lerp(Color("345260"),.29)
		if info.key==mission.section.get("key",""):tone=tone.lerp(accent,.25)
		var a:=p-Vector2.ONE*radius
		rect(a.x,a.y,pitch+.342,pitch+.342,tone)
		if mission.visits.has(str(cell.x)+","+str(cell.y)) and pitch>28.:
			circle(p.x,p.y,1.25,Color(PAPER,.28))
		if info.has("ramp"):
			var axis:=Vector2(info.ramp)
			var u:=axis.orthogonal()*radius*.81
			for j in 5:
				var center:=p+axis*radius*(j*.35-.7)
				draw_line(center-u,center+u,Color(GRAY,.68),1.48,true)
	for cell in map.cells:
		var p:=screen(Vector2(cell))
		if not bounds.has_point(p):continue
		for d in Plan.DIRS:
			if (d==Plan.N or d==Plan.W) and map.cells.has(cell+d):continue
			var kind:=map.seam(cell,d)
			if kind in ["open","outcrop","rail_open"]:continue
			var side:=Vector2(d)
			var centre:=p+side*radius
			var along:=side.orthogonal()*radius
			var tint:=OUTLINE if kind=="wall" else Color("607f8d")
			var thick:=clampf(pitch*.074,1.4,3.3)
			if kind=="door":
				var gate:Dictionary=map.portals[Plan.edge(cell,d)]
				var accessible:bool=mission.station.doors.has(gate.id) and mission.station.doors[gate.id].unlocked
				draw_line(centre-along,centre-along*.66,PAPER,thick,true)
				draw_line(centre+along,centre+along*.66,PAPER,thick,true)
				if not accessible:
					draw_line(centre-along*.61,centre+along*.61,RED,thick+1.2,true)
				else:
					draw_line(centre-along*.36,centre+along*.36,ACCEPT,1.4,true)
			else:
				if kind=="window":tint=accent
				if not (cell+d) in map.cells:tint=Color("9eb7c1")
				draw_line(centre-along,centre+along,tint,thick,true)
	# The traced route is the live collision-aware navigation, not a straight line.
	if nav_visible and mission.guidance.size()>0 and not mission.current.is_empty():
		var p:=actor
		for point in mission.guidance:
			var q:=project(point)
			if p.distance_squared_to(q)<.1:continue
			draw_line(p,q,Color(INK,.74),6.2,true)
			draw_line(p,q,Color(AMBER,.92),2.74,true)
			p=q
	var taken:=[Rect2(actor-Vector2(21.,21.),Vector2.ONE*42.),Rect2(target-Vector2(21.,21.),Vector2.ONE*42.)]
	for dev in mission.devices.values():
		if dev.complete and not dev.spec.get("repeat",false):continue
		if (dev.kind not in ["record","log","station","case","med","rescue","part","tool","ammo","lure"]) or dev.spec.get("hidden",false):continue
		var cell:=Plan.cell_of(dev.position)
		if cell not in map.cells:continue
		var region:String=map.cells[cell].key
		if not mission.seen.has(region):continue
		var p:=project(dev.use_point)
		if not frame.grow(-7.).has_point(p):continue
		var important:bool=dev.kind in ["record","log","station","tool"]
		if not important and pitch<33.:continue
		if p.distance_to(actor)<13. or p.distance_to(target)<16.:continue
		var near:bool=false
		for item in placements:
			if item[0].distance_to(p)<13.:near=true;break
		if near:continue
		var c:=PAPER if important else GRAY
		circle(p.x,p.y,10.,INK)
		match dev.kind:
			"record","log":
				outline(p.x-4.5,p.y-6.,9.,12.,c)
				strip(p.x-2.,p.y-2.,p.x+2.,p.y-2.,c)
				strip(p.x-2.,p.y+2.,p.x+2.,p.y+2.,c)
			"station":hexagon(p.x,p.y,6.2,accent,false,PI*.5,2.)
			_:
				rect(p.x-4.7,p.y-1.,9.4,2.,c)
				rect(p.x-1.,p.y-4.7,2.,9.4,c)
		placements.append([p,dev.label])
		taken.append(Rect2(p-Vector2.ONE*9.,Vector2.ONE*18.))
	if draw_labels:
		for key in region_data:
			var g:Dictionary=map.sections[key]
			var p:=screen(region_data[key])
			var name0:String=g.title if pitch>34. else g.tag
			var w:=tw(name0,18,MEDIUM)
			if not frame.grow(-26.).has_point(p):continue
			for dir in [0.,-1.,1.,-2.,2.]:
				var q:=p+Vector2.UP*float(dir)*24.
				var box:=Rect2(q-Vector2(w*.5+6.,12.),Vector2(w+12.,24.))
				var free_space:=true
				for r in taken:
					if box.intersects(r):free_space=false;break
				if not free_space:continue
				if not frame.grow(-6.).encloses(box):continue
				label(q.x,q.y,name0,18,PAPER if mission.seen.has(key) else DIM,MEDIUM,1,-1.,3)
				taken.append(box)
				break
	for unit in mission.arena.units:
		if not unit.enabled or unit.hp<=0. or unit.mark<=.0:continue
		var p:=project(unit.position)
		circle(p.x,p.y,4.9,RED)
		arc(p.x,p.y,9.,.0,TAU,RED,1.5)
	if not mission.current.is_empty():
		circle(target.x,target.y,15.3,INK)
		hexagon(target.x,target.y,12.2,AMBER,false,PI*.5,2.3)
		circle(target.x,target.y,4.2,AMBER)
	north=Vector2.UP.rotated(-mission.player.yaw)
	actor_icon(actor,north)
	arc(45.,50.,17.,0.,PI*2.,DIM,1.3)
	label(45.,22.,"N",17,GRAY,NUMBERS,1)
	polygon(PackedVector2Array([px(45.,36.),px(37.,59.),px(45.,55.),px(53.,59.)]),PAPER)
	var x:=32.
	var y:=size.y-31.
	rect(x-16.,y-32.,157.,52.,Color(INK,.89))
	var metres:=10. if pitch<47. else 4.
	var line_width:=metres*pitch/metric
	while line_width>123.:metres*=.5;line_width*=.5
	strip(x,y,x+line_width,y,PAPER,2.)
	strip(x,y-6.,x,y+4.,PAPER,2.)
	strip(x+line_width,y-6.,x+line_width,y+4.,PAPER,2.)
	label(x,y-18.,str(snappedf(metres,.1))+" m",17,PAPER,MONO)
	if pointer!=Vector2(-9999,-9999) and frame.has_point(pointer):
		var text:=under(pointer)
		var w:=tw(text,20,MEDIUM)+28.
		if text!="":
			var p:=Vector2(clampf(pointer.x+14.,8.,size.x-w-8.),clampf(pointer.y-49.,6.,size.y-49.))
			rect(p.x,p.y,w,42.,Color("04111efa"))
			label(p.x+14.,p.y+21.,text,20,PAPER,MEDIUM)

func color_field() -> void:
	rect(.0,.0,size.x,size.y,Color("06121adb"))
	outline(1.,1.,size.x-2.,size.y-2.,Color("617c8c81"),1.)
	corner(1.,1.,size.x-2.,size.y-2.,19.,Color("85a8ba"),2.1)

func actor_icon(p:Vector2,u:Vector2) -> void:
	var v:=u.orthogonal()
	circle(p.x,p.y,16.7,Color(INK,.95))
	polygon(PackedVector2Array([p+u*16.,p-u*10.+v*10.,p-u*5.,p-u*10.-v*10.]),accent)
