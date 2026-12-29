extends Node3D
## Mesh staging, simplified solids, moving components and material markers.
## Coupling prop placement to navigation keeps direct and indirect routes consistent.
const Machinery=preload("machinery.gd")
const Plan=preload("plan.gd")
const Store=preload("store.gd")
const PARTS:={
	"breathing_sphere":["foundry/breathing_sphere",Vector3(5.698,2.802,3.143)],
	"drying_tower":["foundry/drying_tower",Vector3(3.682,8.614,2.022)],
	"twin_bed":["foundry/twin_bed",Vector3(5.829,8.669,3.54)],
	"thermal_cage":["foundry/thermal_cage",Vector3(6.384,6.714,4.173)],
	"hf_pedestal":["foundry/hf_pedestal",Vector3(5.472,8.528,5.472)],
	"loader_head":["",Vector3(1.81,1.34,2.84)],
	"gantry_03":["@cantilever",Vector3(.0,.0,.0)],
	"radio_frame":["foundry/radio_frame",Vector3(3.287,17.12,3.287)],
	"wx_counter":["foundry/wx_counter",Vector3(3.046,1.129,.99)],
	"wx_sonde":["foundry/wx_sonde",Vector3(1.842,1.824,1.328)],
	"anemo_body":["foundry/anemo_body",Vector3(.984,3.372,.884)],
	"stevenson":["foundry/stevenson",Vector3(1.238,2.279,1.064)],
	"snow_gauge":["foundry/snow_gauge",Vector3(.197,3.013,.084)],
	"turnpike":["@portal_drive",Vector3(1.142,2.123,1.063)],
	"relay_post":["@relay_post",Vector3(1.23,5.31,1.22)],
	"radome":["@radome",Vector3(5.861,7.033,5.861)],
	"parabolic":["@parabolic",Vector3(4.042,3.951,4.042)],
	"power_line":["@power_line",Vector3(.518,10.521,.531)],
	"shutter":["foundry/bay_shutter",Vector3(9.63,6.73,.784)],
	"cable_bin":["foundry/cable_bin",Vector3(2.877,1.229,1.711)],
	"pass_tray":["foundry/pass_tray",Vector3(.953,1.071,4.)],
	"sled":["@evac_sled",Vector3(2.271,1.57,5.951)],
	"wagon":["@pit_wagon",Vector3(7.155,2.632,2.12)],
	"cat_sign":["@garage_sign",Vector3(7.713,1.475,.231)],
	"road_signal":["@way_signal",Vector3(.568,2.918,.645)],
	"k26":["",Vector3(2.294,2.476,4.848)],
	"mill_bed":["foundry/mill_bed",Vector3(5.46,4.537,4.728)],
	"gen_block":["foundry/gen_block",Vector3(2.757,3.082,6.625)],
	"gen_stack":["foundry/gen_stack",Vector3(2.093,4.,.51)],
	"gen_bus":["foundry/gen_bus",Vector3(1.53,2.344,.628)],
	"station_pedestal":["foundry/station_pedestal",Vector3(1.463,2.68,1.11)],
	"weather_rack":["foundry/weather_rack",Vector3(4.,4.25,.71)],
	"hot_air":["foundry/hot_air",Vector3(1.258,1.914,1.721)],
	"iced_air":["foundry/iced_air",Vector3(1.258,1.914,1.721)],
	"storm_guard":["foundry/storm_guard",Vector3(4.,2.725,2.026)],
	"surge_post":["foundry/surge_post",Vector3(.484,2.002,.479)],
	"artery_ice":["foundry/artery_ice",Vector3(.946,4.,2.54)],
	"artery_riser":["foundry/artery_riser",Vector3(1.106,4.,1.106)],
	"artery_chilled":["foundry/artery_chilled",Vector3(1.106,4.,1.106)],
	"comms_rack":["comms_rack",Vector3(.84,2.282,1.059)],
	"battery_bank":["battery_bank",Vector3(7.938,5.077,3.879)],
	"brine_pump":["brine_pump",Vector3(4.496,4.522,4.444)],
	"pipe_rack":["pipe_rack",Vector3(1.595,.463,4.)],
	"pipe_burst":["pipe_burst",Vector3(3.417,2.689,3.8)],
	"bottom_pipe":["bottom_pipe",Vector3(2.788,2.131,8.)],
	"bottom_pipe_short":["bottom_pipe_short",Vector3(2.788,2.131,4.)],
	"bottom_elbow":["bottom_elbow",Vector3(3.13,2.095,3.13)],
	"bottom_cable":["bottom_cable",Vector3(1.638,.49,8.)],
	"cable_vault":["cable_vault",Vector3(4.912,4.68,4.)],
	"artery":["foundry/artery",Vector3(.946,1.091,4.)],
	"artery_cold":["foundry/artery_cold",Vector3(.946,1.091,4.)],
	"artery_foot":["foundry/artery_foot",Vector3(.946,4.,2.54)],
	"acoustic_post":["foundry/acoustic_post",Vector3(.796,1.871,.688)],
	"trunk":["foundry/trunk",Vector3(1.43,.95,4.)],
	"evidence_camera":["foundry/evidence_camera",Vector3(.616,2.23,.718)],
	"emergency_shower":["foundry/emergency_shower",Vector3(1.125,2.4,.71)],
	"rinse_table":["foundry/rinse_table",Vector3(2.412,.759,1.112)],
	"hose_hub":["foundry/hose_hub",Vector3(1.183,1.462,.718)],
	"mooring_bitts":["mooring_bitts",Vector3(1.107,.636,.601)],
	"pool_davit":["pool_davit",Vector3(1.628,6.686,1.061)],
	"turbine_body":["turbine_body",Vector3(10.28,5.88,4.228)],
	"pump_skid":["pump_skid",Vector3(3.698,3.008,3.521)],
	"index_winder":["index_winder",Vector3(3.934,2.29,1.964)],
	"tank_industrial":["tank_industrial",Vector3(2.38,3.42,2.49)],
	"ram_horizontal":["ram_horizontal",Vector3(2.876,1.47,1.404)],
	"winch_base":["winch_base",Vector3(10.338,1.034,10.338)],
	"abyss_drill":["abyss_drill",Vector3(13.98,18.303,12.176)],
	"reception":["foundry/reception",Vector3(3.046,1.129,.99)],
	"blood_row":["foundry/blood_row",Vector3(.843,.148,.18)],
	"treatment_lamp":["foundry/treatment_lamp",Vector3(.706,1.276,.663)],
	"oxygen_manifold":["foundry/oxygen_manifold",Vector3(2.56,2.248,.78)],
	"sample_fridge":["foundry/sample_fridge",Vector3(1.536,2.0,.91)],
	"plotter":["foundry/plotter",Vector3(4.313,1.056,2.51)],
	"operations_wall":["foundry/operations_wall",Vector3(3.74,2.36,.247)],
	"terminal_row":["foundry/terminal_row",Vector3(2.31,1.15,.74)],
	"records_shelf":["foundry/records_shelf",Vector3(2.31,2.1,.61)],
	"transit":["foundry/transit",Vector3(1.178,.882,.896)],"cooler":["foundry/cooler",Vector3(1.049,.776,.78)],
	"trauma":["foundry/trauma",Vector3(.924,.661,.673)],"pallet":["foundry/pallet",Vector3(1.257,.154,1.088)],
	"parcel":["foundry/parcel",Vector3(.616,.382,.432)],"freight":["foundry/tied_load",Vector3(1.251,1.316,1.075)],
	"iso_blue":["foundry/iso_blue",Vector3(6.061,2.561,2.389)],"iso_red":["foundry/iso_red",Vector3(6.061,2.561,2.389)],
	"barrel":["foundry/barrel",Vector3(.526,.927,.526)],"pressure":["foundry/pressure",Vector3(.524,.938,.524)],
	"desk":["foundry/field_desk",Vector3(2.163,.807,.953)],"console":["foundry/console",Vector3(1.699,1.026,.85)],
	"chart":["foundry/chart",Vector3(.52,.028,.401)],"seat":["foundry/seat",Vector3(.493,.87,.548)],
	"recorder":["foundry/recorder",Vector3(.184,.06,.281)],
	"wall_console":["foundry/wall_console",Vector3(.858,1.19,.21)],"valve":["foundry/valve_seat",Vector3(.34,2.25,.226)],
	"bed":["equipment/prop_berth",Vector3(2.127,.97,.922)],
	"bunk":["equipment/prop_bunk",Vector3(2.126,2.079,.958)],
	"locker":["equipment/prop_locker",Vector3(.97,2.,.675)],
	"wardrobe":["equipment/prop_wardrobe",Vector3(.902,2.,.944)],
	"writing":["equipment/prop_desk",Vector3(1.25,.764,.648)],
	"frame":["equipment/prop_frame",Vector3(.193,.148,.089)],
	"logbook":["equipment/prop_journal",Vector3(.392,.038,.259)],
	"pillar":["pillar",Vector3(.6,4.,.6)],"railing":["railing",Vector3(4.,1.2,.11)],
	"beam":["beam",Vector3(4.,.52,.44)],"half_rail":["railing_2",Vector3(2.,1.16,.136)],
	"lamp":["bulkhead_lamp",Vector3(.3,.7,.12)],"amber":["bulkhead_amber",Vector3(.3,.7,.12)],
	"flood":["searchlight",Vector3(.86,9.,.86)],"relay":["tower_relay",Vector3(4.6,5.3,4.7)],
	"crate":["foundry/transit",Vector3(1.178,.882,.896)]
}
var mechanics:Machinery
var footprints:Array=[]
var charges:Dictionary={}
var columns:Dictionary={}
var movable:Dictionary={}
var occluded:Dictionary={}
var screens:Array=[]
var rotating:Array=[]
var deck
var lib:Store
var plan:Plan
var installed:=0
var visual:=false
var signal_lights:Array=[]
var stale:=0.
var clock:=0.
var matter:Array=[]
var broken:={}

func assemble(sector) -> void:
	deck=sector
	plan=deck.plan
	lib=deck.library
	visual=deck.visual
	if visual:
		mechanics=Machinery.new()
		mechanics.depot=lib
		add_child(mechanics)
		for part in deck.motors:mechanics.make(part[0],part[1],{"rpm":177.})
	for spec in plan.props: stage(spec)
	if visual and deck.detail>=1:
		_accents()
	if visual:lib.flush(deck.room_mesh)

func solid(p:Vector3,span:Vector3,yaw:float,node=null,skip:=false) -> void:
	var body=deck.steel if node==null else node
	if span.x<=0.001 or span.y<=.001 or span.z<=.001:return
	lib.shape(body,p,span,Basis(Vector3.UP,yaw))
	if not skip:
		footprints.append({"p":p,"size":span,"yaw":yaw})

func stage(spec:Dictionary) -> void:
	var kind:String=spec.kind
	var where:Vector3=spec.p
	var yaw:float=spec.yaw
	var scale_factor:float=spec.scale
	var basis3:=Basis(Vector3.UP,yaw)
	var def:Array=PARTS.get(kind,[kind,Vector3.ONE])
	var path:String=def[0]
	var size:Vector3=spec.get("span",def[1])*scale_factor
	var tf:=Transform3D(basis3.scaled_local(spec.get("stretch",Vector3.ONE)*scale_factor),where)
	var solid_prop:bool=spec.collision and not kind in ["chart","pallet","logbook","frame","recorder","blood_row","evidence_camera","lamp","amber"]
	var id:String=spec.id
	var dyn:bool=spec.get("mobile",false)
	var exploding:=kind=="pressure"
	var obstacle:StaticBody3D=null
	if exploding:
		if id=="":id="drum_%d"%charges.size()
		obstacle=StaticBody3D.new()
		obstacle.name=id
		obstacle.collision_mask=0
		obstacle.collision_layer=1
		obstacle.set_meta("reactive",id)
		add_child(obstacle)
		charges[id]={"body":obstacle,"hp":16.,"p":where+Vector3.UP*size.y*.52,"spent":false}
	if solid_prop and kind=="gantry_03":
		for x in [-11.6,14.4]:
			for z in [-3.14,3.14]:
				solid(tf*Vector3(x,.367,z),Vector3(1.574,.733,1.662)*scale_factor,yaw)
				solid(tf*Vector3(x,1.754,z*.848),Vector3(.786,2.408,.953)*scale_factor,yaw)
			solid(tf*Vector3(x,4.834,.0),Vector3(.779,4.121,4.989)*scale_factor,yaw)
		solid(tf*Vector3(1.211,8.922,0.),Vector3(28.337,2.353,2.271)*scale_factor,yaw)
	elif solid_prop:
		var shift:Vector3=spec.get("offset",Vector3.ZERO)
		solid(where+basis3*shift+Vector3.UP*(size.y*.5),size,yaw,obstacle)
		match kind:
			"breathing_sphere":
				solid(tf*Vector3(.0,1.404,.0),Vector3(3.161,2.803,5.612)*scale_factor,yaw)
				for angle in [PI*.25,-PI*.25]:
					solid(tf*Vector3(.0,1.471,.0),Vector3(5.516,2.939,2.913)*scale_factor,yaw+angle)
				solid(tf*Vector3(3.874,4.547,.0),Vector3(.439,8.692,.963)*scale_factor,yaw)
				# Raised sections throw a readable shadow without removing space below them.
				for k in 4:
					solid(tf*Vector3(.0,5.699,.0),Vector3(7.172,3.761,3.156)*scale_factor,yaw+PI*.25*k,null,true)
					solid(tf*Vector3(.0,5.724,.0),Vector3(5.739,5.783,2.731)*scale_factor,yaw+PI*.25*k,null,true)
				solid(tf*Vector3(.0,8.879,.0),Vector3(3.43,1.116,3.43)*scale_factor,yaw,null,true)
			"drying_tower":
				for k in [1,2,3]:
					solid(tf*Vector3(.0,4.36,.0),Vector3(3.58,8.741,1.811)*scale_factor,yaw+PI*.25*k)
				solid(tf*Vector3(.0,9.588,.0),Vector3(1.038,1.677,1.038)*scale_factor,yaw,null,true)
			"hf_pedestal":
				solid(tf*Vector3(0.,1.702,0.),Vector3(7.452,3.404,1.427)*scale_factor,yaw)
				solid(tf*Vector3(0.,1.702,0.),Vector3(1.427,3.404,7.452)*scale_factor,yaw)
				solid(tf*Vector3(0.,.246,0.),Vector3(7.213,.492,2.969)*scale_factor,yaw+PI*.25)
				solid(tf*Vector3(0.,.246,0.),Vector3(7.213,.492,2.969)*scale_factor,yaw-PI*.25)
			"wx_sonde":
				solid(tf*Vector3(0.,3.864,0.),Vector3(2.418,2.149,2.418)*scale_factor,yaw)
				solid(tf*Vector3(0.,3.846,0.),Vector3(1.789,2.745,1.789)*scale_factor,yaw+PI*.25)
			"desk":
				solid(tf*Vector3(-.30,1.26,-.22),Vector3(.91,.581,.117)*scale_factor,yaw)
			"seat":pass
			"console":
				solid(tf*Vector3(0.,1.389,-.286),Vector3(1.67,.733,.224)*scale_factor,yaw)
	if spec.has("sled_box"):
		var carriage:=StaticBody3D.new()
		add_child(carriage)
		carriage.transform=tf
		carriage.collision_layer=1
		carriage.collision_mask=0
		var hull:Vector3=spec.sled_box
		lib.shape(carriage,Vector3(0.,hull.y*.5,0.),hull)
		movable[id]=carriage
		if visual:
			lib.dynamic(path,carriage)
			installed+=1
		return
	if not visual:return
	if kind in ["sl_foundation","sl_fixture"]:return
	if kind in ["k26","loader_head"]:
		mechanics.make(kind,tf,spec)
		installed+=1
		return
	if not lib.can_make(path):
		plan.fault("Model unavailable: "+path)
		return
	if exploding:
		var model:=lib.dynamic(path,obstacle)
		model.transform=tf
	elif dyn:
		var model:=lib.dynamic(path,self)
		model.transform=tf
		movable[id]=model
	else:
		lib.transformed(path,tf,spec.get("shadows",true))
	installed+=1
	if kind in Machinery.MACHINES:
		mechanics.make(kind,tf,spec)
	if kind=="valve":
		var wheel:=lib.dynamic("foundry/valve_wheel",self)
		wheel.transform=tf.translated_local(Vector3(0,1.216,.353))
		rotating.append([wheel,tf.basis,0.0])
	if kind in ["desk","console"] and spec.get("powered",true):
		var centre:=Vector3(-.301,1.272,-.202) if kind=="desk" else Vector3(-.18,1.419,-.128)
		var width:=.811 if kind=="desk" else 1.058
		_monitor(tf.translated_local(centre),width,spec.get("label",""),spec.get("channel",0))
	if kind in ["plotter","operations_wall"] and spec.get("powered",true):
		_map_display(tf,spec)
	if kind in ["amber","lamp"]:
		deck.light.fixture({"p":tf*Vector3(0,0,.23),"tint":"amber" if kind=="amber" else "cold","power":.81,"range":4.1,"shadow":false})
	if kind=="flood":
		deck.light.fixture({"p":tf*Vector3(0,8.249,.638),"tint":"cold","power":46.,"range":32.,"falloff":1.54,
			"cone":29.,"aim":tf.basis*Vector3(0,-.423,.906),"softness":1.61,"haze":1.45,"size":.22})

func _map_display(t:Transform3D,spec:Dictionary) -> void:
	var level:bool=spec.kind=="plotter"
	var anchor:=t.translated_local(Vector3(0.,1.055,0.) if level else Vector3(0.,1.17,.218))
	if level:anchor.basis=anchor.basis*Basis(Vector3.RIGHT,-PI*.5)
	var plane:=QuadMesh.new()
	plane.size=Vector2(3.685,1.917) if level else Vector2(3.204,1.91)
	var m:=ShaderMaterial.new()
	m.shader=preload("sounding.gdshader")
	var channel:int=posmod(int(spec.get("channel",0)),4)
	m.set_shader_parameter("region",channel*1.166)
	m.set_shader_parameter("cold",[Color("62bde7"),Color("71d6b8"),Color("d59b55"),Color("4aa9cf")][channel])
	m.set_shader_parameter("mark",[Color("f7ae53"),Color("e6b955"),Color("64f3f1"),Color("e46b50")][channel])
	m.set_shader_parameter("panel_aspect",plane.size.aspect())
	plane.material=m
	lib.push(plane,anchor,false)
	var head:String=spec.get("label","水深图")
	var units:String=["WGS 84   /   NS–18","CH 16   /   STBY","AUX   03   /   LOCAL","B 06    /    LOST"][channel]
	for line in [[head,-.811,.855,.090,false],[units,.82,.856,.071,true],["77°08′ N    15°21′ E",-0.87,-.852,.069,true],["BEACON     /     0%d     •     1 : 2500"%(channel+1),.76,-.852,.067,true]]:
		var a:Label3D=deck._label3d(line[0],anchor.translated_local(Vector3(line[1],line[2],.005)),line[3],pale(),line[4])
		a.shaded=false
		screens.append(a)

func _monitor(t:Transform3D,w:float,label:String,channel:int) -> void:
	var plane:=QuadMesh.new()
	var h:=.58*w if w<.88 else .478*w
	plane.size=Vector2(w,h)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("phosphor.gdshader")
	var c:=Color("e5b57b") if channel==1 else (Color("44d9c5") if channel==2 else Color("68bcdf"))
	mat.set_shader_parameter("tone",c)
	mat.set_shader_parameter("offset",fmod(t.origin.length()*.259,17.))
	mat.set_shader_parameter("view",float(channel))
	plane.material=mat
	lib.push(plane,t,false)
	if label!="":
		var sign:Label3D=deck._label3d(label,t.translated_local(Vector3(0.,.303*h,.002)),.075*h,pale(),false)
		sign.shaded=false
		screens.append(sign)

func pale()->Color:return Color("d9edf0")

func _accents() -> void:
	for tag in plan.tags:
		var info:Dictionary=plan.sections[tag]
		if not info.get("furnish",true) or info.open:continue
		var tall:bool=info.height>=7.25
		if tall:
			for c in plan.tags[tag]:
				if posmod(c.y-info.origin.y,2)>0:continue
				var p:Vector3=plan.point(c)+Vector3.UP*(info.height-.749)
				lib.model("beam",p,0.,Vector3(1.,1.,.86))
				for sign_x in [-1,1]:
					var d:=Vector2i(sign_x,0)
					if plan.seam(c,d)=="wall":
						var t:=Transform3D(Basis(Vector3.UP,Plan.yaw_facing(-d)),p+Plan.normal(d)*1.69)
						lib.prism(t.translated_local(Vector3(0,-.28,-.015)),Vector3(.58,.79,.406),deck.base_mat)
						lib.prism(t.translated_local(Vector3(0,-.62,.039)),Vector3(.61,.115,.534),deck.rail_mat)
		var cells:Array=plan.tags[tag]
		for c in cells:
			if ((c.x*11+c.y*7+5)%4)!=0:continue
			var p:=plan.point(c)
			for d in Plan.DIRS:
				if plan.seam(c,d)!="wall":continue
				var base:=p+Plan.normal(d)*1.668+Vector3.UP*(2.872 if not tall else 3.345)
				var color:bool=info.tint in ["red","sodium","warm"] or tall
				lib.model("bulkhead_amber" if color else "bulkhead_lamp",base,Plan.yaw_facing(-d))
				if info.brightness>.35:
					deck.light.fixture({"p":base-Plan.normal(d)*.3,"tint":"amber" if color else "cold","power":.37,"range":3.1,"shadow":false})
				break

func knock(id:String,damage:float) -> bool:
	if not id in charges:return false
	var data:Dictionary=charges[id]
	if data.spent:return false
	data.hp-=damage
	if data.hp>0:return false
	hide_object(id)
	return true

func hide_object(id:String) -> void:
	if id in charges:
		var data:Dictionary=charges[id]
		data.spent=true
		data.body.visible=false
		data.body.collision_layer=0
		broken[id]=true

func restore(d:Dictionary) -> void:
	for key in d:hide_object(key)
