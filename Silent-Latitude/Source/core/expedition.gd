extends Node3D
## An independent, serializable expedition. No UI or platform dependencies here.
## The application, playtest driver and accessibility settings share this interface.
const Plan=preload("res://world/plan.gd")
const Sector=preload("res://world/sector.gd")
const Store=preload("res://world/store.gd")
const Nav=preload("res://world/navigation.gd")
const Harbor=preload("res://world/harbor.gd")
const Dangers=preload("res://world/risk.gd")
const Dressing=preload("res://world/dressing.gd")
const Console=preload("res://world/instrument.gd")
const Controls=preload("controls.gd")
const Gear=preload("loadout.gd")
const Diver=preload("diver.gd")
const Arena=preload("combat.gd")
const Presentation=preload("res://fx/presentation.gd")
const Wire=preload("res://world/cable_run.gd")
const Tape=preload("res://world/archive_drive.gd")
const Climb=preload("res://world/climb.gd")
const Quay=preload("res://world/quay.gd")
const Watch=preload("res://world/beacon_watch.gd")
const Lock=preload("res://world/interlock.gd")
const Turnout=preload("res://world/turnout.gd")
const Press=preload("res://world/f17.gd")
var optics:Lock
var hammer:Press
var turnout:Turnout
var watch:Watch
var recorder:Tape
var lift:Climb
var derrick:Quay
var lead:Wire
var fx:Presentation

var data:Plan
var station:Sector
var depot:Store
var dressing:Dressing
var dangers:Dangers
var harbor:Harbor
var network:Nav
var gear:Gear
var player:Diver
var arena:Arena
var visual:=false
var settings:Dictionary
var devices:Dictionary={}
var events:Array=[]
var waiting:Array=[]
var flags:Dictionary={}
var used:Dictionary={}
var seen:Dictionary={}
var visits:Dictionary={}
var tasks:Dictionary={}
var act:=0
var current:Dictionary={}
var stage:=""
var prompt:Dictionary={}
var objective:={}
var section:Dictionary={}
var marker:=Vector3.ZERO
var bearings:=Vector3.ZERO
var interact_id:=""
var unlock_pending:=false
var active_puzzle:={}
var active_text:={}
var active_choice:={}
var sector_seconds:=0.
var dead_at:=-1.
var finished:=false
var fading:=false
var is_dead:=false
var route_delay:=0.
var marked_for:=0.
var suit_cool:=0.
var fight_clock:=0.
var danger:=0.
var danger_label:=""
var grace:=0.
var low_suit:=false
var update_id:=0
var checks:={}
var program:={}
var doing:=false
var last_use:=0.
var guidance:=PackedVector3Array()
var field_notes:Array=[]
var autosave:=false
var chapter_entry:=true
var random:=RandomNumberGenerator.new()

func setup(plan:Plan,kit:Gear,library:Store,with_picture:=true,options:={},saved:={}) -> void:
	data=plan
	depot=library
	random.seed=plan.index*53+41
	settings=options
	gear=kit
	visual=with_picture
	station=Sector.new()
	add_child(station)
	station.make(data,library,visual,int(settings.get("quality",2)))
	dressing=Dressing.new()
	add_child(dressing)
	dressing.assemble(station)
	if visual and (not data.climate in ["interior","submerged"] or (data.climate=="interior" and not data.setpieces.is_empty())):
		harbor=Harbor.new()
		add_child(harbor)
		harbor.build(station,library)
	for info in data.devices:
		if devices.has(info.id):data.fault("Device ID repeated: "+info.id)
		var node:=Console.new()
		add_child(node)
		node.assemble(info,station,dressing)
		devices[info.id]=node
		station.objects[info.id]=node
	network=Nav.new()
	network.create(station,dressing.footprints)
	player=Diver.new()
	add_child(player)
	player.setup(gear,data.start_pos,data.start_yaw,visual,settings)
	arena=Arena.new()
	add_child(arena)
	arena.setup(station,player,network,visual)
	if visual:
		fx=Presentation.new()
		add_child(fx)
		fx.make(library,arena,station.detail,player.reduced)
	flags=data.flags.duplicate(true)
	for key in gear.decisions:flags[str(key)+"/"+str(gear.decisions[key])]=true
	for t in data.tasks:
		tasks[t.target]=t
		for dep in t.get("targets",[]):tasks[dep]=t
	for fact in data.clues:field_notes.append(fact)
	gear.history[data.id]=true
	if not saved.is_empty() and saved.get("map","")==data.id:
		_restore(saved)
	else:
		player.start("equip",.78)
		_push(["location",data.index,data.title,data.subtitle])
		if data.first_line!="":_push(["line",data.first_line])
		autosave=true
		chapter_entry=true
	dangers=Dangers.new()
	add_child(dangers)
	dangers.build(self)
	if data.encounters.has("reel"):
		lead=Wire.new()
		add_child(lead)
		lead.install(self)
	if data.encounters.has("quay"):
		derrick=Quay.new()
		add_child(derrick)
		derrick.mount(self)
	if data.encounters.has("climb"):
		lift=Climb.new()
		add_child(lift)
		lift.mount(self)
	if data.encounters.has("deck"):
		recorder=Tape.new()
		add_child(recorder)
		recorder.mount(self)
	if data.encounters.has("tally"):
		turnout=Turnout.new()
		add_child(turnout)
		turnout.mount(self)
	if data.encounters.has("press"):
		hammer=Press.new()
		add_child(hammer)
		hammer.mount(self)
	if data.encounters.has("optics"):
		optics=Lock.new()
		add_child(optics)
		optics.mount(self)
	if data.encounters.has("watch"):
		watch=Watch.new()
		add_child(watch)
		watch.mount(self)
	_scenic(.0)
	_update_task(false)
	refresh()
	current_section(false)
	if not stage:stage="field"
	if visual:
		station.light.refresh(player.position,0.)
		apply_options(options)
		player.picture_at(1.)

func apply_options(opts:Dictionary) -> void:
	settings=opts
	player.configure(opts)
	if not visual:return
	var tier:int=opts.get("quality",2)
	station.light.set_detail(tier)
	if watch:watch.quality(self)
	if optics:optics._configure(self)
	if turnout:turnout.quality(self)
	if hammer:hammer.quality(self)
	station.light.base_exposure=float(opts.get("exposure",100))*.01
	if harbor and harbor.ice and harbor.ice.snow:
		var snow=harbor.ice.snow.multimesh
		var wanted:int=roundi([1200,2500,4700,7100][tier]*clampf(harbor.ice.weather,.18,1.78))
		snow.visible_instance_count=mini(wanted,snow.instance_count)
	if fx:
		fx.tier=tier
		fx.art.tier=tier
		fx.art.calm=player.reduced or player.quiet_flash
		fx.art.energy=.134 if player.quiet_flash else (.35 if player.reduced else 1.)

func adjust_difficulty(value:int) -> void:
	var target:=clampi(value,0,2)
	if target==gear.difficulty:return
	var rate:float=[.82,1.,1.12][target]/[.82,1.,1.12][gear.difficulty]
	for unit in arena.units:
		if unit.hp<=.0 or unit.max_hp<=0.:continue
		var fraction:float=unit.hp/unit.max_hp
		unit.max_hp=maxf(1.,roundf(unit.max_hp*rate))
		unit.hp=maxf(.01,fraction*unit.max_hp)
	gear.difficulty=target

func assist_input(c:Controls.Command,dt:float) -> void:
	# Friction + limited adhesion with a live stick. Never aim for a neutral player.
	if player.aim<.09 or c.look.length_squared()<.0000001:return
	var adjust:=arena.assist_angle()
	if adjust.length_squared()<.000001:return
	adjust.x=-adjust.x
	var weight:float=(1.-smoothstep(.031,.117,adjust.length()))*player.aim
	if c.look.dot(adjust)<0.:weight*=.31
	c.look*=1.-weight*.247
	c.look+=adjust.limit_length(minf(dt*.409,c.look.length()*.473))*weight

func _push(event:Array) -> void:
	if doing:events.append(event)
	else:waiting.append(event)

func _update_task(announce:=true) -> void:
	current=data.tasks[act].duplicate(true) if act<data.tasks.size() else {}
	if not current.is_empty():
		marker=data.markers.get(current.target,player.position)
		if devices.has(current.target): marker=devices[current.target].use_point
		if current.has("point"):marker=current.point
		_pending_target()
		if recorder and current.id=="send":recorder.outgoing(self)
		if current.kind=="defeat" or current.kind=="guard":
			_target_group()
		if announce:
			_push(["objective",current.id,current.label,current.detail])
			if current.line!="":_push(["line",current.line])
			if current.has("intro"):_push(["cinematic",current.intro])
		objective=current
		marked_for=maxf(marked_for,5.)
	else:
		objective={}
		marker=player.position
	route_delay=.0

func _target_group() -> void:
	var group:String=current.get("group",current.get("target",""))
	var best:=INF
	for unit in arena.units:
		if unit.hp<=0. or not unit.enabled or unit.spec.group!=group:continue
		var d:=player.position.distance_squared_to(unit.position)
		if d<best:
			best=d
			marker=unit.optical()

func is_goal(id:String) -> bool:
	if current.is_empty():return false
	if current.target==id:return true
	return id in current.get("targets",[]) and not flags.get(id,false)

func allowed(id:String) -> bool:
	if not devices.has(id):return false
	var info:Dictionary=devices[id].spec
	if info.has("bank"):return info.bank==active_step() and not flags.get(info.bank,false)
	var need:String=info.get("need","")
	if need!="" and not flags.get(need,false):return false
	if tasks.has(id) and not is_goal(id) and not info.get("early",false):return false
	if info.has("gate") and not flags.get(info.gate,false):return false
	return true

func refresh() -> void:
	if turnout and turnout.live:player.allow_tools=not flags.get("unseal",false)
	station.set_flags(flags)
	arena.apply(flags)
	for node in devices.values():
		node.set_status(is_goal(node.id),allowed(node.id),used.get(node.id,false))
	network.sync_gates()
	route_delay=0.

func mark(key:String,value:=true) -> void:
	if key.is_empty():return
	flags[key]=value
	refresh()

func active_step() -> String:
	return current.get("id","")

func current_section(announce:=true) -> void:
	var c:=Plan.cell_of(player.position)
	if not c in data.cells:return
	var tile:Dictionary=data.cells[c]
	visits[_cell_id(c)]=true
	if tile.key==section.get("key",""):return
	section=data.sections[tile.key]
	var first:=not seen.has(tile.key)
	seen[tile.key]=true
	if announce:
		_push(["section",tile.key,tile.title,tile.tag,first])
		if first and tile.has("line"):_push(["line",tile.line])
		if first and tile.has("intro"):_push(["cinematic",tile.intro])
		if first and tile.has("tip"):_push(["tip",tile.tip])
		if first and tile.has("flag"):mark(tile.flag)

static func _cell_id(c:Vector2i) -> String:return str(c.x)+","+str(c.y)

func _select() -> void:
	var eyes:=player.eyes()
	var dir:=player.sight()
	var candidate:={}
	var best:=-1.
	if player.busy in ["use","throw","heal"] or gear.hp<=0.:
		prompt={}
		return
	for obj in devices.values():
		var dev:Console=obj
		if dev.complete and not dev.spec.get("repeat",false):continue
		if dev.spec.get("hidden",false) and not flags.get(dev.spec.get("gate",""),false):continue
		if dev.kind=="target":continue
		var score:=dev.score(eyes,dir)
		if score<=best:continue
		var p:=dev.use_point
		var ray:=arena.ray(eyes,p)
		if not ray.is_empty() and p.distance_to(ray.position)>(.54 if dev.category=="furniture" else .134):continue
		var text:String=dev.label if dev.enabled else dev.spec.get("locked","尚未接通")
		candidate={"id":dev.id,"label":text,"kind":"device","active":dev.enabled,"p":p,
			"icon":dev.kind,"tip":dev.spec.get("tip","") if dev.kind!="mirror" or dev.enabled else "接收器已锁定，镜面保持当前位置" if flags.get(dev.spec.get("bank",""),false) else "等光路通电后再调整","range":dev.range_m}
		best=score
	for id in station.doors:
		var gate=station.doors[id]
		if gate.auto_on and gate.unlocked:continue
		if gate.opened>.46 or gate.target:continue
		var p:Vector3=gate.position+Vector3.UP*1.38
		var v:=p-eyes
		if v.length_squared()>6.83 or v.length_squared()<.079:continue
		var dot:=dir.dot(v.normalized())
		if dot<.826:continue
		var score:=dot*1.79-v.length()*.14
		if score<=best:continue
		var hit:=arena.ray(eyes,p)
		if not hit.is_empty():
			var k:String=hit.collider.get_meta("hatch","")
			if k!=id and hit.position.distance_to(p)>.32: continue
		var text:String=gate.info.label
		if text=="":text="气密门"
		var disabled:String=gate.info.get("locked","需要解除联锁")
		if gate.info.need!="" and gate.info.need==current.get("target",""):
			disabled=current.get("label",disabled)
		candidate={"id":id,"label":"开启 · "+text if gate.unlocked else text+" · 已锁定",
			"kind":"gate","active":gate.unlocked,"p":p,"icon":"hatch","tip":"" if gate.unlocked else disabled}
		best=score
	var prior:String=prompt.get("id","")
	prompt=candidate
	var next:String=prompt.get("id","")
	if prior!=next:
		if prior in devices:devices[prior].focus(false)
		if next in devices:devices[next].focus(true)

func _interact() -> void:
	if prompt.is_empty():return
	if not prompt.active:
		var reason:String=prompt.get("tip","")
		_push(["hint",reason if reason!="" else "接口尚未解锁"])
		_push(["deny",prompt.id])
		return
	if prompt.kind=="gate":
		var gate=station.doors[prompt.id]
		gate.trigger=true
		_push(["release",gate.key])
		return
	var dev:Console=devices[prompt.id]
	if dev.complete and not dev.spec.get("repeat",false):return
	interact_id=dev.id
	var center:=dev.use_point
	if dev.kind=="valve":center=dev.transform*Vector3(0,1.216,.353)
	player.using_device(dev.reach_pose,dev.use_time,dev.take_at,interact_id,center,dev.normal)
	last_use=sector_seconds
	_push(["press",dev.id,dev.use_point])

func _item(dev:Console) -> bool:
	var world_id:=data.id+"/"+dev.id
	var info:=dev.spec
	var amount:=int(info.get("count",1))
	var report:=""
	var changed:=true
	match dev.kind:
		"ammo":
			var index:=int(info.get("ammo",gear.selected))
			var qty:=gear.give(index,int(info.get("count",[20,6,3][index])))
			if qty<=0:changed=false
			else:report=Gear.AMMO_NAMES[index]+"  +"+str(qty)
		"case","rescue":
			var any:=false
			var items:PackedStringArray=[]
			var packs:Array=info.get("stock",[18,5,2,1,1,0])
			for i in 3:
				var qty:=gear.give(i,int(packs[i]))
				if qty<=0: continue
				items.append(Gear.AMMO_NAMES[i]+" +"+str(qty))
				any=true
			if gear.kits<5 and packs[3]>0:
				gear.kits=mini(5,gear.kits+int(packs[3]))
				items.append("急救剂")
				any=true
			if gear.lures<5 and packs[4]>0:
				gear.lures=mini(5,gear.lures+int(packs[4]))
				items.append("声诱饵")
				any=true
			if packs[5]>0:
				gear.parts+=int(packs[5])
				items.append("元件 +"+str(packs[5]))
				any=true
			if dev.kind=="rescue" and gear.hp<gear.cap():
				gear.hp=gear.cap()
				items.append("修复完成")
				any=true
			# A mission supply crate can also carry a unique, weightless item.
			if is_goal(dev.id) and info.has("mission_item"):
				items.insert(0,str(info.mission_item))
				any=true
			report="   ".join(items)
			changed=any or is_goal(dev.id)
		"med":
			if gear.kits>=5:changed=false
			else:
				gear.kits=mini(5,gear.kits+amount)
				report="急救剂  +%d"%amount
		"lure":
			if gear.lures>=5:changed=false
			else:
				gear.lures=mini(5,gear.lures+amount)
				report="声诱饵  +%d"%amount
		"part":
			gear.parts+=amount
			report="电气元件  +%d"%amount
		"tool":
			var index:=int(info.get("gun",1))
			if gear.acquire(index):
				player.choose(index,true)
				report="取得装备   "+Gear.NAMES[index]
				_push(["weapon",index])
			else:
				changed=gear.give(index,9)>0 or is_goal(dev.id)
				if changed:report=Gear.NAMES[index]+"   /   检查完成"
		"key":report=info.get("reward","取得交接卡")
		"record","log":
			var entry_id:String=info.get("entry",world_id)
			gear.artifacts[entry_id]=true
			if info.has("line"):_push(["line",info.line])
			if info.has("body"):
				active_text={"id":entry_id,"title":info.get("title",dev.label),"body":info.body,"from":info.get("from",data.title)}
				_push(["record",active_text])
				stage="record"
			report="已存入随身终端"
		_:
			if info.has("reward"):report=info.reward
	if not changed:
		_push(["hint","携带量已满"])
		return false
	if report!="":_push(["pickup",dev.kind,report])
	return true

func _use(id:String) -> void:
	if not devices.has(id):return
	var dev:Console=devices[id]
	if not dev.enabled or (dev.complete and not dev.spec.get("repeat",false)):return
	if player.eyes().distance_to(dev.use_point)>dev.range_m+.9:
		_push(["hint","靠近设备操作"])
		dev.progress_normalized(0.)
		if dev.moving and dev.disappear:dev.moving.visible=true
		return
	var info:=dev.spec
	if dev.kind=="mirror" and optics:
		optics.turn(self,id)
		return
	if info.get("spool",false) and recorder and not used.get(id,false):
		recorder.enter(self)
		return
	if info.get("crane",false) and derrick and not used.get(id,false):
		derrick.enter(self)
		return
	if info.has("puzzle") and not used.get(id,false):
		active_puzzle={"id":id,"game":info.puzzle,"settings":info.data,"title":info.label,"point":dev.use_point}
		stage="puzzle"
		_push(["puzzle",active_puzzle])
		return
	if info.has("choice"):
		active_choice={"id":id,"choice":info.choice,"title":info.label}
		stage="decision"
		_push(["decision",active_choice])
		return
	if dev.kind=="station":
		if not used.has(id):
			gear.parts+=int(info.get("gift",0))
		_commit(id)
		stage="bench"
		_push(["bench",id])
		return
	if _item(dev):_commit(id)

func solve(correct:bool,solution:={}) -> void:
	if stage!="puzzle":return
	var id:String=active_puzzle.get("id","")
	active_puzzle={}
	stage="field"
	if correct and id in devices:
		checks[id]=solution
		_commit(id)
		_push(["confirm",id])
	else:
		if id in devices:devices[id].progress_normalized(0.)
		_push(["deny",id])

func choose(key:String,value:String) -> void:
	if stage!="decision":return
	var id:String=active_choice.get("id","")
	if key!=active_choice.get("choice","") or value=="":return
	if key=="power_route" and value=="stores" and not gear.decisions.has(key):
		gear.parts+=6
		gear.plates=50.
		_push(["pickup","case","替换装甲   /   50    ·    电气元件  +6"])
	elif key=="power_route" and value=="heat":
		_push(["pickup","switch","除冰器启动   /   沉箱侧门解冻"])
		_push(["line","station_diagnostics_6"])
	gear.decisions[key]=value
	active_choice={}
	stage="field"
	flags[key+"/"+value]=true
	_commit(id)

func close_dialog() -> void:
	if stage in ["record","bench","decision"]:
		active_choice={}
		active_text={}
		stage="field"

func _commit(id:String) -> void:
	if not devices.has(id):return
	var dev:Console=devices[id]
	var info:=dev.spec
	if not info.get("repeat",false):used[id]=true
	elif not used.has(id):used[id]=true
	var was_goal:=is_goal(id)
	flags[id]=true
	dev.progress_normalized(1.)
	dev.focus(false)
	for key in info.get("grants",[]):flags[key]=true
	for key in info.get("opens",[]):
		if station.doors.has(key):
			station.doors[key].trigger=true
			station.doors[key].auto_on=true
	if info.has("after"):_push(["line",info.after])
	_push(["done",id,dev.kind,dev.use_point])
	if recorder and id=="send":recorder.confirm(self)
	if watch:watch.progress(self,id)
	if turnout:turnout.commit(self,id)
	if was_goal and current.kind in ["use","all","shot"]:
		if current.kind=="all":
			var remaining:=0
			for each in current.targets:
				if not flags.get(each,false):
					remaining+=1
					if remaining==1:
						current.target=each
						marker=devices[each].use_point
			if remaining==0:_finish_task()
			else:
				_push(["hint","剩余 %d 处"%remaining])
				autosave=true
		else:_finish_task()
	refresh()

func _finish_task() -> void:
	if current.is_empty() or finished:return
	flags[current.id]=true
	_push(["success",current.id,current.label])
	if current.after!="":_push(["line",current.after])
	if current.has("outro"):_push(["cinematic",current.outro])
	if current.has("flag"):flags[current.flag]=true
	if current.has("award"): gear.parts+=int(current.award)
	for link in current.get("links",[]):flags[link]=true
	if current.save:autosave=true
	act+=1
	_update_task()
	if current.is_empty():
		finished=true
		_push(["complete",data.id])
	else:refresh()

func _flight_plan() -> void:
	route_delay=.38
	if current.is_empty():
		guidance.clear()
		return
	if lift and lift.active():
		guidance.clear()
		marker=lift.aim
		bearings=marker
		return
	if current.kind in ["guard","defeat"]:_target_group()
	var floor_point:Vector3=current.get("vantage",data.point_at(marker.x*.25,marker.z*.25))
	var p:=player.position
	if current.has("vantage") and current.kind=="scan" and player.eyes().distance_to(marker)<current.radius-.54:
		guidance.clear()
		bearings=marker
		return
	guidance=network.route(p,floor_point,true)
	bearings=marker
	if player.eyes().distance_squared_to(marker)<784.:
		var obstacle:=arena.ray(player.eyes(),marker)
		if obstacle.is_empty() or obstacle.position.distance_to(marker)<.29:return
	if guidance.size()>0:
		var last:=p
		var total:=0.
		for i in guidance.size():
			var next:=guidance[i]
			total+=last.distance_to(next)
			last=next
			if total>=7.0:
				bearings=next+Vector3.UP*.78
				break
		if guidance[guidance.size()-1].distance_to(floor_point)>2.15 and total<7.0:
			bearings=guidance[guidance.size()-1]+Vector3.UP*1.2

func _progress(dt:float) -> void:
	if current.is_empty() or finished:return
	var method:String=current.kind
	var radius:float=current.get("radius",2.28)
	var distance:=marker.distance_to(player.position)
	match method:
		"approach":
			if distance<=radius:_finish_task()
		"exit":
			if section.get("key","")==current.get("area",""):_finish_task()
		"defeat":
			var group:String=current.get("group",current.target)
			if arena.remaining(group)==0:_finish_task()
		"guard":
			var group:String=current.get("group",current.target)
			if distance<=radius or not current.get("near",false):
				fight_clock+=dt
			if fight_clock>=float(current.limit) and arena.remaining(group)==0:
				fight_clock=0.
				_finish_task()
		"flag":
			if flags.get(current.target,false):_finish_task()
		"scan":
			if current.get("require",0)>0 and checks.get(current.id,0)>=current.require:
				_finish_task()


func _pending_target() -> void:
	if current.kind not in ["all","survey"]:return
	for tag in current.targets:
		if not flags.get(tag,false):
			current.target=tag
			if tag in devices:marker=devices[tag].use_point
			elif tag in data.markers:marker=data.markers[tag]
			return

func _survey(p:Vector3) -> void:
	var strongest:=-INF
	var best:=""
	var nearby:=false
	for tag in current.targets:
		if flags.get(tag,false):continue
		var point:Vector3=data.markers[tag]
		var d:=p.distance_to(point)
		if d>float(current.radius):continue
		nearby=true
		var cosine:=player.sight().dot(p.direction_to(point))
		if cosine<.643:continue
		var strength:=cosine-minf(.24,d*.021)
		if strength>strongest:
			strongest=strength
			best=tag
	if best=="":
		player.scan_cd=minf(1.72,player.scan_cd)
		_push(["hint","让准星对着未检查的设备，再发一次脉冲" if nearby else "接近未检查的设备再发出脉冲"])
		return
	var measurement:Dictionary=current.samples[best]
	flags[best]=true
	_push(["resonance",best,data.markers[best]])
	_push(["sample",current.id,best,measurement.label,measurement.value,measurement.db])
	player.scan_cd=minf(player.scan_cd,2.91)
	if measurement.get("line","")!="":_push(["line",measurement.line])
	var remaining:=0
	for tag in current.targets:
		if not flags.get(tag,false):remaining+=1
	if remaining==0:
		_finish_task()
	else:
		_pending_target()
		_push(["hint",measurement.label+"    /    "+measurement.value])
		refresh()
		autosave=true

func _scan(p:Vector3) -> void:
	marked_for=gear.scan_duration()
	route_delay=0.
	if lift and lift.active():
		lift.ping(self)
		return
	if watch and watch.pulse(self,p):return
	if optics and optics.help(self):return
	if current.get("kind","")=="survey":
		_survey(p)
		return
	if active_step()=="" or current.kind!="scan":return
	var d:=p.distance_to(marker)
	if d>float(current.get("radius",8.5)):
		_push(["hint","靠近回声源再发出脉冲"])
		return
	if current.get("aim",false) and player.sight().dot(p.direction_to(marker))<.79:
		_push(["hint","让腕表朝向回声标记"])
		return
	if current.has("motion"):
		var start:float=program.get("shifts",{}).get(current.motion,sector_seconds)
		if sector_seconds-start<float(current.get("settle",.0)):
			player.scan_cd=minf(.473,player.scan_cd)
			_push(["hint","缆绳还在收紧，等框底露出水面"])
			return
		_push(["hint","试重通过   /   WH–04   ·   载荷稳定"])
	_push(["resonance",current.id,marker])
	_finish_task()

func _player_step(dt:float,c:Controls.Command) -> void:
	var actions:=player.tick(dt,c)
	_select()
	for command in actions:
		arena.command(command)
		if command[0]=="foot" and visual and harbor and harbor.upland:
			harbor.upland.leave_print(player.position,player.yaw,command[1],command[2],command[3])
		match String(command[0]):
			"interact":_interact()
			"scan":_scan(command[1])
			"use":_use(command[1])
			"ping":
				marked_for=6.5
				route_delay=0.
			"denied":_push(["hint",command[1]])
			_:
				if command[0]!="shot":_push(command)
	if player.busy=="use" and interact_id in devices:
		var dev:Console=devices[interact_id]
		if dev.kind=="board" and visual and not dev.complete:
			var machine:String=dev.spec.get("rig","")
			if dressing.mechanics.named.has(machine):
				dressing.mechanics.named[machine].handle=clampf((player.action_phase()-.386)/.467,0.,1.)
		if dev.kind=="key" and visual and not dev.complete and dev.moving:
			dev.moving.visible=player.action_phase()<.205
		if dev.kind=="valve":
			dev.progress_normalized(smoothstep(.22,.80,player.action_phase()))
		elif not dev.complete:
			dev.progress_normalized(smoothstep(.061,dev.take_at,player.action_phase()))

func _arena_step(dt:float) -> void:
	arena.tick(dt)
	var group_size:=arena.events.size()
	for i in group_size:
		var evt:Array=arena.events[i]
		if evt[0]=="object_hit":
			var id:String=evt[1]
			if optics and optics.turn(self,id,true):continue
			if id in devices and devices[id].kind=="target" and not flags.get(id,false) and allowed(id):
				_commit(id)
			elif dressing.knock(id,34.):
				var p:Vector3=dressing.charges[id].p
				arena.explosion(p,4.82,162.)
		if evt[0]=="clear":
			flags["clear/"+str(evt[1])]=true
			refresh()
	events.append_array(arena.events)

func _scenic(_dt:float) -> void:
	# Mobile gear may carry a solid frame, including the track in the archive.
	# Use the simulation clock so their positions survive a loaded checkpoint.
	if not data.encounters.has("motions"):return
	if not program.has("shifts"):program.shifts={}
	for path in data.encounters.motions:
		var id:String=path.id
		var live:bool=flags.get(path.trigger,false)
		if not program.shifts.has(id) and live:
			program.shifts[id]=sector_seconds
			if not path.sound.is_empty():_push(["sound",path.sound])
		if path.get("winch",false):
			if visual and dressing.mechanics and id in dressing.mechanics.named:
				var rel:float=sector_seconds-float(program.shifts.get(id,sector_seconds))-float(path.delay)
				dressing.mechanics.named[id].control=clampf(rel/float(path.seconds),.0,1.) if live else .0
			continue
		if id in dressing.movable:
			var n:Node3D=dressing.movable[id]
			if not n.has_meta("rest"):n.set_meta("rest",n.transform)
			var base:Transform3D=n.get_meta("rest")
			var s:float=sector_seconds-float(program.shifts.get(id,sector_seconds))-float(path.delay)
			var a:=smoothstep(0.,float(path.seconds),s) if live else 0.
			n.transform=Transform3D(base.basis.rotated(Vector3.UP,path.turn*a),base.origin+path.by*a)
			if a>=1. and live and path.has("finish") and not flags.get(path.finish,false):
				flags[path.finish]=true
				_push(["sound","h42_lock"])
				refresh()

func tick(dt:float,c:Controls.Command) -> Array:
	events.clear()
	events.append_array(waiting)
	waiting.clear()
	if finished or stage!="field":return events
	doing=true
	update_id+=1
	if gear.hp>0.:
		gear.seconds+=dt
		sector_seconds+=dt
		route_delay-=dt
		marked_for=maxf(0.,marked_for-dt)
		arena.prepare()
		var on_duty:=(derrick!=null and derrick.active()) or (recorder!=null and recorder.active())
		_player_step(dt,Controls.Command.new() if on_duty else c)
		# A successful final interaction has precedence over the rest of this tick.
		if finished:
			doing=false
			return events
		if recorder:recorder.step(self,dt,c if on_duty or not recorder.active() else Controls.Command.new())
		if derrick:derrick.step(self,dt,c if on_duty or not derrick.active() else Controls.Command.new())
		current_section(true)
		if dangers:dangers.advance(self,dt)
		_scenic(dt)
		if watch:watch.step(self,dt)
		if optics:optics.step(self,dt)
		if hammer:hammer.step(self,dt)
		if not on_duty:_arena_step(dt)
		if lift:lift.step(self,dt)
		var motion:=station.tick(dt,player.position,arena.near_door)
		for sound in motion:
			_push(["hatch",sound[0],sound[1]])
		if stage=="field" and gear.hp>0.:_progress(dt)
		if lead:lead.tick(self,dt)
		if route_delay<=0.:_flight_plan()
		if gear.hp>0. and gear.hp<30. and not low_suit:
			_push(["alarm","耐久偏低"])
			low_suit=true
		elif gear.hp>52.:low_suit=false
		if autosave and not finished and gear.hp>0. and safe_checkpoint() and stage=="field" and not player.busy in ["use","throw","heal","reload"]:
			_push(["save",chapter_entry])
			autosave=false
			chapter_entry=false
	else:
		player.tick(dt,c)
		if not is_dead:
			is_dead=true
			dead_at=sector_seconds
			_push(["fatal"])
	if visual:
		if fx:
			fx.step(dt)
			fx.observe(events)
		for dev in devices.values():dev.advance(dt,sector_seconds,player.position)
	doing=false
	return events

func render(dt:float,alpha:float,prediction:=Vector2.ZERO) -> void:
	if not visual:return
	if dressing.mechanics:dressing.mechanics.advance(dt,sector_seconds,player.position,flags,player.reduced)
	player.picture_at(alpha,prediction)
	if recorder:recorder.display(self,alpha)
	if lift:lift.display(alpha)
	if watch:watch.display(self,alpha)
	if optics:optics.display(self,alpha)
	if hammer:hammer.display(self,alpha)
	if turnout:turnout.display(self,alpha)
	if derrick:derrick.display(self,alpha)
	if lead:lead.draw_wire(self,dt)
	arena.draw_at(alpha)
	station.light.refresh(player.position,dt,player.reduced or player.quiet_flash)
	if harbor:
		harbor.step(player.camera.global_position,dt,player.reduced)
		if not harbor.pools.is_empty():harbor.update_pools(player.camera.global_position,sector_seconds,program.get("shifts",{}),player.reduced)
	if fx:fx.render(alpha)

func safe_checkpoint()->bool:
	if arena.active>0 or not arena.rounds.is_empty():return false
	for pulse in arena.pulse_fronts:
		if pulse.wave=="quake":return false
	if dangers and (dangers.inside or dangers.unsafe_ground):return false
	if hammer and hammer.in_play() and hammer.q.mode in ["lock","drop"] and hammer.distance_to_edge(self)<.782:return false
	return true

func pack() -> Dictionary:
	var open_states:={}
	for k in station.doors:
		var gate=station.doors[k]
		open_states[k]=[gate.opened,gate.target,gate.seen,gate.auto_on,gate.sealed,gate.hold,gate.trigger]
	var snapshot:={
		"map":data.id,"act":act,"sector":sector_seconds,"flags":flags,"used":used,"seen":seen,"visits":visits,
		"kit":gear.pack(),"player":player.state_data(),"arena":arena.pack(),"doors":open_states,
		"broken":dressing.broken,"checks":checks,"clock":fight_clock,"program":program,
		"seed":str(random.state),"version":1
	}
	return snapshot.duplicate(true)

func _restore(saved:Dictionary) -> void:
	act=clampi(int(saved.get("act",0)),0,maxi(0,data.tasks.size()-1))
	sector_seconds=saved.get("sector",0.)
	flags=saved.get("flags",{}).duplicate()
	used=saved.get("used",{}).duplicate()
	seen=saved.get("seen",{}).duplicate()
	visits=saved.get("visits",{}).duplicate()
	checks=saved.get("checks",{}).duplicate(true)
	fight_clock=saved.get("clock",0.)
	program=saved.get("program",{}).duplicate(true)
	gear.unpack(saved.kit)
	player.restore(saved.player)
	arena.unpack(saved.arena)
	if saved.has("seed"):random.state=int(saved.seed)
	dressing.restore(saved.get("broken",{}))
	for key in saved.get("doors",{}):
		if not key in station.doors:continue
		var gate=station.doors[key]
		var entry:Array=saved.doors[key]
		gate.place(entry[0])
		gate.target=entry[1]
		gate.seen=entry[2]
		gate.auto_on=entry[3]
		gate.sealed=entry[4]
		gate.hold=entry[5]
		gate.trigger=entry[6]
	for node in devices.values():
		node.set_status(false,true,used.get(node.id,false))
		if node.complete and node.kind=="valve":node.turns=node.turn_to-.01
		if node.complete and node.kind=="synchronizer" and visual:
			node.update_sync(.0,sector_seconds,true)
	autosave=false
	chapter_entry=false
