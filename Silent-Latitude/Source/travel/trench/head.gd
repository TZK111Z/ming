extends "res://assets/machines/rig.gd"
## Rigged intervention fixtures. All frames are relative to the operating deck.
const TYPES:={"store_cage":1.,"switchgear":1.,"pair_fixture":1.,"fairlead":1.,
	"power_coupler":1.,"latch_body":1.}
const PLACARDS=preload("res://travel/trench/panel_ids.png")
const PIVOT:=Vector3(-.124,.249,-.057)
const HANDLE:=Vector3(.0,.117,-.106)
const GATE_PIN:=Vector3(-.281,.196,-.186)

func equipment_types()->Dictionary:
	return TYPES

func setup(machine_kind:String)->void:
	super.setup(machine_kind)
	_metal.set_shader_parameter("cast_labels",PLACARDS)

static func wheel(angle:float)->Vector3:
	return PIVOT+Basis(Vector3.FORWARD,angle)*HANDLE

func _pose_attachment(opts:Dictionary)->void:
	var secured:=bool(opts.get("secured",false))
	var alive:=clampf(opts.get("power",.673),.0,1.)
	var blink:=.5+.5*sin(4.7*_time)
	var glow:=Vector3(.052,.94,.47) if secured else Vector3(1.,.279,.021)
	_metal.set_shader_parameter("status_color",glow)
	_metal.set_shader_parameter("power",Vector4(alive,blink*.547,.0,.0))
	match kind:
		"store_cage":
			var offset:=clampf(opts.get("open",.0),.0,1.)
			var label:=clampi(opts.get("label",0),0,3)
			_metal.set_shader_parameter("number_offset",Vector2(float(label)*.25,.0))
			for i in 2:
				var side:=1. if i==1 else -1.
				_bone("Lock"+str(i),Basis(Vector3.FORWARD,.628*side*offset),R*side*.03*offset)
		"latch_body","power_coupler":
			var turn:=smoothstep(.41,.599,_phase) if _state=="grab" else 1.-smoothstep(.37,.66,_phase) if _state=="release" else float(_state=="carry")
			_bone("Cam",Basis(U,PI*.5*turn))
		"switchgear":
			_bone("Rotor",Basis(Vector3.FORWARD,float(opts.get("dial",.0))))
			_bone("Mark",Basis(Vector3.FORWARD,float(opts.get("mark",.0))))
		"fairlead":
			var t:=clampf(float(opts.get("close",.0)),.0,1.)
			_bone("Gate",Basis(Vector3.FORWARD,.741*(1.-t)))
			_bone("Roller",Basis(R,opts.get("wheel",.0)))

