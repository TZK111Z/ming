extends Node3D
## World-space passages at surveyed clear water, sampled from the save clock.
const Gull=preload("res://assets/narrows/kittiwake.gd")
const Minke=preload("res://assets/narrows/minke.gd")
const Cod=preload("res://assets/narrows/shoal.gd")
var flocks:Array=[]
var mammal:Minke
var pods:Array=[]
var swarms:Array=[]
var sea
var range_squared:=38000.
var positions:Array=[]
var site:=""
var submerged:=false
var diver

func circle(center:Vector3,amount:int,radius:float,key:int,speed:=9.32)->void:
	var actors:=Gull.new()
	add_child(actors)
	actors.position=center
	actors.speed=speed
	actors.setup(amount,radius,key)
	flocks.append([actors,key*.71])

func _whale()->void:
	mammal=Minke.new()
	add_child(mammal)
	mammal.setup(not submerged,not submerged)
	mammal.visible=false
	if sea:
		mammal.tie_sea(sea.swell,sea.ocean)
		mammal.wind=Vector3(3.79,0.,-.41)

func landing(id:String,water,tier:int)->void:
	site=id
	sea=water
	match id:
		"dock":
			circle(Vector3(-21.,8.64,-8.9),5,13.4,801)
			circle(Vector3(29.75,9.14,37.77),7,17.723,924,-9.51)
			pods=[[Vector3(-19.777,sea.tide,44.95),-1.276,4.83,138.]]
		"derrick":
			circle(Vector3(-98.276,12.61,-13.153),7,17.56,1462)
			circle(Vector3(-102.882,8.302,34.09),5,13.66,1013,-9.84)
			pods=[[Vector3(-128.372,sea.tide,3.791),.079,37.65,96.]]
		"thermal":
			circle(Vector3(-68.,7.216,36.94),8,16.515,542)
			circle(Vector3(-74.64,13.451,-51.05),5,12.234,831,-8.84)
			pods=[[Vector3(-80.117,sea.tide,17.59),-.186,5.17,113.]]
		"nightwatch":
			circle(Vector3(37.651,17.953,72.882),5,16.8,919,-10.3)
	if not pods.is_empty():_whale()
	if tier<=0:range_squared=13000.

func channel(trip,water)->void:
	site=trip.id
	sea=water
	for item in ([[318.,14.,8,16.,21],[1597.,10.16,6,23.,345],[3090.,15.36,7,19.1,136]] if trip.lee else [[139.,11.42,7,18.,816],[989.,8.2,8,16.7,983],[2111.,10.446,9,14.,346],[3024.,15.25,5,23.49,732]]):
		circle(trip.world(trip.route.point(item[0],6.),item[1]),item[2],item[3],item[4],9.37 if int(item[4])%2 else -9.21)
	for k in trip.SIGHTS[site]:
		positions.append(trip.world(trip.route.point(k[0],k[1]),sea.tide))
	_whale()

func sound(trip)->void:
	site=trip.id
	submerged=true
	diver=trip
	if site=="roadstead":_whale()
	var sweeps:Array={
		"roadstead":[[0.,-3.79,14.,32,1],[-7.41,-12.66,92.11,15,-1],[6.11,-16.34,142.12,21,1],[-19.69,-24.08,213.71,18,1]],
		"array":[[-9.678,-7.65,37.71,26,1],[27.831,-11.864,115.482,23,-1],[-1.48,-18.,160.,27,-1],[-21.,-21.,212.,14,1]],
		"belly":[[-3.936,-4.67,12.16,16,-1]],
		"crown":[[1.71,-3.61,15.76,16,1]]
	}.get(site,[])
	var key:int=trip.chart.seed_id%1503
	for loc in sweeps:
		key+=37
		var fish:=Cod.new()
		add_child(fish)
		var center:=Vector3(loc[0],loc[1],loc[2])
		fish.position=center
		fish.setup(loc[3],key)
		swarms.append([fish,center,float(loc[4]),key*.107])

func sky(eye:Vector3,tm:float,trip=null)->void:
	for group in flocks:
		var birds:Gull=group[0]
		birds.visible=eye.distance_squared_to(birds.position)<range_squared
		if birds.visible:birds.pose(tm+group[1])
	if not mammal:return
	mammal.visible=false
	for event in pods:
		var t:=fposmod(tm-event[2]+5.,event[3])-5.
		if t<7. and eye.distance_squared_to(event[0])<range_squared:
			_breath(event[0],event[1],t)
			return
	if trip:
		for i in positions.size():
			if trip.sightings[i]<.0:continue
			var t:float=tm-trip.sightings[i]
			if t< -3. or t>7. or eye.distance_squared_to(positions[i])>=range_squared:continue
			_breath(positions[i],trip.SIGHTS[site][i][2],t)
			return

func _breath(at:Vector3,heading:float,t:float)->void:
	mammal.position=at
	mammal.rotation.y=heading
	mammal.visible=true
	mammal.pose(t)

func _cross(t:float)->Vector3:
	var f:=smoothstep(4.6,11.8,t)
	return Vector3(-14.369+2.986*t,-16.828+1.067*sin(.438*t)+3.564*f,136.368+.605*t-3.119*f)

func dive(eye:Vector3,tm:float)->void:
	for group in swarms:
		var school:Cod=group[0]
		var center:Vector3=group[1]
		school.visible=eye.distance_squared_to(center)<36.*36.
		if school.visible:
			var t:float=tm*.252+group[3]
			var dir:float=group[2]
			var here:=center+Vector3(dir*3.74*sin(t),.48*sin(t*1.421),-1.91*cos(t))
			var turn:=Vector3(dir*3.74*cos(t),.68*cos(t*1.421),1.91*sin(t))
			var escape:=here-eye
			var startle:=1.-smoothstep(.372,5.8,escape.length())
			here+=startle*(escape.normalized()+Vector3.UP*.634)*1.865
			school.transform=Transform3D(Basis.looking_at(turn.normalized()),here)
			school.pose(tm,1.+.73*startle)
	if not mammal:return
	var stamp:float=diver.passes[3]
	var t:=tm-stamp
	mammal.visible=stamp>.0 and t<13.7
	if not mammal.visible:return
	var at:=_cross(t)
	var forward:=(_cross(t+.06)-_cross(t-.06)).normalized()
	mammal.transform=Transform3D(Basis.looking_at(forward),at)
	mammal.swim(t,1.+.16*smoothstep(4.6,8.,t))
