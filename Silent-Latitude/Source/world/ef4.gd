extends RefCounted
## EF-4. A reciprocal planar optical system. Port numbering is clockwise starting
## at east, so reflecting an input k around a blade i*45 deg yields i-k mod 4.
const DECK:=1.495
const SIDES:=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
const DIRS:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const TEXT:=["东","南","西","北"]
const WAYS:=["横","右斜","纵","左斜"]
const COLORS:=["北","上","东","下"]
const NAMES:=["A","B","C","D"]
var points:Array
var links:Array=[]
var n:=0
var goal:=0
var best:Dictionary
var first:=0
var min_corner:=Vector2.INF
var max_corner:=-Vector2.INF
var source_pos:=Vector3.ZERO

static func turn(heading:int,index:int)->int:
	return posmod(index-heading,4)

func make(def:Dictionary)->void:
	points=def.points
	n=def.n
	goal=(1<<(points.size()-n-1))-1
	first=points[0].dir
	source_pos=points[0].p+SIDES[first]*.779
	links.clear()
	# A collinear station nearer the emitter always receives light first.
	for i in points.size():
		var origin:Vector3=points[i].p
		min_corner=min_corner.min(Vector2(origin.x,origin.z))
		max_corner=max_corner.max(Vector2(origin.x,origin.z))
		var cell:=[-1,-1,-1,-1]
		for d in 4:
			var v:Vector3=SIDES[d]
			var shortest:=INF
			for j in points.size():
				if i==j:continue
				var gap:Vector3=points[j].p-origin
				var distance:=v.dot(gap)
				if distance<=.001 or distance>=shortest or gap.slide(v).length_squared()>.0001:continue
				shortest=distance
				cell[d]=j
		links.append(cell)

func trace(blades:Array)->Dictionary:
	var at:=0
	var direction:=first
	var steps:=[]
	var passed:={}
	var result:={"end":-1,"steps":steps,"loop":false}
	# Trace a state (mirror + incident port), not merely a mirror. The same
	# piece of glass may be reached from its other face in the same route.
	while true:
		var code:=at*4+direction
		if passed.has(code):
			result.loop=true
			break
		passed[code]=true
		var next:int=links[at][direction]
		steps.append([at,direction,next])
		if next<=0:break
		if next>n:
			if points[next].dir==posmod(direction+2,4):result.end=next-n-1
			break
		at=next
		direction=turn(direction,int(blades[at-1]))
	return result

func suggest(blades:Array,latched:int)->Dictionary:
	best={"cost":1000,"turns":[],"out":-1,"path":[]}
	_plan(blades,latched,0,first,0,{},[],[],{})
	return best

func _plan(blades:Array,latched:int,at:int,direction:int,cost:int,chosen:Dictionary,turns:Array,path:Array,visited:Dictionary)->void:
	if cost>best.cost:return
	var code:=at*4+direction
	if visited.has(code):return
	var next:int=links[at][direction]
	if next<=0:return
	if next>n:
		if points[next].dir!=posmod(direction+2,4) or latched&(1<<(next-n-1)):return
		if cost<best.cost or (cost==best.cost and path.size()<best.path.size()):
			best={"cost":cost,"turns":turns.duplicate(),"out":next-n-1,"path":path.duplicate()}
		return
	visited[code]=true
	path.append(next)
	if chosen.has(next):
		_plan(blades,latched,next,turn(direction,chosen[next]),cost,chosen,turns,path,visited)
	else:
		for gap in 4:
			if cost+gap>best.cost:break
			var face:=posmod(int(blades[next-1])+gap,4)
			var out:=turn(direction,face)
			if out==posmod(direction+2,4) or links[next][out]<=0:continue
			chosen[next]=face
			if gap:turns.append([next,gap,out])
			_plan(blades,latched,next,out,cost+gap,chosen,turns,path,visited)
			if gap:turns.pop_back()
		chosen.erase(next)
	path.pop_back()
	visited.erase(code)
