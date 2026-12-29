extends Node
signal returned
const Film=preload("frame.gd")
const Matchbox=preload("alignment.gd")
const View=preload("finder.gd")
const ACTION:=[KEY_A,KEY_D,KEY_W,KEY_S,KEY_Q,KEY_E,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
const CLICK:={"A":KEY_A,"D":KEY_D,"W":KEY_W,"S":KEY_S,"Q":KEY_Q,"E":KEY_E}
var guide:=Matchbox.new()
var hud:=View.new()
var host
var qa:=false
var clean:=false
var keymode:="key"
var active:=false
var leaving:=false
var clock:=0.
var state:="roll"
var base:=""
var shown:=[]
var hint_time:=0.
var message:=""
var toast_time:=0.
var sound:AudioStreamPlayer
var clacks:={}
var saved:={}
var overlay:=false
var holding:=false
var guide_level:=0
var old_best:=0
var developed:=false
var exposure:=.0
var target_pos:=Vector2.ZERO
var last_png:=""
var drag:=false
var mouse_key:=""
var keys:={}
var pad_id:=-1
var safe_to_snap:=false
var paused:=false
var roll_toast:=false
var trigger:=""
var switching:=.0
var missed:=0
var show_lines:=true
var show_help:=false
var last_delta:=Vector2.ZERO

func launch(caller,folder:String)->void:
	host=caller
	base=folder
	qa=host.qa
	keymode=host.keymode
	guide.read_from(base)
	saved={"index":host.index,"slot":host.camera_slot,"yaw":host.want_yaw,"pitch":host.want_pitch,
		"height":host.want_height,"point":host.want_point,"spinning":host.auto_turn,"beat":host.piece.beat,
		"age":host.piece.age,"fraction":host.piece.phase,"paused":host.suspended,"rig":host.studio.rig_index,"photo":host.clean}
	host.deck.stop_voice()
	var layer:=CanvasLayer.new()
	layer.layer=15
	add_child(layer)
	layer.add_child(hud)
	hud.gui=self
	hud.start()
	sound=AudioStreamPlayer.new()
	add_child(sound)
	for path in ["clicker","tap_1","relay","jangle","link_low","plate","link","bolt"]:
		clacks[path]=load("res://assets/audio/field/"+path+".wav")
	if guide.warning!="":tell(guide.warning,4.)
	for k in 24:
		var image:Texture2D=load(Film.plate(k))
		shown.append(image)
	if guide.best[guide.selected]>0:guide.highlight(guide.next_incomplete(guide.selected))
	active=true
	roll(false)

func _fx(name0:String,db:=-9.,rate:=1.)->void:
	if not host.deck.enabled or not active:return
	sound.stop()
	sound.stream=clacks[name0]
	sound.volume_db=linear_to_db(maxf(.0001,host.deck.volume))+db
	sound.pitch_scale=rate
	sound.play()

func tell(text:String,ttl:=2.38)->void:
	message=text
	toast_time=ttl

func sync()->void:
	if not guide.checkpoint():tell(guide.warning,4.2)

func _clear()->void:
	mouse_key=""
	trigger=""
	drag=false
	holding=false
	last_delta=Vector2.ZERO
	keys.clear()

func roll(memo:=true)->void:
	_clear()
	state="roll"
	overlay=false
	show_help=false
	roll_toast=false
	host.deck.stop_voice()
	host.piece.hide()
	if memo:
		sync()
		_fx("tap_1",-16.,.86)
	hud.queue_redraw()

func select(k:int)->void:
	guide.highlight(k)
	_fx("clicker",-19.,.83+guide.selected*.006)

func open(k:int)->void:
	_clear()
	overlay=false
	show_lines=true
	guide.aim(k)
	state="study"
	switching=.27
	developed=false
	show_help=false
	hint_time=0.
	toast_time=0.
	exposure=0.
	guide_level=0
	safe_to_snap=false
	host.open(Film.C[k][0])
	host.piece.show()
	host.suspended=true
	_pose()
	_camera()
	_fx("relay",-15.,.862)

func _pose()->void:
	Film.action(host.piece,guide.chosen,guide.pose)
	Film.light(host.studio,guide.chosen,guide.light)
	guide.measure()

func _camera()->void:
	if state not in ["study","print"]:return
	var area:=get_viewport().get_visible_rect().size
	target_pos=Film.compose(host.studio,guide.chosen,guide.view,area,Film.frame_rect(area))
	hud.queue_redraw()

func _jog(v:Vector3)->void:
	if state!="study" or v==Vector3.ZERO:return
	var ready_before:=guide.ready
	guide.jog(v)
	if not ready_before and guide.ready:_fx("link",-17.,1.2)
	if ready_before and not guide.ready:hint_time=.0
	_camera()

func _process(delta:float)->void:
	if not active or leaving:return
	var dt:=minf(.066,delta)
	clock+=dt
	toast_time=maxf(.0,toast_time-dt)
	switching=maxf(.0,switching-dt)
	hint_time=maxf(.0,hint_time-dt)
	exposure=maxf(.0,exposure-dt)
	if not host._focused and not qa:_clear()
	if state=="study" and not show_help and (host._focused or qa):
		guide.elapsed+=dt
		_poll(dt)
		if switching<=.0:safe_to_snap=true
	if state in ["study","print"]:_camera()
	hud.queue_redraw()

func _poll(dt:float)->void:
	var v:=Vector3.ZERO
	v.x=float(keys.has(KEY_LEFT) or keys.has(KEY_A))-float(keys.has(KEY_RIGHT) or keys.has(KEY_D))
	v.y=float(keys.has(KEY_UP) or keys.has(KEY_W))-float(keys.has(KEY_DOWN) or keys.has(KEY_S))
	v.z=float(keys.has(KEY_Q))-float(keys.has(KEY_E))
	var fine:=keys.has(KEY_SHIFT)
	var d:=Input.get_connected_joypads()
	if not d.is_empty() and not qa and host._focused:
		var i:int=pad_id if pad_id in d else int(d[0])
		var sticks:=host._trim(Vector2(Input.get_joy_axis(i,JOY_AXIS_LEFT_X),Input.get_joy_axis(i,JOY_AXIS_LEFT_Y))) as Vector2
		var trim:=host._trim(Vector2(Input.get_joy_axis(i,JOY_AXIS_RIGHT_X),Input.get_joy_axis(i,JOY_AXIS_RIGHT_Y))) as Vector2
		if sticks.length()+trim.length()>.02:
			keymode="pad"
			pad_id=i
			var combined:=sticks+trim*.237
			v.x-=combined.x
			v.y-=combined.y
		fine=fine or Input.get_joy_axis(i,JOY_AXIS_TRIGGER_LEFT)>.33
	if v!=Vector3.ZERO:
		var speed:=.226 if fine else 1.
		_jog(v*Vector3(72.,39.,.821)*dt*speed)

func shutter()->void:
	if state!="study":return
	if not safe_to_snap and switching>.0:return
	_clear()
	old_best=guide.best[guide.chosen]
	var good:=guide.expose()
	sync()
	if good:
		guide_level=0
		overlay=false
		state="print"
		exposure=.248
		_fx("bolt",-7.,1.229)
		roll_toast=guide.fresh and guide.completed(guide.roll)==8
		toast_time=.0
		show_help=false
		developed=true
	else:
		_fx("link_low",-13.,1.)
		missed+=1
		guide_level=maxi(1,guide_level)
		hint_time=5.14
		if guide.attempts>=3:guide_level=2
	hud.queue_redraw()

func back()->void:
	if show_help:show_help=false;_clear();return
	if state=="roll":close()
	else:roll()

func _save_image()->void:
	if state!="print" or clean:return
	clean=true
	_clear()
	hud.hide()
	for n in 3:await RenderingServer.frame_post_draw
	if leaving:return
	var source:=get_viewport().get_texture().get_image()
	var visible:=get_viewport().get_visible_rect().size
	var bounds:=Film.frame_rect(visible)
	var ratio:=Vector2(source.get_size())/visible
	var r:=Rect2i(Vector2i((bounds.position*ratio).round()),Vector2i((bounds.size*ratio).round()))
	var photograph:=source.get_region(r)
	var directory:=base.path_join("展厅照片")
	var ok:=DirAccess.make_dir_recursive_absolute(directory)==OK
	if ok:
		var date:=Time.get_datetime_string_from_system().replace(":","").replace("T","_")
		var slug:="复拍_%02d_%s_%03d_%s"%[guide.chosen+1,Film.C[guide.chosen][8],guide.score,date]
		var output:=directory.path_join(slug+".png")
		var n:=1
		while FileAccess.file_exists(output):
			output=directory.path_join(slug+"_"+str(n)+".png")
			n+=1
		ok=photograph.save_png(output)==OK
		if ok:last_png=output
	clean=false
	hud.show()
	if ok:_fx("link",-17.,1.19);tell("已保存复拍画面   /   "+last_png.get_file(),3.)
	else:tell("照片无法保存。请将展厅放到可写目录。",3.5)

func next()->void:
	var k:=guide.next_incomplete(guide.chosen+1)
	if roll_toast:
		select(k)
		roll()
	else:open(k)
	
func _action(tag:String)->void:
	if not active or leaving or clean:return
	var n:=int(tag.get_slice("/",1))
	if tag=="back":back();return
	if tag=="help":
		show_help=not show_help
		_clear()
		return
	if show_help:
		if tag=="go":show_help=false
		return
	if tag=="begin":open(guide.selected);return
	if tag=="quality":
		host.studio.quality(not host.studio.high)
		tell("高画质" if host.studio.high else "性能优先")
		return
	if tag=="full":host._display_toggle();return
	if tag=="music":host.deck.play_pause();return
	if state=="roll":
		match tag.get_slice("/",0):
			"tab":select(n*8+posmod(guide.selected,8))
			"tile":open(n)
			"go":open(guide.selected)
			"next":open(guide.next_incomplete(guide.selected))
		return
	if tag=="roll":roll();return
	if state=="print":
		match tag:
			"go":next()
			"save":_save_image()
			"retry":
				state="study"
				_clear()
				overlay=false
				safe_to_snap=true
				hint_time=.0
				exposure=.0
				_fx("tap_1",-16.,1.18)
		return
	match tag:
		"go":shutter()
		"reset":
			guide.reset()
			hint_time=.0
			exposure=.0
			_pose()
			_camera()
			_fx("relay",-15.,.923)
		"light":
			if guide.req_light:
				guide.light=(guide.light+1)%4
				Film.light(host.studio,guide.chosen,guide.light)
				guide.measure()
				_fx("clicker",-14.,.87)
		"pose":
			if guide.req_pose:
				guide.pose=(guide.pose+1)%3
				Film.action(host.piece,guide.chosen,guide.pose)
				guide.measure()
				_fx("tap_1",-14.,1.123)
		"hint":
			guide.hints+=1
			guide_level=mini(2,guide_level+1)
			hint_time=9.45
			_fx("clicker",-14.,1.03)
		"overlay":
			overlay=not overlay
			_fx("clicker",-19.,.991)
		"lines":
			show_lines=not show_lines
		"decrease":_jog(Vector3(.0,.0,.041))
		"increase":_jog(Vector3(.0,.0,-.041))
	hud.queue_redraw()

func stop()->void:
	if not active:return
	active=false
	leaving=true
	_clear()
	guide.checkpoint()
	sound.stop()
	sound.stream=null
	if not qa:Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	
func close()->void:
	if leaving:return
	stop()
	host.open(saved.index)
	host.camera_slot=saved.slot
	host.piece.mode(saved.beat)
	host.piece.age=saved.age
	host.piece.seek(saved.fraction)
	host.suspended=saved.paused
	host.auto_turn=saved.spinning
	host.studio.design(saved.rig)
	host.want_yaw=saved.yaw
	host.want_pitch=saved.pitch
	host.want_height=saved.height
	host.want_point=saved.point
	host.height=saved.height
	host.point=saved.point
	host.yaw=saved.yaw
	host.pitch=saved.pitch
	host.clean=saved.photo
	host.reframe()
	await get_tree().create_timer(.118,true,false,true).timeout
	if not host.busy:returned.emit()

func _press(code:int,down:bool)->void:
	if not down:
		keys.erase(code)
		return
	if code==KEY_ESCAPE:_action("back");return
	if code==KEY_F11:_action("full");return
	if code==KEY_F1:_action("help");return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_F]:_action("go");return
	if show_help:return
	if code==KEY_G:_action("quality");return
	if code==KEY_M:_action("music");return
	if state=="roll":
		match code:
			KEY_RIGHT,KEY_D:select(guide.roll*8+posmod(guide.selected+1,8))
			KEY_LEFT,KEY_A:select(guide.roll*8+posmod(guide.selected-1,8))
			KEY_UP,KEY_DOWN,KEY_W,KEY_S:select(guide.roll*8+posmod(guide.selected+4,8))
			KEY_E,KEY_TAB:select(guide.selected+8)
			KEY_Q:select(guide.selected-8)
			KEY_SPACE:_action("next")
		if code>=KEY_1 and code<=KEY_8:open(guide.roll*8+code-KEY_1)
		return
	if code==KEY_TAB:_action("roll");return
	if state=="print":
		if code==KEY_P:_action("save")
		if code==KEY_R:_action("retry")
		return
	if code in ACTION or code==KEY_SHIFT:
		if not keys.has(code):
			keys[code]=true
			var step:=.47 if keys.has(KEY_SHIFT) else 1.
			match code:
				KEY_LEFT,KEY_A:_jog(Vector3(1.1*step,0.,0.))
				KEY_RIGHT,KEY_D:_jog(Vector3(-1.1*step,0.,0.))
				KEY_UP,KEY_W:_jog(Vector3(0.,.74*step,0.))
				KEY_DOWN,KEY_S:_jog(Vector3(0.,-.74*step,0.))
				KEY_Q:_jog(Vector3(0.,0.,.0172*step))
				KEY_E:_jog(Vector3(0.,0.,-.0172*step))
		return
	match code:
		KEY_R:_action("reset")
		KEY_H:_action("hint")
		KEY_L:_action("light")
		KEY_X:_action("pose")
		KEY_C:_action("lines")
		KEY_SPACE:_action("overlay")
		KEY_EQUAL,KEY_KP_ADD:_action("increase")
		KEY_MINUS,KEY_KP_SUBTRACT:_action("decrease")

func _pad(n:int,down:bool)->void:
	var look:={JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
		JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
		JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_START:KEY_F1,
		JOY_BUTTON_X:KEY_SPACE,JOY_BUTTON_Y:KEY_H,JOY_BUTTON_LEFT_SHOULDER:KEY_Q,
		JOY_BUTTON_RIGHT_SHOULDER:KEY_E,JOY_BUTTON_LEFT_STICK:KEY_L,
		JOY_BUTTON_RIGHT_STICK:KEY_X,JOY_BUTTON_BACK:KEY_R}
	if state=="print":
		look[JOY_BUTTON_X]=KEY_P
		look[JOY_BUTTON_Y]=KEY_R
	if look.has(n):_press(look[n],down)

func _input(e:InputEvent)->void:
	if not active or clean or leaving:return
	if e is InputEventKey:
		if e.echo:return
		if e.pressed:keymode="key"
		_press(e.keycode,e.pressed)
	elif e is InputEventJoypadButton:
		if not host._focused and not qa:return
		if e.pressed:keymode="pad"
		pad_id=e.device
		_pad(e.button_index,e.pressed)
	elif e is InputEventMouseMotion:
		keymode="mouse"
		hud.cursor=e.position
		if state=="study" and drag and not show_help:
			var scale:=.072 if keys.has(KEY_SHIFT) else .251
			_jog(Vector3(-e.relative.x*scale,e.relative.y*scale*.715,.0))
	elif e is InputEventMouseButton:
		keymode="mouse"
		hud.cursor=e.position
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed:back()
			return
		var dest:String=hud.at_point(e.position)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			if show_help:return
			var step:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if state=="roll":select(guide.selected+8*step)
			elif state=="study":_jog(Vector3(.0,.0,(.012 if keys.has(KEY_SHIFT) else .062)*step))
			return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.pressed:
			mouse_key=dest
			if dest=="drag":
				drag=true
			elif dest.begins_with("nudge/") and state=="study":
				trigger=dest.get_slice("/",1)
				_press(CLICK[trigger],true)
		else:
			var before:=mouse_key
			if trigger!="" and CLICK.has(trigger):_press(CLICK[trigger],false)
			mouse_key=""
			drag=false
			trigger=""
			if before!="" and before==dest and before!="drag" and not before.begins_with("nudge/"):_action(dest)
