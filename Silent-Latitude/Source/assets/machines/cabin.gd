extends "res://assets/machines/rig.gd"
## Inner pressure liner and crew equipment. Coordinates share the bell's bottom datum.
const LABELS=preload("res://assets/machines/cabin_ids.png")
const EQUIPMENT:={"cabin":1.0}
const DECK:=1.17
const BRIDGE_SIZE:=Vector3(.985,.055,.907)
const SEAT_ANGLES:=[52.,106.8,155.5,204.5,253.2,308.]
const SEAT_RADII:=[1.019,1.036,.976,.976,1.036,1.019]
const GLASS_RADIUS:=1.402
const GLASS_HEIGHT:=2.477
const GLASS_CLEAR:=.3
const PANE_OFFSET:=-.144
const WINDOW_REACH:=.568
const GATE_LIFT:=.058
const GATE_ANGLE:=2.04
const SEAT_LIFT:=1.457
const COT_DROP:=1.474
var _seat_fold:=PackedFloat32Array()
var _strap_release:=PackedFloat32Array()
var _cot:=0.
var _bar:=1.04
var _air:=.836
var _watts:=1.
var _red:=false
var _warmth: Array[OmniLight3D]=[]
var _bridge:=.0
var _panes:MeshInstance3D

func equipment_types()->Dictionary:
	return EQUIPMENT

func setup(machine_kind:String="cabin")->void:
	_warmth.clear()
	_seat_fold.resize(6)
	_seat_fold.fill(-1.)
	_strap_release.resize(6)
	_strap_release.fill(-1.)
	_panes=null
	_cot=-1.
	super.setup(machine_kind)
	if not _skeleton:return
	_metal.set_shader_parameter("cast_labels",LABELS)
	for i in range(1,7):set_seat(i,0.,1.)
	set_cot(.0)
	set_hatch(.0)
	_fit_glass()
	_fit_lights()
	set_lights(1.,false)
	for mi:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mi.extra_cull_margin=1.55

func _fit_glass()->void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,5):
		var frame:=pane_transform(i)
		var n:Vector3=frame.basis.z
		var p:Vector3=frame.origin
		for j in 48:
			var a:=TAU*j/48.
			var b:=TAU*(j+1)/48.
			mesh.set_normal(-n)
			mesh.add_vertex(p)
			mesh.add_vertex(p+.302*(frame.basis.x*cos(a)+U*sin(a)))
			mesh.add_vertex(p+.302*(frame.basis.x*cos(b)+U*sin(b)))
	_panes=MeshInstance3D.new()
	_panes.name="InnerGlass"
	_panes.mesh=mesh.commit()
	_panes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass=StandardMaterial3D.new()
	_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	_glass.metallic=.295
	_glass.roughness=.098
	set_window_opacity(.157)
	_panes.material_override=_glass
	_model.add_child(_panes)

func _fit_lights()->void:
	for i in 3:
		var light:=OmniLight3D.new()
		light.name="CabinLight"+str(i)
		light.shadow_enabled=false
		light.omni_range=2.39 if i<2 else 1.68
		light.omni_attenuation=1.018
		light.position=[Vector3(-.513,3.097,-.443),Vector3(.417,3.048,.673),Vector3(-.362,1.834,.519)][i]
		light.light_size=.067 if i<2 else .037
		light.light_specular=.147 if i<2 else .061
		_model.add_child(light)
		_warmth.append(light)

func set_lights(power:float,emergency:=false)->void:
	_watts=clampf(power,0.,2.5)
	_red=emergency
	for i in _warmth.size():
		var light:=_warmth[i]
		light.visible=_watts>.001
		light.light_energy=_watts*[.792,.603,.145][i]
		light.light_color=Color("fd5134") if _red and i!=0 else [Color("c7e8ff"),Color("ffe2b3"),Color("96d5e9")][i]
		if _red and i==0:light.light_energy*=.145

func set_pressure(bar:float,reserve_fraction:float)->void:
	_bar=clampf(bar,.0,10.)
	_air=clampf(reserve_fraction,.0,1.)
	_dial("Pressure",_bar*.1)
	_dial("Reserve",_air)

func _dial(id:String,value:float)->void:
	var inward:=-(Basis(U,deg_to_rad(34.))*B)
	_bone(id,Basis(inward,(.5-clampf(value,.0,1.))*1.5*PI))

func _pose_attachment(options:Dictionary)->void:
	var h:=_hatch
	match _state:
		"opening":h=_phase
		"open":h=1.
		"closing":h=1.-_phase
		"closed":h=0.
	set_hatch(options.get("hatch",h))
	if options.has("pressure") or options.has("reserve"):
		set_pressure(options.get("pressure",_bar),options.get("reserve",_air))
	else:set_pressure(_bar,_air)
	var light:float=options.get("cabin_power",_watts)
	var warn:bool=options.get("emergency",_red)
	if not is_equal_approx(_watts,light) or _red!=warn:set_lights(light,warn)
	if options.has("cot"):set_cot(options.cot)
	elif _state=="lower":set_cot(smoothstep(0.,1.,_phase))
	elif _state=="raise":set_cot(1.-smoothstep(.0,1.,_phase))
	if options.has("inner_opacity"):set_window_opacity(options.inner_opacity)
	if options.has("seat"):
		var i:int=clampi(options.seat,1,6)
		set_seat(i,options.get("fold",get_fold(i)),options.get("release",get_release(i)))
	var pulse:float=.5+.5*sin(_time*3.74)
	_metal.set_shader_parameter("power",Vector4(_watts*(.18 if _red else 1.),pulse,.0,.0))
	_metal.set_shader_parameter("status_color",Vector3(1.,.057,.009) if warn else (Vector3(1.,.356,.014) if _hatch>.01 else Vector3(.005,.741,.394)))

static func gate_yaw(t:float)->float:
	return GATE_ANGLE*smoothstep(.207,1.,t)

static func gate_rise(t:float)->Vector3:
	return U*GATE_LIFT*smoothstep(.099,.207,t)

func set_hatch(amount:float)->void:
	if not _skeleton:return
	_hatch=clampf(amount,.0,1.)
	var dogs:=smoothstep(.0,.24,_hatch)
	_bone("Gate",Basis(U,gate_yaw(_hatch)),gate_rise(_hatch))
	_bone("Handwheel",Basis(B,-3.74*dogs))
	for i in 4:
		_bone("Bolt"+str(i),Basis.IDENTITY,R*((-1. if i<2 else 1.)*.097*dogs))
	_bridge=smoothstep(.438,.985,_hatch)
	var lift:=smoothstep(.33,.573,_hatch)
	_bone("Bridge",Basis.IDENTITY,U*.079*lift+B*1.057*_bridge)
	_dial("Seal",(.796-.057*sin(_time*2.4))*(1.-dogs))

func bridge_transform()->Transform3D:
	return Transform3D(Basis.IDENTITY,anchor("Bridge")+Vector3(0.,-.014,.079))

func bridge_open()->float:
	return _bridge

func handle_transform()->Transform3D:
	return Transform3D(Basis(U,gate_yaw(_hatch))*Basis(B,-3.74*smoothstep(.0,.24,_hatch)),anchor("Crank"))

func set_cot(extension:float)->void:
	_cot=clampf(extension,.0,1.)
	_bone("Litter",Basis.IDENTITY,-U*COT_DROP*_cot)

func cot_transform()->Transform3D:
	return Transform3D(Basis.IDENTITY,anchor("Litter")-U*.011)

func seat_transform(index:int)->Transform3D:
	var i:=clampi(index-1,0,5)
	var frame:=Basis(U,deg_to_rad(SEAT_ANGLES[i]))
	return Transform3D(frame,frame.z*SEAT_RADII[i]+U*DECK)

func standing_transform(index:int)->Transform3D:
	return seat_transform(index).translated_local(Vector3(0.,0.,-.297))

func get_fold(index:int)->float:
	return _seat_fold[clampi(index,1,6)-1]

func get_release(index:int)->float:
	return _strap_release[clampi(index,1,6)-1]

func set_seat(index:int,fold:float,release:float=1.)->void:
	index=clampi(index,1,6)
	var code:=str(index)
	var frame:=seat_transform(index)
	var amount:=clampf(fold,0.,1.)
	var open:=maxf(clampf(release,.0,1.),smoothstep(.0,.11,amount))
	if not is_equal_approx(get_release(index),open):
		_strap_release[index-1]=open
		for side in [-1,1]:
			var suffix:="L" if side<0 else "R"
			var motion:=Vector3(.037*side,-.032,.039)*open
			_bone("Strap"+code+suffix,Basis(frame.basis.x,-.423*open),frame.basis*motion)
	if not is_equal_approx(get_fold(index),amount):
		_seat_fold[index-1]=amount
		var slide:=frame.basis.z*.057*smoothstep(.0,.374,amount)
		_bone("Fold"+code,Basis(frame.basis.x,SEAT_LIFT*smoothstep(.13,1.,amount)),slide)
		_bone("Tray"+code,Basis.IDENTITY,frame.basis.z*.177*smoothstep(.13,.887,amount))
		_bone("Rest"+code,Basis.IDENTITY,-U*.358*smoothstep(.1,.727,amount))

func pane_transform(index:int=1)->Transform3D:
	var frame:=Basis(U,TAU*clampi(index,1,4)/5.)
	return Transform3D(frame,frame.z*GLASS_RADIUS+U*GLASS_HEIGHT)

func window_transform(index:int=1)->Transform3D:
	var frame:=pane_transform(index)
	var pos:=frame.basis*Vector3(PANE_OFFSET,DECK-GLASS_HEIGHT,-WINDOW_REACH)
	return Transform3D(frame.basis*Basis(U,PI),frame.origin+pos)

func tap_options()->Dictionary:
	return {"spoon":true,"brace_x":.252,"rim_depth":.047,"belt_open":1.,"door_distance":WINDOW_REACH}


