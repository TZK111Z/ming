extends Node3D
## A watch has one physical lens. Exposure, beam endpoints and the sonar sight all
## use the same two angles, also when running a simulation without rendering.
const HEAD:=Vector3(0.,10.75,0.)
const FORWARD:=.918
const REACH:=44.
const EDGE:=.99415 # cos(6.2 degrees)
const OPEN:="res://assets/watch/watch.gd"
const TURN:=1.84
const PITCH:=1.19
const MEMORY:=1.35
const SILENT:={"entry":"quiet_run","from":"长明站   /   夜间观测","title":"没有闯入者",
	"body":"下半夜，封锁区的哨塔没有发现入侵。\n\n值班记录里空着一整行。自动机倒是记下了一些没什么用的事。风把一只手套吹过了堆场，浮台向上升了七厘米，压在缆绳下面的冰又裂了一点。\n\n还有一艘船。它来过，停下了，后来站里亮起了灯。"}
var beams:Array[Dictionary]=[]
var states:Dictionary
var report:Dictionary={}
var offset:=0.
var distance:=.0
var blink:=.0
var out_of_sight:=true
var counter:=0
var tier:=2
var calm:=false
var alert_count:=0

func mount(run)->void:
	if not run.program.has("lamps"):run.program.lamps={}
	states=run.program.lamps
	var rights:bool=run.gear.decisions.get("archive","public")=="public"
	var source:Script
	if run.visual and ResourceLoader.exists(OPEN):source=load(OPEN)
	for spec in run.data.encounters.watch:
		var id:=int(spec.id)
		var key:=str(id)
		var pos:Vector3=spec.p
		var base:=Transform3D(Basis(Vector3.UP,spec.yaw),pos)
		var tag:="breaker"+key
		var siren:="alarm"+key
		if rights and id==2:
			run.flags[tag]=true
			run.used[tag]=true
		if not states.has(key):
			var a:=angles(spec,run.sector_seconds)
			states[key]={"pan":a.x,"tilt":a.y,"lock":.0,"heat":.0,"dazzled":.0,"time":.0,"id":id,
				"power":.0 if run.flags.get(tag,false) else 1.,"echo":-1,"warn":.0,"sound":.0,"cut":false}
		var q:Dictionary=states[key]
		q.id=id
		q.echo=int(q.echo)
		var beam:={"spec":spec,"base":base,"inv":base.affine_inverse(),"head":pos+HEAD,"tag":tag,"alert":siren,
			"q":q,"rig":null,"old":Vector2(q.pan,q.tilt),"prev":float(q.power),"span":REACH,"prior":REACH,"axis":Vector3.BACK}
		if run.flags.get(siren,false):alert_count+=1
		if source:
			var rig=source.new()
			rig.transform=base
			add_child(rig)
			rig.setup()
			rig.set_number(id)
			beam.rig=rig
		beams.append(beam)
	if run.visual:
		quality(run)
		display(run,1.)

func quality(run)->void:
	tier=run.settings.get("quality",2)
	calm=run.player.reduced or run.player.quiet_flash
	for b in beams:
		if b.rig:b.rig.set_intensity(.77 if calm else 1.)

static func angles(spec:Dictionary,seconds:float)->Vector2:
	var phase:=seconds*TAU/float(spec.period)+float(spec.phase)
	var pan:=float(spec.bias)+float(spec.arc)*sin(phase)
	# Read both the close and the distant sides of the freight line each turn.
	var d:=float(spec.range_m)*(1.+.178*sin(phase*2.+1.177))
	return Vector2(pan,atan2(10.49,d))

static func vector(pan:float,tilt:float)->Vector3:
	var c:=cos(tilt)
	return Vector3(sin(pan)*c,-sin(tilt),cos(pan)*c)

static func local_angles(rel:Vector3)->Vector2:
	return Vector2(atan2(rel.x,rel.z),atan2(-rel.y,Vector2(rel.x,rel.z).length()))

static func reachable(az:Vector2,rel:Vector3)->bool:
	return absf(az.x)<1.284 and az.y>.262 and az.y<1.247 and rel.length_squared()<REACH*REACH

func pulse(run,origin:Vector3)->bool:
	var forward:Vector3=run.player.sight()
	var best:=.973
	var chosen:={}
	for b in beams:
		if run.flags.get(b.tag,false) or b.q.dazzled>.0:continue
		var rel:Vector3=b.head-origin
		if rel.length_squared()>900.:continue
		var dot:=rel.normalized().dot(forward)
		if dot>best and run.arena.line(origin,b.head):
			chosen=b
			best=dot
	if chosen.is_empty():return false
	var q:Dictionary=chosen.q
	q.dazzled=7.318 if run.gear.upgrades.has("pulse") else 5.76
	q.heat=.0
	q.lock=.0
	q.warn=.0
	q.echo=-1
	run._push(["hint","%02d 号塔   /   接收器过载   %.1f 秒"%[q.id,q.dazzled]])
	run._push(["sound","h42_lock"])
	return true

func progress(run,id:String)->void:
	if id=="kit":
		run._push(["tip","glare"])
	if id=="permit":
		if run.gear.decisions.get("archive","public")=="public":
			run._push(["hint","白鹭号的识别码已生效    /    二号塔停止扫描"])
		else:
			run._push(["hint","费恩家人发来密码    /    东侧送餐门已开启"])
	if id=="blind":
		var quiet:=true
		for b in beams:
			if run.flags.get(b.alert,false):quiet=false
			run.flags[b.tag]=true
			run.used[b.tag]=true
		if quiet and not run.flags.get("quiet_run",false):
			run.flags.quiet_run=true
			run.gear.parts+=2
			run._push(["pickup","card","封锁解除   /   未触发警戒，获得 2 枚元件"])
			run._push(["evidence",SILENT.duplicate()])
		else:
			run._push(["hint","警戒系统已切断   /   本地控制恢复"])

func _start_siren(run,b:Dictionary,point:Vector3)->void:
	var q:Dictionary=b.q
	q.warn=7.125
	q.sound=4.19
	if not run.flags.get(b.alert,false):
		alert_count+=1
		run.mark(b.alert)
		run._push(["alarm","%02d 号探照塔锁定   /   回收机出动"%q.id])
	elif blink<=0.:
		run._push(["sound","h42_find"])
	blink=1.3
	run.arena._noise(point,35.,true)

func _find_lure(run,b:Dictionary)->Dictionary:
	for i in range(run.arena.lures.size()-1,-1,-1):
		var lure:Dictionary=run.arena.lures[i]
		if not lure.active:continue
		var world:Vector3=lure.p+Vector3.UP*.146
		var rel:Vector3=b.inv*world-HEAD
		if not reachable(local_angles(rel),rel) or rel.length_squared()>36.*36.:continue
		if run.arena.line(b.head,world):return lure
	return {}

func _advance(run,b:Dictionary,dt:float,target:Vector3)->void:
	var q:Dictionary=b.q
	b.old=Vector2(q.pan,q.tilt)
	b.prev=q.power
	b.prior=b.span
	var ended:bool=run.flags.get(b.tag,false)
	if ended and not q.cut:
		q.cut=true
		if q.power>.1 and not run.flags.get("blind",false):
			run._push(["hint","%02d 号探照塔   /   保险熔断"%q.id])
	q.dazzled=maxf(0.,q.dazzled-dt)
	q.warn=maxf(0.,q.warn-dt)
	q.sound=maxf(0.,q.sound-dt)
	var offline:bool=ended or q.dazzled>0.
	q.power=move_toward(q.power,0. if offline else 1.,dt*(6.423 if offline else 1.31))
	if offline:
		q.lock=.0
		q.echo=-1
		q.heat=.0
		q.warn=.0
		q.tilt=move_toward(q.tilt,1.166,dt*.764)
		if q.power<.001:return
	var local:Vector3=b.inv*target-HEAD
	var dist:=local.length()
	var aim:=local_angles(local)
	var desire:=angles(b.spec,run.sector_seconds)
	var lure:Dictionary
	if not offline and not run.arena.lures.is_empty():
		lure=_find_lure(run,b)
	if not lure.is_empty():
		if q.echo!=int(lure.id):
			q.echo=int(lure.id)
			q.lock=.0
			q.heat=minf(q.heat,.106)
		desire=local_angles(b.inv*(lure.p+Vector3.UP*.146)-HEAD)
	else:
		q.echo=-1
		if q.lock>0.:
			q.lock=maxf(0.,q.lock-dt)
			if reachable(aim,local) and run.arena.line(b.head,target):desire=aim
			else:desire=Vector2(q.pan,q.tilt)
	if not offline:
		q.pan=move_toward(q.pan,desire.x,dt*TURN)
		q.tilt=move_toward(q.tilt,desire.y,dt*PITCH)
	var axis:=vector(q.pan,q.tilt)
	var world_axis:Vector3=b.base.basis*axis
	var origin:Vector3=b.head+world_axis*FORWARD
	b.axis=world_axis
	var ray:Dictionary=run.arena.ray(origin,origin+world_axis*REACH)
	b.span=REACH if ray.is_empty() else origin.distance_to(ray.position)
	if offline:return
	# A body in a shadow is safe even when another side of the cone is visible.
	# The lens is forward of its pivot, so compare directions at the actual glass.
	var seen:=false
	if q.power>.24 and q.echo<0 and dist<REACH+FORWARD and dist>3.:
		var sight:Vector3=target-origin
		if sight.normalized().dot(world_axis)>EDGE and run.arena.line(origin,target):seen=true
	if seen:
		q.time+=dt
		var speed:float=[.74,1.,1.183][run.gear.difficulty]
		speed*=1.04 if run.player.lamp_on else .789
		if run.player.crouch:speed*=.538
		if run.player.sprinting:speed*=1.17
		q.heat=minf(1.,q.heat+dt*speed)
		if q.heat>=.177:q.lock=MEMORY
		if q.heat>=1. and q.sound<=0.:_start_siren(run,b,target)
	else:
		q.time=.0
		q.heat=move_toward(q.heat,.0,dt*(1.847 if q.echo>=0 else .722))
	if seen:out_of_sight=false

func step(run,dt:float)->void:
	counter+=1
	blink=maxf(.0,blink-dt)
	report={}
	out_of_sight=true
	var p:Vector3=run.player.eyes()-Vector3.UP*.163
	var best:=.0
	var forward:Vector3=run.player.sight()
	for b in beams:
		_advance(run,b,dt,p)
		var q:Dictionary=b.q
		if run.flags.get(b.tag,false):continue
		var ray:Vector3=b.head-p
		if ray.length_squared()>53.*53.:continue
		var dist:=ray.length()
		var score:float=q.heat*3. + (1.39 if q.warn>0. else .0)
		if dist<38. and q.echo>=0:score+=.48
		if dist<35. and q.dazzled>0.:score+=.37
		if dist<30. and ray.normalized().dot(forward)>.975 and run.arena.line(run.player.eyes(),b.head):score+=.57
		if score>best:
			report=q
			distance=dist
			offset=-Vector3.UP.dot(forward.cross(ray.normalized()))
			best=score
	if counter==121 and not run.flags.get("blind",false):run._push(["tip","glare"])

func display(run,alpha:float)->void:
	for b in beams:
		var rig=b.rig
		if not rig:continue
		var q:Dictionary=b.q
		var v:Vector2=b.old.lerp(Vector2(q.pan,q.tilt),alpha)
		var local:=HEAD+vector(v.x,v.y)*22.
		var power:=lerpf(b.prev,q.power,alpha)
		var alert:=maxf(smoothstep(.04,1.,q.heat),smoothstep(.0,.38,q.warn))
		var dist:float=run.player.position.distance_to(b.head)
		rig.set_shadows(tier>=3 or (tier>=2 and dist<51.) or (tier==1 and dist<30.))
		rig.pose(run.sector_seconds,local,power,alert,lerpf(b.prior,b.span,alpha))
