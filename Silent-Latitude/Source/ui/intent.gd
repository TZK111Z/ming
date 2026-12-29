extends RefCounted
## Convert pointer, keyboard and pad navigation to the same menu intents.
var pad:=false
var pointer:=Vector2(-9999,-9999)
var device:=-1
var stick:=Vector2.ZERO
var repeat:=""
var cooldown:=.0
var wheel:=.0
var axis_engaged:=false
const REPEATABLE:=["up","down","left","right"]
const KEYS:={
	KEY_ESCAPE:"back",KEY_BACKSPACE:"back",KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",
	KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",
	KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",
	KEY_PAGEUP:"prev",KEY_PAGEDOWN:"next",KEY_Q:"prev",KEY_E:"next",
	KEY_HOME:"home",KEY_END:"end",KEY_F:"action",KEY_R:"reset",KEY_X:"inspect",
	KEY_TAB:"tab",KEY_J:"tab",KEY_Z:"undo",KEY_H:"hint",KEY_M:"map",KEY_F1:"help",KEY_F6:"photo"
}
const JOY:={
	JOY_BUTTON_A:"accept",JOY_BUTTON_B:"back",JOY_BUTTON_X:"action",JOY_BUTTON_Y:"reset",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",
	JOY_BUTTON_LEFT_SHOULDER:"prev",JOY_BUTTON_RIGHT_SHOULDER:"next",JOY_BUTTON_BACK:"tab",JOY_BUTTON_START:"menu",
	JOY_BUTTON_RIGHT_STICK:"inspect",JOY_BUTTON_LEFT_STICK:"hint"
}

func reset() -> void:
	repeat=""
	wheel=.0
	cooldown=.0
	stick=Vector2.ZERO
	axis_engaged=false

func _hold(token:String,active:bool) -> String:
	if not active:
		if token==repeat:repeat=""
		return ""
	if token in REPEATABLE:
		repeat=token
		cooldown=.357
	else:repeat=""
	return token

func decode(e:InputEvent) -> String:
	if e is InputEventMouseMotion:
		if e.relative.length_squared()<.09:return ""
		pointer=e.position
		pad=false
		return "move"
	if e is InputEventMouseButton:
		pad=false
		pointer=e.position
		if not e.pressed:return "release" if e.button_index==MOUSE_BUTTON_LEFT else ""
		match e.button_index:
			MOUSE_BUTTON_LEFT:return "click"
			MOUSE_BUTTON_RIGHT:return "back"
			MOUSE_BUTTON_MIDDLE:return "aux"
			MOUSE_BUTTON_WHEEL_UP:return "scroll_up"
			MOUSE_BUTTON_WHEEL_DOWN:return "scroll_down"
	if e is InputEventKey:
		if e.echo:return ""
		if e.pressed:pad=false
		var code:int=e.keycode
		if code==0 or not code in KEYS:code=e.physical_keycode
		return _hold(KEYS.get(code,""),e.pressed)
	if e is InputEventJoypadButton:
		pad=true
		device=e.device
		return _hold(JOY.get(e.button_index,""),e.pressed)
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		if e.axis==JOY_AXIS_LEFT_X:stick.x=e.axis_value
		else:stick.y=e.axis_value
		if stick.length()>.56:
			var token:=("left" if stick.x<0. else "right") if absf(stick.x)>absf(stick.y) else ("up" if stick.y<0. else "down")
			pad=true
			device=e.device
			if not axis_engaged or (repeat!=token and absf(absf(stick.x)-absf(stick.y))>.29):
				axis_engaged=true
				return _hold(token,true)
		elif stick.length()<.35 and axis_engaged:
			axis_engaged=false
			repeat=""
	return ""

func tick(dt:float) -> String:
	if repeat=="":return ""
	cooldown-=dt
	if cooldown>.0:return ""
	cooldown=.099
	return repeat
