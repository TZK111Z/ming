extends Node
signal returned
const Room=preload("room.gd")
const Notes=preload("logbook.gd")
const DeskView=preload("desk_view.gd")
const Library=preload("res://catalog.gd")
const Trace=preload("trace.gd")
const EFFECTS:=["relay","jangle","tap_0","tap_1","plate","clicker","creak","link","link_low","bolt","hinge"]
const REEL_IN:=[
	["room",4.93,"","极夜里，六个人顺着吊缆下去。"],
	["chair",5.72,"","第七个人坐在井口。偶尔咳嗽一声，下面的人就知道，这头有人在听。"],
	["sender",6.52,"leah_games_1",""],
	["hands",6.46,"","夜班邮袋里有六张画，落款都被海水泡掉了。还剩一卷通话带。"],
	["glass",5.76,"","对齐每一段录音，听听他们聊了什么。把画还给画它的人。"]
]
const REEL_OUT:=[
	["map",5.65,"","六个挂位。六个名字。"],
	["desk",7.41,"leah_games_3",""],
	["cup",3.17,"leah_games_4",""],
	["air",7.95,"leah_games_5",""],
	["hands",6.91,"leah_games_6",""],
	["sender",4.78,"","邮袋底下还有一张空白卡。你从厨房的窗户往外看，能看到什么？"]
]
const SHOTS:=[["hands","air","final"],["hands","chair","sender"]]
var host
var deck
var qa:=false
var clean:=false
var keymode:="key"
var popup:=""
var returning:=false
var active:=false
var paper:=Notes.new()
var room:=Room.new()
var hud:=DeskView.new()
var pictures:Array[Texture2D]=[]
var wind:=AudioStreamPlayer.new()
var effects:={}
var pool:Array[AudioStreamPlayer]=[]
var channel:=0
var record:={}
var state:="welcome"
var previous:=""
var total_clock:=.0
var age:=.0
var freeze:=false
var side:=0
var hint_stage:=0
var hint_text:=""
var hint_time:=.0
var toast:=""
var linger:=.0
var shot_type:=""
var shot_index:=0
var shot_time:=.0
var shot_length:=0.
var spoken:=""
var caption:=""
var reel:=[]
var cut:=.0
var playback:=0.
var wind_target:=.0
var tag_cleared:=[0.,0.,0.,0.,0.,0.]
var tag_order:=[]
var posting:=.0
var gallery_page:=0
var target_owner:=0
var editor:=0
var answer:=0
var select_id:=""
var drag:=false
var drag_origin:=Vector2.ZERO
var drag_tick:=0
var holding:=""
var repeat_wait:=.0
var pressed_key:=0
var dirty:=false
var save_due:=.0
var smooth_turn:=.0
var base:=""

func launch(caller,save_folder:String)->void:
	host=caller
	qa=host.qa
	deck=host.deck
	keymode=host.keymode
	base=save_folder
	record={"song":deck.song,"time":deck.elapsed,"paused":deck.paused,"order":deck.order,"bank":deck.page,"cue":deck.cue}
	deck.stop_voice()
	deck.order=1
	deck.select(2,not deck.paused)
	add_child(wind)
	var winter:AudioStreamOggVorbis=load("res://assets/audio/beds/whiteout.ogg").duplicate()
	winter.loop=true
	wind.stream=winter
	wind.volume_db=-32.
	wind.play()
	for key:String in EFFECTS:effects[key]=load("res://assets/audio/field/"+key+".wav")
	for n in 5:
		var a:=AudioStreamPlayer.new()
		add_child(a)
		pool.append(a)
	paper.connect_folder(base)
	for n in 8:pictures.append(load("res://seventh/cards/window_%d.jpg"%n))
	add_child(room)
	room.start(host.studio.high)
	var layer:=CanvasLayer.new()
	layer.layer=10
	add_child(layer)
	layer.add_child(hud)
	hud.gui=self
	hud.start()
	for n in 6:
		var id:int=Notes.OWNER[n]
		if paper.checked[n]:
			tag_cleared[id]=1.
			room.postcard(pictures[n],id)
	if paper.complete:
		room.postcard(pictures[6+paper.choice])
		answer=paper.choice
		room.dawn=1.
	elif paper.count()>0 and paper.found[paper.current]:
		room.postcard(pictures[paper.current])
	playback=(Notes.TIMECODE[paper.current]-.887)/120.
	wind_target=playback
	room.transition("first",0.)
	active=true
	if paper.warning!="":tell(paper.warning,5.6)
	hud.queue_redraw()

func sfx(key:String,level:float=-9.,pitch:=1.)->void:
	if not deck.enabled or not effects.has(key) or returning:return
	channel=(channel+1)%pool.size()
	var a:AudioStreamPlayer=pool[channel]
	a.stop()
	a.stream=effects[key]
	a.pitch_scale=clampf(pitch,.64,1.467)
	a.volume_db=level+linear_to_db(maxf(.001,deck.volume))
	a.play()

func checkpoint()->void:
	dirty=false
	save_due=0.
	if not paper.checkpoint():tell(paper.warning,3.8)

func mark()->void:
	dirty=true
	save_due=.72

func tell(msg:String,t:=2.37)->void:
	toast=msg
	linger=t

func _release_inputs()->void:
	drag=false
	holding=""
	select_id=""
	pressed_key=0
	repeat_wait=.0

func _notify_focus()->void:
	if not host._focused:
		_release_inputs()

func change(new_state:String,framing:String="",cut_now:=true)->void:
	_release_inputs()
	hint_stage=0
	hint_time=.0
	previous=state
	popup=""
	age=.0
	state=new_state
	if new_state!="cinema":
		shot_type=""
		caption=""
		spoken=""
		freeze=false
	if new_state not in ["folio","letter","cinema"]:deck.stop_voice()
	room.movie=state in ["welcome","cinema","ending","choice","library"]
	if framing!="":
		room.transition(framing,.0 if cut_now else .473)
		if cut_now:cut=.293
	if state=="board":
		editor=paper.pending_mail()
		if editor<0:
			editor=0
			for i in 6:
				if not paper.checked[i]:editor=i;break
	if state in ["matrix","letter","board","ending","choice"]:checkpoint()
	hud.queue_redraw()

func title_action()->void:
	if paper.complete:
		answer=paper.choice
		change("ending","final")
	elif paper.arrived()==6:roll("address")
	elif paper.started:
		if paper.addressed()==6:change("board","sign")
		elif paper.found[paper.current]:read_letter(paper.current,false)
		else:load_signal(paper.current)
	else:roll("start")

func roll(kind:String)->void:
	change("cinema")
	deck.stop_voice()
	shot_type=kind
	if kind=="start":
		reel=REEL_IN.duplicate(true)
		room.postcard(pictures[0])
		room.dawn=.0
	elif kind=="address":
		reel=REEL_OUT.duplicate(true)
		room.postcard(pictures[2])
		deck.select(3,not deck.paused)
		deck.jump(.37)
	else:
		reel=[]
		for k in 3:
			reel.append([SHOTS[answer][k],5.11 if k<2 else 7.26,"",Notes.FAREWELL[answer][k]])
		room.postcard(pictures[6+answer])
		deck.select(0,not deck.paused)
		deck.jump(.457)
	start_shot(0)

func start_shot(n:int)->void:
	if n>=reel.size():
		end_film()
		return
	shot_index=n
	shot_time=.0
	cut=.26
	shot_length=reel[n][1]
	spoken=reel[n][2]
	caption=reel[n][3]
	room.transition(reel[n][0],.0)
	if not spoken.is_empty():
		var text:Dictionary=Library.RADIO[spoken]
		caption=text.text
		deck.play_clip(spoken,false)
		shot_length=maxf(shot_length,float(text.time)+.632)
	else:deck.stop_voice()
	if reel[n][0]=="chair":sfx("creak",-16.,.981)
	if reel[n][0]=="glass":sfx("relay",-12.,.93)
	if shot_type=="address" and n==1:room.postcard(pictures[2])
	if shot_type=="address" and n==5:room.postcard(null)

func end_film()->void:
	freeze=false
	deck.stop_voice()
	if shot_type=="start":
		paper.started=true
		var pending:=paper.pending(paper.current)
		if pending>=0:load_signal(pending)
		else:change("board","sign")
	elif shot_type=="address":
		room.postcard(null)
		answer=0
		change("choice","hands")
		mark_choice(answer)
	else:
		room.dawn=1.
		change("ending","final")

func load_signal(k:int)->void:
	sfx("relay",-13.,.94)
	deck.stop_voice()
	paper.select(k)
	wind_target=float(Notes.TIMECODE[paper.current])/120.
	if paper.found[paper.current]:
		read_letter(paper.current,false)
		return
	room.postcard(null)
	var where:="thread"
	if state=="matrix" and room.shot==where:where=""
	change("matrix",where)

func turn(direction:int)->void:
	if state!="matrix" or paper.found[paper.current]:return
	var old:int=paper.offsets[paper.current]
	paper.shift(direction)
	if old==paper.offsets[paper.current]:return
	wind_target=(float(Notes.TIMECODE[paper.current])+float(paper.offsets[paper.current])*.111)/120.
	smooth_turn=signi(direction)*.17
	sfx("tap_1",-15.,1.+.012*paper.offsets[paper.current])
	refresh_signal()

func refresh_signal()->void:
	hint_time=.0
	if paper.aligned():sfx("link",-15.,1.197)
	mark()

func assistance()->void:
	if state=="matrix":
		hint_stage+=1
		hint_text=paper.hint(hint_stage>=2)
	elif state=="letter":
		var nr:int=Notes.OWNER[paper.current]
		hint_text="值班簿上，留意「"+Notes.DUTY[nr]+"」这项分工。"
	elif state=="board":
		if paper.addressed()<6:hint_text="选择没有写好寄信人的卡片，按确认键打开。"
		elif paper.tries==0:hint_text="六张卡都有落款了。按核对键，让清点柜翻牌。"
		else:hint_text="铜环已经摘下的位置可以保留。点开未通过的卡，按分工重新配对。"
	else:return
	paper.nudges+=1
	hint_time=7.
	sfx("tap_0",-15.,1.)
	mark()

func capture()->void:
	if state!="matrix":return
	if not paper.recover():
		sfx("link_low",-13.,.81)
		hint_text="还差一点。"+paper.hint(false)
		hint_time=4.93
		return
	sfx("link",-8.,1.)
	wind_target=Notes.TIMECODE[paper.current]/120.
	read_letter(paper.current,true)

func read_letter(k:int,play:bool)->void:
	paper.select(k)
	if not paper.found[paper.current]:
		load_signal(paper.current)
		return
	target_owner=int(paper.assigned[paper.current])
	if target_owner<0:
		target_owner=0
		while target_owner<5 and paper.assigned.has(target_owner):target_owner+=1
	deck.stop_voice()
	room.postcard(pictures[paper.current])
	change("letter","hands")
	if play:deck.play_clip(Trace.CUES[paper.current],false)

func sign_letter(who:int)->void:
	if paper.checked[paper.current]:
		change("board","sign")
		return
	var old:=paper.assigned.find(who)
	if not paper.assign(who):
		sfx("link_low",-13.,.783)
		tell("这枚铜环已核对。请选另一位寄信人。")
		return
	sfx("plate",-12.,1.23)
	deck.stop_voice()
	if old>=0 and old!=paper.current:change("board","sign");tell("已调换两张卡片的落款。")
	elif paper.addressed()==6:change("board","sign")
	else:
		var next:=paper.pending_mail(paper.current+1)
		load_signal(next)
		tell("落款   "+Notes.NUMBERS[who]+"   "+Notes.NAMES[who],1.42)

func check_board()->void:
	if paper.addressed()<6:
		var slot:=paper.pending_mail()
		if slot>=0:load_signal(slot)
		return
	if paper.arrived()==6:
		change("choice","hands")
		return
	var done:=paper.inspect()
	var names:=[]
	for k:int in done:names.append(Notes.OWNER[k])
	names.sort()
	tag_order=names
	posting=0.
	if done.is_empty():
		sfx("link_low",-9.,.826)
		tell("没有新的匹配。对照铅笔字和夜班分工再看看。",3.71)
		checkpoint()
		return
	change("transfer","map")
	sfx("bolt",-14.,.835)
	checkpoint()

func _clear_tag(k:int,value:float)->void:
	var slot:int=Notes.OWNER.find(k)
	var tr:float=tag_cleared[k]
	if tr<.181 and value>=.181:sfx("jangle",-12.,.916+.036*k)
	if tr<.704 and value>=.704:
		sfx("bolt",-17.,.847)
		room.postcard(pictures[slot],k)
	tag_cleared[k]=value
	if value>.701:
		room.mail[k].position.z=.477-.152*smoothstep(.701,1.,value)

func finish_transfer()->void:
	for k:int in tag_order:
		tag_cleared[k]=1.
		room.postcard(pictures[Notes.OWNER.find(k)],k)
		room.mail[k].position.z=.325
	if paper.arrived()>=6:
		roll("address")
	else:
		change("board","sign")
		tell("已核对 %d 张。还有 %d 张需要重新落款。"%[paper.arrived(),6-paper.arrived()],3.)

func respond()->void:
	paper.decide(answer)
	if paper.complete:
		sfx("plate",-14.,.841)
		checkpoint()
		roll("finish")

func mark_choice(i:int)->void:
	answer=posmod(i,2)
	room.postcard(pictures[6+answer])
	sfx("tap_1",-15.,1.)

func show_window(i:int)->void:
	gallery_page=posmod(i,8)
	for j in 8:
		if gallery_page<6 and paper.found[gallery_page]:break
		if gallery_page>=6 and paper.unlocked&(1<<(gallery_page-6)):break
		gallery_page=(gallery_page+1)%8
	room.postcard(pictures[gallery_page])
	change("library","hands" if state!="library" else "")
	sfx("tap_1",-16.,1.301)

func save_window(i:int)->void:
	if i<0 or i>=8:return
	if i<6 and not paper.found[i]:return
	if i>=6 and not (paper.unlocked&(1<<(i-6))):return
	var parent:=base.path_join("展厅照片")
	var stem:="明信片_%02d_%s"%[i+1,Notes.CARDS[i]]
	var out:=parent.path_join(stem+".png")
	if DirAccess.make_dir_recursive_absolute(parent)!=OK:
		tell("写入失败。请把展厅放到可写目录。")
		return
	if FileAccess.file_exists(out):
		out=parent.path_join(stem+"_"+str(Time.get_ticks_msec())+".png")
	if FileAccess.file_exists(out):tell("这张卡片已保存。");return
	var pic:Image=pictures[i].get_image()
	if pic and pic.save_png(out)==OK:
		tell("已保存至「展厅照片」   "+out.get_file(),3.)
		sfx("link",-18.,1.194)
	else:tell("这次没有写入明信片，请检查目录。")

func _process(delta:float)->void:
	if not active or returning:return
	_notify_focus()
	var dt:=minf(.082,delta)
	linger=maxf(.0,linger-dt)
	hint_time=maxf(.0,hint_time-dt)
	cut=maxf(.0,cut-dt)
	if dirty:
		save_due-=dt
		if save_due<=.0:checkpoint()
	if popup!="" or freeze:
		hud.queue_redraw()
		return
	total_clock+=dt
	age+=dt
	var live:bool=state in ["letter","matrix","board","transfer","choice"]
	if live and (host._focused or qa):paper.elapsed+=dt
	if state=="cinema":
		shot_time+=dt
		if shot_time>=shot_length:start_shot(shot_index+1)
	elif state=="transfer":
		posting+=dt
		for i in tag_order.size():
			var span:=clampf((posting-.467*i)/1.25,.0,1.)
			if span>.0:_clear_tag(tag_order[i],span)
		if posting>1.906+.467*tag_order.size():finish_transfer()
	elif state=="matrix" and holding!="":
		repeat_wait-=dt
		if repeat_wait<=0.:
			repeat_wait=.112
			turn(1 if holding=="right" else -1)
	_animate_room(dt)
	hud.queue_redraw()

func _animate_room(dt:float)->void:
	var speed:=.0
	var level:=.032
	var channel_b:=false
	var t:=total_clock
	if state=="matrix":
		var diff:=wind_target-playback
		speed=clampf(14.*diff*120.,-38.,38.)
		if absf(smooth_turn)>.002:speed+=signf(smooth_turn)*.472
		playback=move_toward(playback,wind_target,absf(speed)*dt/120.)
		smooth_turn=move_toward(smooth_turn,.0,dt)
		level=.123+.52*paper.alignment+.059*sin(t*11.)
		channel_b=paper.reversals[paper.current]
		room.ta.set_search(float(paper.offsets[paper.current])/12.)
	elif state=="cinema" or state=="welcome" or deck.voice!="":
		speed=1.
		playback=fposmod(playback+dt/120.,1.)
		level=.461+.183*sin(t*13.)+.168*cos(t*17.4)
		room.ta.set_search(NAN)
	else:room.ta.set_search(NAN)
	room.ta.transport(playback,speed,"B" if channel_b else "A",level,t)
	room.board.pose(t,tag_cleared,.833)
	if state=="cinema" and shot_type=="finish":room.dawn=move_toward(room.dawn,1.,dt*.075)
	var vol:float=linear_to_db(maxf(.0001,deck.volume)) if deck.enabled else -80.
	wind.volume_db=vol+(-26.1 if deck.voice.is_empty() else -33.)
	room.update(dt)

func _modal(kind:String)->void:
	_release_inputs()
	popup=kind
	side=0
	if deck.voice!="" and (popup!="" or freeze)!=deck.hold:deck.voice_pause()
	hud.queue_redraw()

func request_reset()->void:
	if paper.started:_modal("reset")
	else:title_action()

func _restart()->void:
	_modal("")
	deck.stop_voice()
	deck.select(2,not deck.paused)
	paper.restart()
	for i in 6:
		tag_cleared[i]=.0
		room.postcard(null,i)
	room.postcard(null)
	checkpoint()
	roll("start")

func stop()->void:
	if not active:return
	_release_inputs()
	active=false
	returning=true
	if paper.started or dirty:checkpoint()
	deck.stop_voice()
	for p:AudioStreamPlayer in pool+[wind]:
		p.stop()
		p.stream=null
	if not qa:Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	
func close()->void:
	if returning:return
	stop()
	deck.order=record.order
	deck.select(record.song,not record.paused)
	deck.set_bank(record.bank)
	deck.cue=clampi(record.cue,0,deck.clips.size()-1)
	deck.jump(float(record.time)/deck.duration)
	await get_tree().create_timer(.134,true,false,true).timeout
	if not host.busy:returned.emit()

func back()->void:
	if popup!="":_modal("");return
	if state in ["ending","welcome"]:close();return
	if state=="library":
		if paper.complete:change("ending","final")
		else:change("welcome","first")
		return
	if state=="letter":change("board","sign");return
	_modal("leave")

func _choose_letter(i:int)->void:
	if paper.checked[paper.current]:return
	target_owner=posmod(i,6)
	sfx("tap_1",-16.,1.04)
	hud.queue_redraw()

func _step(horizontal:int,vertical:int=0)->void:
	if popup!="":
		side=1-side
		return
	if state=="matrix":
		if horizontal:turn(horizontal)
		return
	if state=="letter":
		_choose_letter(target_owner+horizontal+2*vertical)
	elif state=="board":
		editor=posmod(editor+horizontal+3*vertical,6)
		sfx("tap_1",-15.,.928+.04*editor)
	elif state=="choice":
		mark_choice(answer+horizontal+vertical)
	elif state=="library":
		var d:=signi(horizontal+vertical)
		for n in range(1,9):
			var k:=posmod(gallery_page+n*d,8)
			if (k<6 and paper.found[k]) or (k>=6 and paper.unlocked&(1<<(k-6))):
				show_window(k)
				break

func _confirm()->void:
	if popup!="":
		_action("yes" if side==1 else "no")
		return
	match state:
		"welcome":title_action()
		"cinema":end_film()
		"matrix":capture()
		"letter":sign_letter(target_owner)
		"board":load_signal(editor)
		"transfer":finish_transfer()
		"choice":respond()
		"ending":show_window(6+answer)
		"library":save_window(gallery_page)

func _action(id:String)->void:
	if id=="" or returning:return
	if popup!="":
		if id=="no":_modal("")
		if id=="yes":
			if popup=="leave":close()
			elif popup=="reset":_restart()
		return
	var n:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"go":_confirm()
		"home":back()
		"exit":_modal("leave")
		"resetall":request_reset()
		"left":_step(-1)
		"right":_step(1)
		"pause":
			if state=="cinema":
				freeze=not freeze
				if deck.voice!="" and deck.hold!=freeze:deck.voice_pause()
		"turn":
			if state=="matrix":
				if paper.current==0:tell("这一段只需要左右移带。");return
				paper.reverse()
				sfx("bolt",-15.,1.28)
				refresh_signal()
		"speed":
			if state=="matrix":
				if paper.current<3:tell("这三段的带速都是 19 cm/s。");return
				paper.speed()
				sfx("clicker",-13.,.82)
				refresh_signal()
		"undo":
			if state=="matrix":
				paper.reset_signal()
				turn(0)
				wind_target=(Notes.TIMECODE[paper.current]+paper.offsets[paper.current]*.111)/120.
				refresh_signal()
				sfx("creak",-19.,1.243)
				tell("这一段的磁带已复位。",1.35)
		"hint":assistance()
		"board":
			if state in ["matrix","letter"]:change("board","sign")
			elif state=="board":load_signal(paper.current)
		"listen":
			if state=="letter":deck.audition(Trace.CUES[paper.current])
		"owner":_choose_letter(n)
		"mail":
			if state=="board":
				editor=n
				load_signal(editor)
		"verify":
			if state=="board":check_board()
		"choose":mark_choice(n)
		"answer":
			if state=="ending":
				change("choice","hands")
				mark_choice(1-paper.choice)
		"replay":
			if state=="ending":roll("address")
		"card":
			if state=="library":save_window(gallery_page)
			elif state=="letter":save_window(paper.current)
			elif state=="ending":save_window(6+answer)
		"album":show_window(n)
		"music":deck.play_pause()
		"mute":
			deck.enabled=not deck.enabled
			if deck.enabled and deck.volume<.01:deck.volume=.62
		"quality":
			room.set_quality(not room.high)
			tell("高画质" if room.high else "性能优先")
		"motion":
			room.reduced=not room.reduced
			tell("镜头微动关闭" if room.reduced else "镜头微动开启")
		"full":host._display_toggle()
	hud.queue_redraw()

func _key(code:int,down:bool)->void:
	if not down:
		if code==pressed_key:_release_inputs()
		return
	if code==KEY_ESCAPE:back();return
	if code==KEY_F11:host._display_toggle();return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:_confirm();return
	if code in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		var d:=-1 if code in [KEY_LEFT,KEY_A] else 1
		_step(d)
		if state=="matrix" and popup=="":
			holding="left" if d<0 else "right"
			repeat_wait=.386
			pressed_key=code
		return
	if code in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		_step(0,-1 if code in [KEY_UP,KEY_W] else 1)
		return
	if popup!="":return
	if code>=KEY_1 and code<=KEY_6:
		var n:=code-KEY_1
		if state=="letter":_choose_letter(n)
		elif state=="board":_action("mail/"+str(n))
		elif state=="choice" and n<2:mark_choice(n)
		return
	match code:
		KEY_F1,KEY_H:_action("hint")
		KEY_F:_action("verify")
		KEY_SPACE:
			if state=="cinema":_action("pause")
			elif state=="board":_action("verify")
			elif state=="letter":_action("listen")
			elif state=="library":_action("card")
		KEY_Q:
			if state=="ending":_action("answer")
			elif state=="library":_step(-1)
			else:_action("turn")
		KEY_R:
			if state in ["ending","welcome"]:request_reset()
			else:_action("speed")
		KEY_V:
			if state=="ending":_action("replay")
			else:_action("listen")
		KEY_Z:_action("undo")
		KEY_TAB:_action("board")
		KEY_P:_action("card")
		KEY_M:_action("music")
		KEY_G:_action("quality")
		KEY_C:_action("motion")
		KEY_MINUS,KEY_KP_SUBTRACT,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:
			deck.mark_volume(deck.volume+(-.066 if code in [KEY_MINUS,KEY_KP_SUBTRACT] else .066))
			tell("音量   %d%%"%roundi(deck.volume*100.))

func _pad(btn:int,down:bool)->void:
	var keys:={JOY_BUTTON_A:KEY_E,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_Q,
		JOY_BUTTON_Y:KEY_H,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
		JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_START:KEY_TAB,
		JOY_BUTTON_BACK:KEY_Z,JOY_BUTTON_LEFT_SHOULDER:KEY_V,JOY_BUTTON_RIGHT_SHOULDER:KEY_R,
		JOY_BUTTON_RIGHT_STICK:KEY_P,JOY_BUTTON_LEFT_STICK:KEY_C}
	if state=="cinema":keys[JOY_BUTTON_X]=KEY_SPACE
	elif state=="board":keys[JOY_BUTTON_X]=KEY_F
	if keys.has(btn):_key(keys[btn],down)

func _input(e:InputEvent)->void:
	if not active or returning:return
	if e is InputEventKey:
		if e.echo:return
		if e.pressed:keymode="key"
		_key(e.keycode,e.pressed)
	elif e is InputEventJoypadButton:
		if not host._focused and not qa:return
		if e.pressed:keymode="pad"
		_pad(e.button_index,e.pressed)
	elif e is InputEventMouseMotion:
		keymode="mouse"
		hud.cursor=e.position
		if drag and state=="matrix":
			var scale:float=clampf(hud.dial_width/104.,7.,14.)
			var d:=roundi((e.position.x-drag_origin.x)/scale)+drag_tick
			turn(d-int(paper.offsets[paper.current]))
	elif e is InputEventMouseButton:
		keymode="mouse"
		hud.cursor=e.position
		var id:String=hud.at_point(e.position)
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:back();return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			if popup=="":_step(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.pressed:
			select_id=id
			if id=="wave":
				drag=true
				drag_origin=e.position
				drag_tick=paper.offsets[paper.current]
			elif id in ["left","right"] and state=="matrix":
				holding=id
				repeat_wait=.386
				_action(id)
				select_id=""
		else:
			var tap:=select_id
			_release_inputs()
			if tap!="" and tap==id:_action(tap)
