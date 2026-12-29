extends "res://assets/machines/rig.gd"
## H42 tethered intervention vehicle. All contacts and camera transforms use
## local metres. +Z points ahead, +X is camera left. Caller owns pose clock,
## collision, mission state and the vehicle transform. Four assembly options
## share the same controller. No node outside the assembly is ever moved.
const LABELS=preload("res://assets/machines/twin_ids.png")
const TYPES:={"twin_rov":1.,"wetmate":1.,"line_clamp":1.,"recovery":1.}
const LEFT:=0
const RIGHT:=1
const JAW_MAX:=.15
const GRAB_DIAMETER:=.046
const LINE_DIAMETER:=.037
const HANDLE_DIAMETER:=.038
const PROBE_STROKE:=.45
const TOOL_REACH:=.205
const BELL_MOUNT:=Vector3(0.,1.243,-1.604)
const SERVICE_FACE:=Vector3(.0,.228,-.288)
const FULL_EXTENSION:=Vector3(.0,.166,1.309)
const CORE_BOX:=Vector3(1.236,.796,1.79)
const CORE_CENTER:=Vector3(.0,.398,.119)
const LINE_TIME:=1.23
const CARGO_PIN:=Vector3(.0,.22,.0)
const CLAMP_CENTER:=Vector3(.0,.176,.0)
const CUT_LOCATION:=Vector3(-.162,.213,1.377)
const LIFT_DATUM:=Vector3(0.,1.245,-.119)
const DURATIONS:={"launch":4.65,"inspect":2.67,"grab":2.65,"release":1.72,"cut":2.36,"dock":3.94,"undock":3.21,"lower":3.47,"recover":4.17}
const CUT_CONTACT:=.684
const GRAB_CONTACT:=.599
const LATCH_CONTACT:=.871
const JAW_RELEASE:=.741
var _ready_assembly:=false
var _spotlights:Array[SpotLight3D]=[]
var _dots:Array[SpotLight3D]=[]
var _rotations:=PackedFloat32Array()
var _rpm:=PackedFloat32Array()
var _levels:=PackedFloat32Array()
var _input:=Vector3.ZERO
var _engine_last:=-1.
var _lamp_level:=.0
var _latched:=.0
var _stroke:=.0
var _shackle:=.0
var _lid:=.0
var _tool_goal:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var _tether_mesh:ImmediateMesh
var _tether:MeshInstance3D
var _cord:StandardMaterial3D
var _lead_end:=Vector3.ZERO
var _pilot_velocity:=Vector3.ZERO
var _turn_speed:=.0
var _helm:=.0
var _manual:=false

func equipment_types()->Dictionary:
	return TYPES

func setup(machine_kind:String="twin_rov")->void:
	_ready_assembly=false
	_spotlights.clear()
	_dots.clear()
	_input=Vector3.ZERO
	_engine_last=-1.
	_tether=null
	_tether_mesh=null
	_cord=null
	_latched=.0
	_stroke=.0
	_shackle=.0
	_lid=.0
	reset_pilot()
	_rotations.resize(6)
	_rpm.resize(6)
	_levels.resize(6)
	_rotations.fill(.0)
	_rpm.fill(.0)
	_levels.fill(.0)
	super.setup(machine_kind)
	if not _skeleton:return
	_metal.set_shader_parameter("cast_labels",LABELS)
	if kind=="twin_rov":
		for i in 2:_make_light(i)
	_ready_assembly=true
	pose("idle",0.,0.,0.)

func _make_light(index:int)->void:
	var beam:=SpotLight3D.new()
	beam.name="Flood"+str(index)
	beam.light_color=Color("d2eeff") if index==0 else Color("b6ddff")
	beam.shadow_enabled=false
	beam.spot_range=9.4
	beam.spot_angle=34.
	beam.spot_angle_attenuation=1.094
	beam.spot_attenuation=1.212
	beam.light_specular=.249
	beam.light_size=.054
	beam.position=Vector3(.327*(1.-2.*index),.425,.61)
	_model.add_child(beam)
	_spotlights.append(beam)
	var dot:=SpotLight3D.new()
	dot.name="Range"+str(index)
	dot.light_color=Color("1aff8c")
	dot.spot_range=5.51
	dot.spot_angle=.768
	dot.spot_angle_attenuation=1.223
	dot.spot_attenuation=1.052
	dot.light_specular=.131
	dot.light_size=.005
	dot.light_volumetric_fog_energy=.379
	dot.shadow_enabled=false
	_model.add_child(dot)
	_dots.append(dot)

func laser_transform(index:int)->Transform3D:
	return _frame("Laser"+str(clampi(index,0,1)))

func _scan_head(energy:float,dip:float)->void:
	for i in 2:
		_bone("Scanner"+str(i),Basis(R,clampf(dip,-.205,.731)))
		var dot:=_dots[i]
		dot.visible=energy>.001
		if dot.visible:
			var marker:=laser_transform(i)
			dot.transform=Transform3D(Basis.looking_at(marker.basis.z,U),marker.origin)
			dot.light_energy=energy*19.7

func set_lights(level:float,focus:=Vector3(.0,.09,2.73))->void:
	_lamp_level=clampf(level,.0,3.)
	for lamp in _spotlights:
		lamp.visible=_lamp_level>.004
		lamp.light_energy=_lamp_level*1.69
		var aim:Vector3=focus-lamp.position
		aim.z=maxf(.43,aim.z)
		lamp.basis=Basis.looking_at(aim.normalized(),U)

func lamp_power()->float:
	return _lamp_level

func _signal(value:float,active:bool,scan:float=.0)->void:
	var pulse:=.5+.5*sin(_time*5.885)
	var on:=Vector3(.014,.855,.418) if active else Vector3(1.,.266,.007)
	_metal.set_shader_parameter("status_color",on)
	_metal.set_shader_parameter("optic_color",Vector3(.014,.886,.337)*scan)
	_metal.set_shader_parameter("power",Vector4(value,pulse,scan,.0))

func _pose_attachment(options:Dictionary)->void:
	if not _ready_assembly:return
	match kind:
		"twin_rov":_intervention(options)
		"wetmate":_port_assembly(options)
		"recovery":
			var unlock:=smoothstep(.41,GRAB_CONTACT,_phase) if _state=="grab" else (1.-smoothstep(.37,.66,_phase) if _state=="release" else float(_state=="carry"))
			_lid=clampf(options.get("unlock",unlock),.0,1.)
			_bone("Cam",Basis(U,PI*.5*_lid))
			_signal(options.get("power",.9),_lid>.98)
		"line_clamp":
			var open:=_phase if _state=="open" else (1.-_phase if _state=="close" else _lid)
			_lid=clampf(options.get("open",open),.0,1.)
			_bone("Toggle",Basis(R,-1.745*smoothstep(.0,.347,_lid)))
			_bone("Bayonet",Basis(R,1.86*smoothstep(.329,.997,_lid)))
			_signal(options.get("power",1.),_lid<.001)

func _port_assembly(options:Dictionary)->void:
	var p:=_dock_phase(options)
	_latched=smoothstep(LATCH_CONTACT,.983,p)
	_lid=smoothstep(.064,.387,p)
	for i in 2:
		var sign_x:=float(1-2*i)
		_bone("Slide"+str(i),Basis.IDENTITY,-R*sign_x*.018*_latched)
		_bone("Seal"+str(i),Basis.IDENTITY,R*sign_x*.096*smoothstep(.0,.632,_lid)+B*.15*smoothstep(.634,1.,_lid))
	_signal(options.get("power",1.),_latched>.93)

func _dock_phase(options:Dictionary)->float:
	var contact:=_phase if _state=="dock" else (1.-_phase if _state=="undock" else float(_state=="docked"))
	return clampf(options.get("dock",contact),.0,1.)

func latch_fraction()->float:
	return _latched

func opened()->float:
	return _lid

func _frame(key:String)->Transform3D:
	var frame:=_skeleton.get_bone_global_pose(_mounts[key])
	frame.basis=frame.basis*_back
	return frame

func cable_anchor()->Vector3:
	return anchor("Lead") if kind=="twin_rov" else Vector3.ZERO

func lift_anchor()->Vector3:
	return anchor("Lift")

func cable_end()->Vector3:
	return _lead_end

func grip_transform(arm:int=0)->Transform3D:
	return _frame("Grip"+str(clampi(arm,0,1)))

func grip_gap(arm:int=0)->float:
	var name0:="Pad"+str(clampi(arm,0,1))
	return anchor(name0+"L").distance_to(anchor(name0+"R"))

func grip_error(arm:int=0)->float:
	return grip_transform(arm).origin.distance_to(_tool_goal[clampi(arm,0,1)])

static func pickup_transform(pickup:=Vector3(.167,.22,1.407),arm:int=0)->Transform3D:
	var side:=1. if arm==0 else -1.
	var yaw:=Basis(U,atan2(pickup.x-side*.247,pickup.z-.647))
	return Transform3D(yaw,pickup-yaw*CARGO_PIN)

func payload_transform(arm:int=0)->Transform3D:
	var tf:=grip_transform(arm)
	var dir:=tf.basis.z
	var yaw:=Basis(U,atan2(dir.x,dir.z))
	return Transform3D(yaw,tf.origin-yaw*CARGO_PIN)

func probe_tip()->Vector3:
	return grip_transform(0).origin if kind=="twin_rov" else muzzle()

static func cut_progress(phase:float)->float:
	return clampf((phase-CUT_CONTACT)*DURATIONS.cut/LINE_TIME,.0,1.)

static func line_settings()->Dictionary:
	return {"straight":true,"up":Vector3.DOWN,"drift":.0}

static func line_transform(center:Vector3=CUT_LOCATION)->Transform3D:
	return Transform3D(Basis.IDENTITY,center-U*.047)

func dock_transform()->Transform3D:
	if kind=="wetmate":return _frame("Port")
	return _frame("DockHead")

static func port_on_bell()->Transform3D:
	return Transform3D(Basis.IDENTITY,BELL_MOUNT)

## Vehicle origin in B6 local space. The dock clip uses the same phase
## for arms, release gate, mating head and physical approach.
static func pose_at_bell(phase:float=1.,approach:float=.84)->Transform3D:
	var retreat:=approach*(1.-smoothstep(.0,.457,phase))
	return Transform3D(Basis.IDENTITY,BELL_MOUNT+SERVICE_FACE-FULL_EXTENSION-B*retreat)

## A local-space two-link solution with a vertical-axis slew ring, separate
## pitch bearings, wrist flexion and a free axial roll. Clamp before acos.
func place_arm(arm:int,target:Vector3,gap:float,pitch:float=.0,roll:float=.0)->void:
	if kind!="twin_rov" or not _ready_assembly:return
	var index:=clampi(arm,0,1)
	var key:=str(index)
	var pivot:Vector3=_at["Boom"+key]
	var upper:Vector3=_at["Elbow"+key]-pivot
	var lower:Vector3=_at["Wrist"+key]-_at["Elbow"+key]
	var h:=upper.length()
	var k:=lower.length()
	_tool_goal[index]=target
	pitch=clampf(pitch,-1.19,.82)
	var yaw:=clampf(atan2(target.x-pivot.x,maxf(.06,target.z-pivot.z)),-.79,.79)
	var turret:=Basis(U,yaw)
	var axis:=turret*Basis(R,-pitch)
	var wrist:=target-axis.z*TOOL_REACH
	var rise:=wrist.y-pivot.y
	var forward:=maxf(.181,(wrist-pivot).dot(turret.z))
	var elevation:=atan2(rise,forward)
	var length:=clampf(Vector2(rise,forward).length(),.324,h+k-.0008)
	var alpha:=elevation+acos(clampf((length*length+h*h-k*k)/(2.*h*length),-1.,1.))
	var beta:=elevation-acos(clampf((length*length+k*k-h*h)/(2.*k*length),-1.,1.))
	var a:=atan2(upper.y,upper.z)-alpha
	var b:=atan2(lower.y,lower.z)-beta
	_bone("Turn"+key,turret)
	_bone("Boom"+key,Basis(R,a))
	_bone("Elbow"+key,Basis(R,b-a))
	_bone("Wrist"+key,Basis(R,-pitch-b))
	_bone("Roll"+key,Basis(B,roll))
	var shift:=R*(clampf(gap,.0,JAW_MAX)*.5-.025)
	_bone("Jaw"+key+"L",Basis.IDENTITY,-shift)
	_bone("Jaw"+key+"R",Basis.IDENTITY,shift)
	_drive_servo(index)

func _actuate(arm:int,options:Dictionary,dock:float)->void:
	var left:=arm==0
	var prefix:="left_" if left else "right_"
	var side:=1. if left else -1.
	var t:=_phase
	var goal:=Vector3(.243*side,.168,1.235)
	var pitch:=-.16
	var roll:=.0
	var gap:=.033
	match _state:
		"move","launch","lower","recover":
			goal=Vector3(.246*side,.151,1.225)
			pitch=-.065
			gap=.012
		"inspect","scan":
			var f:=smoothstep(.0,.584,t)*(1.-smoothstep(.733,1.,t))
			goal=goal.lerp(Vector3(.263*side,.142,1.383),f)
			roll=.135*side*f
			gap+=f*.048
		"grab","carry","release":
			if left:
				var pickup:Vector3=options.get("pickup",Vector3(.167,.22,1.407))
				var stow:Vector3=options.get("carry",Vector3(.182,.357,1.338))
				var diameter:=clampf(options.get("diameter",GRAB_DIAMETER),.0,JAW_MAX)
				var near:=smoothstep(.0,.444,t)
				var lift:=smoothstep(GRAB_CONTACT+.032,.999,t)
				var shut:=smoothstep(.442,GRAB_CONTACT,t)
				var wide:=smoothstep(.0,.224,t)
				if _state=="carry":
					near=1.
					lift=1.
					shut=1.
					wide=1.
				elif _state=="release":
					near=1.-smoothstep(.649,1.,t)
					lift=1.-smoothstep(.0,.378,t)
					shut=1.-smoothstep(.411,.623,t)
					wide=1.-smoothstep(.788,1.,t)
				goal=goal.lerp(pickup,near).lerp(stow,lift)
				goal.y+=.039*sin(PI*lift)+.054*sin(PI*near)
				pitch=lerpf(pitch,.0,near)
				gap=lerpf(lerpf(gap,.134,wide),diameter,shut)
		"cut":
			var point:Vector3=options.get("cut_point",CUT_LOCATION)
			var reach:=smoothstep(.144,.441,t)*(1.-smoothstep(.775,.943,t))
			var opening:=smoothstep(.0,.181,t)*(1.-smoothstep(.915,1.,t))
			var close:=smoothstep(.443,.553,t) if left else smoothstep(.558,CUT_CONTACT,t)
			var target:=point+R*.336 if left else point
			var diameter:=clampf(options.get("diameter",LINE_DIAMETER),.0,JAW_MAX)
			var relax:=smoothstep(JAW_RELEASE,.829,t)
			close*=1.-relax
			goal=goal.lerp(target,reach)
			pitch=lerpf(pitch,.0,reach)
			roll=side*PI*.5*opening
			gap=lerpf(lerpf(gap,.13,opening),diameter if left else .0,close)
			if not left:goal.y+=.019*sin(smoothstep(CUT_CONTACT,.767,t)*PI)
	if dock>.0 or _state in ["dock","undock","docked"]:
		var near:=smoothstep(.09,.493,dock)
		goal=goal.lerp(Vector3(.241*side,.238,1.228),near)
		roll=.0
		pitch=lerpf(pitch,.0,near)
		gap=lerpf(lerpf(.033,.125,smoothstep(.02,.218,dock)),HANDLE_DIAMETER,smoothstep(.495,.658,dock))
	place_arm(arm,options.get(prefix+"target",goal),options.get(prefix+"gap",gap),options.get(prefix+"pitch",pitch),options.get(prefix+"roll",roll))

func _intervention(options:Dictionary)->void:
	var p:=_dock_phase(options)
	for index in 2:_actuate(index,options,p)
	_stroke=clampf(options.get("stroke",smoothstep(.504,LATCH_CONTACT,p)),.0,1.)
	_latched=smoothstep(LATCH_CONTACT,.983,p)
	_bone("Stage1",Basis.IDENTITY,B*_stroke*.211)
	_bone("Stage2",Basis.IDENTITY,B*_stroke*.239)
	_bone("DockHead",Basis(B,-.59*_latched))
	var up:=float(_state in ["lower","recover"] or options.has("winch_target"))
	if _state=="launch":up=1.-smoothstep(.684,.979,_phase)
	if _state=="recover":up=smoothstep(.0,.231,_phase)
	_shackle=clampf(options.get("sling",up),.0,1.)
	_bone("Sling",Basis(R,-1.646*(1.-_shackle)))
	var scanning:=float(_state in ["inspect","scan"])
	var sweep:=(sin(_phase*TAU)*.327+.089*sin(2.*TAU*_phase))*scanning
	var pitch:=clampf(options.get("sensor_pitch",_pitch-.231-.071*scanning*cos(TAU*_phase)),-.689,.17)
	var pan:=clampf(options.get("sensor_yaw",sweep),-.796,.796)
	_bone("Gimbal",_rot(-pitch,pan))
	var look:=clampf(options.get("camera_pitch",_pitch-.332),-.826,.365)
	var heading:=clampf(options.get("camera_yaw",.0),-.696,.696)
	_bone("Pilot",_rot(-look,heading))
	var focus:Vector3=options.get("focus",Vector3(.0,.061,2.12))
	set_lights(options.get("lamp",1.)*(1.-.622*smoothstep(.076,.5,p)),focus)
	var laser:=clampf(options.get("laser",scanning),.0,1.5)
	_scan_head(laser,options.get("dip",.419+.091*sin(_phase*TAU*1.0)*scanning))
	_signal(minf(1.3,maxf(laser,options.get("lamp",1.))),_latched>.913,laser)
	_thrusters(options,p)
	_rig_lines(options)

func _thrusters(options:Dictionary,dock:float)->void:
	var demand:=Vector3(.0,.0,clampf(options.get("throttle",_speed*.44),-1.,1.))
	if _state=="launch":demand=Vector3(0.,-.172,.23)*smoothstep(.45,.88,_phase)
	if _state in ["dock","undock"]:demand=Vector3(0.,.043,.2 if _state=="dock" else -.219)
	if _state=="inspect":demand=Vector3(.208*sin(TAU*_phase),.08,.054)
	if _manual:demand=_input
	demand=options.get("thrust",demand)
	var yaw:=clampf(options.get("helm",_helm),-1.,1.)
	var authority:=1.-smoothstep(.507,.937,dock)
	var dt:=clampf(_time-_engine_last,.0,.117)
	if _engine_last<.0 or _time<_engine_last:dt=.0
	_engine_last=_time
	for i in 6:
		var side:=float((i%2)*2-1)
		var drive:float=demand.z-side*yaw*.682 if i<2 else (demand.y if i<4 else demand.x+.394*yaw)
		_levels[i]=clampf(drive,-1.,1.)*authority
		_rpm[i]=lerpf(_rpm[i],_levels[i]*390.,1.-exp(-9.6*dt))
		_rotations[i]=fposmod(_rotations[i]+dt*_rpm[i]*side*TAU/60.,TAU)
		_bone("Thruster"+str(i),Basis(B if i<2 else (U if i<4 else R),_rotations[i]))

func thruster_level(index:int)->float:
	return _levels[clampi(index,0,5)]

func thruster_rpm(index:int)->float:
	return _rpm[clampi(index,0,5)]

func reset_pilot()->void:
	_manual=false
	_pilot_velocity=Vector3.ZERO
	_input=Vector3.ZERO
	_turn_speed=.0
	_helm=.0

func pilot_velocity()->Vector3:
	return _pilot_velocity

## Integrate local thrust, drag and yaw without moving the external root.
## Multiply the returned local delta onto a collision-tested transform.
func pilot_step(delta:float,thrust:Vector3,helm:float=.0,current:=Vector3.ZERO)->Transform3D:
	_input=thrust.limit_length(1.)
	_helm=clampf(helm,-1.,1.)
	_manual=true
	var dt:=clampf(delta,.0,.15)
	var target:=_input*Vector3(1.02,.914,1.886)
	var from:=_pilot_velocity
	var old_turn:=_turn_speed
	_pilot_velocity=target.lerp(from,exp(-1.897*dt))
	_turn_speed=lerpf(_turn_speed,_helm*.859,1.-exp(-3.69*dt))
	var turn:=.5*(old_turn+_turn_speed)*dt
	var heading:=Basis(U,turn)
	var offset:=((from+_pilot_velocity)*.5+current)*dt
	_pilot_velocity=heading.transposed()*_pilot_velocity
	return Transform3D(heading,offset)

func camera_anchor()->Vector3:
	return anchor("PilotLens") if kind=="twin_rov" else weakspot()

func camera_direction()->Vector3:
	return _frame("Pilot").basis.z if kind=="twin_rov" else Vector3.FORWARD

func camera_fov(view:String="pilot")->float:
	return {"pilot":74.,"tool":68.,"survey":48.,"launch":39.,"operating":43.,"dock":41.,"cutter":45.,"grip":47.,"rear":41.,"side":35.,"connector":39.,"deck":53.,"low":39.,"recovery":36.,"clamp":45.}.get(view,39.)

func camera_transform(view:String="pilot")->Transform3D:
	var pos:=Vector3(1.44,1.296,2.712)
	var aim:=Vector3(.0,.299,.307)
	match view:
		"pilot":
			pos=camera_anchor()
			aim=pos+camera_direction()
		"tool":
			pos=weakspot()+_frame("Gimbal").basis.z*.013
			aim=pos+_frame("Gimbal").basis.z
		"survey":
			pos=Vector3(1.269,.816,1.782)
			aim=Vector3(.081,.391,.712)
		"launch":
			pos=Vector3(-1.736,2.165,-2.638)
			aim=Vector3(.0,.536,.113)
		"operating":
			pos=Vector3(1.237,.997,1.67)
			aim=Vector3(.159,.261,1.027)
		"dock":
			pos=Vector3(1.366,.827,1.659)
			aim=Vector3(0.,.229,1.073)
		"cutter":
			var end:=grip_transform(1).origin
			pos=end+Vector3(.093,.323,.198)
			aim=end-Vector3(.0,.0,.099)
		"grip":
			var end:=grip_transform(0).origin
			pos=end+Vector3(.278,.218,.291)
			aim=end-Vector3(.0,.0,.076)
		"rear":
			pos=Vector3(1.416,1.168,-2.337)
			aim=Vector3(.0,.341,.105)
		"side":
			pos=Vector3(2.89,.614,.486)
			aim=Vector3(.0,.389,.294)
		"deck":
			pos=Vector3(.138,1.947,-1.54)
			aim=Vector3(.0,.412,.194)
		"low":
			pos=Vector3(-1.614,.269,2.172)
			aim=Vector3(.0,.441,.496)
		"connector":
			pos=Vector3(-.018,.453,.901)
			aim=Vector3(.0,.179,1.294)
		"recovery":
			pos=Vector3(-.324,.283,-.593)
			aim=Vector3(.0,.119,.0)
		"clamp":
			pos=Vector3(-.189,.548,-.413)
			aim=Vector3(.0,.165,.0)
	return Transform3D(Basis.looking_at(aim-pos,U),pos)

## Optional procedural hoses. The upper endpoints are supplied in vehicle
## coordinates. Long spans need a few more segments and no extra skin bones.
func _create_cord()->void:
	_tether=MeshInstance3D.new()
	_tether_mesh=ImmediateMesh.new()
	_tether.mesh=_tether_mesh
	_tether.name="LiftAndTether"
	_tether.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cord=StandardMaterial3D.new()
	_cord.vertex_color_use_as_albedo=true
	_cord.metallic=.213
	_cord.roughness=.541
	_cord.cull_mode=BaseMaterial3D.CULL_DISABLED
	_model.add_child(_tether)

func _rig_lines(options:Dictionary)->void:
	var show_tether:bool=options.has("tether_target")
	var show_hoist:bool=options.has("winch_target") and _shackle>.963
	_lead_end=options.get("tether_target",cable_anchor())
	if not show_tether and not show_hoist:
		if _tether:_tether.visible=false
		return
	if not _tether:_create_cord()
	_tether.visible=true
	_tether_mesh.clear_surfaces()
	_tether_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_cord)
	var count:=0
	if show_tether:
		count+=_draw_rope(cable_anchor(),_lead_end,.0147,false,options)
	if show_hoist:
		count+=_draw_rope(lift_anchor(),options.winch_target,.012,true,options)
	if count==0:
		_tether_mesh.surface_add_vertex(Vector3.ZERO)
		_tether_mesh.surface_add_vertex(Vector3.ZERO)
		_tether_mesh.surface_add_vertex(Vector3.ZERO)
		_tether.visible=false
	_tether_mesh.surface_end()

func _draw_rope(start:Vector3,finish:Vector3,radius:float,hoist:bool,options:Dictionary)->int:
	var length:=start.distance_to(finish)
	if not is_finite(length) or length<.01:return 0
	var flow:Vector3=options.get("flow",Vector3(.064,.0,-.061))
	var span:=finish-start
	var axis:=span/length
	var extra:=clampf(options.get("slack",.079),.0,.541) if not hoist else .0
	var extent:=minf(length,8.)
	var rise:=(U*.367-B*.433).normalized()*minf(.37,.432*length) if not hoist else axis*.07
	var bend:=flow.slide(axis)*extent
	var tide:=(R*.079*sin(1.94*_time)-B*.036*cos(_time*1.17)).slide(axis)
	var leading:=start+rise
	var trailing:=start+span*.677
	var sag:=(bend+tide+Vector3.DOWN*extra*extent) if not hoist else Vector3.ZERO
	# A swaged eye passes through the upper half of the crane ring.
	var loop:=PackedVector3Array()
	if hoist and length>.24:
		for pt in [Vector2(.181,.014),Vector2(.127,.014),Vector2(.083,.031),
				Vector2(.047,.045),Vector2(.021,.036),Vector2(.015,.0),
				Vector2(.021,-.036),Vector2(.047,-.045),Vector2(.081,-.032),
				Vector2(.121,-.014),Vector2(.154,-.014),Vector2(.181,.0)]:
			loop.append(start+U*pt.x+B*pt.y)
		loop.append(finish)
	var steps:=clampi(floori(length*.89)+19,18,54) if not hoist else maxi(2,loop.size()-1)
	var section:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var fwd:=R
	var base:=Color("323a40") if hoist else Color("ce5419")
	var sleeve:=Color("222b2e")
	for j in range(steps+1):
		var t:=j/float(steps)
		var u:=1.-t
		var pos:=start*u*u*u+3.*leading*t*u*u+3.*trailing*t*t*u+finish*t*t*t+sag*16.*t*t*u*u
		var tangent:=((leading-start)*u*u+(trailing-leading)*2.*u*t+(finish-trailing)*t*t+sag*(32./3.)*t*u*(1.-2.*t)).normalized()
		if not loop.is_empty():
			pos=loop[j]
			tangent=loop[maxi(0,j-1)].direction_to(loop[mini(steps,j+1)])
		if tangent.is_zero_approx():tangent=axis
		fwd=fwd.slide(tangent)
		if fwd.length_squared()<.0001:fwd=(U if absf(tangent.y)<.94 else B).slide(tangent)
		fwd=fwd.normalized()
		var up:=tangent.cross(fwd)
		var ring:=PackedVector3Array()
		var rays:=PackedVector3Array()
		var band:bool=(not hoist and (j==1 or j%11==0)) or (hoist and j in [10,11])
		for i in 8:
			var n:=fwd*cos(TAU*i/8.)+up*sin(TAU*i/8.)
			rays.append(n)
			ring.append(pos+n*radius*(1.14 if band else 1.))
		if j>0:
			for i in 8:
				var k:=(i+1)%8
				var paint:Color=sleeve if band or (not hoist and i==3) else base
				_tether_mesh.surface_set_color(paint)
				_tether_mesh.surface_set_normal(normals[i])
				_tether_mesh.surface_add_vertex(section[i])
				_tether_mesh.surface_set_normal(rays[i])
				_tether_mesh.surface_add_vertex(ring[i])
				_tether_mesh.surface_set_normal(rays[k])
				_tether_mesh.surface_add_vertex(ring[k])
				_tether_mesh.surface_set_normal(normals[i])
				_tether_mesh.surface_add_vertex(section[i])
				_tether_mesh.surface_set_normal(rays[k])
				_tether_mesh.surface_add_vertex(ring[k])
				_tether_mesh.surface_set_normal(normals[k])
				_tether_mesh.surface_add_vertex(section[k])
		section=ring
		normals=rays
	return steps

