extends Node3D
## EF-4 alignment. Survey optics are used to restart the circuits without
## connecting the remote shutdown bus. Coherent light is harmless to the suit.
const G=preload("ef4.gd")
const Render=preload("lens_render.gd")
const H6=preload("res://assets/habitat/habitat.gd")
const Dock=preload("res://assets/machines/berth.gd")
const SECONDS:=.3667
const ACQUIRE:=.84
var banks:Dictionary={}
var handles:Dictionary={}
var current:Dictionary={}
var guided:=.0
var habitat:H6
var transit:Dock
var active_bank:=""
var test_mask:=0
var seen_mask:=-1
var seat_leds:=[]

func mount(run)->void:
	if not run.program.has("align"):run.program.align={}
	for def in run.data.encounters.optics:
		var machine:=G.new()
		machine.make(def)
		var key:String=def.key
		var initial:=[]
		for i in machine.n:
			var h:Dictionary=def.points[i+1]
			initial.append(int(h.blade))
			handles[h.key]=[key,i+1]
		if not run.program.align.has(key):
			run.program.align[key]={"blades":initial,"index":-1,"links":0,"phase":.0,"held":.0,"turns":0,"pings":0,"shots":0}
		var q:Dictionary=run.program.align[key]
		for attr in ["index","links","turns","pings","shots"]:q[attr]=int(q[attr])
		for i in q.blades.size():q.blades[i]=int(q.blades[i])
		var b:={"q":q,"id":key,"graph":machine,"rig":null,"letter":def.letter,"trail":{},"first":true,"spans":[],"hint":{},"remind":-1,"mismatch":false}
		banks[key]=b
		_evaluate(b)
		if run.visual:
			b.rig=Render.new()
			add_child(b.rig)
			b.rig.build(run,b)
	if not run.program.has("chamber"):run.program.chamber={"charge":.0,"samples":0,"amber":.0}
	if run.visual:
		transit=Dock.new()
		add_child(transit)
		transit.setup()
		transit.set_pressure(4.6,1.04)
		transit.set_glazing(.27)
		habitat=H6.new()
		add_child(habitat)
		habitat.setup()
		habitat.clock_start=16.*3600.+17.*60.+18.
		habitat.set_pressure(1.04)
		habitat.set_glazing(.154)
		_seat_pilots(run)
		_configure(run)
		display(run,1.)


func _seat_pilots(run)->void:
	var waiting:=StandardMaterial3D.new()
	waiting.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	waiting.albedo_color=Color("ff9237")
	waiting.emission_enabled=true
	waiting.emission=Color("ff7a14")
	waiting.emission_energy_multiplier=1.37
	var ready:StandardMaterial3D=waiting.duplicate()
	ready.albedo_color=Color("6dffab")
	ready.emission=Color("03fa73")
	ready.emission_energy_multiplier=1.99
	var stripe:=BoxMesh.new()
	stripe.size=Vector3(.012,.042,.362)
	for i in 6:
		var c:Vector3=run.data.markers["seat_"+str(i+1)]
		var side:=signf(c.x)
		var led:=MeshInstance3D.new()
		led.mesh=stripe
		led.position=Vector3(c.x+side*.108,1.144,c.z)
		led.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(led)
		var check:=Node3D.new()
		check.transform=Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(c.x+side*.285,.382,c.z))
		add_child(check)
		for item in [[-.027,-.056,.081,-.714],[.062,-.023,.164,.936]]:
			var seg:=MeshInstance3D.new()
			var quad:=BoxMesh.new()
			quad.size=Vector3(item[2],.019,.012)
			seg.mesh=quad
			seg.rotation.z=item[3]
			seg.position=Vector3(.086+item[0],.226+item[1],.0)
			seg.material_override=ready
			seg.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			check.add_child(seg)
		seat_leds.append([led,check,waiting,ready])

func _configure(run)->void:
	if habitat:habitat.set_quality(int(run.settings.get("quality",2)))

func _evaluate(b:Dictionary)->void:
	var g:G=b.graph
	var q:Dictionary=b.q
	b.trail=g.trace(q.blades)
	b.hint=g.suggest(q.blades,q.links) if q.links!=g.goal else {}
	var d:Array=b.hint.get("turns",[])
	b.remind=int(d[0][0]) if d.size()>0 else -1

func _segment(run,b:Dictionary,start:Vector3,dir:Vector3,limit:float,to:int)->void:
	var end:=start+dir*limit
	var hit:Dictionary=run.arena.ray(start+dir*.012,end)
	if not hit.is_empty():
		end=hit.position
		if to>0 and limit-start.distance_to(end)>.011:
			b.mismatch=true
			to=-1
	b.spans.append({"a":start,"b":end,"to":to})

func _draw_path(run,b:Dictionary)->void:
	var g:G=b.graph
	var q:Dictionary=b.q
	b.spans.clear()
	b.mismatch=false
	for step0 in b.trail.steps:
		var at:int=step0[0]
		var to:int=step0[2]
		var dir:Vector3=G.SIDES[step0[1]]
		var origin:Vector3=g.source_pos if at==0 else g.points[at].p
		if at>0 and q.index==at:
			var motion:=smoothstep(.0,SECONDS,q.phase)
			dir=dir.rotated(Vector3.UP,(1.-motion)*PI*.5)
			_segment(run,b,origin,dir,61.,-1)
			return
		var length:=61.
		if to>=0:
			length=origin.distance_to(g.points[to].p)
			if to==0:length-=.788
			elif to>g.n:length-=.441
		_segment(run,b,origin,dir,length,to)
		if b.mismatch:break

func turn(run,id:String,shot:=false)->bool:
	if id not in handles:return false
	var slot:Array=handles[id]
	var key:String=slot[0]
	var i:int=slot[1]
	if run.active_step()!=key or run.flags.get(key,false):return true
	var b:Dictionary=banks[key]
	var q:Dictionary=b.q
	if q.index>0:return true
	q.blades[i-1]=posmod(int(q.blades[i-1])+1,4)
	q.phase=.0
	q.index=i
	q.held=.0
	q.turns+=1
	if shot:q.shots+=1
	_evaluate(b)
	run._push(["sound","h42_lock"])
	run.route_delay=.0
	return true

func help(run)->bool:
	var stage:String=run.active_step()
	if stage not in banks:return false
	var b:Dictionary=banks[stage]
	var q:Dictionary=b.q
	q.pings+=1
	guided=11.78
	var tips:Array=b.hint.get("turns",[])
	if tips.size()>0:
		var next:Array=tips[0]
		run._push(["hint","%s   /   转动 %d 档，让光射向%s"%[b.graph.points[next[0]].number,next[1],G.TEXT[next[2]]]])
		run.route_delay=.0
	else:run._push(["hint","保持光路，等待接收器确认"])
	return true

func suggestion()->String:
	if current.is_empty():return ""
	if current.q.index>0 or current.remind<=0:return ""
	return current.graph.points[current.remind].key

func _latch(run,b:Dictionary,index:int)->void:
	var g:G=b.graph
	var q:Dictionary=b.q
	q.held=.0
	q.links=int(q.links)|(1<<index)
	_evaluate(b)
	q.index=-1
	run.autosave=true
	run.route_delay=.0
	run._push(["sound","h42_find"])
	var end:Dictionary=g.points[g.n+index+1]
	run._push(["resonance",b.id,end.p])
	if q.links==g.goal:
		run.flags[b.id]=true
		run._push(["hint","%s 线接通   /   正在恢复照明"%b.letter])
		run.refresh()
	else:
		run._push(["hint","%s 端已锁定   /   把光引到另一端"%end.number])
		run.flags[b.id+"_"+str(index+1)]=true
		run.refresh()

func _guide(run)->void:
	if current.is_empty():return
	var b:=current
	var g:G=b.graph
	var would:int=b.remind
	if would>0:
		# Ordinary navigation shows the lit blade. After a pulse the destination
		# switches to the first relevant mirror in a minimum-click solution.
		if guided>.0 or run.gear.difficulty==0:
			run.marker=g.points[would].p
		else:
			var at:=1
			for item in b.trail.steps:
				if item[2]>0 and item[2]<=g.n:at=item[2]
				if at==would:break
			run.marker=g.points[at].p
	elif b.trail.end>=0:run.marker=g.points[g.n+1+int(b.trail.end)].p

func step(run,dt:float)->void:
	guided=maxf(.0,guided-dt)
	var stage:String=run.active_step()
	var later:bool=active_bank!=stage
	if later:
		active_bank=stage
		current=banks.get(stage,{})
		guided=.0
		if not current.is_empty():
			run._push(["tip","reflect"])
			run.route_delay=.0
	for key in banks:
		var b:Dictionary=banks[key]
		var before:bool=run.flags.get(key,false)
		if not before and stage!=key:continue
		var q:Dictionary=b.q
		if b.first or q.index>0:
			if q.index>0:
				q.phase+=dt
				if q.phase>=SECONDS:
					q.index=-1
					q.phase=.0
					run.route_delay=.0
			_draw_path(run,b)
			b.first=false
		if stage!=key or before:continue
		var receptor:int=b.trail.end
		if receptor>=0 and q.index<0 and not b.mismatch and (int(q.links)&(1<<receptor))==0:
			q.held+=dt
			if q.held>=ACQUIRE:_latch(run,b,receptor)
		else:q.held=.0
		_guide(run)
	var st:Dictionary=run.program.chamber
	st.charge=move_toward(st.charge,1. if run.flags.get("pressure",false) else .0,dt/6.874)
	if st.charge>=1. and not run.flags.get("balanced",false):
		run._push(["sound","h42_lock"])
		run.mark("balanced")
		run.autosave=true
	test_mask=0
	for index in 6:
		if run.flags.get("seat_"+str(index+1),false):test_mask|=1<<index
	st.samples=test_mask
	st.amber=move_toward(st.amber,1. if run.flags.get("ray_b",false) else .0,dt*.628)

func display(run,alpha:float)->void:
	for key in banks:
		var b:Dictionary=banks[key]
		if not b.rig:continue
		var done:bool=run.flags.get(key,false)
		var on:bool=run.active_step()==key or done
		var time:float=b.q.phase-(1.-alpha)/60.
		b.rig.pose(run,b,on,done,alpha,smoothstep(.0,SECONDS,time))
	if not habitat:return
	var st:Dictionary=run.program.chamber
	var e:float=st.amber
	if int(st.samples)!=seen_mask:
		seen_mask=int(st.samples)
		for i in seat_leds.size():
			var parts:Array=seat_leds[i]
			var confirmed:bool=(seen_mask&(1<<i))!=0
			parts[0].material_override=parts[3] if confirmed else parts[2]
			parts[1].visible=confirmed
	habitat.pose(run.sector_seconds)
	habitat.set_lights(.126+.874*e,.801)
	habitat.set_pressure(lerpf(1.04,4.6,smoothstep(.0,1.,st.charge)))
	transit.set_lights(.128+.872*e,.792)
	transit.set_dock(.0,.0,.0,.0,.0,run.sector_seconds)

func panel()->Dictionary:
	if current.is_empty():return {}
	var g:G=current.graph
	var b:=current
	var q:Dictionary=b.q
	var total:=g.points.size()-g.n-1
	var locked:=0
	for i in total:
		if int(q.links)&(1<<i):locked+=1
	return {"graph":g,"bank":b,"lit":locked,"total":total,"pulse":guided>.0,"ratio":q.held/ACQUIRE}
