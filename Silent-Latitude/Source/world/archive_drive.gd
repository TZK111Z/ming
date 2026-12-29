extends Node3D
## TA-63. Two heads read one physical carrier. The preserved counter marks are
## copy positions. Wall clock times are from the original dispatch slip.
const C=preload("res://core/controls.gd")
const SignalMap=preload("res://story/meters.gd")
const Track=preload("res://story/tracks.gd")
const Cabinet=preload("res://assets/machines/ta63.gd")
const SECONDS:=120.
const MARKS:=[3836.,1374.,8613.,8613.]
const CHANNELS:=[0,1,0,1]
const SLIP:=["04:10:00","03:52:14","04:17:03","04:17:03"]
const TITLES:=["修订日志","手电筒","越冬下放指令","同一秒的回应"]
const SOURCES:=[
	["holt_log1_1","holt_log1_2","holt_log1_3","holt_log1_4","holt_log1_5"],
	["leah_lesson_5","leah_lesson_6"],
	["station_winter_1"],
	["tap_3","tap_4","tap_3"]]
const NOTES:=[
	"糊掉的不是人数，是签名。霍尔特亲自数过六套衣服，却没有掀开面罩。他把这条更正录在了盖章之前。",
	"在失联前的家属频道里，莉娅又给弟弟放了那段练习。她说到最后一句，有人接过了手电筒。",
	"指令  /  B-06  下放 24 米。操作人  /  越冬程序。读取乘员数  /  0。依据  /  已登艇。复核栏空白。",
	"04:17:03 同步轨。下放指令发出的同一秒，有人在里面敲钟壁。调度席没有接起这条线。"]
const CAMERAS:=[
	["room","phone","reels","repro","spool","meters"],
	["track","keys","hub","console"],["counter","gate","vu","reels"],["track","meters","phone","repro"]]
const SHOTS:=["console","operator","reels","counter","shuttle","meters","guide","track","phone"]
const WINDOW:=124.
var q:Dictionary={}
var hardware:Cabinet
var previous:=.0
var sample_banks:Array[PackedByteArray]=[]
var events:Array[Array]=[]
var lengths:PackedFloat32Array=[]
var waiting:=false
var armed:=false
var attached:=false
var prev_line:=-1
var tick_sound:=-1
var progress:=.0
var catch_time:=.0
var channel_t:=1.
var a0:=Transform3D.IDENTITY
var old_fov:=60.
var query:=""
var info_age:=.0
var magnetized:=false
var lamp:OmniLight3D

func _read_signal()->void:
	# Capture original loudness at 40 Hz. The displayed VU needles, waveform
	# and reel radius can all be recovered by seeking the same sample clock.
	for j in SOURCES.size():
		var clips:Array=[]
		var waveform:=PackedByteArray()
		var t:=.354
		for id in SOURCES[j]:
			var data:Dictionary=SignalMap.DATA[id]
			var amp:=Marshalls.base64_to_raw(data.env)
			waveform.resize(roundi(t*40.))
			waveform.append_array(amp)
			clips.append({"id":id,"at":t,"length":float(data.seconds)})
			t+=.474 if j==3 else float(data.seconds)+.206
		t+=2.44 if j==3 else .845
		waveform.resize(ceili(t*40.))
		sample_banks.append(waveform)
		events.append(clips)
		lengths.append(t)

func mount(level)->void:
	var spec:Dictionary=level.data.encounters.deck
	transform=Transform3D(Basis(Vector3.UP,float(spec.yaw)),spec.p)
	_read_signal()
	if not level.program.has("listening"):
		level.program.listening={"on":false,"n":0,"side":0,"cursor":6229.,"speed":.0,"phase":"locate","clock":.0,
			"view":0,"age":.0,"hold":.0,"keep":.0,"time":.0,"ready":false,"auto":false}
	q=level.program.listening
	q.n=clampi(int(q.n),0,4)
	q.side=clampi(int(q.side),0,1)
	q.cursor=clampf(float(q.cursor),.0,10000.)
	q.view=posmod(int(q.view),SHOTS.size())
	if q.n>=4 or level.used.get("deck",false):
		q.n=4
		q.on=false
		q.phase="off"
		q.speed=.0
	q.auto=false
	q.hold=.0
	q.keep=.0
	previous=q.cursor
	_update_state()
	if q.on:q.age=maxf(.417,float(q.age))
	if not level.visual:return
	hardware=Cabinet.new()
	add_child(hardware)
	hardware.setup()
	hardware.set_duration(SECONDS)
	hardware.set_power(1.08 if level.flags.get("service",false) else .12)
	lamp=OmniLight3D.new()
	lamp.light_color=Color("ffcf92")
	lamp.light_energy=.281
	lamp.light_specular=.12
	lamp.omni_range=2.355
	lamp.position=Vector3(-.154,1.997,.939)
	add_child(lamp)
	if q.on:q.age=1.037
	if is_inside_tree():display(level,1.)

func active()->bool:return q.on

func enter(level)->void:
	if q.n>=4 or q.on:return
	q.on=true
	q.age=.0
	q.speed=.0
	previous=q.cursor
	query=""
	armed=false
	level.prompt={}
	level._push(["sound","h42_sel"])
	level._push(["archive_audio","",.0])
	level.autosave=true
	if level.visual:
		a0=level.player.camera.global_transform
		old_fov=level.player.camera.fov
		attached=true

func target()->float:return MARKS[mini(3,q.n)]
func head()->int:return CHANNELS[mini(3,q.n)]
func channel()->String:return "B" if q.side==1 else "A"
func distance()->float:return target()-float(q.cursor)
func mark()->int:return roundi(float(q.cursor))
func _update_state()->void:
	progress=clampf(1.-absf(distance())/1567.,0.,1.)
	waiting=q.side==head() and absf(distance())<=WINDOW and absf(float(q.speed))<1.03

func amplitude(side:int,counter:float)->float:
	var value:=.0
	for i in 4:
		if side!=CHANNELS[i]:continue
		var u:=(counter-float(MARKS[i]))*SECONDS*.004
		var j:=floori(u)
		var data:=sample_banks[i]
		if j<0 or j>=data.size():continue
		value=maxf(value,lerpf(data[j],data[mini(j+1,data.size()-1)],u-j)/255.)
	return value

func _note(text0:String)->void:
	query=text0
	info_age=2.4

func _leave(level)->void:
	q.on=false
	q.speed=.0
	q.hold=.0
	q.auto=false
	q.keep=.0
	previous=q.cursor
	prev_line=-1
	level._push(["archive_audio","",.0])
	level._push(["sound","k26_switch"])
	level._push(["hint","盘位已保留   /   可以回到复听仪继续"])
	level.autosave=true

func _listen(level)->void:
	q.phase="play"
	q.hold=.0
	q.keep=.0
	q.speed=1.
	q.auto=false
	q.clock=.0
	q.cursor=target()
	previous=q.cursor
	prev_line=-1
	armed=false
	info_age=.0
	level._push(["sound","h42_sel"])

func _stow(level,skip:bool)->void:
	var n:int=q.n
	var lines:=PackedStringArray()
	lines.append("TA-63     %s   %05d     /     %s"%[channel(),MARKS[n],SLIP[n]])
	if skip:level._push(["archive_audio","",.0])
	for id in SOURCES[n]:
		if Track.ITEMS.has(id):lines.append(Track.ITEMS[id].speaker+"    "+Track.ITEMS[id].text)
	lines.append(NOTES[n])
	var page:={"entry":"spool_%d"%n,"title":TITLES[n],"from":"复听仪   /   "+SLIP[n],"body":"\n\n".join(lines)}
	level._push(["evidence",page])
	q.phase="filed"
	q.time=.0
	q.keep=.0
	q.speed=.0
	level._push(["sound","h42_locked"])
	level.autosave=true

func _continue(level)->void:
	q.n+=1
	q.time=.0
	q.speed=.0
	q.hold=.0
	armed=false
	catch_time=.0
	magnetized=false
	if q.n>=4:
		q.phase="off"
		q.on=false
		level._commit("deck")
	else:
		q.phase="locate"
		q.view=0
		_update_state()
	level.autosave=true

func _play(level,dt:float,c:C.Command)->void:
	q.clock+=dt
	var n:int=q.n
	var order:Array=events[n]
	var index:=-1
	for i in order.size():
		if q.clock>=order[i].at:index=i
	if index>=0 and index!=prev_line:
		prev_line=index
		var line:Dictionary=order[index]
		var delay:float=q.clock-line.at
		if delay<line.length:
			if n==3:level._push(["pin_tap",index,line.id])
			else:level._push(["archive_audio",line.id,delay])
	q.cursor=target()+minf(float(q.clock),lengths[n]-.387)*(10000./SECONDS)
	q.speed=1. if q.clock<lengths[n]-.387 else .0
	if c.down(C.JUMP):q.keep+=dt
	else:q.keep=maxf(.0,q.keep-dt*2.)
	if q.clock>=lengths[n] or q.keep>.789:_stow(level,q.keep>.789)

func _seek(level,dt:float,c:C.Command)->void:
	if c.tap(C.LIGHT) or c.tap(C.AIM):
		q.view=posmod(q.view+1,SHOTS.size())
		level._push(["sound","k26_view"])
	if c.tap(C.SCAN) or c.tap(C.NEXT) or c.tap(C.PREV):
		q.side=1-q.side
		q.auto=false
		q.hold=.0
		info_age=.0
		channel_t=.0
		level._push(["sound","k26_switch"])
	var error:=distance()
	var dx:=c.axes.x
	if absf(dx)<.14:dx=.0
	var fine:=c.down(C.RUN)
	var power:=absf(dx)
	var velocity:=dx*(1.8 if fine else (4.+8.6*power))
	if q.side==head() and absf(error)<886. and signf(velocity)==signf(error) and not fine:
		velocity*=lerpf(.27,1.,smoothstep(119.,886.,absf(error)))
	if c.down(C.INTERACT) and armed:
		q.hold+=dt
		if q.hold>.86 and q.side==head():q.auto=true
	else:q.hold=.0
	if absf(dx)>.1:q.auto=false
	if q.auto:velocity=signf(error)*clampf(absf(error)*.027,.9,15.8)
	if absf(dx)<.03 and q.side==head() and absf(error)<WINDOW and not q.auto:
		velocity=signf(error)*minf(2.762,absf(error)*.114)
	if q.side==head() and absf(error)<12.15:
		if q.auto or dx==.0 or not magnetized:
			catch_time=.187
			magnetized=true
			q.cursor=target()
			q.speed=.0
			if q.auto:
				_listen(level)
				return
	elif absf(error)>WINDOW:magnetized=false
	if absf(error)<WINDOW and error*dx>0. and magnetized:velocity=.0
	if catch_time<=0.:q.speed=move_toward(float(q.speed),velocity,dt*(76. if absf(velocity)>.1 else 113.))
	q.cursor=clampf(q.cursor+q.speed*dt*(10000./SECONDS),.0,10000.)
	if q.cursor<=.0 or q.cursor>=10000.:q.speed=.0
	_update_state()
	var tick:=floori(q.cursor/187.)
	if tick_sound!=tick and absf(q.speed)>.33:
		tick_sound=tick
		level._push(["sound","h42_notch"])
	if not q.ready and waiting:level._push(["sound","h42_find"])
	q.ready=waiting
	if (c.tap(C.INTERACT) or c.tap(C.FIRE)) and armed:
		if q.side!=head():_note("先切到 %s 轨"%("B" if head()==1 else "A"))
		elif absf(distance())<=WINDOW:_listen(level)
		else:_note("循着刻度走带，或按住操作键自动寻迹")

func step(level,dt:float,c:C.Command)->void:
	previous=q.cursor
	if not q.on:return
	level.prompt={}
	q.age+=dt
	info_age=maxf(.0,info_age-dt)
	catch_time=maxf(.0,catch_time-dt)
	channel_t=minf(1.,channel_t+dt*1.48)
	if not c.down(C.INTERACT) and not c.down(C.FIRE):armed=true
	if c.tap(C.CROUCH):
		_leave(level)
		return
	if q.age<.394:return
	if q.phase=="locate":_seek(level,dt,c)
	elif q.phase=="play":_play(level,dt,c)
	elif q.phase=="filed":
		q.time+=dt
		if q.time>.4 and armed and (c.tap(C.INTERACT) or c.tap(C.FIRE)):
			_continue(level)

func display(level,a:float)->void:
	if not hardware:return
	if not q.on and not attached and level.player.position.distance_squared_to(position)>961.:return
	var spin:=lerpf(previous,float(q.cursor),a)
	var signal_value:=amplitude(q.side,spin)
	var live:bool=level.flags.get("service",false)
	lamp.visible=live
	hardware.set_power(1.171 if live else .083)
	hardware.set_search(clampf(distance()/1251.,-1.,1.) if q.phase=="locate" else .0)
	hardware.transport(spin*.0001,q.speed,channel(),signal_value if absf(q.speed)>.173 else 0.,level.sector_seconds)
	if not q.on:
		attached=false
		return
	var eye:Camera3D=level.player.camera
	var shot:String=SHOTS[q.view]
	var progress0:=.0
	if q.phase=="play":
		var shots:Array=CAMERAS[q.n]
		if level.player.reduced:
			shot="console"
		else:
			var cuts:=mini(shots.size(),maxi(2,floori(lengths[q.n]/2.23)))
			var part:float=clampf(q.clock/lengths[q.n],.0,.9999)*cuts
			shot=shots[mini(cuts-1,int(part))]
			progress0=smoothstep(.0,1.,fposmod(part,1.))
	elif q.phase=="filed":shot="files" if q.n==0 else "phone" if q.n in [1,3] else "meters"
	elif channel_t<1. and not level.player.reduced:shot="track"
	var framed:=transform*hardware.camera_transform(shot)
	var fov:float=hardware.camera_fov(shot)-progress0*1.825
	if attached and q.age<.583:
		var t:=smoothstep(.0,.583,q.age)
		framed=a0.interpolate_with(framed,t)
		fov=lerpf(old_fov,fov,t)
	eye.global_transform=framed
	eye.fov=fov
	level.player.model.visible=false
	level.player.light.visible=false
	level.player.halo.visible=false
	level.player.impulse_light.visible=false

func outgoing(level)->void:
	# The listener who answers the shortwave call also makes one physical
	# route easier in the final chapter.
	if level.gear.decisions.get("archive","public")=="private":
		level.current.label="把家属线交给岸台"
		level.current.detail="去总台东墙，将天线调向北岸。岸上的接线员会把六个家庭接进保密通话。"
		level.devices.send.spec.reward="北岸台   /   六路转接已受理"
	else:
		level.current.label="把下放指令发给港内船只"
		level.current.detail="去总台东墙，把校读过的指令发给所有在港船只。录音中与家人有关的部分继续封存。"
		level.devices.send.spec.reward="公共频道   /   三艘船确认收报"

func confirm(level)->void:
	var private_line:bool=level.gear.decisions.get("archive","public")=="private"
	var body:String
	if private_line:
		body="北岸台收报。我们找齐了六家人。留在这里的号码有一个早就停用了，好在新住户知道他们搬去了哪儿。\n\n费恩家里回了一行字。\n\n「东边送餐的门还开着。给伊内斯捎夜宵的时候，她给过我们密码。已经发去红隼号了。」"
		level._push(["pickup","card","北岸台来电   /   收到东侧送餐门密码"])
	else:
		body="这里是白鹭号。东云、北星和我们都听到了同一条下放指令。原始时间无误。\n\n我方已将应急识别码发到封锁区。二号探照塔回了绿灯，其他塔没有理我们。\n\n你们过去。我们在这一侧守着。"
		level._push(["pickup","card","白鹭号领航员   /   二号探照塔解除警戒"])
	level._push(["evidence",{"entry":"reply_private" if private_line else "reply_public","title":"收到，六户" if private_line else "三艘船听见了",
		"from":"短波应答   /   "+("北岸台" if private_line else "白鹭号"),"body":body}])
