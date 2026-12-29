extends "res://travel/voyage.gd"
## Two waterborne legs. Simulation never reads the rendered scene, wall
## clock, global input or hardware. The chart is shared with radar and pilot.
const Chart=preload("res://travel/sea/chart.gd")
const Pumps=preload("res://travel/sea/handling.gd")
const REFUGE:=[
	["out","接过红隼号","用移动键或左摇杆进退、转舵。沿红绿浮标驶离锚地。",532.],
	["locate","寻找漂流的保温箱","避开碎冰，进入橙色信标 180 米内。扫描定位救援物资。",973.],
	["lift","用舷侧绞车收回保温箱","靠近橙色闪灯，在 16 米内反推稳船。降到 9 km/h 以下再收绳。",973.],
	["land","把物资交给岸吊","绕行冰拱和搁浅船架，驶向东岸的黄色吊钩。在吊机下减速交接。",2160.],
	["lead","穿过西侧冰道","大冰山左侧有一条航道。用扫描仪确认冰缘与水流，跟随成对的引航灯。",3015.],
	["dock","停靠北面作业区","船头朝北，让右舷对准防撞轮。进入系泊区后反推到 6 km/h 以下。",3430.]]
const LEE:=[
	["tide","校对潮位","沿背风面驶离浮码头。靠近左边的黄黑潮位标，在 180 米内进行扫描。",418.],
	["first","穿过两道移动冰隙","留意横流。扫描显示按当前航速抵达时的冰隙，蓝色引导线随冰移动。",1403.],
	["hook","挂住漂走的测潮浮标","在橙色浮标旁反推稳船，靠近到 16 米内。船速低于 9 km/h 可以挂钩。",1702.],
	["tow","把浮标拖到下游锚位","转弯时给拖缆留出余量。在橙色标位稳船，松开缆绳。",2258.],
	["measure","测量下游冰隙","从 230 米内扫描两块挤压冰。根据预计抵达时的缺口修正船头方向。",2740.],
	["last","穿过升降井外的冰带","沿西侧绕开高耸的蓝冰山。接近最后的窄口时再次测量，留意横流。",3612.],
	["dock","把红隼号送到升降井","船头朝北。让右舷与升降井接驳台并排，降到 6 km/h 以下系缆。",3948.]]
const BUTTONS:=[[Inputs.RUN,"快航"],[Inputs.JUMP,"反推稳船"],[Inputs.SCAN,"扫描"],[Inputs.BASH,"视角"],[Inputs.LIGHT,"探照灯"]]
const BEATS:={"refuge":["","sea_box","sea_echo","sea_aboard","sea_supplied","sea_north"],"lee":["","sea_set","sea_marker","sea_towing","sea_anchor","sea_slot","sea_lift"]}
var route:Chart
var ship:=Pumps.new()
const SIGHTS:={"refuge":[[246.,-19.253,1.473],[1836.,24.,-1.249]],"lee":[[1396.,9.47,-1.035],[2888.,24.,-1.44]]}
var sightings:=[-1.,-1.]
var lee:=false
var itinerary:Array=[]
var step_id:=0
var job:=""
var target:=Vector2.ZERO
var way:=Vector2.ZERO
var stop_radius:=0.
var limit:=0.
var view
var external:=false
var beam:=true
var gaze:=Vector2.ZERO
var rest:=0.
var scan_age:=99.
var ring_origin:=Vector2.ZERO
var report:=""
var report_age:=99.
var gate_index:=-1
var expected:=Vector2.ZERO
var eta:=0.
var risk:=0.
var alarm:=0.
var strain:=0.
var shake:=0.
var flood:=0.
var salvage:=Vector2.ZERO
var salvage_at:=-100.
var grab_local:=Vector2.ZERO
var transfer:=Vector2.ZERO
var transfer_at:=-100.
var holding:=0.
var assist_timer:=0.
var noted:=false
var repairs:=0
var impacts:=0
var rescues:=0
var scans:=0

func build() -> void:
	lee=id=="lee"
	itinerary=LEE if lee else REFUGE
	route=Chart.new(lee)
	hints=BUTTONS.duplicate(true)
	external=false
	beam=lee
	_task(0,false)
	_update_nav()
	if visual:
		view=load("res://travel/sea/waters.gd").new()
		add_child(view)
		view.setup(self)
		camera=view.eye

func set_view() -> void:
	if view!=null:view.adjust()

func render(dt:float,alpha:float) -> void:
	if view!=null:view.draw_frame(dt,alpha)

func passage() -> Array:
	var entries:=[]
	for i in range(step_id+1):entries.append([itinerary[i][1],itinerary[i][2]])
	return entries

func _task(i:int,fresh:bool) -> void:
	step_id=i
	var line:Array=itinerary[i]
	job=line[0]
	stop_radius=0.
	limit=0.
	match job:
		"locate","tide":stop_radius=180.
		"measure":stop_radius=230.
		"hook","lift":
			stop_radius=16.
			limit=Pumps.LIMIT
		"tow","land":
			stop_radius=11.
			limit=Pumps.LIMIT
		"dock":
			stop_radius=11.
			limit=Pumps.AIRLOCK
	_pick_target()
	task(step_id+1,itinerary.size(),line[1],line[2],world(target))
	if fresh:
		var cue:String=BEATS[id][step_id]
		if not cue.is_empty():post(["beat",cue])
		if job!="lift":checkpoint(objective)

func _pick_target() -> void:
	match job:
		"tide":target=route.survey
		"locate","lift","hook":target=route.loose(elapsed)
		"measure":target=Vector2(route.gate(2,elapsed).x,route.gates[2])
		"land":target=route.pier+Vector2(0.,4.73)
		"tow":target=route.pier+Vector2(0.,13.71)
		"dock":target=route.berth
		_:target=route.lead(itinerary[step_id][3],elapsed)

func world(p:Vector2,h:=2.85) -> Vector3:
	return Vector3(p.x,h,-p.y)

func is_scan() -> bool:
	return job in ["tide","locate","measure"]

func ready_to_use() -> bool:
	if stop_radius<=0. or range_m>stop_radius:return false
	if is_scan():return true
	if speed>limit:return false
	if job=="dock":
		return absf(ship.heading)<.82 and ship.p.x>target.x-6.5
	return true

func simulate(dt:float,c:Inputs.Command) -> void:
	_look(c,dt)
	if c.tap(Inputs.LIGHT):
		beam=not beam
		post(["sound","sea_lamp"])
	shake=maxf(0.,shake-dt*1.86)
	alarm=maxf(0.,alarm-dt)
	assist_timer=maxf(0.,assist_timer-dt)
	scan_age+=dt
	report_age+=dt
	flood=route.weather(ship.p.y,elapsed)
	ship.tick(dt,c,route,elapsed,bool(options.get("assist",true)) and gear.difficulty<2,job=="tow")
	distance+=ship.p.distance_to(ship.last_p)
	# Trigger once at an approach distance adjusted for speed. Save the time
	# so that a photo, reload or dropped render frame cannot move the animal.
	for i in sightings.size():
		var north:float=SIGHTS[id][i][0]-ship.p.y
		if sightings[i]<.0 and north<39.5+ship.velocity.length()*1.79 and north>28.:
			sightings[i]=elapsed+1.66
	if ship.hit>1.95:_impact()
	if c.down(Inputs.LOAD):
		holding+=dt
		if holding>=1.1 and not noted:
			_recover(false)
			noted=true
	else:
		holding=0.
		noted=false
	_update_nav()
	if c.tap(Inputs.SCAN):_scan()
	if limit>0. and (c.tap(Inputs.INTERACT) or (c.down(Inputs.INTERACT) and ready_to_use())):
		if ready_to_use():_work()
		elif assist_timer<=0.:
			assist_timer=1.4
			if range_m>stop_radius:toast("再靠近一些  ·  距离 %d m"%ceili(range_m),2.)
			elif speed>limit:toast("船速过高  ·  反推稳船",2.1,true)
			else:toast("船头对准北方，右舷靠近码头",2.2)
	if stop_radius==0. and ship.p.y>=target.y:
		_task(step_id+1,true)
		_update_nav()
	if not finished:_feedback()
	strain=maxf(ship.strain,maxf(shake,.21*flood+.35*absf(ship.turn)+risk*.23))
	sound_state={"drive":ship.rpm,"rush":clampf(speed/Pumps.JETS,0.,1.),"strain":clampf(strain,0.,1.)}

func _look(c:Inputs.Command,dt:float) -> void:
	if c.tap(Inputs.BASH):
		external=not external
		gaze=Vector2.ZERO
		rest=0.
	if c.look.length_squared()>.0000001:
		rest=1.15
		gaze+=c.look
		gaze.x=clampf(gaze.x,-PI if external else -1.78,PI if external else 1.78)
		gaze.y=clampf(gaze.y,-.76 if external else -.96,.19 if external else .52)
	elif rest>0.:rest-=dt
	else:gaze=gaze.lerp(Vector2.ZERO,1.-exp(-dt*3.5))

func _update_nav() -> void:
	speed=ship.velocity.length()
	_pick_target()
	range_m=target.distance_to(ship.p)
	var scale_h:=clampf(range_m*.066,.0,29.)
	marker=world(target,(3.7 if job=="dock" else 2.11)+scale_h)
	var diff:=target.y-ship.p.y
	if absf(diff)<114.:way=target
	else:
		var lead_n:=ship.p.y+signf(diff)*clampf(52.+speed*3.1,52.,105.)
		way=route.lead(lead_n,elapsed+clampf(lead_n-ship.p.y,0.,108.)/maxf(speed,8.))
	gate_index=route.next_gate(ship.p.y)
	expected=Vector2.ZERO
	eta=0.
	if gate_index>=0:
		var gap:=route.gates[gate_index]-ship.p.y
		eta=maxf(0.,gap)/maxf(4.,ship.velocity.y)
		expected=route.gate(gate_index,elapsed+minf(eta,42.))
	_risk()

func _risk() -> void:
	risk=0.
	if speed<3.:return
	var v:=ship.velocity
	var p:=ship.p
	for k:float in [1.08,2.38,3.68]:
		var test:=p+v*k
		var bank:=route.section(test.y)
		var margin:=minf(test.x-bank.y,bank.z-test.x)
		if margin<5.8:risk=maxf(risk,1.-k*.16)
	for ob:Chart.Floe in route.buckets.get(floori(p.y/Chart.STRIP),[]):
		var pos:=ob.at(elapsed)
		var rel:=v-ob.velocity(elapsed)
		var t:=clampf((pos-p).dot(rel)/maxf(rel.length_squared(),.01),0.,4.3)
		var clear:=(p+v*t).distance_to(ob.at(elapsed+t))-ob.radius
		if clear<5.5 and pos.distance_to(p)>ob.radius:
			risk=maxf(risk,(1.-t*.148)*(1.-smoothstep(3.,5.5,clear)))
	if limit>0. and range_m<stop_radius+speed*speed*.12+speed*.77:
		risk=maxf(risk,.78*smoothstep(limit,limit+4.,speed))

func _scan() -> void:
	if scan_age<.36 and not (is_scan() and ready_to_use()):return
	scans+=1
	gear.totals.scans+=1
	scan_age=0.
	ring_origin=ship.p
	report_age=0.
	guide_for=maxf(guide_for,6.85)
	post(["sound","sea_radar"])
	if is_scan() and ready_to_use():
		match job:
			"tide":
				var water:=route.flow(route.survey,elapsed)
				report="潮位 %+.2f m   流速 %.1f kn"%[.64+.48*sin(elapsed*.026),water.length()*1.944]
			"locate":report="信标已锁定  ·  保温箱仍在漂流"
			"measure":report=_gap_report()
		toast(report,3.7)
		_task(step_id+1,true)
		_update_nav()
		return
	if is_scan() and range_m>stop_radius:
		report="靠近到 %d m 再校准"%int(stop_radius)
		toast(report,2.)
	elif gate_index>=0 and route.gates[gate_index]-ship.p.y<Chart.RADAR_SCAN:
		report=_gap_report()
		toast(report,3.)
	else:
		var flow:=route.flow(ship.p,elapsed)
		report="横流 %s %.1f kn"%["→" if flow.x>=0 else "←",absf(flow.x)*1.944]

func _gap_report() -> String:
	if gate_index<0:return "冰隙已通过"
	return "预计 %.0f s 抵达  ·  净宽 %.1f m"%[eta,expected.y]

func _work() -> void:
	match job:
		"lift","hook":
			salvage=target
			grab_local=ship.relative(target)
			salvage_at=elapsed
			if job=="hook":ship.moor_buoy(target)
			post(["sound","sea_hoist"])
			toast("拖钩已锁  ·  留意艇尾拖缆" if lee else "保温箱已固定在后甲板",2.75)
		"tow","land":
			transfer=ship.tug if lee else ship.p-ship.forward()*4.6
			transfer_at=elapsed
			post(["sound","sea_shackle"])
			toast("潮位标已锚定，接收到回波" if lee else "岸吊已接住保温箱",2.65)
			rescues+=1
		"dock":
			ship.velocity=Vector2.ZERO
			ship.lever=0.
			ship.dp=true
			speed=0.
			post(["sound","sea_bitts"])
			complete()
			return
	_task(step_id+1,true)
	_update_nav()

func _impact() -> void:
	var damage:=clampf((ship.hit-1.9)*[1.99,3.45,4.65][clampi(gear.difficulty,0,2)],.05,72.)
	ship.contact=.78
	integrity=maxf(0.,integrity-damage)
	shake=clampf(ship.hit*.096,.06,1.)
	impacts+=1
	gear.totals.impacts+=1
	post(["sound","sea_crush" if ship.hit>6. else "sea_rub"])
	if integrity<=.0:
		_recover(true)
	elif damage>4.:
		toast(("撞冰" if ship.last_struck=="ice" else "擦撞岸壁")+"  ·  船体 −%d"%roundi(damage),2.3,true)

func _recover(broken:bool) -> void:
	# Keep every completed objective. Return to the nearest previous chart
	# fix in open water, even after overshooting a mandatory low-speed job.
	var y:=minf(ship.p.y-9.,target.y-42.)
	var point:=Vector2.ZERO
	for anchor in route.recovery:
		if anchor>y:break
		var spot:=route.lead(anchor,elapsed)
		if route.ice_free(spot,12.,elapsed):point=spot
	var guide:=route.lead(point.y+23.,elapsed+2.)
	ship.reset(point,atan2(guide.x-point.x,guide.y-point.y))
	ship.current=route.flow(ship.p,elapsed)
	ship.released=false
	gaze=Vector2.ZERO
	guide_for=9.
	assist_timer=2.
	if broken:
		integrity=100.
		repairs+=1
		gear.totals.repairs+=1
		toast("已脱离冰缘，水密隔舱修复",3.2)
	else:toast("已返回上一处安全水域",2.65)
	post(["sound","sea_reset"])

func _feedback() -> void:
	interaction=""
	use_button=Inputs.INTERACT
	symbols.clear()
	hints[0]=BUTTONS[0]
	hints[4]=BUTTONS[4]
	if holding>.0 or ship.scrape>0. or (range_m>65. and ship.p.y>target.y+30.):
		hints[4]=[Inputs.LOAD,"按住脱困"]
	if holding>.12 and not noted:
		use_button=Inputs.LOAD
		interaction="返回安全水域  %d %%"%mini(100,int(holding*91.))
		return
	if stop_radius>0. and range_m<stop_radius+38.:
		guide_for=maxf(.85,guide_for)
	if is_scan() and ready_to_use():
		use_button=Inputs.SCAN
		interaction={"tide":"读取潮位和流向","locate":"搜寻保温箱信标","measure":"测量移动冰隙"}[job]
	elif limit>0.:
		if range_m<stop_radius+speed*speed*.14+speed+5. and speed>limit:
			use_button=Inputs.JUMP
			interaction="反推稳船，降到 %d km/h"%roundi(limit*3.6)
		elif ready_to_use():
			interaction={"lift":"收回保温箱","hook":"连接拖缆","tow":"放锚并解缆","land":"交给岸吊","dock":"系上缆绳"}[job]
		elif job=="dock" and range_m<stop_radius and assist_timer<=0.:
			toast("船头对准北方，右舷靠近码头",1.95)
			assist_timer=2.8
	if guide_for>0. and range_m>169. and way.distance_to(target)>82.:
		signal_point("航道",world(way,1.17),0)
	if scan_age<6.2:
		if gate_index>=0:
			var gap:=route.gates[gate_index]-ship.p.y
			if gap<Chart.RADAR_SCAN and gap>16. and job!="measure":
				signal_point("预计 %.1f m"%expected.y,world(Vector2(expected.x,route.gates[gate_index]),3.27),3)
		elif risk>.41 and range_m>70.:
			signal_point("冰缘",world(ship.p+ship.velocity*1.95,1.),2)
	if risk>.64 and alarm<=0. and (limit<=0. or range_m>70.):
		post(["sound","sea_watch"])
		alarm=3.5

func safe() -> bool:
	return ship.contact<.35 and holding<.12 and integrity>0.

func serialize() -> Dictionary:
	return {
		"step":step_id,"sightings":sightings.duplicate(),"ship":ship.pack(),"integrity":integrity,
		"view":[external,beam,gaze.x,gaze.y,rest],
		"fix":[scan_age,ring_origin.x,ring_origin.y,report,report_age],
		"salvage":[salvage.x,salvage.y,salvage_at,transfer.x,transfer.y,transfer_at,grab_local.x,grab_local.y],
		"meters":[repairs,impacts,rescues,scans],"alarm":alarm,"shake":shake
	}

func restore(s:Dictionary) -> void:
	ship.unpack(s.ship)
	sightings=s.get("sightings",[-1.,-1.]).duplicate()
	integrity=s.integrity
	external=s.view[0]
	beam=s.view[1]
	gaze=Vector2(s.view[2],s.view[3])
	rest=s.view[4]
	scan_age=s.fix[0]
	ring_origin=Vector2(s.fix[1],s.fix[2])
	report=s.fix[3]
	report_age=s.fix[4]
	salvage=Vector2(s.salvage[0],s.salvage[1])
	salvage_at=s.salvage[2]
	transfer=Vector2(s.salvage[3],s.salvage[4])
	transfer_at=s.salvage[5]
	grab_local=Vector2(s.salvage[6],s.salvage[7])
	repairs=int(s.meters[0])
	impacts=int(s.meters[1])
	rescues=int(s.meters[2])
	scans=int(s.meters[3])
	alarm=s.alarm
	shake=s.shake
	flood=route.weather(ship.p.y,elapsed)
	_task(clampi(int(s.step),0,itinerary.size()-1),false)
	_update_nav()
	_feedback()

