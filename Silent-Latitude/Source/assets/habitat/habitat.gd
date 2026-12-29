extends "res://assets/habitat/boarding.gd"
## H6 带压生活舱。原点与 TUP-04 重合。所属世界、演员、时钟和镜头由关卡管理。
const SKIN=preload("res://assets/habitat/pressure.gdshader")
const GLASS=preload("res://assets/habitat/viewport.gdshader")
const INSTRUMENT=preload("res://assets/habitat/telemetry.gdshader")
const SALT=preload("res://assets/habitat/saltcellar.png")
const CONTACT=preload("res://assets/habitat/lays.png")
const CARDS=preload("res://assets/habitat/morrow.png")
const ARRANGEMENT:={
	"PressureHull":preload("res://assets/habitat/vessel.res"),
	"Outboard":preload("res://assets/habitat/outboard.res"),
	"InnerLiner":preload("res://assets/habitat/liner.res"),
	"BreathingSets":preload("res://assets/habitat/recovery.res"),
	"FirstAid":preload("res://assets/habitat/triage.res"),
	"Beds":preload("res://assets/habitat/berths.res"),
	"CleanRoom":preload("res://assets/habitat/dayroom.res"),
	"MedicalCall":preload("res://assets/habitat/station.res")
}
const PORT_Z:=[15.739,18.30,19.852,22.226,26.964]
const PORT_Y:=[1.617,1.451,1.451,1.724,1.666]
const SECONDS_0416:=4.*3600.+16.*60.
const FOCUS_CLOCK:=Vector3(.0,2.443,21.51684)
const DIAL:=Vector3(-1.907,1.06,21.2516)
var _ready_stage:=false
var _material:Dictionary={}
var _fixtures:Array[Light3D]=[]
var _hour:MeshInstance3D
var _minute:MeshInstance3D
var _second:MeshInstance3D
var _gauge:MeshInstance3D
var _elapsed:=.0
var _observer:Camera3D
var _focus:CameraAttributesPractical
var _power:=1.
var _watt:=1.
var _quality:=2
var _imprints:=PackedVector4Array()
var _glazing:=.152
var pressure_bar:=4.6
var clock_start:=SECONDS_0416
var seated_mask:=0
var auto_indicators:=true

func _surface(type:String) -> ShaderMaterial:
	if _material.has(type):return _material[type]
	var mat:=ShaderMaterial.new()
	match type:
		"Glass":
			mat.shader=GLASS
			mat.set_shader_parameter("weather",SALT)
			mat.set_shader_parameter("opacity",_glazing)
		"Signal","Watch":
			mat.shader=INSTRUMENT
			mat.set_shader_parameter("lights",int(type=="Watch"))
			mat.set_shader_parameter("stations",seated_mask)
			mat.set_shader_parameter("pressure",pressure_bar)
		_:
			mat.shader=SKIN
			mat.set_shader_parameter("weather",SALT)
			mat.set_shader_parameter("legends",CARDS)
			mat.set_shader_parameter("loci",CONTACT)
			mat.set_shader_parameter("footprints",_imprints)
			mat.set_shader_parameter("layer",int(type=="Silk"))
	mat.set_shader_parameter("power",_power)
	_material[type]=mat
	return mat

func _piece(mesh:ArrayMesh,title:String,p:=Vector3.ZERO) -> MeshInstance3D:
	var instance:=MeshInstance3D.new()
	instance.name=title
	instance.mesh=mesh
	instance.position=p
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for i in mesh.get_surface_count():
		instance.set_surface_override_material(i,_surface(mesh.surface_get_name(i)))
	add_child(instance)
	return instance

func setup() -> void:
	if _ready_stage:return
	_ready_stage=true
	_imprints.resize(12)
	for name0 in ARRANGEMENT:
		_piece(ARRANGEMENT[name0],name0)
	_hour=_piece(preload("res://assets/habitat/hour.res"),"Hour",FOCUS_CLOCK+Vector3.FORWARD*.005)
	_minute=_piece(preload("res://assets/habitat/minute.res"),"Minute",FOCUS_CLOCK+Vector3.FORWARD*.011)
	_second=_piece(preload("res://assets/habitat/second.res"),"Sweep",FOCUS_CLOCK+Vector3.FORWARD*.017)
	_gauge=_piece(preload("res://assets/habitat/gauge.res"),"Pressure",DIAL+Vector3.FORWARD*.005)
	_circuits()
	set_pressure(pressure_bar)
	set_quality(_quality)
	pose(_elapsed)

func _source(pos:Vector3,tint:String,energy:float,reach:float,target:=Vector3.ZERO,tier:=-1,angle:=57.) -> void:
	var light:Light3D
	if target==Vector3.ZERO:
		var bulb:=OmniLight3D.new()
		bulb.omni_range=reach
		bulb.omni_attenuation=.921
		light=bulb
	else:
		var cone:=SpotLight3D.new()
		cone.spot_range=reach
		cone.spot_attenuation=.888
		cone.spot_angle=angle
		cone.spot_angle_attenuation=.825
		var u:=Vector3.FORWARD if absf(pos.direction_to(target).y)>.97 else U
		cone.basis=Basis.looking_at(pos.direction_to(target),u)
		cone.shadow_bias=.065
		cone.shadow_normal_bias=.641
		cone.shadow_blur=1.786
		light=cone
	light.position=pos
	light.name="Lamp%02d"%_fixtures.size()
	light.light_color=Color(tint)
	light.light_specular=.547
	light.set_meta("full",energy)
	light.set_meta("tier",tier)
	_fixtures.append(light)
	add_child(light)

func _circuits() -> void:
	_source(Vector3(-.421,2.308,12.696),"c7e9ed",1.292,3.407)
	_source(Vector3(-1.16,2.654,15.635),"ffdeb2",2.049,4.562,Vector3(-1.444,.586,15.793),2,57.)
	_source(Vector3(.784,2.604,15.964),"e2f3f3",1.794,4.764)
	_source(Vector3(-1.023,2.644,17.816),"b2e2f3",1.865,4.361)
	_source(Vector3(.748,2.594,18.527),"ffe3bc",3.523,5.837,Vector3(1.475,.768,19.386),1,63.)
	_source(Vector3(-.614,2.682,19.84),"ffe5c9",3.412,5.492,Vector3(-1.528,.774,19.775),1,65.)
	_source(Vector3(.579,2.544,20.637),"c5e8ed",1.636,4.157)
	_source(Vector3(.0,2.15,21.50),"e1f2e5",.714,2.818)
	_source(Vector3(-.937,2.632,23.823),"ffdbb1",2.265,4.568)
	_source(Vector3(1.116,2.596,24.323),"ffdfb6",1.349,4.161)
	_source(Vector3(-.956,2.591,26.673),"ffe0bd",1.739,4.872)
	_source(Vector3(1.474,2.61,26.159),"ffe1b4",1.577,4.773,Vector3(1.691,.843,26.44),2,55.)
	_source(Vector3(.0,2.267,28.129),"cdeaf0",1.155,3.453)
	for bay in [Vector2(-1.842,23.136),Vector2(-1.842,25.594),Vector2(1.842,24.398)]:
		for k in 2:_source(Vector3(bay.x,1.219+1.137*k,bay.y),"ffca95",.34,1.476)

func set_quality(quality:int) -> void:
	_quality=clampi(quality,0,3)
	for lamp in _fixtures:
		var level:int=lamp.get_meta("tier")
		lamp.shadow_enabled=level>=0 and _quality>=level
		lamp.light_size=.13 if _quality>=3 and level>0 else .0
	set_lights(_power,_watt)

func set_lights(power:=1.,light_scale:=1.) -> void:
	_power=clampf(power,.0,1.5)
	_watt=clampf(light_scale,.0,3.)
	for mat:ShaderMaterial in _material.values():mat.set_shader_parameter("power",_power)
	for lamp in _fixtures:
		var brightness:float=lamp.get_meta("full")*_watt*_power
		lamp.visible=brightness>.0001 and (_quality>0 or float(lamp.get_meta("full"))>.5)
		lamp.light_energy=brightness

func set_pressure(bar:float) -> void:
	pressure_bar=clampf(bar,.0,10.)
	if _gauge:_gauge.rotation.z=deg_to_rad(-125.+25.*pressure_bar)
	if _material.has("Signal"):_material.Signal.set_shader_parameter("pressure",pressure_bar)

func set_glazing(opacity:float) -> void:
	_glazing=clampf(opacity,.0,.76)
	if _material.has("Glass"):_material.Glass.set_shader_parameter("opacity",_glazing)

func set_occupied(mask:int) -> void:
	seated_mask=mask&63
	if _material.has("Signal"):
		_material.Signal.set_shader_parameter("stations",seated_mask)
		_material.Watch.set_shader_parameter("stations",seated_mask)

func set_station(index:int,seated:=true) -> void:
	var bit:=1<<(clampi(index,1,6)-1)
	var mask:=seated_mask|bit if seated else seated_mask&~bit
	if mask!=seated_mask:set_occupied(mask)

func pose(seconds:float) -> void:
	_elapsed=seconds
	if not _ready_stage:setup()
	var now:=seconds+clock_start
	_hour.rotation.z=fposmod(now,43200.)*TAU/43200.
	_minute.rotation.z=fposmod(now,3600.)*TAU/3600.
	_second.rotation.z=fposmod(now,60.)*TAU/60.
	_material.Signal.set_shader_parameter("moment",seconds)

func pose_passenger(actor,index:int,elapsed:float,seconds:float,column:=SINGLE,speed:=.7) -> bool:
	var seated:=super.pose_passenger(actor,index,elapsed,seconds,column,speed)
	if auto_indicators:set_station(index,seated)
	if is_instance_valid(actor) and is_instance_valid(actor._skeleton):follow_feet(actor,index)
	return seated

func follow_feet(actor,index:int) -> void:
	if not _ready_stage:return
	var placement:=global_transform.affine_inverse()*(actor as Node3D).global_transform
	var k:=(clampi(index,1,6)-1)*2
	for j in 2:
		var shoe:Transform3D=placement*actor.joint_frame("Foot"+str(j))
		var p:=shoe*Vector3(.0,-.098,-.075)
		var fade:=exp(-maxf(.0,p.y-path_height(p.z)-.006)*14.6)
		var angle:=atan2(shoe.basis.z.z,shoe.basis.z.x)
		_imprints[k+j]=Vector4(p.x,p.z,angle,fade)
	_material.Enamel.set_shader_parameter("footprints",_imprints)

func clear_feet(index:=0) -> void:
	if not _ready_stage:return
	if index==0:_imprints.fill(Vector4.ZERO)
	else:
		var k:=(clampi(index,1,6)-1)*2
		_imprints[k]=Vector4.ZERO
		_imprints[k+1]=Vector4.ZERO
	_material.Enamel.set_shader_parameter("footprints",_imprints)

func port_transform(index:=2,starboard:=false) -> Transform3D:
	var i:=clampi(index,1,5)-1
	var side:=1. if starboard else -1.
	return Transform3D(Basis(U,side*PI*.5),Vector3(side*3.205,PORT_Y[i],PORT_Z[i]))

const FOV:={"outside":42.,"skid":51.,"port":46.,"window":55.,"visitor":49.,"entry":63.,
	"receive":64.,"aisle":68.,"station":57.,"nurse":56.,"turn":68.,"seated":56.,"settle":62.,
	"face":46.,"couple":71.,"roll":44.,"clock":34.,"beds":68.,"bed":57.,"rest":59.,
	"tea":43.,"aft":72.,"monitor":43.,"together":72.,"support":58.,"stair":54.,"airlock":53.}
func _shot(shot:String,index:int,progress:float) -> Array[Vector3]:
	var s:=_side(index)
	var place:=seat_transform(index)
	var d:=smoothstep(.0,1.,progress)-.5
	var p:=Vector3(-.016,1.397,15.092)
	var q:=Vector3(.0,1.203,18.772)
	match shot:
		"outside":
			p=Vector3(-15.521,6.775,6.258+d*3.022)
			q=Vector3(.0,1.716,18.681)
		"stair":
			p=Vector3(-7.871,2.467,34.521+d*.637)
			q=Vector3(-1.071,2.105,28.993)
		"airlock":
			p=Vector3(-3.63,1.729,11.661+d*.311)
			q=Vector3(-1.914,1.633,12.813)
		"support":
			p=Vector3(1.293,1.551,13.108+d*1.155)
			q=Vector3(.184,1.377,13.375+d*1.155)
		"skid":
			p=Vector3(-6.119,2.107,10.477+d*.611)
			q=Vector3(-2.857,1.778,16.414)
		"port":
			p=Vector3(-5.679,1.622,18.178+d*.368)
			q=Vector3(-3.237,1.474,18.338)
		"window":
			p=Vector3(-4.178,1.476,18.281+d*.094)
			q=Vector3(.252,1.201,18.503)
		"visitor":
			p=Vector3(-3.563,1.483,18.247+d*.048)
			q=Vector3(1.779,1.118,18.694)
		"entry":
			p=Vector3(.436+d*.131,1.439,14.503)
			q=Vector3(-.081,1.232+d*.176,12.48+d*1.406)
		"receive":
			p=Vector3(-.346+d*.228,1.417,17.904)
			q=Vector3(.012,1.193,15.019+d*1.394)
		"station":
			p=Vector3(1.127,1.546,15.069+d*.458)
			q=Vector3(-.121,1.259,16.619+d*1.902)
		"nurse":
			p=Vector3(.468,1.367,16.156+d*.261)
			q=Vector3(-1.965,1.126,15.666)
		"turn":
			p=Vector3(s*.926,1.506,_row(index)+1.399-d*.098)
			q=Vector3(s*(.641+d*.683),1.263+d*.189,_row(index)-.587+d*1.138)
		"settle":
			p=place*Vector3(-.674+d*.199,1.464-d*.141,-1.831)
			q=place*Vector3(.0,1.337-.294*smoothstep(.197,.791,progress),-.127)
		"seated":
			p=place*Vector3(-.619+d*.182,1.431,-1.708)
			q=place*Vector3(.0,1.024,-.071)
		"face":
			p=place*Vector3(.371+d*.117,1.328,-1.014)
			q=place*Vector3(.0,1.254,-.129)
		"together":
			p=Vector3(.019+d*.112,1.482,_row(index)+2.129)
			q=Vector3(.0,1.205,_row(index))
		"couple":
			p=Vector3(-.146+d*.242,1.32,_row(index)-2.182)
			q=Vector3(.0,1.046,_row(index))
		"roll":
			p=Vector3(-1.137,1.839,19.601+d*.122)
			q=Vector3(-2.115,1.791,21.206)
		"clock":
			p=Vector3(-.178+d*.083,2.12,20.614)
			q=FOCUS_CLOCK
		"beds":
			p=Vector3(.192+d*.185,1.493,21.936)
			q=Vector3(-.609,1.35,25.272)
		"bed":
			p=Vector3(.367,1.413,24.088+d*.246)
			q=Vector3(-1.827,1.341,23.581)
		"rest":
			p=Vector3(-.496,1.574,25.695+d*.231)
			q=Vector3(1.94,1.283,26.351)
		"tea":
			p=Vector3(.751+d*.092,1.284,25.901+d*.123)
			q=Vector3(1.735,.941,26.31)
		"aft":
			p=Vector3(.178+d*.254,1.521,28.263)
			q=Vector3(.0,1.286,22.071)
		"monitor":
			p=Vector3(-.996,1.411,16.246+d*.059)
			q=Vector3(-1.849,1.287,15.786)
		_:
			p+=Vector3(d*.261,-d*.074,d*.303)
	return [p,q]

func camera_transform(shot:String,index:=1,progress:=.5) -> Transform3D:
	var v:=_shot(shot,clampi(index,1,6),progress)
	return Transform3D(Basis.looking_at(v[1]-v[0],U),v[0])

func camera_focus(shot:String,index:=1,progress:=.5) -> float:
	var v:=_shot(shot,clampi(index,1,6),progress)
	return v[1].distance_to(v[0])

func camera_fov(shot:String,aspect:=16./9.) -> float:
	var base:float=FOV.get(shot,68.)
	var a:=clampf(aspect,1.271,2.29)
	return rad_to_deg(2.*atan(tan(deg_to_rad(base*.5))*(16./9.)/a))

func apply_camera(lens:Camera3D,shot:String,index:=1,progress:=.5,depth:=true) -> void:
	if _observer!=lens or lens.attributes!=_focus:
		_observer=lens
		_focus=CameraAttributesPractical.new()
		lens.attributes=_focus
	lens.global_transform=global_transform*camera_transform(shot,index,progress)
	var size:=lens.get_viewport().get_visible_rect().size
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.fov=camera_fov(shot,size.x/maxf(size.y,1.))
	lens.near=.014
	lens.far=94.
	var z:=camera_focus(shot,index,progress)
	var fast:=depth and _quality>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	_focus.dof_blur_near_enabled=fast
	_focus.dof_blur_far_enabled=fast
	_focus.dof_blur_amount=.067 if shot in ["tea","face","clock","monitor","roll"] else (.024 if shot in ["entry","station","aisle","window","turn","beds"] else .039)
	_focus.dof_blur_far_distance=z*1.312
	_focus.dof_blur_far_transition=z*.973
	_focus.dof_blur_near_distance=z*.697
	_focus.dof_blur_near_transition=z*.602
