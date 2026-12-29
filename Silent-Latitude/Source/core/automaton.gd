extends CharacterBody3D
## Autonomous machinery. Patrol, investigate noise, identify a target, commit to
## an attack, recover. None of the ranged tools redirects after release.
const Rig=preload("res://assets/machines/rig.gd")
const Aux=preload("res://assets/machines/aux_rig.gd")
const Plan=preload("res://world/plan.gd")
const Diver=preload("diver.gd")
const NAMES:={"spider":"MK-2  检修机","wisp":"HX  探照蜂","sentry":"P-9  封锁器","loader":"TL-6  装卸机","boss":"A-91  深底回收台","cutter":"CX-3  开槽机","bulwark":"RT-4  除冰铲车","condor":"CV-9  空中救援机"}
const SIZES:={
	"spider":[.355,.77,.43,.092,Vector3(0,.548,-.337),Vector3(0,.42,-.53)],
	"wisp":[.364,.61,.34,.105,Vector3(0,.21,-.365),Vector3(0,.17,-.4)],
	"sentry":[.492,1.51,1.21,.114,Vector3(0,1.26,-.27),Vector3(.0,1.048,-.738)],
	"loader":[.641,2.32,1.59,.145,Vector3(0,1.79,-.44),Vector3(-.644,.816,-.833)],
	"cutter":[.355,.59,.397,.087,Vector3(0,.349,-.35),Vector3(0,.113,-.638)],
	"bulwark":[.869,1.66,1.264,.183,Vector3(0,1.214,-.482),Vector3(0,.872,-.694)],
	"condor":[.843,1.524,.916,.194,Vector3(0,.929,-.964),Vector3(0,.66,-1.024)],
	"boss":[1.564,3.71,2.31,.40,Vector3(0,2.53,-1.11),Vector3(0,1.85,-1.49)]
}
const STATS:={
	# durability, speed, reaction, stagger resistance, yaw speed, vision, field cosine
	"spider":[58.,3.1,.66,48.,4.6,17.0,.40],
	"wisp":[55.,3.42,.57,38.,5.2,22.0,.29],
	"sentry":[133.,0.,.72,80.,2.32,27.0,.38],
	"loader":[245.,2.14,.83,123.,2.73,21.0,.36],
	"cutter":[74.,4.54,.39,44.,6.261,20.0,.53],
	"bulwark":[326.,1.63,.67,157.,1.721,26.,.414],
	"condor":[248.,3.312,.615,132.,3.752,28.,.223],
	"boss":[1760.,2.69,.32,432.,1.79,34.0,-.80]
}
const MOVESET:={
	"spider":[{"distance":1.89,"wind":.416,"action":.27,"recover":.58,"wait":.36,"damage":11.,"mode":"claw","variant":0}],
	"wisp":[{"distance":14.0,"wind":.78,"action":.23,"recover":.65,"wait":.58,"damage":9.,"mode":"arc","variant":1}],
	"sentry":[{"distance":24.0,"wind":.96,"action":.35,"recover":.54,"wait":.66,"damage":9.,"mode":"stream","variant":1}],
	"loader":[{"distance":2.65,"wind":.63,"action":.53,"recover":.82,"wait":.38,"damage":23.,"mode":"lunge","variant":0},
		{"distance":17.5,"wind":1.14,"action":.36,"recover":1.11,"wait":1.29,"damage":21.,"mode":"harpoon","variant":1},
		{"distance":3.86,"wind":1.04,"action":.47,"recover":1.23,"wait":.65,"damage":29.,"mode":"hammer","variant":2}],
	"cutter":[{"distance":2.95,"wind":.49,"action":.36,"recover":.539,"wait":.37,"damage":17.,"mode":"saw","variant":0}],
	"bulwark":[{"distance":3.18,"wind":.749,"action":.52,"recover":1.081,"wait":.612,"damage":24.,"mode":"plough","variant":0},
		{"distance":19.71,"wind":1.08,"action":.633,"recover":1.284,"wait":1.124,"damage":11.,"mode":"stream","variant":1},
		{"distance":5.6,"wind":1.22,"action":.751,"recover":1.322,"wait":.79,"damage":22.,"mode":"quake","variant":2}],
	"condor":[{"distance":21.75,"wind":.923,"action":.743,"recover":.771,"wait":1.01,"damage":22.,"mode":"lob","variant":0},
		{"distance":22.41,"wind":.912,"action":1.024,"recover":1.15,"wait":.673,"damage":11.,"mode":"tether","variant":1},
		{"distance":20.32,"wind":1.128,"action":.617,"recover":.931,"wait":1.132,"damage":14.,"mode":"fan","variant":2}],
	"boss":[{"distance":4.75,"wind":.86,"action":.6,"recover":.85,"wait":.52,"damage":33.,"mode":"sweep","variant":0},
		{"distance":33.0,"wind":1.28,"action":.58,"recover":1.48,"wait":.68,"damage":15.,"mode":"fan","variant":1},
		{"distance":18.0,"wind":1.44,"action":.57,"recover":1.45,"wait":.92,"damage":28.,"mode":"quake","variant":2},
		{"distance":33.0,"wind":1.46,"action":.75,"recover":1.64,"wait":.70,"damage":28.,"mode":"lob","variant":1}]
}
var owner_id:=""
var kind:=""
var spec:Dictionary
var actor:Rig
var arena
var player:Diver
var serial:=0
var hp:=0.
var max_hp:=0.
var armour:=1.
var nav_wait:=0.
var route:=PackedVector3Array()
var path_step:=0
var route_i:=0
var route_hold:=0.
var goal:=Vector3.ZERO
var patrol:=PackedVector3Array()
var stride:=0.
var stiffness:=0.
var stagger:=0.
var invulnerable:=false
var mark:=0.
var perception:=0.
var see:=false
var last_seen:=Vector3.ZERO
var attention:=0.
var hear_time:=0.
var distraction:=0.
var memory:=0.
var state:="idle"
var duration:=0.
var age:=0.
var pace:=0.
var old_pos:=Vector3.ZERO
var heading:=0.
var aim_pitch:=0.
var target:=Vector3.ZERO
var attack:Dictionary
var sequence:=0
var attack_cd:=0.
var last_shot:=0.
var hurt_timer:=0.
var immobilized:=0.
var blink:=0.
var push:=Vector3.ZERO
var ascending:=false
var escalated:=0
var fov_mod:=1.
var hovering:=0.
var origin_y:=0.
var death_floor:=0.
var speed_factor:=1.
var aggressive:=false
var elite:=false
var counter:=0
var enabled:=true
var blinded:=0.
var all_clear:=0.
var color_id:=""
var route_rev:=-1
var timer:=0.
var dormant:=false
var heading_jitter:=0.
var reorient:=0.
var clash:=0.
var home:=Vector3.ZERO
var min_dist:=INF
var path_age:=0.
var variant:=0
var last_lure:=-1
var hit_ticks:=0
var hazard:=""
var suspended:=false
var added:=false
var random:=RandomNumberGenerator.new()
var drive_length:=1.
var restrained:=false
var beacons:Array[SpotLight3D]=[]
var tether_time:=0.
var shield_contacts:=0
var ward:=0.
var death_pictured:=false

func setup(data:Dictionary, director, id:int, picture:bool) -> void:
	arena=director
	player=arena.player
	serial=id
	spec=data
	random.seed=277+id*11775+arena.station.plan.index*712
	kind=data.kind
	drive_length=float(Aux.AUX_STRIDES[kind]) if kind in Aux.AUX_STRIDES else float(Rig.STRIDES[kind])
	owner_id=data.get("key","")
	if owner_id=="":owner_id="unit_%d"%id
	home=data.p
	origin_y=home.y
	position=home
	heading=Plan.yaw_facing(-data.dir)
	elite=spec.get("grade",0)>0
	max_hp=roundf(STATS[kind][0]*float(spec.get("hp",1.))*(1.38 if elite else 1.)*float([.82,1.,1.12][player.gear.difficulty]))
	hp=max_hp
	armour=spec.get("armour",1.)
	speed_factor=spec.get("speed",1.)
	if elite:speed_factor*=1.11
	aggressive=spec.get("hunt",false)
	dormant=spec.get("sleep",false)
	if aggressive:
		memory=15.
		perception=1.
		last_seen=player.position
	for point in data.route:
		if point is Vector3:patrol.append(point)
		else:patrol.append(arena.station.plan.point_at(point.x,point.y))
	goal=position
	var shape:=CollisionShape3D.new()
	var cylinder:=CylinderShape3D.new()
	cylinder.radius=SIZES[kind][0]
	cylinder.height=SIZES[kind][1]
	shape.position=Vector3.UP*cylinder.height*.5
	shape.shape=cylinder
	collision_layer=4
	collision_mask=1|2|4
	floor_stop_on_slope=true
	floor_constant_speed=true
	floor_snap_length=.34
	safe_margin=.005
	max_slides=5
	if kind in ["wisp","condor"]:
		hovering=1.40 if kind=="wisp" else 2.094
		position.y+=hovering
		motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	add_child(shape)
	old_pos=position
	if picture:
		actor=Aux.new() if kind in Aux.AUX_STRIDES else Rig.new()
		add_child(actor)
		actor.setup(kind)
		if kind=="condor" and arena.station.detail>0:
			for s in [-1,1]:
				var lamp:=SpotLight3D.new()
				actor.add_child(lamp)
				lamp.light_color=Color("ffd19a")
				lamp.spot_angle=23.5
				lamp.spot_angle_attenuation=2.09
				lamp.spot_range=17.4
				lamp.light_energy=7.52
				lamp.light_volumetric_fog_energy=1.56
				lamp.light_size=.074
				lamp.shadow_enabled=false
				lamp.distance_fade_enabled=true
				lamp.distance_fade_begin=25.
				lamp.distance_fade_length=8.
				beacons.append(lamp)
		var paint:String=data.get("paint","")
		if elite and paint=="": paint="76291c"
		if not paint.is_empty():actor.set_livery(Color(paint))
		actor.rotation.y=heading
		pose(1.)
	attention=random.randf_range(.01,.14)
	attack_cd=.6+random.randf_range(.0,.48)
	timer=random.randf()*4.
	heading_jitter=random.randf_range(-1.,1.)
	added=true

func forward() -> Vector3:
	return Vector3(-sin(heading),0,-cos(heading))

func sensor() -> Vector3:
	return position+Vector3.UP*float(SIZES[kind][2])

func centre() -> Vector3:
	return position+Vector3.UP*float(SIZES[kind][1])*.55

func optical(physical:=true) -> Vector3:
	if not physical and actor:return actor.global_transform*actor.weakspot()
	return position+Basis(Vector3.UP,heading)*SIZES[kind][4]

func muzzle(physical:=true) -> Vector3:
	if not physical and actor:return actor.global_transform*actor.muzzle()
	return position+Basis(Vector3.UP,heading)*SIZES[kind][5]

func _swap(label:String,secs:=0.) -> void:
	state=label
	age=0.
	duration=secs

func fraction() -> float:
	if duration<=0: return 0.
	return clampf(age/duration,0.,1.)

func _acquire(p:Vector3,hold:=6.8) -> void:
	var ready:=memory<=0. and not dormant
	perception=1.
	memory=maxf(memory,hold)
	last_seen=p
	dormant=false
	distraction=0.
	if ready:
		attack_cd=maxf(attack_cd,.28)
		arena.announce(self,"notice")

func investigate(p:Vector3,gain:float,siren:=false,lure:=-1) -> void:
	if hp<=0. or not enabled or suspended: return
	if dormant and not siren and gain<.86:return
	dormant=false
	if lure>=0 and last_lure==lure:return
	if lure>=0 and kind!="boss":
		last_lure=lure
		memory=0.
		distraction=4.1
		perception=.46
		hear_time=5.
		last_seen=p
		if state=="windup":_swap("recover",.50)
		nav_wait=.0
		return
	if memory>0. and see and not siren: return
	if siren:
		_acquire(p)
		return
	if distraction>.0 or (memory>0 and gain<.75):return
	if hear_time<=0. and memory<=0.:arena.announce(self,"heard")
	last_seen=p
	perception=minf(.86,perception+gain*.58)
	hear_time=maxf(hear_time,4.2*gain+1.6)
	nav_wait=.0

func _check(dt:float,dist:float) -> void:
	attention-=dt
	if attention>0.:return
	var period:=.096 if dist<13. else (.162 if dist<26. else .47)
	attention=period+random.randf_range(0.,.019)
	if dormant or blinded>0. or player.gear.hp<=0. or player.invisible_timer>.0:
		see=false
		return
	var p:=player.eyes()-Vector3.UP*.135
	var direction:=sensor().direction_to(p)
	var cosine:=direction.dot(forward())
	var sight:float=STATS[kind][5]
	if player.crouch and not player.lamp_on and player.wary<=0: sight*=.69
	if player.lamp_on or memory>0.:sight*=1.27
	var in_cone:bool=cosine>float(STATS[kind][6]) or dist<2.05 or memory>0.0 or aggressive
	see=in_cone and dist<sight and arena.line(sensor(),p)
	if see and distraction<=0. and (dist<10 or kind=="boss" or absf(position.y-player.position.y)<4.1):
		var amount:=attention*clampf(2.-dist/sight*1.57,.47,2.)/float(STATS[kind][2])
		if player.crouch and not player.lamp_on and memory<=0. and dist>3.: amount*=.48
		if player.sprinting or player.lamp_on: amount*=1.35
		perception=minf(1.,perception+amount)
		if perception>=1. or dist<1.86: _acquire(player.position)
		elif perception>.35:
			last_seen=player.position
			hear_time=1.3
	else:
		if memory<=0.:perception=maxf(0.,perception-attention*.43)
		elif memory>0.:perception=maxf(perception,.86)
	if aggressive and memory<=0. and distraction<=0.:
		_acquire(player.position,8.)

func _turn(p:Vector3,dt:float,weight:=1.) -> void:
	var d:=p-position
	if Vector2(d.x,d.z).length_squared()<.01:return
	var rate:float=STATS[kind][4]*weight
	heading=rotate_toward(heading,atan2(-d.x,-d.z),dt*rate)
	var dir:=sensor().direction_to(p+Vector3.UP*1.08)
	aim_pitch=move_toward(aim_pitch,clampf(asin(clampf(dir.y,-1.,1.)),-.74,.74),dt*3.2)

func _navigate(p:Vector3,dt:float) -> Vector3:
	var flat:=(p-position).slide(Vector3.UP)
	if flat.length_squared()<.15:return Vector3.ZERO
	if (see and memory>0. and not distraction>0 and absf(p.y-position.y)<2.5) or (kind=="boss" and flat.length_squared()<18.):
		var move:=flat.normalized()
		if not test_move(global_transform,move*minf(.92,flat.length())): return move
	nav_wait-=dt
	if nav_wait<=0. or route_rev!=arena.network.revision or p.distance_squared_to(goal)>4.:
		goal=p
		route_rev=arena.network.revision
		nav_wait=random.randf_range(.38,.57)
		route=arena.network.route(position,p,true,true)
		path_step=0
		if route.size()>1: path_step=1
	while path_step<route.size():
		var remaining:=(route[path_step]-position).slide(Vector3.UP)
		if remaining.length_squared()>.15:
			return remaining.normalized()
		path_step+=1
	if flat.length_squared()<3.0: return flat.normalized()
	return Vector3.ZERO

func _patrol(dt:float) -> Vector3:
	if memory>0. or hear_time>0. or distraction>0.:
		return last_seen
	if patrol.size():
		var p:=patrol[route_i%patrol.size()]
		if (position-p).slide(Vector3.UP).length()<.86:
			route_hold+=dt
			if route_hold>1.6:
				route_i=posmod(route_i+1,patrol.size())
				route_hold=0.
			else: return position
		return patrol[route_i]
	return home

func aperture() -> float:
	match state:
		"windup":return smoothstep(.04,.754,fraction())
		"attack","stun":return 1.
		"recover":return 1.-smoothstep(.168,.941,fraction())
	return 0.

# Analytic shield planes in the same rig frame in both simulation modes.
# Radius accounts for a fastener's shank crossing the central seam.
func shield_distance(local:Vector3,direction:Vector3) -> float:
	if kind!="bulwark":return INF
	var open:=aperture()
	var twist:=open*(1.93+(.086 if variant==2 else 0.)+(.095 if state=="stun" else 0.))
	var closest:=INF
	var size:=Aux.SHIELD_SIZE+Vector3(.04,.031,.022)
	var box:=AABB(-size*.5,size)
	for side in [-1.,1.]:
		var hinge:=Vector3(.66*side,1.145,-.606)
		var arm:=Basis(Vector3.UP,-twist*side)
		var mid:=hinge+arm*Vector3(-.331*side,0.,-.032)
		var inverse:=arm.transposed()
		var origin:=inverse*(local-mid)
		var contact=box.intersects_ray(origin,inverse*direction)
		if contact!=null:closest=minf(closest,origin.distance_to(contact))
	return closest

func _select(dist:float) -> Dictionary:
	var i:=0
	if kind=="bulwark":
		if dist<3.18 and sequence%3!=2:i=0
		elif dist<=5.61:i=2
		else:i=1
	if kind=="condor":
		if sequence%3==0:i=1
		elif sequence%3==2:i=0
		else:i=2
	if kind=="loader":
		if dist>3.4: i=1
		elif dist>2.38 or sequence%3==2:i=2
	if kind=="boss":
		if dist<4.05 and sequence%3!=2:i=0
		elif sequence%3==2 and dist<16.:i=2
		elif sequence%4==1 or escalated>=1 and sequence%2==0:i=3
		else:i=1
	var pattern:Dictionary=MOVESET[kind][i]
	if dist>pattern.distance:return {}
	return pattern

func _ready_attack(dist:float,dt:float) -> bool:
	if not see or memory<=0 or attack_cd>0. or distraction>0.: return false
	if player.gear.hp<=0 or player.invisible_timer>0:return false
	var dir:=(player.position-position).slide(Vector3.UP).normalized()
	if dir.dot(forward())<.78 and dist>1.1: return false
	attack=_select(dist)
	if attack.is_empty():return false
	var delay:float=attack.wind/speed_factor
	if elite:delay*=.91
	if escalated>0:delay*=.89
	if player.gear.difficulty==0:delay*=1.20
	_swap("windup",maxf(.29,delay))
	variant=attack.variant
	target=player.eyes()-Vector3.UP*.41
	arena.announce(self,"wind")
	return true

func _commit(dt:float) -> Vector3:
	var dir:=Vector3.ZERO
	if state=="windup":
		if fraction()<.68 and see:
			target=player.eyes()-Vector3.UP*.37
			if kind in ["wisp","boss","sentry"]:target+=player.velocity.slide(Vector3.UP)*.12
			_turn(target-Vector3.UP*.95,dt,.75)
		if age>=duration:
			_swap("attack",attack.action)
			last_shot=.0
			hit_ticks=0
			sequence+=1
			arena.announce(self,"fire")
			restrained=false
			if attack.mode in ["claw","lunge"]:push+=forward()*4.5
			if attack.mode=="saw":push+=forward()*6.63
			if attack.mode=="plough":push+=forward()*6.038
	elif state=="attack":
		var shot_at:float=.30 if variant!=1 else .116
		if attack.mode=="tether":shot_at=.339
		var shots:int=(3 if attack.mode=="stream" else 1)
		if fraction()>=shot_at+hit_ticks*.31 and hit_ticks<shots:
			hit_ticks+=1
			arena.release(self,attack,target,hit_ticks)
		if age>=duration:
			_swap("recover",attack.recover)
			attack_cd=(float(attack.wait)+float(attack.recover))/speed_factor
	elif age>=duration: _swap("idle")
	return dir

func _choose_motion(dt:float,dist:float) -> Vector3:
	if immobilized>0. or dormant:return Vector3.ZERO
	if state in ["attack","recover","windup","stun"]:
		return _commit(dt)
	var dest:=_patrol(dt)
	var focus:=memory>0. or hear_time>0.
	var gap:=(dest-position).slide(Vector3.UP).length()
	var wish:=Vector3.ZERO
	if kind!="sentry" and gap>(1.12 if focus else .73):
		wish=_navigate(dest,dt)
	if focus and see and memory>0.:
		_turn(dest,dt)
		if _ready_attack(dist,dt): return Vector3.ZERO
		if kind=="condor":
			var crosswind:=forward().cross(Vector3.UP)
			var side_speed:=cos(timer*1.15+serial*.238)
			if dist<6.29:wish=(-forward()*.68+crosswind*side_speed).normalized()
			elif dist<12.79:wish=crosswind*side_speed*.729
		if kind=="bulwark" and dist<2.42:wish=Vector3.ZERO
		if kind=="wisp":
			var side:=forward().cross(Vector3.UP)*sin(timer*1.73+serial*.72)
			if dist<5.2: wish=(-forward()*.9+side*.45).normalized()
			elif dist<10.9: wish=side*.7
		if kind=="loader" and dist<2.2 or kind=="spider" and dist<1.39 or kind=="boss" and dist<3.6:
			wish=Vector3.ZERO
	elif wish.length_squared()>.1:_turn(position+wish*5.,dt)
	elif focus and gap>1.:_turn(dest,dt)
	else:
		var origin:float=Plan.yaw_facing(-spec.dir)
		heading=rotate_toward(heading,origin+sin(timer*.66+heading_jitter)*.52,dt*.54)
		aim_pitch=lerpf(aim_pitch,0.,1.-exp(-dt*5))
	if not focus:wish*=.42
	elif memory<=0 and distraction<=0.:wish*=.72
	var correction:=Vector3.ZERO
	if wish.length_squared()>.01 and kind!="boss":
		for other in arena.units:
			if other==self or not other.enabled or other.hp<=0. or absf(position.y-other.position.y)>1.8:continue
			var delta:Vector3=(position-other.position).slide(Vector3.UP)
			if delta.length_squared()>4.4: continue
			var gap_min:float=SIZES[kind][0]+SIZES[other.kind][0]+.16
			var length:=delta.length()
			if length<gap_min and length>.002: correction+=delta.normalized()*(gap_min-length)*2.92
	wish=(wish+correction).limit_length()
	if state=="idle" and wish.length_squared()>.05:_swap("move")
	if state=="move" and wish.length_squared()<.01: _swap("idle")
	return wish*float(STATS[kind][1])*speed_factor

func _move(dt:float,wanted:Vector3) -> void:
	old_pos=position
	velocity.x=move_toward(velocity.x,wanted.x+push.x,dt*22.)
	velocity.z=move_toward(velocity.z,wanted.z+push.z,dt*22.)
	if kind=="sentry": velocity=Vector3.ZERO
	push=push.move_toward(Vector3.ZERO,dt*15.)
	if kind in ["wisp","condor"]:
		var tile:=Plan.cell_of(position)
		var floor_y:float=origin_y
		if arena.station.plan.cells.has(tile):floor_y=arena.station.plan.point_at(position.x*.25,position.z*.25).y
		var rise:=1.44+sin(timer*2.1+serial*.39)*.114
		if kind=="condor":
			rise=2.146+sin(timer*1.916+.718)*.161
			if arena.station.plan.cells.has(tile):
				var info:Dictionary=arena.station.plan.cells[tile]
				if info.open or float(info.height)>6.:rise+=.72
				elif not info.open:rise=minf(1.763,rise)
		if state=="stun":rise=.24
		velocity.y=clampf((floor_y+rise-position.y)*4.,-3.5,3.5)
	else:velocity.y=maxf(-23.,velocity.y-19.5*dt)
	move_and_slide()
	var moved:=(position-old_pos).slide(Vector3.UP).length()
	pace=lerpf(pace,moved/dt,1.-exp(-dt*14.))
	stride=fmod(stride+moved/drive_length,1.)
	if moved<.005 and wanted.length_squared()>1.:
		path_age+=dt
		if path_age>.42:
			nav_wait=0.
			path_age=.0
	else:path_age=0.

func tick(dt:float) -> void:
	if not enabled or suspended:return
	timer+=dt
	age+=dt
	blink=maxf(.0,blink-dt*9.)
	hurt_timer=maxf(0.,hurt_timer-dt)
	mark=maxf(0.,mark-dt)
	ward=maxf(0.,ward-dt)
	if tether_time>0.:
		tether_time=maxf(.0,tether_time-dt)
		if hp>0. and state=="attack" and restrained and arena.line(muzzle(),player.eyes()):
			var n:=player.position.direction_to(position).slide(Vector3.UP)
			player.shove=(player.shove+n*dt*24.6).limit_length(4.79)
		else:
			restrained=false
			tether_time=.0
	blinded=maxf(0.,blinded-dt)
	if hp<=0.:
		if hovering>0. and position.y>death_floor+.008:
			old_pos=position
			position.y=maxf(death_floor,position.y-dt*(age*16.+.6))
		else: old_pos=position
		return
	attack_cd=maxf(.0,attack_cd-dt)
	if hurt_timer<=0.:stagger=maxf(0.,stagger-dt*34.)
	hear_time=maxf(0.,hear_time-dt)
	distraction=maxf(0.,distraction-dt)
	memory=maxf(0.,memory-dt)
	immobilized=maxf(0.,immobilized-dt)
	var dist:=position.distance_to(player.position)
	if dist>48. and memory<=0. and hear_time<=0. and not aggressive and state in ["idle","move"] and not patrol.size():
		old_pos=position
		return
	_check(dt,dist)
	var motion:=_choose_motion(dt,dist)
	_move(dt,motion)

func strike(damage:float,force:float,weak:bool,impulse:Vector3) -> float:
	if invulnerable or hp<=0. or not enabled:return 0.
	var power:=damage*(1. if weak or state=="stun" else armour)
	if kind=="bulwark" and not weak:power*=.79
	if kind=="boss" and not weak:power*=.73
	if kind in ["sentry","loader"] and not weak:power*=.88
	var loss:=minf(hp,power)
	hp-=loss
	blink=1.
	hurt_timer=.48
	stagger+=force*(1.49 if weak else 1.)
	blinded=0.
	if hp<=0:
		_swap("death",1.55 if kind=="boss" else .85)
		hp=0.
		collision_layer=0
		collision_mask=0
		var base:Vector3=arena.station.plan.point_at(position.x*.25,position.z*.25)
		death_floor=base.y
		memory=0.
		arena.down(self,weak)
	else:
		_acquire(player.position)
		if kind=="boss":
			var next:=2 if hp<max_hp*.29 else (1 if hp<max_hp*.66 else 0)
			if next>escalated:
				escalated=next
				speed_factor+=.16
				arena.announce(self,"escalate")
				stagger+=100.
		if state!="stun" and stagger>=float(STATS[kind][3])*(1.38 if elite else 1.):
			_swap("stun",1.6 if kind=="boss" else .83)
			stagger=.0
			attack_cd=.96
			arena.announce(self,"stunned")
			push+=impulse.slide(Vector3.UP)*(.82 if kind=="loader" else 1.58)
	return loss

func pose(alpha:float) -> void:
	if not actor:return
	actor.visible=enabled and not suspended
	if not enabled or suspended:return
	if state=="death" and age>duration+1.0 and death_pictured:return
	if state=="death" and age>=duration:death_pictured=true
	var delta:=position.distance_squared_to(player.position)
	if delta>2025. and state!="death" and kind!="boss":
		actor.position=Vector3.ZERO
		return
	actor.position=old_pos.lerp(position,alpha)-position
	actor.rotation.y=heading
	var phase:=fraction()
	if state=="move":phase=stride
	if state=="idle":phase=fmod(timer*.39,1.)
	var options:={"flash":blink,"variant":variant,"aim_pitch":aim_pitch,
		"alert":memory>.0,"enraged":escalated>0 or elite,"speed":pace}
	if kind=="condor":
		options.tether_target=Basis(Vector3.UP,-heading)*(target-position)
		if restrained and tether_time>.0:options.tether_target=Basis(Vector3.UP,-heading)*(player.eyes()-Vector3.UP*.42-position)
		options.tether=state=="attack" and attack.get("mode","")=="tether"
	actor.pose(state,phase,pace,timer,options)
	if beacons.size():
		for j in beacons.size():
			var lamp:=beacons[j]
			lamp.visible=hp>0. and state!="stun" and not dormant
			if lamp.visible:
				lamp.transform=(actor as Aux).searchlight_transform(-1 if j==0 else 1)
				lamp.light_energy=8.6 if memory<=0. else 13.8

func pack() -> Dictionary:
	return {"id":owner_id,"p":[position.x,position.y,position.z],"hp":hp,"yaw":heading,"phase":escalated,
		"on":enabled,"asleep":dormant,"seq":sequence,"cd":attack_cd,"mem":memory,"next":route_i,
		"mark":mark,"last":[last_seen.x,last_seen.y,last_seen.z],
		"suspicion":perception,"lure":last_lure,"distracted":distraction,"hearing":hear_time}

func unpack(data:Dictionary) -> void:
	enabled=data.get("on",true)
	dormant=data.get("asleep",false)
	hp=data.get("hp",max_hp)
	var v:Array=data.p
	position=Vector3(v[0],v[1],v[2])
	old_pos=position
	heading=data.get("yaw",heading)
	escalated=int(data.get("phase",0))
	speed_factor+=.16*escalated
	sequence=int(data.get("seq",0))
	attack_cd=maxf(.95,data.get("cd",.95))
	memory=data.get("mem",0.)
	route_i=int(data.get("next",0))
	mark=data.get("mark",0.)
	perception=clampf(float(data.get("suspicion",.0)),.0,1.)
	last_lure=int(data.get("lure",-1))
	distraction=float(data.get("distracted",.0))
	hear_time=float(data.get("hearing",.0))
	v=data.get("last",data.p)
	last_seen=Vector3(v[0],v[1],v[2])
	if hp<=0.:
		_swap("death",.85)
		age=.85
		death_floor=arena.station.plan.point_at(position.x*.25,position.z*.25).y
		if hovering>0.:position.y=death_floor
		old_pos=position
	if not enabled or hp<=0.:
		collision_layer=0
		collision_mask=0
	else:
		# The station deactivates reserve teams while constructing the scene.
		# Reactivate their collision without overriding the saved awareness.
		collision_layer=4
		collision_mask=1|2|4
	pose(1.)
