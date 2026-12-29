extends "res://travel/voyage.gd"
## H42 subsea operations. No scene, input service or audio dependencies in
## simulation mode. The same Command stream drives real play and verification.
const Chart=preload("res://travel/trench/chart.gd")
const Keel=preload("res://travel/trench/keel.gd")
const VISUAL:="res://travel/trench/water.gd"
const FREE:=0
const ALIGN:=1
const TOOLS:=2
const WORK:=3
const SCAN_RADIUS:=18.5
const WHEEL_SPEED:=1.68
const GRAB_WHEN:=.599
const DROP_WHEN:=.411
const SEVER_WHEN:=.684
const DOCK_WHEN:=.871
const SKIP_RADIUS:=4.17
const CABLE_TOLERANCE:=1.15
const U=Vector3.UP
const F=Vector3.BACK
const L=Vector3.RIGHT
const TOOL_NAME:={"collect":"左爪","unload":"左爪","cut":"剪钳","bearing":"收听阵面","signal":"接收器",
	"tune":"定位环","valve":"手轮","port":"湿式插头","pair":"检修爪","release":"推杆","clip":"送线爪"}
var chart:Chart
var sub:=Keel.new()
var ocean
var goal:Dictionary
var cursor:=0
var mode:=FREE
var phase:=.0
var last_phase:=.0
var wp:=0
var pursuit:=Vector3.ZERO
var near_target:=false
var separation:=.0
var ready_to_work:=false
var dial:=.0
var latch_angle:=.0
var error_angle:=.0
var selected:=0
var selector:=.0
var identified:=false
var chain:=false
var abort_align:=false
var lamp:=true
var dim:=false
var zoom:=.0
var sonar:=.0
var pulse_origin:=Vector3.ZERO
var cooldown:=.0
var assist:=true
var marks_seen:=0
var impact_delay:=.0
var thermal:=.0
var scar:=.0
var pullback:=.0
var resets:=0
var retry_delay:=.0
var arrived:=false
var contact:=false
var sound_delay:=.0
var last_hint:=.0
var started:=false
var lead_from:=-1
var secured:=0
var holding:=false
var snap_from:=Vector3.ZERO
var snap_yaw:=.0
var snap_pitch:=.0
var duration:=.0
var snap_time:=.0
var safe_pos:=Vector3.ZERO
var safe_yaw:=.0
var safe_pitch:=-.177
var old_marker:=Vector3.ZERO
var story_flags:={}
var trace_ticks:=0
var choice_cancel:=false
var last_event:=""
var channel_time:=.0
var passes:=PackedFloat32Array()
var message_end:=.0

func build()->void:
	chart=Chart.new()
	chart.create(id)
	sub.chart=chart
	assist=options.get("assist",true)
	safe_yaw=chart.entry_bearing
	sub.reset(Vector3.ZERO,safe_yaw)
	passes.resize(chart.stations.size())
	passes.fill(-1.)
	_activate(0,false)
	if visual:
		ocean=load(VISUAL).new()
		add_child(ocean)
		ocean.build(self)
		camera=ocean.camera
		camera.current=true

func set_view()->void:
	assist=options.get("assist",true)
	if ocean:ocean.set_view()

func render(dt:float,alpha:float)->void:
	if ocean:ocean.render(dt,alpha)

func _event(sound:String)->void:
	last_event=sound
	post(["sound",sound])

func _beat(name0:String)->void:
	if name0.is_empty() or story_flags.has(name0):return
	story_flags[name0]=elapsed
	post(["beat",name0])

func _remember()->void:
	safe_pos=sub.hull
	safe_yaw=sub.yaw
	safe_pitch=sub.pitch

func _activate(index:int,load_only:bool)->void:
	cursor=clampi(index,0,chart.stations.size()-1)
	goal=chart.stations[cursor]
	if not load_only:
		wp=0
		mode=TOOLS if goal.locked else FREE
		phase=.0
		last_phase=.0
		ready_to_work=false
		near_target=false
		contact=false
		arrived=false
		identified=false
		selected=1-int(goal.valid) if goal.k=="pair" else 0
		selector=.0
		dial=.0
		latch_angle=.0
		abort_align=false
		chain=false
		choice_cancel=false
		sonar=minf(sonar,1.76)
		pullback=.0
		if goal.keep:
			dim=chart.dark
			sub.reset(goal.p,goal.yaw,goal.cam)
		_tether()
		_navigation()
		task(cursor+1,chart.stations.size(),goal.title,goal.note,marker)
	else:
		_tether()
		_navigation()
	_refresh()

func _tether()->void:
	sub.deploy_limit=.0
	if id=="suture" and holding and lead_from>=0:
		sub.lead_point=chart.stations[lead_from].p
		var limit:=sub.lead_point.distance_to(goal.p)*CABLE_TOLERANCE
		sub.deploy_limit=limit+3.9
	sub.read_elevation()

func _advance()->void:
	if finished:return
	_beat(goal.after)
	if goal.k=="collect":
		holding=true
		lead_from=cursor
	if goal.k=="unload":
		holding=false
		lead_from=-1
	if goal.k=="clip":
		lead_from=cursor
		secured+=1
	passes[cursor]=elapsed
	if not goal.hint.is_empty():toast(goal.hint,2.76)
	if goal.k in ["cut","valve","tune","pair","clip","port","release","unload"]:
		gear.totals.repairs+=1
	_event("h42_done" if not goal.scan else "h42_echo")
	_remember()
	if cursor+1>=chart.stations.size():
		interaction=""
		symbols.clear()
		complete()
		return
	var note:String=goal.tag
	_activate(cursor+1,false)
	if not note.is_empty():checkpoint(note)

func _navigation()->void:
	var radius:float=goal.radius
	if goal.k in ["listen","echo"]:
		radius+=[1.6,.0,-.49][gear.difficulty]
	elif not goal.scan:
		radius+=[.61,.0,-.27][gear.difficulty]
	separation=sub.hull.distance_to(goal.p)
	near_target=separation<=radius
	var via:Array=goal.via
	while wp<via.size():
		var aim:Vector3=via[wp]
		var next:Vector3=goal.p if wp+1>=via.size() else via[wp+1]
		var close:=sub.hull.distance_to(aim)<SKIP_RADIUS
		var passed:bool=(sub.hull-aim).dot(next-aim)>.0
		if close or passed or near_target:wp+=1
		else:break
	pursuit=goal.p if wp>=via.size() else via[wp]
	var dir:=absf(sub.heading_error(goal.p))
	var err:=absf(wrapf(goal.yaw-sub.yaw,-PI,PI))
	ready_to_work=near_target and (goal.scan or err<1.39 or dir<1.48 or separation<1.92 or assist)
	if mode!=FREE:ready_to_work=true
	marker=pursuit
	range_m=separation
	if mode!=FREE:
		marker=Vector3.INF
		range_m=.0 if mode!=ALIGN else separation
	elif ready_to_work and goal.k not in ["echo","listen","choice"]:
		marker=Vector3.INF
	elif near_target:marker=goal.p+U*.339

func direction()->float:
	return sub.heading_error(pursuit)

func range_to_guide()->float:
	return sub.hull.distance_to(pursuit)

func here_depth()->float:
	return chart.datum-sub.hull.y

func is_dial()->bool:
	return mode==TOOLS and goal.dial

func is_pair()->bool:
	return mode==TOOLS and goal.k=="pair"

func is_tuning()->bool:
	return is_dial() and goal.k in ["bearing","signal"]

func tolerance()->float:
	return [.217,.137,.087][gear.difficulty]*(.89 if is_tuning() else 1.)

func aligned()->bool:
	return absf(error_angle)<tolerance()

func pulse_radius()->float:
	return maxf(.0,(3.7-sonar)*15.4)

func _refresh()->void:
	error_angle=wrapf(goal.target-dial,-PI,PI)
	_symbols()
	_prompts()

func _symbols()->void:
	symbols.clear()
	if mode!=FREE:return
	if guide_for>.0 and wp<goal.via.size() and separation<41.:
		signal_point("作业点",goal.p,0)
	if sonar>.0:
		for entry in chart.records:
			if marks_seen&(1<<int(entry.i)):continue
			var p:Vector3=entry.p
			if p.distance_to(sub.hull)<31.6 and p.distance_to(pulse_origin)<pulse_radius()+1.73:
				signal_point(entry.title,p,0)
		for vent:Array in chart.vents:
			var top:Vector3=vent[0]
			if top.distance_to(sub.hull)<17. and top.distance_to(pulse_origin)<pulse_radius():
				signal_point("喷口",top+U*.56,2)
		for line:Array in chart.overhead:
			var hook:=Chart.hook_location(line,elapsed,cursor)
			if hook.distance_to(sub.hull)<18. and hook.distance_to(pulse_origin)<pulse_radius():signal_point("吊钩",hook,2)
		for tool:Array in chart.drills:
			var blade:Vector3=tool[0]-U*4.17
			if blade.distance_to(sub.hull)<20. and blade.distance_to(pulse_origin)<pulse_radius():signal_point("刀头",blade,2)
	if sub.strain>.5 and sub.deploy_limit>.0:signal_point("最后一处固定点",sub.lead_point,1)
	if ready_to_work and not goal.scan and wp>=goal.via.size():
		signal_point(goal.verb,goal.p+Basis(U,goal.yaw)*Vector3(.0,1.16,1.28),3)

func _prompts()->void:
	interaction=""
	use_button=Inputs.INTERACT
	if mode==FREE:
		hints=[[Inputs.JUMP,"上浮"],[Inputs.CROUCH,"下潜"],[Inputs.SCAN,"声呐"],[Inputs.RUN,"加推"],[Inputs.LIGHT,"灯"]]
		if dim:hints[4]=[Inputs.AIM,"近摄"]
		if sub.hazard!="" or integrity<64. or sub.strain>.65:hints[4]=[Inputs.LOAD,"长按脱困"]
		if ready_to_work:
			match goal.k:
				"listen","echo":
					use_button=Inputs.SCAN
					interaction=goal.verb
				"pass":pass
				"choice":interaction=goal.verb
				_:interaction="稳定艇身  ·  "+goal.verb
		elif near_target:interaction="朝向作业点"
		elif separation<18. and (sub.floor_m<.19 or sub.impact>.8):
			use_button=Inputs.JUMP
			interaction="上浮越过障碍"
		else:
			for entry in chart.records:
				if marks_seen&(1<<int(entry.i)):continue
				if sub.hull.distance_to(entry.p)<9.47:
					use_button=Inputs.SCAN
					interaction="扫描  ·  "+entry.title
					break
	elif mode==ALIGN:
		hints=[[Inputs.LOAD,"取消对位"]]
	elif mode==TOOLS:
		hints=[[Inputs.FIRE,"执行"],[Inputs.AIM,"近摄"]]
		if goal.dial:
			hints=[[Inputs.LEFT,"向左转"],[Inputs.RIGHT,"向右转"],[Inputs.INTERACT,"确认"]]
			interaction="锁定三脉冲" if is_tuning() else "扣紧定位环"
			if not aligned():interaction=""
		elif goal.k=="pair":
			hints=[[Inputs.LEFT,"上一根"],[Inputs.RIGHT,"下一根"],[Inputs.SCAN,"检查管线"],[Inputs.FIRE,"压合卡扣"]]
			interaction="压合选中的卡扣"
			use_button=Inputs.FIRE
		else:
			interaction=goal.verb
			use_button=Inputs.FIRE
		if not goal.keep:hints.append([Inputs.LOAD,"退出"])
	else:hints=[[Inputs.AIM,"近摄"]]

func _ping()->void:
	if cooldown>.0 and not (near_target or is_pair()):return
	pulse_origin=sub.hull
	sonar=3.7
	cooldown=1.3
	guide_for=maxf(guide_for,6.4)
	_event("h42_ping")
	gear.totals.scans+=1
	if mode==FREE:
		for entry in chart.records:
			var flag:=1<<int(entry.i)
			if marks_seen&flag:continue
			if sub.hull.distance_to(entry.p)<SCAN_RADIUS:
				marks_seen|=flag
				toast(entry.title+"   /   "+entry.body,5.28)
				_event("h42_find")
				break

func _start_align(automatic:bool)->void:
	mode=ALIGN
	phase=.0
	last_phase=.0
	snap_time=.0
	snap_from=sub.hull
	snap_yaw=sub.yaw
	snap_pitch=sub.pitch
	duration=maxf(.39,minf(2.72,separation/1.33+.31))
	duration=maxf(duration,absf(wrapf(goal.yaw-sub.yaw,-PI,PI))*.52)
	chain=automatic and not (goal.dial or goal.k=="pair")
	sub.velocity=Vector3.ZERO
	sub.thrust=Vector3.ZERO
	sub.helm=.0
	arrived=true
	_event("h42_trim")

func _align_step(dt:float,c:Inputs.Command)->void:
	if c.tap(Inputs.LOAD) or c.axes.y<-.81:
		_cancel()
		return
	if c.tap(Inputs.FIRE) and not (goal.dial or goal.k=="pair"):chain=true
	snap_time=minf(duration,snap_time+dt)
	var portion:=smoothstep(.0,duration,snap_time)
	sub.hull=snap_from.lerp(goal.p,portion)
	sub.yaw=lerp_angle(snap_yaw,goal.yaw,portion)
	sub.pitch=lerpf(snap_pitch,goal.cam,portion)
	sub.thrust.z=.174*(1.-portion)
	sub.read_elevation()
	if snap_time<duration:return
	mode=TOOLS
	sub.reset(goal.p,goal.yaw,goal.cam)
	_event("h42_locked")
	if chain:_actuate()

func _cancel()->void:
	mode=FREE
	phase=.0
	chain=false
	pullback=.0
	retry_delay=.48
	zoom=.0
	_event("h42_abort")

func _actuate()->void:
	if goal.dial and not aligned():
		if last_hint<.01:
			toast("找出三个紧挨的峰，再确认。" if is_tuning() else "把两个白色标记转到一起。",1.85)
			last_hint=1.6
		return
	if goal.k=="pair" and selected!=goal.valid:
		if last_hint<.01:
			identified=true
			toast("联锁保护  ·  供气管在橙色卡箍里面" if goal.valid==0 else "联锁保护  ·  加热电缆是黑色的",2.65,true)
			_event("h42_interlock")
			last_hint=1.84
		return
	if goal.k=="signal":
		_advance()
		return
	contact=false
	mode=WORK
	phase=.0
	last_phase=.0
	latch_angle=dial
	_event("h42_arm" if not goal.dial else "h42_lock")

func _tools(dt:float,c:Inputs.Command)->void:
	if c.tap(Inputs.LOAD) and not goal.keep:
		_cancel()
		return
	if goal.dial:
		var stick:float=-c.axes.x*WHEEL_SPEED*dt
		var gain:=.47 if c.down(Inputs.AIM) else 1.
		dial=wrapf(dial+(stick-c.look.x*1.072)*gain,-PI,PI)
		error_angle=wrapf(goal.target-dial,-PI,PI)
		if absf(error_angle)<.04 and absf(c.axes.x)<.016 and absf(c.look.x)<.0012:dial=goal.target
		if aligned() and not identified:
			_event("h42_tone" if is_tuning() else "h42_notch")
			identified=true
		elif absf(error_angle)>tolerance()*1.74:identified=false
	elif goal.k=="pair":
		var index:=selected
		selector=clampf(selector+c.look.x*2.79,-.4,.4)
		if c.axes.x<-.41 or c.tap(Inputs.LEFT) or selector<-.254:index=0
		if c.axes.x>.41 or c.tap(Inputs.RIGHT) or selector>.254:index=1
		if selected!=index:
			selected=index
			selector=.0
			_event("h42_sel")
		if c.tap(Inputs.SCAN):
			identified=true
			toast("左侧为供气管，右侧为加热电缆。",2.31)
	if c.tap(Inputs.FIRE) or c.tap(Inputs.INTERACT):_actuate()


func _work(dt:float)->void:
	last_phase=phase
	phase=clampf(phase+dt/maxf(.02,goal.duration),.0,1.)
	var threshold:=.572
	match goal.k:
		"collect":threshold=GRAB_WHEN
		"unload":threshold=DROP_WHEN
		"cut":threshold=SEVER_WHEN
		"port":
			threshold=DOCK_WHEN
			sub.hull=Vector3(goal.p)+F*(.84*smoothstep(.0,.457,phase))
			sub.read_elevation()
	if phase>=threshold and not contact:
		contact=true
		match goal.k:
			"collect":_event("h42_grab")
			"unload":_event("h42_release")
			"cut":_event("h42_shear")
			"port":
				_event("h42_dock")
				_beat(goal.after)
			"pair","clip":_event("h42_snap")
			_:_event("h42_mech")
	if phase>=1.:_advance()

func _hit(amount:float)->void:
	if impact_delay>.0:return
	var loss:float=amount*[.536,1.,1.388][gear.difficulty]
	integrity=maxf(.0,integrity-loss)
	impact_delay=1.28
	scar=1.
	gear.totals.impacts+=1
	_event("h42_clash")
	if integrity<=.0:_rescue(true)

func _rescue(lost:bool)->void:
	var pull:=safe_pos
	var heading:=safe_yaw
	if cursor==0:
		pull=Vector3.ZERO
		heading=chart.entry_bearing
	sub.reset(pull,heading,safe_pitch)
	mode=FREE
	phase=.0
	last_phase=.0
	pullback=.0
	impact_delay=2.81
	thermal=.0
	retry_delay=.84
	sonar=.0
	zoom=.0
	chain=false
	wp=0
	resets+=1
	integrity=maxf(integrity,[91.,78.,69.][gear.difficulty])
	scar=.61
	guide_for=8.
	toast("保护装置启动，已收回至上个作业点。" if lost else "脐缆已收紧，回到上一处安全位置。",3.32,lost)
	_event("h42_retrieve")
	_navigation()

func _free(dt:float,c:Inputs.Command)->void:
	if retry_delay<.01:
		if c.down(Inputs.LOAD):pullback+=dt
		else:pullback=maxf(.0,pullback-dt*3.91)
	if pullback>.84:
		_rescue(false)
		return
	var thrust:=Vector3(-c.axes.x,float(c.down(Inputs.JUMP))-float(c.down(Inputs.CROUCH)),c.axes.y)
	sub.steer(dt,thrust,c.look,c.down(Inputs.RUN),c.down(Inputs.AIM),holding,cursor,elapsed)
	if sub.impact>.921 and impact_delay<.001:_hit(maxf(3.34,(sub.impact-.58)*9.76))
	if sub.hazard=="热液喷流" and sub.danger>.53:
		thermal+=dt*(sub.danger+.26)
		if thermal>1.44:
			_hit(9.2)
			thermal=.0
	else:thermal=move_toward(thermal,.0,dt*1.12)
	if sub.hazard!="" and last_hint<.01 and (sub.danger>.6 or sub.pull>.1 or sub.surface_m<1.2):
		toast(sub.hazard,1.94,true)
		last_hint=3.76
	if sub.deploy_limit>.0 and sub.strain>.31 and not near_target and sound_delay<.01:
		_event("h42_tension")
		sound_delay=2.43
	_navigation()
	if not ready_to_work:return
	if not arrived:
		arrived=true
		_beat(goal.beat)
	match goal.k:
		"pass":_advance()
		"listen","echo":
			if c.tap(Inputs.SCAN) or (sonar>2.82 and sub.hull.distance_to(pulse_origin)<3.61):_advance()
		"choice":
			if decisions.get("headlight","") in ["lit","dark"]:choice("headlight",decisions.headlight)
			elif not choice_cancel or c.tap(Inputs.INTERACT):ask("headlight")
		_:
			if c.tap(Inputs.INTERACT) or c.tap(Inputs.FIRE):_start_align(c.tap(Inputs.FIRE))

func choice(key:String,value:String)->void:
	if key!="headlight" or goal.k!="choice":return
	if value not in ["dark","lit"]:
		choice_cancel=true
		toast("待命。确认后再靠近。",2.)
		return
	dim=value=="dark"
	lamp=not dim
	chart.choose(dim)
	_beat("h42_dark" if dim else "h42_lit")
	_advance()

func simulate(dt:float,c:Inputs.Command)->void:
	sub.sample(dt,elapsed,gear.difficulty)
	sonar=maxf(.0,sonar-dt)
	cooldown=maxf(.0,cooldown-dt)
	impact_delay=maxf(.0,impact_delay-dt)
	sound_delay=maxf(.0,sound_delay-dt)
	last_hint=maxf(.0,last_hint-dt)
	scar=maxf(.0,scar-dt*1.33)
	retry_delay=maxf(.0,retry_delay-dt)
	zoom=lerpf(zoom,float(c.down(Inputs.AIM) and not is_dial()),1.-exp(-dt*10.73))
	if not started:
		started=true
		_beat(goal.start_beat)
	if c.tap(Inputs.LIGHT):
		if dim:toast("保持示廓灯，避免照到舷窗。",2.11)
		else:
			lamp=not lamp
			_event("h42_lamp")
	if c.tap(Inputs.SCAN):_ping()
	var previous:=sub.hull
	var old_resets:=resets
	match mode:
		FREE:_free(dt,c)
		ALIGN:_align_step(dt,c)
		TOOLS:_tools(dt,c)
		WORK:_work(dt)
	var travelled:=previous.distance_to(sub.hull) if old_resets==resets else .0
	speed=travelled/maxf(.0001,dt)
	distance+=travelled
	if not finished:
		_navigation()
		_refresh()
	_sound(dt)

func _sound(dt:float)->void:
	var drive:=clampf(sub.thrust.length()*.736+absf(sub.helm)*.21+(0.16 if mode in [WORK,ALIGN] else .0),.0,1.)
	sound_state={"drive":drive,"rush":clampf(speed*.293+sub.water.length()*.44+sub.wake*.07,.0,1.),
		"strain":clampf(sub.strain+sub.danger*.637+scar*.2,.0,1.)}
	var active:=is_tuning() and aligned()
	if not active:
		channel_time=.0
		trace_ticks=0
		return
	channel_time+=dt
	var clock:=[.08,.52,.96]
	if trace_ticks<3 and channel_time>=float(clock[trace_ticks]):
		_event("h42_knock")
		trace_ticks+=1
	if channel_time>3.9:
		channel_time-=3.9
		trace_ticks=0

func passage() -> Array:
	var entries:=[]
	for i in range(cursor+1):
		if i>=chart.stations.size():break
		var point:=chart.stations[i]
		entries.append([point.title,point.note])
	return entries

func safe()->bool:
	# Snap, clamp, sonar and reel states are all serializable.
	return true

static func _write(v:Vector3)->Array:
	return [v.x,v.y,v.z]

static func _read(v:Array)->Vector3:
	return Vector3(float(v[0]),float(v[1]),float(v[2]))

func serialize()->Dictionary:
	return {
		"edition":1,"cursor":cursor,"mode":mode,"wp":wp,"phase":phase,"last":last_phase,
		"p":_write(sub.hull),"v":_write(sub.velocity),"thrust":_write(sub.thrust),"flow":_write(sub.water),
		"yaw":sub.yaw,"pitch":sub.pitch,"helm":sub.helm,"wake":sub.wake,"strain":sub.strain,"brake":sub.brake,
		"alert":sub.hazard,"risk":sub.danger,"wear":integrity,"speed":speed,"picked":holding,
		"secured":secured,"lead":lead_from,"lamp":lamp,"dim":dim,"aim":zoom,"sonar":sonar,
		"origin":_write(pulse_origin),"cooldown":cooldown,"seen":marks_seen,"pause":impact_delay,
		"temp":thermal,"scar":scar,"pullback":pullback,"resets":resets,"retry":retry_delay,
		"arrived":arrived,"contact":contact,"tone":sound_delay,"warning":last_hint,"started":started,
		"tow":_write(safe_pos),"tow_yaw":safe_yaw,"tow_pitch":safe_pitch,
		"snap":_write(snap_from),"snap_yaw":snap_yaw,"snap_pitch":snap_pitch,"snap_clock":snap_time,
		"length":duration,"auto":chain,"dial":dial,"latched":latch_angle,"selected":selected,
		"selector":selector,"identified":identified,"cancel":choice_cancel,"guide":guide_for,
		"story":story_flags.duplicate(true),"passes":Array(passes),"channel":channel_time,"ticks":trace_ticks
	}

func restore(data:Dictionary)->void:
	if int(data.get("edition",0))!=1:return
	mode=int(data.mode)
	wp=int(data.wp)
	phase=float(data.phase)
	last_phase=float(data.last)
	sub.reset(_read(data.p),float(data.yaw),float(data.pitch))
	sub.velocity=_read(data.v)
	sub.thrust=_read(data.thrust)
	sub.water=_read(data.flow)
	sub.helm=float(data.helm)
	sub.wake=float(data.wake)
	sub.strain=float(data.strain)
	sub.brake=float(data.brake)
	sub.danger=float(data.risk)
	sub.hazard=data.alert
	integrity=float(data.wear)
	speed=float(data.speed)
	holding=bool(data.picked)
	secured=int(data.secured)
	lead_from=int(data.lead)
	lamp=bool(data.lamp)
	dim=bool(data.dim)
	zoom=float(data.aim)
	sonar=float(data.sonar)
	pulse_origin=_read(data.origin)
	cooldown=float(data.cooldown)
	marks_seen=int(data.seen)
	impact_delay=float(data.pause)
	thermal=float(data.temp)
	scar=float(data.scar)
	pullback=float(data.pullback)
	resets=int(data.resets)
	retry_delay=float(data.retry)
	arrived=bool(data.arrived)
	contact=bool(data.contact)
	sound_delay=float(data.tone)
	last_hint=float(data.warning)
	started=bool(data.started)
	safe_pos=_read(data.tow)
	safe_yaw=float(data.tow_yaw)
	safe_pitch=float(data.tow_pitch)
	snap_from=_read(data.snap)
	snap_yaw=float(data.snap_yaw)
	snap_pitch=float(data.snap_pitch)
	snap_time=float(data.snap_clock)
	duration=float(data.length)
	chain=bool(data.auto)
	dial=float(data.dial)
	latch_angle=float(data.latched)
	selected=int(data.selected)
	selector=float(data.selector)
	identified=bool(data.identified)
	choice_cancel=bool(data.cancel)
	story_flags=data.story.duplicate(true)
	passes=PackedFloat32Array(data.passes)
	channel_time=float(data.channel)
	trace_ticks=int(data.ticks)
	if id=="umbilical":chart.choose(dim)
	_activate(int(data.cursor),true)
	_sound(.0)

