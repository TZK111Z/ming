extends Node3D
## Quay 03, remote crane. The operating key locks one function at a time.
## Travel is in seconds along an absolute Blender rig path; slew and line speed
## are ramped, not start-stop. Program values are plain save-compatible numbers.
const C=preload("res://core/controls.gd")
const STOPS:=[.8,5.4,14.8,20.4,32.3,37.8]
const SPEED:=[.978,.879,.817,1.]
const PHASES:=["起吊","回转","伸臂","下放","脱钩","交接"]
const KEYS:=[C.FORWARD,C.RIGHT,C.FORWARD,C.BACK]
const VECTORS:=[Vector2(0,1),Vector2.RIGHT,Vector2(0,1),Vector2(0,-1)]
const NOTES:=["将 H42 提离停放架","越过护栏，转向海面","液压臂伸至放潜区","把黄钩送到水面下","等锁销拔出，收回空钩","缆绳接通"]
const JOYSTICK:=["左摇杆 ↑","左摇杆 →","左摇杆 ↑","左摇杆 ↓"]
const CAMERAS:=["随动","吊台全景","吊索特写"]
var q:Dictionary
var rig
var anchor:Transform3D
var before:=.0
var cue:=""
var cue_time:=.0
var axis_id:=0
var stroke:=0.
var rate:=0.
var drifting:=.0
var autohold:=false

func mount(level)->void:
	var layout:Dictionary=level.data.encounters.quay
	anchor=Transform3D(Basis(Vector3.UP,float(layout.yaw)),layout.center)
	if not level.program.has("derrick"):
		level.program.derrick={"on":false,"step":0,"travel":.0,"speed":.0,"angle":.0,"angular":.0,"tension":.0,
			"cam":0,"armed":false,"age":.0,"steady":.0,"total":.0,"wash":-10.,"last":.0}
	q=level.program.derrick
	q.cam=clampi(int(q.cam),0,2)
	q.step=clampi(int(q.step),0,5)
	q.travel=clampf(float(q.travel),.0,STOPS[-1])
	before=q.travel
	if level.used.get("handle",false):
		q.step=5
		q.on=false
		q.travel=STOPS[-1]
		before=q.travel
	_sync()
	if not level.visual:return
	global_transform=anchor
	_build_gear(level)
	if q.on:_camera(level,q.travel)

func enter(level)->void:
	q.on=true
	if float(q.tension)<.001:q.tension=.516
	q.armed=false
	q.travel=maxf(q.travel,STOPS[0])
	q.age=.0
	q.speed=.0
	before=q.travel
	cue_time=.0
	level.prompt={}
	level._push(["sound","k26_switch"])
	level.autosave=true
	_sync()

func _notice(words:String,seconds:=1.67)->void:
	cue=words
	cue_time=seconds

func active()->bool:return q.on

func _sync()->void:
	axis_id=clampi(q.step,0,4)
	var lo:float=STOPS[axis_id]
	var hi:float=STOPS[axis_id+1]
	stroke=clampf((float(q.travel)-lo)/(hi-lo),.0,1.)
	rate=absf(q.speed)
	drifting=absf(float(q.angle))+.247*absf(float(q.angular))
	autohold=q.step<=3 and q.steady>=.294

func axis()->Vector2:
	if axis_id>3:return Vector2.ZERO
	return VECTORS[axis_id]

func _s_curve(start:float,stop:float,x:float)->float:
	var u:=clampf((x-start)/(stop-start),.0,1.)
	return u*u*u*(10.+u*(-15.+6.*u))

func reading()->String:
	var d:float=q.travel
	match axis_id:
		0:return "%04.2f m"%lerpf(.54,3.55,_s_curve(.8,5.4,d))
		1:return "%05.1f°"%(90.*_s_curve(5.4,14.8,d))
		2:return "%05.2f m"%lerpf(7.20,11.581,_s_curve(14.8,20.4,d))
		3:return "%+05.2f m"%(3.55-10.95*smoothstep(20.4,32.3,d)+5.42)
		_:return "H42"
func setpoint()->String:
	return ["3.55 m","90.0°","11.58 m","−1.98 m","松锁"][axis_id]

func step(level,dt:float,c:C.Command)->void:
	before=q.travel
	if level.flags.get("wave",false) and not q.has("vessel"):q.vessel=level.sector_seconds
	if not q.on:
		if int(q.step)==0 and q.travel<STOPS[0]:
			if level.flags.get("brake",false):
				q.travel=move_toward(q.travel,STOPS[0],dt*1.52)
			elif level.player.busy=="use" and level.interact_id=="brake":
				q.travel=.781*smoothstep(.258,.743,level.player.action_phase())
			else:q.travel=.0
		return
	level.prompt={}
	q.age+=dt
	q.total+=dt
	cue_time=maxf(cue_time-dt,0.)
	if not c.down(C.INTERACT):q.armed=true
	if c.tap(C.SCAN):
		q.cam=posmod(int(q.cam)+1,3)
		level._push(["sound","k26_view"])
	if q.step>=4:
		_release(level,dt)
		return
	if c.tap(C.CROUCH):
		q.on=false
		q.speed=.0
		level._push(["sound","k26_switch"])
		level._push(["hint","行程已锁定   ·   可回到控制台继续作业"])
		level.autosave=true
		return
	var phase:int=q.step
	var start:float=STOPS[phase]
	var limit:float=STOPS[phase+1]
	var axis0:Vector2=VECTORS[phase]
	var pressure:=clampf(c.axes.dot(axis0),-1.,1.)
	var trim0:float=c.axes.dot(Vector2(axis0.y,-axis0.x))
	if q.age<.31:pressure=.0
	if c.down(C.AIM):pressure*=.39
	if absf(pressure)<.071:pressure=.0
	if pressure<.0 and q.travel<=start+.003:
		if q.age>1.75:_notice("已在起点，向反方向推杆",.42)
		pressure=0.
	if pressure>.0 and q.travel>=limit-.0001:pressure=.0
	var previous:float=q.speed
	var torque:=1.472 if absf(pressure)>.01 else 2.18
	q.speed=move_toward(previous,pressure*float(SPEED[phase]),dt*torque)
	var t:float=clampf(float(q.travel)+(float(q.speed)+previous)*.5*dt,start,limit)
	var stroke0:=smoothstep(start,limit,t)
	var motion:float=(stroke0-smoothstep(start,limit,float(q.travel)))/dt
	var speed0:=motion*(limit-start)*.6666667
	var jerk:=clampf((speed0-float(q.last))/dt,-3.7,3.7)
	q.last=speed0
	if t>=limit-.00001 or t<=start+.00001:q.speed=.0
	if t>=limit-.00001 and q.travel<limit-.001*dt:
		level._push(["sound","h42_lock"])
	if absf(q.speed)>.089 and absf(previous)<=.089:level._push(["sound","sea_hoist"])
	if float(q.travel)<29.072 and t>=29.072:
		q.wash=level.sector_seconds
		level._push(["sound","wet_sling"])
	
	q.travel=t
	# A damped pendulum and a wind moment. Lateral input steadies the load.
	var l:=2.21 if phase!=3 else lerpf(2.21,12.47,stroke0)
	var gust:=.222*sin(float(q.total)*1.974)+.133*sin(float(q.total)*3.74)
	var side:=.0 if phase==0 or phase==3 else 1.
	var restoring:=9.81/l
	var damp:=2.31 if pressure==.0 else 1.643
	var forcing:=((1.+side*5.31)*(-jerk)+gust*(1.+absf(speed0)*3.21)-trim0*3.44)
	q.angular+=(forcing-float(q.angle)*restoring-float(q.angular)*damp)*dt
	q.angle=clampf(float(q.angle)+float(q.angular)*dt,-7.4,7.4)
	var shell:=.612
	if phase==3:shell*=lerpf(1.,.132,smoothstep(29.072,30.507,t))
	q.tension=lerpf(float(q.tension),clampf(shell*(1.+.129*jerk)+.024*absf(q.angle),.047,.984),1.-exp(-dt*7.45))
	var still:bool=t>=limit-.0002 and absf(q.speed)<.036 and absf(q.angle)<.688 and absf(q.angular)<.862
	q.steady=float(q.steady)+dt if still else .0
	var was:=autohold
	_sync()
	if autohold and not was:level._push(["sound","h42_find"])
	if c.tap(C.INTERACT) and q.armed:
		if autohold:
			level._push(["sound","h42_snap"])
			q.travel=limit
			q.step+=1
			q.speed=.0
			q.steady=.0
			q.armed=false
			q.age=.0
			q.last=.0
			q.angle=.0
			q.angular=.0
			cue_time=.0
			_sync()
			level.autosave=true
		else:
			_notice("等摆角回到刻度中央" if stroke>.993 else "尚未到达目标刻度")
			level._push(["sound","h42_interlock"])

func _release(level,dt:float)->void:
	var x:float=q.travel
	q.travel=move_toward(q.travel,STOPS[-1],dt)
	if x<32.62 and q.travel>=32.62:level._push(["sound","h42_release"])
	if x<33.43 and q.travel>=33.43:level._push(["sound","sea_hoist"])
	q.tension=lerpf(float(q.tension),.038,1.-exp(-dt*3.271))
	_sync()
	if q.travel>=STOPS[-1]:
		q.on=false
		q.step=5
		q.speed=0.
		level._push(["sound","h42_locked"])
		level._item(level.devices.handle)
		level._commit("handle")
		level.route_delay=.0

var subsurface:Environment
var droplets:MultiMeshInstance3D
var traces:Array=[]
var blue:=false
var equipment_position:=Vector3.ZERO
var was_visible:=false

func _build_gear(level)->void:
	if not ResourceLoader.exists("res://assets/machines/launch.gd"):
		push_error("H42 cargo assembly unavailable")
		return
	rig=load("res://assets/machines/launch.gd").new()
	add_child(rig)
	rig.setup()
	rig.cycle(q.travel,level.sector_seconds)
	subsurface=level.station.light.env.duplicate()
	subsurface.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	subsurface.ambient_light_sky_contribution=.0
	subsurface.ambient_light_color=Color("64a8bb")
	subsurface.ambient_light_energy=.74
	subsurface.fog_sky_affect=1.
	subsurface.fog_light_color=Color("236579")
	subsurface.fog_light_energy=.54
	subsurface.fog_sun_scatter=.0
	subsurface.fog_density=.108
	subsurface.volumetric_fog_enabled=false
	subsurface.volumetric_fog_temporal_reprojection_enabled=false
	subsurface.adjustment_saturation=.799
	subsurface.tonemap_exposure=.938
	_spray()
	_ship_lights()

func _spray()->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("b9dae8")
	mat.roughness=.125
	mat.metallic=.175
	mat.emission_enabled=true
	mat.emission=Color("598590")
	mat.emission_energy_multiplier=.195
	var mesh:=SphereMesh.new()
	mesh.radial_segments=5
	mesh.rings=2
	mesh.material=mat
	var wrap:=MultiMesh.new()
	wrap.transform_format=MultiMesh.TRANSFORM_3D
	wrap.mesh=mesh
	var rng:=RandomNumberGenerator.new()
	rng.seed=52824
	for i in 384:
		var a:=rng.randf_range(-PI,PI)
		var d:=Vector3(sin(a),0.,cos(a))
		var center:=Vector3(d.x*.453,-5.403,11.698+d.z*1.163)
		var speed:=d*rng.randf_range(.238,2.13)+Vector3.UP*rng.randf_range(1.012,3.111)
		var lag:=pow(rng.randf(),1.57)*1.857-.117
		var scale_m:=rng.randf_range(.008,.057)
		if i>250:
			center+=Vector3.DOWN*rng.randf_range(.396,2.123)
			speed=d*.123+Vector3.UP*rng.randf_range(.36,.92)
			lag=rng.randf_range(.413,3.131)
			scale_m*=.608
		traces.append([center,speed,lag,scale_m,i>250])
	wrap.instance_count=traces.size()
	wrap.visible_instance_count=0
	droplets=MultiMeshInstance3D.new()
	droplets.multimesh=wrap
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	droplets.custom_aabb=AABB(Vector3(-4.,-9.,6.41),Vector3(8.,8.,11.))
	add_child(droplets)

func _wash(level)->void:
	var sea=level.harbor.ice
	var age:float=level.sector_seconds-float(q.wash)
	if age<=8.43 and age>=.0:
		var pt:=anchor*Vector3(0.,-5.42,11.698)
		sea.swell.set_shader_parameter("sling",Vector4(pt.x,pt.z,age,1.))
		var n:=0
		var calm:bool=level.player.reduced
		for j in traces.size():
			if calm and j%3!=0:continue
			var item:Array=traces[j]
			var a:float=age-item[2]
			if a<0.:continue
			var p:Vector3=item[0]+item[1]*a
			var d:float=item[3]
			if item[4]:
				if p.y> -5.48:continue
				p+=Vector3(.079*cos(a*3.+j),.0,.038*sin(a*2.731+j))
			else:
				p.y-=4.905*a*a
				if p.y< -5.512:continue
				d*=1.-smoothstep(.412,.697,a)
			if d<.001:continue
			var b:=Basis.IDENTITY.scaled(Vector3(d,d*1.281,d))
			droplets.multimesh.set_instance_transform(n,Transform3D(b,p))
			n+=1
		droplets.multimesh.visible_instance_count=n
		was_visible=true
	elif was_visible:
		droplets.multimesh.visible_instance_count=0
		sea.swell.set_shader_parameter("sling",Vector4.ZERO)
		was_visible=false

func display(level,alpha:float)->void:
	if not rig:return
	var at:=lerpf(before,float(q.travel),alpha)
	rig.cycle(at,level.sector_seconds)
	_wash(level)
	_arrival(level)
	if q.on:_camera(level,at)
	elif blue:_blue(level,false)

func _blue(level,on:bool)->void:
	blue=on
	level.player.camera.environment=subsurface if on else null
	if level.harbor.ice.snow:level.harbor.ice.snow.visible=not on

func _frame(from:Vector3,at:Vector3)->Transform3D:
	return Transform3D(Basis.looking_at(at-from,Vector3.UP),from)

func _camera(level,time:float)->void:
	if not rig:return
	var eye:Camera3D=level.player.camera
	var cargo:Vector3=rig.vehicle_frame.origin
	equipment_position=anchor*cargo
	var look:Transform3D
	var angle:=45.
	var shot:=""
	match int(q.cam):
		1:
			look=_frame(Vector3(-12.61,6.257,17.413),Vector3(1.674,2.491,3.507)+Vector3.DOWN*2.74*smoothstep(21.,31.,time))
			angle=53.
		2:
			if time<27.197:shot="package"
			elif time<30.137:
				look=_frame(Vector3(2.214,-4.837,15.031),Vector3(0.,-5.354,11.733))
				angle=56.
			elif time<33.407:shot="release"
			else:shot="dive"
		_:
			if q.step==0:
				look=_frame(Vector3(10.419,2.059,5.787),Vector3(7.059,cargo.y*.86+1.199,.073))
				angle=46.
			elif q.step==1:
				look=_frame(Vector3(12.485,8.144,15.617),Vector3(2.692,4.376,2.381).lerp(cargo,.443))
				angle=48.
			elif q.step==2:
				look=_frame(Vector3(-9.753,5.668,16.161),Vector3(.193,5.73,5.874).lerp(cargo,.327))
				angle=44.
			elif time<27.838:
				look=_frame(Vector3(6.059,.013,17.121),cargo+Vector3.UP*.935)
				angle=48.
			elif time<30.127:
				look=_frame(Vector3(-2.751,-4.311,15.946),cargo+Vector3.UP*.764)
				angle=45.
			elif time<32.53:
				shot="under"
			elif time<33.4:shot="release"
			else:shot="dive"
	if shot!="":
		look=rig.camera_transform(shot)
		angle=rig.camera_fov(shot)
	eye.global_transform=anchor*look
	eye.fov=angle
	level.player.model.visible=false
	level.player.light.visible=false
	level.player.halo.visible=false
	level.player.impulse_light.visible=false
	var beneath:=eye.global_position.y< -5.44
	if beneath!=blue:_blue(level,beneath)

var strobe:OmniLight3D
var indicator:MeshInstance3D
var port_mat:StandardMaterial3D
var decklight:SpotLight3D
var tracking:OmniLight3D

func _ship_lights()->void:
	port_mat=StandardMaterial3D.new()
	port_mat.albedo_color=Color("9b1d09")
	port_mat.emission_enabled=true
	port_mat.emission=Color("fd2b11")
	port_mat.emission_energy_multiplier=.32
	indicator=MeshInstance3D.new()
	var lens:=CylinderMesh.new()
	lens.top_radius=.093
	lens.bottom_radius=.103
	lens.height=.195
	lens.radial_segments=12
	lens.material=port_mat
	indicator.mesh=lens
	indicator.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	indicator.position=Vector3(13.224,2.998,-1.192)
	add_child(indicator)
	strobe=OmniLight3D.new()
	strobe.position=indicator.position+Vector3.UP*.09
	strobe.omni_range=8.114
	strobe.light_color=Color("ff3813")
	strobe.omni_attenuation=1.41
	strobe.light_volumetric_fog_energy=2.199
	strobe.light_energy=.0
	add_child(strobe)
	decklight=SpotLight3D.new()
	decklight.light_color=Color("ffca87")
	decklight.light_energy=57.11
	decklight.light_specular=.75
	decklight.light_volumetric_fog_energy=.67
	decklight.spot_angle=34.
	decklight.spot_angle_attenuation=1.27
	decklight.spot_attenuation=1.13
	decklight.spot_range=36.71
	decklight.position=Vector3(13.749,8.214,4.172)
	decklight.basis=Basis.looking_at(Vector3(-7.477,-4.663,-3.623),Vector3.UP)
	add_child(decklight)
	tracking=OmniLight3D.new()
	tracking.omni_range=7.128
	tracking.omni_attenuation=1.649
	tracking.light_color=Color("8bcfed")
	tracking.light_energy=1.694
	tracking.light_volumetric_fog_energy=.343
	add_child(tracking)

func _arrival(level)->void:
	var t:=float(level.sector_seconds)
	var live:=q.has("vessel")
	var period:=fposmod(t,2.37)
	var light:=smoothstep(.0,.183,period)*(1.-smoothstep(.33,.59,period)) if live and not level.player.quiet_flash else .49
	if not live:light=.02
	port_mat.emission_energy_multiplier=.561+light*9.3
	strobe.light_energy=light*4.54
	var v=level.harbor.vessel
	if v:
		var raw:=clampf((t-float(q.get("vessel",t)))/23.447,.0,1.)
		var u:=smoothstep(.0,1.,raw)
		var a:=Vector3(-114.012,-5.42,38.785)
		var b:=Vector3(-101.927,-5.42,32.694)
		var c:=Vector3(-88.147,-5.42,24.176)
		var e:=Vector3(-87.456,-5.42,15.766)
		var d:=3.*(b-a)*(1.-u)*(1.-u)+6.*(c-b)*(1.-u)*u+3.*(e-c)*u*u
		v.track_origin=a.bezier_interpolate(b,c,e,u)
		v.heading=atan2(-d.x,-d.z)
		v.speed=6.*raw*(1.-raw)*d.length()/23.447
		v.turn_rate=sin(PI*raw)*.043
	var body:Vector3=rig.vehicle_frame.origin
	var wet:=1.-smoothstep(-6.098,-5.329,body.y)
	decklight.light_energy=lerpf(57.11,23.17,smoothstep(25.42,31.164,q.travel))
	tracking.position=body+Vector3(-1.162,1.93-wet*.702,1.594)
	tracking.light_energy=2.724+1.548*wet
	if q.on:
		decklight.basis=Basis.looking_at(body+Vector3.UP*.556-decklight.position,Vector3.UP)
