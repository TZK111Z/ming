extends Node3D
## Ballistics, perception, damage and encounter supervision. Visual effects and
## sounds subscribe to events, so the headless simulation has the same outcomes.
const Plan=preload("res://world/plan.gd")
const Sector=preload("res://world/sector.gd")
const Nav=preload("res://world/navigation.gd")
const Diver=preload("diver.gd")
const Unit=preload("automaton.gd")
const Gear=preload("loadout.gd")
const WALLS:=1
const HIT_LAYER:=8
const BODIES:={
	# Each entry is [centre, principal radii]. All coordinates are in machine space.
	"spider":[[Vector3(0,.464,.0),Vector3(.375,.306,.45)],
		[Vector3(.0,.233,.045),Vector3(.562,.157,.554)]],
	"wisp":[[Vector3(.0,.30,-.051),Vector3(.296,.279,.41)],
		[Vector3(0,.39,.02),Vector3(.603,.111,.303)]],
	"sentry":[[Vector3(0,1.175,.0),Vector3(.416,.339,.411)],
		[Vector3(0,.613,.0),Vector3(.23,.636,.23)],
		[Vector3(0,.24,0),Vector3(.49,.22,.49)]],
	"loader":[[Vector3(0,1.57,0),Vector3(.59,.687,.504)],
		[Vector3(.62,1.4,-.144),Vector3(.263,.656,.336)],
		[Vector3(-.62,1.4,-.144),Vector3(.263,.656,.336)],
		[Vector3(.249,.65,0),Vector3(.23,.68,.276)],
		[Vector3(-.249,.65,0),Vector3(.23,.68,.276)]],
	"cutter":[[Vector3(0,.283,-.078),Vector3(.31,.296,.355)],
		[Vector3(0,.11,-.369),Vector3(.178,.097,.216)]],
	"bulwark":[[Vector3(0,1.014,-.038),Vector3(.756,.631,.551)],
		[Vector3(0,.332,-.03),Vector3(.843,.332,1.11)],
		[Vector3(0,.33,-.908),Vector3(.896,.317,.227)]],
	"condor":[[Vector3(0,.899,-.143),Vector3(.734,.491,1.21)],
		[Vector3(-1.028,1.018,-.023),Vector3(.821,.253,.853)],
		[Vector3(1.028,1.018,-.023),Vector3(.821,.253,.853)],
		[Vector3(.0,.451,-.142),Vector3(.263,.363,.546)]],
	"boss":[[Vector3(.0,2.10,.0),Vector3(1.65,1.32,1.38)],
		[Vector3(.0,1.14,-.09),Vector3(1.76,.745,1.49)],
		[Vector3(1.61,1.52,-.35),Vector3(.645,.82,.96)],
		[Vector3(-1.61,1.52,-.35),Vector3(.645,.82,.96)]]
}

var units:Array[Unit]=[]
var station:Sector
var player:Diver
var network:Nav
var events:Array=[]
var rounds:Array[Dictionary]=[]
var lures:Array[Dictionary]=[]
var pulse_fronts:Array[Dictionary]=[]
var random:=RandomNumberGenerator.new()
var next_id:=0
var visual:=false
var cycle:=0
var timer:=0.
var active:=0
var nearby_threat:=0.
var max_alert:=0.
var encounter_flags:={}
var by_id:={}
var near_door:={}
var chaos:=0.
var switched:={}
var tally:={}
var investigation:=false
var aim_help:=false
var trial_tip:=false
var fixed_overlay:=false
var safety:=false
var current_combat:=""
var last_perfect:=-1.

func setup(level:Sector,runner:Diver,nav:Nav,picture:=true) -> void:
	station=level
	player=runner
	network=nav
	visual=picture
	random.seed=3445+station.plan.index*7132
	for item in station.plan.threats:add(item)

func add(data:Dictionary) -> Unit:
	var actor:=Unit.new()
	add_child(actor)
	actor.setup(data,self,units.size(),visual)
	units.append(actor)
	by_id[actor.owner_id]=actor
	if data.get("when","")!="": set_active(actor,false)
	return actor

func set_active(actor:Unit,value:bool) -> void:
	actor.enabled=value
	if not value or actor.hp<=0.:
		actor.collision_layer=0
		actor.collision_mask=0
	else:
		actor.collision_layer=4
		actor.collision_mask=1|2|4
	if actor.actor:actor.actor.visible=value
	if value and actor.aggressive:
		actor.investigate(player.position,1.,true)
		actor.attack_cd=maxf(actor.attack_cd,.76)

func apply(flags:Dictionary) -> void:
	encounter_flags=flags
	for unit in units:
		var key:String=unit.spec.get("when","")
		if unit.enabled or unit.hp<=0 or key=="":continue
		if flags.get(key,false):
			set_active(unit,true)
			events.append(["arrival",unit.owner_id,unit.position])

func remaining(group:="") -> int:
	var count:=0
	for unit in units:
		if group=="" and not unit.enabled:continue
		if group!="" and unit.spec.get("group","")!=group:continue
		if unit.hp>0:count+=1
	return count

func ray(a:Vector3,b:Vector3,mask:=WALLS,area:=false) -> Dictionary:
	if a.is_equal_approx(b):return {}
	var q:=PhysicsRayQueryParameters3D.create(a,b,mask)
	q.collide_with_areas=area
	q.hit_from_inside=true
	var contact:=get_world_3d().direct_space_state.intersect_ray(q)
	# Jolt reports a null normal for an origin already inside a collision shape.
	# Preserve the obstruction but do not pass a null vector to bounce().
	if not contact.is_empty():
		var normal:Vector3=contact.normal
		if normal.length_squared()<.00001:
			contact.inside=true
			contact.normal=b.direction_to(a) if a.distance_squared_to(b)>.0000001 else Vector3.UP
		elif not normal.is_normalized():contact.normal=normal.normalized()
	return contact

func line(a:Vector3,b:Vector3) -> bool:
	return ray(a,b).is_empty()

func _noise(from:Vector3,radius:float,alarm:=false,lure_id:=-1) -> void:
	var strength:float=1.0
	if radius<=0.:return
	for unit in units:
		if not unit.enabled or unit.hp<=0.:continue
		var at:=unit.sensor()
		var d:=from.distance_to(at)
		if d>=radius:continue
		var clear:=line(from,at)
		if clear:strength=1.
		else:
			if d>radius*.55:continue
			if from.distance_to(at)>6.0 and network.distance(from,unit.position)>radius*1.12: continue
			strength=.57
		var proximity:=1.-d/radius
		unit.investigate(from,strength*(.4+proximity*.8),alarm and clear,lure_id)

func announce(actor:Unit,what:String) -> void:
	var mode:String=actor.attack.get("mode","")
	events.append(["machine",actor.owner_id,what,mode,actor.position])
	if what=="escalate":events.append(["phase",actor.owner_id,actor.escalated])
	if what=="notice" and actor.spec.get("relay",false):
		for other in units:
			if other==actor or not other.enabled or other.hp<=0.:continue
			if other.spec.get("group","")!=actor.spec.get("group",""):continue
			if actor.position.distance_to(other.position)<17.:other.investigate(player.position,1.05)

func down(unit:Unit,weak:bool) -> void:
	player.gear.totals.kills+=1
	if weak: player.gear.totals.weak+=1
	if unit.perception<.42:player.gear.totals.stealth+=1
	if unit.kind not in tally:tally[unit.kind]=0
	tally[unit.kind]+=1
	var amt:=0
	if unit.kind in ["boss","loader","bulwark","condor"] or unit.elite: amt=2 if unit.kind=="boss" else 1
	elif (int(player.gear.totals.kills)+1)%6==0:amt=1
	player.gear.parts+=amt
	events.append(["down",unit.owner_id,unit.kind,unit.centre(),weak,amt])
	var group:String=unit.spec.get("group","")
	if group!="" and remaining(group)==0: events.append(["clear",group])
	chaos=maxf(chaos,1.6)

static func _sphere(p:Vector3,v:Vector3,centre:Vector3,r:float) -> float:
	var dist:=p-centre
	var b:=dist.dot(v)
	var c:=dist.length_squared()-r*r
	if c<=0:return .0
	var e:=b*b-c
	if e<0. or b>0.:return INF
	return -b-sqrt(e)

static func _ellipsoid(p:Vector3,v:Vector3,centre:Vector3,radii:Vector3) -> float:
	var d:=(p-centre)/radii
	var t:=v/radii
	var a:=t.dot(t)
	var b:=d.dot(t)
	var c:=d.dot(d)-1.
	if c<0.:return .0
	var discr:=b*b-a*c
	if discr<0. or b>0:return INF
	return (-b-sqrt(discr))/a

func _cast(p:Vector3,dir:Vector3,travel:float) -> Array:
	var sorted_hits:=[]
	for unit in units:
		if not unit.enabled or unit.hp<=0. or unit.suspended:continue
		var centre:=unit.centre()
		var closest:=dir.dot(centre-p)
		if closest<-.4 or closest>travel+2.4:continue
		var size:float=Unit.SIZES[unit.kind][1]+.42
		if centre.distance_squared_to(p+dir*closest)>size*size:continue
		var s:float=Unit.SIZES[unit.kind][3]
		if unit.mark>0.:s*=1.24
		var front:bool=unit.forward().dot(centre.direction_to(p))>-.19 or unit.state=="stun"
		var crit:=_sphere(p,dir,unit.optical(),s) if front else INF
		if visual and front:
			crit=minf(crit,_sphere(p,dir,unit.optical(false),s))
		var inv:=Basis(Vector3.UP,-unit.heading)
		var loc:=inv*(p-unit.position)
		var aim:=inv*dir
		var nearest:=INF
		for volume in BODIES[unit.kind]:
			var d:=_ellipsoid(loc,aim,volume[0],volume[1])
			nearest=minf(nearest,d)
		var panel:=unit.shield_distance(loc,aim)
		if nearest>travel and crit>travel and panel>travel:continue
		# An open leaf protects the exposed side only. A closed pair catches
		# a direct glancing round in front of the optical sensor.
		var armored:=panel<=travel and panel<=nearest+.029
		var precise:=not armored and crit<=travel and crit<nearest+.8
		var length:=panel if armored else minf(nearest,crit)
		sorted_hits.append([length,unit,precise,p+dir*length,armored])
	if sorted_hits.size()>1:sorted_hits.sort_custom(func(a,b):return a[0]<b[0])
	return sorted_hits

func assist_angle() -> Vector2:
	var best:=.12
	var delta:=Vector2.ZERO
	for unit in units:
		if not unit.enabled or unit.hp<=0.:continue
		var point:=unit.optical()
		var angle:=player.sight().angle_to(player.eyes().direction_to(point))
		if angle>best or not line(player.eyes(),point):continue
		best=angle
		delta=player.target_angles(point)-Vector2(player.yaw,player.pitch)
		delta.x=wrapf(delta.x,-PI,PI)
	return delta

func _fire(index:int,p:Vector3,basis:Basis,spread:float) -> void:
	var cfg:Dictionary=Gear.SPEC[index]
	_noise(p,cfg.noise,true)
	events.append(["discharge",index,player.muzzle(),basis])
	chaos=maxf(chaos,.72)
	var got_hit:=false
	var any_precise:=false
	var bank:={}
	var impacts:=[]
	var muzzle:=player.muzzle()
	var phase:=random.randf()*TAU
	var count:int=cfg.pellets
	for i in count:
		var angle:=float(i)*2.399963+phase
		var radius:=0.0
		if count>1:
			radius=sqrt(float(i)/(count-1.))*spread
		else:radius=random.randf_range(.0,spread)*.62
		var dir:=(basis*Vector3(cos(angle)*radius,sin(angle)*radius,-1)).normalized()
		var end:Vector3=p+dir*float(cfg.range)
		var obstruction:=ray(p,end,WALLS|HIT_LAYER,true)
		if not obstruction.is_empty(): end=obstruction.position
		var travel:=p.distance_to(end)+.004
		var through:=int(cfg.through)
		var matches:=_cast(p,dir,travel)
		var hit_wall:=true
		var scale:=1.
		for hit in matches:
			var actor:Unit=hit[1]
			var distance:float=hit[0]
			got_hit=true
			if hit.size()>4 and bool(hit[4]):
				actor.shield_contacts+=1
				if actor.ward<=0.:
					events.append(["blocked",actor.owner_id,hit[3],actor.forward()])
					actor.ward=.115
				actor.stagger+=float(cfg.stagger)*.544
				actor.investigate(player.position,1.,true)
				if actor.stagger>actor.STATS[actor.kind][3]:
					actor.stagger=.0
					actor._swap("stun",1.46)
					actor.attack_cd=1.81
					announce(actor,"stunned")
				if index!=2:
					hit_wall=false
					end=hit[3]
					break
				scale*=.73
			var crit:bool=hit[2]
			any_precise=any_precise or crit
			var strength:=scale*clampf(1.-maxf(0.,distance-float(cfg.falloff))*.038,.34,1.)
			if index==1 and player.gear.upgrades.has("muzzle"): strength*=1.18
			if crit:strength*=float(cfg.weak)
			if actor.mark>0.:strength*=1.14
			if actor.perception<.215 and distance>1.:strength*=1.31
			if not bank.has(actor.owner_id):bank[actor.owner_id]=[actor,0.,0.,false,hit[3]]
			var sum:Array=bank[actor.owner_id]
			sum[1]+=strength*float(cfg.damage)
			sum[2]+=float(cfg.stagger)
			sum[3]=bool(sum[3]) or crit
			if through<=0:
				hit_wall=false
				end=hit[3]
				break
			else:
				through-=1
				scale*=.78
		events.append(["tracer",muzzle,end,index,i])
		if hit_wall and not obstruction.is_empty():
			var item:Object=obstruction.collider
			if item.has_meta("reactive"):
				var key:String=item.get_meta("reactive")
				if not key in impacts:
					impacts.append(key)
					events.append(["object_hit",key,index,end])
			if i<4: events.append(["steel",end,obstruction.normal,index,item.has_meta("hatch")])
	for sum in bank.values():
		var actor:Unit=sum[0]
		var loss:=actor.strike(sum[1],sum[2],sum[3],-basis.z)
		events.append(["hit",actor.owner_id,sum[4],sum[3],loss,actor.hp<=0])
	if got_hit:
		player.gear.totals.hits+=1
		events.append(["reticle",any_precise])

func _bash(p:Vector3,dir:Vector3) -> void:
	var targets:=[]
	_noise(p,6.4)
	for unit in units:
		if not unit.enabled or unit.hp<=0.:continue
		var x:=unit.centre()
		var gap:=p.distance_to(x)
		if gap>1.84+float(Unit.SIZES[unit.kind][0]):continue
		var dot:=dir.dot(p.direction_to(x))
		if dot<.30 and gap>1.1:continue
		if not line(p,x):continue
		targets.append([gap-dot,unit,x])
	if not targets.size():
		var hit:=ray(p,p+dir*2.16,WALLS|HIT_LAYER,true)
		if hit.is_empty():return
		if hit.collider.has_meta("reactive"):events.append(["object_hit",hit.collider.get_meta("reactive"),-1,hit.position])
		events.append(["steel",hit.position,hit.normal,-1,false])
		return
	targets.sort_custom(func(a,b):return a[0]<b[0])
	var who:Unit=targets[0][1]
	var backstab:=who.memory<=0 and who.forward().dot(who.position.direction_to(player.position))<.24 and who.kind!="boss"
	var damage:=95. if backstab else 31.
	var loss:=who.strike(damage,86.,backstab,dir)
	events.append(["hit",who.owner_id,targets[0][2],backstab,loss,who.hp<=0])
	events.append(["reticle",backstab])

func command(e:Array) -> void:
	match String(e[0]):
		"shot":_fire(e[1],e[2],e[3],e[4])
		"foot":
			if not e[3]: _noise(player.eyes()-Vector3.UP*1.06,9.4 if player.sprinting else 3.75)
		"land":_noise(player.eyes(),4. if player.gear.upgrades.has("fins") else minf(13.,1.28*float(e[1])))
		"fall":hurt(e[1],player.position-Vector3.UP,"fall",true)
		"melee":_bash(e[1],e[2])
		"throw":
			next_id+=1
			lures.append({"id":next_id,"p":e[1],"v":e[2]*12.4+Vector3.UP*2.06,"age":0.,"tick":0.,"bounces":0,"active":false})
			events.append(["lure",next_id,e[1]])
		"scan":
			var p:Vector3=e[1]
			_noise(p,23.7,false)
			pulse_fronts.append({"p":p,"r":0.,"hit":{},"wave":"scan","speed":18.45,"range":30.})
			events.append(["pulse",p,30.])
		"light": _noise(player.eyes(),2.2)

func hurt(amount:float,source:Vector3,what:String,hazard:=false,bypass:=false) -> void:
	if safety or player.gear.hp<=0.:return
	var received:=player.hurt(amount,source,hazard,bypass)
	if received<=0.:return
	events.append(["damage",received,source,what])
	if player.gear.hp<=0.:events.append(["dead",what])

func launch(p:Vector3,vel:Vector3,power:float,mode:String,launcher:String,gravity:=0.,blast:=0.) -> void:
	next_id+=1
	var d:={"id":next_id,"p":p,"old":p,"v":vel,"mode":mode,"source":launcher,"age":0.,
			"damage":power,"gravity":gravity,"blast":blast,"radius":.095 if mode!="harpoon" else .172}
	rounds.append(d)
	events.append(["launch",next_id,mode,p,vel])

func release(unit:Unit,move:Dictionary,point:Vector3,number:int) -> void:
	var damage:float=move.damage*(1.14 if unit.elite else 1.)
	var at:=unit.muzzle()
	if not line(unit.sensor(),at): at=unit.sensor()
	var speed:=1.14 if unit.escalated>0. else 1.
	var dir:=at.direction_to(point)
	var reach:=unit.position.distance_to(player.position)
	match String(move.mode):
		"claw","sweep","lunge","hammer","saw","plough":
			var d:=(player.position-unit.position).slide(Vector3.UP)
			var depth:float=move.distance+.18
			var angle:= -.43 if move.mode in ["hammer","sweep"] else .27
			if d.length()<=depth and d.normalized().dot(unit.forward())>angle and absf(player.position.y-unit.position.y)<1.25 and line(unit.sensor(),player.eyes()-Vector3.UP*.21):
				hurt(damage,unit.position,unit.kind)
				if move.mode in ["plough","saw"]:
					player.shove+=unit.forward()*(6.16 if move.mode=="plough" else 2.496)
			else:events.append(["miss",unit.owner_id,at])
			if move.mode in ["hammer","sweep","plough"]:events.append(["slam",at])
		"tether":
			var delta:=player.eyes()-Vector3.UP*.425-point
			if delta.length_squared()<.854 and line(at,point) and reach<=23.:
				unit.restrained=true
				unit.tether_time=.343
				hurt(damage,unit.position,"tether")
				events.append(["tether",unit.owner_id,at])
			else:events.append(["miss",unit.owner_id,at])
		"quake":
			var p:=unit.position+Vector3.UP*.122
			pulse_fronts.append({"p":p,"r":0.,"hit":{},"wave":"quake","speed":8.4,"range":19.,"damage":damage})
			events.append(["quake",p])
		"lob":
			var target:=Vector3(point.x,station.plan.point_at(point.x*.25,point.z*.25).y+.05,point.z)
			var flight:=clampf(reach*.07,.91,1.39)
			var gravity:=12.8
			var v:=(target-at)/flight+Vector3.UP*gravity*.5*flight
			events.append(["danger",target,flight,3.1])
			launch(at,v,damage,"lob",unit.owner_id,gravity,3.1)
		"fan":
			var count:=5 if unit.escalated==0 else 7
			for i in count:
				var yaw:=float(i-(count-1)*.5)*.139
				launch(at,dir.rotated(Vector3.UP,yaw)*12.1*speed,damage,"fan",unit.owner_id)
		"harpoon":launch(at,dir*15.2,damage,"harpoon",unit.owner_id)
		"stream":
			var slope:float=[.0,-.038,.038][number-1]
			launch(at,dir.rotated(Vector3.UP,slope)*17.1,damage,"stream",unit.owner_id)
		_:launch(at,dir*12.7,damage,"arc",unit.owner_id)

func _crossed_player(p:Vector3,end:Vector3,extra:float) -> bool:
	var lo:=player.position+Vector3.UP*.32
	var hi:=player.eyes()-Vector3.UP*.11
	var result:=Geometry3D.get_closest_points_between_segments(p,end,lo,hi)
	return result[0].distance_squared_to(result[1])<pow(Diver.RADIUS+extra,2.)

func _bullets(dt:float) -> void:
	for j in range(rounds.size()-1,-1,-1):
		var r:=rounds[j]
		r.age+=dt
		var p:Vector3=r.p
		var v:Vector3=r.v
		v.y-=float(r.gravity)*dt
		r.v=v
		var end:=p+v*dt
		r.old=p
		var impact:=ray(p,end)
		if not impact.is_empty():end=impact.position
		var hit:=_crossed_player(p,end,r.radius)
		r.p=end
		if hit or not impact.is_empty() or r.age>4.5:
			if r.blast>0. and r.age<=4.5:
				var mid:=player.eyes()-Vector3.UP*.52
				var scalar:=1.-maxf(.0,mid.distance_to(end)-.65)/float(r.blast)
				if scalar>0. and line(end-v.normalized()*.03,mid):hurt(float(r.damage)*scalar,end,r.mode)
				explosion(end,2.96,56.,false)
			elif hit:
				hurt(r.damage,end-v.normalized()*.4,r.mode)
			events.append(["impact",r.id,end,r.mode,hit])
			rounds.remove_at(j)

func explosion(at:Vector3,radius:float,damage:float,affect_player:=true) -> void:
	events.append(["blast",at,radius])
	_noise(at,24.,true)
	for unit in units:
		if not unit.enabled or unit.hp<=0.:continue
		var p:=unit.centre()
		var dist:=p.distance_to(at)
		if dist>radius or not line(at,p):continue
		var loss:=unit.strike(damage*clampf(1.-(dist-.9)/radius,.16,1.),112.,false,at.direction_to(p))
		events.append(["hit",unit.owner_id,p,false,loss,unit.hp<=0.])
	var d:=player.position.distance_to(at)
	if d<radius and affect_player and line(at,player.eyes()):
		hurt(minf(damage*.44,34.)*(1.-d/radius),at,"blast")

func _pulses(dt:float) -> void:
	for j in range(pulse_fronts.size()-1,-1,-1):
		var wave:=pulse_fronts[j]
		var p:Vector3=wave.p
		var prev:float=wave.r
		wave.r+=wave.speed*dt
		if wave.wave=="scan":
			for unit in units:
				if not unit.enabled or unit.hp<=0 or unit.owner_id in wave.hit:continue
				if p.distance_to(unit.centre())<=wave.r:
					wave.hit[unit.owner_id]=true
					unit.mark=player.gear.scan_duration()
					if unit.kind in ["sentry","wisp","bulwark","condor"] and unit.state=="windup":
						unit._swap("stun",.92)
						unit.attack_cd=1.2
						announce(unit,"stunned")
		elif not wave.hit.has("player"):
			var feet:=player.position-p
			var d:=feet.slide(Vector3.UP).length()
			if d>=prev-.72 and d<=wave.r+.25:
				wave.hit["player"]=true
				if absf(feet.y)<.415 and line(p,player.position+Vector3.UP*.229):
					hurt(wave.damage,p,"quake")
				else:
					last_perfect=timer
					events.append(["evade",p])
		if wave.r>wave.range: pulse_fronts.remove_at(j)

func _decoys(dt:float) -> void:
	for j in range(lures.size()-1,-1,-1):
		var item:=lures[j]
		item.age+=dt
		if not item.active:
			var p:Vector3=item.p
			var v:Vector3=item.v
			v.y-=17.4*dt
			var dest:=p+v*dt
			var impact:=ray(p,dest)
			if not impact.is_empty():
				var n:Vector3=impact.normal
				dest=impact.position+n*.043
				v=v.bounce(n)*.36
				item.bounces+=1
				events.append(["lure_hit",dest])
				if n.y>.55 and (item.bounces>=2 or v.length()<3.0):item.active=true
			item.p=dest
			item.v=v
			if item.age>1.75:item.active=true
		else:
			item.tick-=dt
			if item.tick<=0.:
				item.tick=1.18
				_noise(item.p+Vector3.UP*.22,17.6,false,item.id)
				events.append(["lure_ping",item.p])
		if item.age>5.34:
			events.append(["remove_lure",item.id])
			lures.remove_at(j)

func _door_contacts(unit:Unit) -> void:
	var grid:=Plan.cell_of(unit.position)
	for d in Plan.DIRS:
		var k:=Plan.edge(grid,d)
		if not k in station.plan.portals:continue
		var spec:Dictionary=station.plan.portals[k]
		if spec.kind!="door":continue
		var gate=station.doors[spec.id]
		if gate.unlocked and gate.auto_on:
			var local:Vector3=gate.transform.affine_inverse()*unit.position
			if absf(local.z)<1.72 and absf(local.x)<1.2: near_door[spec.id]=true

func prepare() -> void:
	events.clear()
	near_door.clear()

func tick(dt:float) -> void:
	cycle+=1
	timer+=dt
	chaos=maxf(.0,chaos-dt)
	_pulses(dt)
	_decoys(dt)
	_bullets(dt)
	max_alert=0.
	active=0
	nearby_threat=0.
	network.sync_gates()
	for unit in units:
		if not unit.enabled:continue
		unit.tick(dt)
		if unit.hp<=0:continue
		if unit.kind not in ["boss","sentry"]: _door_contacts(unit)
		var gap:=player.position.distance_to(unit.position)
		if unit.memory>0 and gap<30:
			active+=1
			nearby_threat=maxf(nearby_threat,1.-minf(gap/29.,1.))
		if unit.see or unit.memory>0:max_alert=maxf(max_alert,unit.perception)
	if active>0:chaos=maxf(chaos,.76)
	if player.position.y< -10 and not Plan.cell_of(player.position) in station.plan.cells:
		hurt(130.,player.position-Vector3.UP,"fall",true,true)

func draw_at(alpha:float) -> void:
	for actor in units:actor.pose(alpha)

func _store_effects(items:Array[Dictionary])->Array:
	var packed:=[]
	for item in items:
		var data:Dictionary=item.duplicate(true)
		for key in ["p","old","v"]:
			if data.has(key):
				var value:Vector3=data[key]
				data[key]=[value.x,value.y,value.z]
		packed.append(data)
	return packed

func _fetch_effects(items:Array[Dictionary],data:Array)->void:
	items.clear()
	for entry in data:
		var item:Dictionary=entry.duplicate(true)
		for key in ["p","old","v"]:
			if item.has(key):
				var coord:Array=item[key]
				item[key]=Vector3(coord[0],coord[1],coord[2])
		for key in ["id","bounces"]:
			if item.has(key):item[key]=int(item[key])
		items.append(item)

func pack() -> Dictionary:
	var enemies:=[]
	for unit in units: enemies.append(unit.pack())
	return {"units":enemies,"clock":timer,"seed":str(random.state),"count":tally.duplicate(),"nonce":next_id,
		"lures":_store_effects(lures),"fronts":_store_effects(pulse_fronts),"rounds":_store_effects(rounds)}

func unpack(data:Dictionary) -> void:
	if data.has("seed"):random.state=int(data.seed)
	timer=data.get("clock",0.)
	tally=data.get("count",{})
	next_id=int(data.get("nonce",0))
	_fetch_effects(lures,data.get("lures",[]))
	_fetch_effects(pulse_fronts,data.get("fronts",[]))
	_fetch_effects(rounds,data.get("rounds",[]))
	for state in data.get("units",[]):
		if by_id.has(state.id):by_id[state.id].unpack(state)
