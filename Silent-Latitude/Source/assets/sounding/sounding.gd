extends Node3D
## Silent Latitude. Chapter IV, transition from the quay to the roadstead pilot head.
## Absolute time only. The client owns the current camera, letterbox and clock.
const Drive=preload("servo.gd")
const Water=preload("channel.gd")
const Pier=preload("pier.gd")
const Life=preload("life.gd")
const Foam=preload("efflux.gd")
const CUTS=[.0,3.25,131./24.,185./24.,10.25,14.25,428./24.,21.375,617./24.,28.5]
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.BACK
var sea:=Water.new()
var drive:=Drive.new()
var gear:=Drive.Crane.new()
var pier:=Pier.new()
var life:=Life.new()
var bubbles:=Foam.new()
var attributes:=CameraAttributesPractical.new()
var _seconds:=-1.
var _level:=-1
var _root:=Transform3D.IDENTITY
var _boot:=false
var _view:=Transform3D.IDENTITY
var _aim:=Vector3.ZERO
var _frame:=39.
var _sharp:=.0
var _shot:=-1

func duration()->float:
	return Drive.END

func shot_at(seconds:float)->int:
	for i in CUTS.size()-1:
		if seconds<CUTS[i+1]:return i
	return CUTS.size()-2

func setup()->void:
	if _boot:return
	add_child(sea)
	sea.name="Roadstead"
	sea.add_child(gear)
	gear.name="Quay03"
	drive.build(gear,atan2(2.,26.))
	sea.launch(drive.head)
	drive.course=sea.map.entry_bearing
	add_child(pier)
	pier.name="LeePile"
	pier.setup()
	add_child(life)
	life.name="Inshore"
	life.build(pier.parts)
	add_child(bubbles)
	bubbles.name="Gas"
	bubbles.build(drive)
	_boot=true
	level(2)
	pose(.0)

func level(tier:int)->void:
	var q:=clampi(tier,0,3)
	if _level==q:return
	_level=q
	sea.configure(q)
	life.level(q)
	pier.level(q)
	bubbles.level(q)
	_seconds=-1.

func _capture(point:Vector3,interest:Vector3,fov:float,bank:float=.0,depth:float=.0)->void:
	_view=Transform3D(Basis.looking_at(interest-point,U)*Basis(F,bank),point)
	_aim=interest
	_frame=fov
	_sharp=depth

func _track(t:float)->void:
	var s:=_shot
	var u:float=clampf((t-CUTS[s])/(CUTS[s+1]-CUTS[s]),.0,1.)
	var e:=smoothstep(.0,1.,u)
	var w:=lerpf(u,e,.532)
	var h:=drive.head.transform
	var p:=h.origin
	var eye:Vector3=gear.position+gear.hook_frame.origin
	var sway:=.011*sin(t*1.302)+.006*cos(t*2.011)
	match s:
		0:
			var lens:=Vector3(2.978,-.751,3.912).lerp(Vector3(2.022,-.124,3.319),w)
			var at:=p+Vector3(-.387*(1.-w),.648+.161*w,.149)
			_capture(p+lens+U*sway,at,38.312-5.112*w,.021-.036*w)
		1:
			var aim:=p+Vector3(.0,1.275,-.081)
			var lens:=Vector3(-.527,.173,.471).lerp(Vector3(-.482,.102,.241),w)
			aim+=U*(.032*e+.025*smoothstep(4.498,5.419,t))
			_capture(p+Vector3(.0,1.245,-.119)+lens,aim,32.85-2.93*w,-.026+.018*u,.037)
			_aim=eye.lerp(p+Vector3(.0,1.245,-.119),smoothstep(4.71,5.27,t))
		2:
			var at:=p+Vector3(.0,1.189,-.093)
			at.y=lerpf(at.y,minf(eye.y,7.913),.675*(1.-smoothstep(.19,.823,u)))
			at=at.lerp(p+Vector3(.0,.637,.156),e)
			var lens:=Vector3(-1.642,-.433,.873).lerp(Vector3(-2.517,.184,-.752),w)
			_capture(p+lens+U*sway,at,45.39-.78*w,.018+.025*e,.014)
		3:
			var at:=Vector3(.311,.359,-.553).lerp(Vector3(.011,.362,-.437),w)
			var lens:=Vector3(.457,.425,-1.211).lerp(Vector3(.379,.567,-1.807),w)
			_capture(h*lens,h*at,38.12+.726*u,.039-.072*e,.031)
		4:
			var lens:=Vector3(4.072,-.76,-2.86).lerp(Vector3(3.285,-1.661,1.934),w)
			var at:=p+Vector3(.0,.466,.761+.481*e)
			_capture(p+lens+U*sway,at,37.53+.918*e,.031*cos(u*PI),.008)
		5:
			var lens:=Vector3(1.682,-.373,5.63).lerp(Vector3(1.247,.667,3.782),w)
			var at:=p+Vector3(.0,.549,1.906).lerp(Vector3(.0,.441,.641),e)
			_capture(p+lens+R*sway,at,36.71+.875*w,-.019+.029*e,.017)
			_aim=life.swarm[0].lerp(at,smoothstep(.182,.719,u))
		6:
			var b:=life.hero.position
			var lens:=Vector3(1.19,-.084,.931).lerp(Vector3(1.226,-.096,.29),w)
			var at:=b-U*.143
			var look:=at.lerp(p+U*.434+F*.157,.193+.34*e)
			_capture(b+lens,look,37.23+1.87*e,-.034+.061*e,.0)
			_aim=at.lerp(p+U*.423,smoothstep(.448,.756,u))
		7:
			var lens:=Vector3(3.034,1.59,-3.416).lerp(Vector3(.427,1.006,-2.527),w)
			_capture(p+lens+U*sway,p+Vector3(.0,.463,.969+.239*e),42.133+2.097*e,.016-.03*w,.013)
		_:
			_view=sea.camera.transform
			_frame=sea.camera.fov
			_aim=_view.origin-_view.basis.z*7.
			_sharp=.0

func pose(seconds:float)->void:
	if not _boot:setup()
	var t:=clampf(seconds,.0,duration())
	var space:=global_transform if is_inside_tree() else transform
	if t==_seconds and _root==space:return
	_root=space
	_seconds=t
	_shot=shot_at(t)
	var outer:=_shot<8
	pier.visible=outer
	life.visible=outer
	drive.seek(t,sea)
	bubbles.sample(t,space)
	if outer:life.sample(t)
	_track(t)
	if outer:
		sea.light_at(t,_shot,drive,_view)
		pier.sample(t,drive,sea.lamps,_root)

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not _boot:setup()
	level(quality)
	pose(seconds)
	var pilot:=_shot>=8
	lens.global_transform=_root*_view
	var size:=lens.get_viewport().get_visible_rect().size
	var aspect:=clampf(size.x/maxf(size.y,1.),.8,2.29)
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.fov=sea.camera.fov if pilot else rad_to_deg(2.*atan(tan(deg_to_rad(_frame*.5))*(16./9.)/aspect))
	lens.near=.013 if pilot else .029
	lens.far=sea.camera.far if pilot else 87.
	lens.environment=sea.surroundings
	var deep:=_level>=2 and _sharp>.0001 and sea.renderer=="forward_plus"
	var distance:=maxf(.16,(_view.origin-_aim).dot(_view.basis.z))
	attributes.dof_blur_far_enabled=deep
	attributes.dof_blur_near_enabled=deep
	attributes.dof_blur_far_distance=distance*1.211
	attributes.dof_blur_far_transition=distance*1.925
	attributes.dof_blur_near_distance=distance*.576
	attributes.dof_blur_near_transition=distance*.471
	attributes.dof_blur_amount=_sharp
	lens.attributes=attributes if deep else null
