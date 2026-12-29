extends RefCounted
## One Command is sampled per simulation step. Edges survive short taps between ticks.
## Movement axis +X right, +Y forward. Look +X right, +Y up, in radians.

const FIRE:=1
const AIM:=2
const INTERACT:=4
const RUN:=8
const CROUCH:=16
const JUMP:=32
const LOAD:=64
const LIGHT:=128
const SCAN:=256
const BASH:=512
const HEAL:=1024
const DRIVER:=2048
const BREACH:=4096
const LANCE:=8192
const LEFT:=16384
const RIGHT:=32768
const FORWARD:=65536
const BACK:=131072
const NEXT:=262144
const PREV:=524288
const RADIO:=1048576
const DECOY:=2097152
const JOURNAL:=4194304
const PAUSE:=8388608
const PING:=16777216
const QUICK_SAVE:=33554432
const QUICK_LOAD:=67108864
const PHOTO:=134217728
const SKIP:=268435456
const DEFAULTS:={
	FORWARD:KEY_W, BACK:KEY_S, LEFT:KEY_A, RIGHT:KEY_D,
	RUN:KEY_SHIFT,CROUCH:KEY_CTRL,JUMP:KEY_SPACE,INTERACT:KEY_E,
	FIRE:-MOUSE_BUTTON_LEFT,AIM:-MOUSE_BUTTON_RIGHT, LOAD:KEY_R,BASH:KEY_V,
	SCAN:KEY_Q,LIGHT:KEY_F,HEAL:KEY_H,DECOY:KEY_G,
	DRIVER:KEY_1,BREACH:KEY_2,LANCE:KEY_3,NEXT:-MOUSE_BUTTON_WHEEL_DOWN,PREV:-MOUSE_BUTTON_WHEEL_UP,
	JOURNAL:KEY_TAB,PING:-MOUSE_BUTTON_MIDDLE,RADIO:KEY_T,
	QUICK_SAVE:KEY_F5, QUICK_LOAD:KEY_F9, PHOTO:KEY_F6, PAUSE:KEY_ESCAPE,SKIP:KEY_ENTER
}
const LABELS:={
	FORWARD:"前进", BACK:"后退", LEFT:"左移", RIGHT:"右移",
	RUN:"冲刺", CROUCH:"蹲伏", JUMP:"跳跃", INTERACT:"操作 / 拾取",
	FIRE:"发射", AIM:"瞄准", LOAD:"装填", BASH:"近战",
	SCAN:"声呐脉冲", LIGHT:"头灯", HEAL:"急救", DECOY:"投掷诱饵",
	DRIVER:"铆钉枪", BREACH:"破拆器", LANCE:"磁轨矛", NEXT:"下件装备", PREV:"上件装备",
	JOURNAL:"随身终端", PING:"定位目标", RADIO:"重听通讯",
	QUICK_SAVE:"快速保存", QUICK_LOAD:"快速读取", PHOTO:"摄影模式", PAUSE:"暂停",SKIP:"继续"
}
const PAD:={
	JOY_BUTTON_A:JUMP, JOY_BUTTON_B:CROUCH, JOY_BUTTON_X:INTERACT, JOY_BUTTON_Y:NEXT,
	JOY_BUTTON_LEFT_SHOULDER:SCAN, JOY_BUTTON_RIGHT_SHOULDER:BASH,
	JOY_BUTTON_LEFT_STICK:RUN, JOY_BUTTON_RIGHT_STICK:LOAD,
	JOY_BUTTON_DPAD_UP:LIGHT, JOY_BUTTON_DPAD_LEFT:HEAL,
	JOY_BUTTON_DPAD_RIGHT:DECOY,JOY_BUTTON_DPAD_DOWN:PING,
	JOY_BUTTON_BACK:JOURNAL,JOY_BUTTON_START:PAUSE
}
const PAD_NAMES:={
	FORWARD:"LS ↑",BACK:"LS ↓",LEFT:"LS ←",RIGHT:"LS →",
	FIRE:"RT", AIM:"LT", INTERACT:"X", RUN:"LS", CROUCH:"B", JUMP:"A",
	LOAD:"RS", LIGHT:"↑", SCAN:"LB", BASH:"RB", HEAL:"←", DECOY:"→", PING:"↓", NEXT:"Y",
	JOURNAL:"VIEW", PAUSE:"MENU",SKIP:"A"
}

class Command:
	var axes:=Vector2.ZERO
	var look:=Vector2.ZERO
	var held:=0
	var pressed:=0
	var released:=0
	func down(flag: int) -> bool:
		return held&flag!=0
	func tap(flag: int) -> bool:
		return pressed&flag!=0
	func up(flag: int) -> bool:
		return released&flag!=0

var binds:=DEFAULTS.duplicate()
var assist:=true
var sensitivity:=1.0
var inverse_y:=false
var pad_look:=1.0
var use_pad:=false
var knob_deadzone:=.16
var toggle_run:=false
var toggle_aim:=false
var toggle_crouch:=false
var mouse_delta:=Vector2.ZERO
var pad_id:=-1
var _pad_state:=0
var _held:=0
var _tapped:=0
var _released:=0
var _latched:=0
var _index:={}

func _init() -> void:
	index_binds()

func index_binds() -> void:
	_index.clear()
	for key in binds: _index[binds[key]]=key
	clear()

func clear() -> void:
	_pad_state=0
	_held=0
	_tapped=0
	_released=0
	_latched=0
	mouse_delta=Vector2.ZERO

func as_dict() -> Dictionary:
	var out:={}
	for k in binds: out[str(k)]=binds[k]
	return out

func configure(settings: Dictionary) -> void:
	sensitivity=clampf(settings.get("sens",1.0),.05,5.0)
	pad_look=clampf(settings.get("pad",1.0),.1,4.0)
	assist=settings.get("assist",true)
	inverse_y=settings.get("invert",false)
	toggle_run=settings.get("toggle_run",false)
	toggle_crouch=settings.get("toggle_crouch",false)
	toggle_aim=settings.get("toggle_aim",false)
	var user_layout: Dictionary=settings.get("binds",{})
	binds=DEFAULTS.duplicate()
	for k in binds:
		if k in [SKIP,PAUSE]: continue
		if user_layout.has(str(k)):
			var proposed:=int(user_layout[str(k)])
			if not can_bind(k,proposed):
				binds=DEFAULTS.duplicate()
				break
			binds[k]=proposed
	index_binds()
	if binds.size()!=_index.size():
		binds=DEFAULTS.duplicate()
		index_binds()

static func physical(event: InputEvent) -> int:
	if event is InputEventKey:
		if event.is_echo(): return 0
		if event.keycode in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_ESCAPE,KEY_ENTER]: return event.keycode
		return event.physical_keycode if event.physical_keycode!=0 else event.keycode
	if event is InputEventMouseButton: return -event.button_index
	return 0

static func can_bind(k:int,code:int) -> bool:
	if not DEFAULTS.has(k) or k in [PAUSE,SKIP]:return false
	if code in [0,KEY_ESCAPE,KEY_ENTER,KEY_META,KEY_ALT,KEY_F4]:return false
	if code>=0:return true
	# A wheel tick has no held phase. It cannot drive movement, aiming or tools.
	if code in [-MOUSE_BUTTON_WHEEL_DOWN,-MOUSE_BUTTON_WHEEL_UP]:return k in [NEXT,PREV]
	return code in [-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_RIGHT,-MOUSE_BUTTON_MIDDLE,-MOUSE_BUTTON_XBUTTON1,-MOUSE_BUTTON_XBUTTON2]

func bind_key(k: int, event: InputEvent) -> bool:
	var code:=physical(event)
	if not can_bind(k,code):return false
	if code in _index:
		var swapped:int=_index[code]
		if not can_bind(swapped,binds[k]):return false
		binds[swapped]=binds[k]
	binds[k]=code
	index_binds()
	return true

static func describe(code: int) -> String:
	match code:
		-MOUSE_BUTTON_LEFT:return "左键"
		-MOUSE_BUTTON_RIGHT:return "右键"
		-MOUSE_BUTTON_MIDDLE:return "中键"
		-MOUSE_BUTTON_WHEEL_UP:return "滚轮上"
		-MOUSE_BUTTON_WHEEL_DOWN:return "滚轮下"
		KEY_CTRL:return "Ctrl"
		KEY_SHIFT:return "Shift"
		KEY_SPACE:return "空格"
		KEY_ESCAPE:return "Esc"
		KEY_ENTER:return "Enter"
		KEY_TAB:return "Tab"
		_:
			if code<0: return "鼠标 "+str(-code)
			if DisplayServer.get_name()=="headless":return OS.get_keycode_string(code)
			var logical:=DisplayServer.keyboard_get_keycode_from_physical(code)
			return OS.get_keycode_string(logical if logical!=KEY_NONE else code)

func hint(k: int, always_key:=false) -> String:
	if use_pad and not always_key and k in PAD_NAMES: return PAD_NAMES[k]
	return describe(binds.get(k,0))

func _set_flag(flag: int, down: bool) -> void:
	if flag==0: return
	if down:
		if not (flag&_held):
			_tapped|=flag
			if (flag==CROUCH and toggle_crouch) or (flag==RUN and toggle_run) or (flag==AIM and toggle_aim):
				_latched^=flag
		_held|=flag
	else:
		if flag&_held: _released|=flag
		_held&=~flag

func receive(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var motion: Vector2=e.screen_relative
		mouse_delta+=Vector2(motion.x,-motion.y)
		if motion.length_squared()>1.2: use_pad=false
		return
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		if e is InputEventJoypadMotion:
			if absf(e.axis_value)<knob_deadzone: return
			if e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT] and e.axis_value<0: return
		pad_id=e.device
		use_pad=true
		if e is InputEventJoypadButton: _set_flag(PAD.get(e.button_index,0),e.pressed)
		return
	var code:=physical(e)
	if code==0: return
	use_pad=false
	var f: int=_index.get(code,0)
	_set_flag(f,e.is_pressed())
	if e is InputEventMouseButton and code in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN]: _set_flag(f,false)

func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v:=Vector2(Input.get_joy_axis(pad_id,x),-Input.get_joy_axis(pad_id,y))
	var size:=v.length()
	if size<=knob_deadzone: return Vector2.ZERO
	return v.normalized()*minf(1.0,(size-knob_deadzone)/(1.0-knob_deadzone))

func sample(dt: float, zoom:=0.0, continuous:=false) -> Command:
	var c:=Command.new()
	if pad_id>=0 and pad_id in Input.get_connected_joypads():
		c.axes=_stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
		var stick:=_stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
		c.look=stick*Vector2(3.48,2.70)*pow(stick.length(),.65)*pad_look*dt
		var buttons:=0
		if Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_RIGHT)>.39: buttons|=FIRE
		if Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_LEFT)>.38: buttons|=AIM
		for f in [FIRE,AIM]:
			if (buttons^_pad_state)&f: _set_flag(f,buttons&f!=0)
		_pad_state=buttons
	elif pad_id>=0:
		clear()
		pad_id=-1
		use_pad=false
	c.held=_held
	if not continuous and toggle_run: c.held=(c.held&~RUN)|(_latched&RUN)
	if not continuous and toggle_aim: c.held=(c.held&~AIM)|(_latched&AIM)
	if not continuous and toggle_crouch: c.held=(c.held&~CROUCH)|(_latched&CROUCH)
	c.pressed=_tapped
	c.released=_released
	c.axes+=Vector2(float(c.down(RIGHT))-float(c.down(LEFT)),float(c.down(FORWARD))-float(c.down(BACK)))
	c.axes=c.axes.limit_length(1.0)
	c.look+=mouse_delta*.00172*sensitivity
	c.look*=lerpf(1.0,.65,zoom)
	if inverse_y: c.look.y*=-1
	if toggle_run and (c.axes.length_squared()<.05 or c.down(CROUCH) or c.down(AIM)): _latched&=~RUN
	_tapped=0
	_released=0
	mouse_delta=Vector2.ZERO
	return c
