extends Node3D
## Camera A–04. Local X is the old handling lane, +Z the checkpoint side.
## No input, clocks or effects are started here. Pose, light and camera can
## be evaluated at any film time including a backwards seek or stopped frame.

const PATH:="res://assets/convoyer/"
const STRUCTURE:="res://assets/structure/"
const Steel=preload("res://assets/convoyer/steel.gdshader")
const Oilskin=preload("res://assets/convoyer/oilskin.gdshader")
const Mask=preload("res://assets/convoyer/faceplate.gdshader")
const Deck=preload("res://assets/convoyer/deck.gdshader")
const Grain=preload("res://assets/machines/brine.png")
const Letters=preload("res://assets/convoyer/transit.png")
const OldSuit=preload("res://assets/equipment/prop_trainer.glb")
const Davits=preload("res://assets/convoyer/davits.gd")
const Duty=preload("res://assets/convoyer/overseer.gd")
const CUTS:=[.0,2.19,3.962,5.063,6.432,7.95,9.941,11.094,12.873,14.592,16.918,17.986,19.72,21.462,23.776,26.4]
const READS:=[3.40,4.60,5.80,7.00,8.20,9.40]
const PITCH:=.822
const SPEED:=PITCH/1.2
const BEAM_X:=-.596
const SLOT:=Vector3(.113,1.248,.116)
const SLOT_PIVOT:=1.986
const DRIVE:=1.24
const RACK_Y:=2.408
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const CHIEF:=Vector3(-.118,.0,1.212)
const GATE_X:=5.8
const BIAS:=[-.078,.064,.023,-.107,.081,-.028]
const DYE:=[.941,1.054,.862,.974,1.022,.915]
const GLOW:={"SK_Opal":"bcdfec","SK_Sodium":"ff9b40","SK_Starboard":"59ef89","SK_Port":"ff3922","SK_Aviation":"ff4419"}

var _built:=false
var _last_quality:=-1
var _env:=Environment.new()
var _film:=CameraAttributesPractical.new()
var _finish:ShaderMaterial
var _shield:ShaderMaterial
var _rigs:={}
var _lane:={}
var _coats:={}
var _kits:Array[Node3D]=[]
var _caps:Array[ShaderMaterial]=[]
var _fabric:Array[Array]=[]
var _gates:Array[Node3D]=[]
var _dutyman
var _detail:Node3D
var _upper:MeshInstance3D
var _van:Node3D
var _rotor:Node3D
var _body:Node3D
var _bay:=Davits.new()
var _key:SpotLight3D
var _fill:SpotLight3D
var _port:SpotLight3D
var _reader:OmniLight3D
var _routing:OmniLight3D
var _sidelight:OmniLight3D
var _nose:OmniLight3D
var _rear:OmniLight3D
var _status:OmniLight3D
var _installed:=false
var _placement:=Transform3D.IDENTITY

func duration()->float:
	return CUTS.back()

func setup()->void:
	if _built:return
	_built=true
	_finish=_sprites()
	_shield=ShaderMaterial.new()
	_shield.shader=Mask
	_shield.set_shader_parameter("grain",Grain)
	_dock()
	_mount("checkpoint",self)
	_van=_mount("wh12",self)
	_cargo()
	_dutyman=Duty.new()
	_dutyman.name="Holt"
	add_child(_dutyman)
	_dutyman.setup("holt")
	_dutyman.position=CHIEF
	_upper=_dutyman.find_child("HoltHull",true,false)
	_detail=_mount("officer",self)
	_lighting()
	pose(.0)

func _sprites()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Steel
	mat.set_shader_parameter("grain",Grain)
	mat.set_shader_parameter("atlas",Letters)
	return mat

func _mount(key:String,parent:Node3D,mat:Material=null)->Node3D:
	var module:Node3D=(load(PATH+key+".glb") as PackedScene).instantiate()
	module.name=key.to_pascal_case()
	parent.add_child(module)
	for item in module.find_children("*","MeshInstance3D",true,false):
		item.material_override=mat if mat!=null else _finish
		item.lod_bias=8.
		item.extra_cull_margin=.39
	var sk:Skeleton3D=module.find_children("*","Skeleton3D",true,false)[0]
	var axis:=sk.get_bone_global_rest(0).basis
	var back:=axis.inverse()
	for i in range(1,sk.get_bone_count()):
		_rigs[str(sk.get_bone_name(i))]=[sk,i,axis,back,sk.get_bone_rest(i).origin]
	return module

func _joint(key:String,rotation_basis:=Basis.IDENTITY,offset:=Vector3.ZERO)->void:
	var rig:Array=_rigs[key]
	var sk:Skeleton3D=rig[0]
	var axis:Basis=rig[2]
	var back:Basis=rig[3]
	sk.set_bone_pose_rotation(rig[1],(back*rotation_basis*axis).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_position(rig[1],rig[4]+back*offset)

func _surface(src:BaseMaterial3D,shader:Shader,dye:=1.)->ShaderMaterial:
	var skin:=ShaderMaterial.new()
	skin.shader=shader
	skin.set_shader_parameter("dye",src.albedo_texture)
	skin.set_shader_parameter("weave",src.normal_texture)
	var orm:=src.roughness_texture if src.roughness_texture!=null else src.metallic_texture
	skin.set_shader_parameter("finish",orm)
	skin.set_shader_parameter("tex",Vector4(src.roughness,src.metallic,src.normal_scale,dye))
	if shader==Deck:skin.set_shader_parameter("grain",Grain)
	return skin

func _shipyard(model:String,here:Vector3,yaw:=.0,size:=Vector3.ONE)->Node3D:
	var unit:Node3D=(load(STRUCTURE+model+".glb") as PackedScene).instantiate()
	_body.add_child(unit)
	unit.transform=Transform3D(Basis(U,yaw)*Basis.from_scale(size),here)
	for item in unit.find_children("*","MeshInstance3D",true,false):
		for j in item.mesh.get_surface_count():
			var src:BaseMaterial3D=item.mesh.surface_get_material(j)
			if not src:continue
			var key:=src.resource_name
			if model=="floor_drain":
				if not _lane.has(key):_lane[key]=_surface(src,Deck)
				item.set_surface_override_material(j,_lane[key])
			elif GLOW.has(key):
				if not _coats.has(key):
					var bulb:StandardMaterial3D=src.duplicate()
					bulb.emission_enabled=true
					bulb.emission=Color(GLOW[key])
					bulb.emission_energy_multiplier=2.03 if key=="SK_Opal" else 2.49
					_coats[key]=bulb
				item.set_surface_override_material(j,_coats[key])
	return unit

func _dock()->void:
	_body=Node3D.new()
	_body.name="WetTransfer"
	add_child(_body)
	# Station floor grid and the two pressure partitions.
	var i:=0
	for x in [-14.,-10.,-6.,-2.,2.,6.,10.,14.]:
		var length:=1. if i<7 else .478
		for side in [-1,1]:
			var off:float=x-(1.-length)*2.
			_shipyard("floor_drain",Vector3(off,.0,1.602*side),PI*.5,Vector3(.801,1.,length))
			if x<7.:
				var module:="ceiling_pipe" if side>0 or i%2==0 else "ceiling_cable"
				_shipyard(module,Vector3(x,4.,1.6*side),PI*.5,Vector3(.8,1.,1.))
				module=["wall","wall_hvac","wall_pipe","wall_rib","wall_pipe","wall"][i]
				if side>0:module="wall_rib" if i%2==0 else "wall"
				_shipyard(module,Vector3(x,.0,3.202*side),PI if side>0 else .0)
		i+=1
	for z in [-1.602,1.602]:
		_shipyard("wall_rib",Vector3(-15.995,.0,z),PI*.5,Vector3(.81,1.,1.))
	_shipyard("door_frame",Vector3(GATE_X,.0,.0),-PI*.5)
	for side in [-1,1]:
		_gates.append(_shipyard("door_leaf",Vector3(GATE_X,.0,side*.60),-PI*.5))
		_shipyard("railing",Vector3(9.952,.0,side*3.063))
		_shipyard("railing",Vector3(13.063,.0,side*3.063),.0,Vector3(.558,1.,1.))
		_shipyard("davit_arm",Vector3(12.493,.0,side*2.196),PI*.5)
		_shipyard("mooring_bitts",Vector3(10.365,.0,side*2.329))
		_shipyard("bulkhead_amber",Vector3(5.176,1.884,2.982*side),PI if side>0 else .0)
		_shipyard("tire_fender",Vector3(13.912,.0,1.601*side),PI*.5,Vector3(.793,1.,1.))
	_bay.name="DavitDeck"
	_body.add_child(_bay)
	_bay.setup(_shipyard("rescue_boat",Vector3(16.989,-1.164,-.118)))
	_shipyard("lifering_case",Vector3(2.074,1.424,2.974),PI)
	_shipyard("lifering_case",Vector3(-7.516,1.591,-2.916))
	_shipyard("drift_crate",Vector3(-1.46,.132,-2.51),.098,Vector3(.749,.94,.769))
	_shipyard("drift_crate",Vector3(-.16,.13,-2.536),-.119,Vector3(.706,.811,.746))
	var fan:=Vector3(-2.716,2.301,3.028)
	_shipyard("fan_case",fan,PI)
	_rotor=_shipyard("fan_rotor",fan,PI)
	for x in [-9.473,-5.821,-1.313,3.674]:
		_shipyard("bulkhead_lamp",Vector3(x,2.503,2.971),PI)

func _cargo()->void:
	for index in 6:
		var hook:=Node3D.new()
		hook.name="Sling%02d"%(index+1)
		hook.position=Vector3(PITCH*(2.5-index),RACK_Y,.0)
		_van.add_child(hook)
		_kits.append(hook)
		var mat:=_sprites()
		_caps.append(mat)
		var hanger:=_mount("yoke",hook,mat)
		hanger.position=-U*SLOT_PIVOT
		var garment:Node3D=OldSuit.instantiate()
		hook.add_child(garment)
		garment.transform=Transform3D(Basis(Vector3.DOWN,Z,Vector3.LEFT),Vector3(.0,.876368-SLOT_PIVOT,-.144))
		var dress:Array=[]
		for item in garment.find_children("*","MeshInstance3D",true,false):
			# The garment on the wash table was inspected from inside. The
			# travelling one is zipped and its identification flap faces in.
			match str(item.name):
				"HeadBallast","TurnedCollar":
					item.visible=false
				"DemoVisor":
					item.material_override=_shield
					item.lod_bias=4.
				"DrillSuit":
					item.lod_bias=1.8
					item.extra_cull_margin=.043
					for j in item.mesh.get_surface_count():
						var src:BaseMaterial3D=item.mesh.surface_get_material(j)
						var skin:=_surface(src,Oilskin,DYE[index])
						dress.append(skin)
						item.set_surface_override_material(j,skin)
		_fabric.append(dress)

func _spot(point:Vector3,aim:Vector3,tint:Color,strength:float,radius:float,angle:float)->SpotLight3D:
	var lamp:=SpotLight3D.new()
	add_child(lamp)
	lamp.transform=Transform3D(Basis.looking_at(aim-point,U),point)
	lamp.light_color=tint
	lamp.light_energy=strength
	lamp.light_specular=.723
	lamp.spot_angle_attenuation=.682
	lamp.spot_angle=angle
	lamp.spot_attenuation=1.23
	lamp.spot_range=radius
	lamp.shadow_bias=.024
	lamp.shadow_normal_bias=.386
	lamp.shadow_blur=1.27
	lamp.shadow_opacity=.788
	lamp.light_size=.047
	return lamp

func _omni(p:Vector3,tint:Color,power:float,radius:float,falloff:=1.0)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.light_color=tint
	light.light_energy=power
	light.omni_range=radius
	light.omni_attenuation=falloff
	light.light_specular=.587
	light.position=p
	add_child(light)
	return light

func _lighting()->void:
	_env.background_mode=Environment.BG_COLOR
	_env.background_color=Color("284257")
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color=Color("abcade")
	_env.ambient_light_energy=.479 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else .237
	_env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	_env.tonemap_mode=Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure=1.129
	_env.tonemap_white=6.14
	_env.glow_enabled=true
	_env.glow_intensity=.386
	_env.glow_strength=.882
	_env.glow_bloom=.019
	_env.glow_hdr_threshold=1.19
	_env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	_env.ssao_radius=.36
	_env.ssao_intensity=1.386
	_env.ssao_power=1.189
	_env.ssao_detail=.776
	_env.ssao_light_affect=.32
	_env.ssao_ao_channel_affect=.118
	_env.ssao_horizon=.043
	_env.ssao_sharpness=.842
	_env.fog_enabled=true
	_env.fog_density=.021
	_env.fog_light_color=Color("80a6b8")
	_env.fog_light_energy=.317
	_env.fog_sky_affect=.526
	_env.adjustment_enabled=true
	_env.adjustment_contrast=1.034
	_env.adjustment_saturation=.91
	_key=_spot(Vector3(-1.776,3.281,2.729),Vector3(-.341,1.348,.0),Color("c7edf4"),5.161,7.98,57.)
	_fill=_spot(Vector3(.725,3.271,-2.665),Vector3(-.175,1.39,.33),Color("ffcca0"),4.778,7.68,58.)
	_port=_spot(Vector3(5.104,3.474,2.341),Vector3(3.16,1.36,.17),Color("b0e4f3"),4.743,7.88,52.)
	_spot(Vector3(-6.892,3.187,2.464),Vector3(-4.214,1.148,.0),Color("a9dfed"),3.376,8.69,62.)
	_spot(Vector3(10.776,5.644,-2.534),Vector3(10.11,.47,.56),Color("bbe9ff"),6.826,12.84,53.)
	_spot(Vector3(11.628,4.742,1.971),Vector3(14.18,1.76,.0),Color("ffcc81"),5.296,9.616,62.)
	_omni(Vector3(-7.711,2.356,-2.281),Color("fb9e52"),1.236,4.811)
	_omni(Vector3(.461,1.981,1.271),Color("ffce92"),.349,2.571)
	_omni(Vector3(-.259,1.448,1.073),Color("b4dcdf"),.153,1.197,1.31)
	_omni(Vector3(-3.572,2.337,-1.89),Color("86cfe8"),1.398,4.672)
	_omni(Vector3(3.837,2.114,-1.32),Color("ff9345"),1.01,3.37)
	_omni(Vector3(9.27,.857,1.98),Color("8bd4ff"),1.552,6.384)
	_omni(Vector3(12.749,1.056,-1.467),Color("ff8c42"),1.834,6.036)
	_reader=_omni(Vector3(BEAM_X,1.699,.397),Color("40ffdb"),.0,.871,1.46)
	_sidelight=_omni(Vector3(BEAM_X,1.831,.817),Color("5cefff"),.0,.924,1.28)
	_routing=_omni(Vector3(.069,1.33,.744),Color("9be55b"),.0,.212,1.213)
	_status=_omni(Vector3(5.166,2.39,1.037),Color("ff7a28"),.0,2.713)
	_nose=_omni(Vector3.ZERO,Color("e6fdff"),1.038,1.921)
	_rear=_omni(Vector3.ZERO,Color("ff621f"),.663,1.361)

func _quality(value:int)->void:
	if _last_quality==value:return
	_last_quality=value
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	_env.ssao_enabled=value>1 and forward
	_env.ssr_enabled=value>1 and forward
	_key.shadow_enabled=value>0
	_fill.shadow_enabled=value>0
	_port.shadow_enabled=value>1

func _wear()->void:
	var at:=global_transform if is_inside_tree() else transform
	if _installed and at.is_equal_approx(_placement):return
	_installed=true
	_placement=at
	var room:=at.affine_inverse()
	for mat in _lane.values():mat.set_shader_parameter("station",room)
	_shield.set_shader_parameter("station",room)

# Integrated cubic speed profile, including the straight section beyond it.
func _run_out(delta:float,interval:float)->float:
	var u:=clampf(delta/interval,.0,1.)
	return interval*(u*u*u-.5*u*u*u*u)+maxf(.0,delta-interval)

func travel(t:float)->float:
	var initial:=BEAM_X-SLOT.x-PITCH*2.5
	var coast:=t-READS[0]-_run_out(t-9.52,1.08)
	return initial+SPEED*coast+DRIVE*_run_out(t-19.80,1.14)

func tag_count(t:float)->int:
	var count:=0
	for read in READS:
		if t>=read:count+=1
	return count

func gate_open(t:float)->float:
	return smoothstep(17.80,19.42,t)

func _highlight(delta:float)->float:
	if delta<-.026 or delta>.38:return .0
	return smoothstep(-.026,.013,delta)*exp(-8.13*maxf(delta,.0))

func _lag(t:float,start:float,omega:float)->float:
	var age:=t-start
	if age<=.0:return .0
	var attack:=smoothstep(.0,.54,age)
	return attack*sin(age*omega)*exp(-1.073*age)

func pose(seconds:float)->void:
	if not _built:setup()
	_wear()
	var t:=clampf(seconds,.0,duration())
	var gate:=gate_open(t)
	var select:=smoothstep(17.516,17.566,t)
	var motion:=1.-smoothstep(9.52,10.60,t)+smoothstep(19.80,20.94,t)
	var count:=tag_count(t)
	var x:=travel(t)
	_van.position=Vector3(x,.0,.0)
	var spin:=Basis(Z,-(x-travel(.0))/.154)
	for axle in 3:
		_joint("Tyre%dA"%axle,spin)
		_joint("Tyre%dB"%axle,spin)
	_bay.visible=t>17.73
	_bay.pose(t)
	_rotor.basis=Basis(U,PI)*Basis(Z,-7.749*t)
	var pulse:=.0
	var tick:=pow(maxf(.0,.5+.5*cos(t*TAU*1.432)),4.6)
	var beacon:=.103+.817*tick*(.234+.766*motion)+.269*(1.-motion)*select
	for i in 6:
		var edge:=_highlight(t-READS[i])
		pulse=maxf(pulse,edge)
		_caps[i].set_shader_parameter("relay",Vector4(edge+.086*float(i<count),beacon,select,count))
		var k:=2.17*i
		var steady:=sin(k+2.19*t)+.36*cos(.73*k-3.931*t)
		var damping:=_lag(t,9.478,3.145+.073*i)-1.663*_lag(t,19.762,3.144+.073*i)
		var pendulum:=damping*.061
		var yaw:float=BIAS[i]+.012*sin(1.725*t+k)+.045*damping*sin(k+.3)
		var roll:=pendulum+.0021*steady*motion
		# Beam passage is constrained by the tag's leading side, to within
		# a millimetre of the optical centre at all six preloaded read times.
		var pass_gate:=1.-smoothstep(.0,.723,absf(t-READS[i]))
		var rocker:=-.0062+.0085*sin(k-.23)*steady*(.21+.79*motion)
		var d:=SLOT-U*SLOT_PIVOT
		var a:=cos(yaw)*d.x+sin(yaw)*sin(rocker)*d.y
		var b:=-cos(yaw)*d.y+sin(yaw)*sin(rocker)*d.x
		var c:=sin(yaw)*cos(rocker)*d.z
		var alignment:=asin((d.x-c)/sqrt(a*a+b*b))-atan2(a,b)
		roll=lerpf(roll,alignment,pass_gate)
		_kits[i].basis=Basis.from_euler(Vector3(rocker,yaw,roll))
		var shift:=.056*damping
		var swing:=.0082*motion+.00153
		var delay:=Vector4(shift+.457*swing*sin(t*4.772+k),-.438*shift+swing*cos(t*3.394+.61*k),
				-.613*shift+swing*sin(2.93*t+k),.342*shift+swing*cos(2.57*t+k))
		delay+=Vector4(.012*cos(k),-.018*sin(k+.939),.026*sin(k-.214),-.021*cos(k+.876))
		for material in _fabric[i]:material.set_shader_parameter("lag",delay)
	_dutyman.replay(t)
	# The switch insert uses the close-up glove sewn over the same solved
	# wrist datum. Keep the full actor in the key light's occlusion pass.
	var insert:=shot_at(t)==10
	_detail.visible=insert
	_detail.transform=_dutyman.transform*_dutyman.joint_frame("Hand1")
	if _upper:
		_upper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if insert else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_joint("Select03",Basis.IDENTITY,-Z*.008*_dutyman.press_fraction())
	for i in 2:_gates[i].position.z=(i*2-1)*(.60+1.24*gate)
	_finish.set_shader_parameter("relay",Vector4(pulse,beacon,select,count))
	_shield.set_shader_parameter("light",Vector2(pulse,select))
	for material in _lane.values():
		material.set_shader_parameter("track",Vector4(x,beacon,pulse,select))
	_reader.light_energy=.018+.198*pulse
	_sidelight.light_energy=.012+.397*pulse
	_routing.light_energy=.017*select
	_status.light_color=Color("ff7925").lerp(Color("46e793"),select)
	_status.light_energy=.123+(.746-.416*select)*beacon+.494*select
	_nose.position=Vector3(x+2.736,.288,.0)
	_nose.light_energy=.631+.566*motion
	_rear.position=Vector3(x-2.736,.322,.0)
	_rear.light_energy=.184+.643*beacon+.215*(1.-motion)
	_port.light_energy=4.829-.839*gate

func shot_at(seconds:float)->int:
	for i in CUTS.size()-1:
		if seconds<CUTS[i+1]:return i
	return CUTS.size()-2

func _take(seconds:float)->Array:
	var i:=shot_at(seconds)
	var t:=clampf(seconds,.0,duration())
	var u:=clampf((t-CUTS[i])/(CUTS[i+1]-CUTS[i]),.0,1.)
	var ease:=smoothstep(.0,1.,u)
	var x:=travel(t)
	var eye:=Vector3.ZERO
	var at:=Vector3.ZERO
	var width:=.86
	var focus:=.0
	var blur:=.043
	var turn:=.0
	var handheld:=.0
	match i:
		0:
			eye=Vector3(3.687,3.317,2.806)
			at=Vector3(-2.471,1.261,.0)
			width=8.371
			blur=.0
			turn=-.014
		1:
			eye=Vector3(-.869,.31,1.459)
			at=Vector3(-1.481+.119*u,.288,.322)
			width=1.361
			blur=.08
			turn=.025
		2:
			eye=Vector3(-.401,1.602,1.003)
			at=Vector3(-.081,1.472+.017*u,.666)
			width=.682-.082*u
			blur=.132
		3:
			# Three passes the detector. The lens is on the rack side of
			# the reader, just above the registration plane.
			eye=Vector3(-.327,1.772,.459)
			at=Vector3(x+.411+.107,1.681,.089)
			width=.661-.174*ease
			blur=.073
			turn=.011
		4:
			eye=Vector3(-1.39,2.744,.346)
			at=Vector3(-.171,1.536,.981)
			width=2.186
			turn=.012
			blur=.0
		5:
			eye=Vector3(-.464,1.657,.976)
			at=Vector3(-.123+.066*u,1.503,.669)
			width=.458-.139*u
			blur=.086
			turn=-.016
		6:
			eye=Vector3(-.937,1.762,.889)
			at=Vector3(-.154,1.527+.019*u,1.014)
			width=1.481-.061*u
			blur=.067
		7:
			# Fixed overhead view. The six yellow numbers remain countable.
			eye=Vector3(1.682,3.214,2.816)
			at=Vector3(1.739,1.632,.0)
			width=6.461
			blur=.0
			turn=.006
		8:
			eye=Vector3(-.452+.176*u,2.023-.131*u,.507)
			at=Vector3(-.275+.089*ease,2.032-.286*ease,.079)
			width=.875-.124*u
			blur=.064
			handheld=.00037
		9:
			eye=Vector3(.854+.054*u,1.784-.052*u,.846-.055*u)
			at=Vector3(-.083+.052*ease,1.466+.108*ease,1.054+.058*ease)
			width=1.657-.554*ease
			blur=.089
			handheld=.00057
		10:
			eye=Vector3(-.199+.021*u,1.432,.955)
			at=Vector3(.031,1.35,.685)
			width=.472-.037*u
			blur=.079
			turn=.019
		11:
			eye=Vector3(1.339,3.219,1.879)
			at=Vector3(5.694,2.473-.234*ease,-.183)
			width=6.212+.439*u
			blur=.014
		12:
			eye=Vector3(3.367,.861,1.377)
			at=Vector3(3.333+.34*u,.407,.272)
			width=2.242+.244*u
			turn=.033
			blur=.064
		13:
			eye=Vector3(-.584,2.851,2.766)
			at=Vector3(4.261+.951*u,1.687,.011)
			width=7.039
			blur=.0
			turn=-.011
		14:
			eye=Vector3(5.467,2.846,-.979)
			at=Vector3(10.276+.674*u,1.492,.196)
			width=7.027+.354*u
			blur=.021
	if handheld>.0:
		eye+=handheld*Vector3(sin(5.6*t),sin(2.84*t),cos(6.7*t))
		at+=handheld*Vector3(sin(3.14*t),cos(3.726*t),sin(2.7*t))
	var aim:=Basis.looking_at(at-eye,U)*Basis(Z,turn)
	var distance:=eye.distance_to(at)
	return [Transform3D(aim,eye),focus if focus>.0 else distance,width,distance,blur]

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not _built:setup()
	_quality(quality)
	var take:=_take(seconds)
	var ratio:=2.29
	if lens.is_inside_tree():
		var size:=lens.get_viewport().get_visible_rect().size
		ratio=size.x/maxf(size.y,1.)
	lens.global_transform=global_transform*take[0]
	lens.projection=Camera3D.PROJECTION_PERSPECTIVE
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.near=.0041
	lens.far=107.
	lens.fov=rad_to_deg(2.*atan(take[2]/(2.*take[3]*ratio)))
	if lens.environment!=_env:lens.environment=_env
	if lens.attributes!=_film:lens.attributes=_film
	var z:float=take[1]
	var dof:bool=quality>0 and take[4]>.0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	_film.dof_blur_near_enabled=dof
	_film.dof_blur_far_enabled=dof
	_film.dof_blur_near_distance=z*.857
	_film.dof_blur_near_transition=z*.542
	_film.dof_blur_far_distance=z*1.147
	_film.dof_blur_far_transition=z*.736
	_film.dof_blur_amount=take[4]
