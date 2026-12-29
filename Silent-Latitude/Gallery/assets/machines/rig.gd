extends Node3D
## All returned positions are relative to this node. The caller owns heading,
## world movement and the clock. No scripts attach themselves to external nodes.
const STRIDES := {"spider": 0.66, "wisp": 1.0, "sentry": 1.0, "loader": 1.38, "boss": 1.90, "crew": 1.42, "bell": 1.0, "rov": 1.0}
const FINISH = preload("res://assets/machines/finish.gdshader")
const SALT = preload("res://assets/machines/brine.png")
const SIGNS = preload("res://assets/machines/stencils.png")
const R := Vector3.RIGHT
const U := Vector3.UP
const B := Vector3.BACK
var kind := ""
var _skeleton: Skeleton3D
var _model: Node3D
var _metal: ShaderMaterial
var _mounts := {}
var _at := {}
var _axis := Basis.IDENTITY
var _back := Basis.IDENTITY
var _legs: Array[Dictionary] = []
var _weak_id := -1
var _port_id := -1
var _variant := 0
var _move := 0.0
var _phase := 0.0
var _pitch := 0.0
var _time := 0.0
var _alert := false
var _angry := false
var _wind := 0.0
var _drive := 0.0
var _echo := 0.0
var _hurt := 0.0
var _stun := 0.0
var _drop := 0.0
var _kick := 0.0
var _state := "idle"
var _speed := 0.0

func equipment_types() -> Dictionary:
	return STRIDES

func setup(machine_kind: String) -> void:
	_glass = null
	_hatch=0.
	_rotor_angle=0.
	_traction=0.
	_rotor_last = -1.
	_arc_clock = -1.
	if is_instance_valid(_model):
		remove_child(_model)
		_model.queue_free()
	_model = null
	_skeleton = null
	_mounts.clear()
	_at.clear()
	_legs.clear()
	kind = machine_kind
	if not equipment_types().has(kind):
		push_error("Unknown equipment type %s" % kind)
		return
	var path := "res://assets/machines/" + kind + ".glb"
	var asset := load(path) as PackedScene
	if not asset:
		return
	_model = asset.instantiate() as Node3D
	add_child(_model)
	_skeleton = _model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	_metal = ShaderMaterial.new()
	_metal.shader = FINISH
	_metal.set_shader_parameter("brine", SALT)
	_metal.set_shader_parameter("stencils", SIGNS)
	for mesh: MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = _metal
		mesh.extra_cull_margin = 1.7 if kind == "boss" else 0.8
	for i in _skeleton.get_bone_count():
		var key := _skeleton.get_bone_name(i)
		_mounts[key] = i
		_at[key] = _skeleton.get_bone_global_rest(i).origin
	_axis = _skeleton.get_bone_global_rest(0).basis
	_back = _axis.inverse()
	_weak_id = _mounts.get("Weak",-1)
	_port_id = _mounts.get("Port",-1)
	while _mounts.has("Leg" + str(_legs.size())):
		var k := str(_legs.size())
		var a: Vector3 = _at["Leg" + k]
		var b: Vector3 = _at["Shin" + k]
		var c: Vector3 = _at["Foot" + k]
		var f := (c - a).normalized()
		var pole := (b - a).slide(f).normalized()
		_legs.append({"a":a, "b":b, "c":c, "upper":a.distance_to(b), "lower":b.distance_to(c),
			"pole":pole, "axis":f.cross(pole), "hip":"Leg" + k, "knee":"Shin" + k, "ankle":"Foot" + k})
	if kind in ["crew","leah","ada","holt","night","song"]:
		for i in 2:
			var suffix := str(i)
			var p: Vector3 = _at["Arm"+suffix]
			var q: Vector3 = _at["Forearm"+suffix]
			var end: Vector3 = _at["Hand"+suffix]
			var fwd := (end-p).normalized()
			var bend := (q-p).slide(fwd).normalized()
			_legs.append({"a":p,"b":q,"c":end,"upper":p.distance_to(q),"lower":q.distance_to(end),
				"pole":bend,"axis":fwd.cross(bend),"hip":"Arm"+suffix,
				"knee":"Forearm"+suffix,"ankle":"Hand"+suffix})
	if kind=="bell":
		_glaze()
		set_hatch(0.)
	pose("idle",0.0,0.0,0.0)

## Optional enamel/suit variant. Alpha blends with the original finish.
func set_livery(color: Color) -> void:
	if _metal:
		_metal.set_shader_parameter("livery",color)

func get_stride() -> float:
	return equipment_types().get(kind,1.0)

func _location(id: int) -> Vector3:
	if _skeleton and id >= 0:
		return _skeleton.get_bone_global_pose(id).origin
	return Vector3(0.0,0.6,-0.1)

func weakspot() -> Vector3:
	return _location(_weak_id)

func muzzle() -> Vector3:
	return _location(_port_id)

func _bone(key: String, rot: Basis, delta := Vector3.ZERO) -> void:
	var i: int = _mounts[key]
	_skeleton.set_bone_pose_rotation(i, (_back*rot*_axis).orthonormalized().get_rotation_quaternion())
	_skeleton.set_bone_pose_position(i, _skeleton.get_bone_rest(i).origin + _back*delta)

func _rot(x := 0.0, y := 0.0, z := 0.0) -> Basis:
	return Basis.from_euler(Vector3(x,y,z))

func _link(direction: Vector3, hinge_axis: Vector3) -> Basis:
	var u := direction.normalized()
	var v := hinge_axis.cross(u).normalized()
	return Basis(u,v,u.cross(v))

func _ik(i: int, base: Basis, pivot: Vector3, delta: Vector3, target: Vector3, sole := Basis.IDENTITY, pole := Vector3.ZERO) -> void:
	# Closed-form two-link IK with a fixed bend plane. Whole segments stay rigid.
	var leg := _legs[i]
	var origin: Vector3 = pivot + delta + base*(leg.a - pivot)
	var a: float = leg.upper
	var b: float = leg.lower
	var distance := clampf(origin.distance_to(target),absf(a-b)+.0001,a+b-.0001)
	var u := origin.direction_to(target)
	if u.length_squared() < .5:
		u = Vector3.DOWN
	if pole.is_zero_approx():
		pole = leg.pole
	var v := pole.slide(u).normalized()
	if v.length_squared() < .5:
		v = u.cross(Vector3.RIGHT if absf(u.x)<.95 else Vector3.BACK).normalized()
	var hinge := u.cross(v)
	var t := (a*a-b*b+distance*distance)/(2.*distance)
	var knee := origin+u*t+v*sqrt(maxf(0.,a*a-t*t))
	var first := _link(knee-origin,hinge)*_link(leg.b-leg.a,leg.axis).transposed()
	var second := _link(origin+u*distance-knee,hinge)*_link(leg.c-leg.b,leg.axis).transposed()
	_bone(leg.hip, base.transposed()*first)
	_bone(leg.knee, first.transposed()*second)
	_bone(leg.ankle, second.transposed()*sole)

func _step(t: float, lift: float, duty := 0.57) -> Vector3:
	t = fposmod(t,1.)
	if t < duty:
		return B*((t - duty*.5)*get_stride()*_move)
	var f := (t-duty)/(1.-duty)
	var z := t-duty*.5-smoothstep(0.,1.,f)
	return (B*(z*get_stride()) + U*(sin(f*PI)*lift))*_move

func pose(state: String, phase: float, speed: float, time: float, options: Dictionary = {}) -> void:
	if not _skeleton:
		return
	_phase = clampf(phase,0.,1.)
	_time = time
	_speed = absf(speed)
	_state = state
	_angry = options.get("enraged",false)
	_alert = options.get("alert",false) or _angry
	_variant = options.get("variant",0)
	if options.has("livery"):
		set_livery(options.livery)
	_pitch = clampf(options.get("aim_pitch",0.),-1.2,1.2)
	_move = smoothstep(0.,.32,_speed) if state in ["move","run","walk"] else 0.
	_wind = smoothstep(0.,1.,_phase) if state == "windup" else 0.
	_drive = 0.
	_echo = 0.
	_kick = 0.
	if state == "attack":
		_wind = 1.-smoothstep(0.,.3,_phase)
		_drive = smoothstep(.0,.32,_phase)
		_kick = sin(PI*smoothstep(.0,.62,_phase))
		_echo = smoothstep(.32,1.,_phase)
	elif state == "recover":
		_drive = 1.-smoothstep(.0,1.,_phase)
		_echo = _drive
	_drop = smoothstep(.02,.83,_phase) if state=="death" else 0.
	var flash := clampf(options.get("flash",0.),0.,1.)
	_hurt = maxf(flash,sin(PI*pow(_phase,.66)) if state=="hurt" else 0.)
	_stun = 1. if state=="stun" else 0.
	var off := 1. - smoothstep(.05,.7,_phase) if state=="death" else 1.
	var glow := Vector3(1.,.385,.016)
	var optic := Vector3(1.,.005,.001)
	var pulse := .5+.5*sin(_time*6.)
	if _alert:
		glow = Vector3(1.,.119,.003)
	if state=="windup" or state=="attack" or _angry:
		glow = Vector3(1.,.046,.001)
		pulse = .5+.5*sin(_time*22.)
	if state=="stun":
		glow = Vector3(.006,.248,1.)
		optic = Vector3(.008,.347,1.)
		pulse = .5+.5*sin(_time*16.)
		off *= .39+.55*pulse
	_metal.set_shader_parameter("power",Vector4(off,pulse, _wind+_drive,flash))
	_metal.set_shader_parameter("status_color",glow)
	_metal.set_shader_parameter("optic_color",optic)
	match kind:
		"spider": _spider()
		"wisp": _wisp()
		"sentry": _sentry()
		"loader": _loader()
		"boss": _boss()
		"crew": _crew()
		"bell": _bell(options)
		"rov": _rov(options)
		_: _pose_attachment(options)
	_spark()

func _pose_attachment(_options: Dictionary) -> void:
	pass

func _spider() -> void:
	var t := _time
	var gait := TAU*_phase
	var swing := sin(gait)*_move
	var pitch := .023*sin(t*1.94)*(1.-_drop)+.038*_wind-.077*_drive+.23*_hurt-.215*_stun+.26*_drop
	var bank := swing*.049+.081*_hurt+.037*sin(t*37.)*_stun+.18*_drop
	var body := _rot(pitch,-.026*swing,bank)
	var shift := Vector3(.021*swing,
		.009*sin(2.03*t)*(1.-_drop)+.023*_move*absf(cos(gait))-.106*_wind+.068*_kick-.065*_stun-.224*_drop,
		.072*_wind-.138*_drive-.053*_kick+.073*_hurt)
	_bone("Core",body,shift)
	var idle_scan := 0. if _alert else (sin(t*1.42)+.4*sin(t*2.93))*.14*(1.-_drop)
	_bone("Head",_rot(.61*_pitch-pitch*.61-.29*_drop+.048*_wind,idle_scan,.042*sin(t*14.)*_stun))
	for i in 2:
		var s := float(i*2-1)
		var open := .014*sin(t*3.07)+.45*_wind-.13*_drive+.2*_hurt+.24*_drop
		_bone("Jaw"+str(i),_rot(.19*_wind+.112*_kick+.33*_drop,-open*s,s*(.07*_wind+.15*_drop)))
	for i in 4:
		var leg := _legs[i]
		var travel := _step(_phase + (.5 if i==0 or i==3 else 0.),.131)
		var endpoint: Vector3 = leg.c + travel
		endpoint.x += signf(endpoint.x)*(.118*_drop+.028*_wind+travel.y*.26)
		endpoint.z += signf(endpoint.z)*.051*_drop
		_ik(i,body,_at.Core,shift,endpoint,_rot(-travel.y*1.08))


var _rotor_angle := 0.
var _rotor_last := -1.

func _wisp() -> void:
	var t := _time
	var active := 1.-_drop
	var loading := smoothstep(.0,1.,_wind)
	var recoil := _kick if _variant!=0 else 0.
	var lift := .042*sin(t*2.48)+.015*sin(t*5.13+.54)+.082*loading-.056*_drive
	var pitch := (-.144*_move+.05*sin(t*2.03)+.094*_hurt+.112*recoil-.139*_stun)*active+.1*_drop
	var yaw := .047*sin(t*1.55)+.13*_hurt-.36*_drop
	var bank := (.054*sin(t*1.97)+.042*sin(t*3.21)*_move+.248*_hurt+.127*sin(14.*t)*_stun)*active+2.968*_drop
	var drop_lift := .28*absf(sin(_drop*PI))+.024*_drop
	_bone("Core",_rot(pitch,yaw,bank),Vector3(.041*sin(t*2.23)*active,lift*active+drop_lift,.098*recoil-.068*_drive))
	if _rotor_last >= 0.:
		_rotor_angle = fposmod(_rotor_angle+clampf(t-_rotor_last,0.,.11)*(49.+8.*_move+9.*loading-29.*_stun)*active,TAU)
	_rotor_last = t
	for i in 2:
		var s := float(i*2-1)
		_bone("Fan"+str(i),_rot(-.18*_move+.044*sin(t*2.06+s)+.11*loading-.058*recoil+.28*s*_drop))
		_bone("Rotor"+str(i),_rot(0.,s*_rotor_angle))
	var scan := 0. if _alert else sin(t*1.81)*.35*active
	_bone("Head",_rot(_pitch-pitch+.042*_kick,scan-yaw*.63,-bank*.61*active))
	_bone("Barrel",Basis.IDENTITY,Vector3(0,0,.057*recoil))



func _sentry() -> void:
	var t := _time
	var scan := 0. if _alert else sin(t*.84)*.57*(1.-_drop)
	var pitch := clampf(_pitch,-.66,1.03)+.018*sin(t*1.95)*(1.-_drop)
	pitch += .074*_kick+.126*_hurt-.234*_stun-.75*_drop
	var shock := .041*_kick+.031*_hurt
	var shake := .028*sin(34.*t)*_stun
	var travel := -.018*_wind-.018*_kick-.049*_stun-.146*_drop
	_bone("Turret",_rot(shock-.304*_drop,scan+shake-.752*_drop,.075*_hurt+.38*_drop),U*travel)
	_bone("Aim",_rot(pitch-shock))
	_bone("Barrel",Basis.IDENTITY,B*(.116*_kick+.017*_wind+.042*_drop))
	for i in 3:
		_bone("Footing"+str(i),Basis.IDENTITY)



func _drive_servo(index: int) -> void:
	# Captive rod and sleeve pivot at separate moving joints. Orient each part in
	# its current parent frame so the polished rod remains coaxial throughout.
	var shell := "Sleeve"+str(index)
	var rod := "Rod"+str(index)
	var a: int = _mounts[shell]
	var b: int = _mounts[rod]
	var ap := _skeleton.get_bone_parent(a)
	var bp := _skeleton.get_bone_parent(b)
	var bind: Vector3 = (_at[rod]-_at[shell]).normalized()
	var direction := (_location(b)-_location(a)).normalized()
	var pa := _skeleton.get_bone_global_pose(ap).basis*_back
	var pb := _skeleton.get_bone_global_pose(bp).basis*_back
	_bone(shell,Basis(Quaternion(bind,(pa.transposed()*direction).normalized())))
	_bone(rod,Basis(Quaternion(bind,(pb.transposed()*direction).normalized())))

func _loader() -> void:
	var gait := TAU*_phase
	var swing := sin(gait)*_move
	var t := _time
	var up := .011*sin(t*1.936)*(1.-_drop)
	var heave := .028*absf(cos(gait))*_move
	var heavy := 1. if _variant==2 else 0.
	var shoot := 1. if _variant==1 else 0.
	var clamp_attack := 1.-heavy-shoot
	var slam := _drive*(1.-.31*_echo)
	var raise := _wind*(.58+heavy*.42)
	var fold := smoothstep(.04,.79,_phase) if _state=="death" else 0.
	var offset := Vector3(-.068*swing+.108*fold,
		up-heave-.138*raise-.184*heavy*slam-.106*_stun-.56*fold,
		.024*_hurt-.113*slam+.046*raise+.176*fold)
	var base := _rot(.02*sin(2.*t)*(1.-fold),swing*.081,-.041*swing+.067*fold)
	_bone("Hips",base,offset)
	var torso := -.092*_move-.175*slam+.079*raise+.185*_hurt-.124*_stun-.358*fold
	var twist := -.12*swing+clamp_attack*(.31*_drive-.27*_wind)-.063*shoot*_drive
	_bone("Core",_rot(torso,twist,.156*_hurt+.185*fold+.028*sin(32.*t)*_stun))
	var scan := 0. if _alert else .114*sin(t*1.16)*(1.-fold)
	_bone("Head",_rot(clampf(_pitch*.63-torso*.34,-.35,.39)-.331*fold,scan-.3*twist))
	for i in 2:
		var s := float(i*2-1)
		var travel := _step(_phase+.5*i,.174,.59)
		var foot: Vector3 = _legs[i].c+travel+Vector3(s*.047*fold,0,-.23*fold)
		_ik(i,base,_at.Hips,offset,foot,_rot(-.71*travel.y,-s*.058*fold),Vector3.FORWARD+R*.073*s)
		# Changing the tool elevation in world space independently from the
		# upper beam keeps the discharge assembly pointed while the cab rocks.
		var shoulder := -.21*swing*s+.021*sin(t*1.2+s)
		var elevation := .037*sin(t*1.3+s)
		var steer := 0.
		var idle_roll := .036*sin(t*.82)*s
		if i==0:
			shoulder += shoot*(.86*_wind+.89*_drive-.113*_kick)
			elevation += shoot*((_pitch+.19)*(_wind+_drive)+.091*_kick)
			steer -= .173*shoot*(_wind+_drive)
			shoulder += .108*_wind*clamp_attack-.139*_drive*clamp_attack
		else:
			shoulder += clamp_attack*(-.213*_wind+1.316*slam)
			elevation += clamp_attack*(.843*_wind+.183*slam)
			steer += clamp_attack*(.17*_wind+.207*slam)
		shoulder += heavy*(1.47*_wind+.247*_drive) + .064*_hurt+.788*fold
		elevation += heavy*(1.27*_wind-.32*slam)+.097*_hurt+.56*fold
		_bone("Arm"+str(i),_rot(shoulder,steer*.48,idle_roll+.012*s*_hurt+.15*s*fold))
		_bone("Tool"+str(i),_rot(elevation-shoulder-torso*.68,steer*.52))
		var angle := s*(.051+.439*_wind-.047*_drive+.107*fold)
		_bone("Tine"+str(i),_rot(angle))
	_bone("Hammer",Basis.IDENTITY,B*(.10*_kick*shoot-.134*_drive*heavy))
	for i in 4:
		_drive_servo(i)





func _boss() -> void:
	var t := _time
	var lunge := float(_variant==0)
	var coil := float(_variant==1)
	var crush := float(_variant==2)
	var slam := _drive*(1.-.21*_echo)
	var live := 1.-_drop
	var gait := TAU*_phase
	var swing := _move*sin(gait)
	var sway := .022*sin(t*1.511)*live
	var pitch := .075*_wind-.092*slam+.114*_hurt-.142*_stun-.084*_drop
	var offset := Vector3(-.057*swing-.169*_drop,
		sway+.056*_move*absf(cos(gait))-.133*_wind-.141*crush*slam-.22*_stun-.698*_drop,
		.146*_wind-.293*slam*(1.-coil)+.108*_kick*coil+.089*_hurt)
	var base := _rot(pitch,.024*swing,.029*swing+.053*_hurt+.088*_drop)
	_bone("Core",base,offset)
	for i in 6:
		var travel := _step(_phase + .5*(i%2),.267,.59)
		var endpoint: Vector3 = _legs[i].c+travel
		endpoint.x += signf(endpoint.x)*(.075*_wind+.273*_drop+.32*travel.y)
		endpoint.z += signf(endpoint.z)*(.149*_drop)
		_ik(i,base,_at.Core,offset,endpoint,_rot(-travel.y*.59))
	var torsion := (.037*sin(t*.839)+.037*swing)*live+lunge*(.303*_wind-.281*slam)
	var tip := -.093*slam+.056*_wind+.153*_hurt-.228*_stun-.213*_drop
	_bone("Tower",_rot(tip,torsion+.173*_drop,.049*_hurt+.204*_drop))
	var look := 0. if _alert else .183*sin(t*1.153)*live
	_bone("Head",_rot(clampf(_pitch*.63-pitch-tip,-.39,.38)-.182*_drop,look-.52*torsion,.043*sin(t*29.)*_stun))
	var open := clampf(_wind+.57*_stun+.35*slam+float(_angry)*.58,0.,1.)
	for i in 4:
		var theta := PI*.25+.5*PI*i
		var radial := Vector3(cos(theta),sin(theta),0.)
		var shutter := Basis(radial.cross(B),.27*open)
		_bone("Leaf"+str(i),shutter,(radial*.079+B*.057)*open)
	_bone("Gun",_rot(clampf(_pitch-pitch-tip,-.527,.435)-.309*_drop,-.73*torsion))
	_bone("Barrel",Basis.IDENTITY,B*(.153*_kick*coil-.052*_wind*coil+.062*_drop))
	for i in 2:
		var s := float(2*i-1)
		var prepare := .063*sin(1.12*t+s)*live+.053*swing*s
		var lift := .023*sin(1.926*t-s)*live
		var transverse := 0.
		if i==0:
			prepare += lunge*(.211*_wind+.091*slam)
			lift += lunge*(.102*_wind+.881*slam)
			transverse += lunge*(.253*_wind-.131*slam)
		else:
			prepare += lunge*(.153*_wind+.248*slam)
			lift += lunge*(.449*_wind+.185*slam)
			transverse += lunge*(-.06*_wind+.353*slam)
		prepare += crush*(.762*_wind-.061*slam)+.139*coil*_wind+.074*_hurt+.253*_drop
		lift += crush*(1.171*_wind-.186*slam)+.114*coil*_wind+.11*_hurt+.42*_drop
		_bone("Arm"+str(i),_rot(prepare,transverse*.52,s*(.051*_wind+.127*_drop)))
		_bone("Tool"+str(i),_rot(lift-prepare-tip*.61,transverse*.48,s*.016*swing))
		_bone("Claw"+str(i),_rot(s*(.075+.446*_wind-.074*slam+.171*_drop)))
	if _rotor_last>=0.:
		_rotor_angle = fposmod(_rotor_angle+clampf(t-_rotor_last,0.,.11)*(2.38+8.44*_wind+15.*slam+4.*float(_angry))*live,TAU)
	_rotor_last = t
	_bone("Mill",_rot(_rotor_angle))
	for i in 8:
		_drive_servo(i)



# Flashovers are local to the charge contacts. Projectiles and hit effects are
# owned by combat code. The extra surface exists only while current is visible.
var _arc_node: MeshInstance3D
var _wire: ImmediateMesh
var _arc_mat: ShaderMaterial
var _arc_clock := -1.
var _arc_state := ""
const ELECTRODE = {"spider":.088, "wisp":.032, "sentry":.068, "loader":.13, "boss":.21, "bulwark":.085, "condor":.078}

func _contact(key: String, local_offset: Vector3) -> Vector3:
	return _skeleton.get_bone_global_pose(_mounts[key])*(_back*local_offset)

func _prepare_wire() -> void:
	_wire = ImmediateMesh.new()
	_arc_node = MeshInstance3D.new()
	_arc_node.name = "Corona"
	_arc_node.mesh = _wire
	_arc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_arc_mat = ShaderMaterial.new()
	_arc_mat.shader = Shader.new()
	_arc_mat.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 charge = vec3(.09,.5,1.);
void fragment(){
	float k=1.-abs(UV.y*2.-1.);
	float core=smoothstep(.61,.98,k);
	ALBEDO=charge*(.36+2.2*k)+vec3(2.1)*core;
	ALPHA=clamp(k*k*.72+core,0.,1.);
}
"""
	add_child(_arc_node)

func _wire_strip(a: Vector3,b: Vector3,bend: Vector3,thickness: float,id: float) -> void:
	var axis := a.direction_to(b)
	if axis.length_squared()<.9:
		return
	var p := axis.cross(U if absf(axis.y)<.8 else R).normalized()
	var q := axis.cross(p)
	var z := floorf(_time*31.)*47.78+id*19.34
	for lane in 2:
		var width := (p if lane==0 else q)*thickness
		for j in 10:
			var f := j/9.
			var wave := (sin(z+j*3.726)*p+cos(7.226*z+j*1.8)*q)*thickness*1.57
			var v := a.lerp(b,f)+(bend+wave)*sin(PI*f)
			var l := width*(.76+.24*cos(19.71*j+z))
			var r := v-l
			var s := v+l
			if j:
				var g := (j-1)/9.
				var wav := (sin(z+(j-1)*3.726)*p+cos(7.226*z+(j-1)*1.8)*q)*thickness*1.57
				var prev := a.lerp(b,g)+(bend+wav)*sin(PI*g)
				var w := width*(.76+.24*cos(19.71*(j-1)+z))
				for t in [prev-w,prev+w,r,r,prev+w,s]:
					_wire.surface_set_uv(Vector2(f,1. if t==prev+w or t==s else 0.))
					_wire.surface_add_vertex(t)

func _spark() -> void:
	var power := maxf(_wind,maxf(.79*_kick,_stun))
	if power < .13 or not ELECTRODE.has(kind):
		if _arc_node: _arc_node.visible=false
		return
	if not _arc_node:
		_prepare_wire()
	if _arc_state==_state and _arc_node.visible and absf(_time-_arc_clock)<.023:
		return
	_arc_clock = _time
	_arc_state = _state
	_arc_node.visible=true
	_wire.clear_surfaces()
	var color := Vector3(.087,.42,1.) if _stun>.1 else Vector3(.125,.481,1.)
	_arc_mat.set_shader_parameter("charge",color)
	_wire.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_arc_mat)
	var a: Vector3
	var b: Vector3
	var size: float = ELECTRODE[kind]
	if _stun>.1:
		if kind=="wisp":size=.08
		a = _contact("Weak",Vector3(-size,.014,0.))
		b = _contact("Weak",Vector3(size,-.014,0.))
	elif kind=="spider":
		a = _contact("Jaw0", Vector3(.026,-.142,-.38))
		b = _contact("Jaw1", Vector3(-.026,-.142,-.38))
	elif kind=="boss" and _variant!=1:
		a = _location(_mounts.Arc0)
		b = _location(_mounts.Arc1)
	else:
		a = _contact("Port",Vector3(-size,0.,.014))
		b = _contact("Port",Vector3(size,0.,.014))
	var width := lerpf(.028,.077,power)*size
	var field := Vector3(.15*sin(_time*25.7),.17*cos(_time*37.42),-.36)*size
	_wire_strip(a,b,field,width,1.)
	if power>.41:
		_wire_strip(a,b,-field*.67-B*size*.57,width*.49,2.)
	if kind=="boss" and _variant!=1 and _stun==0.:
		a = _contact("Arc0",R*.195)
		b = _contact("Arc1",R*.354)
		_wire_strip(a,b,field,width*.75,3.)
	_wire.surface_end()




func _crew() -> void:
	var t := _time
	var prone := 1. if _state=="prone" else _drop
	var injured := 1. if _state=="injured" else 0.
	var operate := 1. if _state=="console" else 0.
	var listen := 1. if _state=="listen" else 0.
	var seat := 1. if _state=="sit" else 0.
	var kneel := 1. if _state=="kneel" else 0.
	var wave := 1. if _state=="wave" else 0.
	var running := 1. if _state=="run" else smoothstep(1.9,2.8,_speed)
	var stride := TAU*_phase
	var swing := cos(stride-.223)*_move
	var breathing := sin(t*2.03)*(1.-prone)
	var impact := -.137*_hurt-.138*_stun
	var walk := _move
	var weight := .018*sin(stride)*walk+.007*sin(t*1.034)*(1.-prone)
	var height := -.386*seat-.493*kneel-.789*injured+impact
	height += (-.063-.049*running+.036*absf(sin(stride)))*walk
	var offset := Vector3(weight+.052*kneel,height,.012*walk)
	var rootrot := _rot(-.078*running*walk,-swing*.083,.039*swing)
	var lean := -.063*seat-.172*kneel-.173*operate+.189*injured+.21*_hurt-.074*walk-.086*running*walk-.193*_stun
	var twist := .127*swing-.093*wave+.028*sin(t*.86)
	var bank := -.029*swing-.063*wave+.173*injured+.076*_hurt
	if prone>0.:
		# Forward collapse, with separate timing for the chest, arms and hips.
		var knee_buckle := sin(prone*PI)
		offset = Vector3(.074*prone,-.711*prone,.09*knee_buckle)
		rootrot = _rot(-1.545*prone,.07*prone,.033*prone)
		lean = -.281*knee_buckle+.079*prone
		twist = .04*prone
		bank = -.035*prone
	_bone("Hips",rootrot,offset)
	_bone("Chest",_rot(lean+.014*breathing,twist,bank),U*.0038*breathing)
	var gaze := (.144*sin(t*.859)+.06*sin(t*2.319))*(1.-prone)*(1.-wave)
	_bone("Head",_rot(_pitch*.74*(1.-prone)-.51*lean-.069*seat-.148*kneel-.034*prone-.336*operate-.362*injured-.066*listen+.013*breathing,
		gaze-.68*twist+.328*prone-.441*listen,.082*wave+.021*breathing+.097*listen))
	for i in 2:
		var s := float(i*2-1)
		var k := str(i)
		var travel := _step(_phase+.5*i,.137+.132*running,.57-.092*running)
		var foot: Vector3 = _legs[i].c+travel
		var shoe := _rot(-.984*travel.y,-s*.105)
		if seat>0.:
			foot = Vector3(s*.166,.104,-.442+s*.053)
		elif kneel>0.:
			if i==0:
				foot = Vector3(-.186,.204,.223)
				shoe = _rot(-.65,.1)
			else:
				foot = Vector3(.19,.104,-.423)
		elif injured>0.:
			foot = Vector3(s*.217,.104,-.774 if i==0 else -.493)
			shoe = _rot(.0,-s*.26)
		if prone>0.:
			_bone("Leg"+k,_rot(-.023*prone+.58*sin(PI*prone),.1*s*prone,.157*s*prone))
			_bone("Shin"+k,_rot(-.05*prone-1.1*sin(PI*prone)))
			_bone("Foot"+k,_rot(.076*prone,-s*.31*prone,.33*s*prone))
		else:
			_ik(i,rootrot,_at.Hips,offset,foot,shoe,Vector3.FORWARD+R*.047*s)
		var reach := travel.z*1.29-.17*running*walk+.027*sin(t*1.21+s)
		var side := s*(.023*walk-.084)
		var yaw := -.026*s
		var elbow := .789*running*walk+.149*walk+.047*breathing
		var wrist := -.117
		var wrist_yaw := -.087*s
		if seat>0. or kneel>0.:
			reach = .453-.105*kneel
			side = -.18*s
			elbow = .690+.203*kneel
			yaw = .221*s
			wrist = -.56
			wrist_yaw = .18*s
		if wave>0. and i==1:
			reach = 1.817+.068*cos(t*3.163)
			side = .451
			yaw = -.217
			elbow = .916+.113*sin(t*5.893)
			wrist = .119
			wrist_yaw = -.974
		var arm := _rot(reach,yaw,side)
		var hinge := _rot(elbow)
		var hand := _rot(wrist,wrist_yaw)
		if wave>0. and i==1:
			hinge = _rot(elbow,.314*sin(t*5.147),-.236)
			hand = _rot(wrist,wrist_yaw,.262*sin(t*5.147))
		if prone>0.:
			arm = _rot((.016-.254*i)*prone,(-.133+.183*i)*prone,(.79+.42*i)*s*prone)
			hinge = _rot(.116*prone,-.226*s*prone,.29*s*prone)
			hand = _rot(-.107*prone,-.55*s*prone)
		_bone("Arm"+k,arm)
		_bone("Forearm"+k,hinge)
		_bone("Hand"+k,hand)
		if operate>0. or injured>0. or (listen>0. and i==1):
			_crew_hand(i)
	if prone>0.:
		_floor_fall(rootrot,offset)
		if prone>.429:
			for i in 2:_ground_arm(i,smoothstep(.429,.976,prone))

func _ground_arm(i: int,weight:float) -> void:
	# Rest one forearm near the visor while the free arm settles toward the hip.
	var leg := _legs[i+2]
	var ids: Array[int]=[_mounts[leg.hip],_mounts[leg.knee],_mounts[leg.ankle]]
	var wrist_before := _skeleton.get_bone_global_pose(ids[2]).basis*_back
	var wrist_position := _location(ids[2])
	var elbow_position := _location(ids[1])
	var shoulder := _location(ids[0])
	var parent := _skeleton.get_bone_global_pose(_mounts.Chest)
	var frame := parent.basis*_back
	var delta: Vector3=parent.origin-_at.Chest
	var s := float(2*i-1)
	var target := Vector3(-.34,.065,-.713) if i==0 else Vector3(.503,.066,-.062)
	target=wrist_position.lerp(target,weight)
	target.y+=.085*sin(weight*PI)
	var pole := Vector3(-.71,-.03,1.) if i==0 else Vector3(.66,-.21,-.754)
	var fingers := Vector3(.217,-.027,-.93) if i==0 else Vector3(-.177,-.03,.937)
	var palm := Basis(s*U,-fingers.normalized(),Vector3.ZERO)
	palm.z=palm.x.cross(palm.y).normalized()
	palm.x=palm.y.cross(palm.z).normalized()
	var u:=shoulder.direction_to(wrist_position)
	var elbow_dir:=(elbow_position-shoulder).slide(u).normalized()
	var bend:=elbow_dir.slerp(pole.normalized(),weight)
	_ik(i+2,frame,_at.Chest,delta,target,wrist_before.slerp(palm,weight),bend)



func _crew_hand(i: int) -> void:
	var t := _time
	var s := float(i*2-1)
	var shoulder: int = _mounts.Chest
	var parent_xf := _skeleton.get_bone_global_pose(shoulder)
	var frame := parent_xf.basis*_back
	var delta: Vector3 = parent_xf.origin-_at.Chest
	var hand: Vector3
	var facing: Basis
	var pole := Vector3(s*.31,-1.,.197)
	if _state=="console":
		var tap := smoothstep(.21,.95,sin(6.13*t+i*2.))
		hand = Vector3(s*(.167+.046*sin(t*2.21+i)),1.161-.025*tap,-.455-.028*sin(t*3.156+i))
		facing = _rot(1.092-.157*tap,.17*s)*_rot(0.,1.07*s)
	elif _state=="listen":
		hand = _contact("Head", Vector3(.186,.031,-.013))
		facing = frame*_rot(2.873,.41,-.188)
		pole = Vector3(1.,-.41,-.461)
	else:
		if i==1:
			hand = Vector3(.109,.429,-.235)
			facing = _rot(1.419,1.22,-.041)
			pole = Vector3(1.,-.61,-.24)
		else:
			hand = Vector3(-.451,.104,.289)
			facing = _rot(1.226,.836,.038)
			pole = Vector3(-1.,-.19,.31)
	_ik(i+2,frame,_at.Chest,delta,hand,facing,pole)

func _floor_fall(rootrot: Basis,offset: Vector3) -> void:
	var lowest := 1.
	for i in 2:
		var k := str(i)
		for z in [-.19,.081]:
			for x in [-.05,.05]:
				lowest=minf(lowest,_contact("Foot"+k,Vector3(x,-.104,z)).y)
		lowest=minf(lowest,_contact("Shin"+k,Vector3(0.,-.021,-.11)).y)
		lowest=minf(lowest,_contact("Hand"+k,Vector3(0.,-.141,-.045)).y)
	lowest=minf(lowest,_contact("Head",Vector3(.09,.049,-.217)).y)
	lowest=minf(lowest,_contact("Head",Vector3(-.09,.049,-.191)).y)
	lowest=minf(lowest,_contact("Chest",Vector3(.04,.09,-.211)).y)
	_bone("Hips",rootrot,offset+U*clampf(.018-lowest,-.044,.267))


# Subsea equipment is authored facing local +Z. Bodies do not drive the hoist.
var _hatch := 0.
var _traction := 0.
var _glass: StandardMaterial3D
var _glass_alpha := .52

func anchor(anchor_name: String) -> Vector3:
	if _mounts.has(anchor_name):
		return _location(_mounts[anchor_name])
	return Vector3.ZERO

func cable_anchor() -> Vector3:
	return anchor("Cable")

func hatch_center() -> Vector3:
	return anchor("Weak") if kind=="bell" else Vector3.ZERO

func get_hatch() -> float:
	return _hatch

func set_hatch(amount: float) -> void:
	if kind!="bell" or not _skeleton: return
	_hatch=clampf(amount,0.,1.)
	var dogs := smoothstep(.0,.24,_hatch)
	var swing := smoothstep(.207,1.,_hatch)
	var stairs := smoothstep(.0,.321,_hatch)
	_bone("Step",_rot(1.275*(1.-stairs)))
	_bone("Door",_rot(0.,1.834*swing))
	_bone("Lock",_rot(0.,0.,-3.74*dogs))
	for i in 4:
		_bone("Dog"+str(i),Basis.IDENTITY,R*((1. if i<2 else -1.)*.138*dogs))

func set_window_opacity(value: float) -> void:
	_glass_alpha = clampf(value,0.,1.)
	if _glass:
		_glass.albedo_color = Color(.105,.247,.292,_glass_alpha)

func _glaze() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,5):
		var yaw := TAU*i/5.
		var u := Vector3(cos(yaw),0.,-sin(yaw))
		var n := Vector3(sin(yaw),0.,cos(yaw))
		var p := n*1.631+U*2.477
		for j in 32:
			var a := TAU*j/32.
			var b := TAU*(j+1)/32.
			surface.set_normal(n)
			surface.add_vertex(p)
			surface.add_vertex(p+.313*(u*cos(b)+U*sin(b)))
			surface.add_vertex(p+.313*(u*cos(a)+U*sin(a)))
	var panes := MeshInstance3D.new()
	panes.name="ObservationGlass"
	panes.mesh=surface.commit()
	panes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass=StandardMaterial3D.new()
	_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	_glass.metallic=.36
	_glass.roughness=.091
	set_window_opacity(.52)
	panes.material_override=_glass
	_model.add_child(panes)

func _propulsion(t: float, throttle: float, count: int) -> void:
	if _rotor_last>=0.:
		_traction=fposmod(_traction+clampf(t-_rotor_last,0.,.12)*throttle*39.,TAU)
	_rotor_last=t
	for i in count:
		var spin := _traction*float(2*(i%2)-1)
		_bone("Thruster"+str(i), _rot(spin if i>=4 else 0.,spin if i==2 or i==3 else 0.,spin if i<2 else 0.))

func _bell(options: Dictionary) -> void:
	if options.has("hatch"):
		set_hatch(options.hatch)
	elif _state in ["opening","open"]:
		set_hatch(_phase if _state=="opening" else 1.)
	elif _state in ["closing","closed"]:
		set_hatch(1.-_phase if _state=="closing" else 0.)
	if options.has("window_opacity") and not is_equal_approx(_glass_alpha,options.window_opacity):
		set_window_opacity(options.window_opacity)
	var throttle := clampf(options.get("throttle",_speed*.33),-1.,1.)
	_propulsion(_time,throttle,4)




func probe_tip() -> Vector3:
	if kind=="rov":return (anchor("Tip0")+anchor("Tip1"))*.5
	return muzzle()

func camera_anchor() -> Vector3:
	return weakspot()

func camera_direction() -> Vector3:
	if kind=="rov":return (_skeleton.get_bone_global_pose(_mounts.Gimbal).basis*_back*B).normalized()
	return Vector3.FORWARD

func _rov(options: Dictionary) -> void:
	var f := _phase
	var scan := 1. if _state=="scan" else 0.
	var extent := 0.
	var grip := .89
	if _state=="sample":
		extent = smoothstep(0.,.46,f)*(1.-smoothstep(.682,1.,f))
		grip = maxf(1.-smoothstep(.0,.21,f),smoothstep(.46,.67,f))
	elif _state in ["deploy","grab","release"]:
		extent = smoothstep(0.,1.,f) if _state=="deploy" else 1.
		grip = smoothstep(0.,1.,f) if _state=="grab" else 0.
	extent=clampf(options.get("extend",extent),0.,1.)
	grip=clampf(options.get("grip",grip),0.,1.)
	var pan := clampf(options.get("sensor_yaw",.461*sin(_time*1.15)*scan),-.82,.82)
	var pitch := clampf(_pitch + .167*cos(_time*1.73)*scan,-.658,.562)
	var tool := clampf(options.get("probe_pitch",-.056*extent),-.147,.307)
	_bone("Gimbal",_rot(-pitch,pan))
	var shoulder := .303-.916*extent
	_bone("Boom",_rot(-.28*tool,shoulder))
	_bone("Elbow",_rot(-tool*.72,-shoulder))
	_bone("Wrist",_rot(-.13*tool,-.035))
	for i in 2:
		_bone("Claw"+str(i),_rot(0.,float(2*i-1)*lerpf(.49,-.072,grip)))
	var throttle := clampf(options.get("throttle",_speed*.49+.147*scan),-1.,1.)
	_propulsion(_time,throttle,6)












