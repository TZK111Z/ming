extends CharacterBody3D
## Song Che. This class is both the player's collision body and the deterministic
## controller for the diving suit. Render interpolation never alters the simulation.

const InputFrame=preload("controls.gd")
const Gear=preload("loadout.gd")
const Hands=preload("res://assets/equipment/hands.gd")
const STANDING:=1.814
const SEATED:=1.237
const EYE:=1.635
const EYE_LOW:=1.067
const RADIUS:=.329
const WALK:=3.46
const SPRINT:=5.93
const QUIET:=1.875
const GRAVITY:=19.5

var gear: Gear
var camera: Camera3D
var model: Hands
var light: SpotLight3D
var halo: SpotLight3D
var impulse_light: OmniLight3D
var shape: CollisionShape3D
var capsule: CapsuleShape3D
var clearance: SphereShape3D
var events: Array=[]
var visual:=false
var lamp_on:=false
var yaw:=0.0
var pitch:=0.0
var base_fov:=71.
var aim:=0.
var speed:=0.
var sprinting:=false
var crouch:=false
var grounded:=false
var riding:=false
var recovering:=false
var exertion:=0.
var foot:=-1
var step_phase:=0.
var foot_jolt:=0.
var charge:=0.
var elapsed:=0.
var lean:=0.
var strength:=100.
var eye_height:=EYE
var inertia:=Vector3.ZERO
var rebound:=Vector2.ZERO
var kick:=Vector2.ZERO
var sway:=Vector2.ZERO
var previous:=Vector3.ZERO
var previous_eye:=EYE
var bob_strength:=.84
var shake_scale:=.88
var reduced:=false
var quiet_flash:=false
var shove:=Vector3.ZERO
var scan_cd:=0.
var flash:=0.
var pain:=0.
var shake:=0.
var heat_timer:=0.
var wary:=0.
var invisible_timer:=0.
var silence:=0.
var melee_cd:=0.
var command_lock:=0.
var fire_time:=5.
var fire_delay:=0.
var jumping:=0.
var jump_buffer:=0.
var regen_timer:=0.
var time_since_hit:=100.
var shake_sign:=1.
var landing:=0.
var sideways:=0.
var sprint_mix:=0.
var weapon_space:=1.
var empty_lock:=false
var semi_held:=false
var accelerate:=1.
var allow_tools:=true
var allows_jump:=true
var motion_slow:=1.
var busy:=""
var action_time:=0.
var duration:=0.
var active_frame:=false
var action_target:=""
var reach_pose:="use"
var take_at:=.44
var touched:=Vector3.ZERO
var surface_normal:=Vector3.ZERO
var last_choice:=-1
var rand:=RandomNumberGenerator.new()
var recently_fired:=false
var manual_override:=false
var walk_distance:=0.
var scale_view:=1.
var _holding_pose:=false

func setup(kit: Gear, where: Vector3, heading: float, picture:=true, opts:={}) -> void:
	gear=kit
	rand.seed=117
	visual=picture
	collision_layer=2
	collision_mask=1|4
	floor_stop_on_slope=true
	floor_constant_speed=true
	floor_snap_length=.294
	floor_max_angle=deg_to_rad(43)
	safe_margin=.0035
	max_slides=6
	wall_min_slide_angle=.14
	shape=CollisionShape3D.new()
	capsule=CapsuleShape3D.new()
	capsule.radius=RADIUS
	capsule.height=STANDING
	shape.shape=capsule
	shape.position.y=STANDING*.5
	add_child(shape)
	clearance=SphereShape3D.new()
	clearance.radius=RADIUS-.008
	warp(where,heading)
	if visual:
		camera=Camera3D.new()
		camera.near=.026
		camera.far=540
		camera.fov=base_fov
		add_child(camera)
		camera.current=true
		model=Hands.new()
		camera.add_child(model)
		model.setup()
		light=SpotLight3D.new()
		light.position=Vector3(.048,.036,-.055)
		light.light_color=Color("ecf7ff")
		light.spot_angle=26.
		light.spot_angle_attenuation=2.65
		light.spot_range=25.
		light.spot_attenuation=.96
		light.light_energy=11.7
		light.shadow_normal_bias=.5
		light.shadow_bias=.022
		light.light_volumetric_fog_energy=.43
		light.light_size=.026
		camera.add_child(light)
		halo=SpotLight3D.new()
		halo.position=Vector3(0,.05,.02)
		halo.light_color=light.light_color
		halo.spot_angle=52
		halo.spot_angle_attenuation=1.86
		halo.spot_range=6.
		halo.spot_attenuation=1.15
		halo.light_energy=.69
		halo.light_specular=.3
		halo.shadow_enabled=false
		halo.light_volumetric_fog_energy=.2
		camera.add_child(halo)
		impulse_light=OmniLight3D.new()
		impulse_light.light_color=Color("ffb454")
		impulse_light.light_energy=0
		impulse_light.omni_range=3.4
		impulse_light.light_volumetric_fog_energy=.6
		camera.add_child(impulse_light)
		configure(opts)
		picture_at(1.0)

func warp(where: Vector3, heading: float, elevation:=0.) -> void:
	velocity=Vector3.ZERO
	position=where+Vector3.UP*.012
	yaw=heading
	pitch=elevation
	previous=position
	previous_eye=eye_height
	foot_jolt=0.
	landing=0.
	shove=Vector3.ZERO
	rebound=Vector2.ZERO
	kick=Vector2.ZERO
	speed=0.
	sprinting=false
	grounded=false
	busy=""
	action_time=0.
	charge=0.
	jumping=0.
	jump_buffer=0.
	aim=0.
	events.clear()
	reset_physics_interpolation()

func configure(opts: Dictionary) -> void:
	base_fov=clampf(opts.get("fov",71.),54.,90.)
	reduced=opts.get("reduce",false)
	quiet_flash=opts.get("photosafe",false)
	bob_strength=0. if reduced else float(opts.get("bob",.84))
	shake_scale=.06 if reduced else float(opts.get("shake",.88))
	if visual:
		camera.fov=base_fov
		light.shadow_enabled=opts.get("quality",2)>0

func eyes() -> Vector3:
	return position+Vector3.UP*eye_height

func current_basis() -> Basis:
	return Basis(Vector3.UP,yaw-kick.x)*Basis(Vector3.RIGHT,clampf(pitch+kick.y,-1.53,1.53))

func sight() -> Vector3:
	return -current_basis().z

func shoulder() -> Vector3:
	return eyes()+current_basis()*Vector3(.145,-.13,-.26)

func muzzle() -> Vector3:
	if not visual or not model: return shoulder()
	return camera.global_transform*model.muzzle()

func target_angles(to: Vector3) -> Vector2:
	var d:=(to-eyes()).normalized()
	return Vector2(atan2(-d.x,-d.z),asin(clampf(d.y,-1,1)))

func look_toward(to: Vector3) -> void:
	var rot:=target_angles(to)
	yaw=rot.x
	pitch=rot.y

func blocked_ceil() -> bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.transform=Transform3D(Basis.IDENTITY,position+Vector3.UP*(STANDING-RADIUS))
	q.shape=clearance
	q.collision_mask=1|4
	return not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func duck(value: bool) -> void:
	if value==crouch: return
	if not value and blocked_ceil():return
	crouch=value
	capsule.height=SEATED if value else STANDING
	shape.position.y=capsule.height*.5

func _spend(amount: float, cooldown:=.72) -> void:
	strength=maxf(0,strength-amount)
	regen_timer=maxf(regen_timer,cooldown)
	if strength<=0: recovering=true

func _walk(dt: float,c: InputFrame.Command) -> void:
	if riding:
		duck(false)
		eye_height=move_toward(eye_height,EYE,dt*4.1)
		strength=minf(100.,strength+dt*24.)
		grounded=true
		shove=Vector3.ZERO
		velocity=Vector3.ZERO
		speed=move_toward(speed,.0,dt*27.)
		sprinting=false
		return
	duck(c.down(InputFrame.CROUCH))
	eye_height=move_toward(eye_height,EYE_LOW if crouch else EYE,dt*3.71)
	var raw:=c.axes.limit_length()
	if busy=="use" and reach_pose=="valve":raw*=.06
	var face:=Basis(Vector3.UP,yaw)
	var wish:=face*Vector3(raw.x,0,-raw.y)
	var fast:=c.down(InputFrame.RUN) and raw.y>.32 and not crouch and not recovering
	if c.down(InputFrame.AIM) or c.down(InputFrame.FIRE) or fire_time<.27 or busy!="" or charge>.05:fast=false
	sprinting=fast and strength>0
	if sprinting: _spend(dt*(11.0 if gear.upgrades.has("fins") else 17.0))
	if regen_timer<=0:
		strength=minf(100.,strength+dt*24.)
		if strength>=25.: recovering=false
	var maxspeed: float=SPRINT if sprinting else (QUIET if crouch else WALK)
	if raw.y<0.: maxspeed*=1.+raw.y*.16
	if busy in ["heal","reload","scan","throw"]: maxspeed*=.78
	maxspeed*=motion_slow*lerpf(1.,.62,aim)
	var curvel:=Vector3(velocity.x,0,velocity.z)
	if shove.length_squared()>.001:curvel-=shove
	var factor:=(32.0 if grounded else 8.9) * accelerate
	if raw==Vector2.ZERO and grounded: factor=42.
	curvel=curvel.move_toward(wish*maxspeed,dt*factor)
	shove=shove.move_toward(Vector3.ZERO,dt*14.)
	velocity.x=curvel.x+shove.x
	velocity.z=curvel.z+shove.z
	if grounded: jumping=.11
	else: jumping=maxf(0,jumping-dt)
	if c.tap(InputFrame.JUMP): jump_buffer=.14
	else: jump_buffer=maxf(0,jump_buffer-dt)
	if jump_buffer>0 and jumping>0 and allows_jump and not crouch and strength>=10.0:
		velocity.y=5.83
		_spend(15.,.5)
		jumping=0.
		jump_buffer=0.
		grounded=false
		events.append(["jump"])
	else:
		velocity.y=maxf(velocity.y-GRAVITY*dt,-36.)
	var downspeed:=-velocity.y
	move_and_slide()
	var had_ground:=grounded
	grounded=is_on_floor()
	if grounded and not had_ground and downspeed>3.:
		foot_jolt=clampf(downspeed*.014,0.,.16)
		landing=1.
		events.append(["land",downspeed])
		if downspeed>12.:events.append(["fall",(downspeed-11.5)*6.])
	var delta:=position-previous
	var displacement:=Vector2(delta.x,delta.z).length()
	speed=lerpf(speed,displacement/maxf(.0001,dt),1.-exp(-dt*16.))
	walk_distance+=displacement
	gear.totals.distance+=displacement
	sprint_mix=move_toward(sprint_mix,1. if sprinting else 0.,dt*4.7)
	sideways=lerpf(sideways,raw.x,1-exp(-dt*11.))
	if grounded and displacement>.001:
		var stride:=1.96 if sprinting else (1.23 if crouch else 1.68)
		step_phase+=displacement/stride
		if step_phase>=1.:
			foot*=-1
			step_phase=fmod(step_phase,1.)
			events.append(["foot",foot,speed,crouch])
		lean=lerpf(lean,-raw.x*.015,1-exp(-11.*dt))
	else:
		lean=lerpf(lean,0.,1-exp(-12.*dt))

func _timers(dt: float) -> void:
	previous=position
	previous_eye=eye_height
	elapsed+=dt
	fire_time+=dt
	time_since_hit+=dt
	fire_delay=maxf(0,fire_delay-dt)
	scan_cd=maxf(0,scan_cd-dt)
	wary=maxf(0,wary-dt)
	heat_timer=maxf(0,heat_timer-dt)
	melee_cd=maxf(0,melee_cd-dt)
	command_lock=maxf(0,command_lock-dt)
	invisible_timer=maxf(0,invisible_timer-dt)
	regen_timer=maxf(0,regen_timer-dt)
	silence=maxf(0,silence-dt)
	pain=maxf(0,pain-dt*1.22)
	flash=maxf(0,flash-dt*17)
	shake=lerpf(shake,0,1.-exp(-8.*dt))
	foot_jolt=lerpf(foot_jolt,0.,1.-exp(-11.*dt))
	landing=lerpf(landing,0.,1.-exp(-8.*dt))
	rebound=rebound.lerp(Vector2.ZERO,1.-exp(-19.*dt))
	kick=kick.lerp(rebound,1.-exp(-15.*dt))
	if reduced: kick=kick.limit_length(.034)
	if time_since_hit>9. and gear.hp>0.:
		var threshold:float=[55.,26.,10.][gear.difficulty]
		if gear.hp<threshold: gear.hp=minf(threshold,gear.hp+dt*4.)
	recently_fired=false
	events.clear()

func action_phase() -> float:
	return clampf(action_time/maxf(.0001,duration),0,1)

func start(act: String,seconds: float, target:="") -> void:
	busy=act
	action_time=0.
	active_frame=false
	duration=seconds
	action_target=target
	charge=0.
	events.append(["act",act,seconds])

func using_device(pose:String,seconds:float,trigger:float,id:String,where:Vector3,normal:Vector3) -> void:
	reach_pose=pose
	take_at=trigger
	touched=where
	surface_normal=normal
	start("use",seconds,id)

func _finish(act: String) -> void:
	active_frame=true
	match act:
		"reload":
			var added:=gear.load_mag(gear.selected)
			if added>0: events.append(["loaded",added])
		"melee":
			events.append(["melee",eyes(),sight()])
			shake=maxf(shake,.2)
		"heal":
			var restoration:=gear.heal()
			if restoration>0: events.append(["healed",restoration])
		"scan":
			scan_cd=gear.scan_cd()
			gear.totals.scans+=1
			events.append(["scan",eyes()])
		"throw":
			if gear.lures>0:
				gear.lures-=1
				events.append(["throw",eyes(),sight()])
		"use": events.append(["use",action_target])

func _busy(dt: float,c: InputFrame.Command) -> void:
	if busy=="":return
	action_time+=dt
	var phase:=action_phase()
	if not active_frame:
		var peak:float={"reload":.66,"heal":.68,"scan":.24,"melee":.343,"use":take_at,"throw":.37}.get(busy,1.)
		if phase>=peak: _finish(busy)
	if phase>=1.:
		busy=""
	elif busy=="reload" and gear.mags[gear.selected]>0 and (c.tap(InputFrame.FIRE) or c.tap(InputFrame.BASH)):
		busy=""

func choose(index: int,force:=false) -> bool:
	if index<0 or index>=3 or not gear.guns[index] or (gear.selected==index and not force):return false
	last_choice=gear.selected
	gear.selected=index
	start("equip",.48)
	fire_delay=maxf(fire_delay,.29)
	aim=0.
	return true

func _shoot(dt: float,c: InputFrame.Command) -> void:
	var i:=gear.selected
	var cfg: Dictionary=Gear.SPEC[i]
	var trigger:=c.down(InputFrame.FIRE) or c.tap(InputFrame.FIRE)
	if not trigger:
		semi_held=false
		empty_lock=false
	if c.tap(InputFrame.LOAD) and gear.can_load(i):
		start("reload",cfg.load)
		return
	if charge>0 and not trigger:
		events.append(["cancel_charge"])
		charge=0.
	if fire_delay>.0001:return
	if gear.mags[i]<=0:
		if gear.can_load(i) and (trigger or fire_time>.23):
			start("reload",cfg.load)
		elif trigger and not empty_lock:
			empty_lock=true
			events.append(["dry",i])
		return
	if not trigger:return
	if i==2:
		if charge<=0.:
			events.append(["charge"])
		charge+=dt/gear.power_time()
		if charge<1.:return
	var err:float=cfg.err*lerpf(1.,.22 if i!=1 else .79,aim)
	if crouch: err*=.81
	if speed>1.: err*=1.+speed*.135*(1.-aim)
	if not grounded:err*=1.9
	if gear.upgrades.has("muzzle") and i==1:err*=.76
	gear.mags[i]-=1
	gear.totals.shots+=1
	fire_delay=60./float(cfg.rpm)
	fire_time=0.
	recently_fired=true
	events.append(["shot",i,eyes(),current_basis(),err])
	var rise:float=cfg.kick*lerpf(1.,.77,aim)
	rebound+=Vector2(rand.randf_range(-.52,.52),1.)*rise*1.95
	kick+=rebound*.32
	shake=maxf(shake,.176 if i==0 else .57)
	flash=1.
	charge=0.
	wary=3.2

func _actions(dt: float,c: InputFrame.Command) -> void:
	if c.tap(InputFrame.LIGHT):
		lamp_on=not lamp_on
		events.append(["light",lamp_on])
	if c.tap(InputFrame.PING):events.append(["ping"])
	if c.tap(InputFrame.RADIO): events.append(["radio"])
	if c.tap(InputFrame.INTERACT) and busy in ["","reload","equip"]: events.append(["interact"])
	if not allow_tools:
		charge=0.
		return
	if busy in ["","reload","equip"] and command_lock<=0:
		var index:=-1
		if c.tap(InputFrame.DRIVER): index=0
		if c.tap(InputFrame.BREACH): index=1
		if c.tap(InputFrame.LANCE):index=2
		if c.tap(InputFrame.NEXT):index=gear.cycle(1)
		if c.tap(InputFrame.PREV):index=gear.cycle(-1)
		if index>=0 and choose(index):return
		if c.tap(InputFrame.BASH) and melee_cd<=0.:
			start("melee",.56)
			melee_cd=.60
			return
		if c.tap(InputFrame.HEAL):
			if gear.kits>0 and gear.hp<gear.cap()-.01:
				start("heal",1.55)
				return
			events.append(["denied","防护服完好" if gear.kits>0 else "急救剂已用完"])
		if c.tap(InputFrame.SCAN):
			if scan_cd<=0:
				start("scan",.87)
				return
			events.append(["denied","声呐正在冷却  %.1f 秒"%scan_cd])
		if c.tap(InputFrame.DECOY):
			if gear.lures>0:
				start("throw",.67)
				return
			events.append(["denied","声诱饵已用完"])
	if busy=="" and command_lock<=0: _shoot(dt,c)

func tick(dt: float,c: InputFrame.Command) -> Array:
	_timers(dt)
	if gear.hp<=0:
		velocity=Vector3.ZERO
		eye_height=move_toward(eye_height,.46,dt*1.76)
		lean=move_toward(lean,1.,dt*.88)
		aim=0.
		return events
	yaw=wrapf(yaw-c.look.x,-PI,PI)
	pitch=clampf(pitch+c.look.y,-1.487,1.493)
	var target_sway:=(c.look/maxf(.005,dt)*.27).limit_length()
	sway=sway.lerp(target_sway,1-exp(-dt*12))
	_busy(dt,c)
	var wants_aim:=c.down(InputFrame.AIM) and busy=="" and allow_tools
	aim=move_toward(aim,1. if wants_aim else 0.,dt*(6.9 if wants_aim else 8.7))
	_walk(dt,c)
	_actions(dt,c)
	if visual:
		var q:=PhysicsRayQueryParameters3D.create(eyes(),eyes()+sight()*1.43,1|4)
		var ray:=get_world_3d().direct_space_state.intersect_ray(q)
		var room:=1.
		if not ray.is_empty():
			var dist:=eyes().distance_to(ray.position)
			room=clampf((dist-.045)/.93,.335,1.)
		weapon_space=move_toward(weapon_space,room,dt*(13. if room<weapon_space else 3.2))
	return events

func hurt(amount: float,from: Vector3,hazard:=false,bypass:=false) -> float:
	if gear.hp<=0 or invisible_timer>0: return 0.
	var actual:=gear.sustain(amount,hazard,bypass)
	var impulse:=(position-from).slide(Vector3.UP).normalized()
	if not hazard: shove+=impulse*minf(4.2,.1*actual)
	pain=minf(1.,pain+actual/25.)
	shake=maxf(shake,clampf(actual/28.,.2,1.))
	time_since_hit=0.
	shake_sign=signf(impulse.dot(Basis(Vector3.UP,yaw).x))
	if gear.hp<=0:
		gear.totals.deaths+=1
		charge=0.
	return actual

func picture_at(alpha: float, prediction:=Vector2.ZERO) -> void:
	if not camera: return
	var phase:=(step_phase+float(foot>0))*PI
	var amount:=clampf(speed/WALK,0.,1.3)*bob_strength*(1.-aim*.72)
	var oscillation:=sin(phase*2.24+elapsed*.5)
	var local:=Vector3(sin(phase)*.020,cos(phase*2.)*.014-.007,0.)*amount
	local.y+=lerpf(previous_eye,eye_height,alpha)-foot_jolt*bob_strength
	var cam_pos:=previous.lerp(position,alpha)+Basis(Vector3.UP,yaw)*local
	var cam_yaw:=yaw-kick.x-prediction.x
	var tilt:=pitch+kick.y+prediction.y
	var roll:=lean*bob_strength + .0035*oscillation*amount
	var s:=shake*shake_scale
	cam_yaw+=sin(elapsed*51.)*.005*s
	tilt+=cos(elapsed*62.)*.009*s - landing*.012*bob_strength
	roll+=sin(elapsed*21.)*.016*s+pain*.026*shake_sign*shake_scale
	if gear.hp<=0: roll=lean
	camera.global_transform=Transform3D(Basis(Vector3.UP,cam_yaw)*Basis(Vector3.RIGHT,clampf(tilt,-1.535,1.535))*Basis(Vector3.BACK,roll),cam_pos)
	# Keep the physical wheel centered during a twist. Never move the capsule,
	# rotate the player, lock their aim or change the saved view direction.
	var grip:=0.
	if busy=="use" and reach_pose=="valve" and not reduced:
		var fraction:=action_phase()
		var to_hub:=touched-cam_pos
		var facing:=-camera.global_basis.z
		var h:=to_hub.length()
		grip=smoothstep(.0,.236,fraction)*(1.-smoothstep(.793,1.,fraction))
		grip*=smoothstep(.51,.91,to_hub.normalized().dot(facing))*smoothstep(.19,.56,h)
		if grip>0.001:
			var preferred:=(surface_normal*.90+Vector3.UP*.184+Vector3.RIGHT*.0)*.888
			var goal:=touched+preferred
			var advance:=(goal-cam_pos).limit_length(.387)
			advance=advance.normalized()*minf(advance.length(),maxf(0.,h-.623))
			var eye:=cam_pos+advance*grip
			var toward:=eye.direction_to(touched)
			var pivot:=camera.global_basis.slerp(Basis.looking_at(toward,Vector3.UP),grip*.856)
			camera.global_transform=Transform3D(pivot,eye)
	var ads_fov:float=[53.,57.,43.][gear.selected]
	camera.fov=lerpf(base_fov,ads_fov*base_fov/71.,smoothstep(0.,1.,aim))+sprint_mix*4.0*bob_strength
	light.visible=lamp_on
	halo.visible=lamp_on
	var state:="idle"
	var action:=fmod(elapsed,1.)
	if busy!="":
		state=reach_pose if busy=="use" else busy
		action=action_phase()
	elif fire_time<[.164,.637,.583][gear.selected]:
		state="fire"
		action=clampf(fire_time/float([.164,.637,.583][gear.selected]),0,1)
	elif speed>.12 and grounded:
		state="sprint" if sprinting else "walk"
		action=fmod((step_phase+float(foot>0))*.5,1.)
	model.visible=gear.hp>0 and not manual_override and allow_tools
	model.scale=Vector3.ONE*minf(.985,weapon_space)*scale_view
	model.pose(Gear.TOOLS[gear.selected],state,action,elapsed,{
		"ads":smoothstep(0.,1.,aim) if not state in ["reload","heal","scan","equip"] else 0.,
		"sprint_mix":sprint_mix,"stride_phase":fmod((step_phase+float(foot>0))*.5,1.),
		"fatigue":1.-clampf(strength/100.,0.,1.),
		"speed":speed,"sway":sway,"ammo":gear.mags[gear.selected],"max_ammo":gear.magazine(gear.selected),
		"charge":charge,"recoil":flash,"light":lamp_on,"reduced":reduced,"fov":camera.fov,
		"valve_hub":camera.to_local(touched) if state=="valve" else Vector3.ZERO
	})
	impulse_light.position=model.muzzle()
	impulse_light.light_color=Color("73dfff") if gear.selected==2 else Color("ffb969")
	impulse_light.light_energy=(flash*flash*(1. if gear.selected==0 else 2.65)+charge*.29)*(.04 if quiet_flash else (.16 if reduced else 1.))
	impulse_light.visible=impulse_light.light_energy>.004

func state_data() -> Dictionary:
	return {"pos":[position.x,position.y,position.z],"yaw":yaw,"pitch":pitch,"lamp":lamp_on,"duck":crouch,
		"cd":scan_cd,"strength":strength,"time":elapsed,"seed":str(rand.state)}

func restore(data: Dictionary) -> void:
	var pos: Array=data.pos
	# A serialized pose already has the floor clearance from the spawn.
	warp(Vector3(pos[0],pos[1],pos[2])-Vector3.UP*.012,float(data.yaw),float(data.pitch))
	lamp_on=data.get("lamp",false)
	scan_cd=data.get("cd",0.)
	strength=data.get("strength",100.)
	elapsed=data.get("time",0.)
	if data.has("seed"):rand.state=int(data.seed)
	if data.get("duck",false):
		duck(true)
		eye_height=EYE_LOW
		previous_eye=eye_height
	invisible_timer=.6
