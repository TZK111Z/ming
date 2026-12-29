extends Node3D
## Controls have a deck-space anchor and an actual panel surface. The same focus
## test is used by prompt selection, use actions and accessibility guidance.
const Story=preload("res://assets/equipment/story.gd")
const Plan=preload("plan.gd")
const Store=preload("store.gd")
const Hands=preload("res://assets/equipment/hands.gd")
const COLD:=Color("6ce4da")
const AMBER:=Color("ffa75a")
const DULL:=Color("718a91")
const LOCKED:=Color("f1603d")
const READY:=Color("e4f6e9")
const KINDS:={
	"lever":["",.965,.012,.124],
	"reel":["foundry/line_reel",1.296,.781,.161],
	"guide":["foundry/line_guide",.968,.24,.136],
	"board":["",1.391,.012,.177],
	"drums":["",1.243,.961,.247],
	"synchronizer":["foundry/gen_board",1.311,.585,.197],
	"card":["foundry/evidence_camera",1.518,.377,.112],
	"trainer":["equipment/prop_trainer",.218,.0,.138],
	"fridge":["foundry/sample_fridge",1.378,.673,.118],
	"tags":["equipment/prop_roster",1.424,.112,.084],
	"panel":["foundry/breaker",1.603,.244,.125],
	"circuit":["foundry/breaker",1.603,.244,.125],
	"switch":["foundry/breaker",1.603,.244,.125],
	"valve":["foundry/valve_seat",1.216,.392,.157],
	"elevator":["foundry/lift",1.614,.244,.094],
	"exit":["foundry/lift",1.614,.244,.094],
	"key":["foundry/key_holder",1.42,.184,.121],
	"log":["foundry/recorder",.076,.036,.048],
	"case":["foundry/cooler",.805,.0,.126],
	"med":["equipment/prop_h7",.142,.0,.079],
	"ammo":["equipment/prop_ammo",.123,.0,.083],
	"lure":["equipment/prop_lure",.093,.0,.058],
	"record":["foundry/chart",.059,.0,.114],
	"tool":["foundry/transit",.901,.0,.104],
	"station":["foundry/console",1.37,.495,.128],
	"archive":["foundry/wall_console",1.546,.258,.15],
	"locker":["equipment/prop_locker",1.285,.356,.138],
	"rescue":["foundry/trauma",.693,.0,.104],
	"part":["foundry/parcel",.422,.0,.079],
	"target":["foundry/breaker",1.603,.244,.125]
}
var spec:Dictionary
var id:=""
var kind:=""
var category:=""
var label:=""
var range_m:=0.
var origin:=Vector3.ZERO
var use_point:=Vector3.ZERO
var normal:=Vector3.ZERO
var light:OmniLight3D
var spin_seconds:=.0
var story:Story
var detail:Node3D
var sign:Label3D
var readout:Label3D
var title:Label3D
var ticker:Label3D
var stripe:StandardMaterial3D
var shade:StandardMaterial3D
var plinth:Node3D
var slide:Node3D
var glow:MeshInstance3D
var shine:ShaderMaterial
var idle_pos:=Vector3.ZERO
var channel:=0
var moving:Node3D
var prize:Node3D
var dials:Array[Node3D]=[]
var engaged:=.0
var active:=false
var complete:=false
var enabled:=true
var selected:=false
var visual:=false
var visible_from:=0.
var turns:=0.
var turn_to:=0.
var startup:=0.
var rest:=0.
var radius:=.104
var use_time:=.58
var reach_pose:="use"
var take_at:=.44
const STROKE:=deg_to_rad(100.)
var counter:=0.
var lit:=0.
var disappear:=false
var removed:=false
var mount:Area3D
var luminous:Material
var _aspect:=1.
var _font:SystemFont
var _latin:SystemFont
var _dummy:=false
var sound_x:=0.

func assemble(data:Dictionary,level,dressing) -> void:
	spec=data
	id=spec.id
	kind=spec.kind
	label=spec.label
	range_m=float(spec.reach)
	category="unit" if kind in ["lever","reel","guide","drums","board","synchronizer","card","tags","fridge","key","panel","archive","circuit","switch","elevator","target","valve","exit"] else "item"
	if kind in ["case","tool","station","locker","rescue"]:category="furniture"
	normal=Plan.normal(spec.face)
	if spec.has("angle"):normal=Basis(Vector3.UP,deg_to_rad(float(spec.angle))).z
	origin=spec.p
	transform=Transform3D(Basis(Vector3.UP,float(data.yaw)),origin)
	visual=level.visual
	var def:Array=KINDS.get(kind,KINDS.archive)
	var profile:String=def[0]
	var h:float=def[1]
	var depth:float=def[2]
	radius=def[3]
	use_point=transform*Vector3(0,h,depth)
	if spec.has("focus"):use_point=transform*spec.focus
	use_time=.47 if category=="item" else .65
	match kind:
		"synchronizer","panel","circuit","switch","elevator","exit","station","archive","fridge":
			reach_pose="terminal"
			use_time=1.10
			take_at=.56
		"key":
			reach_pose="badge"
			use_time=.95
			take_at=.46
		"log","tags","trainer","card":
			reach_pose="inspect"
			use_time=1.30
			take_at=.50
		"valve":
			reach_pose="valve"
			use_time=1.50
			take_at=.80
	use_time=maxf(.19,float(spec.get("duration",use_time)))
	if spec.has("pose"):reach_pose=spec.pose
	take_at=clampf(float(spec.get("take_at",take_at)),.06,.966)
	disappear=category=="item" or kind=="key"
	if kind=="trainer":disappear=false
	var unit_box:=Vector3.ZERO
	match kind:
		"reel":unit_box=Vector3(1.944,1.615,1.644)
		"guide":unit_box=Vector3(.499,1.661,.452)
		"station":unit_box=Vector3(1.687,1.03,.877)
		"locker":unit_box=Vector3(.966,2.0,.676)
		"case":unit_box=Vector3(1.015,.75,.764)
		"rescue":unit_box=Vector3(.89,.63,.64)
		"tool":unit_box=Vector3(1.12,.854,.862)
	if spec.get("spool",false):unit_box=Vector3(2.1,2.05,.9)
	if unit_box!=Vector3.ZERO and not spec.get("noclip",false):
		dressing.solid(origin+Vector3.UP*unit_box.y*.5,unit_box,data.yaw)
		if kind=="station":dressing.solid(transform*Vector3(0,1.387,-.283),Vector3(1.65,.73,.21),data.yaw)
	if kind=="synchronizer":
		dressing.solid(transform*Vector3(0.,1.172,.241),Vector3(1.482,2.344,.643),data.yaw)
	if kind=="fridge":
		dressing.solid(transform*Vector3(0,.998,.298),Vector3(1.538,1.996,.68),data.yaw)
		dressing.solid(transform*Vector3(-.211,1.041,.747),Vector3(.925,1.079,.216),data.yaw)
		use_point=transform*Vector3(.467,1.383,.661)
	if kind=="mirror":
		category="multiside"
		disappear=false
		radius=.334
		range_m=2.83
	if kind in ["target","mirror"]:
		mount=Area3D.new()
		mount.collision_mask=0
		mount.collision_layer=8
		mount.set_meta("reactive",id)
		add_child(mount)
		level.library.shape(mount,spec.get("hit_center",Vector3(0,1.46,.158)),spec.get("hit_size",Vector3(.61,.844,.21)))
		if spec.get("fixture",false):return
	if kind=="tags" and spec.get("fixture",false):
		radius=.111
		return
	if not visual:return
	_font=level.font
	_latin=level.digits
	var lib:Store=level.library
	var model:String=spec.get("model","")
	if kind=="tags":model="roster"
	if kind=="log":model="tapedeck"
	if kind in ["drums","board","lever"]:
		detail=Node3D.new()
		add_child(detail)
	elif model in ["roster","tapedeck","signout"]:
		story=Story.new()
		add_child(story)
		story.setup(model)
		detail=story
		if kind=="tags":
			story.position=Vector3(0.,1.264,.039)
		elif model=="signout":story.notes(true,true)
		else:
			story.tape(1.,0.,0.)
			disappear=false
	else:
		detail=lib.dynamic(profile,self)
	if kind in ["med","ammo","lure"]:Hands.finish_prop(detail)
	if kind=="reel":
		moving=lib.dynamic("equipment/prop_service_drum",self)
		moving.position=Vector3(0,1.122,0)
		station_marker(Vector3(-.654,1.296,.776),.202)
	elif kind=="guide":
		station_marker(Vector3(.0,.981,.238),.21)
	elif kind=="valve":
		moving=lib.dynamic("foundry/valve_wheel",self)
		moving.position=Vector3(0,1.216,.353)
		station_marker(Vector3(0,1.49,.27),.114)
	elif kind=="tool":
		var lance:=int(spec.get("gun",1))==2
		var scene:PackedScene=load("res://assets/equipment/lance.glb" if lance else "res://assets/equipment/breach.glb")
		prize=scene.instantiate() as Node3D
		detail.add_child(prize)
		Hands.finish_prop(prize)
		prize.basis=Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,PI*.5)
		prize.position=Vector3(.288,.961,.021) if lance else Vector3(.196,.989,.031)
		station_marker(Vector3(.0,.687,.484),.128)
	elif kind=="lever":
		station_marker(Vector3(.37,1.228,-.043),.088)
	elif kind=="board":
		if not spec.get("spool",false):station_marker(Vector3(0.,1.378,.021),.116)
	elif kind=="drums":
		station_marker(Vector3(0.,2.127,.445),.171)
	elif kind=="synchronizer":
		for j in range(3):
			var hand:=lib.dynamic("foundry/gen_hand",self)
			hand.position=Vector3(float(j-1)*.411,1.832,.589)
			dials.append(hand)
		moving=lib.dynamic("foundry/gen_lever",self)
		moving.position=Vector3(0.,.976,.611)
		station_marker(Vector3(0.,1.359,.571),.65)
		title=_tag(spec.get("plate","MAIN  /  BUS"),Vector3(.131,1.302,.572),.049,READY,true)
		sign=_tag("待操作",Vector3(-.211,1.302,.572),.041,COLD)
		update_sync(.0,.0,true)
	elif kind=="card":
		moving=lib.dynamic("foundry/cartridge",self)
		moving.position=Vector3(0.,1.518,.253)
		idle_pos=moving.position
		station_marker(Vector3(0.,1.336,.176),.114)
	elif kind=="trainer":
		station_marker(Vector3(-.527,.263,-.005),.075,true)
	elif kind=="tags":
		station_marker(Vector3(0.,1.64,.108),.342)
	elif kind=="fridge":
		_display(Vector3(.47,1.383,.657),Vector2(.306,.167),0)
		station_marker(Vector3(-.22,.51,.598),.306)
	elif kind=="key":
		moving=lib.dynamic("foundry/badge",self)
		moving.position=Vector3(.013,1.42,.198)
		moving.rotation.z=-.108
		idle_pos=moving.position
		station_marker(Vector3(0,1.578,.127),.123)
	elif kind in ["elevator","exit"]:
		_display(Vector3(0,h,depth),Vector2(.176,.179),2)
	elif kind in ["panel","circuit","switch","target"]:
		_display(Vector3(0,h,depth),Vector2(.451,.245),0)
	elif kind=="archive":
		_display(Vector3(0,h,depth),Vector2(.609,.423),1)
	elif kind=="station":
		_display(Vector3(-.18,1.419,-.127),Vector2(1.053,.509),3)
	elif kind=="locker":
		station_marker(Vector3(0.,1.287,.369),.19)
	else:
		moving=detail
		idle_pos=detail.position
		var tag:=Vector3(0,h,depth)
		if category=="furniture":tag=Vector3(0,h*.76,unit_box.z*.5+.023)
		station_marker(tag,.126 if category=="furniture" else .063,category!="furniture")
	light=OmniLight3D.new()
	light.omni_range=1.62 if category!="item" else .82
	light.omni_attenuation=1.5
	light.light_specular=.66
	light.light_volumetric_fog_energy=.38
	light.shadow_enabled=false
	light.position=transform.affine_inverse()*use_point+Vector3.UP*.079+Vector3.BACK*.148
	light.distance_fade_enabled=true
	light.distance_fade_begin=10.
	light.distance_fade_length=5.
	add_child(light)
	recolor()

func _tag(words:String,at:Vector3,size:float,tint:Color,latin:=false,alignment:=HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var text:=Label3D.new()
	text.text=words
	text.font=_latin if latin else _font
	text.font_size=64
	text.horizontal_alignment=alignment
	text.pixel_size=size/64.
	text.outline_size=0
	text.shaded=false
	text.modulate=tint
	text.double_sided=false
	text.no_depth_test=false
	text.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	text.visibility_range_end=16.0
	text.visibility_range_end_margin=3.
	text.position=at
	add_child(text)
	return text

func station_marker(at:Vector3,w:float,flat:=false) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,.012,.012)
	glow=MeshInstance3D.new()
	glow.mesh=mesh
	stripe=StandardMaterial3D.new()
	stripe.emission_enabled=true
	stripe.emission_energy_multiplier=1.15
	mesh.material=stripe
	glow.position=at
	if flat:glow.rotation=Vector3(PI*.5,0,0)
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)

func _display(at:Vector3,size:Vector2,style:int) -> void:
	var panel:=MeshInstance3D.new()
	var screen:=QuadMesh.new()
	panel.mesh=screen
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.size=size
	shine=ShaderMaterial.new()
	shine.shader=preload("lcd.gdshader")
	shine.set_shader_parameter("seed",float(posmod(id.hash(),90)))
	shine.set_shader_parameter("mode",float(style))
	screen.material=shine
	panel.position=at
	add_child(panel)
	channel=style
	var m:=size.y
	var x:=size.x
	if style==2:
		title=_tag("↑",at+Vector3(0,.01,.0008),.069,READY)
		sign=_tag("LIFT",at+Vector3(0,-.052,.0008),.016,COLD,true)
		readout=_tag("M   /   07",at+Vector3(0,.069,.0009),.012,DULL,true)
	else:
		var msg:String=spec.get("plate",label)
		var code:String=spec.get("code",_identifier())
		var sign_size:=minf(m*.212,x*.86/maxf(4.,float(msg.length())))
		title=_tag(msg,at+Vector3(-x*.419,m*.063,.001),sign_size,READY,false,HORIZONTAL_ALIGNMENT_LEFT)
		sign=_tag("锁定",at+Vector3(-x*.417,-m*.206,.001),m*.103,COLD,false,HORIZONTAL_ALIGNMENT_LEFT)
		readout=_tag(code,at+Vector3(-x*.411,m*.35,.0012),m*.085,DULL,true,HORIZONTAL_ALIGNMENT_LEFT)
		ticker=_tag("77° 08.6′ N",at+Vector3(x*.419,m*.35,.0012),m*.070,DULL,true,HORIZONTAL_ALIGNMENT_RIGHT)
		if style==1:station_marker(Vector3(0,1.131,.215),.189)

func _identifier() -> String:
	match kind:
		"panel","circuit":return "GRID  //  E-24"
		"station":return "MAINTENANCE"
		"fridge":return "M / 06"
		"archive":return "ARCHIVE  /  READ"
		"switch":return "BUS  /  LOCAL"
		"target":return "TRIP  /  EMERGENCY"
		_:return "MRS"

func recolor() -> void:
	if not visual:return
	var tint:=COLD if active else DULL
	if complete: tint=DULL
	elif not enabled: tint=LOCKED
	elif selected: tint=AMBER
	if light:
		light.light_color=tint
		light.light_energy=.18 if active else .043
	if shine:
		shine.set_shader_parameter("tone",tint)
		shine.set_shader_parameter("level",.94 if active else .63)
	if stripe:
		stripe.albedo_color=tint
		stripe.emission=tint
	if sign:
		sign.modulate=tint
		if channel==2:
			title.text="↑" if enabled else "×"
			title.modulate=tint
			sign.text="LIFT" if enabled else "HOLD"
		else:
			sign.text="完成" if complete else ("可用" if enabled else "离线")
			if kind=="target" and not complete:sign.text="过载保护"
			if enabled and active and not complete:sign.text=spec.get("state_text","待操作")
			title.modulate=READY if enabled else Color("80919a")
	if readout:readout.modulate=tint.lerp(READY,.23)

func set_status(goal:bool,allowed:bool,done:bool) -> void:
	var was:=active
	var had:=enabled
	var old:=complete
	active=goal and not done
	complete=done
	enabled=allowed
	if mount:mount.collision_layer=0 if done else 8
	if not visual:return
	if was==active and had==enabled and old==complete:return
	if complete:
		if kind=="valve":turn_to=STROKE
		if kind=="tool" and prize:prize.visible=false
		if kind in ["key","card"] and moving:moving.visible=false
		elif disappear:visible=false
		if glow and disappear:glow.visible=false
	recolor()

func focus(state:bool) -> void:
	if selected==state:return
	selected=state
	recolor()

func update_sync(dt:float,elapsed:float,place_now:=false) -> void:
	if dials.is_empty() or not moving:return
	var k:=1. if complete else 0.
	var drift:float=-1. if int(spec.data.get("level",0))>2 else 1.
	var ease0:=1. if place_now else 1.-exp(-dt*6.1)
	engaged=lerpf(engaged,k,ease0)
	moving.rotation.x=lerpf(.666,-.666,smoothstep(.12,.89,engaged))
	dials[0].rotation.z=drift*(1.-engaged)*(1.36+.069*sin(elapsed*.923))
	dials[1].rotation.z=-drift*(1.-engaged)*(.647+.037*cos(elapsed*1.19))
	dials[2].rotation.z=lerp_angle(dials[2].rotation.z,0. if complete else drift*elapsed*1.432,ease0)

func advance(dt:float,elapsed:float,view_origin:Vector3) -> void:
	if not visual or not visible:return
	if view_origin.distance_squared_to(use_point)>256. and kind!="valve":return
	if kind=="synchronizer":update_sync(dt,elapsed,dt<=.0)
	if story and kind=="log" and complete:
		spin_seconds+=dt
		var stop:float=spec.get("tape_time",38.)
		story.tape(1.,smoothstep(0.,.18,spin_seconds)*(1.-smoothstep(stop-.2,stop,spin_seconds)),minf(spin_seconds,stop))
	var pulse:=.5+.5*sin(elapsed*3.23+id.length())
	if kind=="valve" and moving and not is_equal_approx(turns,turn_to):
		turns=turn_to
		moving.rotation.z=-turns
	if light:
		light.visible=not complete
		light.light_energy=(.13+.16*pulse if active else .045)+(.16 if selected else .0)
	if stripe:stripe.emission_energy_multiplier=1.5+pulse if active else .9

func score(eyes:Vector3,dir:Vector3) -> float:
	if not visible and visual or removed:return -1.
	var delta:=use_point-eyes
	var d2:=delta.length_squared()
	if d2>range_m*range_m:return -1.
	var distance:=sqrt(d2)
	var dot:=dir.dot(delta/maxf(.001,distance))
	if dot<.61 and distance>.77:return -1.
	if category=="unit" and normal.dot(eyes-origin)<-.055:return -1.
	var allowance:=.25 if category=="item" else .235
	allowance+=minf(.38,(radius+.18)/maxf(.26,distance))
	if dot<cos(allowance) and distance>.49:return -1.
	if kind=="tags" and id.begins_with("ring_"):
		if not active:return -1.
		var screen_distance:=delta.cross(dir).length()
		if screen_distance>.353 and distance>.49:return -1.
		return 3.6-screen_distance-.017*distance
	return dot*2.6-.194*distance+(.225 if active else 0.)

func progress_normalized(value:float) -> void:
	if kind=="card" and moving and visual:
		moving.position=idle_pos+Vector3(0.,.041*value,.145*value)
		moving.rotation.z=-.078*value
	if story and kind=="tags":
		story.set_tag(2,.41*sin(clampf(value,0.,1.)*PI),false)
	if kind=="valve" and visual:
		turn_to=clampf(value,0.,1.)*STROKE
		if moving:
			turns=turn_to
			moving.rotation.z=-turns
	if shine:shine.set_shader_parameter("progress",clampf(value,0.,1.))
