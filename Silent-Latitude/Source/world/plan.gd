extends RefCounted
## A hand-built sector. Grid coordinates address the 4 m module centres.
## Wall and doorway fronts face into the source cell. A single address owns a passage.
const N := Vector2i.UP
const E := Vector2i.RIGHT
const S := Vector2i.DOWN
const W := Vector2i.LEFT
const DIRS := [N,E,S,W]
const UNIT := 4.0

var id := ""
var title := ""
var subtitle := ""
var cells := {}
var sections := {}
var portals := {}
var markers := {}
var start_pos := Vector3.ZERO
var start_yaw := 0.0
var lamps: Array[Dictionary] = []
var props: Array[Dictionary] = []
var devices: Array[Dictionary] = []
var threats: Array[Dictionary] = []
var tasks: Array[Dictionary] = []
var setpieces: Array[Dictionary] = []
var clues: Array[Dictionary] = []
var signs: Array[Dictionary] = []
var flags := {}
var encounters := {}
var tags := {}
var preset := "midnight"
var climate := "snow"
var first_line := ""
var index := 0
var pressure := 0
var weather_scale := 1.0
var bounds := Rect2i()
var errors: Array[String] = []

func _init(key: String = "", name: String = "", section_name: String = "") -> void:
	id = key
	title = name
	subtitle = section_name

func fault(message: String) -> void:
	errors.append(message)
	push_error("["+id+"] "+message)

static func flat(c: Vector2i, y := 0.0) -> Vector3:
	return Vector3(c.x*UNIT,y,c.y*UNIT)

static func normal(c: Vector2i) -> Vector3:
	return Vector3(c.x,0,c.y)

static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/UNIT+.5),floori(p.z/UNIT+.5))

static func yaw_facing(d: Vector2i) -> float:
	return atan2(float(d.x),float(d.y))

static func edge(c: Vector2i,d: Vector2i) -> Vector2i:
	return c*2+d

func altitude(c: Vector2i) -> float:
	if not cells.has(c): return 0.0
	return float(cells[c].y)

func point(c: Vector2i, dx := 0.0, dz := 0.0, dy := 0.0) -> Vector3:
	var height := altitude(c)
	if cells.has(c) and cells[c].has("ramp"):
		height += Vector2(dx,dz).dot(Vector2(cells[c].ramp))*.5
	return flat(c,height)+Vector3(dx,dy,dz)

func point_at(x: float,z: float, lift := 0.0) -> Vector3:
	var v := Vector3(x*UNIT,0,z*UNIT)
	var c := cell_of(v)
	return point(c,v.x-c.x*UNIT,v.z-c.y*UNIT,lift)

func section(key: String,label: String,style: String,options := {}) -> void:
	var open_air := style in ["deck","ice","exterior","gantry"]
	var info := {
		"key":key,"title":label,"style":style,"height":4.0,"y":0.0,"open":open_air,
		"wall":"wall","floor":"floor","roof":"ceiling","tint":"cold","automatic":true,
		"furnish":true,"has_barrier":true,"brightness":1.0,"tag":key.to_upper(),"origin":Vector2i.ZERO
	}
	match style:
		"engine","pump","tunnel":
			info.wall="wall_pipe"
			info.floor="floor_grate"
			info.tint="sodium"
		"lab","clinic","office":
			info.wall="wall_lab"
			info.floor="floor_lab"
			info.tint="clean"
		"bay","warehouse":
			info.wall="wall_rib"
			info.height=8.0
			info.tint="work"
		"cabins","mess":
			info.wall="wall_hab"
			info.tint="warm"
		"cold","cryo":
			info.wall="wall_cryo"
			info.floor="floor_ice"
			info.tint="blue"
		"control":
			info.wall="wall_lab"
			info.floor="floor_lab"
			info.tint="cyan"
		"pump_room":
			info.wall="wall_pipe"
			info.floor="floor_grate"
			info.tint="red"
		"ice":
			info.floor="floor_ice"
			info.has_barrier=false
			info.automatic=false
		"deck","exterior","gantry":
			info.automatic=false
		"blackout":
			info.tint="red"
			info.brightness=.32
	info.merge(options,true)
	sections[key] = info

func area(key: String, x: int, z: int, w: int, depth: int, tweaks := {}) -> void:
	if not sections.has(key):
		fault("No section "+key)
		return
	var section_data: Dictionary = sections[key]
	if not tags.has(key):
		tags[key] = []
		section_data.origin=Vector2i(x,z)
	for j in range(z,z+depth):
		for i in range(x,x+w):
			var c := Vector2i(i,j)
			if c in cells:
				if cells[c].key==key: continue
				fault("Duplicate cell "+str(c)+" / "+key+" / "+cells[c].key)
				continue
			var info := section_data.duplicate()
			info.merge(tweaks,true)
			info.cell = c
			cells[c] = info
			tags[key].append(c)
			var tile := Rect2i(c,Vector2i.ONE)
			bounds = tile if cells.size()==1 else bounds.merge(tile)

func room(key: String,label: String,style: String,x: int,z: int,w: int,d: int,options := {}) -> void:
	section(key,label,style,options)
	area(key,x,z,w,d)

func change(x: int,z: int,options: Dictionary) -> void:
	var c := Vector2i(x,z)
	if not c in cells:
		fault("Cell not found "+str(c))
		return
	cells[c].merge(options,true)

func ceiling_kind(tile:Dictionary) -> String:
	if tile.roof!="ceiling":return tile.roof
	var c:Vector2i=tile.cell
	var n:=posmod(c.x+c.y,2)
	var edge_cell:bool=c.x==tile.origin.x or c.y==tile.origin.y
	var count:int=tags[tile.key].size()
	if count>3:
		if tile.style=="blackout" and (n==1 or posmod(c.y-c.x,4)==0):return "ceiling_void"
		if tile.style in ["control","office","lab","cabins","mess","hull","engine","clinic","warehouse","bay","tunnel","corridor","cryo","pump","pump_room"] and n==1:
			return "ceiling_void"
		if tile.height>=7.0 and posmod(c.x-c.y,4)!=0:return "ceiling_void"
	if tile.style in ["tunnel","engine","pump","pump_room","warehouse","blackout","bay"]:
		return "ceiling_pipe" if posmod(c.x,3)!=0 else "ceiling_side"
	if tile.style in ["lab","clinic","office"]:return "ceiling_side" if edge_cell else "ceiling_lab"
	if tile.style in ["cabins","mess","control","cryo"]:return "ceiling_side" if posmod(c.y-c.x,3)!=0 else "ceiling"
	return tile.roof

func stair(key: String,label: String,x: int,z: int,d: Vector2i,low := 0.0,count := 2) -> void:
	section(key,label,"stairs",{"automatic":false,"furnish":false,"height":6.0})
	for j in count:
		var c := Vector2i(x,z)+j*d
		area(key,c.x,c.y,1,1,{"y":low+1+j*2,"ramp":d})

func start(x: float,z: float,heading := N) -> void:
	start_pos = point_at(x,z)
	start_yaw = yaw_facing(-heading)
	markers["arrival"] = start_pos

func door(key: String, x: int,z: int,d: Vector2i,need := "",options := {}) -> void:
	var cell := Vector2i(x,z)
	var coord := edge(cell,d)
	if coord in portals:
		fault("Duplicate seam "+str(coord))
		return
	var info := {
		"id":key, "cell":cell, "dir":d, "kind":"door", "need":need, "label":"", "manual":false,
		"width":2.4, "speed":1.0, "power":true, "access":"", "close":true, "sealed":false
	}
	info.merge(options,true)
	portals[coord] = info
	if key!="": markers[key] = point(cell)+normal(d)*2

func opening(x: int,z: int,d: Vector2i,kind := "open") -> void:
	door("",x,z,d,"",{"kind":kind,"width":4.0})

func link(x: int,z: int,d: Vector2i,count: int,kind := "open") -> void:
	var move := Vector2i(absi(d.y),absi(d.x))
	for j in count: opening(x+move.x*j,z+move.y*j,d,kind)

func seam(c: Vector2i,d: Vector2i) -> String:
	var k := edge(c,d)
	if k in portals: return portals[k].kind
	if not cells.has(c): return "wall"
	var tile: Dictionary = cells[c]
	if not cells.has(c+d):
		if tile.open: return "rail" if tile.has_barrier else "outcrop"
		return "wall"
	var b: Dictionary = cells[c+d]
	if tile.key==b.key: return "open"
	return "wall"

func fixture(x: float,z: float, tint := "cold", energy := 1.0, y := 3.46, reach := 6.8, options := {}) -> void:
	var light := {"p":point_at(x,z,y),"tint":tint,"power":energy,"range":reach}
	light.merge(options,true)
	lamps.append(light)

func add_prop(kind: String,x: float,z: float, direction := 0.0, scale_factor := 1.0, options := {}) -> void:
	var info := {
		"kind":kind,"p":point_at(x,z,float(options.get("lift",0))),"yaw":deg_to_rad(direction),
		"scale":scale_factor,"collision":true,"id":""
	}
	info.merge(options,true)
	props.append(info)
	if not info.id.is_empty(): markers[info.id]=info.p

func device(key: String, kind: String, label: String, x: float,z: float,face := S,options := {}) -> void:
	var info := {
		"id":key,"kind":kind,"label":label,"p":point_at(x,z,options.get("lift",0.0)),
		"face":face,"yaw":yaw_facing(face),"reach":2.45,"need":"","data":{},"manual":true
	}
	info.merge(options,true)
	devices.append(info)
	markers[key]=info.p

func on_wall(key: String, kind: String, label: String, x: int, z: int, side: Vector2i, options := {}) -> void:
	var pos := Vector2(x,z)+Vector2(side)*.420
	device(key,kind,label,pos.x,pos.y,-side,options)

func signboard(text: String,x: int,z: int,side: Vector2i,y := 2.22,w := 2.5, options := {}) -> void:
	var c := Vector2i(x,z)
	var gap:=.256 if cells.has(c+side) else .141
	var info := {
		"text":text,"p":point(c)+normal(side)*(1.84-gap)+Vector3.UP*y,"face":-side,"w":w,"mount":gap+.097,
		"kind":"direction","caption":"","color":"white"
	}
	info.merge(options,true)
	signs.append(info)

func agent(kind: String,x: float,z: float,dir := S,settings := {}) -> void:
	var info := {"kind":kind,"p":point_at(x,z),"dir":dir,"key":"","when":"","group":"","route":[]}
	info.merge(settings,true)
	threats.append(info)

func task(key: String,label: String,detail: String,options := {}) -> void:
	var obj := {"id":key,"label":label,"detail":detail,"kind":"use","target":key,"line":"","after":"","save":true}
	obj.merge(options,true)
	tasks.append(obj)

func validate() -> bool:
	if not cell_of(start_pos) in cells: fault("Start outside floor")
	for e in portals.values():
		if not cells.has(e.cell) or not cells.has(e.cell+e.dir): fault("Passage to void "+str(e.cell))
	for item in threats+devices:
		if not cell_of(item.p) in cells: fault("Object outside room at "+str(item.p))
	var seen := {}
	for obj in tasks:
		if obj.id in seen: fault("Task repeated "+obj.id)
		seen[obj.id]=true
		if obj.kind in ["use","approach"] and not obj.target in markers: fault("Missing objective "+str(obj.target))
	return errors.is_empty()
