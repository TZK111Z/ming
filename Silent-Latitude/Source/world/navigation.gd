extends RefCounted
## Surface network, sampled every 0.8 m. Doors are explicit graph vertices. Each
## lock, even one that connects a pair of rooms through multiple airlocks, can
## invalidate a route without rebaking an entire station.

const Plan=preload("plan.gd")
const Sector=preload("sector.gd")
const SIZE:=5
const STEP:=.80
const RECT:=1.60
const PAD:=.39
var grid: AStar3D
var grid_cell:={}
var cell_nodes:={}
var at:={}
var passages:={}
var passage_edge:={}
var regions:={}
var map: Plan
var area: Sector
var obstacles:={}
var revision:=0
var costs:={}
var ids:=PackedVector3Array()
var by_section:={}
var debug_failures:=0
var lane_count:=0

func create(parts: Sector,footprints: Array=[]) -> void:
	area=parts
	map=area.plan
	grid=AStar3D.new()
	grid.reserve_space(map.cells.size()*SIZE*SIZE+map.portals.size()+1)
	for datum in footprints:
		if datum.get("skip_nav",false):continue
		var point: Vector3=datum.p
		var span: Vector3=datum.size
		var rotation_y:=float(datum.get("yaw",0))
		var box:=[Vector2(point.x,point.z),Vector2(span.x,span.z)*.5,
			cos(rotation_y),sin(rotation_y),point.y-span.y*.5,point.y+span.y*.5]
		var center:=Plan.cell_of(point)
		var n:=ceili(.125*maxf(span.x,span.z)+.2)
		for j in range(-n,n+1):
			for i in range(-n,n+1):
				var c:=center+Vector2i(i,j)
				if not obstacles.has(c): obstacles[c]=[]
				obstacles[c].append(box)
	for c in map.cells:
		_make_cell(c)
	for v in at:
		var a:int=at[v]
		for d in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,1)]:
			var u:Vector2i=v+d
			if not at.has(u):continue
			var b:int=at[u]
			if d.x and d.y:
				var e:=Vector2i(v.x,u.y)
				var f:=Vector2i(u.x,v.y)
				if not at.has(e) or not at.has(f):continue
				if not _adjacent(a,at[e]) or not _adjacent(a,at[f]) or not _adjacent(b,at[e]) or not _adjacent(b,at[f]):continue
			elif not _adjacent(a,b): continue
			if absf(ids[a].y-ids[b].y)>.7:continue
			grid.connect_points(a,b)
	for seam in map.portals:
		var spec:Dictionary=map.portals[seam]
		if spec.kind=="door": _bridge(spec)
	sync_gates()
	lane_count=grid.get_point_count()

func valid_spot(p: Vector3, radius:=PAD) -> bool:
	var cell:=Plan.cell_of(p)
	if not cell in map.cells:return false
	var y:=map.point_at(p.x*.25,p.z*.25).y
	for b in obstacles.get(cell,[]):
		if b[4]>y+1.76 or b[5]<y+.149: continue
		var d:=Vector2(p.x,p.z)-(b[0] as Vector2)
		var u:=Vector2(d.x*b[2]-d.y*b[3],d.x*b[3]+d.y*b[2]).abs()-(b[1] as Vector2)
		if Vector2(maxf(0,u.x),maxf(0,u.y)).length_squared()<radius*radius:return false
	return true

func _make_cell(c: Vector2i) -> void:
	var tile:Dictionary=map.cells[c]
	if tile.get("pit",false) or tile.get("unwalkable",false):return
	var group:=[]
	var can:=PackedByteArray()
	var pad_min:=[-RECT,-RECT]
	var pad_max:=[RECT,RECT]
	for d in Plan.DIRS:
		var mode:=map.seam(c,d)
		var hard_limit:=1.195
		if mode=="open": continue
		if mode=="door": hard_limit=1.184
		if tile.has("ramp") and tile.ramp.abs()!=d.abs(): hard_limit=.94
		if d.x<0:pad_min[0]=-hard_limit
		if d.x>0:pad_max[0]=hard_limit
		if d.y<0:pad_min[1]=-hard_limit
		if d.y>0:pad_max[1]=hard_limit
	var floor_cost:float=tile.get("travel",1.)
	for j in SIZE:
		for i in SIZE:
			var x:float=lerpf(pad_min[0],pad_max[0],i/float(SIZE-1))
			var z:float=lerpf(pad_min[1],pad_max[1],j/float(SIZE-1))
			var p:=map.point(c,x,z)
			if obstacles.has(c) and not valid_spot(p):continue
			var k:=ids.size()
			grid.add_point(k,p,floor_cost)
			ids.append(p)
			group.append(k)
			at[c*SIZE+Vector2i(i,j)]=k
			grid_cell[k]=c
	cell_nodes[c]=group
	var key:String=tile.key
	if not by_section.has(key):by_section[key]=[]
	by_section[key].append_array(group)

func _adjacent(a:int,b:int) -> bool:
	var c:Vector2i=grid_cell[a]
	var d:Vector2i=grid_cell[b]
	if c==d:return true
	return map.seam(c,d-c)=="open"

func _bridge(info:Dictionary) -> void:
	var base:Vector2i=info.cell
	var delta:Vector2i=info.dir
	var p:=map.point(base)+Plan.normal(delta)*2.
	var k:=ids.size()
	ids.append(p)
	grid.add_point(k,p)
	passages[info.id]=k
	passage_edge[k]=info.id
	grid_cell[k]=base
	for c in [base,base+delta]:
		var count:=0
		for index in cell_nodes.get(c,[]):
			var gap:=ids[index]-p
			var lateral:=gap.z if delta.x else gap.x
			if absf(lateral)>.79 or gap.length_squared()>1.96:continue
			grid.connect_points(index,k)
			count+=1
		if count==0:
			debug_failures+=1
			push_warning(map.id+" | no passage at "+info.id+" from "+str(c))

func sync_gates(all_open:=false) -> void:
	for id in passages:
		var gate=area.doors[id]
		var blocked:bool=not all_open and (not gate.unlocked or gate.lock_until>0)
		var k:int=passages[id]
		if grid.is_point_disabled(k)!=blocked:
			grid.set_point_disabled(k,blocked)
			revision+=1

func nearby(p:Vector3,include_neighbours:=false) -> int:
	var c:=Plan.cell_of(p)
	var best:=-1
	var dist:=INF
	for k in cell_nodes.get(c,[]):
		if grid.is_point_disabled(k): continue
		var d:=p.distance_squared_to(ids[k])
		if d<dist:
			dist=d
			best=k
	if best>=0 and not include_neighbours:return best
	for d in Plan.DIRS:
		if map.cells.has(c) and map.seam(c,d)!="open":continue
		for k in cell_nodes.get(c+d,[]):
			if grid.is_point_disabled(k): continue
			var dst:=p.distance_squared_to(ids[k])
			if dst<dist:
				dist=dst
				best=k
	return best

func _indices(a:Vector3,b:Vector3,partial:=false) -> PackedInt64Array:
	var start:=nearby(a)
	var end:=nearby(b)
	if end==-1 or start==-1: return PackedInt64Array()
	return grid.get_id_path(start,end,partial)

func route(a:Vector3,b:Vector3,partial:=false,compact:=true) -> PackedVector3Array:
	var vertices:=_indices(a,b,partial)
	var line:=PackedVector3Array()
	for i in vertices.size():
		var k:=vertices[i]
		var p:=ids[k]
		if compact and i>0 and i<vertices.size()-1:
			var prev:=vertices[i-1]
			var next:=vertices[i+1]
			if not (k in passage_edge or prev in passage_edge or next in passage_edge):
				var incoming:=p-ids[prev]
				var outgoing:=ids[next]-p
				if incoming.normalized().dot(outgoing.normalized())>.992:continue
		line.append(p)
	return line

func distance(a:Vector3,b:Vector3) -> float:
	var line:=route(a,b)
	if line.is_empty():return INF
	var length:=0.
	var last:=a
	for p in line:
		length+=last.distance_to(p)
		last=p
	return length+last.distance_to(b)

func door_along(a:Vector3,b:Vector3) -> String:
	for k in _indices(a,b):
		if k in passage_edge: return passage_edge[k]
	return ""

func nearest_reachable(a: Vector3,b: Vector3) -> Vector3:
	var path:=_indices(a,b,true)
	if path.is_empty():return a
	return ids[path[path.size()-1]]

func lift_top(height:float)->void:
	# Keys inside a cell run 0..SIZE-1. Reconnect just the new north lip.
	map.change(0,0,{"y":height,"height":44.-height})
	for idx in cell_nodes[Vector2i.ZERO]:
		var p:Vector3=ids[idx]
		p.y=height
		grid.set_point_position(idx,p)
		ids[idx]=p
		for peer in grid.get_point_connections(idx):
			if grid_cell.get(peer,Vector2i.ZERO)==Vector2i.DOWN:grid.disconnect_points(idx,peer)
	for i in SIZE:
		var a:int=at.get(Vector2i(i,0),-1)
		var b:int=at.get(Vector2i(i,-1),-1)
		if a>=0 and b>=0 and not grid.are_points_connected(a,b):grid.connect_points(a,b)
	revision+=1
