extends "res://assets/machines/rig.gd"
## NR-18 rotating deployment crane. One reversible sampled timeline. All vectors are
## in the pedestal frame (+Z is seaward). No physics-world or scene clock required.
const H42=preload("res://assets/machines/twin_rov.gd")
const DECALS=preload("res://assets/machines/launch_ids.png")
const CABLE=preload("res://assets/machines/launch_wire.gdshader")
const PEDESTAL:=AABB(Vector3(-1.95,0.,-1.95),Vector3(3.90,3.16,3.90))
const CRADLE:=AABB(Vector3(6.20,0.,-1.08),Vector3(2.,.54,3.))
const BERTH:=Vector3(7.2,.54,.119)
const SEA_LEVEL:=-5.42
const SWIVEL_Y:=.248
const CLOSED_EYE:=Vector3(0.,1.245,-.119)
const DIRECTION:=Vector3(.0,sin(.228),cos(.228))
const NORMAL:=Vector3(.0,cos(.228),-sin(.228))
const SPAN:=4.381/cos(.228)
const TIP:=Vector3(0.,7.872,6.855)
const SERVICE:=TIP+Vector3.RIGHT*1.021-DIRECTION*.59+NORMAL*.094
const ROOT_TIP:=TIP-DIRECTION*7.4
const CORE:=ROOT_TIP-DIRECTION*1.943+NORMAL*.345
const STAGE_TIMES:=[0.,5.4,14.8,20.4,37.8]
const LIFT:=1
const SWING:=2
const EXTEND:=3
const DEPLOY:=4
const CYCLE_SECONDS:=37.8
const LOWER_STOP:=32.3
const PIN_START:=32.62
const PIN_CLEAR:=33.31
const LIFT_CLEAR:=33.43
const HZ:=120.
const PI_OVER_TWO:=PI*.5
# All six motors accept fixed thrust ratios during the autonomous departure.
const DEPART:=33.82
const BRAKE_AXIS:=Vector3(.0,1.199,1.776)
const FIRST_WATER:=29.07206
const ENGINE_RATIO:=[.164578,.261422,-.179,-.179,-.152974,-.152974]
static var _motor_cache:=PackedVector2Array()
static var _swing_cache:=PackedVector3Array()
var vehicle
var hook_frame:=Transform3D.IDENTITY
var vehicle_frame:=Transform3D.IDENTITY
var jib_frame:=Transform3D.IDENTITY
var clock:=0.
var pin_open:=0.
var turn:=.0
var travel:=.0
var brake:=.0
var lift_payout:=.0
var lead_payout:=.0
var tension_kn:=.0
var steel_path:=PackedVector3Array()
var lead_path:=PackedVector3Array()
var _steel:MeshInstance3D
var _lead:MeshInstance3D
var _light:SpotLight3D
var _power:=1.
var _free:=false
var _active:=false
var _last_clock:=-1.
var _last_visual:=-1.
var _angle:=0.
var _arm:=Basis.IDENTITY
var _delta:=Vector3.ZERO
var _shift:=Vector3.ZERO

func equipment_types()->Dictionary:
	return {"launch":1.}

func setup(machine_kind:String="launch")->void:
	_active=false
	_last_clock=-1.
	if is_instance_valid(vehicle) and vehicle.get_parent()==self:
		remove_child(vehicle)
		vehicle.queue_free()
	vehicle=null
	_free=false
	super.setup(machine_kind)
	if not _skeleton:return
	for mi:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mi.extra_cull_margin=6.6
	_metal.set_shader_parameter("cast_labels",DECALS)
	_steel=_line_node(false)
	_lead=_line_node(true)
	_light=SpotLight3D.new()
	_light.name="Overhead"
	_light.light_color=Color("ffe0aa")
	_light.light_energy=2.03
	_light.light_specular=.233
	_light.spot_range=14.3
	_light.spot_angle=36.
	_light.spot_angle_attenuation=1.56
	_light.spot_attenuation=.628
	_light.shadow_enabled=false
	_light.rotation.x=-PI_OVER_TWO
	_model.add_child(_light)
	if not is_instance_valid(vehicle):
		vehicle=H42.new()
		add_child(vehicle)
		vehicle.setup()
	_bake_swing()
	_active=true
	cycle(.0)

## The transport owns its built-in vehicle until the caller moves it into gameplay.
## Returning the ROV rather than cloning it keeps the H42 pose, lamps and service socket.
func hand_over(parent:Node3D=null):
	if not is_instance_valid(vehicle) or not released():return null
	if parent and vehicle.get_parent()!=parent:vehicle.reparent(parent,true)
	_free=true
	return vehicle

func released()->bool:
	return clock>=PIN_CLEAR

func handle_center()->Vector3:
	return BRAKE_AXIS+Basis(B,-1.174*brake)*Vector3(.0,-.234,.0325)

func contact()->Vector3:
	return hook_frame.origin

func eye()->Vector3:
	return vehicle_frame*vehicle.lift_anchor()

func lead_point()->Vector3:
	return vehicle_frame*vehicle.cable_anchor()

func hook_tip()->Vector3:
	return anchor("Fall")

func wire_top()->Vector3:
	return jib_frame.origin

func stage_time(index:int,amount:float)->float:
	var i:=clampi(index,1,4)
	return lerpf(STAGE_TIMES[i-1],STAGE_TIMES[i],clampf(amount,0.,1.))

func set_stage(index:int,amount:float,seconds:float=-1.)->void:
	cycle(stage_time(index,amount),seconds)

func set_lights(power:float=1.)->void:
	_power=clampf(power,0.,2.)
	if _light:
		_light.visible=_power>.001
		_light.light_energy=_power*2.03
	if _active:
		_signal(clock)
		_last_visual=-1.

static func _ease(lo:float,hi:float,t:float)->float:
	var u:=clampf((t-lo)/(hi-lo),.0,1.)
	return u*u*u*(10.+u*(-15.+6.*u))

static func _pivot(t:float)->Vector3:
	var yaw:=PI_OVER_TWO*(1.-_ease(5.4,14.8,t))
	return Basis(U,yaw)*(TIP+B*.345+DIRECTION*SPAN*_ease(14.8,20.4,t))

static func _nominal(t:float)->float:
	return .54+3.01*_ease(.8,5.4,t)-10.95*smoothstep(20.4,LOWER_STOP,t)+3.415*_ease(LIFT_CLEAR,CYCLE_SECONDS,t)

static func _bake_swing()->void:
	if not _swing_cache.is_empty():return
	# Passive anti-sway on a variable-length pendulum, sampled at 120 Hz.
	# Gravity and cable payout act on the two horizontal degrees of freedom.
	# The moving fulcrum is sampled in double precision time on a 1/30 s stencil.
	# A cache makes reverse scrubs and stage jumps repeat the same physical lag.
	var step:=1./HZ
	var shift:=Vector3.ZERO
	var v:=Vector3.ZERO
	var last:=_pivot(0.).y-_nominal(.0)-CLOSED_EYE.y-SWIVEL_Y
	var samples:=PackedVector3Array()
	var motors:=PackedVector2Array()
	var rpm:=.0
	var phase:=.0
	var h:=1./30.
	for i in range(roundi(HZ*CYCLE_SECONDS)+2):
		var t:=i*step
		var q:=_pivot(t)
		var height:=_nominal(t)
		var pend:=q.y-height-CLOSED_EYE.y-SWIVEL_Y
		var support:=(_pivot(t+h)+_pivot(t-h)-2.*q)/(h*h)
		support.y=.0
		var wet:=1.-smoothstep(SEA_LEVEL-.91,SEA_LEVEL-.069,height)
		var drag:=2.*lerpf(.405,1.23,wet)*sqrt(9.80665/pend)
		var ventilation:=2.*(pend-last)/(step*pend)
		var force:=-support-shift*(9.80665/pend)-v*(drag+ventilation)
		v+=force*step
		shift+=v*step
		samples.append(shift)
		rpm=lerpf(rpm,_ease(DEPART,CYCLE_SECONDS,t)*390.,1.-exp(-9.6*step))
		phase+=step*rpm*TAU/60.
		motors.append(Vector2(rpm,phase))
		last=pend
	_motor_cache=motors
	_swing_cache=samples

func _swing(t:float)->Vector3:
	var k:=t*HZ
	var i:=floori(k)
	return _swing_cache[i].lerp(_swing_cache[i+1],k-i)

func _signal(t:float)->void:
	var moving:=clock>.03 and clock<CYCLE_SECONDS-.01
	var code:=Vector3(1.,.072,.009)
	if brake>.01:code=Vector3(1.,.397,.018)
	if released():code=Vector3(.013,.81,.469)
	var pulse:float=(.52+.48*sin(8.9*t)) if moving else .0
	_metal.set_shader_parameter("status_color",code)
	_metal.set_shader_parameter("power",Vector4(_power,pulse,.0,.0))

func _transport()->void:
	brake=smoothstep(.0,.78,clock)
	turn=_ease(5.4,14.8,clock)
	travel=_ease(14.8,20.4,clock)
	pin_open=smoothstep(PIN_START,PIN_CLEAR,clock)
	_angle=(1.-turn)*PI_OVER_TWO
	_arm=Basis(U,_angle)
	_delta=DIRECTION*(travel*SPAN)
	_shift=_swing(clock)
	_bone("Brake",Basis(B,-1.174*brake))
	_bone("Slew",_arm)
	_bone("Extension",Basis.IDENTITY,_delta*.5)
	_bone("Tip",Basis.IDENTITY,_delta*.5)
	_bone("Stop0",Basis.IDENTITY,-B*.112*brake)
	_bone("Stop1",Basis.IDENTITY,-B*.112*brake)
	var top:=_arm*(TIP+B*.345+_delta)
	var length:=top.y-_nominal(clock)-CLOSED_EYE.y-SWIVEL_Y
	var foot:=top+_shift-U*sqrt(maxf(.04,length*length-_shift.length_squared()))
	hook_frame=Transform3D(Basis.IDENTITY,foot-U*SWIVEL_Y)
	var direction:=foot.direction_to(top)
	var correction:=Basis(Quaternion(U,direction))
	jib_frame=Transform3D(_arm,top)
	_bone("Block",Basis.IDENTITY,hook_frame.origin)
	_bone("Pintle",Basis.IDENTITY,B*.156*pin_open)
	_bone("Swivel",correction)
	_light.position=_arm*(TIP+_delta-DIRECTION*.175-NORMAL*.856-R*.091)
	var alive:=1.-smoothstep(PIN_START,PIN_CLEAR,clock)
	var sunk:=1.-smoothstep(SEA_LEVEL-1.,SEA_LEVEL,_nominal(clock))
	tension_kn=1.09+alive*brake*9.47*(1.-.81*sunk)
	_bone("Meter0",Basis(B,(.5-tension_kn*.010197)*PI*1.5))
	_bone("Meter1",Basis(B,(.5-.78*brake)*PI*1.5))

func _launch_vehicle(t:float,replay:bool)->void:
	var drift:=_ease(DEPART,CYCLE_SECONDS,clock)
	if replay:
		# Seed the built-in H42 drive before pose() to keep each propeller phase
		# identical on random seeks. Real-time operation uses its native inertia.
		var u:=clock*HZ
		var j:=floori(u)
		var thrust:=_motor_cache[j].lerp(_motor_cache[j+1],u-j)
		vehicle._engine_last=t
		for i in 6:
			var ratio:float=ENGINE_RATIO[i]
			vehicle._rpm[i]=thrust.x*ratio
			vehicle._rotations[i]=thrust.y*ratio*(1. if i%2==1 else -1.)
	var centre:=hook_frame.origin-CLOSED_EYE
	if released():
		centre=Vector3(.0,-7.4,11.70)+_swing(PIN_CLEAR)
		centre+=Vector3(-.291,.0,.817)*drift-U*.622*drift
		centre+=Vector3(.029*sin(1.981*clock),.033*sin(clock*1.792),.022*sin(2.42*clock))*drift
	var tilt:=Basis.from_euler(Vector3(-.053*drift,-.109*drift,.027*sin(clock*1.447)*drift))
	vehicle_frame=Transform3D(tilt,centre)
	if vehicle.get_parent()==self:vehicle.transform=vehicle_frame
	else:vehicle.global_transform=global_transform*vehicle_frame
	var wet:=1.-smoothstep(SEA_LEVEL-.71,SEA_LEVEL-.014,centre.y)
	var fold:=.112*smoothstep(34.88,37.41,clock)
	vehicle.pose("lower",clock/CYCLE_SECONDS,.0,t,{"sling":1.-fold,"lamp":_power*(.063+1.051*wet),
		"thrust":Vector3(-.125*drift,-.179*drift,.213*drift),"helm":-.071*drift})

func cycle(seconds:float,visual_seconds:float=-1.)->void:
	if not _active:return
	clock=clampf(seconds,.0,CYCLE_SECONDS)
	var t:=visual_seconds if visual_seconds>=.0 else clock
	if _free and clock<PIN_CLEAR:_free=false
	var moved:=clock!=_last_clock
	if not _free and not moved and _last_visual==t:return
	if moved:_transport()
	if not is_instance_valid(vehicle):return
	if _free:vehicle_frame=global_transform.affine_inverse()*vehicle.global_transform
	else:_launch_vehicle(t,visual_seconds<.0)
	if moved or _free or (t!=_last_visual and clock>28.):_reeve(t)
	_signal(t)
	_last_clock=clock
	_last_visual=t

## After hand_over() the player drives the H42 and the umbilical stays live.
func update_tether(seconds:float)->void:
	if not is_instance_valid(vehicle):return
	vehicle_frame=global_transform.affine_inverse()*vehicle.global_transform
	_reeve(seconds)

func _line_node(is_lead:bool)->MeshInstance3D:
	var line:=MeshInstance3D.new()
	line.mesh=ArrayMesh.new()
	line.name="LiveUmbilical" if is_lead else "WireRope"
	var coat:=ShaderMaterial.new()
	coat.shader=CABLE
	coat.set_shader_parameter("service",is_lead)
	line.material_override=coat
	_model.add_child(line)
	return line

func _tube(path:PackedVector3Array,radius:float,node:MeshInstance3D)->float:
	# Parallel-transport a round cross section to prevent texture twist.
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var tangents:=PackedFloat32Array()
	var coords:=PackedVector2Array()
	var tris:=PackedInt32Array()
	var span:=.0
	var side:=_arm*R
	var count:=10
	var stride:=count+1
	for i in path.size():
		var p:=path[i]
		var d:=path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]
		if i>0:span+=p.distance_to(path[i-1])
		d=d.normalized()
		side=side.slide(d)
		if side.length_squared()<.002:
			side=d.cross(U if absf(d.y)<.91 else R)
		side=side.normalized()
		var radial:=d.cross(side)
		for k in range(count+1):
			var f:=float(k)/count
			var a:=TAU*f
			var ray:=side*cos(a)+radial*sin(a)
			var tangent:=d.cross(ray)
			verts.append(p+radius*ray)
			norms.append(ray)
			tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,1.]))
			coords.append(Vector2(f,span))
			if i==0 or k==0:continue
			var j:=verts.size()-1
			tris.append_array(PackedInt32Array([j-stride-1,j-1,j,j-stride-1,j,j-stride]))
	var surface:=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_NORMAL]=norms
	surface[Mesh.ARRAY_TANGENT]=tangents
	surface[Mesh.ARRAY_TEX_UV]=coords
	surface[Mesh.ARRAY_INDEX]=tris
	var mesh:=node.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	node.material_override.set_shader_parameter("payout",span)
	return span

func _wrap(start:Vector3,centre:Vector3,radius:float)->PackedVector3Array:
	var pts:=PackedVector3Array([_arm*start])
	for i in range(17):
		var theta:=lerpf(-.228,PI_OVER_TWO,i/16.)
		pts.append(_arm*(centre+_delta+radius*(U*cos(theta)+B*sin(theta))))
	return pts

func _service_curve(start:Vector3,finish:Vector3,t:float)->PackedVector3Array:
	# Endpoint-constrained flexible lead. Current acts below the free surface.
	# The bend restrictor leaves the ROV aft of the folding lifting yoke.
	var a:=vehicle_frame.basis
	var span:=start.distance_to(finish)
	var begin_dir:=a*Vector3(.152,.761,-.749).normalized()
	var axis:=finish.direction_to(start)
	var wet:=1.-smoothstep(SEA_LEVEL-1.4,SEA_LEVEL+.2,finish.y)
	var bow:=(_arm*R*.318-a.z*.559-U*.318).slide(axis)
	var aim:=a*Vector3(.681,.079,-.883)
	var flow:=Vector3(.363+.076*sin(t*1.45),.0,-.411+.051*cos(t*1.78))
	var swing:=_shift*.287
	var slack:=minf(span*.118,.779)
	var pts:=PackedVector3Array([finish])
	for k in range(1,32):
		# Cosine spacing resolves the short flex zones at the two ends.
		var u:=.5-.5*cos(PI*k/32.)
		var h:=finish.lerp(start,u)
		var lo:=span*u
		var hi:=span*(1.-u)
		h=h.lerp(finish+begin_dir*lo,exp(-lo/.526))
		h=h.lerp(start-U*hi,exp(-hi/.413))
		var fall:=sin(PI*u)
		var current:=1.-smoothstep(SEA_LEVEL-.912,SEA_LEVEL+.33,h.y)
		var jacket:=aim*minf(.21,span*.067)*(.413*fall+sin(u*PI*.954)*exp(-u*4.))
		h+=(bow*slack+swing*.494+flow*wet*current*.506+jacket)*fall*fall
		pts.append(h)
	pts.append(start)
	pts.reverse()
	return pts

func _reeve(t:float)->void:
	steel_path=_wrap(CORE,TIP,.345)
	steel_path.append(hook_tip())
	lift_payout=_tube(steel_path,.013,_steel)
	lead_path=_wrap(CORE+R*1.021,SERVICE,.251)
	var slack_line:=_service_curve(lead_path[-1],lead_point(),t)
	for j in range(1,slack_line.size()):lead_path.append(slack_line[j])
	lead_payout=_tube(lead_path,.0156,_lead)
	_bone("Drum0",Basis(R,lift_payout/.431))
	_bone("Drum1",Basis(R,lead_payout/.389))
	_bone("Roll0",Basis(R,(lift_payout-travel*SPAN)/.345))
	_bone("Roll1",Basis(R,(lead_payout-travel*SPAN)/.251))

const CAMS:={
	"pier":[Vector3(-8.,5.81,15.69),Vector3(2.486,4.076,.512),46.],
	"quay":[Vector3(12.521,4.718,-11.317),Vector3(3.14,3.812,.0),48.],
	"crew":[Vector3(3.226,1.679,3.49),Vector3(.51,2.692,.16),62.],
	"brake":[Vector3(.512,1.681,2.943),Vector3(.0,1.365,1.678),49.],
	"handle":[Vector3(-.383,1.391,2.307),Vector3(-.052,1.134,1.781),49.],
	"panel":[Vector3(.0,1.693,2.519),Vector3(.0,1.402,1.678),78.],
	"riser":[Vector3(5.314,1.751,2.622),Vector3(7.191,2.606,.16),59.],
	"haul":[Vector3(5.615,1.649,3.251),Vector3(.129,5.367,6.867),65.],
	"drum":[Vector3(2.012,6.569,-4.194),Vector3(.552,5.873,-2.16),38.],
	"swim":[Vector3(-2.539,-6.104,13.467),Vector3(.0,-6.761,11.812),52.],
	"turntable":[Vector3(-3.232,1.792,3.574),Vector3(.0,3.389,-.41),52.],
	"storage":[Vector3(4.628,1.639,3.671),Vector3(7.2,1.021,.173),42.],
	"deck":[Vector3(9.286,1.698,4.19),Vector3(7.157,2.579,.0),55.],
	"shore":[Vector3(-9.38,7.246,18.31),Vector3(.08,4.342,4.326),49.],
	"tower":[Vector3(8.114,8.693,-8.991),Vector3(.0,4.382,2.128),45.],
	"night":[Vector3(-6.472,2.42,-6.117),Vector3(.0,4.957,-.143),48.],
	"sea":[Vector3(5.246,-1.423,15.69),Vector3(.0,-2.893,11.681),58.],
	"waterline":[Vector3(1.874,-5.227,14.149),Vector3(.0,-5.573,11.581),58.],
	"under":[Vector3(.861,-8.669,14.531),Vector3(.0,-6.566,11.581),59.],
	"release":[Vector3(.546,-5.982,12.183),Vector3(.0,-6.021,11.6),46.],
	"dive":[Vector3(-1.587,-7.769,15.687),Vector3(-.064,-7.32,12.149),49.],
	"trunk":[Vector3(-3.781,6.568,6.362),Vector3(0.,6.271,1.61),47.],
	"winch":[Vector3(-2.441,6.525,-4.781),Vector3(.0,5.498,-2.061),51.],
	"telescope":[Vector3(-3.979,7.765,6.131),Vector3(.0,7.005,4.616),49.],
	"roller":[Vector3(1.724,.684,2.579),Vector3(.287,-.218,-.268),47.],
	"package":[Vector3(2.188,1.16,3.41),Vector3(.0,-.486,.151),46.],
	"pin":[Vector3(-.623,.293,.576),Vector3(.0,.073,.0),43.],
	"stern":[Vector3(-.683,.164,-.825),Vector3(.0,-.017,-.148),44.]
}

func camera_transform(shot:String)->Transform3D:
	var a:Array=CAMS.get(shot,CAMS.pier)
	var local:=Transform3D(Basis.looking_at(a[1]-a[0],U),a[0])
	if shot=="roller":return jib_frame*local
	if shot in ["pin","stern","package"]:return hook_frame*local
	return local

func camera_fov(shot:String)->float:
	return CAMS.get(shot,CAMS.pier)[2]
