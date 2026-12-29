extends Node3D
## Convert the arena event queue into visible reactions. The physics and the
## authored timing remain identical with this entire node removed.
const Debris=preload("debris.gd")
const Embers=preload("embers.gd")
const Arena=preload("res://core/combat.gd")
const Store=preload("res://world/store.gd")
const AMBER=Embers.AMBER
const HEAT=Embers.HEAT
const BLUE=Embers.BLUE
const WHITE=Embers.WHITE
const SMOKE=Embers.SMOKE
var arena:Arena
var art:=Embers.new()
var fragments:=Debris.new()
var tier:=2
var rng:=RandomNumberGenerator.new()
var lingering:Array[Dictionary]=[]
var vents:Dictionary={}
var sample:=0
var shots:=0
var explosions:=0
var decals:=0
var smoke:=0
var flash_count:=0
var shot_time:=-10.
var active_index:=0

func make(store:Store,game:Arena,quality:int,steady:bool) -> void:
	arena=game
	tier=quality
	rng.seed=2143
	add_child(art)
	add_child(fragments)
	art.build(arena,tier,steady)
	fragments.setup(store,arena,tier)

func _discharge(index:int,muzzle:Vector3,basis:Basis) -> void:
	shots+=1
	shot_time=arena.timer
	active_index=index
	var color:=BLUE if index==2 else AMBER
	var radius:float=[.141,.251,.198][index]
	var where:=muzzle-basis.z*.033
	var forward:=-basis.z
	if arena.player.eyes().distance_squared_to(where)>2.96:where=arena.player.shoulder()
	if arena.player.aim>.62:radius*=.69
	if art.calm:radius*=.67
	art.firefly(where,color,radius,.062,3.17 if index!=1 else 4.81,2.,forward*.44)
	art.firefly(where,color,radius*2.51,.059,.88,1.,forward*.41)
	if index==1:art.spray(where,forward,7,4.71,false,.19)
	if index==2:
		var a:=where+basis.x*.031
		var b:=a+forward*.19
		art.arc(a,b,BLUE,2.61,.016,.063)
	var pos:=arena.player.camera.global_transform*Vector3(.201,-.132,-.364)
	fragments.eject(pos,basis,index)
	for i in [2,4,3][index]:
		var v:=forward*rng.randf_range(.31,1.37)+Vector3.UP*rng.randf_range(.21,.867)+basis.x*rng.randf_range(-.33,.33)
		art.dust(where+forward*.028,v,SMOKE if index!=2 else Color("95bccb"),rng.randf_range(.135,.316),rng.randf_range(.26,.793),.251 if index==1 else .15,.11)
	smoke+=1

func _trace(a:Vector3,b:Vector3,index:int,pellet:int) -> void:
	if a.distance_squared_to(b)<.28:return
	var n:=a.direction_to(b)
	var start:=a+n*.112
	match index:
		0:art.line(start,b,.0145,Color("ffcb7f"),.067,2.66)
		1:
			if pellet%2==0:art.line(start,b,.013,AMBER,.091,2.57)
		2:
			art.line(start,b,.028,WHITE,.173,6.7,true)
			art.line(start,b,.112,Color("599dff"),.238,2.46,true)
			art.arc(start,b,BLUE,3.11,.025,.194)
			art.arc(start.lerp(b,.48),b,BLUE,1.87,.035,.146)

func _steel(p:Vector3,n:Vector3,gun:int,moving:bool) -> void:
	var index:=clampi(gun,0,2)
	var c:=BLUE if gun==2 else AMBER
	if not moving and gun>=0:
		art.scorch(p,n,[.097,.078,.136][index],c)
		decals+=1
	var point:=p+n*.039
	var count:int=[13,8,21][index]
	art.spray(point,n,7 if gun==-1 else count,rng.randf_range(4.68,7.26),gun==2)
	art.firefly(point,c,.287,.117,3.46)
	art.illuminate(point+n*.081,c,.759,2.33,.136)
	for i in (2 if tier>0 else 1):
		art.dust(point+n*.041,n*.68+Vector3.UP*.396+art._axis()*.337,SMOKE,.394,.761,.394,.097)
	if gun==2:art.cloud(point+n*.1,6,.642,.274,.221)

func _on_hit(id:String,p:Vector3,critical:bool,damage:float,down:bool) -> void:
	var n:=p.direction_to(arena.player.eyes())
	var point:=p+n*.023
	var bullet:bool=arena.timer-shot_time<.049
	var cold:=bullet and active_index==2
	var tint:=BLUE if cold else (Color("ffec8d") if critical else AMBER)
	var count:=21 if critical else 13
	var k:=clampf(sqrt(damage/24.),.71,1.94)
	art.spray(point,n,int(count*k),4.6+k,cold,.823)
	art.firefly(point,tint,.331*k,.098,3.34,2.)
	art.firefly(point,tint,.607*k,.123,1.74)
	art.illuminate(point+n*.189,tint,1.844*k,1.93+k*.5,.157)
	if not down:
		var target=arena.by_id.get(id)
		if is_instance_valid(target):
			var b:Vector3=target.optical()
			var core:Vector3=target.centre()
			if critical or cold:art.arc(point,core.lerp(b,.411)+art._axis()*.298,BLUE,2.57,.023,.17)
			if critical:fragments.bit(point,n*2.4+Vector3.UP*2.8,1,.77,2.73)
		art.cloud(point,4,.62,.26,.216)
	flash_count+=1

func _break(id:String,kind:String,p:Vector3) -> void:
	var big:=2 if kind in ["boss","bulwark"] else (1 if kind in ["loader","condor"] else 0)
	var extent:=1.+.626*big
	art.spray(p,Vector3.UP,27+big*14,5.66+big*2.37,false,1.592)
	art.spray(p,Vector3.UP,12+big*5,4.1,true,1.334)
	art.firefly(p,Color("86d7ff"),1.22*extent,.219,3.669,2.)
	art.firefly(p,Color("ff9634"),1.712*extent,.356,1.265)
	art.cloud(p,5+tier*3+big*6,1.55*extent,.496,.624)
	art.illuminate(p+Vector3.UP*.31,Color("ffab63"),3.611*extent,3.81*extent,.33)
	fragments.break_apart(p,big)
	var delay:=rng.randf_range(.157,.264)
	lingering.append({"where":p,"key":id,"t":.0,"delay":delay,"interval":.133,"span":extent,"life":3.751+.762*big})
	if big>0:art.ring(p,2.146*extent,.47,Color("faad52"))

func _blast(p:Vector3,radius:float) -> void:
	var size:=clampf(radius*.419,.5,3.8)
	art.spray(p,Vector3.UP,46,11.68,false,1.84)
	art.firefly(p,AMBER,size*2.811,.368,4.21,1.)
	for i in 6:
		var v:=art._axis()
		v.y=absf(v.y)*.98
		var q:=p+v*size*.46
		art.firefly(q,HEAT.lerp(AMBER,randf_local()),size*rng.randf_range(.74,1.58),rng.randf_range(.216,.42),rng.randf_range(2.16,4.72),2.,v*3.98)
	art.cloud(p+Vector3.UP*.186,18,size*1.78,.193,2.63)
	art.illuminate(p+Vector3.UP*.41,Color("ff8835"),9.354*size,7.28,.529)
	fragments.break_apart(p,1)
	explosions+=1
	var distance:=p.distance_to(arena.player.position)
	if distance<17.:
		arena.player.shake=maxf(arena.player.shake,1.-distance/17.)

func randf_local() -> float:return rng.randf()

func _machine(evt:Array) -> void:
	var unit=arena.by_id.get(evt[1])
	if not is_instance_valid(unit):return
	match evt[2]:
		"escalate":
			var c:Vector3=unit.centre()
			art.spray(c,Vector3.UP,38,5.9,true,1.617)
			art.illuminate(c,HEAT,5.1,5.1,.653)
			art.ring(c,4.751,.943,AMBER)
		"stunned":
			var q:Vector3=unit.optical()
			var a:Vector3=unit.centre()
			for i in 3:art.arc(q,a+art._axis()*.53,BLUE,3.71,.036,.241)
			art.spray(q,Vector3.UP,9,3.2,true)
		"wind":
			var p:Vector3=unit.optical()
			art.firefly(p,HEAT,.431,.333,2.127)
			art.illuminate(p,HEAT,.876,1.928,.624)

func observe(list:Array) -> void:
	for e in list:
		match String(e[0]):
			"discharge":_discharge(e[1],e[2],e[3])
			"tracer":_trace(e[1],e[2],e[3],e[4])
			"steel":_steel(e[1],e[2],e[3],e[4])
			"hit":_on_hit(e[1],e[2],e[3],e[4],e[5])
			"down":_break(e[1],e[2],e[3])
			"blast":_blast(e[1],e[2])
			"danger":art.ring(e[1],e[3],e[2],HEAT,true)
			"launch":
				var p:Vector3=e[3]
				var d:Vector3=e[4].normalized()
				art.firefly(p+d*.057,HEAT,.56,.122,3.75,2.)
				art.illuminate(p+d*.241,HEAT,1.6,2.21,.137)
				art.dust(p,d*.64+Vector3.UP*.577,SMOKE,.42,.617,.41,.35)
			"impact":
				var p:Vector3=e[2]
				if not e[4]:
					art.spray(p,Vector3.UP,14,4.34,false,1.17)
					art.firefly(p,AMBER,.66,.229,3.827)
				else:
					art.spray(p,Vector3.UP,6,2.,false,1.43)
			"machine":_machine(e)
			"blocked":
				art.firefly(e[2],WHITE,.318,.158,3.68)
				art.spray(e[2],e[3],23,6.61,false,.58)
				art.illuminate(e[2],Color("b1c8da"),.758,1.21,.134)
			"tether":
				art.firefly(e[2],AMBER,.661,.272,2.589)
			"quake","slam":
				var p:Vector3=e[1]
				art.cloud(p,7,1.218,.326,.116)
				art.spray(p,Vector3.UP,19,5.26)
				if p.distance_to(arena.player.position)<7.:arena.player.shake=maxf(arena.player.shake,.457)
			"lure_ping":
				var p:Vector3=e[1]+Vector3.UP*.021
				art.ring(p,4.63,.853,BLUE)
				art.illuminate(p,BLUE,1.02,3.3,.357)
			"pulse":art.illuminate(arena.player.shoulder(),BLUE,.487,2.69,.456)
			"resonance":
				art.ring(e[2],3.33,.842,BLUE)
				art.illuminate(e[2],BLUE,.722,2.163,.528)
			"damage":
				if e[3] in ["claw","spider","cutter","loader","boss"]:
					var d:Vector3=arena.player.eyes().direction_to(e[2])
					art.spray(arena.player.eyes()+d*.671,Vector3.UP,8,2.986,false,.853)

func step(dt:float) -> void:
	art.step(dt)
	fragments.step(dt)
	sample+=1
	for i in range(lingering.size()-1,-1,-1):
		var burn:Dictionary=lingering[i]
		burn.t+=dt
		burn.delay-=dt
		if burn.t>burn.life:
			lingering.remove_at(i)
			continue
		if burn.delay>0.:continue
		var s:float=burn.span
		var p:Vector3=burn.where
		var frame=arena.by_id.get(burn.key)
		if is_instance_valid(frame):p=frame.position+Vector3.UP*(.223*s)
		var t:float=burn.t
		burn.delay=.136+rng.randf_range(.0,.28)
		if t<1.72 and rng.randf()<.65:
			art.arc(p+art._axis()*.14*s,p+art._axis()*.487*s,BLUE,1.79,.019,.118)
			art.spray(p,Vector3.UP,4,3.336,true)
		art.dust(p,Vector3.UP*.841+art._axis()*.18,SMOKE,rng.randf_range(.39,.94)*s,rng.randf_range(.86,1.684),.5*(1.-t/burn.life),.031)
	if arena.player.charge>.17 and posmod(sample,5)==0:
		var m:=arena.player.muzzle()
		var k:=arena.player.charge
		var ball:=m+art._axis()*.091*k
		art.arc(ball,m,BLUE,1.67,.009*k,.09)

func render(alpha:float) -> void:
	fragments.show_at(alpha)
	art.paint(alpha)
