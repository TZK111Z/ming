extends Node3D
## F-17. Every player, lure and target is measured in the same deck frame.
## Placing the orange footprint is reversible until the ratchet locks. The
## final strike cannot home or move sideways, even after a save/load cycle.
const Drum=preload("res://world/blank.gd")
var sample:Drum
const Device=preload("res://assets/machines/foreman.gd")
const Print=preload("res://fx/hammerprint.gdshader")
const RADIUS:=3.48
const CONTACT:=2.23
const DIVE:=.461
const GRIND:=.797
const RETRACT:=1.632
const RETIRE:=2.163
const LOCKS:=["strike_i","strike_ii","strike_iii"]
const RED:=Color("fc431f")
const AMBER:=Color("ff9a32")
const ICE:=Color("44eafa")
const DONE:=Color("4eff92")
const GREY:=Color("708f9d")
var q:Dictionary
var press:Device
var contacts:Array[Vector2]=[]
var indicator:MeshInstance3D
var prints:Array=[]
var stamps:Array=[]
var wash:OmniLight3D
var labels:Array[Label3D]=[]
var zones:Array[OmniLight3D]=[]
var floor_halo:Array[MeshInstance3D]=[]
var previous:Vector2
var last_drop:=.0
var last_grip:=.0
var last_sleep:=.0
var low:=false
var gentle:=false
var power:=1.
var guide:=-1
var body:StaticBody3D
var stop:CollisionShape3D

func mount(run)->void:
	for key in run.data.encounters.press:contacts.append(Vector2(key[0],key[1]))
	if not run.program.has("breaker"):
		run.program.breaker={"x":-3.1,"z":-9.44,"vx":0.,"vz":0.,"mode":"idle","step":0.,"drop":.0,"grip":.327,"warning":.0,
			"sleep":.0,"age":.0,"hold":.0,"active":-1,"bait":-1,"consumed":-1,"locked":-1,"broken":0,
			"total":0,"attempt":0,"miss":0,"thumped":0,"distractions":0,"perch":0.,"notice":.0,"cycle":0.}
	q=run.program.breaker
	for key in ["active","bait","consumed","locked","broken","total","attempt","miss","thumped","distractions"]:
		q[key]=int(q[key])
	_capture()
	# Only the centre spine stays down long enough to obstruct a route.
	body=StaticBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	stop=CollisionShape3D.new()
	var core:=CylinderShape3D.new()
	core.radius=.713
	core.height=4.63
	stop.shape=core
	stop.disabled=true
	body.add_child(stop)
	add_child(body)
	if q.mode=="crush" or q.mode=="rise" and q.drop>.78:
		body.position=here()+Vector3.UP*2.316
		stop.disabled=false
	if run.visual:
		_build(run)
		quality(run)
		display(run,1.)

func quality(run)->void:
	low=run.settings.get("quality",2)<1
	gentle=run.player.reduced or run.player.quiet_flash
	power=.655 if gentle else .971
	if press:press.set_light_scale(.0 if low else power*.813)
	for item in floor_halo:
		item.material_override.set_shader_parameter("quiet",gentle)

func _capture()->void:
	previous=point()
	last_grip=q.grip
	last_drop=q.drop
	last_sleep=q.sleep

func point()->Vector2:
	return Vector2(q.x,q.z)

func here()->Vector3:
	return Vector3(q.x,.0,q.z)

func position_at(index:int)->Vector3:
	return Vector3(contacts[index].x,.0,contacts[index].y)

func player_at(run)->Vector2:
	var p:Vector3=run.player.position
	return Vector2(p.x,p.z)

func in_play()->bool:
	return q.mode not in ["idle","off","sleep"]

func near_pin(v:Vector2)->int:
	for i in contacts.size():
		if int(q.broken)&(1<<i):continue
		if v.distance_squared_to(contacts[i])<=CONTACT*CONTACT:return i
	return -1

func nearest(p:Vector2)->int:
	var id:=-1
	var best:=INF
	for i in contacts.size():
		if int(q.broken)&(1<<i):continue
		var d:=p.distance_squared_to(contacts[i])
		if d<best:
			id=i
			best=d
	return id

func distance_to_edge(run)->float:
	return player_at(run).distance_to(point())-RADIUS

func time_left()->float:
	if q.mode=="lock":return float(q.hold)+DIVE-float(q.step)
	if q.mode=="drop":return DIVE-float(q.step)
	return .0

func _mode(state:String)->void:
	q.mode=state
	q.step=.0

func _set_center(p:Vector2)->void:
	q.x=p.x
	q.z=p.y

func _cue(run,sound:String)->void:
	if run.player.position.distance_to(here())<49.:
		run._push(["sound",sound])

func _anchor(run)->Vector2:
	var chosen:=player_at(run)
	q.bait=-1
	for i in range(run.arena.lures.size()-1,-1,-1):
		var entry:Dictionary=run.arena.lures[i]
		if not entry.active or int(entry.id)<=q.consumed:continue
		var d:=Vector2(entry.p.x,entry.p.z)
		if maxf(absf(d.x),absf(d.y))>19.:continue
		q.bait=int(entry.id)
		chosen=d
		break
	q.active=near_pin(chosen)
	if q.active>=0:return contacts[q.active]
	return chosen.clamp(Vector2(-19.,-19.),Vector2(19.,19.))

func _track(run,dt:float)->void:
	var rank:=int(run.gear.difficulty)
	var aim:=_anchor(run)
	var p:=player_at(run)
	var outside:bool=maxf(absf(p.x),absf(p.y))>22.6 and q.bait<0
	if outside:
		q.perch+=dt
		q.cycle=.0
		if q.perch>7.5 and q.notice<=.0:
			run._push(["hint","臂架够不到外沿，往场内走到发光的圆盘上"])
			q.notice=11.
	else:
		q.perch=.0
		q.cycle+=dt
	var v:=aim-point()
	var speed:=minf(7.41+.76*q.total+.61*rank,9.896)
	var target:=v.normalized()*minf(speed,sqrt(v.length()*41.))
	var dx:=Vector2(q.vx,q.vz).move_toward(target,21.*dt)
	var u:=point()+dx*dt
	if (aim-u).dot(v)<=0.:
		dx=Vector2.ZERO
		u=aim
	_set_center(u.clamp(Vector2(-19.,-19.),Vector2(19.,19.)))
	q.vx=dx.x
	q.vz=dx.y
	q.warning=move_toward(q.warning,.741 if q.active>=0 else .327,dt*1.4)
	q.grip=move_toward(q.grip,.13,dt*.92)
	q.drop=move_toward(q.drop,.106,dt*.148)
	if outside:return
	var range_ok:=aim.distance_to(point())<.116
	var quick:bool=q.active>=0
	var delay:float=[1.945,1.596,1.211][rank] if quick else [4.667,3.981,3.317][rank]
	if q.cycle<delay:return
	if not range_ok and (quick or q.cycle<delay+1.776):return
	if range_ok:_set_center(aim)
	q.vx=.0
	q.vz=.0
	q.locked=near_pin(point())
	q.active=q.locked
	q.hold=float([1.994,1.314,1.088][rank])-.054*int(q.total)
	q.attempt+=1
	q.warning=1.
	if q.bait!=-1:
		q.consumed=q.bait
		q.distractions+=1
	_mode("lock")
	_cue(run,"h42_find")

func _impact(run)->void:
	_mode("crush")
	q.drop=1.
	q.grip=.19
	q.warning=.87
	var o:=here()
	var gap:=player_at(run)-point()
	var r:=gap.length()
	# The warning circle is the complete damaging area. The visible shock
	# wave can only loosen debris and stun other machines outside it.
	run.arena.explosion(o+Vector3.UP*.272,4.73,383.,false)
	if r<=RADIUS and run.gear.hp>0.:
		q.thumped+=1
		var loss:=34. if r<=1.847 else 23.
		run.arena.hurt(loss,o,"F–17 冲头",true)
		var v:=gap.normalized() if r>.001 else Vector2(.0,1.)
		var away:=Vector3(v.x,.0,v.y)
		if r<1.183:
			var correction:=away*(1.189-r)
			run.player.position+=correction
			run.player.previous+=correction
		run.player.shove+=away*(6.43 if r<2.3 else 2.62)
	if r<21.:
		run.player.shake=maxf(run.player.shake,.376*(1.-smoothstep(4.,21.,r)))
		run._push(["sound","h42_clash"])
	body.position=o+Vector3.UP*2.316
	stop.set_deferred("disabled",false)
	if q.locked>=0 and (int(q.broken)&(1<<int(q.locked)))==0:
		q.broken=int(q.broken)|(1<<int(q.locked))
		q.total+=1
		run._push(["resonance","contact",o+Vector3.UP*.212])
		run._push(["hint","%02d 号触头已断开    /    %d  ·  3"%[int(q.locked)+1,int(q.total)]])
		run.route_delay=.0
	else:
		q.miss+=1
		if q.notice<=0.:
			run._push(["hint","先踩住亮黄圈的圆盘，锁定后离开红圈" if q.miss<=1 else "还可以把诱饵扔到黄色触头上，引开冲头"])
			q.notice=8.

func step(run,dt:float)->void:
	_capture()
	var stage:String=run.active_step()
	if q.mode=="idle" and stage==LOCKS[0]:
		_mode("track")
		q.cycle=-.83
		run._push(["tip","press"])
	if q.mode=="idle" or q.mode=="off":return
	q.age+=dt
	q.step+=dt
	q.notice=maxf(.0,q.notice-dt)
	var t:float=q.step
	match String(q.mode):
		"track":_track(run,dt)
		"lock":
			q.grip=move_toward(q.grip,.0,dt*.64)
			q.drop=lerpf(.106,.223,smoothstep(.0,q.hold,t))
			if t>=q.hold:
				_mode("drop")
				_cue(run,"h42_interlock")
		"drop":
			var stroke:=clampf(t/DIVE,.0,1.)
			q.drop=lerpf(.223,1.,stroke*stroke*(1.334-.334*stroke))
			q.grip=.19*smoothstep(.47,1.,stroke)
			if t>=DIVE:_impact(run)
		"crush":
			q.grip=lerpf(.19,.829,smoothstep(.063,.768,t))
			q.warning=lerpf(.87,.376,smoothstep(.16,.68,t))
			if t>=GRIND:
				_mode("rise")
				_cue(run,"h42_retrieve")
		"rise":
			q.drop=1.-smoothstep(.0,RETRACT,t)
			q.grip=lerpf(.829,.289,smoothstep(.366,1.511,t))
			if q.drop<=.77 and not stop.disabled:stop.set_deferred("disabled",true)
			if t>=RETRACT:
				if q.total>0 and stage==LOCKS[int(q.total)-1]:
					run.mark(stage)
					run.autosave=true
				q.cycle=.0
				q.active=-1
				q.bait=-1
				q.locked=-1
				q.drop=.0
				if q.total>=3:
					_mode("sleep")
					_cue(run,"h42_shear")
				else:_mode("track")
		"sleep":
			q.sleep=smoothstep(.0,RETIRE,t)
			q.warning=maxf(.0,.376-t*.64)
			q.grip=move_toward(q.grip,.0,dt*.32)
			if t>=RETIRE:
				_mode("off")
				q.warning=.0
				q.sleep=1.
				run.mark("retired")
				run._push(["hint","F–17 断电   /   主臂已失能"])
				if q.thumped==0:
					run.gear.parts+=2
					run.mark("barely")
	if stage in LOCKS:
		if guide<0 or int(q.broken)&(1<<guide) or q.active>=0:
			guide=int(q.active) if q.active>=0 and not (int(q.broken)&(1<<int(q.active))) else nearest(player_at(run))
		if guide>=0:run.marker=position_at(guide)+Vector3.UP*.21
		run.arena.chaos=maxf(.88,run.arena.chaos)

func _plane(side:float,r:float,flat:bool,p:Vector3)->MeshInstance3D:
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(side,side)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=Print
	mat.set_shader_parameter("radius",r)
	mat.set_shader_parameter("ground_size",side)
	mat.set_shader_parameter("fixed_ring",flat)
	mat.render_priority=3 if flat else 4
	node.material_override=mat
	node.position=p
	add_child(node)
	floor_halo.append(node)
	return node

func _build(run)->void:
	sample=Drum.new()
	add_child(sample)
	sample.mount()
	press=Device.new()
	add_child(press)
	press.setup()
	for i in 3:
		var pin:=Node3D.new()
		add_child(pin)
		pin.position=position_at(i)
		pin.rotation.y=deg_to_rad(float(41*i))
		run.depot.dynamic("foundry/die_rim",pin)
		var die:=run.depot.dynamic("foundry/die_head",pin) as Node3D
		var burnt:=run.depot.dynamic("foundry/die_fused",pin) as Node3D
		stamps.append([die,burnt])
		var tag:=Label3D.new()
		tag.text="R–%02d"%(i+1)
		tag.font=run.station.digits
		tag.font_size=64
		tag.outline_size=8
		tag.outline_modulate=Color("031716")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tag.pixel_size=.0057
		tag.position=position_at(i)+Vector3.UP*1.514
		add_child(tag)
		labels.append(tag)
		var lamp:=OmniLight3D.new()
		lamp.position=position_at(i)+Vector3.UP*1.364
		lamp.shadow_enabled=false
		lamp.omni_range=4.982
		lamp.light_specular=.57
		lamp.omni_attenuation=1.37
		add_child(lamp)
		zones.append(lamp)
		prints.append(_plane(6.2,2.284,true,position_at(i)+Vector3.UP*.067))
	indicator=_plane(8.312,RADIUS,false,Vector3(0.,.09,.0))
	wash=OmniLight3D.new()
	wash.omni_range=6.575
	wash.light_specular=.36
	wash.shadow_enabled=false
	wash.omni_attenuation=1.28
	add_child(wash)

func display(run,alpha:float)->void:
	if not press:return
	sample.height(Drum.LOW if run.flags.get("enter",false) else Drum.OPEN)
	var t:float=run.sector_seconds
	var v:=previous.lerp(point(),alpha)
	var action:=lerpf(last_drop,q.drop,alpha)
	var pressure:=lerpf(last_grip,q.grip,alpha)
	var outage:=lerpf(last_sleep,q.sleep,alpha)
	var warn:float=q.warning
	if gentle:warn*=.58
	press.pose(t,v,action,pressure,warn,outage)
	var hunt:bool=q.mode=="track"
	var armed:bool=q.mode in ["lock","drop"]
	var falling:bool=q.mode in ["crush","rise"]
	var focus:bool=q.locked>=0 if armed or falling else q.active>=0
	var ink:=RED if armed or falling else ICE if q.bait!=-1 else AMBER
	var close:float=.0 if not armed else 1.-time_left()/(q.hold+DIVE)
	var heat:=.86 if armed else .54 if hunt else .0
	var light:=.0 if not falling else (1.-smoothstep(.0,.536,q.step)) if q.mode=="crush" else .0
	indicator.position=Vector3(v.x,.087,v.y)
	var paint:ShaderMaterial=indicator.material_override
	paint.set_shader_parameter("signal_color",ink)
	paint.set_shader_parameter("level",heat)
	paint.set_shader_parameter("tick",t)
	paint.set_shader_parameter("contracted",close)
	paint.set_shader_parameter("touchdown",action)
	paint.set_shader_parameter("lock_time",1. if armed else .0)
	wash.position=indicator.position+Vector3.UP*1.857
	wash.light_color=ink if light<.03 else AMBER
	wash.light_energy=(heat*1.44+light*(.576 if gentle else 2.33))*power
	wash.visible=not low and wash.light_energy>.0
	for i in 3:
		var damaged:bool=(int(q.broken)&(1<<i))!=0
		var pair:Array=stamps[i]
		var aimed:bool=focus and int(q.active)==i
		var dim:bool=not in_play()
		pair[0].visible=not damaged
		pair[1].visible=damaged
		pair[0].position.y=-.217*smoothstep(.968,1.,action) if aimed else .0
		var lit:Color=DONE if damaged else RED if armed and aimed else ICE if aimed else AMBER
		var k:=.13 if dim else .248 if damaged else 1. if aimed else .829
		var mat:ShaderMaterial=prints[i].material_override
		mat.set_shader_parameter("signal_color",lit)
		mat.set_shader_parameter("level",k)
		mat.set_shader_parameter("tick",t)
		zones[i].light_color=lit
		zones[i].light_energy=k*1.154*power
		zones[i].visible=not low and not dim
		labels[i].visible=not dim and not damaged and player_at(run).distance_to(contacts[i])>4.8
		labels[i].modulate=lit
