extends Node3D
## Exterior construction. The play area in Sector has a steel substructure, with
## the same shoreline and horizon used by the story cameras.
const Store=preload("store.gd")
const Plan=preload("plan.gd")
const Sector=preload("sector.gd")
const Upland=preload("snowfield.gd")
const Ocean=preload("ocean.gd")
const Launch=preload("launch.gd")
const Mist=preload("mist.gd")
var vessel:Launch
var cruisers:Dictionary={}
var plumes:Array[Mist]=[]
var chart:Plan
var deck:Sector
var lib:Store
var ice:Ocean
var upland:Upland
var rng:=RandomNumberGenerator.new()
var warning:StandardMaterial3D
var pilot:StandardMaterial3D
var white:StandardMaterial3D
var aluminum:StandardMaterial3D
var line_mat:StandardMaterial3D
var hazard:StandardMaterial3D
var pier:StandardMaterial3D
var foundation:StandardMaterial3D
var metal:StandardMaterial3D
var deck_size:Vector2
var beacons:Array=[]
var start:Vector3
var movement:Array=[]
var time:=0.
var high:=true
var pools:Array=[]
var surface:=-4.
var birds:=preload("fauna.gd").new()

func build(sector:Sector,store:Store) -> void:
	add_child(birds)
	deck=sector
	chart=deck.plan
	lib=store
	start=chart.start_pos
	rng.seed=157814+chart.index*6701
	high=deck.detail>=2
	warning=lib.material("mast_light",Color("ff3d14"),.06,.26,4.1)
	pilot=lib.material("guide_light",Color("4cffb9"),.07,.27,2.37)
	white=lib.material("cold_wash",Color("aacad9"),.05,.34,2.16)
	aluminum=lib.material("frost_aluminium",Color("79939f"),.64,.36)
	line_mat=lib.material("marine_rope",Color("171c21"),.045,.64)
	hazard=lib.material("anchor_yellow",Color("e07924"),.26,.48)
	pier=lib.material("pier_steel",Color("323d45"),.61,.56)
	foundation=lib.material("subsurface",Color("222c32"),.35,.625)
	metal=lib.material("purlin",Color("445564"),.42,.51)
	var sz:=chart.bounds.size
	deck_size=Vector2(sz)*4
	surface=chart.encounters.get("sea_level",-4.)
	if chart.climate=="interior":
		for s in chart.setpieces:
			match s.get("type",""):
				"line":_cable(s.a,s.b,s.get("slack",1.35),s.get("radius",.042))
				"mist":_plume(s.p,s.get("wind",Vector3(3.8,3.4,1.2)),s.get("size",.76),s.get("alpha",.13))
				"pool":stage_tank(s)
		lib.flush(self)
		return
	ice=Ocean.new()
	add_child(ice)
	ice.setup(chart,lib,deck.detail,surface)
	if chart.climate=="upland":
		upland=Upland.new()
		add_child(upland)
		upland.stage(chart,lib,ice,deck.detail)
		if chart.encounters.has("quay"):_structure()
	else:
		_structure()
		if chart.id=="dock":_south_pier()
		else:_distance()
	for s in chart.setpieces:
		match s.get("type",""):
			"platform":_platform(s.p,s.get("module",""),s.get("yaw",0.),s.get("far",false))
			"outboard":lib.model(s.model,s.p,s.get("yaw",0.),s.get("size",Vector3.ONE))
			"line":_cable(s.a,s.b,s.get("slack",1.35),s.get("radius",.042))
			"pool":stage_tank(s)
			"rocks":ice.shape(s.get("model","spire_b"),s.p,s.get("yaw",0.),s.get("size",Vector3.ONE),s.get("finish","shelf"))
			"field":ice.flotsam(s.p,s.get("width",12.),s.get("length",16.),s.get("count",28))
			"boat":_hull(s.get("id","launch"),s.p,s.get("yaw",0.),s.get("key","rescue_boat"))
			"mist":_plume(s.p,s.get("wind",Vector3(3.8,3.4,1.2)),s.get("size",.76),s.get("alpha",.13))
			"high":_mount(s.p,s.get("yaw",0.),s.get("light",false))
	birds.landing(chart.id,ice,deck.detail)
	lib.flush(self)
	step(start+Vector3.UP*1.6,0.,false)


func stage_tank(s:Dictionary) -> void:
	var tank:=preload("basin.gd").new()
	add_child(tank)
	tank.setup(s,lib,deck.detail)
	pools.append(tank)

func update_pools(eye:Vector3,t:float,positions:Dictionary,reduced:bool)->void:
	for tank in pools:tank.update(eye,t,positions,reduced)

func _broad(p:Vector3,extent:Vector3,finish:Material,yaw:=0.,shadows:=true) -> void:
	lib.prism(Transform3D(Basis(Vector3.UP,yaw),p),extent,finish,shadows)

func _structure() -> void:
	var braces:={}
	for c in chart.cells:
		var t:Dictionary=chart.cells[c]
		if chart.climate=="upland" and not t.get("wharf",false):continue
		if t.get("pit",false) or t.has("ramp"):continue
		var p:=chart.point(c)
		var border:=false
		for d in Plan.DIRS:
			if not chart.cells.has(c+d):
				border=true
				break
		if not border and not t.open:continue
		_broad(p-Vector3.UP*.44,Vector3(3.998,.645,3.998),pier,0.,false)
		for d in Plan.DIRS:
			if chart.cells.has(c+d):continue
			var v:=Plan.normal(d)
			var edge:=p+v*1.92
			var yaw:=Plan.yaw_facing(d)
			lib.model("beam",edge-Vector3.UP*.451,yaw,Vector3(1.,1.12,.93),false)
			if t.open:
				_broad(edge+v*.206-Vector3.UP*.139,Vector3(3.94,.105,.034),hazard,yaw,false)
				var j:int=posmod(c.x*41+c.y*11+d.x*2,7)
				if j in [0,1,4,5] and t.style!="gantry":
					var what:String=["snow_long","snow_crest","snow_silt"][rng.randi_range(0,2)]
					var ang:=yaw+rng.randf_range(-.29,.29)
					var pack:=Vector3(rng.randf_range(.77,1.32),rng.randf_range(.49,1.14),rng.randf_range(.57,1.18))
					ice.shape(what,edge-v*.13+Vector3.DOWN*.009,ang,pack,"drift")
			if posmod(c.x+c.y,2)!=0:continue
			var middle:=edge-v*.46
			var length_m:=maxf(p.y-surface+3.,6.)
			if not braces.has(middle):
				lib.model("pillar",middle-Vector3.UP*(length_m+.651),yaw,Vector3(1.11,length_m*.25,1.11),false)
				braces[middle]=true
			if t.open and rng.randf()>.45:
				_broad(middle+v*.739-Vector3.UP*1.847,Vector3(.631,2.16,.48),foundation,yaw,false)
				_broad(middle+v*.924-Vector3.UP*1.59,Vector3(.662,.302,.239),hazard,yaw,false)

func _distance() -> void:
	var center:=Plan.flat(chart.bounds.get_center())
	var d:=maxf(deck_size.x,deck_size.y)*.54
	ice.cliff_span(center,d+67.,0.,TAU,clampi(int((d+67.)*.154),10,29),"shelf",.77)
	ice.highlands(center,d+137.,0.,TAU,clampi(int((d+137.)*.082),14,23),1.138)
	for i in 6:
		var a:=TAU*i/6.+rng.randf_range(-.21,.21)
		var p:=center+Vector3(sin(a),0,cos(a))*(d+37.+rng.randf_range(-9.,16.))
		if chart.climate!="icecap":
			var lot:String=["station_bridge","tower_relay","ore_works","yard_crane","tower_relay","station_hab"][i]
			_platform(p,lot,a+PI,true)
		ice.flotsam(center.lerp(p,.91),18.,13.,27)

func _platform(center:Vector3,module:String,yaw:float,far:=false) -> void:
	lib.model("station_deck",center,0.,Vector3.ONE,not far)
	for x in [-4.,4.]:
		for z in [-4.,4.]:
			lib.model("pile_frame_far" if far else "pile_frame",center+Vector3(x,-9.268,z),0.,Vector3.ONE,not far)
			if center.y-surface>8.:
				lib.model("pile_frame_far",center+Vector3(x,-17.244,z),0.,Vector3.ONE,false)
	if module!="":
		var mesh_id:=module+"_far" if far and lib.can_make(module+"_far") else module
		lib.model(mesh_id,center,yaw,Vector3.ONE,not far)
	for k in 4:
		var a:=k*PI/2.
		var n:=Vector3(0,0,1).rotated(Vector3.UP,a)
		if not far:
			for j in [-6.,-2.,2.,6.]:
				lib.model("railing",center+Vector3(j,0,7.911).rotated(Vector3.UP,a),a,Vector3.ONE,false)
		var tip:=center+n*7.837+Vector3.UP*.311
		_broad(tip,Vector3(.5,.071,.34),pilot if k==3 else warning,a,false)
		if not far:
			_broad(tip-Vector3.UP*.156,Vector3(.524,.311,.371),pier,a,false)

func _mount(p:Vector3,yaw:float,light:bool) -> void:
	lib.model("searchlight",p,yaw)
	if light:
		var m:=Basis(Vector3.UP,yaw)
		deck.light.fixture({"p":p+m*Vector3(0,8.249,.638),"tint":"cold","power":38.,"range":32.,"falloff":1.43,
			"cone":31.,"aim":m*Vector3(0,-.423,.906),"softness":1.45,"haze":1.31,"size":.29})

func _plume(base:Vector3,wind:Vector3,size:float,alpha:float) -> Mist:
	var node:=Mist.new()
	add_child(node)
	node.plume(base,wind,size,alpha,Color("acbeca"),clampf(wind.length()*.436,.84,6.91),27 if high else 14)
	plumes.append(node)
	return node

func _hull(id:String,p:Vector3,yaw:float,model:String) -> Launch:
	var hull:=Launch.new()
	add_child(hull)
	hull.outfit(lib,ice,p,yaw,deck.detail,model)
	if model=="rescue_boat" and not vessel:vessel=hull
	cruisers[id]=hull
	return hull

func _moored() -> void:
	_hull("launch",Vector3(.29,surface,25.813),-PI*.5,"rescue_boat")
	vessel.tether(Vector3(-4.694,-.279,22.254),Vector3(-1.688,1.278,5.578),Color("677075"),.034,.243)
	vessel.tether(Vector3(4.616,-.271,22.244),Vector3(-1.954,1.261,-1.607),Color("c7aa74"),.037,.186)
	for x in [-4.693,4.619]:
		var base:=Vector3(x,-.33,22.281)
		_broad(base,Vector3(.73,.286,.243),pier)
		_broad(base+Vector3.BACK*.062,Vector3(.491,.33,.268),hazard)
		_broad(base+Vector3.BACK*.241-Vector3.UP*.029,Vector3(.166,.46,.156),pier)
		if lib.can_make("mooring_bitts"):lib.model("mooring_bitts",Vector3(x,0.,21.449),0.)
	if lib.can_make("tire_fender"):
		for i in [-4.,0.,4.]:
			lib.model("tire_fender",Vector3(i,-.05,22.29))
	if lib.can_make("boarding_ladder"):lib.model("boarding_ladder",Vector3(-2.788,.011,22.41))
	if lib.can_make("lifering_case"):
		lib.model("lifering_case",Vector3(4.621,.293,21.818),PI)
	if lib.can_make("work_rib"):_hull("rib",Vector3(20.9,surface,11.8),-1.21,"work_rib")
	if lib.can_make("rescue_buoy"):
		_hull("buoy",Vector3(-19.,surface,31.7),.194,"rescue_buoy")
		_hull("marker",Vector3(32.,surface,34.1),-.64,"rescue_buoy")

func _south_pier() -> void:
	_moored()
	_plume(Vector3(-4.28,12.753,-15.88),Vector3(8.61,3.1,.62),1.38,.066)
	_plume(Vector3(22.28,13.13,-5.82),Vector3(12.3,5.26,.3),2.089,.074)
	_plume(Vector3(-7.35,12.582,-15.794),Vector3(7.13,2.711,.33),1.117,.079)
	_plume(Vector3(3.19,8.997,-10.166),Vector3(3.13,1.89,.826),.864,.05)
	_plume(Vector3(-1.929,3.716,1.876),Vector3(2.84,-.439,.77),.312,.098)
	# The first sightline deliberately frames the lock between crane and radio tower.
	ice.highlands(Vector3(0,0,-8),173.,.176,TAU,15,1.)
	ice.cliff_span(Vector3(0,0,-8),101.,-.12,TAU,12,"shelf",.536)
	ice.shape("massif_4",Vector3(89.,surface-.532,14.),1.12,Vector3(.91,.782,.79),"moraine")
	ice.shape("massif_5",Vector3(-93.,surface-1.982,-33.),-.87,Vector3(1.02,.77,.77),"moraine")
	ice.shape("shelf_b",Vector3(53.,surface-1.39,42.),1.064,Vector3(.689,.53,.672),"shelf",-.079)
	ice.shape("spire_b",Vector3(60.,surface-2.2,29.),.664,Vector3(.872,.72,.836),"shelf",-.111)
	ice.shape("shelf_a",Vector3(-55.,surface-.683,33.),-.82,Vector3(.884,.369,.571))
	ice.shape("spire_a",Vector3(-63.91,surface-.76,21.383),-.86,Vector3(1.11,.592,1.09),"shelf",.12)
	ice.shape("boulder",Vector3(-27.,surface-1.08,27.6),-.13,Vector3(1.348,1.13,.86),"shelf",-.19)
	ice.shape("shelf_a",Vector3(14.,surface-.49,73.),.32,Vector3(.84,.694,1.16))
	ice.flotsam(Vector3(-20,surface,27),12.,15.,48)
	ice.flotsam(Vector3(9.,surface,46.),25.,9.,46)
	ice.flotsam(Vector3(29.,surface,14.),11.,24.,51)
	ice.flotsam(Vector3(18.,surface,30.),12.,12.,50)
	ice.flotsam(Vector3(-9.,surface,7.),22.,3.,24,true)
	ice.flotsam(Vector3(-11.,surface,34.),17.,9.,33,true)
	ice.flotsam(Vector3(7.,surface,21.),12.,5.,29,true)
	# West wharf and the suspended cargo hook.
	_platform(Vector3(-23.2,.42,-1.8),"",0.)
	lib.model("yard_crane",Vector3(-22.683,.42,1.998),.167)
	lib.model("tower_truss",Vector3(-28.13,.42,-5.747))
	lib.model("tower_relay",Vector3(-28.13,8.42,-5.747),-.41)
	lib.model("foundry/iso_red",Vector3(-18.578,.42,-5.005),.012)
	lib.model("foundry/iso_blue",Vector3(-18.2,.42,-2.33),-.03)
	_mount(Vector3(-29.219,.42,3.953),.816,false)
	# Above the preparation hall.
	lib.model("station_deck",Vector3(5.981,9.413,-20.),0.,Vector3(.998,1.,1.248))
	lib.model("station_deck",Vector3(-6.01,9.413,-20.),0.,Vector3(.50,1.,1.248))
	lib.model("station_bridge",Vector3(5.956,9.415,-20.),0.)
	lib.model("station_hab",Vector3(-17.926,4.178,-20.297),-.038)
	lib.model("tower_relay",Vector3(-6.156,9.423,-25.476),2.45)
	lib.model("tank_industrial",Vector3(-4.281,9.416,-15.879))
	lib.model("tank_industrial",Vector3(-7.426,9.416,-15.867))
	_platform(Vector3(25.644,.39,-6.402),"ore_works",.16)
	lib.model("tower_relay",Vector3(30.267,.39,-.403),.166)
	lib.model("foundry/iso_red",Vector3(22.265,.39,-.343),0.)
	lib.model("foundry/tied_load",Vector3(26.362,.39,-.507),-.345)
	_mount(Vector3(19.289,.39,-1.791),-.539,false)
	_platform(Vector3(42.,3.19,-18.),"yard_crane",3.899,true)
	_platform(Vector3(-53.,3.81,-25.),"station_hab",1.13,true)
	_platform(Vector3(68.,1.372,-55.),"tower_relay",.12,true)
	_platform(Vector3(-42.,-.185,-69.),"ore_works",-.311,true)
	_platform(Vector3(-28.,1.65,62.),"tower_relay",1.45,true)
	# Two pairs of service cables, handrails and colored grip tape.
	_cable(Vector3(-28.,15.176,-5.606),Vector3(-6.079,19.342,-25.146),2.28,.042)
	_cable(Vector3(-27.917,15.59,-5.613),Vector3(-6.118,19.871,-25.174),2.266,.024)
	_cable(Vector3(-4.471,7.84,4.047),Vector3(-26.109,8.272,-3.924),2.16,.047)
	_cable(Vector3(-4.471,8.135,4.047),Vector3(-26.148,8.518,-3.934),2.395,.031)
	_cable(Vector3(6.93,14.051,-16.934),Vector3(30.23,14.381,-.483),2.8,.076)
	_cable(Vector3(7.18,13.87,-16.944),Vector3(30.15,13.874,-.481),3.16,.045)
	_cable(Vector3(30.19,11.295,-.475),Vector3(16.411,7.627,12.44),2.81,.04)
	_cable(Vector3(-4.47,5.261,4.039),Vector3(4.51,5.99,20.),2.038,.03)
	_cable(Vector3(-4.47,5.586,4.039),Vector3(4.51,6.208,20.),1.962,.02)
	# Lock and canopy. Its front should read "07" even in a gust.
	lib.model("beam",Vector3(0.,4.236,2.251),0.,Vector3(1.37,.71,1.561))
	lib.model("beam",Vector3(0.,4.154,-3.392),0.,Vector3(1.09,.614,1.18))
	var plate:=Transform3D(Basis.IDENTITY,Vector3(0,4.913,2.262))
	lib.prism(plate,Vector3(4.277,1.05,.122),pier)
	lib.prism(plate.translated_local(Vector3(-1.608,.0,.077)),Vector3(.963,1.046,.041),hazard)
	lib.prism(plate.translated_local(Vector3(-2.096,-.77,-.14)),Vector3(.087,.62,.151),aluminum)
	lib.prism(plate.translated_local(Vector3(2.096,-.77,-.14)),Vector3(.087,.62,.151),aluminum)
	var digits:=deck._label3d("07",plate.translated_local(Vector3(-1.61,-.012,.116)),.669,Color("eff5f6"),true)
	digits.shaded=true
	deck._label3d("长 明 站",plate.translated_local(Vector3(.48,.114,.081)),.426,Color("dde7e9"))
	deck._label3d("B E A C O N    /    S O U T H",plate.translated_local(Vector3(.48,-.276,.081)),.117,Color("a4c6d3"),true)
	# Thin wind-loaded drifts against the containers. Patchy in the traffic lane.
	for a in [[-8.383,12.,-1.57,1.26],[-8.373,8.18,-1.48,.81],[-5.369,3.511,-1.632,.97],
			[12.86,9.532,.06,1.68],[16.974,10.484,.481,.76],[5.733,5.39,.793,1.01],[5.459,16.789,-1.4,.61],
			[4.034,21.344,.0,.861],[-4.198,19.05,.67,.595],[-4.69,9.949,1.462,.527]]:
		ice.shape("snow_crest",Vector3(a[0],-.019,a[1]),a[2],Vector3(a[3],.684,a[3]*.93),"drift")
	for j in 27:
		var p:=Vector3(rng.randf_range(-5.89,5.83),-.034,rng.randf_range(3.11,21.938))
		if absf(p.x)<1.6 and j%3!=0:continue
		ice.shape("snow_silt",p,rng.randf_range(-PI,PI),Vector3(rng.randf_range(.641,1.742),rng.randf_range(.489,1.08),.474),"drift")

func _cable(a:Vector3,b:Vector3,sag:float,rad:float) -> void:
	var sections:=clampi(int(a.distance_to(b)*1.32),13,49)
	var geometry:=SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	geometry.set_material(line_mat)
	var perpendicular:=(b-a).cross(Vector3.UP).normalized()
	if perpendicular.is_zero_approx():perpendicular=Vector3.FORWARD
	var n:=5 if not high else 7
	for j in sections+1:
		var t:=float(j)/float(sections)
		var p:=a.lerp(b,t)-Vector3.UP*4.*sag*t*(1.-t)
		var tangent:=((b-a)-Vector3.UP*4.*sag*(1.-2.*t)).normalized()
		var side:=tangent.cross(perpendicular)
		for k in n:
			var angle:=k*TAU/float(n)
			var normal:=side*sin(angle)+perpendicular*cos(angle)
			geometry.set_normal(normal)
			geometry.add_vertex(p+normal*rad)
			if j==0:continue
			var m:=(j-1)*n
			var u:=m+k
			var v:=m+posmod(k+1,n)
			for idx in [u,u+n,v,v,u+n,v+n]:geometry.add_index(idx)
	var mesh:=geometry.commit()
	lib.push(mesh,Transform3D.IDENTITY,false)

func step(eye:Vector3,dt:float,reduced:bool) -> void:
	time+=dt
	if ice==null:return
	ice.step(eye,dt,reduced)
	birds.sky(eye,time)
	if upland:upland.step(dt,reduced)
	for item in cruisers.values():item.step(dt,ice.seconds)
