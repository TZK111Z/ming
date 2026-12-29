extends "res://assets/machines/rig.gd"
## Specialized industrial threats. Parent AI retains heading, collision and travel.
const AUX_STRIDES := {"cutter":1.753,"bulwark":BELT_LENGTH,"condor":1.0}
var _open := 0.
var _travel_phase := 0.
var _reel_angle := 0.

func equipment_types() -> Dictionary:
	return AUX_STRIDES

func armor_open() -> float:
	return _open

func _pose_attachment(options: Dictionary) -> void:
	if _state in ["move","run","walk"]: _travel_phase=_phase
	if _rotor_last<0.:
		_travel_phase=0.
		_reel_angle=0.
		_open=0.
	match kind:
		"cutter":_cutter()
		"bulwark":_bulwark()
		"condor":_condor(options)

func _cutter() -> void:
	var t := _time
	var live := (1.-_drop)
	var running := _move
	var rise := .0095*sin(t*2.28)*live
	var dip := .092*_wind-.078*_drive+.094*_hurt-.157*_drop-.089*_stun
	var bank := (.012*sin(t*3.73)*running+.038*_hurt+.014*sin(31.*t)*_stun)*live
	_bone("Core",_rot(dip+rise,0.,bank),U*(absf(bank)*.229+.022*_kick))
	for i in 2:
		_bone("Wheel"+str(i),_rot(-TAU*_travel_phase))
	var aim := 0. if _alert else .117*sin(1.923*t)*live
	_bone("Head",_rot(clampf(.68*_pitch-dip,-.28,.424)-.513*_drop-.167*_stun,aim))
	_bone("Slide",_rot(.094*_wind+.031*_kick),B*(.017*_wind-.169*_drive+.026*_drop))
	if _rotor_last>=0.:
		var rpm := 2.11+12.19*running+38.21*_wind+56.67*_drive+7.14*float(_angry)
		_rotor_angle=fposmod(_rotor_angle+clampf(t-_rotor_last,0.,.091)*rpm*live*(1.-_stun*.87),TAU)
	_rotor_last=t
	_bone("Saw",_rot(0.,-_rotor_angle))


## Shield boxes are in rig space, aligned to plate axes. Side -1 is local -X.
const SHIELD_SIZE := Vector3(.643,.817,.193)
const BELT_PITCH := .258
const BELT_RUN := .828
const BELT_LENGTH := BELT_RUN*2.+TAU*BELT_PITCH

func shield_transform(side: int) -> Transform3D:
	if kind!="bulwark" or not _skeleton:
		return Transform3D.IDENTITY
	var id: int = _mounts["Shield0" if side<0 else "Shield1"]
	var frame := _skeleton.get_bone_global_pose(id)
	frame.basis = frame.basis*_back
	return frame.translated_local(Vector3(.331 if side<0 else -.331,0.,-.032))

func _tread_frame(t: float) -> Vector3:
	# Angle, height and depth of a rigid shoe along two straight runs and two half-circles.
	var d := fposmod(t,1.)*BELT_LENGTH
	if d<BELT_RUN:
		return Vector3(0.,.292+BELT_PITCH,.464-d)
	if d<BELT_LENGTH*.5:
		var a := (d-BELT_RUN)/BELT_PITCH
		return Vector3(-a,.292+BELT_PITCH*cos(a),-.364-BELT_PITCH*sin(a))
	d-=BELT_LENGTH*.5
	if d<BELT_RUN:
		return Vector3(-PI,.292-BELT_PITCH,-.364+d)
	var a := (d-BELT_RUN)/BELT_PITCH
	return Vector3(-PI-a,.292-BELT_PITCH*cos(a),.464+BELT_PITCH*sin(a))

var _link_phase := -1.
func _bulwark() -> void:
	var t := _time
	var live := 1.-_drop
	# Phase is one complete turn of the belt, exactly two revolutions per sprocket.
	if _link_phase!=_travel_phase or _rotor_last<0.:
		_link_phase=_travel_phase
		for j in 32:
			var key := "Track"+str(j)
			var f := float(j)/32.
			var point := _tread_frame(f+_link_phase)
			_bone(key,_rot(point.x-_tread_frame(f).x),Vector3(0.,point.y,point.z)-_at[key])
		for j in 2:_bone("Sprocket"+str(j),_rot(-2.*TAU*_link_phase))
	_rotor_last=t
	_open = _stun
	if _state=="windup": _open=smoothstep(.04,.754,_phase)
	if _state=="attack": _open=1.
	if _state=="recover": _open=1.-smoothstep(.168,.941,_phase)
	if _state=="death": _open=.912*_drop
	var charge := _wind+_drive
	var heavy := float(_variant==2)
	var punch := _kick*(1.-.68*float(_variant==1))
	var spin := .007*sin(t*4.49)*live+.008*sin(23.2*t)*_move-.044*_drive+.069*_wind+.115*_drop
	var tilt := .044*_hurt+.02*_stun*sin(t*35.)+.011*sin(t*6.3)*_move-.157*_drop
	var rise := .009*sin(31.94*t)*_move+.009*_wind-.056*_drop
	_bone("Core",_rot(spin,.026*_hurt,tilt),U*rise + B*(.043*_wind-.092*punch+.039*_hurt+.034*_drop))
	for i in 2:
		var sign_x := -1. if i==0 else 1.
		var twist := _open*(1.93+.086*heavy+.095*_stun+.015*sin(t*33.)*_stun)
		if _drop>0.:twist*=1.+.21*sign_x
		_bone("Shield"+str(i),_rot(0.,-sign_x*twist))
	# Let the two armoured leaves unlock before moving the pneumatic piston.
	var exposed := smoothstep(.451,.985,_open)*live
	var aim := clampf(_pitch,-.329,.729)*exposed
	_bone("Breech",_rot(aim))
	_bone("PortSlide",Basis.IDENTITY,-B*(.191*exposed-.101*_kick))
	# The lower edge stays above the running plane, even at maximum bite.
	var bite := (.051+.035*heavy)*_wind-.037*_drive+.016*_move-.045*_drop
	_bone("Blade",_rot(bite),-B*(.097*punch+.048*_drive)+U*(.017*charge))
	for i in 2:_drive_servo(i)




## Condor. All named frames are local to the rig. A Godot SpotLight3D placed
## at either beam frame will follow its lens with -Z as its optical direction.
func _attachment_frame(key: String) -> Transform3D:
	if not _mounts.has(key) or not _skeleton:
		return Transform3D.IDENTITY
	var frame := _skeleton.get_bone_global_pose(_mounts[key])
	frame.basis=frame.basis*_back
	return frame

func searchlight_transform(side: int) -> Transform3D:
	return _attachment_frame("Beam0" if side<0 else "Beam1")

func hook_tip() -> Vector3:
	return anchor("HookTip")

func tether_tip() -> Vector3:
	return anchor("DartTip")

func tether_active() -> bool:
	return kind=="condor" and _deployed

const LINE_LINKS := 12
var _deployed := false
var _airframe: MeshInstance3D
var _line_margin := .0
func _lifeline(options: Dictionary, reset: bool) -> void:
	var active := _state=="attack" and bool(options.get("tether",_variant==1))
	var amount := .0
	if active:
		amount = smoothstep(.021,.332,_phase)*(1.-smoothstep(.623,.996,_phase))
	if options.has("tether_extension") and _state!="death":
		amount=clampf(options.tether_extension,.0,1.)
	if not _deployed and not reset and amount==.0:
		return
	_deployed=amount>.0
	var port := _attachment_frame("Port")
	var reverse := port.basis.transposed()
	var aim: Vector3 = options.get("tether_target",port.origin-port.basis.z*4.32)
	var end := reverse*(aim-port.origin)
	if end.length()<.247:
		end=-B*.247
	end=end.limit_length(24.)
	var dir := end.normalized()
	var dart_at := (-B*.081).lerp(end-dir*.159,amount)
	var bearing := Basis(Quaternion(-B,dir)).slerp(Basis.IDENTITY,1.-amount)
	_bone("Dart",bearing,dart_at+B*.081)
	for i in 2:
		_bone("Catch"+str(i),_rot(0.,(2.*i-1.)*.769*amount))
	var slack := minf(.538,dart_at.length()*.046)*amount
	var sway := reverse*(-U+R*.23*sin(_time*5.4))*slack
	for i in LINE_LINKS+1:
		var ratio := float(i)/LINE_LINKS
		var pt := dart_at*ratio+sway*4.*ratio*(1.-ratio)
		var tangent := (dart_at+sway*4.*(1.-ratio*2.)).normalized()
		if tangent.length_squared()<.5:tangent=-B
		_bone("Line"+str(i),Basis(Quaternion(-B,tangent)),pt+B*.081*ratio)

func _condor(options: Dictionary) -> void:
	var t := _time
	var live := 1.-_drop
	var armed := _variant==1
	var start := _rotor_last<0.
	var rush := 1. if _variant==0 else .31
	if start:
		_airframe=_model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		_deployed=false
		_line_margin=0.
	else:
		var thrust := 43.+8.24*_move+9.45*_wind+3.17*float(_angry)+8.91*_kick
		_rotor_angle=fposmod(_rotor_angle+clampf(t-_rotor_last,.0,.1)*thrust*live*(1.-.731*_stun),TAU)
	_rotor_last=t
	# Nose drops during translation. Correct the optical bench independently.
	var idle := (sin(t*1.634)+.284*sin(t*3.387))*.051
	var pitch := (-.125*_move+.036*sin(t*1.78)+.063*_wind-.194*_drive*rush
		+.141*_hurt-.143*_stun+.075*_kick*float(armed))*live-.113*_drop
	var yaw := (.043*sin(t*1.12)-.128*_hurt)*live-.222*_drop
	var bank := (.029*sin(t*2.416)+.032*_move*sin(t*3.09)+.159*_hurt
		+.137*sin(t*12.58)*_stun)*live+.15*_drop
	var body := _rot(pitch,yaw,bank)
	var shift := Vector3(.044*sin(t*1.891)*live,
		(.053+idle+.087*_wind-.102*_drive-.021*_stun)*live-.099*_drop,
		(.117*_wind-.19*rush*_drive+.106*_kick*float(armed))*live)
	_bone("Core",body,shift)
	for j in 4:
		var s := -1. if j<2 else 1.
		var fore := 1. if j%2 else -1.
		var tilt := (-.135*_move-.139*rush*_drive+.051*sin(t*1.923+s)*fore
			+.095*_wind+.095*_stun*sin(t*18.+j))*live
		tilt+=_drop*(.322*s-.391*fore)
		_bone("Pod"+str(j),_rot(tilt,.0,(-bank*.5+.027*sin(t*1.16+fore))*live-.144*s*_drop))
		_bone("Rotor"+str(j),_rot(.0,s*fore*_rotor_angle))
	# Both runners level out on touchdown. Oleo sleeves and pistons follow separately.
	for i in 2:
		var sign_x := -1. if i==0 else 1.
		var key := "LegRail"+str(i)
		var current: Vector3 = _at.Core+shift+body*(_at[key]-_at.Core)
		var target := Vector3(sign_x*.665,.061,.118*sign_x)
		var foot := _rot(0.,-.216-sign_x*.119,0.)
		var gait := Basis.IDENTITY.slerp(body.transposed()*foot,_drop)
		var landing := (target-current)*_drop+U*.078*sin(PI*_drop)
		_bone(key,gait,body.transposed()*landing)
	for i in 4:_drive_servo(i)
	var search := 0. if _alert else .186*sin(t*1.516)
	var sight := clampf(_pitch-pitch-.026+.071*_kick,-.837,.426)
	_bone("Cradle",_rot(sight*live-.245*_drop-.174*_stun,search*live-yaw*.76,-bank*.754))
	_bone("Barrel",Basis.IDENTITY,B*(-.053*_wind+.114*_kick+.028*_drop))
	for i in 2:
		var side := -1. if i==0 else 1.
		var down := -.29+.055*sin(t*2.12+side) if not _alert else -.026
		_bone("Lamp"+str(i),_rot((sight+down)*live-.619*_drop,search*live-yaw+side*.106,-bank*.6))
	# Working rescue winch and unpowered pendulum under the belly.
	var extra := clampf(options.get("hoist_length",.0),.0,8.)*live
	var line := .178+extra
	var swing := .151*sin(t*2.769)*live+.489*_move+.281*_drive-.321*_wind
	var lean := .187*sin(t*1.73)*live+.201*_hurt+.684*_drop
	var lower := _rot(swing,0.,lean)
	var orient := body.transposed()*lower
	var displacement := U*.178-orient.y*line
	displacement+=body.transposed()*U*.119*_drop
	_bone("Hook",orient,displacement)
	_reel_angle=extra/.145
	_bone("Winch",_rot(-_reel_angle))
	_lifeline(options,start)
	var margin := maxf(1.,ceilf(extra))
	if _deployed:margin=maxf(margin,ceilf(tether_tip().length()))
	if margin!=_line_margin:
		_line_margin=margin
		_airframe.extra_cull_margin=_line_margin



