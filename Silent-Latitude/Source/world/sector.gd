extends Node3D
## Sector realization. The headless path uses identical geometry, triggers and door travel.
const Plan=preload("plan.gd")
const Store=preload("store.gd")
const PressureDoor=preload("pressure_door.gd")
const Residue=preload("patina.gd")
const LightRig=preload("light_rig.gd")

var plan: Plan
var library: Store
var room_mesh: Node3D
var steel: StaticBody3D
var motors:Array=[]
var doors := {}
var objects := {}
var light: LightRig
var visual:=true
var detail:=2
var event_flags := {}
var labels: Array[Label3D]=[]
var font: SystemFont
var digits: SystemFont
var rail_mat: StandardMaterial3D
var base_mat: StandardMaterial3D
var safety: StandardMaterial3D
var white: StandardMaterial3D
var nameplate: StandardMaterial3D
var stamp: StandardMaterial3D
var alert:=Color("ff5627")
var paper:=Color("e1ecee")
var cyan:=Color("66edde")
var last_sun:=false

func make(spec: Plan, depot: Store, with_picture:=true,quality:=2) -> void:
	plan=spec
	visual=with_picture
	detail=quality
	library=depot
	library.reset()
	steel=StaticBody3D.new()
	steel.collision_layer=1
	steel.collision_mask=0
	add_child(steel)
	room_mesh=Node3D.new()
	add_child(room_mesh)
	if visual:
		_light()
		_palette()
	for key in plan.cells: _cell(key)
	for p in plan.portals.values():
		if p.kind=="door": _install(p)
	if visual:
		for s in plan.signs: _sign(s)
		library.flush(room_mesh)
		var patina:=Residue.new()
		add_child(patina)
		patina.build(plan,detail)
		print("SECTOR ",plan.id, " cells ",plan.cells.size()," | ", library.stats)
	set_flags({})
	if visual: light.refresh(plan.start_pos,0)

func _light() -> void:
	light=LightRig.new()
	add_child(light)
	light.build(plan,detail)

func _palette() -> void:
	font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","WenQuanYi Micro Hei"])
	font.font_weight=650
	digits=SystemFont.new()
	digits.font_names=PackedStringArray(["Bahnschrift","DIN Alternate","Arial"])
	digits.font_weight=600
	rail_mat=library.material("railing",Color("cc6928"),.42,.41)
	base_mat=library.material("csteel",Color("2a3641"),.65,.5)
	safety=library.material("safety",Color("e65127"),.15,.5)
	white=library.material("white",Color("b2c6ce"),.3,.41)
	nameplate=library.material("sign",Color("111e27"),.21,.48)
	stamp=library.material("stamp",Color("d2dfdf"),.34,.55,.245)

func _cell(c: Vector2i) -> void:
	var tile: Dictionary=plan.cells[c]
	var center:=plan.point(c)
	var h: float=tile.height
	var open: bool=tile.open
	if tile.has("ramp"):
		_stair(c,center,tile.ramp)
	else:
		if not tile.get("pit",false) and not tile.get("car",false):
			library.shape(steel,center+Vector3.DOWN*.105,Vector3(4,.21,4))
			if visual and tile.floor!="":
				var yaw_floor:=0.
				if tile.floor=="floor_ice":
					yaw_floor=PI if posmod(hash(c),7)<3 else 0.
				library.model(tile.floor,center,yaw_floor)
		if not open:
			library.shape(steel,center+Vector3.UP*(h-.08),Vector3(4,.36,4))
			if visual and tile.roof!="":
				var roof: String=plan.ceiling_kind(tile)
				light.push_ceiling(library,tile.key,roof,center+Vector3.UP*h)
	for d in Plan.DIRS:
		h=tile.height
		var kind:=plan.seam(c,d)
		var pos: Vector3=center+Plan.normal(d)*2.0
		var yaw:=Plan.yaw_facing(-d)
		var orient:=Basis(Vector3.UP,yaw)
		var normal:=orient.z
		var neighbor: Dictionary=plan.cells.get(c+d,{})
		if tile.has("ramp") and tile.ramp.abs()==d.abs(): continue
		if kind in ["open","door"]:
			if visual and not open and not neighbor.is_empty():
				var cutoff: float=h+tile.y
				var from_height: float=neighbor.y+neighbor.height
				if kind=="door" or neighbor.has("ramp"): from_height=minf(from_height,tile.y+4)
				if neighbor.open: from_height=tile.y+4
				if cutoff-from_height>.157:
					var over:Vector3=pos+Vector3.UP*(from_height-tile.y)
					_wall_mesh(over,yaw,cutoff-from_height,tile.wall)
					if plan.climate!="interior":
						var outer: String="wall_exterior" if library.can_make("wall_exterior") else "wall_rib"
						_wall_mesh(over-normal*.221,yaw+PI,cutoff-from_height,outer)
			continue
		if kind=="water_edge":
			if not tile.get("pit",false):
				_barrier(pos,yaw,false)
			continue
		if kind=="gallery" and not neighbor.is_empty():
			# One edge, two elevations. Bullets and light are free above the rail.
			if tile.y>neighbor.y:
				library.shape(steel,pos+Vector3.UP*.62,Vector3(4.,1.24,.157),orient)
				if visual:
					library.model("railing",pos,yaw,Vector3(1.,1.069,1.))
					library.model("beam",pos-Vector3.UP*.323,yaw)
			else:
				var dh:float=neighbor.y-tile.y
				library.shape(steel,pos+Vector3.UP*dh*.5,Vector3(4,dh,.27),orient)
				if visual:_wall_mesh(pos,yaw,dh,"wall_exterior" if tile.get("windpack",false) else tile.wall)
			continue
		if kind in ["rail","outcrop"]:
			if not neighbor.is_empty() and neighbor.y==tile.y and (d==Plan.W or d==Plan.N):continue
			if tile.get("turnpike",Vector2i.ZERO)==d:
				library.shape(steel,pos+Vector3.UP*1.36,Vector3(4.,2.72,.21),orient)
			elif tile.get("landing_edge",Vector2i.ZERO)==d:
				library.shape(steel,pos+Vector3.UP*1.35,Vector3(4,2.7,.18),orient)
				if visual:
					library.model("railing",pos+orient.x*.715,yaw,Vector3(.6425,1.,1.))
					library.prism(Transform3D(orient,pos-orient.x*1.89+Vector3.UP*.555),Vector3(.086,1.11,.088),rail_mat)
			else:_barrier(pos,yaw,kind=="outcrop")
			continue
		if kind=="void": continue
		var wall: String=tile.get("walls",{}).get(d,tile.wall)
		if kind=="window" or wall=="wall_glazed":wall="wall_window"
		if wall=="wall_pano":wall="wall_bridge"
		if open and not neighbor.is_empty() and not neighbor.open:
			h=neighbor.height
			if plan.climate=="upland":h=maxf(.34,neighbor.y+neighbor.height-tile.y)
		# Each prefabricated wall has its backing plate 18 cm behind the mounting plane.
		# Keep the two linings on their own side of a shared bulkhead.
		var shared:=not neighbor.is_empty()
		var offset:=.144 if kind=="window" else .113
		if not shared: offset=0.
		if tile.has("ramp"):
			pos.y-=1.012
			h+=1.012
		pos+=normal*offset
		var pad:=.175 if kind=="window" else .13
		var depth:=.33
		if wall in ["wall_pipe","wall_rib"]: pad=.22
		library.shape(steel,pos+Vector3.UP*(h*.5)+normal*(pad-depth*.5),Vector3(4,h,depth),orient)
		if visual:
			if shared and tile.key!=neighbor.key and open:
				if not neighbor.open and wall in ["wall_window","wall_bridge","wall_medic","wall_buckle"]:
					# The optical frame has its own exterior. A full solid steel panel here would black it out.
					var floor_y:float=neighbor.y
					var height_inside:float=neighbor.height
					var ratio:=maxi(1,roundi(height_inside/4.))
					# The sill belongs to the occupied storey. A low pavement can
					# expose an entire foundation below it, not a taller window.
					var foundation:=floor_y-pos.y
					if foundation>.07:_wall_mesh(pos,yaw,foundation,"wall_rib")
					var base:float=maxf(pos.y,floor_y+height_inside/ratio)
					var crown:float=floor_y+height_inside-base
					if crown>.067:_wall_mesh(Vector3(pos.x,base,pos.z),yaw,crown,"wall_rib")
					continue
				wall="wall_exterior"
			_wall_mesh(pos,yaw,h,wall)
			if not open and plan.climate=="upland":
				# Clad the exposed sides of the tower above the surrounding low roofs.
				# A window or louvre must stay open at the occupied floor, even when
				# that storey rises above the neighbouring building.
				var skin:=pos-normal*(.228 if shared else .218)
				var top:float=pos.y+h
				var peer:float=0.
				if shared:peer=neighbor.y+neighbor.height
				if not shared or not neighbor.open:
					if peer<pos.y-.04:
						_wall_mesh(Vector3(skin.x,peer,skin.z),yaw+PI,pos.y-peer,"wall_rib")
					if shared:
						var lower:=maxf(pos.y,peer)
						if wall in ["wall_window","wall_bridge","wall_medic","wall_buckle"]:
							lower=maxf(lower,pos.y+h/maxi(1,roundi(h/4.)))
						if top>lower+.09:_wall_mesh(Vector3(skin.x,lower,skin.z),yaw+PI,top-lower,"wall_exterior")
			if not shared and not open and plan.climate!="interior" and not wall in ["wall_window","wall_pano","wall_glazed","wall_bridge","wall_medic","wall_buckle"]:
				var shell: String="wall_exterior" if library.can_make("wall_exterior") else "wall_rib"
				_wall_mesh(pos-normal*.218,yaw+PI,h,shell)

func _wall_mesh(pos: Vector3,yaw: float,h: float,kind: String) -> void:
	var count:=maxi(1,roundi(h/4.0))
	for i in count:
		var model: String=kind if i==0 else "wall_rib"
		var tf:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(1,h/count*.25,1)),pos+Vector3.UP*(h/count*i))
		library.transformed(model,tf)
		if model in ["wall_hvac","wall_evap"]:motors.append([model,tf])

func _stair(c: Vector2i,pos: Vector3,dir: Vector2i) -> void:
	var yaw:=Plan.yaw_facing(-dir)
	var slope:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,atan(.5))
	library.shape(steel,pos-slope.y*.095,Vector3(3.93,.22,sqrt(20)),slope)
	for side in [-1.,1.]:
		library.shape(steel,pos+slope.x*1.514*side+Vector3.UP*.473,Vector3(.218,1.15,sqrt(20)),slope)
	if visual:
		if library.can_make("stairs"):
			library.model("stairs",pos-Vector3.UP,yaw)
		else: library.prism(Transform3D(slope,pos-slope.y*.07),Vector3(3.5,.14,sqrt(20)),base_mat)
		var angle:=slope.scaled_local(Vector3(1.,1.,sqrt(20.)*.25))
		library.transformed("ceiling",Transform3D(angle,pos+Vector3.UP*4.))

func _barrier(pos: Vector3,yaw: float,outcrop: bool) -> void:
	var orientation:=Basis(Vector3.UP,yaw)
	library.shape(steel,pos+Vector3.UP*1.35,Vector3(4,2.7,.18),orientation)
	if not visual: return
	if not outcrop and library.can_make("railing"):
		library.model("railing",pos,yaw)
	else:
		var start:=Transform3D(orientation,pos)
		for i in 4:
			var x: float=-1.88+1.255*i
			library.prism(start.translated_local(Vector3(x,.565,0)),Vector3(.07,1.13,.07),base_mat)
		for hh in [.16,.56,1.1]:
			library.prism(start.translated_local(Vector3(0,hh,0)),Vector3(4,.074,.086),rail_mat if hh>1 else base_mat)

func _install(spec: Dictionary) -> void:
	var gate:=PressureDoor.new()
	add_child(gate)
	var p:=plan.point(spec.cell)+Plan.normal(spec.dir)*2
	var yaw:=Plan.yaw_facing(-spec.dir)
	var u:=Basis(Vector3.UP,yaw)
	gate.transform=Transform3D(u,p)
	gate.build(spec,library,visual)
	doors[spec.id]=gate
	for j in [-1,1]:
		library.shape(steel,p+u*Vector3(j*1.6,1.51,-.084),Vector3(.8,3.02,.53),u)
	library.shape(steel,p+u*Vector3(0,3.52,-.075),Vector3(4,1.04,.54),u)
	if visual:
		library.model("door_frame",p,yaw)
		var inner: Dictionary=plan.cells[spec.cell]
		var outer: Dictionary=plan.cells[spec.cell+spec.dir]
		_door_name(Transform3D(u,p+u*Vector3(0,3.401,.206)),outer)
		_door_name(Transform3D(u*Basis(Vector3.UP,PI),p+u*Vector3(0,3.401,-.388)),inner)

func _door_name(frame: Transform3D,district: Dictionary) -> void:
	library.prism(frame,Vector3(1.62,.232,.016),nameplate,false)
	library.prism(frame.translated_local(Vector3(-.552,0,.012)),Vector3(.445,.205,.014),safety,false)
	_label3d(district.tag,frame.translated_local(Vector3(-.555,-.004,.026)),.102,Color.WHITE,true)
	_label3d(district.title,frame.translated_local(Vector3(.237,0,.019)),.117,paper,false)

func _sign(info: Dictionary) -> void:
	var wide: float=info.w
	var base:=Transform3D(Basis(Vector3.UP,Plan.yaw_facing(info.face)),info.p)
	if info.has("size"):base.basis=base.basis.scaled(Vector3.ONE*float(info.size))
	if info.has("bracket"):
		library.prism(base.translated_local(Vector3(.0,-.113,-.218)),Vector3(.082,.145,.399),base_mat)
	if info.has("mount"):
		var m:float=info.mount
		for side0 in [-.32,.32]:
			library.prism(base.translated_local(Vector3(wide*side0,.01,-m*.5)),Vector3(.099,.512,m),base_mat)
	library.prism(base,Vector3(wide,.86,.048),nameplate,false)
	library.prism(base.translated_local(Vector3(-wide*.426,.0,.026)),Vector3(.04,.66,.018),safety,false)
	_label3d(info.text,base.translated_local(Vector3(.03,.094,.031)),minf(.305,wide*.79/maxi(1,String(info.text).length())),paper)
	_label3d(info.caption,base.translated_local(Vector3(.03,-.215,.031)),minf(.105,wide*1.24/maxi(1,String(info.caption).length())),Color("a7bcce"),true)

func _label3d(words: String,tf: Transform3D,size_m: float,tint: Color,latin:=false) -> Label3D:
	var label:=Label3D.new()
	label.text=words
	label.font=digits if latin else font
	label.font_size=64
	label.outline_size=0
	label.pixel_size=size_m/64.0
	label.modulate=tint
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.alpha_cut=Label3D.ALPHA_CUT_DISABLED
	label.no_depth_test=false
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.transform=tf
	label.visibility_range_end=40
	label.visibility_range_end_margin=8
	add_child(label)
	labels.append(label)
	return label

func set_flags(completed: Dictionary) -> void:
	event_flags=completed
	if light:light.active_switches=completed
	for gate in doors.values():
		var requirement: String=gate.info.need
		var before: bool=gate.unlocked
		var ready: bool=requirement=="" or bool(completed.get(requirement,false))
		gate.unlocked=ready and gate.info.power and not gate.sealed
		if gate.unlocked!=before: gate._color()

func tick(dt: float, feet: Vector3, by_door: Dictionary={}) -> Array:
	var sounds: Array=[]
	for gate in doors.values():
		var requirement: String=gate.info.need
		var clear: bool=(requirement=="" or event_flags.get(requirement,false)) and gate.info.power
		if feet.distance_squared_to(gate.position)>64.0 and gate.opened==0 and not gate.trigger: continue
		var e: int=gate.tick(dt,feet,clear,by_door.get(gate.key,false))
		if e!=0: sounds.append([gate.position,e])
	return sounds
