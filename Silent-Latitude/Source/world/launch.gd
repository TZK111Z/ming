extends Node3D
## Rescue launch. Swell is sampled both sides of the waterplane at stem and stern.
const Store=preload("store.gd")
const Ocean=preload("ocean.gd")
const Lead=preload("line_3d.gd")
const WAVES=[
	[.832,-.554,.42,.142,1.84],[.227,.974,.804,.083,2.62],[.960,.28,1.76,.041,3.253],
	[.608,.794,2.54,.029,4.68],[-.823,.568,4.07,.017,6.052],[.557,-.831,5.95,.012,7.554]
]
var sea:Ocean
var craft:Node3D
var deck_light:OmniLight3D
var lamps:Array[SpotLight3D]=[]
var pilot_lights:Array[OmniLight3D]=[]
var moorings:Array=[]
var heading:=0.
var track_origin:=Vector3.ZERO
var berth:=Vector3.ZERO
var water_time:=0.
var speed:=0.
var turn_rate:=0.
var wake:=0.
var sway:=0.
var cutscene:=false
var motor:=false
var afloat:=true
var quality:=2
var trim:=0.
var heel:=0.
var lift:=0.
var model_key:="rescue_boat"
var hook:Vector3
var warden:Node3D
var clamp_hull:=false

func outfit(store:Store,water:Ocean,anchor:Vector3,angle:float,tier:int,key:="rescue_boat") -> void:
	sea=water
	berth=anchor
	track_origin=anchor
	heading=angle
	model_key=key
	quality=tier
	craft=store.dynamic(key,self)
	if key=="rescue_boat":
		deck_light=_fill(Vector3(.06,3.26,3.30),Color("ffd699"),1.21,4.5)
		var cabin:=_fill(Vector3(0.,2.87,-.75),Color("99c6d9"),.93,4.17)
		cabin.light_specular=.262
		var panel:=_fill(Vector3(.864,2.24,-1.61),Color("ff9531"),.54,2.66)
		panel.light_volumetric_fog_energy=.41
		for s in [-1.,1.]:
			var marker:=_fill(Vector3(s*1.587,3.786,-1.819),Color("ff4727") if s<0 else Color("4bdc85"),.374,1.41)
			pilot_lights.append(marker)
			var lamp:=SpotLight3D.new()
			lamp.position=Vector3(.688*s,3.94,-2.617)
			lamp.basis=Basis.looking_at(Vector3(.155*s,-.108,-.982))
			lamp.light_color=Color("def0ff")
			lamp.spot_angle=19.7
			lamp.spot_attenuation=1.39
			lamp.spot_angle_attenuation=1.87
			lamp.spot_range=52.
			lamp.light_energy=39.1
			lamp.light_size=.122
			lamp.light_volumetric_fog_energy=1.91
			lamp.light_specular=.44
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=35.
			lamp.distance_fade_length=18.
			lamp.shadow_enabled=false
			if quality>0:add_child(lamp)
			else:lamp.free(); continue
			lamps.append(lamp)
	step(0.,0.)

func _fill(p:Vector3,col:Color,power:float,reach:float) -> OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_color=col
	lamp.position=p
	lamp.light_energy=power
	lamp.light_size=.13
	lamp.omni_range=reach
	lamp.omni_attenuation=1.47
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=31.
	lamp.distance_fade_length=8.2
	lamp.light_volumetric_fog_energy=.32
	add_child(lamp)
	return lamp

func tether(world:Vector3,end:Vector3,col:=Color("b4864b"),rad:=.036,droop:=.47) -> void:
	var coil:=Lead.new()
	get_parent().add_child(coil)
	coil.prepare(col,rad,17,true)
	moorings.append([coil,world,end,droop])
	coil.endpoints(world,transform*end,droop)

func cast_off() -> void:
	for tie in moorings:
		if is_instance_valid(tie[0]):tie[0].queue_free()
	moorings.clear()

func _height(p:Vector3,tm:float) -> float:
	var z:=0.
	for wave in WAVES:
		z+=sin((p.x*wave[0]+p.z*wave[1])*wave[2]+tm*wave[4])*wave[3]
	return z*(.68+sea.weather*.266)

func step(delta:float,ocean_time:float) -> void:
	water_time=ocean_time
	var tm:=ocean_time+float(sea.seed_value)*.048
	var forward_basis:=Basis(Vector3.UP,heading)
	var shear:=sin(tm*.927)*.046+cos(tm*.52)*.047
	var moving:=track_origin+forward_basis*Vector3(shear,0.,sin(tm*.7)*.073)
	var rx:=1.47 if model_key=="rescue_boat" else .68
	var rz:=4.72 if model_key=="rescue_boat" else 1.31
	var i:=forward_basis.x*rx
	var j:=forward_basis.z*rz
	var l:=_height(moving-i,tm)
	var r:=_height(moving+i,tm)
	var front:=_height(moving-j,tm)
	var back:=_height(moving+j,tm)
	var c:=_height(moving,tm)
	var a:=.456*((front-back)/rz)+minf(speed*.004,.072)+sin(tm*.781)*.012
	var b:=.28*((r-l)/rx)-clampf(turn_rate*speed*.035,-.129,.129)+sin(tm*.97)*.021
	var h:=(l+r+front+back+c*1.68)/5.68+.018
	var k:=1.-exp(-delta*4.24) if delta>0. else 1.
	trim=lerpf(trim,a,k)
	heel=lerpf(heel,b,k)
	lift=lerpf(lift,h,k)
	if afloat:
		var attitude:=forward_basis*Basis(Vector3.RIGHT,trim)*Basis(Vector3.BACK,heel)
		transform=Transform3D(attitude,moving+Vector3.UP*lift)
	if model_key=="rescue_boat":
		sea.swell.set_shader_parameter("hull",Vector4(position.x,position.z,cos(heading),sin(heading)))
		sea.swell.set_shader_parameter("throttle",clampf(speed*.125,0.,1.))
	for binding in moorings:
		var a0:Vector3=binding[1]
		var a1:Vector3=transform*binding[2]
		binding[0].endpoints(a0,a1,maxf(.07,binding[3]+lift*.43),Vector3(.012,0,.019))
