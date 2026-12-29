extends Node
## Application state machine. No autoloads: the QA pilot drives this very scene.
const Profile=preload("res://app/profile.gd")
const Monitor=preload("res://app/monitor.gd")
const Logbook=preload("res://app/logbook.gd")
const Journey=preload("res://story/journey.gd")
const Store=preload("res://world/store.gd")
const Mixer=preload("res://app/mixer.gd")
const Controls=preload("res://core/controls.gd")
const Gear=preload("res://core/loadout.gd")
const Expedition=preload("res://core/expedition.gd")
const Trip=preload("res://travel/voyage.gd")
const Cluster=preload("res://ui/travel.gd")
const ROUTES={
	"sea":[preload("res://travel/sea/main.gd"),preload("res://travel/sea/panel.gd")],
	"ocean":[preload("res://travel/trench/main.gd"),preload("res://travel/trench/panel.gd")],
	"driving":[preload("res://travel/iceway/main.gd"),preload("res://travel/iceway/panel.gd")]
}
const Plan=preload("res://world/plan.gd")
const Latitude=preload("res://ui/latitude.gd")
const Front=preload("res://ui/front.gd")
const Intent=preload("res://ui/intent.gd")
const Modal=preload("res://ui/base_screen.gd")
const Pages=preload("res://ui/pages.gd")
const Prefs=preload("res://ui/preferences.gd")
const Tablet=preload("res://ui/tablet.gd")
const Puzzle=preload("res://ui/apparatus.gd")
const Inspect=preload("res://world/calibration.gd")
var gears:Inspect
const Visor=preload("res://ui/visor.gd")
const Overlay=preload("res://ui/overlay.gd")
const Photo=preload("res://ui/photo.gd")
const Reel=preload("res://cinema/reel.gd")
const Repertory=preload("res://story/repertory.gd")
var gallery:=preload("res://ui/playbill.gd").new()
var booth:=preload("res://cinema/screening.gd").new()
var profile:=Profile.new()
var display:=Monitor.new()
var logbook:=Logbook.new()
var models:=Store.new()
var mix:=Mixer.new()
var control:=Controls.new()
var nav:=Intent.new()
var intro:Latitude
var level:Expedition
var voyage:Trip
var instruments:Cluster
var vehicle_input:=Callable()
var kit:Gear
var location:Dictionary={}
var world_state:="boot"
var screen:Modal
var session:="boot"
var chain:=[]
var front:=Front.new()
var tabs:=Tablet.new()
var panel:=Pages.new()
var settings:=Prefs.new()
var board:=Puzzle.new()
var camera:=Photo.new()
var visor:Visor
var overlay:=Overlay.new()
var film:Reel
var hud:=CanvasLayer.new()
var windows:=CanvasLayer.new()
var topmost:=CanvasLayer.new()
var game_time:=0.
var rest:=0.
var focused:=true
var can_draw:=true
var curtain:=""
var page_turn:=Callable()
var fade:=0.
var hold_frames:=0
var safe_control:=0.
var died:=0.
var ready_to_play:=false
var latest_death:=""
var latest_choice:=""
var failed_writes:=0
var stand_by:=false
var shutting_down:=false
var on_call:=false
var last_mode:=""
var camera_from_menu:=false
var unlock_time:=0.
var current_action:=0
var test_root:=""
var automatic:=false
var isolated:=false
var probe:=false
var proof_step:=0
var proof_time:=0.
var pause_afterward:=false
var flow_log:=false
var driving_input:=Callable()
var skip_intro:=false
var click_time:=0.
var last_write:=0.
var retry_point:Dictionary={}
var next_flush:=0.
var transition_time:=.34
var limit_fps:=.1
var active_death_count:=0
var active_beat:=""
var ending:=false
signal reached(id:String)
signal received(event:Array)
signal shifted(view:String)

func _ready() -> void:
	var options:=OS.get_cmdline_user_args()
	if "sl_qa" in options:
		isolated=true
		if test_root.is_empty():
			var root:=OS.get_executable_path().get_base_dir()
			if OS.has_feature("editor"):root=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
			test_root=root.path_join("Studio/QA/Portable")
	if "sl_trace" in options:flow_log=true
	probe=isolated and "sl_check" in options
	display.setup(get_window(),isolated)
	can_draw=not display.headless
	isolated=display.unattended
	profile.connect_archive(test_root)
	logbook.setup(profile)
	get_tree().auto_accept_quit=false
	if not isolated:
		get_window().focus_entered.connect(_focus.bind(true))
		get_window().focus_exited.connect(_focus.bind(false))
	add_child(mix)
	mix.setup(profile.options)
	mix.began.connect(logbook.heard)
	add_child(hud);hud.layer=3
	add_child(windows);windows.layer=6
	add_child(topmost);topmost.layer=9
	windows.add_child(front);front.hide()
	for part in [panel,settings,tabs,board,gallery]:
		windows.add_child(part)
		part.setup(profile,control)
		part.requested.connect(_action)
		part.sound.connect(mix.interface_sound)
		part.hide()
	windows.add_child(camera)
	camera.visible=false
	camera.leave.connect(_photo_exit)
	topmost.add_child(overlay)
	overlay.setup(mix,control,profile.options)
	_configure("initial")
	front.set_archive(profile)
	overlay.loading="沉默纬线"
	overlay.iris=1.
	curtain="dark"
	hold_frames=2
	page_turn=_home
	ready_to_play=true
	if flow_log:print("SL boot ",Engine.get_version_info().string," driver ",DisplayServer.get_name()," unattended ",isolated)
	if profile.restored_backup:overlay.mark("读到了上一份校验通过的存档。",true,6.)

func _focus(yes:bool) -> void:
	if isolated:return
	focused=yes
	display.focus(yes)
	control.clear()
	nav.reset()
	if yes:return
	if camera.visible:camera.clear_motion()
	if profile.options.pause_focus and ready_to_play and curtain=="" and not screen and not camera.visible and world_state in ["field","film","driving","sea","ocean"] and died<=0.:
		_pause()

func _configure(key:String) -> void:
	var o:=profile.options
	control.configure(o)
	mix.configure(o)
	display.render_setup(o,key)
	front.use_options(o)
	for paper in [overlay,panel,tabs,settings,board,camera,gallery]:paper.use_options(o)
	if intro:intro.configure(o)
	if level:level.apply_options(o)
	if voyage:voyage.apply_options(o)
	if instruments:instruments.use_options(o)
	if visor:visor.use_options(o)
	if film:film.use_options(o)

func _show() -> void:
	var a:=screen.page if screen else ("photo" if camera.visible else world_state)
	front.visible=world_state=="title" and not screen
	if visor:visor.visible=not screen and world_state=="field" and not camera.visible
	if instruments:instruments.visible=not screen and world_state in ROUTES and not camera.visible
	if screen:screen.pad=nav.pad
	var h:=screen!=null or camera.visible
	mix.pause_lines(h)
	display.pointer(screen!=null or world_state=="title" or world_state=="roll")
	if session!=a:
		last_mode=session
		session=a
		if flow_log:print("SL view ",session,"   t=",snappedf(game_time,.01))
		shifted.emit(session)

func _home() -> void:
	_clear()
	retry_point={}
	world_state="title"
	kit=null
	location={}
	logbook.tool=null
	profile.refresh_slots()
	if can_draw:
		intro=Latitude.new()
		add_child(intro)
		intro.setup(models,profile.options)
		intro.advance(.001,Vector2.ZERO)
	front.set_archive(profile)
	front.appears=1.
	nav.pointer=Vector2(-999,-999)
	mix.score("score_across")
	_show()

func _clear() -> void:
	_close_all()
	if camera.visible:camera.exit()
	if film:
		film.close()
		film.free()
		film=null
	if visor:
		visor.free()
		visor=null
	if instruments:
		instruments.free()
		instruments=null
	if voyage:
		voyage.free()
		voyage=null
	if intro:
		intro.free()
		intro=null
	if level:
		level.free()
		level=null
	mix.clear_world()
	overlay.reset_movie()
	models.reset()
	world_state="boot"
	front.visible=false
	died=0.
	latest_death=""
	latest_choice=""
	ending=false
	active_beat=""
	stand_by=false
	control.clear();nav.reset()

func _change(go:Callable,title:String="",number:String="",time:=.325) -> void:
	if curtain!="" or shutting_down:return
	overlay.loading=title
	overlay.load_no=number
	curtain="close"
	page_turn=go
	transition_time=time
	fade=overlay.iris
	nav.reset()
	control.clear()

func _fade(dt:float) -> void:
	if curtain=="":return
	match curtain:
		"close":
			fade=minf(1.,fade+dt/maxf(.01,transition_time))
			if fade>=1.:
				hold_frames=1
				curtain="dark"
		"dark":
			fade=1.
			hold_frames-=1
			if hold_frames<0:
				var what:=page_turn
				page_turn=Callable()
				what.call()
				curtain="warm"
				hold_frames=3
				fade=1.
		"warm":
			hold_frames-=1
			fade=1.
			if hold_frames<=0:
				curtain="open"
				overlay.loading=""
		"open":
			fade=maxf(0.,fade-dt/.435)
			if fade<=0.:
				curtain=""
				control.clear()
				nav.reset()
				if not focused and not screen and not camera.visible and world_state not in ["title","roll"] and profile.options.pause_focus:_pause()
	overlay.iris=fade

func _open(request:String,detail:Dictionary={},stack:=true) -> void:
	if screen:
		if stack:
			var data:=screen.supplied.duplicate(false)
			data.remember=screen.cursor
			if screen==tabs:data.tab=tabs.branch
			chain.append([screen.page,data])
		screen.exit()
	if request in ["tablet","archive","bench","record","decision"]:screen=tabs
	elif request=="theatre":screen=gallery
	elif request=="options":screen=settings
	elif request=="puzzle":screen=board
	else:screen=panel
	if not nav.pad:nav.pad=control.use_pad
	control.clear();nav.reset()
	screen.open(request,detail)
	if screen==board and board.board.kind=="index" and level and can_draw:
		gears=Inspect.new()
		if gears.attach(level,board.board):board.preview_rig=true
		else:
			gears.free()
			gears=null
	screen.pad=nav.pad
	if screen==tabs and detail.has("remember"):
		screen.cursor=clampi(detail.remember,0,maxi(0,screen.rows.size()-1))
		screen.align_focus()
	_show()

func _dismiss() -> void:
	if not screen:return
	var old:=screen.page
	if gears:
		gears.close()
		gears=null
	if screen==tabs:mix.replay("")
	screen.exit()
	screen=null
	if old in ["bench","record","decision"] and level:level.close_dialog()
	if old=="decision" and voyage and voyage.pending_choice!="":voyage.decide("")
	if old=="options":_configure("back")
	control.clear();nav.reset()
	if not chain.is_empty():
		var note:Array=chain.pop_back()
		_open(note[0],note[1],false)
		return
	if world_state=="title":front.set_archive(profile,true)
	if old=="credits" and world_state!="title":
		_change(_home)
		return
	_show()

func _close_all() -> void:
	if gears:
		gears.close()
		gears=null
	if screen:screen.exit()
	chain.clear()
	screen=null
	nav.reset()
	control.clear()
	mix.replay("")

func _pause() -> void:
	if not kit or screen or world_state=="title" or died>0. or camera.visible:return
	if not booth.active.is_empty():
		_open("pause",booth.pause_state(self))
		return
	var as_movie:=world_state=="film"
	mix.interface_sound("back")
	_open("pause",{"active":true,"save":_can_write(),"can_retry":not retry_point.is_empty(),"film":as_movie,"photo":can_draw and world_state=="field",
		"device":not as_movie,"zone":location.title,"difficulty":kit.difficulty,"seconds":kit.seconds,"objective":_task()})

func _tablet(branch:="map",archive:=false) -> void:
	var detail:=logbook.terminal_data(not archive)
	if level:detail.mission=level
	if voyage and not archive:
		detail.trip=voyage
		if branch=="map":branch="voyage"
	detail.tab=branch
	_open("archive" if archive else "tablet",detail)

func _photo_enter() -> void:
	if not can_draw or world_state!="field" or not level:return
	camera_from_menu=screen!=null
	_close_all()
	camera.enter(level,profile)
	camera.pad=nav.pad or control.use_pad
	overlay.notice_for=0.
	overlay.saved_for=0.
	_show()

func _photo_exit() -> void:
	if not camera.visible:return
	camera.exit()
	control.clear()
	nav.reset()
	if camera_from_menu:_pause()
	else:_show()

func _task() -> String:
	if voyage and voyage.objective!="":return voyage.objective+"\n"+voyage.detail
	if level and not level.current.is_empty():
		return level.current.label+"\n"+level.current.detail
	return location.get("description","")

func _can_write() -> bool:
	if voyage:return world_state in ROUTES and voyage.can_save() and not film
	if world_state!="field" or not level or not kit or kit.hp<=0.:return false
	return level.stage=="field" and not level.finished and level.player.busy not in ["use","throw","heal","reload","melee"] and level.safe_checkpoint() and not film

func _save(id:String,tell:=true) -> bool:
	if not _can_write():
		if tell:overlay.mark("完成当前作业并停稳后再保存。" if voyage else "离开危险区域、脱离交火并完成手头动作后才能保存。",true)
		return false
	var data:=voyage.pack() if voyage else level.pack()
	return _publish_checkpoint(id,data,tell)

func _publish_checkpoint(id:String,data:Dictionary,tell:=true) -> bool:
	if id=="auto":retry_point=data.duplicate(true)
	if not logbook.store(id,data,_task()):
		failed_writes+=1
		if id=="auto" and profile.pending_auto:
			next_flush=game_time+15.
			overlay.mark("写入失败，检查点暂存于内存。退出前请检查磁盘空间和写入权限。",true,6.)
		else:overlay.mark(profile.error,true,4.5)
		return false
	if tell:
		if profile.pending_record:overlay.mark("进度已保存，档案索引稍后重试。",true,4.)
		else:overlay.saved("已到达检查点" if id=="auto" else "进度已保存")
	last_write=game_time
	return true

func _restore(slot:String,story:=false) -> void:
	# Retry never consults an unrelated run's disk slot after a manual load.
	var state:Dictionary=retry_point.duplicate(true) if slot=="checkpoint" and not retry_point.is_empty() else profile.take("auto" if slot=="checkpoint" else slot)
	if state.is_empty() or Journey.index_of(state.get("map",""))<0:
		mix.interface_sound("deny")
		if screen and screen.page=="confirm":_dismiss()
		overlay.mark(profile.error if profile.error!="" else "这个存档无法读取。",true)
		return
	if story:state["difficulty_change"]=0
	if slot=="checkpoint" and died>0.:
		active_death_count+=1
		state["loss"]=active_death_count
	_go(state.map,state)

func _begin(difficulty:int) -> void:
	profile.begin()
	var fresh:=Gear.new()
	fresh.difficulty=difficulty
	active_death_count=0
	_go("dock",{"entry":true,"kit":fresh.pack(),"new":true})

func _go(id:String,saved:={}) -> void:
	var info:=Journey.entry(id)
	if info.is_empty():
		overlay.mark("目标地点不存在。",true)
		return
	_change(_build.bind(info,saved),info.title,"%02d . %02d     /     %s"%[info.chapter,info.number,info.chapter_name])

func _build(entry:Dictionary,state:Dictionary) -> void:
	var plan:Plan
	if entry.mode=="field":
		plan=Journey.get_map(entry.id)
		if plan==null or plan.errors.size()>0:
			push_error("Cannot start map "+entry.id)
			_home()
			overlay.mark("无法进入区域，已保留最近一次检查点。",true)
			return
	_clear()
	location=entry
	retry_point=state.duplicate(true)
	retry_point.map=entry.id
	kit=Gear.new()
	if state.has("kit"):kit.unpack(state.kit)
	active_death_count=maxi(int(kit.totals.deaths),int(state.get("loss",0)))
	var fresh:bool=state.get("entry",false)
	if fresh and kit.hp<=0.:
		kit.hp=25.
		retry_point.kit=kit.pack()
	logbook.enter(entry.id,kit)
	world_state=entry.mode
	mix.score(entry.music)
	if entry.mode=="field":
		level=Expedition.new()
		add_child(level)
		level.setup(plan,kit,models,can_draw,profile.options,{} if fresh else state)
		if state.has("difficulty_change"):level.adjust_difficulty(state.difficulty_change)
		kit.totals.deaths=active_death_count
		if can_draw:
			visor=Visor.new()
			hud.add_child(visor)
			visor.attach(level,profile,control)
			level.render(0.,1.)
	elif entry.mode in ROUTES:
		voyage=ROUTES[entry.mode][0].new()
		add_child(voyage)
		voyage.setup(entry,kit,models,can_draw,profile.options,{} if fresh else state)
		mix.stage_motor(entry.mode,fresh)
		if state.has("difficulty_change"):kit.difficulty=state.difficulty_change
		kit.totals.deaths=active_death_count
		if can_draw:
			instruments=ROUTES[entry.mode][1].new()
			hud.add_child(instruments)
			instruments.attach(voyage,profile,control)
			voyage.render(0.,1.)
	# A resumed scene unpacks collections in place of their provisional copies.
	logbook.use_loadout(kit,entry)
	if fresh:
		if can_draw and not skip_intro and entry.film in Journey.FILMS:
			# Quitting inside the opening film should resume here, including the film.
			_publish_checkpoint("auto",{"map":entry.id,"entry":true,"kit":kit.pack()},false)
			_movie(entry.film)
	else:overlay.saved("进度已恢复")
	logbook.check()
	_show()
	reached.emit(entry.id)

func _input(e:InputEvent) -> void:
	if not ready_to_play or curtain!="" or not focused or shutting_down:return
	if e is InputEventKey and e.alt_pressed and e.keycode==KEY_ENTER:
		if e.pressed and not e.echo and screen!=settings:
			profile.options.display=1-int(profile.options.display)
			_configure("display")
			profile.settings()
		return
	if camera.visible:
		camera.receive(e)
		return
	if screen:
		if screen==settings and settings.listen(e):return
		if screen==board and board.listen(e):return
		var token:=nav.decode(e)
		if token!="":_dispatch(token)
	elif world_state=="title":
		var key:=nav.decode(e)
		if key!="":_dispatch(key)
	else:
		if world_state=="film" and e.is_pressed():overlay.tips=3.2
		control.receive(e)

func _dispatch(id:String) -> void:
	if curtain!="" or shutting_down:return
	control.use_pad=nav.pad
	if nav.pad and nav.device>=0:control.pad_id=nav.device
	if screen:
		screen.accept(id,nav.pointer,nav.pad)
		return
	if world_state!="title":return
	front.pad=nav.pad
	var index:=front.choice
	match id:
		"move","click":
			var q:=front.hit(nav.pointer)
			front.hover=q
			if q<0:return
			front.focus_at(q)
		"up","scroll_up":front.step(-1)
		"down","scroll_down":front.step(1)
		"home":front.focus_at(0)
		"end":front.focus_at(front.labels.size()-1)
		"back":
			front.focus_at(front.labels.size()-1)
			if index==front.choice:id="accept"
	if front.choice!=index:mix.interface_sound("focus")
	if id not in ["click","accept"]:return
	mix.interface_sound("accept")
	match front.current:
		"new":_open("new")
		"resume":_restore(profile.automatic_id)
		"options","load","credits","theatre":_open(front.current)
		"chapters":_open("chapters",{"entries":Journey.entries()})
		"archive":_tablet("log",true)
		"quit":_open("confirm",{"action":"quit","title":"退出游戏？","question":"检查点仅在内存中，退出后会丢失。" if profile.pending_auto else "已保存的行动记录会保留。","positive":"退出"})

func _action(id:String,value:Variant=null) -> void:
	if curtain!="" or shutting_down:return
	if flow_log and id!="setting":print("SL action ",id," at ",session)
	match id:
		"back":_dismiss()
		"begin":_begin(value)
		"project":booth.begin(self,value)
		"gallery":
			if booth.active!="":booth.back(self)
		"forward":
			if booth.active!="":booth.next(self)
		"quit":_change(_shutdown)
		"home":_change(_home)
		"entry":_restore("entry_"+str(value))
		"load_slot":_restore(value)
		"save_slot":
			if _save(value):
				_close_all()
				_show()
			else:screen.note(profile.error if not profile.error.is_empty() else "当前无法保存。")
		"retry","ease":_restore("checkpoint",id=="ease")
		"load","save":_open(id,{"active":world_state!="title"})
		"difficulty":
			if value==null:_open("difficulty",{"difficulty":kit.difficulty})
			else:
				if level:level.adjust_difficulty(int(value))
				else:kit.difficulty=int(value)
				if not retry_point.is_empty():retry_point.difficulty_change=kit.difficulty
				logbook.check()
				if level:level.autosave=true
				if voyage:voyage.requested_save=true
				if chain.size()>0:chain[-1][1].difficulty=kit.difficulty
				_dismiss()
				overlay.mark("难度已切换为「"+Profile.DIFFICULTIES[kit.difficulty]+"」")
		"device":_tablet()
		"track":
			if level:
				level.marked_for=10.
				if visor:visor.mark_time=10.
			if voyage:voyage.show_route(11.)
			_close_all()
			_show()
		"read":_open("record",{"entry":value})
		"replay":mix.replay(str(value))
		"equip":
			if level and level.player.busy in ["","equip","reload"]:
				if level.player.choose(int(value)):
					_close_all()
					_show()
				else:screen.note("已在使用这件工具。")
			else:screen.note("请先完成手头的动作。")
		"crafted":
			logbook.check()
			if level:level.autosave=true
		"options":_open("options")
		"setting":_configure(str(value))
		"photo":_photo_enter()
		"solved","abort":
			if level:level.solve(id=="solved",value if value is Dictionary else {})
			_dismiss()
		"decide":
			if level and level.stage=="decision":
				level.choose(latest_choice,str(value))
				logbook.check()
				_dismiss()
			elif voyage and not voyage.pending_choice.is_empty():
				voyage.decide(str(value))
				voyage.requested_save=true
				logbook.check()
				_dismiss()
		"skip":
			_close_all()
			_end_movie(true)
		_:push_warning("Unmapped menu intent "+id)

func _command(dt:float,zoom:=.0) -> Controls.Command:
	if driving_input.is_valid() and world_state=="field":return driving_input.call(level,dt)
	return control.sample(dt,zoom)

func _on_foot(dt:float) -> void:
	if level==null:return
	var c:=_command(dt,level.player.aim)
	if kit.hp>0. and not level.finished:
		if c.tap(Controls.PAUSE):
			_pause()
			return
		if c.tap(Controls.JOURNAL):
			_tablet()
			return
		if c.tap(Controls.PHOTO) and can_draw:
			_photo_enter()
			return
		if c.tap(Controls.QUICK_LOAD):
			if profile.pocket.has("quick"):_open("confirm",{"action":"load_slot","title":"读取快速存档？","question":"尚未保存的进度将丢失。","value":"quick","positive":"读取"})
			else:overlay.mark("尚未建立快速存档。",true)
			return
		if c.tap(Controls.QUICK_SAVE):_save("quick")
		if control.use_pad and control.assist:level.assist_input(c,dt)
	elif kit.hp<=0.:c=Controls.Command.new()
	var events:=level.tick(dt,c)
	if not events.is_empty():
		if visor:visor.observe(events)
		mix.observe(events)
		for item in events:_event(item)
	if level.finished and not screen and curtain=="" and stand_by:
		rest+=dt
		if (mix.now=="" and mix.pending.is_empty() and rest>.46) or rest>=12.0:_next()
	elif died>0.:
		died+=dt
		if died>=1.46:
			var caption:="利用声呐找到传感器，再从侧面瞄准。也可以蹲伏绕过警戒范围。"
			if latest_death in ["wave","smash","shock"]:caption="留意地面扩散的冲击波，在波抵达时起跳。"
			elif latest_death in ["cold","heat","hazard"]:caption="在工位装配陶瓷夹层，可以抵御电弧与冻伤。"
			elif latest_death in ["round","dart","arc"]:caption="借助舱壁和立柱遮挡，等检修机收起武器再靠近。"
			_open("dead",{"active":true,"difficulty":kit.difficulty,"cause":caption,"zone":location.title,"seconds":kit.seconds})

func _vehicle(dt:float) -> void:
	if not voyage:return
	if voyage.finished:
		if stand_by:
			rest+=dt
			if (mix.now=="" and mix.pending.is_empty() and rest>.58) or rest>=12.:_next()
		return
	var c:Controls.Command=vehicle_input.call(voyage,dt) if vehicle_input.is_valid() else control.sample(dt,.0,true)
	if c.tap(Controls.PAUSE):
		_pause()
		return
	if c.tap(Controls.JOURNAL):
		_tablet()
		return
	if c.tap(Controls.QUICK_LOAD):
		if profile.pocket.has("quick"):_open("confirm",{"action":"load_slot","title":"读取快速存档？","question":"尚未保存的进度将丢失。","value":"quick","positive":"读取"})
		else:overlay.mark("尚未建立快速存档。",true)
		return
	if c.tap(Controls.QUICK_SAVE):_save("quick")
	var events:=voyage.tick(dt,c)
	if not events.is_empty():
		mix.observe(events)
		for item in events:_event(item)

func _beat(key:String) -> void:
	var spoken:String={
		"k26_traveller_depart":"song_road_1","k26_first_range":"song_road_2",
		"k26_traveller_squall":"song_road_3","k26_valley_entry":"song_road_4",
		"k26_drum_recovered":"song_road_5","k26_sea_spray":"song_road_6","k26_shore_lift":"song_road_7",
		"h42_contact":"leah_dive_1,leah_dive_2","h42_oxygen":"leah_dive_3,leah_dive_4",
		"h42_window":"leah_dive_5","h42_dark":"leah_dive_6","h42_lit":"leah_dive_6"
	}.get(key,"")
	if not spoken.is_empty():mix.speak(spoken)
	if key in ["h42_clock","h42_three","h42_outer","h42_first_voice"]:
		mix.knock(3,-9.)
		mix._trail(.44,"tap_4",-10.2,.92)
		mix._trail(.88,"tap_3",-8.8,1.)

func _event(e:Array) -> void:
	if received.has_connections():received.emit(e)
	match e[0]:
		"archive_audio":mix.transfer_cue(e[1],e[2])
		"evidence":logbook.collect(e[1])
		"pin_tap":mix.play(e[2],-5.5,1.)
		"line":mix.speak(str(e[1]))
		"cinematic":_movie(str(e[1]))
		"radio":
			if mix.now!="" or logbook.previous!="":mix.repeat_latest(logbook.previous)
			else:overlay.mark("尚未收到通讯。")
		"beat":_beat(e[1])
		"choice":
			latest_choice=str(e[1])
			var q:=Journey.decision_data(latest_choice,location.title)
			if not q.is_empty():_open("decision",q)
			elif voyage:voyage.decide("")
		"done":
			if e[1]=="berth" and location.id=="dock":logbook.award("power")
			if level and e[2] in ["log","record"]:
				var info:Dictionary=level.devices[e[1]].spec
				if e[2]=="log":logbook.collect(info)
				level.autosave=true
		"record":
			logbook.collect(e[1])
			_open("record",{"entry":e[1]})
		"bench":_open("bench",{"mission":level})
		"puzzle":_open("puzzle",e[1])
		"decision":
			latest_choice=e[1].choice
			var q:=Journey.decision_data(latest_choice,location.title)
			if not q.is_empty():_open("decision",q)
			elif level:
				level.close_dialog()
				push_error("Decision "+latest_choice+" missing")
		"success","down","pulse":logbook.check()
		"save":
			if not _save("auto") and not _can_write():
				if level:level.autosave=true
				if voyage:voyage.requested_save=true
		"dead":latest_death=str(e[1])
		"fatal":
			died=.001
			control.clear()
			mix.quiet()
		"complete":
			stand_by=true
			rest=0.
			control.clear()

func _next() -> void:
	stand_by=false
	var duration:float=level.sector_seconds if level else voyage.elapsed if voyage else kit.seconds-logbook.entry_secs
	logbook.complete(location.id,duration)
	var next:=Journey.after(location.id)
	if next=="":
		_change(_credits)
	else:
		# Keep a living suit at the next safe boundary. All items carry over.
		if kit.hp<=0.:kit.hp=25.
		if location.chapter!=Journey.entry(next).chapter:
			kit.hp=maxf(kit.hp,65.)
			kit.kits=maxi(kit.kits,1)
			if kit.rounds[0]+kit.mags[0]<24:kit.give(0,24)
		_go(next,{"entry":true,"kit":kit.pack()})

func _movie(id:String) -> void:
	if film or not can_draw or (not level and not voyage) or not id in Journey.FILMS:return
	active_beat=world_state
	world_state="film"
	film=Reel.new()
	add_child(film)
	film.setup(id,level,mix,overlay,profile.options,voyage)
	if booth.active=="" and logbook.tool and id!="home":Repertory.remember(logbook,id,level,film.duration)
	control.clear()
	_show()

func _play(dt:float) -> void:
	if not film:return
	var c:=control.sample(dt)
	if c.tap(Controls.PAUSE):
		_pause()
		return
	var held:bool=c.down(Controls.SKIP) or (control.use_pad and c.down(Controls.JUMP))
	overlay.skipping=clampf(overlay.skipping+(dt/profile.options.hold_time if held else -dt*4.7),0.,1.)
	if held:overlay.tips=3.
	if overlay.skipping>=1.:
		_end_movie(true)
		return
	film.advance(dt)
	if film.finished:_end_movie(false)

func _end_movie(was_skipped:bool) -> void:
	if not film:return
	if booth.active!="":
		mix.quiet()
		booth.next(self)
		return
	var finale:bool=film.clip=="home" and level and level.finished
	if finale and logbook.tool:Repertory.remember(logbook,film.clip,level,film.duration)
	var keep:bool=film.carry_music
	if was_skipped:mix.quiet()
	film.close()
	film.queue_free()
	film=null
	overlay.reset_movie()
	world_state=active_beat
	active_beat=""
	control.clear()
	if level:
		level.render(0.,1.)
		if level.finished:stand_by=true
	if voyage:
		voyage.render(0.,1.)
		if voyage.finished:stand_by=true
	if not keep:mix.score(location.music)
	_show()
	if finale:
		overlay.iris=1.
		_next()

func _credits() -> void:
	_clear()
	world_state="roll"
	mix.score("score_across")
	_open("credits",{"active":true})

func _physics_process(dt:float) -> void:
	if not ready_to_play or shutting_down or curtain!="" or screen or camera.visible:return
	match world_state:
		"field":_on_foot(dt)
		"ocean","sea","driving":_vehicle(dt)

func _process(delta:float) -> void:
	if not ready_to_play or shutting_down:return
	var dt:=minf(delta,.105)
	game_time+=dt
	if profile.has_pending() and game_time>=next_flush:
		next_flush=game_time+15.
		var temporary:=profile.pending_auto
		profile.flush_pending()
		if temporary and not profile.pending_auto:overlay.saved("临时检查点已写入磁盘")
	if curtain!="":_fade(dt)
	if shutting_down:return
	if probe:_self_test(dt)
	if curtain=="":
		if screen or world_state=="title":
			var repeat:=nav.tick(dt)
			if repeat!="":_dispatch(repeat)
		if screen:
			screen.tick(dt)
			if gears and screen==board:gears.paint(board.board,dt)
			if screen==tabs and tabs.playing!="" and mix.archive=="":tabs.playing=""
		elif camera.visible:camera.advance(dt)
		elif world_state=="film":_play(dt)
	if intro:
		var aim:=Vector2.ZERO
		if nav.pointer.x>=0. and not screen:aim=((nav.pointer-front.origin-Vector2(960.,540.))/Vector2(960.,540.)).limit_length()
		intro.advance(dt,aim)
		if front.visible:front.tick(dt)
	if level and can_draw and not screen and not camera.visible and not film:
		var predicted:=control.mouse_delta*.00172*control.sensitivity*lerpf(1.,.65,level.player.aim)
		if control.inverse_y:predicted.y*=-1.
		level.render(dt,Engine.get_physics_interpolation_fraction(),predicted)
		if visor and visor.visible:visor.tick(dt)
	if voyage and can_draw and not screen and not camera.visible and not film:
		voyage.render(dt,Engine.get_physics_interpolation_fraction())
		if instruments and instruments.visible:instruments.tick(dt)
	var playing:bool=world_state in ["field","driving","ocean","sea"] and not screen and not camera.visible and curtain=="" and died<=0.
	var open_air:bool=world_state in ["title","driving","sea"] or (level and level.section.get("open",false))
	var combat:bool=level and level.arena.active>0
	if voyage:mix.motor(dt,voyage.sound_state,voyage.speed,playing)
	if level and can_draw and playing:mix.industrial(dt,level.dressing.mechanics,level.player.eyes())
	mix.tick(dt,"menu" if screen else session,open_air,world_state=="ocean",combat)
	logbook.tick(dt,playing)
	unlock_time=maxf(0.,unlock_time-dt)
	if playing and not logbook.grants.is_empty() and unlock_time<=0. and overlay.notice_for<=0. and ((level and level.sector_seconds>4.) or (voyage and voyage.elapsed>4.)):
		var award:String=logbook.grants.pop_front()
		overlay.mark("获得勋章    /    "+Journey.AWARDS[award][0],false,2.65)
		unlock_time=4.63
	overlay.tick(dt,session)

func _self_test(dt:float) -> void:
	if curtain!="":return
	proof_time+=dt
	if game_time>75.:
		print("PROBE TIMEOUT ",proof_step)
		_shutdown()
	if proof_time<1.32:return
	match proof_step:
		0:
			print("PROBE title ",front.visible," / ",RenderingServer.get_current_rendering_method())
			_begin(1)
		1:
			if film:
				if proof_time<2.51:return
				print("PROBE cut ",film.shot," / ",mix.now)
				_end_movie(true)
		2:
			if not level or not level.player:return
			print("PROBE station ",level.data.title," tokens ",models.stats," save ",profile.pocket.has("auto"))
			_save("quick")
			_restore("quick")
		3:
			if not level:return
			print("PROBE restored ",level.data.id," hp ",kit.hp)
			if can_draw:_photo_enter()
		4:
			if camera.visible:camera.expose()
		5:
			if camera.visible:
				print("PROBE photo ",camera.shot_file)
				_photo_exit()
			print("PROBE done")
			_shutdown()
	proof_time=0.
	proof_step+=1

func _persist() -> void:
	if not ready_to_play:return
	if settings.visible and settings.wait_display>0.:settings.restore_video()
	if logbook:logbook.flush()
	if profile and profile.has_pending():profile.flush_pending()
	if profile and profile.can_write:
		profile.settings()
		profile.save_record()

func _shutdown() -> void:
	if shutting_down:return
	shutting_down=true
	_persist()
	display.pointer(true)
	mix.silence_all()
	# The audio device owns a playback buffer on a separate clock.
	var deadline:=Time.get_ticks_msec()+128
	while Time.get_ticks_msec()<deadline:await get_tree().process_frame
	get_tree().quit()

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and ready_to_play:_shutdown()

func _exit_tree() -> void:
	if ready_to_play and not shutting_down and profile and profile.can_write:
		profile.save_record()
	page_turn=Callable()
	driving_input=Callable()
	vehicle_input=Callable()
