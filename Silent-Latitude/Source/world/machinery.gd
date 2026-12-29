extends Node3D
## Moving parts are separate Blender objects. All pivots are expressed in the
## base casting's frame. No moving assembly can change the saved player position.
const Store=preload("store.gd")
const Swarf=preload("swarf.gd")
const Cat=preload("res://assets/equipment/snowcat.gd")
const MACHINES:=["thermal_cage","hf_pedestal","loader_head","radio_frame","anemo_body","turnpike","k26","mill_bed","gen_block","pump_skid","turbine_body","ram_horizontal","abyss_drill","fan_case","wall_evap","winch_base","pool_davit","hoist_frame","index_winder","wall_hvac"]
var depot:Store
var units:Array[Dictionary]=[]
var named:Dictionary={}
var initialized:=false

func part(key:String,parent:Node3D,offset:=Vector3.ZERO) -> Node3D:
	var piece:=depot.dynamic(key,parent)
	piece.position=offset
	return piece

func make(body:String,where:Transform3D,info:Dictionary) -> void:
	if not body in MACHINES:return
	var root:=Node3D.new()
	root.transform=where
	add_child(root)
	var k:Dictionary={"key":body,"root":root,"t":0.,"phase":0.,"rate":0.,"wake":info.get("wake",""),"sleep":info.get("sleep",""),
		"rpm":info.get("rpm",62.),"lower":info.get("lower",0.),"turn":info.get("turn",0.),"drop":info.get("drop",.0),
		"duration":maxf(.12,info.get("duration",4.)),"live":false,"dir":1.,"id":info.get("id","")}
	k.advance=absf(where.origin.x+where.origin.z*1.66)*.047
	if k.id!="":named[k.id]=k
	match body:
		"thermal_cage":
			k.spin=part("foundry/thermal_foil",root,Vector3(0.,3.486,.0))
			k.climate=[]
			for i in [-1.,1.]:
				var lamp:=OmniLight3D.new()
				lamp.omni_range=6.378
				lamp.omni_attenuation=1.284
				lamp.position=Vector3(i*1.38,3.486,2.326)
				lamp.light_volumetric_fog_energy=.68
				lamp.light_specular=1.23
				lamp.distance_fade_enabled=true
				lamp.distance_fade_begin=29.
				lamp.distance_fade_length=12.
				root.add_child(lamp)
				k.climate.append(lamp)
		"hf_pedestal":
			k.spin=part("foundry/hf_spindle",root)
			k.left=part("foundry/hf_pinion",root,Vector3(0.,0.,3.))
			k.right=part("foundry/hf_pinion",root,Vector3(0.,0.,-3.))
			k.dish=part("@parabolic",k.spin,Vector3(.0,8.531,.0))
			k.dish.scale=Vector3.ONE*1.687
			k.dish.rotation.y=deg_to_rad(25.)
		"loader_head":
			k.trolley=part("@heavy_hook",root)
			k.rope=part("winch_rope",k.trolley,Vector3(0,-.666,.14))
			k.hook=part("winch_hook",k.trolley)
		"radio_frame":
			k.spin=part("foundry/radio_log" if info.get("large",false) else "foundry/radio_eyes",root,Vector3(0,18.79,0))
			k.track=info.get("track","")
			k.track_angle=deg_to_rad(float(info.get("goal",.0)))
			k.glide=.0
		"anemo_body":
			k.spin=part("foundry/anemo_cups",root,Vector3(0,4.113,0))
			k.vane=part("foundry/wx_vane",root,Vector3(0,3.591,0))
			k.bearing=-deg_to_rad(float(info.get("bearing",292.5)))-where.basis.get_euler().y
		"turnpike":
			k.boom=part("@portal_boom",root,Vector3(.0,1.31,.56))
		"k26":
			k.cat=Cat.new()
			root.add_child(k.cat)
			k.cat.setup()
			k.handle=.0
			k.door="door_r" if info.get("right",false) else "door_l"
			k.access=info.get("access","")
		"mill_bed":
			k.left=part("foundry/mill_spindle",root,Vector3(-.944,1.624,.0))
			k.right=part("foundry/mill_spindle",root,Vector3(.944,1.624,.0))
			k.right.rotation.y=PI
			k.reduced=false
			k.spark=Swarf.new() if info.get("hot",true) else null
			if k.spark:
				root.add_child(k.spark)
				k.spark.position=Vector3(0.,2.426,.0)
				k.spark.prime(k.advance)
		"gen_block":
			k.spin=part("foundry/gen_fan",root,Vector3(0.,1.571,2.993))
		"pump_skid":
			k.spin=part("pump_wheel",root,Vector3(-.443,1.367,1.041))
		"fan_case":
			k.spin=part("fan_rotor",root)
		"wall_hvac":
			var house:=part("fan_case",root,Vector3(-.754,1.89,.149))
			k.spin=part("fan_rotor",house)
		"wall_evap":
			k.spin=part("evap_rotor",root,Vector3(-.846,2.442,.116))
			k.pair=part("evap_rotor",root,Vector3(.846,2.442,.116))
		"turbine_body":
			k.spin=part("turbine_spool",root,Vector3(0,2.351,-.172))
		"abyss_drill":
			k.spin=part("drill_auger",root,Vector3(0,8.912,3.75))
		"ram_horizontal":
			k.spin=part("ram_rod",root,Vector3(.706,.859,0))
		"pool_davit":
			k.boom=part("davit_arm",root,Vector3(0,.637,0))
			k.shaft=part("davit_drop",k.boom,Vector3(0,3.338,3.45))
			k.left=part("davit_claw",k.shaft,Vector3(-.902,0,0))
			k.left.rotation.y=PI
			k.right=part("davit_claw",k.shaft,Vector3(.902,0,0))
			k.jaw=info.get("jaw",.38)
		"hoist_frame":
			k.spin=part("hoist_sheave",root,Vector3(0,-1.621,0))
			part("hoist_wrap",root,Vector3(0,-1.621,0))
			k.rope=part("winch_rope",root,Vector3(0,-1.621,.78))
			k.chain=part("winch_rope",root,Vector3(0,-1.621,-.78))
			k.hook=part("winch_hook",root)
			k.weight=part("hoist_weight",root)
			if info.get("cage",false):
				k.cradle=part("foundry/load_cage",k.hook)
				k.weight.scale=Vector3(.895,.884,.895)
				k.control=.0
			k.origin=info.get("length",2.4)
			k.total=info.get("total",5.1)
		"winch_base":
			k.boom=part("winch_yoke",root,Vector3(0,1.038,0))
			k.reel=part("winch_reel",k.boom,Vector3(0,2.672,-.93))
			k.spin=part("hoist_sheave",k.boom,Vector3(0,6.935,3.651))
			k.rope=part("winch_rope",k.boom,Vector3(0,6.935,4.431))
			k.hook=part("winch_hook",k.boom)
			k.origin=info.get("length",3.2)
		"index_winder":
			k.left=part("index_drum",root,Vector3(-.906,1.141,0))
			k.right=part("index_drum",root,Vector3(.906,1.141,0))
			k.home=info.get("offset_deg",Vector2(55.,-70.))
			k.offset=k.home
			k.goal=k.offset
			k.preview=false
	units.append(k)
	_place(k,0.,0.)

func show_index(id:String,angles:Vector2,animate:=true) -> void:
	if not named.has(id):return
	var k:Dictionary=named[id]
	if k.key!="index_winder":return
	k.goal=angles
	k.preview=true
	if not animate:
		k.offset=angles
		_place(k,0.,0.)

func reset_index(id:String) -> void:
	if not named.has(id):return
	var k:Dictionary=named[id]
	k.preview=false
	k.goal=k.home

func advance(dt:float,seconds:float,feet:Vector3,flags:Dictionary,low_motion:=false) -> void:
	for k in units:
		var start:bool=k.wake=="" or flags.get(k.wake,false)
		var stop:bool=k.sleep!="" and flags.get(k.sleep,false)
		var enabled:bool=start and not stop
		if not initialized:
			k.t=1. if enabled else 0.
			k.rate=1. if enabled else .0
			k.phase=k.advance
			if k.key=="index_winder" and enabled and k.wake!="":k.offset=Vector2.ZERO
		k.rate=move_toward(k.rate,1. if enabled else 0.,dt*(.72 if enabled else .48))
		k.live=enabled
		k.phase=fposmod(k.phase+dt*k.rate*k.rpm*TAU/60.,TAU)
		k.t=move_toward(k.t,1. if enabled else 0.,dt/k.duration)
		if initialized and feet.distance_squared_to(k.root.position)>5900.:continue
		if k.key=="radio_frame":
			var aim:float=1. if k.track!="" and flags.get(k.track,false) else 0.
			k.glide=move_toward(k.glide,aim,dt*.211) if initialized else aim
		if k.key=="k26" and flags.get(k.access,false):k.handle=1.
		if k.key=="mill_bed":
			k.reduced=low_motion
			_place(k,dt,seconds)
		else:_place(k,dt,0. if low_motion else seconds)
	initialized=true

func preview_index(id:String,dt:float)->void:
	if not id in named:return
	var k:Dictionary=named[id]
	if k.key=="index_winder" and k.preview:_place(k,dt,0.)

func _seek(degrees:float,goal:float,dt:float)->float:
	var gap:=wrapf(goal-degrees,-180.,180.)
	if absf(gap)<.01:return goal
	return wrapf(degrees+clampf(gap,-dt*225.,dt*225.),-180.,180.)

func _place(k:Dictionary,dt:float,seconds:float) -> void:
	var turn:float=smoothstep(.0,1.,k.get("control",k.t))
	var angle:float=k.phase
	match k.key:
		"thermal_cage":
			k.spin.rotation.z=angle
			var watts:=.969+.031*sin(1.73*seconds+float(k.advance))
			k.climate[0].light_color=Color("86bbdf").lerp(Color("ffb261"),turn)
			k.climate[0].light_energy=(1.312+1.981*turn)*watts
			k.climate[1].light_color=Color("5296cf").lerp(Color("ff6928"),turn)
			k.climate[1].light_energy=(.631+3.764*turn)*watts
		"hf_pedestal":
			var slew:float=deg_to_rad(float(k.turn))*turn
			k.spin.rotation.y=slew
			k.left.rotation.y=-slew*4.
			k.right.rotation.y=-slew*4.
		"loader_head":
			var length:=lerpf(3.317,.894,smoothstep(.0,.521,k.t))
			k.rope.scale.y=length
			k.trolley.position.x=-4.66*smoothstep(.526,1.,k.t)
			k.hook.position=Vector3(0,-.666-length,.14)
			k.hook.rotation.y=.041*sin(seconds*2.194)
		"radio_frame":
			var searching:float=deg_to_rad(k.turn)*turn+(.179*sin(.679*seconds+k.advance)+.034*sin(seconds*1.485))*turn
			k.spin.rotation.y=lerp_angle(searching,k.track_angle,smoothstep(.0,1.,k.glide))
		"anemo_body":
			# All wind instruments point to the same upwind bearing regardless of dial orientation.
			var t:float=seconds+k.advance*.19
			k.spin.rotation.y=angle+(.405*sin(t*1.89)+.379*sin(t*.781))*k.rate
			k.vane.rotation.y=PI/2.+k.bearing+.083*sin(t*1.078)+.034*sin(t*3.02)
		"turnpike":
			k.boom.rotation.z=turn*1.338
		"k26":
			var state:={"engine":k.live,"cabin":false,"lights":k.live,"frost":.313,"real_lights":true,"lamp_gain":.807,"fuel":.92}
			state[k.door]=k.handle
			k.cat.drive(dt,0.,0.,state)
		"mill_bed":
			k.left.rotation.z=-angle
			k.right.rotation.z=-angle-.3581
			if k.spark:k.spark.update_rings(dt,seconds,k.get("rate",.0),k.live,k.reduced)
		"gen_block","pump_skid","fan_case","wall_hvac":
			k.spin.rotation.z=angle
		"wall_evap":
			k.spin.rotation.z=angle
			k.pair.rotation.z=-angle
		"ram_horizontal":
			k.spin.position.x=.706+.49*(1.-cos(angle))
		"abyss_drill":
			k.spin.rotation.y=angle
			k.spin.position.y=8.912+.084*(1.-turn)
		"turbine_body":
			k.spin.rotation.x=angle
		"pool_davit":
			k.boom.rotation.y=deg_to_rad(k.turn)*smoothstep(0.,.6,k.t)
			k.shaft.position.y=3.338-float(k.lower)-k.drop*smoothstep(.58,.92,k.t)
			var swing:float=k.jaw*(1.-smoothstep(.89,1.,k.t))
			k.left.rotation=Vector3(0,PI,swing)
			k.right.rotation.z=swing
		"hoist_frame":
			var length:float=clampf(k.origin+k.drop*turn,.32,k.total-.32)
			var back:float=k.total-length
			k.spin.rotation.x=(length-k.origin)/.78
			k.rope.scale.y=length
			k.chain.scale.y=back
			k.hook.position=Vector3(0,-1.621-length,.78)
			k.weight.position=Vector3(0,-1.621-back,-.78)
			k.hook.rotation.y=(.0235 if k.has("control") else .074)*sin(seconds*1.17)
		"winch_base":
			var length:float=maxf(.42,k.origin+k.drop*smoothstep(.44,1.,k.t))
			k.boom.rotation.y=deg_to_rad(k.turn)*smoothstep(0.,.47,k.t)
			k.reel.rotation.x=(length-k.origin)/1.661
			k.spin.rotation.x=(length-k.origin)/.78
			k.rope.scale.y=length
			k.hook.position=Vector3(0,6.935-length,4.431)
			k.hook.rotation.y=.036*sin(seconds*1.32)
		"index_winder":
			if k.live and k.wake!="" and not k.preview:k.goal=Vector2.ZERO
			k.offset=Vector2(_seek(k.offset.x,k.goal.x,dt),_seek(k.offset.y,k.goal.y,dt))
			k.left.rotation.z=deg_to_rad(k.offset.x)
			k.right.rotation.z=deg_to_rad(k.offset.y)
