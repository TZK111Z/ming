extends Node3D
## The stationary landings are 34 m apart. The car carries the player, the
## cage and the motor together to a single interpolated physics transform.
const TOP:=34.
const STAGES:=[6.4,14.53,22.65,29.5,TOP]
const LAST:=[1,3,4,6,6]
var aim:=Vector3(0,1.64,-12.)
var q:Dictionary={}
var body:StaticBody3D
var stop:StaticBody3D
var gate_in:Node3D
var gate_out:Node3D
var ropes:Array[Node3D]=[]
var skin:Node3D
var bulb:OmniLight3D
var previous:=.0
var animated:=false

func mount(run)->void:
	if not run.program.has("skylift"):
		run.program.skylift={"mode":"idle","age":.0,"y":.0,"stage":0,"pin":0,"x":.0,"z":.0,"timer":.0}
	q=run.program.skylift
	q.pin=clampi(int(q.pin),0,6)
	q.stage=clampi(int(q.stage),0,4)
	q.y=clampf(float(q.y),.0,TOP)
	previous=q.y
	body=StaticBody3D.new()
	add_child(body)
	body.collision_layer=1
	body.collision_mask=0
	run.depot.shape(body,Vector3(0.,-.144,0.),Vector3(3.997,.288,3.997))
	stop=StaticBody3D.new()
	add_child(stop)
	stop.collision_layer=16
	stop.collision_mask=0
	run.player.collision_mask|=16
	for side in [-1.,1.]:run.depot.shape(stop,Vector3(1.936*side,1.68,0.),Vector3(.129,3.63,4.))
	run.depot.shape(stop,Vector3(.0,1.68,-1.934),Vector3(4.,3.63,.129))
	if run.flags.get("landed",false):
		q.mode="off"
		q.y=TOP
		previous=TOP
		run.network.lift_top(TOP)
	run.player.riding=active()
	_physics()
	_target(run)
	if not run.visual:return
	animated=true
	skin=Node3D.new()
	add_child(skin)
	run.depot.dynamic("foundry/skip_frame",skin)
	gate_in=run.depot.dynamic("foundry/skip_gate",skin)
	gate_out=run.depot.dynamic("foundry/skip_gate",skin)
	gate_in.position.z=1.915
	gate_in.rotation.y=PI
	gate_out.position.z=-1.915
	for x in [-1.464,1.464]:
		for z in [-1.67,1.67]:
			var cable:Node3D=run.depot.dynamic("winch_rope",skin)
			cable.position=Vector3(x,43.8,z)
			ropes.append(cable)
	bulb=OmniLight3D.new()
	bulb.position=Vector3(.228,2.57,-.336)
	bulb.light_color=Color("ffda9d")
	bulb.omni_range=6.
	bulb.light_energy=1.451
	skin.add_child(bulb)
	display(1.)

func _physics()->void:
	body.position=Vector3(.0,q.y,.0)
	stop.position=body.position
	stop.rotation.y=PI if q.mode=="off" else .0

func active()->bool:return q.mode!="off" and q.mode!="idle"

func pin()->String:
	return "pin"+str(int(q.pin)+1)

func _target(run)->void:
	if q.pin<6:
		aim=run.devices[pin()].use_point
	else:aim=Vector3(0.,TOP+1.636,-14.)
	run.route_delay=.0

func _switch(stage:String)->void:
	q.mode=stage
	q.age=.0

func ping(run)->void:
	if q.mode!="wait":
		run._push(["hint","联锁器停稳后才能接收脉冲"])
		return
	if run.player.sight().dot(run.player.eyes().direction_to(aim))<.94:
		run._push(["hint","朝向闪动的联锁器再发出脉冲"])
		return
	run._push(["resonance",pin(),aim])
	run._commit(pin())

func _travel(run)->void:
	_switch("run")
	_target(run)
	run._push(["sound","cage_lift"])

func _hold(run)->void:
	_switch("wait")
	q.timer=.0
	_target(run)
	run.flags["x"+pin()]=true
	run.refresh()
	run._push(["sound","h42_interlock"])

func step(run,dt:float)->void:
	if q.mode=="off":return
	previous=q.y
	if q.mode=="idle":
		if not run.flags.get("board",false):return
		_switch("board")
		q.x=run.player.position.x
		q.z=run.player.position.z
		run.player.riding=true
		run._push(["sound","k26_switch"])
	q.age+=dt
	var person:Vector3=Vector3.ZERO
	match q.mode:
		"board":
			person=Vector3(q.x,0.,q.z)*(1.-smoothstep(.02,1.02,q.age))
			if q.age>1.33:_travel(run)
		"run":
			var h0:float=STAGES[q.stage-1] if q.stage>0 else .0
			var h1:float=STAGES[q.stage]
			var span:=.86+(h1-h0)*.364
			q.y=lerpf(h0,h1,smoothstep(.0,span,q.age))
			if q.age>=span:
				q.y=h1
				if q.stage==4:
					_switch("dock")
					run._push(["sound","h42_locked"])
				else:_hold(run)
		"wait":
			q.timer+=dt
			if run.flags.get(pin(),false):
				q.pin+=1
				run._push(["sound","h42_snap"])
				if q.pin==LAST[q.stage]:
					q.stage+=1
					_switch("release")
					_target(run)
				else:_hold(run)
				run.autosave=true
		"release":
			if q.age>.664:_travel(run)
		"dock":
			if q.age>1.133:
				_switch("off")
				run.network.lift_top(TOP)
				run.flags.landed=true
				run.refresh()
				run.player.riding=false
				run.autosave=true
	person.y=q.y
	run.player.position=person
	run.player.velocity=Vector3.ZERO
	run.player.shove=Vector3.ZERO
	_physics()

func display(a:float)->void:
	if not animated:return
	var y:=lerpf(previous,q.y,a)
	# Bodies are children of the stationary lift rig. Only the mesh branch
	# interpolates. Gate #1 opens on the opposite side at the far landing.
	skin.position.y=y
	for r in ropes:
		r.position.y=43.8-y
		r.scale.y=maxf(.1,40.053-y)
	gate_in.position.y=-1.182*(1. if q.mode=="idle" else 1.-smoothstep(.52,1.243,q.age) if q.mode=="board" else .0)
	gate_out.position.y=-1.182*(1. if q.mode=="off" else smoothstep(.087,.998,q.age) if q.mode=="dock" else .0)
	bulb.light_energy=1.53 if q.mode!="wait" else 1.208+.231*sin(q.age*3.91)
