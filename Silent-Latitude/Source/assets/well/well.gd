extends Node3D
## TUP-04 moon pool. Local origin is the finished deck on the B6 axis. +Z leads to the lock.
## The caller owns both bell and berth, world transform, clock, camera and collision.
const MACHINERY=preload("res://assets/well/wh04.glb")
const METAL=preload("res://assets/well/steel.gdshader")
const BRINE=preload("res://assets/machines/brine.png")
const MARKS=preload("res://assets/well/marks.png")
const Surge=preload("res://assets/well/surge.gd")
const LEVEL:=-1.438
const INITIAL:=-6.384
const RISE:=5.214
const SHEAVE:=6.245
const PIN:=4.811
const FRAME:={
	"approach":[Vector3(-4.83,6.827,4.135),Vector3(-4.27,5.286,3.183),Vector3(.342,-1.12,-.219),Vector3(.09,-.718,-.229),54.],
	"impact":[Vector3(-4.644,-.497,-.712),Vector3(-4.031,.283,1.041),Vector3(-.106,-.848,-.08),Vector3(.074,.862,.084),51.],
	"breach":[Vector3(4.384,.038,1.751),Vector3(3.834,1.197,1.583),Vector3(.073,-.647,.081),Vector3(.122,1.739,.276),61.],
	"haul":[Vector3(5.591,2.529,-2.885),Vector3(4.294,3.487,-2.605),Vector3(-.114,-.16,.024),Vector3(.0,2.023,.0),60.],
	"drum":[Vector3(2.561,13.716,-1.247),Vector3(1.207,13.382,-1.489),Vector3(.87,12.176,-3.852),Vector3(.01,12.606,-3.732),49.],
	"line":[Vector3(-1.841,12.548,-.17),Vector3(-1.319,13.663,-.61),Vector3(.006,12.061,-1.141),Vector3(.1,12.468,-1.344),57.],
	"sheave":[Vector3(-2.05,.841,1.283),Vector3(-1.917,5.362,1.183),Vector3(0.,.305,-.003),Vector3(0.,4.739,-.004),49.],
	"pin":[Vector3(1.198,1.617,.677),Vector3(1.089,3.994,.152),Vector3(.0,1.28,0.),Vector3(.0,3.776,0.),39.],
	"rinse":[Vector3(2.926,-.478,-.827),Vector3(2.795,-.167,.472),Vector3(1.39,-.608,-.173),Vector3(1.451,-.637,.304),52.],
	"wide":[Vector3(-5.461,6.237,-3.202),Vector3(-4.422,7.091,-2.853),Vector3(.037,.391,.921),Vector3(.0,1.548,1.184),62.],
	"tower":[Vector3(-5.217,.872,3.884),Vector3(-5.46,1.216,3.172),Vector3(.0,6.824,-.917),Vector3(.0,4.362,-.113),74.],
	"dock":[Vector3(5.527,3.875,3.737),Vector3(4.499,3.078,2.594),Vector3(.499,1.102,1.071),Vector3(.703,1.603,1.348),50.],
	"gear":[Vector3(5.136,13.78,.197),Vector3(4.713,13.361,-.543),Vector3(.09,11.912,-3.493),Vector3(.212,11.965,-3.626),57.],
	"wire":[Vector3(.413,8.658,-.691),Vector3(-.179,7.679,-.821),Vector3(-.45,-1.288,.163),Vector3(-.771,-.452,.214),70.],
	"shoulder":[Vector3(-3.086,-.541,.226),Vector3(-2.63,.054,1.105),Vector3(-1.259,-.978,-.337),Vector3(-.794,-.316,.362),54.],
	"keel":[Vector3(-3.521,-.864,-1.451),Vector3(-3.321,-.828,.419),Vector3(.094,-.138,.214),Vector3(.096,.068,.094),62.],
	"guide":[Vector3(-2.634,.0,-2.182),Vector3(-2.416,.0,-2.557),Vector3(-3.51,.0,-3.944),Vector3(-3.422,.0,-3.89),52.],
	"bridge":[Vector3(-4.942,5.333,3.886),Vector3(-4.134,4.623,2.947),Vector3(.0,.847,1.519),Vector3(.0,.86,1.559),62.]
}
const RANGE:={
	"approach":Vector2(-2.6,.882),"impact":Vector2(.385,2.296),"breach":Vector2(.644,2.866),
	"haul":Vector2(1.082,3.64),"drum":Vector2(.046,2.197),"line":Vector2(.437,2.797),
	"sheave":Vector2(.2,3.9),"pin":Vector2(1.301,3.931),"rinse":Vector2(2.233,4.522),
	"wide":Vector2(.614,4.08),"tower":Vector2(1.732,4.133),"dock":Vector2(4.12,7.392),
	"gear":Vector2(.1,3.3),"wire":Vector2(-1.09,2.539),"shoulder":Vector2(.792,1.909),
	"keel":Vector2(2.488,4.918),"guide":Vector2(.211,3.777),"bridge":Vector2(3.18,6.91)
}
var _rig:Node3D
var _surge:Surge
var _steel:ShaderMaterial
var _practicals:Array[Light3D]=[]
var _seconds:=0.
var _power:=1.
var _brightness:=1.

func setup()->void:
	if is_instance_valid(_rig):
		return
	_rig=MACHINERY.instantiate()
	_rig.name="WH04"
	add_child(_rig)
	_steel=ShaderMaterial.new()
	_steel.shader=METAL
	_steel.set_shader_parameter("brine",BRINE)
	_steel.set_shader_parameter("marks",MARKS)
	for part:MeshInstance3D in _rig.find_children("*","MeshInstance3D",true,false):
		part.material_override=_steel
		part.extra_cull_margin=.26
	_build_lights()
	_build_water()
	pose(_seconds)

func _build_lights()->void:
	for side in [-1.,1.]:
		var source:=SpotLight3D.new()
		source.name="PortFlood" if side<0. else "StarboardFlood"
		source.position=Vector3(4.656*side,9.323,1.047)
		source.light_color=Color("d5edff") if side<0. else Color("fff0d7")
		source.spot_range=16.37
		source.spot_angle=37.3
		source.spot_angle_attenuation=.779
		source.spot_attenuation=.76
		source.light_specular=.978
		source.light_volumetric_fog_energy=.572
		source.shadow_enabled=false
		source.transform=source.transform.looking_at(Vector3(.54*side,.683,-.127),Vector3.UP)
		add_child(source)
		_practicals.append(source)
	for side in [-1.,1.]:
		var lamp:=OmniLight3D.new()
		lamp.name="PortWarning" if side<0. else "Sump"
		lamp.position=Vector3(-5.826,1.497,4.351) if side<0. else Vector3(.264,-.992,-2.223)
		lamp.light_color=Color("ff691d") if side<0. else Color("69d8f2")
		lamp.omni_range=3.743 if side<0. else 4.874
		lamp.omni_attenuation=1.054
		lamp.light_specular=.838
		lamp.light_volumetric_fog_energy=.247
		lamp.shadow_enabled=false
		add_child(lamp)
		_practicals.append(lamp)
	var task_lamp:=OmniLight3D.new()
	task_lamp.name="Fairlead"
	task_lamp.position=Vector3(1.541,13.966,-3.013)
	task_lamp.light_color=Color("ffe7ca")
	task_lamp.omni_range=6.192
	task_lamp.omni_attenuation=1.083
	task_lamp.light_specular=.637
	task_lamp.light_volumetric_fog_energy=.169
	task_lamp.shadow_enabled=false
	add_child(task_lamp)
	_practicals.append(task_lamp)

func _build_water()->void:
	_surge=Surge.new()
	_surge.name="Breakthrough"
	add_child(_surge)
	_surge.setup()

func _water_pose(time:float,rise:float)->void:
	_surge.pose(time,rise,_power)

func set_lights(power:=1.,light_scale:=1.)->void:
	_power=maxf(power,.0)
	_brightness=maxf(light_scale,.0)
	pose(_seconds)

func bell_height(seconds:float)->float:
	return INITIAL+RISE*smoothstep(.0,4.,seconds)

func pin_position(seconds:float)->Vector3:
	return Vector3(.0,bell_height(seconds)+PIN,.0)

func pose(seconds:float,water_clock:=INF)->void:
	_seconds=seconds
	if not is_instance_valid(_rig):
		return
	var rise:=RISE*smoothstep(.0,4.,seconds)
	var locked:=smoothstep(7.1,8.26,seconds)
	var equalized:=smoothstep(8.26,11.4,seconds)
	var pulse:=(.21+.79*pow(.5+.5*cos(seconds*6.4-.119),3.))*(1.-locked)
	var indicator:=Vector3(1.,.066,.005).lerp(Vector3(1.,.329,.009),smoothstep(4.,7.1,seconds))
	indicator=indicator.lerp(Vector3(.024,.381,.994),locked).lerp(Vector3(.083,.807,.314),equalized)
	_steel.set_shader_parameter("controls",Vector4(rise,seconds,_power,pulse))
	_steel.set_shader_parameter("status",indicator)
	var feed:=_power*_brightness
	_practicals[0].light_energy=feed*5.423
	_practicals[1].light_energy=feed*4.214
	_practicals[2].light_energy=feed*(.15+1.164*pulse)
	_practicals[3].light_energy=feed*(.417+1.05*(1.-smoothstep(1.238,3.401,seconds)))
	_practicals[4].light_energy=feed*2.037
	_water_pose(seconds if is_inf(water_clock) else water_clock,rise)

func camera_transform(shot:String,u:=.5)->Transform3D:
	var frame:Array=FRAME.get(shot,FRAME["wide"])
	var t:=clampf(u,0.,1.)
	var interval:=camera_range(shot)
	var lift:=bell_height(lerpf(interval.x,interval.y,t))
	t=lerpf(t,smoothstep(.0,1.,t),.35)
	var eye:Vector3=frame[0].lerp(frame[1],t)
	var aim:Vector3=frame[2].lerp(frame[3],t)
	match shot:
		"sheave":
			eye.y=lift+SHEAVE+.484
			aim.y=lift+SHEAVE-.126
		"pin":
			eye.y=lift+PIN+.478
			aim.y=lift+PIN+.157
		"guide":
			eye.y=lift+SHEAVE+.334
			aim.y=lift+SHEAVE
	return Transform3D(Basis.IDENTITY,eye).looking_at(aim,Vector3.UP)

func camera_fov(shot:String)->float:
	return FRAME.get(shot,FRAME["wide"])[4]

func camera_range(shot:String)->Vector2:
	return RANGE.get(shot,RANGE["wide"])
