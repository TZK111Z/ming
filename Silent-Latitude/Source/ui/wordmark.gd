extends RefCounted
## The four word shapes are cut on the same 100-unit grid as the station stencil.
const SIZE:=Vector2(450.,96.)
var paths:Array[PackedVector2Array]=[]
var marks:=PackedVector2Array()
var ox:=0.
var ink:=Color("edf2f1")
var display:CanvasItem

func _init() -> void:
	# 沉
	add([5,1,16,1,29,14,21,22,5,7])
	add([1,28,11,28,24,41,16,49,1,35])
	add([3,93,3,85,17,58,28,58,28,62,12,93])
	add([31,6,97,6,97,28,85,28,85,17,43,17,43,28,31,28])
	add([25,93,25,85,39,72,43,55,43,34,83,34,83,81,89,81,90,66,99,66,99,86,92,93,77,93,70,86,70,45,55,45,55,58,50,78,35,93])
	ox=116.
	# 默
	bar(3,4,54,14)
	bar(3,12,13,43)
	bar(44,12,54,43)
	bar(10,33,47,43)
	bar(23,9,34,63)
	add([14,17,20,17,22,30,16,30])
	add([37,17,43,17,40,30,34.8,30])
	bar(5,48,52,57)
	bar(1,62,55,71)
	add([5,76,14,76,10,93,0,93])
	add([17,76,25,76,26,93,17,93])
	add([29,76,37,76,39,93,30,93])
	add([41,76,49,76,53,93,44,93])
	bar(58,25,99,36)
	add([70,1,82,1,82,40,77,62,65,93,54,93,54,87,65,60,70,39])
	add([75,52,81,40,88,62,100,86,100,93,90,93,79,71])
	add([85,3,92,3,99,18,90,18])
	ox=232.
	_thread()
	# 韦
	bar(39,11,98,22)
	bar(41,31,95,41)
	add([37,50,98,50,98,78,92,84,77,84,77,73,86,73,86,61,37,61])
	bar(60,1,73,95)
	ox=348.
	_thread()
	# 戋
	add([39,23,96,15,96,26,39,34])
	add([38,43,98,35,98,46,38,54])
	add([55,1,67,1,69,34,73,53,79,69,88,80,90,81,92,68,100,68,100,88,94,95,86,95,75,86,65,70,60,51,57,30])
	add([37,94,37,84,56,75,75,62,85,51,98,51,98,54,84,69,62,84,44,94])
	add([73,1,84,1,93,10,80,12])
	var rng:=RandomNumberGenerator.new()
	rng.seed=770406
	for i in 830:marks.append(Vector2(rng.randf_range(0.,SIZE.x),rng.randf_range(2.,SIZE.y)))

func _thread() -> void:
	add([17,1,29,1,29,5,14,31,26,30,21,41,1,43,1,34])
	add([27,20,37,20,37,25,15,57,34,54,34,65,1,70,1,60])
	add([1,81,35,74,35,85,1,93])

func bar(x:float,y:float,tx:float,ty:float) -> void:
	add([x,y,tx,y,tx,ty,x,ty])

func add(raw:Array) -> void:
	var path:=PackedVector2Array()
	for i in range(0,raw.size()-1,2):
		var v:=Vector2(ox+float(raw[i]),float(raw[i+1]))
		path.append(v)
	paths.append(path)

func print_on(surface:CanvasItem,p:Vector2,scale_by:float,c:Color,age:=.0) -> void:
	surface.draw_set_transform(p,0.,Vector2(scale_by,scale_by*.947))
	for path in paths:
		surface.draw_colored_polygon(path,c)
		var pts:=path.duplicate()
		pts.append(path[0])
		surface.draw_polyline(pts,Color(c,c.a*.51),.69,true)
	if age>.001:
		for m in marks:
			var alpha:=.016+.29*fmod(m.x*21.,1.)
			surface.draw_line(m,m+Vector2(1.71*fmod(m.x,1.),-.15),Color(.01,.029,.057,c.a*age*alpha),1.,true)
	surface.draw_set_transform(p,0.,Vector2.ONE)
