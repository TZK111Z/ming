extends "res://ui/canvas.gd"
## A sparse helmet projection. Actual range cues are projected through the interpolated camera.
const Expedition=preload("res://core/expedition.gd")
const Gear=preload("res://core/loadout.gd")
const Machine=preload("res://core/automaton.gd")
const Controls=preload("res://core/controls.gd")
const Profile=preload("res://app/profile.gd")
const Diver=preload("res://core/diver.gd")
const FOG=Color("03111cdf")
const RULER=Color("aac4d097")
const SHADOW=Color("010711b0")
const OSCILLATE=Color("dff9ff")
const WARNING=Color("ff9c55")
const SEVERITY=Color("ff5f46")
var mission:Expedition
var suit:Gear
var diver:Diver
var profile:Profile
var input:Controls
var camera:Camera3D
var center:=C
var smooth_hp:=100.
var last_chip:=0.
var shield:=0.
var intensity:=.0
var damage_time:=.0
var wounds:Array=[]
var shock:=[]
var danger:=[]
var cross_flash:=.0
var headshot:=false
var high:=false
var barrier:=.0
var finish:=false
var mark_time:=.0
var status_time:=.0
var status:=""
var category:=""
var alert:=false
var discovered:=.0
var eta:=.0
var tip_time:=.0
var current_tip:=""
var targets:=[]
var chest:=.0
var objective_time:=.0
var introduction:=.0
var lesson:Dictionary={}
var display_mode:=1
var large:=false
var broadcast:=false
var milestones:Dictionary={}
var task_done:=""
var task_time:=.0
var area_name:=""
var place_header:=""
var supplies:=[]
var assists:=[]
var main_text:=""
var times:={}
var compass_position:=-1.
var has_set:=false
var notify_queue:=[]
var low_profile:=false
var scanned:=.0
var show_status:=.0
var current_boss:Machine
var pad_state:=false
var reticle_mode:=0
var quiet:=false
var breath:=.0
var learned:Dictionary={}
var guidance_needed:=false
var focus_gear:=""
var arrow_cache:Array=[]
var next_ping:=.0
var active_display:="field"
var starting:=true
var down_label:=""
var thermal:=.0

func attach(level:Expedition,file:Profile,controls:Controls) -> void:
	mission=level
	profile=file
	input=controls
	suit=level.gear
	diver=level.player
	camera=diver.camera
	use_options(profile.options)
	smooth_hp=suit.hp
	objective_time=6.48
	place_header=mission.data.title
	area_name=mission.section.get("title","")
	times.clear()
	if mission.data.id=="dock" and mission.act==0:assist("move")
	visible=true

func empty_tip() -> void:
	tip_time=.0

func use_options(opt:Dictionary) -> void:
	super.use_options(opt)
	display_mode=opt.get("hud",1)
	reticle_mode=opt.get("reticle",0)
	quiet=opt.get("photosafe",false)
	large=ui_scale>1.
	if opt.get("tutorial",true)==false:tip_time=.0

func notify(text:String,duration:=2.6,warning:=false) -> void:
	status=text
	status_time=duration
	alert=warning

func assist(id:String) -> void:
	if not profile.options.tutorial or id=="" or profile.journal.known.has("tip/"+id):return
	if learned.has(id):return
	if tip_time>1.4 and id!=current_tip:
		if id not in assists:assists.append(id)
		return
	learned[id]=true
	tip_time=6.26
	current_tip=id

func _hint_data(id:String) -> Array:
	match id:
		"move":
			if input.use_pad:return ["LS","移动","RS","观察"]
			var t:=""
			for a in [Controls.FORWARD,Controls.LEFT,Controls.BACK,Controls.RIGHT]:t+=input.hint(a)
			return [t,"移动",input.hint(Controls.RUN),"冲刺"]
		"torch":return [input.hint(Controls.LIGHT),"开关头灯"]
		"sonar":return [input.hint(Controls.SCAN),"发出声呐，标记弱点。声音会引来检修机"]
		"bearing":return [input.hint(Controls.PING),"指引方向",input.hint(Controls.JOURNAL),"查看地图"]
		"aim":return [input.hint(Controls.AIM),"精确瞄准",input.hint(Controls.FIRE),"发射"]
		"load":return [input.hint(Controls.LOAD),"装填",input.hint(Controls.BASH),"近战击退"]
		"crouch":return [input.hint(Controls.CROUCH),"蹲伏  ·  降低脚步声"]
		"decoy":return [input.hint(Controls.DECOY),"投出声诱饵，吸引附近机械"]
		"kit":return [input.hint(Controls.HEAL),"使用急救剂"]
		"record":return [input.hint(Controls.JOURNAL),"调阅档案和通讯"]
		"lance":return [input.hint(Controls.FIRE),"按住蓄力，蓄满自动发射磁轨矛"]
		"switch":return [input.hint(Controls.NEXT),"切换工具"]
		"jump":return [input.hint(Controls.JUMP),"跳过障碍"]
		"bash":return [input.hint(Controls.BASH),"从背后近战，破坏检修机"]
		"manual":return [input.hint(Controls.INTERACT),"接入控制面板"]
		"press":return [input.hint(Controls.RUN),"红圈锁定后冲刺",input.hint(Controls.DECOY),"诱饵也能引开冲头"]
		"reflect":return [input.hint(Controls.INTERACT),"转镜",input.hint(Controls.FIRE),"远程拨动",input.hint(Controls.SCAN),"光路图"]
		"glare":return [input.hint(Controls.DECOY),"引开探照塔",input.hint(Controls.SCAN),"瞄准灯头干扰"]
	return []

func observe(events:Array) -> void:
	for e in events:
		match e[0]:
			"location":
				place_header=e[2]
				introduction=4.37
			"section":
				area_name=e[2]
				if e[4]:discovered=3.18
			"objective":
				objective_time=7.37
				if e[1]=="cycle":assist("bearing")
			"success":task_done=e[2];task_time=1.67
			"ping","pulse":
				mark_time=6.3
				objective_time=maxf(4.1,objective_time)
				if e[0]=="pulse":scanned=2.01
			"tip":assist(e[1])
			"hint":notify(e[1],2.67)
			"alarm":
				notify(e[1],3.1,true)
				if suit.kits>0:assist("kit")
			"pickup":
				supplies.push_front([e[2],3.2])
				if supplies.size()>3:supplies.pop_back()
				if e[1]=="lure":assist("decoy")
				if e[1] in ["record","log"]:assist("record")
			"weapon":assist("lance" if e[1]==2 else "switch")
			"damage":
				wounds.append([e[2],1.4,e[1]])
				if wounds.size()>5:wounds.pop_front()
				damage_time=.61
				last_chip=.34
				thermal=minf(thermal+float(e[1])*.037,1.)
			"blocked":barrier=.456
			"reticle":
				cross_flash=.207
				headshot=e[1]
			"hit":finish=e[5]
			"dry":
				if suit.rounds[suit.selected]>0:assist("load")
				else:notify("当前工具的备弹已用完")
			"danger":danger.append([e[1],float(e[2]),float(e[2]),e[3]])
			"phase":notify("回收台切换作业模式   /   0"+str(e[2]+1),3.,true)
			"quake":shock.append([e[1],2.62])
			"loaded":chest=.46
			"healed":notify("防护服耐久   +%d"%roundi(e[1]),1.59)

func tick(dt:float) -> void:
	if not mission or not visible:return
	canvas_time+=dt
	pad=input.use_pad
	for key in ["introduction","discovered","task_time","mark_time","cross_flash","barrier","chest","status_time","damage_time","objective_time","last_chip","scanned"]:
		var old:float=get(key)
		if old>0.:set(key,maxf(0.,old-dt))
	for group in [supplies,wounds,danger,shock]:
		for j in range(group.size()-1,-1,-1):
			group[j][1]-=dt
			if group[j][1]<=.0:group.remove_at(j)
	if last_chip<=0.:
		smooth_hp=lerpf(smooth_hp,suit.hp,1.-exp(-dt*7.46))
	thermal=maxf(0.,thermal-dt*2.67)
	if tip_time>0.:
		if diver.busy!="use" and mission.stage=="field":
			tip_time=maxf(0.,tip_time-dt)
			if tip_time<4.94 and current_tip!="":profile.journal.known["tip/"+current_tip]=true
	elif not assists.is_empty():assist(assists.pop_front())
	if mission.arena.active>0 and not learned.has("aim"):
		assist("aim")
		assist("sonar")
		if profile.journal.known.has("tip/aim"):learned.aim=true
	guidance_needed=profile.options.guide==2 or (profile.options.guide==1 and (mission.marked_for>.0 or objective_time>0. or diver.silence>12.)) or mark_time>0.
	if mission.data.id=="dock" and mission.act==0 and mission.sector_seconds>10. and mission.prompt.is_empty():assist("bearing")
	if diver.fire_time<.18 and suit.mags[suit.selected]<=3:assist("load")
	current_boss=null
	for machine in mission.arena.units:
		if machine.enabled and machine.kind=="boss" and machine.hp>0. and not machine.dormant:
			if machine.aggressive or machine.mark>.0 or machine.hp<machine.max_hp:current_boss=machine
	queue_redraw()

func _draw() -> void:
	if not visible or not mission or camera==null or mission.stage!="field":return
	start()
	center=size*.5-origin
	if mission.recorder and mission.recorder.active():
		_tape_panel()
		return
	if mission.derrick and mission.derrick.active():
		_quay_panel()
		return
	var none:=display_mode==2
	var slim:=display_mode==0
	if suit.hp<=.0:
		full(Color(.09,.004,.005,.3))
		return
	if not none:
		hit_overlay()
		if current_boss:boss_line()
		if not slim or mark_time>0.:bearing_strip()
		if not slim or objective_time>0. or mark_time>0.:task_panel()
		if diver.allow_tools:
			if not slim or diver.time_since_hit<5. or suit.hp<35. or diver.busy in ["heal","scan"]:status_panel()
			if not slim or diver.fire_time<4. or diver.busy=="reload":tool_panel()
		if guidance_needed and not (mission.lift and mission.lift.active()):beacon()
		adversaries()
		avoids()
		aim_point()
		_hazards()
		if mission.watch:_watch_panel()
		if mission.optics:_optical_panel()
		if mission.hammer:_press_panel()
		_hydrophone()
		if not slim:lesson_box()
		resources()
	elif mark_time>0. and not (mission.lift and mission.lift.active()):
		# The player can ask for directions even with the ordinary HUD switched off.
		task_panel()
		beacon()
	if mission.lift and mission.lift.active():_lift_panel()
	else:interact()
	notice()

func _tape_panel()->void:
	var deck=mission.recorder
	var q:Dictionary=deck.q
	var n:=mini(3,q.n)
	var receiving:bool=q.phase=="play"
	var receipt:bool=q.phase=="filed"
	var num:=mini(4,n+1)
	var side:int=q.side
	var tone:=AMBER if side==0 else accent
	var desired:=AMBER if deck.head()==0 else accent
	var mask:=Color("04111af1")
	var shade:=Color("06131dde")
	var hair:=Color("90b5c080")
	var face:String="调度" if side==0 else "家属"
	var current:float=q.cursor
	var sign0:=input.hint(Controls.INTERACT)
	var box:=Rect2(63.,62.,538.,105.)
	if receiving or receipt:
		gradient(Rect2(area.position.x,area.position.y,area.size.x,191.),Color(.0,.012,.021,.87),Color(.0,.012,.021,.0),false)
	rect(box.position.x,box.position.y,box.size.x,box.size.y,mask)
	rect(63.,62.,7.,105.,tone)
	label(92.,92.,"TA–63",24,tone,NUMBERS)
	strip(192.,79.,192.,106.,hair,1.72)
	label(211.,92.,"双轨复听",23,GRAY,MEDIUM)
	label(567.,92.,"%02d   /   04"%num,21,PAPER,NUMBERS,2)
	label(91.,136.,"%s   %s"%[deck.SLIP[n],deck.TITLES[n]],26,PAPER,MEDIUM)
	for i in 4:rect(66.+133.9*i,168.,131.,4.,(AMBER if deck.CHANNELS[i]==0 else accent) if i<=n else TINT)
	rect(1513.,62.,343.,97.,mask)
	rect(1513.,62.,87.,97.,tone)
	label(1556.,94.,deck.channel(),32,INK,BOLD,1)
	label(1556.,130.,face,19,INK,MEDIUM,1)
	tracked(1728.,101.,"%05d"%deck.mark(),43,6.,PAPER,NUMBERS,1)
	label(1624.,137.,"%+05.1f ×"%q.speed,18,tone,NUMBERS)
	label(1826.,137.,"PLAY" if receiving else "CUE" if deck.waiting else "STOP" if absf(float(q.speed))<.01 else "SHUTTLE",18,PAPER,NUMBERS,2)
	if receipt:
		rect(190.,743.,1540.,248.,mask)
		rect(190.,743.,8.,248.,tone)
		label(234.,788.,"已归档",25,tone,MEDIUM)
		label(393.,788.,"%s  /  %05d"%[deck.channel(),deck.MARKS[n]],23,GRAY,NUMBERS)
		strip(234.,817.,1682.,817.,hair)
		var j:=.0
		for row in wrap_lines(deck.NOTES[n],27,1442.,MEDIUM):
			label(234.,849.+j*40.,row,27,PAPER,MEDIUM)
			j+=1.
		var k:=cap(1381.,947.,sign0,tone)
		label(1398.+k,947.,"保存两条声轨" if n==3 else "核对下一处",24,PAPER,MEDIUM)
		return
	if receiving:
		var fraction:=clampf(float(q.clock)/deck.lengths[n],.0,1.)
		rect(1514.,166.,342.,4.,hair)
		rect(1514.,166.,342.*fraction,4.,tone)
		var w:=cap(1586.,976.,input.hint(Controls.JUMP),PAPER,19)
		label(1604.+w,976.,"按住跳过",21,PAPER,MEDIUM,0,-1.,4)
		rect(1587.,1001.,175.*minf(1.,q.keep/.789),3.,tone)
		if n==3:
			var idx:=0
			for node in deck.events[n]:
				if q.clock>node.at:idx+=1
			for i in 3:
				circle(910.+50.*i,825.,9.,tone if idx>i else hair)
			if profile.options.caption:
				label(960.,924.,"〔 空心金属上传来三下敲击 〕",29,PAPER,MEDIUM,1,-1.,6)
		return
	var step0:=float(deck.target())
	var diff:=float(deck.distance())
	var track0:String="A  调度" if deck.head()==0 else "B  家属"
	var hint0:="向右快进" if diff>0. else "向左倒带"
	if deck.head()!=side:hint0="切换声轨"
	elif deck.waiting:hint0="按操作键复听"
	elif absf(diff)<deck.WINDOW:hint0="松开走带轮"
	elif q.auto:hint0="自动寻迹"
	if deck.info_age>0.:hint0=deck.query
	rect(68.,776.,1784.,228.,mask)
	rect(68.,776.,1784.,3.,tone)
	label(105.,813.,"纸带读数",23,GRAY,MEDIUM)
	label(247.,813.,track0,24,desired,MEDIUM)
	label(383.,813.,"%05d"%step0,28,PAPER,NUMBERS)
	label(956.,813.,hint0,25,GREEN if deck.waiting else PAPER,MEDIUM,1)
	label(1672.,813.,"偏差",19,GRAY,MEDIUM,2)
	label(1813.,813.,"%+05d"%roundi(-diff),24,desired,NUMBERS,2)
	var x0:=184.
	var width0:=1617.
	var index0:=x0+width0*step0*.0001
	var play0:=x0+width0*current*.0001
	for group in 2:
		var baseline:=862.+group*38.
		var tint:Color=AMBER if group==0 else accent
		var a:=1. if group==side else .427
		if group==side:rect(91.,baseline-15.,1735.,30.,Color(tint,.062))
		label(122.,baseline,"A" if group==0 else "B",23,Color(tint,a),NUMBERS,1)
		strip(x0,baseline,x0+width0,baseline,hair)
		for j in 431:
			var value:=float(deck.amplitude(group,j/430.*10000.))
			if value<.002:continue
			var x:=x0+j*width0/430.
			var h:=1.+12.95*value
			rect(x-1.51,baseline-h,2.92,2.*h,Color(tint,a))
	for j in 21:
		var x:=x0+width0*float(j)*.05
		var tall:=fposmod(float(j),5.)<.1
		rect(x,920.,1.2,10. if tall else 5.,PAPER if tall else DIM)
	rect(index0-18.,840.+38.*deck.head(),36.,40.,Color(desired,.161))
	outline(index0-18.,841.+38.*deck.head(),36.,40.,desired,1.64)
	rect(play0-1.3,843.,2.8,80.,PAPER)
	rect(play0-5.4,839.,11.,5.3,PAPER)
	var travel:=input.hint(Controls.LEFT)+" / "+input.hint(Controls.RIGHT) if not input.use_pad else "LS"
	var hints:=[[109.,travel,"走带"],[394.,input.hint(Controls.SCAN),"切轨"],[636.,sign0,"复听  /  按住寻迹"],
		[1098.,input.hint(Controls.RUN),"微调"],[1327.,input.hint(Controls.LIGHT),"换机位"],[1604.,input.hint(Controls.CROUCH),"离开"]]
	for pair in hints:
		var w:=cap(pair[0],968.,pair[1],tone,20)
		label(pair[0]+w+14.,968.,pair[2],22,PAPER,MEDIUM)
	rect(639.,993.,294.*minf(1.,q.hold/.86),3.,tone)

func _lift_panel()->void:
	var lift=mission.lift
	var state:Dictionary=lift.q
	var waiting:bool=state.mode=="wait"
	var msg:="联锁复位" if state.mode=="release" else "上行"
	if state.mode=="board":msg="关闭入口"
	if state.mode=="dock":msg="开启北门"
	var y0:=center.y+221.
	var x0:=center.x-209.
	var col:=AMBER if waiting else accent
	rect(x0,y0,418.,46.,FOG)
	rect(x0,y0,5.,46.,col)
	label(x0+19.,y0+23.,"06",24,col,NUMBERS)
	label(x0+91.,y0+22.,"%05.2f  m"%state.y,22,PAPER,NUMBERS)
	for k in 6:
		var dot:=col if k==state.pin and waiting else accent if state.pin>k else RULER
		rect(x0+262.+float(k)*24.,y0+20.,18.,7.,dot)
	if waiting:
		var goal:Vector3=lift.aim
		var p:=_screen(goal) if not camera.is_position_behind(goal) else Vector2(-1200.,-1200.)
		if not area.grow(-129.).has_point(p):
			var arrow:=_offscreen(goal,Vector2(109.,189.))
			p=Vector2(arrow.x,arrow.y)
			circle(p.x,p.y,20.,FOG)
			_arrow(p,arrow.z,12.,AMBER)
		else:
			var wave:=2.*sin(float(state.timer)*5.4)
			hexagon(p.x,p.y,34.+wave,SHADOW,false,PI*.5,4.6)
			hexagon(p.x,p.y,34.+wave,AMBER,false,PI*.5,2.38)
			label(p.x,p.y-55.,"L %02d"%(state.pin+1),19,AMBER,NUMBERS,1,-1.,3)
		msg="瞄准联锁器射击   /   朝标记发声呐  [%s]"%input.hint(Controls.SCAN)
	label(center.x,y0+74.,msg,21,PAPER,MEDIUM,1,-1.,4)



func _quay_panel() -> void:
	var rig=mission.derrick
	var m:Dictionary=rig.q
	var id:int=rig.axis_id
	var letter:=["A","B","C","D","E"][id] as String
	var okay:bool=rig.autohold
	var ink:=GREEN if okay else accent
	var orange:=AMBER
	var tint:=Color("091820de")
	var hair:=Color("7db5c260")
	var mask:=Color("040e16f9")
	# Monitor bezel. Leave the central portion clear for the working hook.
	gradient(Rect2(area.position.x,area.position.y,area.size.x,182.),Color(.004,.012,.02,.62),Color(.004,.012,.02,.0),false)
	corner(42.,41.,1836.,995.,31.,Color(PAPER,.76),2.)
	rect(65.,65.,82.,48.,orange)
	tracked(107.,90.,"03",26,1.,INK,NUMBERS,1)
	rect(153.,65.,402.,48.,tint)
	label(179.,89.,"绞车控制",23,PAPER,MEDIUM)
	strip(303.,79.,303.,100.,hair)
	tracked(326.,89.,"H42   /   MANUAL",20,1.71,ink)
	rect(67.,119.,487.,53.,mask)
	for k in 5:
		var x:=76.+k*96.
		var done:=k<id
		var live:=k==id
		var col0:=ink if live else (GREEN if done else DIM)
		rect(x,122.,88.,4. if live else 2.,col0 if live or done else TINT)
		if done:
			strip(x+10.,147.,x+15.,152.,col0,2.)
			strip(x+15.,152.,x+23.,142.,col0,2.)
		else:circle(x+16.,148.,3.6,col0,-1. if live else 1.5)
		label(x+33.,146.,rig.PHASES[k],21,col0,MEDIUM if live else BOOK)
	var cam:int=m.cam
	rect(1486.,66.,367.,48.,tint)
	circle(1508.,90.,5.,GREEN)
	label(1527.,90.,"CAM 0%d"%(cam+1),20,PAPER,NUMBERS)
	label(1635.,89.,rig.CAMERAS[cam],21,PAPER,MEDIUM)
	var look_key:=input.hint(Controls.SCAN)
	cap(1769.,90.,look_key,accent,18)
	label(1840.,89.,"切换",17,GRAY,BOOK,2)
	var op:=rig.NOTES[id] as String
	rect(65.,802.,607.,215.,tint)
	rect(65.,802.,7.,215.,ink)
	rect(72.,802.,600.,58.,mask)
	tracked(97.,831.,letter,24,1.,orange,NUMBERS)
	strip(126.,819.,126.,842.,hair)
	label(149.,829.,op,26,PAPER,MEDIUM)
	if id<4:label(646.,831.,"%.1f %%"%(rig.stroke*100.),22,accent,NUMBERS,2)
	else:label(644.,831.,"AUTO",21,accent,NUMBERS,2)
	var guide:=rig.cue as String
	var show_cue:bool=rig.cue_time>.0
	if id==4:
		label(98.,899.,"锁销已撤回" if m.travel>=33.31 else "正在撤回锁销",30,ink,MEDIUM)
		label(98.,986.,"作业完成后，切换至控制楼。",21,GRAY)
	elif okay:
		var w:=cap(98.,899.,input.hint(Controls.INTERACT),GREEN,25)
		label(117.+w,899.,"锁定并"+("脱钩" if id==3 else "继续"),30,GREEN,MEDIUM)
	elif rig.stroke>.999:
		label(99.,898.,"松开操纵杆，等吊索稳定",26,orange,MEDIUM)
	else:
		var direction:=input.hint(rig.KEYS[id]) if not input.use_pad else rig.JOYSTICK[id] as String
		var w:=cap(98.,899.,direction,PAPER,23)
		label(117.+w,898.,"按住"+str(rig.PHASES[id]) if not input.use_pad else rig.PHASES[id],29,PAPER,MEDIUM)
		if not show_cue:label(97.,985.,"反向可退回",21,GRAY)
	if id<4:
		label(647.,899.,rig.reading(),34,ink,NUMBERS,2)
		if show_cue:label(97.,985.,guide,22,orange,MEDIUM)
		elif not okay and rig.stroke<.999:
			var precise:=input.hint(Controls.AIM)
			key_hint(276.,985.,precise,"微调",PAPER,20)
		label(646.,985.,"目标    "+str(rig.setpoint()),22,GRAY,BOOK,2)
	rect(97.,941.,544.,6.,MUTED)
	rect(97.,941.,544.*rig.stroke,6.,ink)
	for k in 21:
		rect(97.+k*27.2,932. if k%5==0 else 936.,1.6,8. if k%5==0 else 4.,Color(PAPER,.68))
	rect(95.+544.*rig.stroke,930.,4.,24.,ink)
	# A calibrated roll scale, with a fixed tolerance and a moving pointer.
	rect(1447.,802.,407.,164.,tint)
	rect(1447.,802.,407.,51.,mask)
	label(1472.,828.,"吊索张力",22,PAPER,MEDIUM)
	if m.tension>.8:orange=RED
	label(1831.,828.,"%05.2f  kN"%(m.tension*9.81),26,orange if m.tension>.74 else PAPER,NUMBERS,2)
	var stable:bool=absf(m.angle)<.688 and absf(m.angular)<.862
	label(1472.,879.,"摆角",20,GRAY)
	label(1831.,879.,"%+.2f°"%m.angle,24,GREEN if stable else orange,NUMBERS,2)
	rect(1473.,927.,354.,2.,hair)
	var a:=clampf(float(m.angle)/4.,-1.,1.)
	rect(1619.6,907.,60.888,29.,Color(GREEN,.16))
	for k in 17:
		var centerline:=k==8
		rect(1473.+k*22.13,911. if k%2==0 else 918.,1.836,17. if k%2==0 else 10.,GREEN if centerline else GRAY)
	var p:=1650.+177.*a
	polygon(PackedVector2Array([Vector2(p-8.,942.),Vector2(p+8.,942.),Vector2(p,930.)]),GREEN if stable else orange)
	if id<4:
		rect(1447.,973.,407.,44.,mask)
		var width:=cap(1473.,995.,input.hint(Controls.CROUCH),GRAY,18)
		label(1485.+width,994.,"暂离操纵台",21,GRAY)
		label(1831.,994.,"保留行程",19,DIM,BOOK,2)

func _hydrophone() -> void:
	var task:=mission.current
	if task.get("kind","")!="survey" or diver.aim>.61:return
	var m:=ui_scale
	var x:=area.end.x-364.*m-58.
	var y:=252.*m
	var h:float=(54.+task.targets.size()*45.)*m
	var near_device:=""
	var nearest:=.643
	for tag in task.targets:
		if mission.flags.get(tag,false):continue
		var loc:Vector3=mission.data.markers[tag]
		var eyes:=diver.eyes()
		var gap:=eyes.distance_to(loc)
		if gap>task.radius+9.:continue
		var t:=diver.sight().dot(eyes.direction_to(loc))
		if t>nearest and gap<task.radius:
			near_device=tag
			nearest=t
		if t>.5 and not camera.is_position_behind(loc) and gap>=1.:
			var point:=_screen(loc)
			if not area.grow(-116.).has_point(point):continue
			var hot:bool=t>.643 and gap<task.radius
			var tone:=GREEN if hot else Color(accent,.783)
			for side in [-1.,1.]:
				var edge:=point+Vector2(side*39.,0.)*m
				strip(edge.x,edge.y-13.*m,edge.x,edge.y+13.*m,tone,2.)
				for z in [-1.,1.]:strip(edge.x,edge.y+13.*m*z,edge.x-10.*m*side,edge.y+13.*m*z,tone,2.)
			label(point.x,point.y+42.*m,task.samples[tag].label,roundi(17.*m),tone,MEDIUM,1,-1.,3)
	rect(x,y,364.*m,h,Color(INK,.79))
	rect(x,y,3.*m,39.*m,accent)
	label(x+16.*m,y+23.*m,"脉冲比对",roundi(20.*m),PAPER,MEDIUM)
	var cd:=diver.scan_cd
	var status:="接收就绪" if cd<=.0 else "%.1f s"%cd
	label(x+344.*m,y+23.*m,status,roundi(18.*m),accent if cd<=0. else DIM,MEDIUM,2)
	for j in task.targets.size():
		var tag:String=task.targets[j]
		var s:Dictionary=task.samples[tag]
		var live:=tag==near_device
		var done:bool=mission.flags.get(tag,false)
		var tone:Color=GREEN if done else AMBER if live else DIM
		var pos:float=y+(66.+45.*j)*m
		strip(x+14.*m,pos-21.*m,x+350.*m,pos-21.*m,Color(DIM,.26),1.)
		label(x+17.*m,pos,s.label,roundi(20.*m),PAPER if done or live else DIM,MEDIUM)
		var val:float=s.db if done else .066 if live else 0.
		for i in 27:
			var u:float=(i+1)*.55+float(j)*2.11
			var env:=absf(sin(u*1.831))*(.54+.37*sin(u*1.9)+.11*sin(u*3.21))
			var time:=0. if reduced else canvas_time*2.37
			var a:=maxf(1.,val*15.*env*(1.+.14*sin(u+time)))
			var cx:=x+(123.+3.7*i)*m
			strip(cx,pos-a*m,cx,pos+a*m,tone,1.813)
		var msg:String=s.value if done else "可采集" if live else "—"
		label(x+344.*m,pos,msg,roundi(19.*m),tone,MEDIUM,2,116.*m)

func _optical_panel()->void:
	var optics=mission.optics
	var p:Dictionary=optics.panel()
	if p.is_empty():return
	var b:Dictionary=p.bank
	var g=b.graph
	var q:Dictionary=b.q
	var guided:bool=p.pulse
	var line:=Color("60889b")
	var shade:=Color("05121cef")
	var live:Color=GREEN if q.held>0. else accent
	var idx:=int(b.remind)
	var msg:="%s 线   /   接收器  %d  /  %d"%[b.letter,p.lit,p.total]
	var hint:=input.hint(Controls.SCAN)
	var w:=397.
	var x:=1848.-w
	var y:=302.
	var bottom:=y+52.
	rect(x,y,w,52.,shade)
	rect(x,y,4.,52.,live)
	label(x+21.,y+26.,msg,22,PAPER,MEDIUM)
	label(x+w-18.,y+26.,"EF–4",21,live,NUMBERS,2)
	rect(x,y+52.,w,4.,line)
	rect(x,y+52.,w*float(p.ratio),4.,live)
	if guided:
		rect(x,y+56.,w,303.,shade)
		var extent:Vector2=g.max_corner-g.min_corner
		var zoom:=minf((w-92.)/maxf(1.,extent.x),217./maxf(1.,extent.y))
		var off:=Vector2(x+w*.5,y+197.)-extent*zoom*.5
		var pins:=[]
		for i in g.points.size():
			var node:Dictionary=g.points[i]
			var xy:=Vector2(node.p.x,node.p.z)
			pins.append((xy-g.min_corner)*zoom+off)
		for i in 6:
			strip(x+33.,y+93.+i*42.,x+w-32.,y+93.+i*42.,Color(line,.18),1.)
		for step in b.trail.steps:
			var from:Vector2=pins[step[0]]
			var end:Vector2=pins[step[2]] if step[2]>=0 else from+Vector2(g.DIRS[step[1]])*27.
			strip(from.x,from.y,end.x,end.y,live if not b.trail.loop else AMBER,3.7)
		for i in pins.size():
			var v:Vector2=pins[i]
			var spec:Dictionary=g.points[i]
			if i==0:
				circle(v.x,v.y,9.6,accent)
				circle(v.x,v.y,4.9,PAPER)
			elif i<=g.n:
				var dir:=Vector2.RIGHT.rotated(float(q.blades[i-1])*PI*.25)*13.
				circle(v.x,v.y,14.9,Color("142838"))
				var color0:=AMBER if i==idx else PAPER
				circle(v.x,v.y,15.3,color0 if i==idx else line,1.6)
				strip(v.x-dir.x,v.y-dir.y,v.x+dir.x,v.y+dir.y,color0,4.13)
				label(v.x,v.y-26.,"%02d"%i,17,color0,NUMBERS,1,-1.,3)
			else:
				var latched:bool=int(q.links)&(1<<(i-g.n-1))!=0
				rect(v.x-12.,v.y-12.,24.,24.,GREEN if latched else AMBER)
				rect(v.x-8.,v.y-8.,16.,16.,GREEN if latched else INK)
				label(v.x,v.y+25.,spec.number,18,PAPER,NUMBERS,1,-1.,4)
		if idx>0 and not b.hint.turns.is_empty():
			var step:Array=b.hint.turns[0]
			label(x+w*.5,y+342.,"%s 镜   /   转动 %d 档   /   向%s"%[g.points[idx].number,step[1],g.TEXT[step[2]]],21,AMBER,MEDIUM,1)
		else:label(x+w*.5,y+342.,"接收器正在确认",21,GREEN,MEDIUM,1)
		bottom+=307.
	var foot:="[%s]  光路图"%hint
	if not guided or q.held>0.:
		rect(x,bottom+6.,w,42.,Color(INK,.89))
		label(x+21.,bottom+26.,"稳住，正在锁定" if q.held>0. else "拨动镜框   /   每档 45°",19,PAPER,MEDIUM)
		if q.held<=.0:label(x+w-17.,bottom+26.,foot,19,accent,MEDIUM,2)

func _watch_panel()->void:
	var watch=mission.watch
	var q:Dictionary=watch.report
	if q.is_empty():return
	var color0:=AMBER
	var msg:="识别中"
	var fraction:float=q.heat
	var counter:="%02d     /     %02d m"%[q.id,roundi(watch.distance)]
	if q.dazzled>.0:
		color0=accent
		msg="灯头离线    %.1f s"%q.dazzled
		fraction=clampf(q.dazzled/(7.318 if suit.upgrades.has("pulse") else 5.76),0.,1.)
	elif q.echo>=0:
		color0=GREEN
		msg="正在追踪诱饵"
		fraction=1.
	elif q.warn>.0:
		color0=RED
		msg="警戒已触发"
		fraction=1.
	elif q.heat<=.0:
		color0=accent
		var cd:=diver.scan_cd
		msg="声呐冷却   %.1f s"%cd if cd>.0 else "[ %s ]   干扰灯头"%input.hint(Controls.SCAN)
		fraction=clampf(1.-cd/suit.scan_cd(),0.,1.)
	else:
		if q.heat>.64:color0=RED
		if watch.out_of_sight:msg="暂时脱离"
		elif diver.lamp_on:msg="关灯，找掩护"
		elif diver.crouch:msg="保持蹲伏"
		else:msg="蹲低，找掩护"
	var f:=roundi(20.*ui_scale)
	var w:=maxf(346.,201.+tw(msg,f,MEDIUM))
	var x:=960.-w*.5
	var y:=126.
	rect(x,y-23.,w,46.,FOG)
	rect(x,y-23.,4.,46.,color0)
	label(x+23.,y,"T–"+counter,20,color0,NUMBERS)
	label(x+w-21.,y,msg,f,PAPER,MEDIUM,2)
	rect(x,y+23.,w,4.,TINT)
	rect(x,y+23.,w*fraction,4.,color0)
	if absf(watch.offset)>.197:
		var side:=int(signf(watch.offset))
		angle(960.+side*(w*.5+15.),y,7.,side,color0,2.8)

func _hazards() -> void:
	var risk=mission.dangers
	if not risk:return
	var f:float=risk.suit_cold
	if risk.drench>.034:
		var opacity:float=risk.drench*(.164 if reduced else .285)
		var splash:=Color(.744,.856,.937,opacity)
		gradient(Rect2(area.position.x,area.position.y,area.size.x,139.),splash,Color(splash,0.),false)
		gradient(Rect2(area.position.x,area.end.y-162.,area.size.x,162.),Color(splash,0.),splash,false)
	if risk.shelter or f>.03:
		var glaze:=Color(.437,.755,.94,f*.29)
		for i in 2:
			gradient(Rect2(area.position.x if i==0 else area.end.x-159.,area.position.y,159.,area.size.y),glaze if i==0 else Color(glaze,0.),Color(glaze,0.) if i==0 else glaze)
		var shade0:Color=AMBER if risk.shelter else RED if f>.88 else AMBER if f>.63 else accent
		rect(67.,805.,244.,42.,Color(INK,.81))
		label(81.,825.,"回温" if risk.shelter else "体温",20,shade0,MEDIUM)
		rect(141.,822.,148.,5.,DIM)
		rect(141.,822.,148.*(1.-f),5.,shade0)
	if risk.adv=="" or risk.adv=="chill":return
	var tt:String={"car":"检修车接近","short":"漏电","vent":"泄压口","wash":"已蹲稳" if risk.protected_posture else "涌浪  /  蹲低"}.get(risk.adv,"警告")
	var color0:Color=GREEN if risk.protected_posture else RED if risk.inside else AMBER
	var a:=tw(tt,20,MEDIUM)+67.
	rect(C.x-a*.5,192.,a,43.,FOG)
	angle(C.x-a*.5+22.,214.,8.,1,color0,2.8)
	label(C.x+12.,213.,tt,20,color0,MEDIUM,1)
	rect(C.x-a*.5,235.,a,2.,Color(DIM,.4))
	rect(C.x-a*.5,235.,a*clampf(risk.charge,0.,1.),2.,color0)

func status_panel() -> void:
	var x:=75.-minf(164.,origin.x*.529)
	var y:=982.+origin.y*.43
	var m:=ui_scale
	var hurt:=suit.hp<34.
	var c:=SEVERITY if hurt else PAPER
	var duration:=suit.cap()
	var w:=196.*m
	var before:=alpha
	if diver.aim>.65 and not hurt and not solid_hud:alpha*=.766
	if solid_hud:
		rect(x-17.*m,y-87.*m,364.*m,123.*m,Color("03101be9"))
	else:shade(px(x+144.*m,y-21.*m),433.*m,136.*m,Color("020d1cd7"))
	# Rescue insignia and suit integrity
	var p:=x+21.*m
	var q:=y-1.
	rect(p-14.*m,q-4.*m,28.*m,8.*m,SHADOW)
	rect(p-4.*m,q-14.*m,8.*m,28.*m,SHADOW)
	rect(p-13.*m,q-3.3*m,26.*m,6.6*m,c)
	rect(p-3.3*m,q-13.*m,6.6*m,26.*m,c)
	label(x+55.*m,y-1.,str(ceili(suit.hp)),roundi(40.*m),c,NUMBERS,0,-1.,5)
	var left:=x+131.*m
	rect(left-2.,y-4.,w+4.,14.*m,SHADOW)
	rect(left,y-2.,w,10.*m,Color(PAPER,.19))
	rect(left,y-2.,w*smooth_hp/duration,10.*m,RED)
	rect(left,y-2.,w*suit.hp/duration,10.*m,c)
	for i in range(1,5):rect(left+i*w*.2-1.,y-3.,2.1,12.*m,Color(INK,.84))
	if suit.plates>0.:
		rect(left-1.,y-14.*m,w+2.,6.*m,SHADOW)
		rect(left,y-13.*m,w*minf(1.,suit.plates/50.),4.*m,accent)
	if diver.strength<99. or diver.sprinting:
		rect(left,y+19.*m,w,5.*m,SHADOW)
		rect(left,y+19.*m,w*diver.strength*.01,4.*m,WARNING if diver.strength<22. else PAPER)
	if display_mode!=0 or hurt:
		var sy:=y-54.*m
		var a:=cap(x+3.,sy,input.hint(Controls.HEAL),c,roundi(17.*m))
		label(x+a+14.,sy,str(suit.kits),roundi(24.*m),PAPER,NUMBERS,0,-1.,4)
		var start:=x+a+66.*m
		var b:=cap(start,sy,input.hint(Controls.DECOY),PAPER,roundi(17.*m))
		var end:=start+b+14.
		label(end,sy,str(suit.lures),roundi(24.*m),PAPER,NUMBERS,0,-1.,4)
		arc(end+36.*m,sy,5.4*m,-1.28,1.28,c,1.85)
		arc(end+36.*m,sy,11.6*m,-1.17,1.17,c,1.92)
		var sx:=left+w-16.*m
		circle(sx,sy,21.*m,FOG)
		arc(sx,sy,20.*m,-PI*.5,PI*1.5,RULER,2.)
		arc(sx,sy,20.*m,-PI*.5,-PI*.5+TAU*(1.-diver.scan_cd/suit.scan_cd()),accent,3.)
		if diver.scan_cd>.0:
			label(sx,sy,str(ceili(diver.scan_cd)),roundi(23.*m),PAPER,NUMBERS,1)
		else:label(sx,sy,input.hint(Controls.SCAN),roundi(20.*m),accent,NUMBERS,1)
	if diver.crouch or diver.lamp_on:
		var mode:=("蹲伏  " if diver.crouch else "")+("头灯" if diver.lamp_on else "")
		label(x+4.,y+46.*m,mode,roundi(20.*m),PAPER,MEDIUM,0,-1.,4)
	alpha=before

func tool_panel() -> void:
	if not diver.allow_tools:return
	var m:=ui_scale
	var right:=1840.+minf(origin.x*.529,164.)
	var y:=982.+origin.y*.43
	var i:=suit.selected
	var ammo:int=suit.mags[i]
	var reserve:int=suit.rounds[i]
	var urgent:=ammo==0
	var c:=WARNING if urgent else PAPER
	var old:=alpha
	if solid_hud:rect(right-222.*m,y-87.*m,241.*m,123.*m,Color("03101be9"))
	else:
		alpha*=1.-diver.aim*.22
		shade(px(right-88.*m,y-19.*m),296.*m,138.*m,Color("020c16dc"))
	var u:=right-102.*m
	label(right,y+2.,str(reserve).pad_zeros(2),roundi(33.*m),GRAY,NUMBERS,2,-1.,4)
	label(right-66.*m,y,"/",roundi(28.*m),GRAY,NARROW,1,-1.,3)
	label(u,y-3.,str(ammo).pad_zeros(2),roundi(51.*m),c,NUMBERS,2,-1.,5)
	if display_mode==1:label(right,y-57.*m,Gear.NAMES[i],roundi(23.*m),PAPER,MEDIUM,2,-1.,4)
	if diver.busy=="reload":
		rect(right-180.*m,y+34.*m,180.*m,4.,SHADOW)
		rect(right-180.*m,y+34.*m,180.*m*maxf(0.,diver.action_phase()),4.,accent)
	elif ammo<=2 and reserve>0 and diver.busy=="":
		var action:=input.hint(Controls.LOAD)
		var w:=tw(action,18)+28.
		cap(right-67.-w,y+44.*m,action,WARNING,18)
		label(right,y+44.*m,"装填",21,WARNING,MEDIUM,2,-1.,3)
	alpha=old

func bearing_strip() -> void:
	if mission.hammer and mission.hammer.in_play():return
	if current_boss or display_mode!=1 and not guidance_needed:return
	if mission.current.is_empty():return
	var dst:Vector3=(mission.bearings if guidance_needed else mission.marker)-diver.eyes()
	var az:=wrapf(atan2(dst.x,-dst.z)+diver.yaw,-PI,PI)
	var y:=64.-minf(origin.y*.38,27.)
	var x:=960.
	var deg:=rad_to_deg(az)
	var bearing:=rad_to_deg(-diver.yaw)
	var old:=alpha
	alpha*=lerpf(.984 if solid_hud else .88,.15,diver.aim)
	if solid_hud:rect(x-258.,y-25.,516.,50.,Color("03101bd9"))
	else:shade(px(x,y),324.,67.,Color("04111a94"))
	var numbers:=["N","NE","E","SE","S","SW","W","NW"]
	for i in range(floori(bearing/5.)-11,ceili(bearing/5.)+12):
		var offset:float=i*5.-bearing
		var k:=1.-smoothstep(29.,54.,absf(offset))
		var height:=9. if i%3==0 else 4.
		if i%9==0:
			label(x+offset*4.6,y,numbers[posmod(roundi(i/9.),8)],19,Color(PAPER,k),NUMBERS,1,-1.,3)
		else:
			rect(x+offset*4.6-1.,y-height*.5,2.1,height,Color(SHADOW,k*.63))
			rect(x+offset*4.6-.67,y-height*.5,1.36,height,Color(PAPER,k*.79))
	polygon(PackedVector2Array([px(x-4.1,y+19.),px(x+4.1,y+19.),px(x,y+13.)]),PAPER)
	if absf(deg)>48.:
		angle(x+signf(deg)*218.,y,8.,int(signf(deg)),AMBER,2.6)
	else:
		var t:=x+deg*4.6
		strip(t,y-14.,t,y-20.,AMBER,3.8)
	alpha=old

func task_panel() -> void:
	if mission.current.is_empty():return
	var left:=74.-minf(origin.x*.43,156.)
	var y:=83.-minf(origin.y*.33,32.)
	var old:=alpha
	var m:=ui_scale
	var extended:bool=objective_time>0. or mark_time>0.
	var detail:String=mission.current.get("detail","")
	var text:String=mission.current.get("label","")
	var steps:String=""
	if mission.lead and mission.lead.carry:
		steps="%03d m  /  140 m"%ceili(mission.lead.meters)
	if mission.current.kind=="guard":
		var remaining:=ceili(maxf(.0,mission.current.limit-mission.fight_clock))
		steps="%02d:%02d"%[floori(remaining/60.),remaining%60]
	if mission.current.kind in ["all","survey"]:
		var n:=0
		for target in mission.current.targets:n+=int(bool(mission.flags.get(target,false)))
		steps=("%d / 63"%(57+n)) if mission.current.id=="mark" and mission.turnout else "%d / %d"%[n,mission.current.targets.size()]
	var font_size:=roundi(26.*m)
	if steps!="":text+="   "+steps
	var w:=tw(text,font_size,MEDIUM)
	var lines:=PackedStringArray()
	if extended and detail!="":lines=wrap_lines(detail,roundi(22.*m),510.*m)
	var extra:=34.*lines.size()*m
	alpha*=1.-diver.aim*(.26 if solid_hud else .61)
	if not extended and not solid_hud:alpha*=.921
	var note_active:=task_time>0. and task_done!=""
	var span:=w
	for sub in lines:span=maxf(span,tw(sub,roundi(22.*m),BOOK))
	if note_active:span=maxf(span,tw("✓  "+task_done,roundi(22.*m),MEDIUM))
	if solid_hud or not diver.allow_tools:
		var box:=minf(682.*m,maxf(span+87.*m,283.*m))
		var hh:=61.*m+extra+(49.*m if note_active else .0)
		rect(left-15.*m,y-27.*m,box,hh,Color("03101bed") if solid_hud else Color("071322d5"))
	else:
		var lift:=extra+(51.*m if note_active else .0)
		var cover:=maxf(436.*m,(span+56.*m)*.994)
		shade(px(left+(.319*span+42.*m),y+lift*.44),cover,92.*m+lift*.954,Color("030d1ad6"))
	var dot:=px(left+13.,y)
	circle(dot.x,dot.y,13.*m,SHADOW)
	hexagon(dot.x,dot.y,12.*m,AMBER,false,PI*.5,2.3)
	circle(dot.x,dot.y,3.7*m,AMBER)
	label(left+43.*m,y,text,font_size,PAPER,MEDIUM,0,674.,4)
	for i in lines.size():label(left+43.*m,y+(43.+i*34.)*m,lines[i],roundi(22.*m),Color("dce6e9"),BOOK,0,-1.,4)
	if note_active:
		alpha*=minf(1.,task_time*2.)
		label(left+43.*m,y+(56.*m)+extra,"✓  "+task_done,roundi(22.*m),GREEN,MEDIUM,0,-1.,3)
	alpha=old

func _screen(where:Vector3) -> Vector2:return camera.unproject_position(where)-origin

func _offscreen(world:Vector3,margin:=Vector2(112.,116.)) -> Vector3:
	var target:Vector3=camera.global_transform.affine_inverse()*world
	var vector:=Vector2(target.x,-target.y)
	if target.z>.0:
		vector.x=signf(target.x)*maxf(absf(target.x),absf(target.z))
		if absf(vector.x)<.01:vector.x=-1.
	var heading:=vector.angle()
	var span:=area.size*.5-margin
	var fac:=minf(span.x/maxf(.0001,absf(vector.x)),span.y/maxf(.0001,absf(vector.y)))
	var aim:=center+vector*fac
	return Vector3(aim.x,aim.y,heading)

func _arrow(p:Vector2,a:float,n:float,c:Color) -> void:
	var u:=Vector2.from_angle(a)
	var s:=u.orthogonal()
	var back:=p-u*n*.56
	var pts:=PackedVector2Array([p+n*u,back+n*s*.82,p-u*.19*n,back-n*s*.82])
	polygon(pts,c)

func beacon() -> void:
	if mission.current.is_empty() or diver.aim>.47 or diver.busy=="use":return
	if not mission.prompt.is_empty() and mission.is_goal(mission.prompt.id):return
	var world:=mission.bearings
	if mission.player.position.distance_squared_to(world)<1.:world=mission.marker
	var off:=camera.is_position_behind(world)
	var p:Vector2=px(0,0) if off else _screen(world)
	var radius:=12.8*ui_scale
	var old:=alpha
	var span:=maxf(mark_time,maxf(mission.marked_for,objective_time))
	if profile.options.guide==1:span=maxf(span,diver.silence-12.)
	alpha*=minf(1.,span*3.2) if profile.options.guide!=2 else .98
	if off or not area.grow(-116.).has_point(p):
		var v:=_offscreen(world,Vector2(95.,168.))
		p=Vector2(v.x,v.y)
		circle(p.x,p.y,17.,FOG)
		_arrow(p,v.z,11.3,AMBER)
	else:
		var d:=diver.eyes().distance_to(mission.marker)
		if p.distance_to(center)<28.:p.y-=48.
		circle(p.x,p.y,radius+3.7,SHADOW)
		hexagon(p.x,p.y,radius,AMBER,false,PI*.5,2.31)
		if world.distance_squared_to(mission.marker)>1.:
			strip(p.x-4.,p.y+2.,p.x,p.y-3.,AMBER,2.4)
			strip(p.x,p.y-3.,p.x+4.,p.y+2.,AMBER,2.4)
		else:circle(p.x,p.y,3.4,AMBER)
		if d>2.31:label(p.x,p.y-32.*ui_scale,"%d m"%ceili(d),roundi(23.*ui_scale),PAPER,NUMBERS,1,-1.,4)
	if mark_time>0. or profile.options.guide==2 or scanned>0.:
		var last:=Vector2.ZERO
		var k:=0
		for knot in mission.guidance:
			var range_m:=diver.position.distance_to(knot)
			if range_m>15.:break
			if range_m<1.1 or camera.is_position_behind(knot):continue
			var point:=knot+Vector3.UP*.105
			var here:=_screen(point)
			if not area.grow(-34.).has_point(here):last=Vector2.ZERO;continue
			if here.distance_to(last)<24.:continue
			if last!=Vector2.ZERO and k<12:
				var c:=Color(accent,.64*(1.-smoothstep(9.,15.,range_m)))
				var offset:=.64 if reduced else fposmod(canvas_time*1.57,1.)
				_arrow(last.lerp(here,offset),last.angle_to_point(here),8.,c)
			last=here;k+=1
	alpha=old

func hit_overlay() -> void:
	if suit.hp<=0.:return
	var old:=alpha
	var edge:=clampf((34.-suit.hp)/32.,0.,1.)
	if edge>0.:
		edge*=.79+.21*sin(.0 if reduced or quiet else canvas_time*4.4)
	if thermal>.0 or edge>.0:
		var f:=minf(.49,(.23*edge+.51*thermal)*(.43 if quiet else 1.))
		var glow_col:=Color(.48,.026,.008,f)
		var clear:=Color(.22,.0,.0,.0)
		var rect0:=area.grow(3.)
		gradient(Rect2(rect0.position,Vector2(316,rect0.size.y)),glow_col,clear)
		gradient(Rect2(rect0.end.x-316.,rect0.position.y,316.,rect0.size.y),clear,glow_col)
		gradient(Rect2(rect0.position,Vector2(rect0.size.x,163.)),glow_col,clear,false)
		gradient(Rect2(rect0.position.x,rect0.end.y-180.,rect0.size.x,180.),clear,glow_col,false)
	for wound in wounds:
		var v:Vector3=camera.global_transform.affine_inverse()*wound[0]
		var theta:=atan2(v.z,v.x)
		if Vector2(v.x,v.z).length_squared()<.009:theta=PI*.5
		var amplitude:=clampf(wound[1]*1.57,0.,1.)
		var r:=127.+5.1*amplitude
		alpha=old*amplitude
		arc(960.,540.,r,theta-.27,theta+.27,SHADOW,8.)
		arc(960.,540.,r,theta-.26,theta+.26,RED,4.6)
		_arrow(center+Vector2.from_angle(theta)*(r+14.),theta,9.2,RED)
	alpha=old

func aim_point() -> void:
	if diver.busy in ["heal","use","scan","throw","equip"]:return
	if not diver.allow_tools:
		if reticle_mode==3:return
		arc(center.x,center.y,1.481,.0,TAU,SHADOW,5.4)
		arc(center.x,center.y,1.141,.0,TAU,PAPER,2.619)
		if mission.prompt.get("active",false):
			arc(center.x,center.y,8.271,.0,TAU,SHADOW,3.638)
			arc(center.x,center.y,8.274,.0,TAU,accent,1.867)
		return
	var x:=center.x
	var y:=center.y
	var i:=suit.selected
	var old:=alpha
	var radius:=9.3+minf(diver.speed*1.7,10.)+minf(16.,diver.kick.length()*63.)
	if diver.busy=="reload":
		arc(x,y,20.,0.,TAU,SHADOW,4.)
		arc(x,y,20.,-PI*.5,-PI*.5+TAU*diver.action_phase(),PAPER,2.4)
		return
	if reticle_mode!=3:
		alpha*=clampf(1.-diver.aim*.85,.17,1.)
		if not mission.prompt.is_empty():alpha*=.44
		if i==1 and reticle_mode==0:
			radius+=16.8
			for j in 4:
				var a:=j*PI*.5
				arc(x,y,radius,a-.47,a+.47,SHADOW,4.7)
				arc(x,y,radius,a-.47,a+.47,PAPER,2.05)
		elif reticle_mode in [0,2]:
			for j in 4:
				if j==3 and reticle_mode==0:continue
				var v:=Vector2.from_angle(j*PI*.5)
				var a:=center+v*radius
				var b:=a+v*(6.9 if reticle_mode==0 else 10.)
				draw_line(a-v,b+v,col(SHADOW),4.24,true)
				draw_line(a,b,col(PAPER),2.3,true)
		alpha=old
		if diver.aim<.49 or reticle_mode in [1,2]:
			circle(x,y,3.68,SHADOW)
			circle(x,y,2.33,PAPER)
	if i==2 and diver.charge>.001:
		var f:=clampf(diver.charge,0.,1.)
		var c:=AMBER if f>.992 else accent
		arc(x,y,29.,-.5*PI,1.5*PI,SHADOW,5.4)
		arc(x,y,29.,-.5*PI,-.5*PI+TAU*f,c,3.1)
		arc(x,y,33.,-.5*PI,-.5*PI+TAU*f,Color(c,.58),1.7)
	if cross_flash>.0:
		var c:Color=RED if finish else (AMBER if headshot else WHITE)
		alpha*=minf(1.,cross_flash*8.)
		for j in 4:
			var n:=Vector2.from_angle(PI*.25+j*PI*.5)
			var a:=center+n*(7.+cross_flash*11.)
			var b:=a+n*(11.8 if headshot else 7.9)
			draw_line(a-n,b+n,col(SHADOW),5.23,true)
			draw_line(a,b,col(c),2.85,true)
	if barrier>0.:
		alpha=old*minf(1.,barrier*5.)
		arc(x,y,25.,0.,PI,AMBER,3.)
		strip(x-25,y,x-25,y-7.,AMBER,3.)
		strip(x+25,y,x+25,y-7.,AMBER,3.)
	alpha=old

func interact() -> void:
	if diver.busy=="use":
		var p:=diver.action_phase()
		if p<.933 and display_mode!=2:
			var angle0:=PI*-.5
			arc(960.,659.,13.,0.,TAU,FOG,5.)
			arc(960.,659.,13.,angle0,angle0+p*TAU,accent,3.5)
		return
	if mission.prompt.is_empty() or diver.aim>.55:return
	var item:=mission.prompt
	var text:String=item.label
	var tip:String=item.tip
	var active:bool=item.active
	var tone:=accent if active else AMBER
	var m:=ui_scale
	var y:=678.
	var icon:=input.hint(Controls.INTERACT) if active else ""
	var icon_size:=roundi(23.*m)
	var font_size:=roundi(25.*m)
	var iw:=maxf(34.,tw(icon,icon_size,MEDIUM)+18.) if active else 27.*m
	var w:=minf(868.,tw(text,font_size,MEDIUM))+iw+49.
	var a:=960.-w*.5
	var h:=56.*m
	var b:=a+w
	rect(a,y-h*.5,w,h,Color("04111dcf"))
	rect(a,y-h*.5,3.,h,tone)
	if active:cap(a+17.,y,icon,tone,icon_size,false)
	else:
		outline(a+16.,y-2.,18.,15.,tone,2.3)
		arc(a+25.,y-2.,7.,PI,TAU,tone,2.4)
	label(a+iw+32.,y,text,font_size,WHITE,MEDIUM,0,869.)
	if tip!="":
		var lines:=wrap_lines(tip,roundi(22.*m),713.*m)
		for i in mini(2,lines.size()):label(960.,y+h*.5+24.+i*31.,lines[i],roundi(22*m),PAPER,MEDIUM,1,-1.,4)
	if display_mode!=2 and not camera.is_position_behind(item.p):
		var p:=_screen(item.p)
		if area.grow(-28.).has_point(p):
			if p.distance_to(center)>37. and item.icon not in ["panel","console","power","screen"] and p.distance_to(center)>98.:
				arc(p.x,p.y,8.,0,TAU,FOG,5.)
				arc(p.x,p.y,8.,0,TAU,tone,2.7)
			else:
				# Put focus marks just outside the busy centre of the screen.
				corner(936.,516.,48.,48.,8.,tone,1.628)

func lesson_box() -> void:
	if tip_time<=.0 or diver.aim>.2 or diver.busy=="use" or not profile.options.tutorial:return
	var hints:=_hint_data(current_tip)
	if hints.is_empty():return
	var old:=alpha
	alpha*=minf(1.,tip_time*3.67)
	var total:=.0
	for j in range(0,hints.size(),2):
		total+=maxf(32.,tw(hints[j],20,MEDIUM)+16.)+12.+tw(hints[j+1],22)
		if j:total+=32.
	var right:=1845.+minf(origin.x*.45,143.)
	var y:=222.-minf(origin.y*.5,51.)
	if current_boss:y+=92.
	rect(right-total-37.,y-26.,total+37.,52.,Color("04121bcf"))
	rect(right-3.,y-26.,3.,52.,accent)
	var x:=right-total-19.
	for j in range(0,hints.size(),2):x+=key_hint(x,y,hints[j],hints[j+1],PAPER,22)+32.
	alpha=old

func notice() -> void:
	if status_time<=.0:return
	var old:=alpha
	alpha*=minf(1.,status_time*4.)
	var y:=371. if not mission.prompt.is_empty() else 652.
	if diver.busy=="use":y=379.
	var font:=roundi(24*ui_scale)
	var w:=tw(status,font,MEDIUM)
	var colour:=AMBER if alert else PAPER
	rect(960.-w*.5-20.,y-24.,w+40.,48.,Color("07121cdc"))
	label(960.,y,status,font,colour,MEDIUM,1)
	alpha=old

func resources() -> void:
	var right:=1845.+minf(origin.x*.45,143.)
	var old:=alpha
	var y:=839.
	for item in supplies:
		alpha=old*minf(1.,item[1]*3.14)
		var lines:=wrap_lines(item[0],23,570.,MEDIUM)
		for i in range(lines.size()-1,-1,-1):
			var s:String=lines[i]
			label(right,y,s,23,PAPER,MEDIUM,2,-1.,4)
			y-=33.
		y-=12.
	alpha=old
	if introduction>0. or discovered>.0:
		var use_location:=introduction>0.
		var left:float=introduction if use_location else discovered
		alpha=old*minf(1.,left*2.21)
		var top:=84.-minf(origin.y*.29,22.)
		var text:String=place_header if use_location else area_name
		var sub:String=mission.data.subtitle if use_location else mission.section.get("tag","")
		var sz:=32 if use_location else 26
		if solid_hud:
			var cap_width:=maxf(tw(text,sz,MEDIUM),tw(sub,21,MEDIUM))+44.
			rect(right+19.-cap_width,top-26.,cap_width,93.,Color("03101be8"))
		else:shade(px(right-69.,top+15.),327.,125.,Color("020d18d3"))
		label(right,top,text,sz,PAPER,MEDIUM,2,-1.,4)
		if sub!="":label(right,top+42.,sub,21,GRAY,MEDIUM,2,-1.,4)
		alpha=old

func adversaries() -> void:
	var old:=alpha
	for bot in mission.arena.units:
		if not bot.enabled or bot.hp<=0. or bot.dormant:continue
		var point:=bot.optical(false)
		var telegraph:=bot.state=="windup"
		var marked:=bot.mark>0.
		var d:=point.distance_to(diver.eyes())
		if d>67. or (not telegraph and not marked):continue
		var off:=camera.is_position_behind(point)
		var p:=Vector2.ZERO if off else _screen(point)
		var pct:=bot.fraction() if telegraph else .0
		if off or not area.grow(-64.).has_point(p):
			if telegraph:
				var v:Vector3=camera.global_transform.affine_inverse()*point
				var a:=atan2(v.z,v.x)
				var off_p:=center+Vector2.from_angle(a)*189.
				alpha=old*(.61+pct*.39)
				arc(960.,540.,173.,a-.101,a+.101,AMBER,3.1)
				_arrow(off_p,a,9.4,RED if pct>.72 else AMBER)
			alpha=old
			continue
		if marked:
			alpha=old*minf(1.,bot.mark*2.14)
			var radius:=clampf(126./maxf(1.,d),7.,24.)
			arc(p.x,p.y,radius,0.,TAU,Color(SHADOW,.84),4.1)
			arc(p.x,p.y,radius,0.,TAU,accent,1.9)
			if display_mode==1 and diver.aim<.65 and bot!=current_boss:
				var q:=p+Vector2(0.,-clampf(500./maxf(1.,d),39.,141.))
				rect(q.x-47.,q.y-2.5,94.,7.,SHADOW)
				rect(q.x-45.,q.y,90.*clampf(bot.hp/bot.max_hp,.0,1.),3.,accent)
				if d<28.:label(q.x,q.y-19.,Machine.NAMES[bot.kind],19,PAPER,MEDIUM,1,-1.,3)
		if telegraph and not marked and bot.kind!="spider":
			alpha=old
			var k:=clampf(320./maxf(d,1.),41.,108.)
			var col0:=AMBER if pct<.77 else RED
			var y:=p.y-k
			arc(p.x,y,10.,-PI*.5,-PI*.5+TAU*pct,col0,3.)
			circle(p.x,y,3.,col0)
		alpha=old

func avoids() -> void:
	for hit in danger:
		var p:Vector3=hit[0]
		var t:float=hit[1]
		var radial:float=hit[3]
		var dist:=p.distance_to(diver.position)
		if dist>radial+7.:continue
		var no_room:=camera.is_position_behind(p)
		var screen:=_screen(p) if not no_room else Vector2.ZERO
		if no_room or not area.grow(-72.).has_point(screen):
			var a:Vector3=camera.global_transform.affine_inverse()*p
			screen=center+Vector2.from_angle(atan2(a.z,a.x))*226.
		var c:=RED if dist<=radial+.5 else AMBER
		var x:=screen.x
		var y:=screen.y
		circle(x,y,19.,FOG)
		arc(x,y,18.,-.5*PI,-.5*PI+TAU*clampf(t/hit[2],.0,1.),c,3.2)
		label(x,y,"!",25,PAPER,BOLD,1)
		if dist<radial:label(x,y-41.,"避开落点",22,c,MEDIUM,1,-1.,4)
	for wave in shock:
		var p:Vector3=wave[0]
		var time:=diver.position.distance_to(p)/8.4-(2.62-float(wave[1]))
		if time>.0 and time<.91:
			key_hint(873.,403.,input.hint(Controls.JUMP),"跳过冲击波",AMBER,23)
			break


func _press_panel()->void:
	var h=mission.hammer
	if not h.in_play():return
	var q:Dictionary=h.q
	var active:bool=q.mode in ["lock","drop"]
	var stroke:bool=q.mode=="crush"
	var on_target:int=h.near_pin(h.player_at(mission))
	var gap:float=h.distance_to_edge(mission)
	var y:=65.-minf(origin.y*.33,31.)
	var v:float=h.time_left()
	var center0:=960.
	var c:=AMBER
	var msg:="站到黄色圆盘上"
	if q.mode=="track":
		if q.bait>=0:
			c=accent
			msg="信号追踪   /   诱饵"
		elif on_target>=0:
			c=accent
			msg="保持位置，等红圈锁定"
		elif q.perch>1.:
			msg="靠近场内的触头"
	elif active:
		c=RED if gap<=.0 else GREEN
		msg="冲刺离开红圈" if gap<=.0 else ("落点已对准" if q.locked>=0 else "已离开落点")
	else:
		c=GREEN if q.locked>=0 else AMBER
		msg="触头断开" if q.locked>=0 else "正在回收冲头"
	var shell:=Color("05101cd8")
	rect(center0-218.,y-31.,436.,103.,shell)
	label(center0-195.,y-5.,"F–17   /   总回收台",22,PAPER,MEDIUM)
	for i in 3:
		var done:bool=(int(q.broken)&(1<<i))!=0
		var x:=center0+65.+i*46.
		var shade0:=GREEN if done else c if q.active==i else AMBER
		circle(x,y-5.,13.7,shade0,2.4)
		if done:
			strip(x-6.,y-5.,x-1.,y,GREEN,3.)
			strip(x-1.,y,x+7.,y-10.,GREEN,3.)
		else:label(x,y-6.,str(i+1),19,shade0,NUMBERS,1)
	rect(center0-195.,y+15.,388.,3.,Color("41535d"))
	var ratio:float=clampf(v/(float(q.hold)+.461),.0,1.) if active else 1.
	rect(center0-195.,y+14.,388.*ratio,5.,c)
	label(center0-195.,y+43.,msg,24,c,MEDIUM)
	if active:label(center0+191.,y+43.,"%.2f s"%v,24,PAPER,NUMBERS,2)
	elif q.mode=="track" and on_target>=0:label(center0+191.,y+43.,"R–%02d"%(on_target+1),23,accent,NUMBERS,2)
	if active and gap<1.4:
		var l:=RED if gap<.0 else GREEN
		var remaining:=clampf(-gap,.0,3.48)
		circle(center.x,center.y,68.,Color(INK,.49),7.2)
		arc(center.x,center.y,68.,-.5*PI,-.5*PI+TAU*maxf(.005,ratio),l,4.7)
		if gap<=.0:
			rect(center.x-133.,center.y+85.,266.,52.,shell)
			label(center.x,center.y+109.,"离开落点   /   %.1f m"%(ceili(remaining*10.)*.1),24,PAPER,MEDIUM,1)
	if stroke and q.step<.19 and not reduced:circle(center.x,center.y,87.+float(q.step)*211.,Color(c,.32*(1.-q.step/.19)),3.2)

func boss_line() -> void:
	var w:=470.
	var x:=960.-w*.5
	var y:=91.-minf(44.,origin.y*.33)
	var bot:=current_boss
	var k:=clampf(bot.hp/bot.max_hp,0.,1.)
	label(960.,y-36.,bot.spec.get("title",Machine.NAMES[bot.kind]),26,PAPER,MEDIUM,1,-1.,5)
	rect(x-2.,y-2.,w+4.,12.,FOG)
	rect(x,y,w*k,8.,WARNING if bot.escalated<2 else RED)
	for value in [.29,.66]:rect(x+w*value-2.,y-2.,3.4,12.,PAPER)
