extends RefCounted
## Isolated station apparatus logic. Every screen can be operated with the same
## set of actions: select, turn left/right, undo and commit. All values, including
## generated circuits, are deterministic across save / load.
const NAMES:={"bearing":"无线电测向","index":"卷筒校准","sync":"发电机并网","feed":"电路重接","echo":"回波校准","pressure":"阀组配平","identity":"交接核对","hydro":"管网疏通"}
const DIRS:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const GOALS:={
	"bearing":"左右选择测站，上下转动天线。信号越强，亮起的格子越多。让三站都达到满格，找出呼救源的位置。",
	"index":"让两条银线同时指向上方的楔块。同步使两只卷筒同向转动，差动使它们反向转动。",
	"sync":"先把转速调到 1500 转，再把电压调到 440 伏。最后用微调将相位针移到正上方，确认合闸。",
	"feed":"旋转接线片，点亮所有接头，让电流从左侧入口流向右侧出口。",
	"hydro":"闭合每一处岔口。所有接口连通后，加热液才能循环。",
	"echo":"调节下方三个旋钮，让实线与录下的虚线回声重合。",
	"pressure":"调整各组阀门，使所有液位落在白色标线。每个阀还会改变相邻管路。",
	"identity":"按面板上的排班信息核对编号，然后确认。"
}
var label:=""
var id:=""
var kind:=""
var title:=""
var directions:=""
var note:=""
var config:Dictionary
var random:=RandomNumberGenerator.new()
var width:=0
var height:=0
var moves:=0
var clock:=0.
var chosen:=0
var solution:=PackedInt32Array()
var cells:=PackedInt32Array()
var initial:=PackedInt32Array()
var override_text:=""
var active:=PackedInt32Array()
var links:=PackedInt32Array()
var frozen:=PackedByteArray()
var history:Array=[]
var inlet:=0
var outlet:=0
var connected:=0
var maximum:=0
var solved:=false
var accepted:=false
var error:=""
var elapsed:=0.
var valves:Array=[]
var readings:=PackedInt32Array()
var target_values:=PackedInt32Array()
var last_choice:=-1
var serial:=0
var bad_entry:=0.
var hint_after:=0.
var level:=0
var cues:Dictionary={}

func build(data:Dictionary) -> void:
	config=data.get("settings",{})
	label=data.get("title","")
	id=data.get("id","")
	kind=data.get("game","feed")
	title=NAMES.get(kind,"维护终端")
	directions=config.get("task",GOALS.get(kind,""))
	note=config.get("note","")
	level=clampi(int(config.get("level",0)),0,5)
	random.seed=int(config.get("seed",posmod(id.hash(),2147483646)))
	elapsed=.0
	moves=0
	history.clear()
	chosen=0
	bad_entry=0.
	hint_after=0.
	solved=false
	accepted=false
	match kind:
		"feed","hydro":_grid()
		"sync":_sync()
		"index":_index_drums()
		"bearing":_direction_finding()
		"pressure":_levels()
		"echo":_echo()
		"identity": _code()
		_:push_error("Unsupported puzzle "+kind)
	initial=cells.duplicate()
	validate()

static func rotate_mask(mask:int,n:int=1) -> int:
	var r:=posmod(n,4)
	return ((mask<<r)|(mask>>(4-r)))&15

func _neighbour(index:int,dir:int) -> int:
	var point:Vector2i=Vector2i(index%width,index/width)+DIRS[dir]
	if point.x<0 or point.x>=width or point.y<0 or point.y>=height:return -1
	return point.x+point.y*width

func _grid() -> void:
	width=int(config.get("w",[3,3,4,4,5,5][level]))
	height=int(config.get("h",[2,3,3,4,4,5][level]))
	var n:=width*height
	solution.resize(n)
	solution.fill(0)
	frozen.resize(n)
	frozen.fill(0)
	inlet=random.randi_range(0,height-1)*width
	outlet=(random.randi_range(0,height-1)+1)*width-1
	var visited:={inlet:true}
	var queue:=[inlet]
	var floor_at:=0
	while queue.size()>0:
		var current:int=queue.back()
		var options:=[]
		for d in 4:
			var idx:=_neighbour(current,d)
			if idx>=0 and not visited.has(idx):options.append(d)
		if options.is_empty():
			queue.pop_back()
			continue
		var dir:int=options[random.randi_range(0,options.size()-1)]
		var node:=_neighbour(current,dir)
		solution[current]|=1<<dir
		solution[node]|=1<<((dir+2)%4)
		visited[node]=true
		queue.append(node)
		if kind=="hydro" and queue.size()>4 and random.randf()<.19:queue.pop_back()
		floor_at+=1
		if floor_at>n*2:break
	if kind=="hydro" and visited.size()<n:
		for i in n:
			if visited.has(i):continue
			for d in 4:
				var neighbour:=_neighbour(i,d)
				if neighbour>=0 and visited.has(neighbour):
					visited[i]=true
					solution[i]|=1<<d
					solution[neighbour]|=1<<((d+2)%4)
					break
	if visited.size()<n:
		var cache:=kind
		kind="feed"
		_grid()
		kind=cache
		return
	solution[inlet]|=8
	solution[outlet]|=2
	cells=solution.duplicate()
	for i in n:
		var unset:=level==0 and (i==inlet or i==outlet)
		if unset or solution[i]==15 or (level>1 and random.randf()<.079):
			frozen[i]=1
			continue
		var rotation:=random.randi_range(0,3)
		cells[i]=rotate_mask(cells[i],rotation)
	var needed:=mini(3+level,int(n*.61))
	for i in n:
		if cells[i]!=solution[i]:needed-=1
	for i in n:
		if needed<=0:break
		if frozen[i] or cells[i]!=solution[i]:continue
		cells[i]=rotate_mask(cells[i],1)
		needed-=1
	if needed>0:
		for i in n:
			if solution[i]==15 or cells[i]!=solution[i]:continue
			frozen[i]=0
			cells[i]=rotate_mask(cells[i],1)
			needed-=1
			if needed<=0:break
	chosen=inlet
	for i in n:
		if not frozen[i]:
			chosen=i
			break
	maximum=n

func _levels() -> void:
	width=clampi(3+int(level/2),3,5)
	height=1
	solution.resize(width)
	cells.resize(width)
	valves=[]
	target_values.resize(width)
	readings.resize(width)
	for i in width:
		var row:=PackedInt32Array()
		row.resize(width)
		row[i]=3
		row[(i+1)%width]=-1 if kind=="pressure" else 1
		if level>=2:row[posmod(i-1,width)]=1
		valves.append(row)
		solution[i]=random.randi_range(1,6)
		cells[i]=clampi(solution[i]+random.randi_range(1,4)*(1 if i%2 else -1),0,7)
	target_values=read_levels(solution)
	maximum=width

func read_levels(ratios:PackedInt32Array) -> PackedInt32Array:
	var values:=PackedInt32Array()
	values.resize(width)
	for i in width:
		values[i]=10
		for j in width:
			values[i]+=int(valves[j][i])*ratios[j]
	return values

func _echo() -> void:
	width=3
	height=1
	cells=PackedInt32Array([1,2,0])
	solution=PackedInt32Array([random.randi_range(2,10),random.randi_range(3,8),random.randi_range(1,11)])
	maximum=3

# The trim drive takes over phase at synchronous speed. The exciter output
# varies with governor speed until the regulator reaches the rated speed.

# Both shafts have 24 stops. The common drive moves the marks together,
# the trim pinion moves them apart. Both 0/0 and 12/12 are valid alignments.
static func drum_start(data:Dictionary)->PackedInt32Array:
	var rank:=clampi(int(data.get("level",1)),0,5)
	var row:Array=[[3,-4],[1,-5],[-3,6],[-5,-2],[5,-6],[8,-3]][rank]
	return PackedInt32Array([int(data.get("drive",row[0])),int(data.get("trim",row[1]))])

static func drum_errors(state:PackedInt32Array)->PackedInt32Array:
	return PackedInt32Array([posmod(state[0]+state[1]+12,24)-12,posmod(state[0]-state[1]+12,24)-12])

static func drum_angles(data:Dictionary)->Vector2:
	var first:=drum_errors(drum_start(data))
	return Vector2(-15.*first[0],-15.*first[1])

func _index_drums()->void:
	width=2
	height=1
	maximum=2
	cells=drum_start(config)
	solution=PackedInt32Array([0,0])
	if drum_errors(cells)==solution:cells[0]=posmod(cells[0]+1,24)

func _drum_turn()->Vector2i:
	var d0:=posmod(cells[0]+12,24)-12
	var d1:=posmod(cells[1]+12,24)-12
	if absi(d0)+absi(d1)>12:
		d0=posmod(cells[0],24)-12
		d1=posmod(cells[1],24)-12
	if d1!=0:return Vector2i(1,-signi(d1))
	return Vector2i(0,-signi(d0))

func _direction_finding() -> void:
	width=3
	height=1
	maximum=3
	var origin:=random.randi_range(0,23)
	for i in 3:
		var target:=posmod(origin+i*8+random.randi_range(-1,1),24)
		var error_angle:=random.randi_range(2+level,5+level)*(1 if i==1 else -1)
		cells.append(posmod(target+error_angle,24))
		solution.append(target)
	# The three receiver sites are fixed on the chart. Their beams cross at the source.
	var source:=Vector2(random.randf_range(-.232,.232),random.randf_range(-.184,.184))
	var sites:=PackedVector2Array()
	for i in 3:
		var v:=Vector2.UP.rotated(TAU*solution[i]/24.)
		sites.append(source-v*random.randf_range(.42,.609))
	cues={"source":source,"sites":sites}

func receiver_db(i:int) -> int:
	var e:=absi(posmod(cells[i]-solution[i]+12,24)-12)
	return -31-2*i-roundi(45.*sqrt(float(e)/12.))

func _sync() -> void:
	width=3
	height=1
	maximum=3
	clock=.0
	cells=PackedInt32Array([random.randi_range(0,2),random.randi_range(8,10),0])
	solution=PackedInt32Array([random.randi_range(4,8),random.randi_range(3,7),random.randi_range(2,10)])
	if level>=3:
		cells[0]=random.randi_range(9,11)
		cells[1]=random.randi_range(0,2)
		cells[2]=11
	target_values=PackedInt32Array([1500,440,0])

func panel_values(values:PackedInt32Array) -> PackedInt32Array:
	var slip:int=values[0]-solution[0]
	var phase:int=posmod(values[2]-solution[2]+6,12)-6
	return PackedInt32Array([1500+slip*3,440+(values[1]-solution[1])*4+slip*2,30*phase])

func _code() -> void:
	var digits:=str(config.get("code","0314"))
	width=digits.length()
	height=1
	solution.resize(width)
	cells.resize(width)
	for i in width:
		cells[i]=0
		solution[i]=int(digits[i])
	maximum=width

func validate() -> bool:
	connected=0
	if kind in ["feed","hydro"]:
		active.resize(cells.size())
		active.fill(0)
		links.resize(cells.size())
		links.fill(0)
		var queue:Array[int]=[]
		if cells[inlet]&8:
			active[inlet]=1
			links[inlet]|=8
			queue.append(inlet)
		var edges:=0
		while not queue.is_empty():
			var now:int=queue.pop_back()
			connected+=1
			for d in 4:
				if not cells[now]&(1<<d):continue
				var adj:=_neighbour(now,d)
				if adj<0:continue
				var back:=(d+2)%4
				if cells[adj]&(1<<back):
					links[now]|=1<<d
					edges+=1
					if active[adj]==0:
						active[adj]=1
						queue.append(adj)
		if active[outlet] and cells[outlet]&2:links[outlet]|=2
		solved=connected==cells.size() and (links[outlet]&2)!=0
		if solved and kind=="hydro":
			for i in cells.size():
				if links[i]!=cells[i]:solved=false
	elif kind=="index":
		readings=drum_errors(cells)
		for v in readings:connected+=int(v==0)
		solved=connected==2
	elif kind=="sync":
		readings=panel_values(cells)
		for i in width:
			if i==2 and readings[0]!=target_values[0]:continue
			connected+=int(readings[i]==target_values[i])
		solved=connected==width
	elif kind=="pressure":
		readings=read_levels(cells)
		for i in width:connected+=int(target_values[i]==readings[i])
		solved=connected==width
	else:
		for i in width:connected+=int(cells[i]==solution[i])
		solved=connected==width
	return solved

func move_cursor(dx:int,dy:int) -> void:
	if not width or not height:return
	var x:=posmod(chosen%width+dx,width)
	var y:=posmod(chosen/width+dy,height)
	chosen=x+y*width

func turn(index:int,n:int=1) -> bool:
	if accepted or index<0 or index>=cells.size():return false
	chosen=index
	if frozen.size()>index and frozen[index]:return false
	var before:=cells[index]
	var value:=before
	match kind:
		"feed","hydro":value=rotate_mask(before,n)
		"index":value=posmod(before+n+12,24)-12
		"sync":value=posmod(before+n,12) if index==2 else clampi(before+n,0,11)
		"pressure":value=clampi(before+n,0,7)
		"echo":value=posmod(before+n,12)
		"bearing":value=posmod(before+n,24)
		"identity":value=posmod(before+n,10)
	if value==before:return false
	history.append([index,before])
	if history.size()>300:history.pop_front()
	cells[index]=value
	moves+=1
	last_choice=index
	serial+=1
	bad_entry=0.
	validate()
	return true

func undo() -> void:
	if history.is_empty() or accepted:return
	var entry:Array=history.pop_back()
	chosen=entry[0]
	cells[chosen]=entry[1]
	moves=maxi(0,moves-1)
	serial+=1
	validate()

func reset() -> void:
	cells=initial.duplicate()
	moves=0
	history=[]
	bad_entry=0.
	accepted=false
	last_choice=-1
	serial+=1
	validate()

func submit()->bool:
	if validate():
		accepted=true
		return true
	bad_entry=.91
	return false

func step(dt:float) -> void:
	if kind=="sync":
		var drift:=cells[0]-solution[0]
		if not drift:clock=lerp_angle(clock,.0,1.-exp(-dt*16.))
		else:clock=wrapf(clock+TAU*dt*.1*drift,-PI,PI)
	elapsed+=dt
	bad_entry=maxf(0.,bad_entry-dt)
	hint_after=maxf(0.,hint_after-dt)

func hint() -> Vector2i:
	if solved:return Vector2i(-1,0)
	if kind=="index":return _drum_turn()
	for i in cells.size():
		if solution[i]==cells[i]:continue
		if kind in ["feed","hydro"]:
			if rotate_mask(cells[i],-1)==solution[i]:return Vector2i(i,-1)
			return Vector2i(i,1)
		if kind in ["echo","identity","bearing"]:
			var size:=24 if kind=="bearing" else (12 if kind=="echo" else 10)
			return Vector2i(i,1 if posmod(solution[i]-cells[i],size)<=size/2 else -1)
		if kind=="sync" and i==2:return Vector2i(i,1 if posmod(solution[i]-cells[i],12)<=6 else -1)
		if kind in ["pressure","sync"]:return Vector2i(i,signi(solution[i]-cells[i]))
	return Vector2i(-1,0)

func serialize() -> Dictionary:
	return {"id":id,"solution":Array(cells),"moves":moves,"seconds":elapsed,"valid":accepted}
