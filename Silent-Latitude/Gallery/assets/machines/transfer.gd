extends "res://assets/machines/rig.gd"
## Fully equipped transfer bell. The root uses the original bell's origin and +Z entry.
## Call setup(), pose() and set_hatch() as for bell. Interior and actors remain optional.
const Interior = preload("res://assets/machines/cabin.gd")
const DECK:=Interior.DECK
const BERTH_Y:=-DECK
const CLEAR_DOOR:=Vector2(1.04,1.92)
const DOCK_RADIUS:=2.45
const BRIDGE_SIZE:=Interior.BRIDGE_SIZE
const FOLD_SECONDS:=.73
const PASSAGE_OFFSET:=Vector3(.038,.0,.801)
var cabin

func setup(machine_kind:String="bell")->void:
	if is_instance_valid(cabin):
		remove_child(cabin)
		cabin.queue_free()
	cabin=null
	super.setup(machine_kind)
	if kind!="bell" or not _skeleton:return
	cabin=Interior.new()
	cabin.name="PressureCabin"
	add_child(cabin)
	cabin.setup()
	set_hatch(.0)
	set_window_opacity(.22)

func set_exterior_visible(show_outer:bool)->void:
	if is_instance_valid(_model):_model.visible=show_outer

func set_interior_visible(show_inner:bool)->void:
	if is_instance_valid(cabin):cabin.visible=show_inner

func set_hatch(amount:float)->void:
	if kind!="bell" or not _skeleton:return
	super.set_hatch(amount)
	# Lift the shoe clear of the landing, then swing clear of the narrow doorway.
	_bone("Door",Basis(U,Interior.gate_yaw(_hatch)),Interior.gate_rise(_hatch))
	if is_instance_valid(cabin):cabin.set_hatch(_hatch)

func _bell(options:Dictionary)->void:
	super._bell(options)
	if is_instance_valid(cabin):cabin.pose(_state,_phase,_speed,_time,options)

func passable()->bool:
	return _hatch>.949

func bridge_transform()->Transform3D:
	return cabin.bridge_transform()

func bridge_open()->float:
	return cabin.bridge_open()

func handle_transform()->Transform3D:
	return cabin.handle_transform()

func set_pressure(bar:float,reserve_fraction:float)->void:
	cabin.set_pressure(bar,reserve_fraction)

func set_lights(power:float,emergency:=false)->void:
	cabin.set_lights(power,emergency)

func set_seat(index:int,fold:float,release:float=1.)->void:
	cabin.set_seat(index,fold,release)

func set_cot(extension:float)->void:
	cabin.set_cot(extension)

func cot_transform()->Transform3D:
	return cabin.cot_transform()

func seat_transform(index:int)->Transform3D:
	return cabin.seat_transform(index)

func standing_transform(index:int)->Transform3D:
	return cabin.standing_transform(index)

func window_transform(index:int=1)->Transform3D:
	return cabin.window_transform(index)

func pane_transform(index:int=1)->Transform3D:
	return cabin.pane_transform(index)

func tap_options()->Dictionary:
	return cabin.tap_options()

func curl_transform(index:int=1)->Transform3D:
	return seat_transform(index).translated_local(Vector3(-.123,.0,-.31))

func passage_transform(fraction:float,assisted:=false,exiting:=true)->Transform3D:
	var t:=clampf(fraction,.0,1.)
	var yaw:=Basis(U,PI) if exiting else Basis.IDENTITY
	var place:=Vector3(0.,DECK,lerpf(.33,3.904,t if exiting else 1.-t))
	if assisted:place+=yaw*PASSAGE_OFFSET
	place.y+=.013*smoothstep(2.14,2.327,place.z)*(1.-smoothstep(2.537,2.686,place.z))
	return Transform3D(yaw,place)

const TURN_SECONDS:=2.24

func _between(a:Transform3D,b:Transform3D,t:float)->Transform3D:
	var direction:=a.basis.slerp(b.basis,t)
	var center:=a.origin.lerp(b.origin,smoothstep(.183,1.,t))
	center-=a.basis.x*.071*sin(PI*t)
	return Transform3D(direction,center)

func _stand_to_port(index:int,phase:float,opts:Dictionary)->Transform3D:
	var a:=standing_transform(index)
	var b:=window_transform(opts.get("window",1))
	var t:=smoothstep(.169,.982,phase)
	var frame:=_between(a,b,t)
	var local:=frame.affine_inverse()
	var feet:Array[Transform3D]=[]
	for i in 2:
		var steps:=[Vector4(.173,.456,.0,.521),Vector4(.596,.859,.521,1.)] if i==0 else [Vector4(.0,.237,.0,.271),Vector4(.414,.654,.271,.708),Vector4(.808,.99,.708,1.)]
		var f:=.0
		var lift:=.0
		for step:Vector4 in steps:
			if t<step.x:break
			var progress:=clampf((t-step.x)/(step.y-step.x),0.,1.)
			f=lerpf(step.z,step.w,smoothstep(.0,1.,progress))
			lift=.047*pow(sin(PI*progress),2.)
		var foot:=local*_between(a,b,f)
		foot.origin.y+=lift
		foot.origin.x+=(2.*i-1.)*.321*lift
		feet.append(foot)
	opts.steps=feet
	opts.belt_open=1.
	if not opts.has("spoon"):opts.spoon=true
	set_seat(index,smoothstep(.0,.246,phase),1.)
	return frame

## For a child of this node. Caller supplies the cast instance and the clock.
func pose_passenger(actor,index:int,state:String,phase:float,time:float,options:Dictionary={})->void:
	var opts:=options.duplicate()
	opts.cabin=true
	opts.seat_style=opts.get("seat_style",index)
	var placement:=seat_transform(index)
	var velocity:=.0
	match state:
		"sit","unbuckle":
			opts.in_place=false
		"turn":
			placement=_stand_to_port(index,phase,opts)
		"knock","spoon":
			var pane:int=opts.get("window",1)
			placement=window_transform(pane)
			opts.merge(tap_options(),false)
			set_seat(index,1.,1.)
		"curl":
			placement=curl_transform(index)
			opts.belt_open=1.
			set_seat(index,1.,1.)
		"assist":
			set_seat(index,1.,1.)
			opts.column=true
			opts.belt_open=1.
			velocity=opts.get("speed",.7)
			placement=passage_transform(opts.get("travel",.0),opts.get("assisted",false),opts.get("exiting",true))
		_:
			placement=standing_transform(index)
			opts.belt_open=1.
			set_seat(index,opts.get("fold",1.),1.)
	if actor.get_parent()==self:actor.transform=placement
	else:actor.global_transform=global_transform*placement
	actor.pose(state,phase,velocity,time,opts)
	if state in ["sit","unbuckle"]:set_seat(index,0.,actor.belt_release())

func camera_fov(shot:String)->float:
	return {"boarding":47.,"wide":81.,"panel":52.,"seal":66.,"wheel":49.,"seat":75.,"unbuckle":56.,"stand":83.,"turn":70.,"cot":72.,"floor":72.,"tap":58.,"spoon":49.,"glass":45.,"curl":69.,"assist":50.,"through":57.}.get(shot,68.)

func camera_transform(shot:String,index:int=1)->Transform3D:
	var pos:=Vector3(.0,2.532,1.234)
	var at:=Vector3(0.,2.164,-.12)
	var chair:=seat_transform(index)
	var actor:=window_transform(clampi(index,1,4))
	var glass:=pane_transform(clampi(index,1,4))
	match shot:
		"boarding":
			pos=Vector3(-.473,2.458,4.448)
			at=Vector3(0.,2.057,1.22)
		"through":
			pos=Vector3(.033,2.39,2.032)
			at=Vector3(.0,2.082,-.27)
		"panel":
			pos=Vector3(.357,2.67,.515)
			at=Vector3(.751,2.713,1.115)
		"seal":
			pos=Vector3(-.129,2.37,-.029)
			at=Vector3(0.,2.128,1.563)
		"wheel":
			pos=Vector3(.359,2.165,.649)
			at=Vector3(.02,2.06,1.438)
		"seat":
			pos=chair*Vector3(-.319,.836,-1.283)
			at=chair*Vector3(.0,.693,-.075)
		"unbuckle":
			pos=chair*Vector3(-.389,.959,-.845)
			at=chair*Vector3(.016,.697,-.169)
		"stand":
			pos=chair*Vector3(-.349,.986,-1.528)
			at=chair*Vector3(.0,.907,-.22)
		"turn":
			pos=Vector3(-.315,2.531,1.084)
			at=Vector3(.576,2.327,.511)
		"curl":
			pos=chair*Vector3(-.295,.621,-1.397)
			at=chair*Vector3(.0,.436,-.344)
		"tap":
			pos=actor*Vector3(-.482,1.55,-.472)
			at=actor*Vector3(-.14,1.41,-.48)
		"spoon":
			pos=actor*Vector3(-.352,1.468,-.52)
			at=actor*Vector3(-.146,1.394,-.521)
		"glass":
			pos=glass*Vector3(.033,.224,.838)
			at=glass*Vector3(-.038,.092,.0)
		"cot":
			pos=Vector3(.0,2.857,1.18)
			at=Vector3(.0,1.713,.019)
		"floor":
			pos=Vector3(.0,1.448,.218)
			at=Vector3(.0,1.532,-.719)
		"assist":
			pos=Vector3(-.821,2.322,4.374)
			at=Vector3(.0,2.071,1.317)
	return Transform3D(Basis.looking_at(at-pos,U),pos)





