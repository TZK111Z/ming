extends RefCounted
## One physical vehicle and two distinct lines. The steel pendant is retrieved.
## The orange service line runs all the way from the NR-18 to the live H42 socket.
const Crane=preload("res://assets/machines/launch.gd")
const Vehicle=preload("res://assets/machines/twin_rov.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.BACK
const STOP=3.375
const FLY=8.875
const PILOT=617./24.
const END=28.5
const HZ=120.
const BAIL=.888
const SOCKET=Vector3(.0,13.42,-35.2)
const GLIDE=Vector4(-.125,-.179,.213,-.071)
var crane:Crane
var head:Vehicle
var release:Transform3D
var course:=.07677189127
var table:=PackedFloat32Array()
var ahead:=.0
var dive:=.0
var run:=.0
var helm:=.0
var command:=Vector3.ZERO
var last:=-1.
var strain:=.0

static func crane_at(t:float)->float:
	if t<STOP:return minf(32.3,31.12+t)
	return minf(Crane.CYCLE_SECONDS,Crane.LOWER_STOP+(t-STOP)) if t<4.385 else minf(Crane.CYCLE_SECONDS,Crane.PIN_CLEAR+(t-4.385))

static func _s(t:float)->float:
	t=clampf(t,.0,1.)
	return t*t*t*(10.+t*(6.*t-15.))

static func _acc(t:float,rise:float)->float:
	if t<=.0:return .0
	if t>=rise:return t-.5*rise
	var u:=t/rise
	# Integral of the minimum-jerk speed envelope.
	return rise*u*u*u*u*(2.5+u*(u-3.))

func build(gear:Crane,azimuth:float)->void:
	crane=gear
	course=azimuth
	crane.position=SOCKET
	crane.setup()
	head=crane.vehicle
	crane._light.hide()
	for obj:MeshInstance3D in crane._model.find_children("*","MeshInstance3D",true,false):
		obj.extra_cull_margin=18.
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crane.cycle(Crane.CYCLE_SECONDS)
	release=Transform3D(Basis.IDENTITY,SOCKET)*crane.vehicle_frame
	ahead=-release.origin.z/(_acc(END-FLY,3.9)-_acc(END-23.,5.5))
	dive=(release.origin.y-.004114)/(_acc(END-FLY,2.61)-_acc(END-22.47,5.63))
	_bake()

func z_speed(t:float)->float:
	return ahead*(_s((t-FLY)/3.9)-_s((t-23.)/5.5))

func y_speed(t:float)->float:
	return -dive*(_s((t-FLY)/2.61)-_s((t-22.47)/5.63))

func yaw_at(t:float)->float:
	return -.109+.074*_s((t-10.3)/4.5)+(.035+course)*_s((t-15.15)/5.23)+.049*sin(PI*_s((t-19.49)/6.09))

func demand(t:float)->Vector4:
	var f:=z_speed(t+.426)
	var sinking:=y_speed(t+.364)
	var v:=clampf(f/ahead,.0,1.)
	var effort:=f*.534+.119*sin(PI*clampf((t-8.9)/4.12,.0,1.))
	# Counter-thrust catches the vessel before the console handover.
	effort-=.322*sin(PI*_s((t-24.74)/3.635))
	var yaw:=(yaw_at(t+.42)-yaw_at(t+.28))/.14
	var side:=.047*v*cos(1.2+t*.84)
	return GLIDE.lerp(Vector4(side,sinking*1.048,effort,yaw*1.272),_s((t-FLY)/1.578))

func _bake()->void:
	# Sample the original six motor equations, preserving each signed propeller phase.
	var count:=ceili((END-FLY)*HZ)+3
	table.resize(count*12)
	var phase:=head._rotations.duplicate()
	var rpm:=head._rpm.duplicate()
	for idx in count:
		var inputs:=demand(FLY+idx/HZ)
		for i in 6:
			var side:=1. if i%2 else -1.
			var level:=inputs.z-side*inputs.w*.682 if i<2 else (inputs.y if i<4 else inputs.x+.394*inputs.w)
			if idx:
				rpm[i]=lerpf(rpm[i],390.*level,1.-exp(-9.6/HZ))
				phase[i]=fposmod(phase[i]+rpm[i]*side*TAU/(60.*HZ),TAU)
			table[idx*12+i]=phase[i]
			table[idx*12+i+6]=rpm[i]

func frame(t:float)->Transform3D:
	var a:=maxf(.0,t-FLY)
	var z:=release.origin.z+ahead*(_acc(a,3.9)-_acc(t-23.,5.5))
	var y:=release.origin.y-dive*(_acc(a,2.61)-_acc(t-22.47,5.63))
	var drift:=_s((t-10.1)/5.3)
	var x:=release.origin.x-.586*drift+(.586-release.origin.x)*_s((t-15.18)/12.84)
	var blend:=_s((END-t)/4.07)
	var speed:=z_speed(t)/ahead
	var wake:=sin(a*1.96)*exp(-a*1.39)
	x+=.0257*wake*blend
	z-=.0249*wake*blend
	y+=.0219*(sin(a*1.35-.48)+.461779)*speed+.006*wake*blend
	var pitch:=lerpf(-.053,.086,_s(a/2.83))*blend+.018*sin(a*1.41)*speed
	var roll:=lerpf(-.0259015,.0,_s(a/2.19))*blend+speed*(.013*cos(1.128*a)-.031*sin(.56*a))
	var heading:=yaw_at(t)
	return Transform3D(Basis.from_euler(Vector3(pitch,heading,roll)),Vector3(x,y,z))

func camera_pitch(t:float)->float:
	return -.332+.205*_s((t-9.)/4.12)+.199*sin(PI*_s((t-13.31)/3.83))+.16*sin(PI*_s((t-17.16)/4.22))-.05*_s((t-22.12)/4.3)

func _motors(t:float,clock:float)->void:
	var tick:=(t-FLY)*HZ
	var i:=floori(tick)
	var at:=i*12
	head._engine_last=clock
	for n in 6:
		head._rpm[n]=lerpf(table[at+6+n],table[at+18+n],tick-i)
		head._rotations[n]=lerp_angle(table[at+n],table[at+12+n],tick-i)

func _cable(t:float,body:Transform3D)->void:
	var v:=body.translated(-SOCKET)
	crane.vehicle_frame=v
	var path:=crane._wrap(Crane.CORE+R*1.021,Crane.SERVICE,.251)
	var anchor:=path[-1]
	var tip:=v*head.cable_anchor()
	var f:=_s((t-9.19)/4.36)
	var source:=crane._service_curve(anchor,tip,Crane.CYCLE_SECONDS+t-FLY)
	# A flexible stinger dips below the two cross beams. The final tangent follows
	# the strain-relief boot, so the swivel is always loaded in its own plane.
	var d:=maxf(.67,tip.z-anchor.z)
	var length:=clampf(d/22.66,.0,1.)
	# The service line leaves the roller vertically. A nearly circular lower
	# bend turns the paid-out line into a shallow sag behind the vehicle.
	var radius:=minf(.466*d,4.357)
	var y:=minf(-7.761,tip.y+.619+.689*length)
	var deep:=Vector3(.831+.123*sin(.409*t),y+radius,anchor.z+.061)
	var bias:=Vector3(-.271-.397*length,.0,radius)
	var neck:=deep-U*radius+bias
	var side:=tip-neck
	side.y=.0
	var exit:=v.basis*Vector3(.152,.761,-.749)
	for j in range(1,53):
		var u:=.5-.5*cos(PI*j/52.)
		var p:Vector3
		if u<.33:
			p=anchor.bezier_interpolate(anchor-U*3.14,deep+U*3.814,deep,u/.33)
		elif u<.60:
			p=deep.bezier_interpolate(deep-U*(.5523*radius),neck-.5523*bias,neck,(u-.33)/.27)
		else:
			p=neck.bezier_interpolate(neck+.379*side,tip+exit*clampf(d*.111,.194,1.326),tip,(u-.60)/.40)
		var k:=float(j)*32./52.
		var lo:=mini(31,floori(k))
		p=source[lo].lerp(source[lo+1],k-lo).lerp(p,f)
		path.append(p)
	path[-1]=tip
	crane.lead_path=path
	crane.lead_payout=crane._tube(path,.0156,crane._lead)
	strain=crane.lead_payout
	crane._bone("Drum1",Basis(R,strain/.389))

func seek(t:float,water)->void:
	var pilot:=t>=PILOT
	crane.visible=true
	if t<=FLY:
		if last>FLY:crane._last_clock=-1.
		crane.cycle(crane_at(t))
		run=.0
		helm=.0
		strain=crane.lead_payout
		command=Vector3(head.thruster_level(4),head.thruster_level(2),.5*(head.thruster_level(0)+head.thruster_level(1)))
	else:
		if last<FLY:crane.cycle(Crane.CYCLE_SECONDS)
		var inputs:=demand(t)
		command=Vector3(inputs.x,inputs.y,inputs.z)
		helm=inputs.w
		run=z_speed(t)
		var look:=camera_pitch(t)
		var body:=frame(t)
		var clock:=t-END
		if not pilot:
			var period:=TAU/5.885
			var phase:=wrapf(Crane.CYCLE_SECONDS-clock+t-FLY,-.5*period,.5*period)
			clock+=phase*(1.-_s((t-FLY)/14.))
		_motors(t,clock)
		if pilot:
			water.take(body,course,look,command,helm,run,clock)
			# The automatic open-water preset stows the yoke. Retain the last
			# NR-18 detent while the paid-out service lead is still installed.
			head._shackle=BAIL
			head._bone("Sling",Basis(R,-1.646*(1.-BAIL)))
			if head._tether:head._tether.visible=false
			_cable(t,head.transform)
		else:
			head.transform=body
			var sweep:=.201*sin(PI*_s((t-13.47)/4.208))-.254*sin(PI*_s((t-17.58)/3.712))
			var direction:=Vector3(sweep*3.415,.3+sin(look)*4.2,4.983)
			var lamp:=1.114-.419*_s((t-FLY)/2.74)+.305*_s((t-13.)/4.68)
			head.pose("move",.0,run,clock,{"sling":BAIL,"lamp":lamp,
				"thrust":command,"helm":helm,"camera_pitch":look,"sensor_pitch":clampf(look-.065,-.613,.167),
				"camera_yaw":sweep*.539,"sensor_yaw":sweep,"focus":direction})
			_cable(t,body)
	last=t
