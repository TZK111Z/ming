extends Node3D
## A shot list in the same space as the playable station. Cameras and the boat
## are sampled at the story clock, while the sea and snow keep their own phase.
const Field=preload("res://core/expedition.gd")
const Mix=preload("res://app/mixer.gd")
const Titles=preload("res://ui/overlay.gd")
const Boat=preload("res://world/launch.gd")
const DEPOT=preload("res://cinema/depot.gd")
const KEYS=preload("res://cinema/keys.gd")
const CABLE=preload("res://cinema/cable.gd")
const SETS=preload("res://cinema/sets.gd")
const WITNESS=preload("res://cinema/watch.gd")
const AIRLOCK=preload("res://cinema/transfer.gd")
const ARRIVAL:=[
	[1.48,"ada_polar_1"],[9.28,"ada_polar_2"],[15.17,"ada_polar_3"],
	[23.33,"ada_polar_4"],[30.44,"ada_polar_5"],[36.19,"song_dock_2"],[43.12,"ada_polar_6"]
]
var clock:=0.
var clip:=""
var duration:=0.
var finished:=false
var lens:Camera3D
var glass:CameraAttributesPractical
var shot:=-1
var sound:Mix
var titles:Titles
var field:Field
var speaker:=0
var beats:Array=[]
var selected:=-1
var vessel:Boat
var start_pose:Transform3D
var closed:=false
var reduced:=false
var lights:=[]
var fast:=true
var route_start:=0.
var music:=""
var stages:Dictionary={}
var voice_time:=0.
var brush:=0.
var shot_start:=0.
var frame_time:=0.
var slate:=""
var caption:=""
var recorded_poses:=[]
var backup:={}
var unit
var route
var quality:=2
var effects:=[]
var cue_cursor:=0
var separate:Node3D
var original:Camera3D
var light_backup:=[]
var blackout:=.0
var tail:=.0
var doc:Dictionary
var skip_cues:=false
var active_scene:Node3D
var original_environment:Environment
var saved_visible:=true
var carry_music:=false
var shot_tag:=""
var before:=.0

func setup(id:String,level:Field,output:Mix,overlay:Titles,options:Dictionary,trip=null) -> void:
	clip=id
	field=level
	route=trip
	original=get_viewport().get_camera_3d()
	active_scene=field if field else route
	saved_visible=active_scene.visible
	original_environment=original.environment if original else null
	sound=output
	titles=overlay
	lens=Camera3D.new()
	glass=CameraAttributesPractical.new()
	lens.attributes=glass
	lens.near=.031
	lens.far=640.
	add_child(lens)
	lens.current=true
	if original:start_pose=original.global_transform
	if field:
		start_pose=field.player.camera.global_transform
		field.player.manual_override=true
		field.player.model.visible=false
		for lamp in [field.player.light,field.player.halo,field.player.impulse_light]:
			if lamp:
				light_backup.append([lamp,lamp.visible])
				lamp.visible=false
	doc=field.gear.decisions if field else route.gear.decisions
	use_options(options)
	titles.cinematic=true
	titles.tips=4.
	titles.chapter_splash=false
	match id:
		"arrival":
			music="score_porous"
			duration=58.8
			beats=ARRIVAL
			vessel=field.harbor.vessel
			_backup_vessel()
			titles.heading="RESCUE  16    /    77°08′ N"
			titles.title="长明海洋工程站"
			titles.below="2038 年 11 月 4 日    ·    撤离后 12 小时"
		_:
			match clip:
				"roll","surface","knockback","surface_lift","connect","balance","handover","receipt_1","receipt_2","receipt_3","receipt_4","receipt_5","receipt_6","home":unit=AIRLOCK.new()
				"register","collar","pressure","breath","reply","weight","receiver","kitchen","reach","seats":unit=WITNESS.new()
				"lesson","lift","footage","splash","pilot":unit=SETS.new()
				"trace","last_stand","press":unit=DEPOT.new()
				"departure":unit=KEYS.new()
				"contact","descent":unit=CABLE.new()
			if unit:unit.prepare(self)
	if unit==null and id!="arrival":push_error("Unknown story clip: "+id)
	effects.sort_custom(func(a,b):return a[0]<b[0])
	if music!="":sound.score(music)
	advance(0.)

func use_options(o:Dictionary) -> void:
	reduced=o.get("reduce",false)
	quality=clampi(int(o.get("quality",2)),0,3)
	fast=RenderingServer.get_current_rendering_method()=="forward_plus" and int(o.get("quality",2))>=1

func cues(starts:Array,stem:String,number:=1)->void:
	for i in starts.size():beats.append([starts[i],stem+str(number+i)])

func fx(at:float,key:String,db:=-8.,pitch:=1.)->void:
	effects.append([at,key,db,pitch])

func fx_chain(items:Array,offset:=.0)->void:
	for a in items:
		fx(a[0]+offset,a[1],a[2] if a.size()>2 else -8.,a[3] if a.size()>3 else 1.)

func cut(number:int,label0:String)->void:
	shot=number
	shot_tag=label0

func chip(a:float,b:float,text0:String,top:String,sub:String,fade:=.45,centered:=false)->void:
	if clock<a or clock>=b:return
	titles.chapter_splash=centered
	titles.heading=top
	titles.title=text0
	titles.below=sub
	titles.stamp=_range(a,b,clock,minf(fade,(b-a)*.41))

func note(a:float,b:float,text0:String,essential:=false)->void:
	if (essential or titles.cfg.get("caption",true)) and clock>=a and clock<b:titles.line_hint=text0

func substage(piece:Node3D)->void:
	if separate and separate!=piece:separate.visible=false
	separate=piece
	active_scene.visible=false
	piece.visible=true

func show_world()->void:
	if separate:separate.visible=false
	separate=null
	active_scene.visible=saved_visible
	lens.environment=original_environment
	lens.attributes=glass
	lens.near=.031
	lens.far=640.

func frame_distance(focal:float,reference:=16./9.)->float:
	var rect:=get_viewport().get_visible_rect().size
	var aspect:=rect.x/maxf(1.,rect.y)
	return rad_to_deg(2.*atan(tan(deg_to_rad(focal*.5))*reference/maxf(1.33,aspect)))

func mark(tf:Transform3D,fov:float,depth:=3.,bokeh:=.025,shift:=Vector3.ZERO)->void:
	if lens.attributes!=glass:lens.attributes=glass
	_pose(tf.translated_local(shift),depth,frame_distance(fov),bokeh)

func _backup_vessel() -> void:
	if not vessel:return
	backup.vessel=[vessel.track_origin,vessel.heading,vessel.speed,vessel.turn_rate]
	for tether in vessel.moorings:tether[0].visible=false

func close() -> void:
	if closed:return
	closed=true
	show_world()
	if unit:unit.cleanup()
	if original and is_instance_valid(original):original.current=true
	for lamp in light_backup:
		if is_instance_valid(lamp[0]):lamp[0].visible=lamp[1]
	if vessel and backup.has("vessel"):
		var data:Array=backup.vessel
		vessel.track_origin=data[0]
		vessel.heading=data[1]
		vessel.speed=data[2]
		vessel.turn_rate=data[3]
		for rope in vessel.moorings:rope[0].visible=true
		vessel.step(0.,field.harbor.ice.seconds)
	if field and field.player:
		field.player.manual_override=false
		field.player.model.visible=true
		field.player.camera.current=true
		field.player.picture_at(1.)
		field.station.light.refresh(field.player.position,.0,field.player.reduced)
	titles.reset_movie()

func _cross(a:float,b:float,t:float) -> float:
	return clampf((t-a)/maxf(.0001,b-a),0.,1.)

func _range(a:float,b:float,t:float,d:=.7) -> float:
	return smoothstep(a,a+d,t)*(1.-smoothstep(b-d,b,t))

func _at(was:float,key:float) -> bool:return was<key and clock>=key

func _frame(origin:Vector3,point:Vector3,fov:float,roll:=.0,blur:=.036,focus:=.0) -> void:
	var transform_camera:=Transform3D(Basis.looking_at(origin.direction_to(point),Vector3.UP),origin)
	transform_camera.basis*=Basis(Vector3.BACK,roll)
	var z:=focus if focus>0. else point.distance_to(origin)
	_pose(transform_camera,z,fov,blur)

func _pose(t:Transform3D,z:float,fov:float,blur:float) -> void:
	lens.global_transform=t
	lens.fov=fov
	glass.dof_blur_near_enabled=fast and blur>.003 and z>1.11
	glass.dof_blur_far_enabled=fast and blur>.003
	glass.dof_blur_amount=blur
	glass.dof_blur_near_distance=maxf(.21,z*.79)
	glass.dof_blur_near_transition=maxf(.26,z*.64)
	glass.dof_blur_far_distance=z*1.19
	glass.dof_blur_far_transition=maxf(.44,z*.874)

func _arrival_motion() -> void:
	var p3:=vessel.berth
	var p0:=Vector3(-17.02,p3.y,61.194)
	var p1:=Vector3(-12.56,p3.y,43.36)
	var p2:=Vector3(-12.43,p3.y,25.705)
	var u:=_cross(0.,42.93,clock)
	var f:=1.-pow(1.-u,1.39)
	var deriv:=p0.bezier_derivative(p1,p2,p3,f)
	vessel.track_origin=p0.bezier_interpolate(p1,p2,p3,f)
	vessel.heading=lerp_angle(atan2(-deriv.x,-deriv.z),-PI*.5,smoothstep(.87,1.,f))
	vessel.speed=deriv.length()*1.39*pow(1.-u,.39)/42.93
	vessel.turn_rate=-_range(11.,42.,clock,5.)*.062

func _arrival_camera(t:float,was:float) -> void:
	var p:=vessel.global_position
	var g:=vessel.global_transform
	var k:=0. if reduced else 1.
	var breath:=sin(t*.783)*.0055*k
	var eye:=Vector3.ZERO
	var to:=Vector3.ZERO
	var q:=0.
	titles.stamp=_range(1.88,8.34,t,.94)
	titles.film_black=1.-smoothstep(.0,1.98,t)
	titles.line_hint="〔 水下传来三声敲击 〕" if t>53.62 and t<56.17 and titles.cfg.caption else ""
	if t<8.75:
		shot=0
		q=_cross(0.,8.75,t)
		eye=Vector3(-8.42,9.64,79.2).lerp(Vector3(-9.66,7.87,67.),q)
		to=p+Vector3(-4.2+q*1.628,1.21+q*.96,-3.3-q*.958)
		_frame(eye,to,39.56-q*1.91,-.014+breath,.0)
	elif t<14.51:
		shot=1
		q=_cross(8.75,14.51,t)
		eye=p+Vector3(-9.129-q*2.4,1.036+q*.422,-12.24+q*5.3)
		to=p+Vector3(-.24,2.38,-.72)
		_frame(eye,to,37.2+q,.017+breath,.061)
	elif t<21.96:
		shot=2
		q=_cross(14.51,21.96,t)
		eye=g*Vector3(.473+q*.55,3.55,-3.829)
		to=Vector3(-4.72,3.64,2.).lerp(Vector3(1.586,5.4,-4.7),q)
		_frame(eye,to,50.29-q*1.61,breath-vessel.heel*.52*k,.062)
	elif t<29.68:
		shot=3
		q=_cross(21.96,29.68,t)
		eye=Vector3(14.62,5.23,26.041).lerp(Vector3(11.64,2.145,22.965),q)
		to=p.lerp(Vector3(-20.,7.,4.96),.182-.127*q)
		_frame(eye,to,29.5+q*.7,-.021+breath,.052,eye.distance_to(p))
	elif t<35.55:
		shot=4
		q=_cross(29.68,35.55,t)
		eye=p+Vector3(-1.297,2.63+q*.218,11.23-q*1.3)
		to=p+Vector3(2.127+q*.46,3.92+q*1.721,-4.-q*2.7)
		_frame(eye,to,45.97-q*1.5,breath,.016)
	elif t<40.93:
		shot=5
		q=_cross(35.55,40.93,t)
		eye=p+Vector3(9.553+q*.721,1.294,1.96+q*3.42)
		to=p+Vector3(2.95,2.065,.047)
		_frame(eye,to,43.4+q*1.6,breath-.019,.046)
	elif t<44.16:
		shot=6
		q=_cross(40.93,44.16,t)
		eye=Vector3(2.708,5.173,30.8-q*1.607)
		to=Vector3(-2.745,-2.41,23.9)
		_frame(eye,to,34.4-q*.8,.034,.038)
		titles.film_black=smoothstep(43.38,44.12,t)
	elif t<48.67:
		shot=7
		q=_cross(44.16,48.67,t)
		titles.film_black=1.-smoothstep(44.16,44.931,t)
		eye=Vector3(-3.419,-1.673+.794*q,23.773)
		to=Vector3(-2.724,-.811+q*.94,22.313)
		_frame(eye,to,51.8,-.023+breath,.087)
	elif t<53.17:
		shot=8
		q=_cross(48.67,53.17,t)
		eye=Vector3(-2.776,.541,22.623).lerp(Vector3(-2.272,1.603,20.611),smoothstep(.115,1.,q))
		eye+=Vector3(.036*sin(q*19.),.019*sin(q*33.),.0)*k
		to=Vector3(-2.657,-.31,20.14).lerp(Vector3(-.41,1.586,3.795),smoothstep(0.,1.,q))
		_frame(eye,to,59.8+7.4*q,-.096*k*(1.-q)+breath,.046*(1.-q))
	elif t<56.39:
		shot=9
		q=_cross(53.17,56.39,t)
		eye=Vector3(3.175,-3.268,30.372).lerp(Vector3(2.987,-3.428,29.81),q)
		to=Vector3(-.97,-3.992,27.81)
		_frame(eye,to,43.7,breath,.097)
	else:
		shot=10
		q=_cross(56.39,duration,t)
		var spawn:=start_pose
		spawn.origin+=Vector3(-.133,.02,.627)*(1.-smoothstep(.0,1.,q))
		spawn.basis*=Basis(Vector3.RIGHT,(1.-q)*.096)
		_pose(spawn,12.,lerpf(61.,field.player.base_fov,smoothstep(0.,1.,q)),.012)
	for i in 3:
		if _at(was,53.71+.44*i):sound.knock(i,-4.)
	for b in [[45.638,"boot_7"],[46.48,"boot_11"],[47.25,"boot_8"],[49.829,"boot_1"],[50.692,"boot_9"],[51.493,"boot_2"],[52.083,"boot_5"],[56.751,"boot_8"],[57.498,"boot_2"]]:
		if _at(was,b[0]):sound.play(b[1],-9.,.917)

func advance(dt:float) -> void:
	if closed or finished:return
	var was:=clock
	before=clock
	clock=minf(clock+dt,duration)
	frame_time=dt
	if clip=="arrival":_arrival_motion()
	if field and field.harbor and not separate:field.harbor.step(lens.global_position,dt,reduced)
	if vessel:
		for binding in vessel.moorings:binding[0].visible=clock>=44.16
	while speaker<beats.size() and clock>=beats[speaker][0]:
		sound.speak_timed(beats[speaker][1])
		speaker+=1
	while cue_cursor<effects.size() and clock>=float(effects[cue_cursor][0]):
		var b:Array=effects[cue_cursor]
		if not skip_cues and clock-float(b[0])<.33:sound.play(b[1],b[2],b[3])
		cue_cursor+=1
	var old:=shot
	titles.stamp=0.
	titles.line_hint=""
	titles.film_black=maxf(1.-smoothstep(.0,blackout,clock) if blackout>.0 else .0,smoothstep(duration-tail,duration,clock) if tail>.0 else .0)
	match clip:
		"arrival":_arrival_camera(clock,was)
		_:
			if unit:unit.sample(clock)
	if old!=shot:
		shot_start=clock
		lens.reset_physics_interpolation()
	if field and not separate:field.station.light.refresh(lens.global_position,dt,reduced)
	if clock>=duration:finished=true
