extends Node3D
const Proof=preload("res://proof/station.gd")
var proof:Proof
const Watch=preload("res://seventh/night.gd")
var night:Watch
const Book=preload("res://catalog.gd")
const Item=preload("res://exhibit.gd")
const Studio=preload("res://lighting.gd")
const Interface=preload("res://hud.gd")
const Archive=preload("res://deck.gd")
const RATE=[1.,.5,.25,1.5]
const SNAP:="展厅照片"
var qa:=false
var studio:=Studio.new()
var hud:=Interface.new()
var deck:=Archive.new()
var piece:Item
var index:=0
var info:Dictionary
var camera_slot:=0
var yaw:=0.
var pitch:=0.
var height:=1.
var point:=Vector3.ZERO
var want_yaw:=0.
var want_pitch:=0.
var want_height:=1.
var want_point:=Vector3.ZERO
var auto_turn:=false
var suspended:=false
var rate:=0
var clean:=false
var shooting:=false
var switching:=.0
var keymode:="mouse"
var popup:=""
var notice:=""
var notice_time:=.0
var held:=""
var mode_before_hold:=false
var drag_start:=Vector2.ZERO
var drag_len:=.0
var activity:=0.
var pad:=-1
var thumb_paths:={}
var music_tab:=0
var modal_choice:=0
var a_index:=0
var shot_index:=0
var last_photo:=""
var busy:=false
var _keyboard:={}
var _focused:=true
var _tentative:=""
var _ready_scene:=false
var _save_root:=""

func _ready()->void:
	qa=OS.get_cmdline_user_args().has("sl_qa")
	get_window().min_size=Vector2i(800,450)
	_save_root=ProjectSettings.globalize_path("res://../Shots/local").simplify_path() if not OS.has_feature("template") else OS.get_executable_path().get_base_dir()
	if qa and not OS.has_feature("template"):_save_root=ProjectSettings.globalize_path("res://../Shots/qa").simplify_path()
	add_child(studio)
	studio.start()
	add_child(deck)
	var layer:=CanvasLayer.new()
	layer.layer=6
	add_child(layer)
	layer.add_child(hud)
	hud.gui=self
	hud.start()
	for card:Dictionary in Book.ITEMS:
		var path:="res://thumbs/"+str(card.id)+".jpg"
		if ResourceLoader.exists(path):thumb_paths[card.id]=load(path)
	open(0)
	_ready_scene=true
	if not qa:
		deck.select(0,true)
	get_window().focus_exited.connect(_blur)
	get_window().focus_entered.connect(_focus)
	get_viewport().size_changed.connect(reframe)
	Input.joy_connection_changed.connect(_controller_change)
	get_tree().auto_accept_quit=false

func _controller_change(device:int,live:bool)->void:
	if device==pad and not live:
		pad=-1
		keymode="mouse"
		_finish_drag()

func _blur()->void:
	_keyboard.clear()
	_finish_drag()
	if not qa:
		_focused=false
		Engine.max_fps=24

func _focus()->void:
	_focused=true
	Engine.max_fps=60

func open(next:int)->void:
	var previous:=piece
	index=posmod(next,Book.ITEMS.size())
	info=Book.ITEMS[index]
	if previous:
		if popup!="audio":deck.stop_voice()
		previous.free()
	piece=Item.new()
	add_child(piece)
	piece.mount(info)
	studio.match_exhibit(piece)
	camera_slot=0
	frame(0,true)
	suspended=false
	switching=.382 if previous else .0
	notice_time=.0
	held=""
	reframe()
	hud.queue_redraw()

func frame(which:int,instant:=false)->void:
	camera_slot=posmod(which,3)
	var data:Array=info.cams[camera_slot]
	want_point=Vector3(data[0],data[1],data[2])
	want_height=data[3]
	want_yaw=deg_to_rad(data[4])
	want_pitch=deg_to_rad(data[5])
	auto_turn=false
	if instant:
		point=want_point
		yaw=want_yaw
		height=want_height
		pitch=want_pitch
	reframe()

func reframe()->void:
	if not piece:return
	var area:=get_viewport().get_visible_rect().size
	var right:=hud.pane_width(area)
	var aspect:=area.x/area.y
	var origin:=Vector2((area.x-right)*.5/area.x,.468)
	var mult:=1.093*maxf(1.,area.y/((area.x-right)*.851))
	if clean or shooting:
		origin=Vector2(.5,.49)
		mult=maxf(1.,1.163/aspect)
	studio.photograph(point,yaw,pitch,height,origin,aspect,mult)

func scale_view(units:float)->void:
	want_height=clampf(want_height*exp(units),studio.unit*.149,studio.unit*4.24)

func orbit(motion:Vector2)->void:
	auto_turn=false
	want_yaw=wrapf(want_yaw-motion.x,-PI,PI)
	want_pitch=clampf(want_pitch+motion.y,-.91,1.483)

func pan(motion:Vector2)->void:
	var basis:=studio.focus.global_basis
	var delta:Vector3=-basis.x*motion.x+basis.y*motion.y
	var center:Vector3=studio.scene_center
	want_point=center+(want_point+delta*want_height-center).limit_length(studio.unit*1.53)
	want_point.y=maxf(studio.ground+.023*studio.unit,want_point.y)

func _process(dt0:float)->void:
	if not _ready_scene or night!=null or proof!=null:return
	var dt:=minf(.061,dt0)
	notice_time=maxf(.0,notice_time-dt0)
	switching=maxf(.0,switching-dt)
	activity+=dt
	if _focused and not qa and not shooting and popup=="":
		_poll_turn(dt)
	if not shooting and popup=="" and not held in ["seek","album_seek","volume"]:
		if auto_turn:want_yaw=wrapf(want_yaw+dt*.228,-PI,PI)
		var w:=1.-exp(-(29. if held in ["orbit","pan"] else 13.)*dt)
		yaw=lerp_angle(yaw,want_yaw,w)
		pitch=lerpf(pitch,want_pitch,w)
		height=lerpf(height,want_height,w)
		point=point.lerp(want_point,w)
		if not suspended:piece.step(dt*RATE[rate])
	reframe()
	hud.queue_redraw()

func _poll_turn(dt:float)->void:
	var key_x:=float(_keyboard.has(KEY_D))-float(_keyboard.has(KEY_A))
	var key_y:=float(_keyboard.has(KEY_S))-float(_keyboard.has(KEY_W))
	var look:=Vector2(key_x,key_y)
	var drift:=Vector2.ZERO
	var zoom:=float(_keyboard.has(KEY_PAGEUP))-float(_keyboard.has(KEY_PAGEDOWN))
	if Input.is_key_pressed(KEY_SHIFT):
		drift=look
		look=Vector2.ZERO
	var list:=Input.get_connected_joypads()
	if not list.is_empty():
		var n:=pad if list.has(pad) else int(list[0])
		var turning:=_trim(Vector2(Input.get_joy_axis(n,JOY_AXIS_LEFT_X),Input.get_joy_axis(n,JOY_AXIS_LEFT_Y)))
		var moving:=_trim(Vector2(Input.get_joy_axis(n,JOY_AXIS_RIGHT_X),Input.get_joy_axis(n,JOY_AXIS_RIGHT_Y)))
		var inward:=Input.get_joy_axis(n,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(n,JOY_AXIS_TRIGGER_LEFT)
		if absf(inward)<.112:inward=0.
		if turning.length_squared()+moving.length_squared()+absf(inward)>.001:
			keymode="pad"
			pad=n
			look+=turning
			drift+=moving
			zoom+=inward
	if look.length_squared()>.0:orbit(look*dt*1.83)
	if drift.length_squared()>.0:pan(-drift*dt*.674)
	if absf(zoom)>.0:scale_view(-zoom*dt*1.314)

func _trim(v:Vector2)->Vector2:
	return v.normalized()*clampf((v.length()-.192)/.808,.0,1.)

func tell(msg:String,seconds:=1.95)->void:
	notice=msg
	notice_time=seconds

func _capture()->void:
	if shooting:return
	shooting=true
	hud.hide()
	reframe()
	var dir:=_save_root.path_join(SNAP)
	var err:=DirAccess.make_dir_recursive_absolute(dir)
	if err==OK:
		for i in 3:await RenderingServer.frame_post_draw
		var image:=get_viewport().get_texture().get_image()
		var stamp:=Time.get_datetime_string_from_system().replace(":","").replace("T","_")
		var base:=stamp+"_"+String(info.id)+"_"+str(camera_slot)
		var out:=dir.path_join(base+".png")
		while FileAccess.file_exists(out):
			shot_index+=1
			out=dir.path_join(base+"_"+str(shot_index)+".png")
		err=image.save_png(out)
		if err==OK:last_photo=out
	shooting=false
	reframe()
	hud.show()
	if err==OK:
		tell("已保存至「展厅照片」   "+last_photo.get_file(),3.2)
	else:tell("照片写入失败  ·  请把展厅放在可写目录",3.2)

func _display_toggle()->void:
	var w:=get_window()
	if w.mode==Window.MODE_FULLSCREEN or w.mode==Window.MODE_EXCLUSIVE_FULLSCREEN:
		w.mode=Window.MODE_WINDOWED
	else:w.mode=Window.MODE_FULLSCREEN

func set_popup(key:String)->void:
	_finish_drag()
	_keyboard.clear()
	popup=key
	modal_choice=0
	clean=false
	if key=="audio":a_index=deck.song
	hud.queue_redraw()

func _escape()->void:
	if popup!="":
		set_popup("")
	elif clean:
		clean=false
	elif deck.voice!="":
		deck.stop_voice()
	else:set_popup("exit")

func _input(e:InputEvent)->void:
	if not _ready_scene or shooting or night!=null or proof!=null:return
	if e is InputEventKey:
		if not e.pressed:_keyboard.erase(e.keycode)
		if not e.pressed or e.echo:return
		keymode="key"
		_keyboard[e.keycode]=true
		_key(e.keycode,e.shift_pressed)
	elif e is InputEventJoypadButton and e.pressed:
		if not _focused and not qa:return
		keymode="pad"
		pad=e.device
		_gamepad(e.button_index)
	elif e is InputEventMouseButton:
		keymode="mouse"
		hud.cursor=e.position
		_buttons(e)
	elif e is InputEventMouseMotion:
		keymode="mouse"
		hud.cursor=e.position
		if held=="orbit":orbit(e.relative*.00516)
		elif held=="pan":pan(e.relative/get_viewport().get_visible_rect().size.y)
		elif held!="":_slider(e.position)
		drag_len+=e.relative.length()

func _key(code:Key,shift:bool)->void:
	if code==KEY_ESCAPE:_escape();return
	if code in [KEY_F11,KEY_F]:_display_toggle();return
	if code in [KEY_F1,KEY_H]:
		set_popup("" if popup=="help" else "help")
		return
	if popup=="exit":
		match code:
			KEY_RIGHT,KEY_LEFT,KEY_TAB:modal_choice=1-modal_choice
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:activate("quit" if modal_choice==1 else "back")
			KEY_N:activate("back")
			KEY_Y:activate("quit")
		return
	if code==KEY_B:
		set_popup("" if popup=="audio" else "audio")
		return
	if code in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:
		deck.mark_volume(deck.volume+.066)
		tell("音量   %d%%"%roundi(deck.volume*100.))
		return
	if code in [KEY_MINUS,KEY_KP_SUBTRACT]:
		deck.mark_volume(deck.volume-.066)
		tell("音量   %d%%"%roundi(deck.volume*100.))
		return
	if code==KEY_M:deck.play_pause();return
	if code==KEY_BRACKETLEFT:activate("previous_song");return
	if code==KEY_BRACKETRIGHT:activate("next_song");return
	if popup=="audio":_audio_key(code,shift);return
	if popup=="help":
		if code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:set_popup("")
		return
	match code:
		KEY_N:activate("night")
		KEY_T:activate("proof")
		KEY_LEFT,KEY_Q:activate("previous")
		KEY_RIGHT,KEY_E:activate("next")
		KEY_TAB:activate("group/"+str(posmod(int(info.group)+(-1 if shift else 1),5)))
		KEY_1,KEY_2,KEY_3:frame(code-KEY_1)
		KEY_UP:frame(camera_slot-1)
		KEY_DOWN:frame(camera_slot+1)
		KEY_X:activate("beat/"+str(piece.beat+(2 if shift else 1)))
		KEY_SPACE:activate("pause")
		KEY_C:activate("clean")
		KEY_P:_capture()
		KEY_R:activate("rotate")
		KEY_HOME:activate("reset")
		KEY_V:activate("audition")
		KEY_U:activate("rate")
		KEY_L:activate("lamp/"+str(studio.rig_index+(3 if shift else 1)))
		KEY_G:activate("quality")
		KEY_PERIOD:
			suspended=true
			piece.step(1./30.)
		KEY_COMMA:
			suspended=true
			piece.seek(fposmod(piece.phase-1./(30.*piece.period),1.))

func _gamepad(k:JoyButton)->void:
	if k==JOY_BUTTON_B:_escape();return
	if popup=="exit":
		if k==JOY_BUTTON_A:_key(KEY_ENTER,false)
		elif k in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:_key(KEY_LEFT,false)
		return
	if k==JOY_BUTTON_START:_key(KEY_B,false);return
	if popup=="help":
		if k==JOY_BUTTON_A:set_popup("")
		return
	if popup=="audio":
		var lookup:={JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_Y:KEY_TAB,JOY_BUTTON_DPAD_UP:KEY_UP,
			JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,JOY_BUTTON_X:KEY_SPACE}
		if lookup.has(k):_audio_key(lookup[k],false)
		return
	match k:
		JOY_BUTTON_DPAD_LEFT:frame(camera_slot-1)
		JOY_BUTTON_DPAD_RIGHT:frame(camera_slot+1)
		JOY_BUTTON_DPAD_UP:activate("beat/"+str((piece.beat+2)%3))
		JOY_BUTTON_DPAD_DOWN:activate("beat/"+str((piece.beat+1)%3))
		JOY_BUTTON_LEFT_SHOULDER:activate("previous")
		JOY_BUTTON_RIGHT_SHOULDER:activate("next")
		JOY_BUTTON_A:activate("pause")
		JOY_BUTTON_X:activate("audition")
		JOY_BUTTON_Y:activate("lamp/"+str(studio.rig_index+1))
		JOY_BUTTON_BACK:activate("clean")
		JOY_BUTTON_LEFT_STICK:activate("proof")
		JOY_BUTTON_RIGHT_STICK:activate("night")

func _audio_key(k:Key,_shift:bool)->void:
	if k==KEY_TAB:
		activate("music/"+str(1-music_tab))
		return
	var side:=-1 if k in [KEY_UP,KEY_Q,KEY_LEFT] else 1
	if k in [KEY_Q,KEY_E]:
		if music_tab==0:
			deck.select(deck.song+side)
			a_index=deck.song
		else:activate("tape/"+str(deck.page+side))
	elif k in [KEY_LEFT,KEY_RIGHT]:
		if music_tab==0:deck.jump((deck.elapsed+float(side)*5.)/deck.duration)
		else:activate("tape/"+str(deck.page+side))
	elif k in [KEY_UP,KEY_DOWN]:
		a_index=posmod(a_index+side,4 if music_tab==0 else deck.clips.size())
	elif k in [KEY_KP_ENTER,KEY_ENTER]:
		if music_tab==0:activate("song/"+str(a_index))
		else:activate("clip/"+str(a_index))
	elif k==KEY_SPACE:
		if music_tab==0:activate("music_play")
		else:activate("voice_play")
	elif k==KEY_V:activate("voice_stop")

func _buttons(e:InputEventMouseButton)->void:
	var action:String=hud.at_point(e.position)
	if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		if not e.pressed:return
		var direction:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		if popup=="audio":
			if action=="volume":deck.mark_volume(deck.volume-.046*direction)
			elif music_tab==1:activate("tape/"+str(deck.page+direction))
			else:deck.jump((deck.elapsed+direction*5.)/deck.duration)
		elif popup=="": 
			if action.begins_with("card/") or action in ["previous","next"]:open(index+direction)
			elif action in ["volume","music_play","album_seek"]:deck.mark_volume(deck.volume-.045*direction)
			else:scale_view(.121*direction)
		return
	if not e.pressed:
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT]:
			var tap:=_tentative
			_finish_drag()
			if tap!="" and tap==action and drag_len<23.:activate(tap)
		return
	drag_start=e.position
	drag_len=.0
	_tentative=""
	if e.button_index==MOUSE_BUTTON_LEFT:
		if action in ["album_seek","volume","seek"]:
			held=action
			mode_before_hold=suspended
			if held=="seek":suspended=true
			_slider(e.position)
		elif action!="" and not clean:
			_tentative=action
		elif popup=="":
			if e.double_click:frame(0)
			elif clean or hud.in_scene(e.position):held="orbit"
	elif e.button_index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT] and popup=="":held="pan"

func _finish_drag()->void:
	if held=="seek":suspended=mode_before_hold
	held=""
	_tentative=""

func _slider(pos:Vector2)->void:
	if not hud.targets.has(held):return
	var box:Rect2=hud.targets[held]
	var f:=clampf((pos.x-box.position.x)/box.size.x,0.,1.)
	if held=="album_seek":deck.jump(f)
	if held=="volume":deck.mark_volume(f)
	if held=="seek":piece.seek(f)

func activate(action:String)->void:
	var what:=action.get_slice("/",0)
	var n:=int(action.get_slice("/",1))
	match what:
		"night":begin_night()
		"proof":begin_proof()
		"previous":open(index-1)
		"next":open(index+1)
		"group":open(Book.FIRST[posmod(n,5)])
		"card":open(n)
		"view":frame(n)
		"beat":piece.mode(n);suspended=false
		"pause":suspended=not suspended
		"rate":rate=(rate+1)%RATE.size()
		"rotate":auto_turn=not auto_turn
		"reset":frame(0)
		"lamp":studio.design(n)
		"quality":
			studio.quality(not studio.high)
			tell("高画质" if studio.high else "性能优先")
		"clean":clean=not clean
		"full":_display_toggle()
		"photo":_capture()
		"help":set_popup("help")
		"exit":set_popup("exit")
		"back":set_popup("")
		"quit":_leave()
		"audition":deck.audition(info.clip)
		"music_play":deck.play_pause()
		"previous_song":deck.select(deck.song-1);a_index=deck.song
		"next_song":deck.select(deck.song+1);a_index=deck.song
		"loop":deck.order=(deck.order+1)%3
		"volume_mute":deck.enabled=not deck.enabled
		"audio","radio","browse":
			set_popup("audio")
			music_tab=1 if what=="radio" else 0
			a_index=deck.song if music_tab==0 else deck.cue
		"music":
			music_tab=n
			a_index=deck.song if music_tab==0 else deck.cue
		"song":
			a_index=n
			if n==deck.song:deck.play_pause()
			else:deck.select(n)
		"tape":
			deck.stop_voice()
			deck.set_bank(n)
			a_index=0
		"clip":
			a_index=n
			if deck.voice==deck.clips[n]:deck.voice_pause()
			else:deck.play_clip(deck.clips[n],true)
		"voice_play":
			if deck.voice.is_empty():deck.play_clip(deck.clips[a_index],true)
			else:deck.voice_pause()
		"voice_stop":deck.stop_voice()
		"voice_chain":
			if deck.voice.is_empty():deck.play_clip(deck.clips[0],true);a_index=0
			else:deck.automatic=not deck.automatic
	hud.queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and _ready_scene:_leave()

func _leave()->void:
	if busy:return
	busy=true
	set_process_input(false)
	if night:night.stop()
	if proof:proof.stop()
	set_process(false)
	await deck.drain()
	get_tree().quit()


func begin_night()->void:
	if proof or night or not _ready_scene or busy:return
	_keyboard.clear()
	_finish_drag()
	studio.hide()
	piece.hide()
	hud.hide()
	night=Watch.new()
	add_child(night)
	night.returned.connect(_return_gallery)
	night.launch(self,_save_root)

func _return_gallery()->void:
	if not night:return
	keymode=night.keymode
	night.queue_free()
	night=null
	_keyboard.clear()
	_finish_drag()
	studio.show()
	piece.show()
	hud.show()
	studio.focus.make_current()
	reframe()
	switching=.286
	hud.queue_redraw()

func begin_proof()->void:
	if proof or night or not _ready_scene or busy:return
	_keyboard.clear()
	_finish_drag()
	hud.hide()
	proof=Proof.new()
	add_child(proof)
	proof.returned.connect(_return_proof)
	proof.launch(self,_save_root)

func _return_proof()->void:
	if not proof:return
	keymode=proof.keymode
	proof.queue_free()
	proof=null
	_keyboard.clear()
	_finish_drag()
	hud.show()
	reframe()
	switching=.175
	hud.queue_redraw()
