extends "res://assets/machines/rig.gd"
## B6 transfer under pressure. Root = well axis at finished deck height.
## +Z towards station. One rig, no autoloads, no clock, no physics ownership.
const LABELS=preload("res://assets/machines/berth_ids.png")
const DECK_OFFSET:=-1.17
const STROKE:=1.826
const GATE_Z:=[4.83,10.92]
const WINDOW_Z:=[5.995,7.875,9.755]
const GATE_CLEAR:=Vector2(1.62,2.15)
const HATCH_CLEAR:=Vector2(1.04,1.92)
const ROUTE_END:=11.78
const CYCLE_SECONDS:=15.6
const POSES:={
	"arrival":[Vector3(-6.87,3.98,-4.18),Vector3(.0,1.067,1.95),48.],
	"housing":[Vector3(-10.31,5.636,-.875),Vector3(.0,1.181,5.33),40.],
	"saddle":[Vector3(4.493,2.55,-.111),Vector3(1.461,1.233,1.851),55.],
	"claw":[Vector3(2.715,2.585,.389),Vector3(1.773,2.301,1.239),41.],
	"ram":[Vector3(3.529,1.889,2.882),Vector3(2.303,2.024,4.585),48.],
	"port":[Vector3(-4.083,1.845,8.715),Vector3(-1.505,1.296,7.663),52.],
	"watch":[Vector3(-1.961,1.478,7.927),Vector3(-.012,1.312,7.531),57.],
	"exit":[Vector3(.0,1.562,13.314),Vector3(0.,1.291,9.802),63.],
	"deep":[Vector3(-.329,1.482,10.18),Vector3(.144,1.182,4.798),74.],
	"aisle":[Vector3(-.265,1.464,7.395),Vector3(.06,1.148,2.318),67.],
	"visor":[Vector3(-.236,1.399,5.852),Vector3(.0,1.124,1.694),46.],
	"threshold":[Vector3(-.569,1.376,4.365),Vector3(.115,1.091,1.503),57.],
	"hatch":[Vector3(-.537,1.34,3.628),Vector3(.036,.972,1.588),58.],
	"return":[Vector3(-.114,1.564,3.633),Vector3(.151,1.076,8.313),69.],
	"panel":[Vector3(.844,1.579,5.986),Vector3(1.195,1.446,5.234),55.],
	"witness":[Vector3(-.42,1.501,5.307),Vector3(-.076,1.355,1.656),48.],
	"station":[Vector3(-.426,1.634,14.595),Vector3(.0,1.495,10.84),53.],
	"latch":[Vector3(-.036,1.643,6.052),Vector3(-.796,1.684,5.13),52.],
	"low":[Vector3(-.48,.464,4.384),Vector3(.022,.341,1.907),52.]
}
var extension:=0.
var locked:=0.
var equalized:=0.
var gate_a:=0.
var gate_b:=0.
var target_bar:=4.6
var start_bar:=1.04
var lock_bar:=1.04
var _power:=1.
var _light_scale:=1.
var _spots:Array[OmniLight3D]=[]
var _pane:StandardMaterial3D
var _discs:Dictionary={}
var _initialized:=false

func equipment_types()->Dictionary:
	return {"berth":1.0}

func setup(machine_kind:String="berth")->void:
	_spots.clear()
	_discs.clear()
	_initialized=false
	super.setup(machine_kind)
	if not _skeleton:return
	_metal.set_shader_parameter("cast_labels",LABELS)
	for mi:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mi.extra_cull_margin=2.16
	_glasswork()
	_illumination()
	set_dock(.0,.0,.0,.0)

func _glasswork()->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for z in WINDOW_Z:
			var p:=Vector3(1.487*side,1.387,z)
			for i in 48:
				var a:=TAU*i/48.
				var b:=TAU*(i+1)/48.
				tool.set_normal(R*side)
				tool.add_vertex(p)
				tool.add_vertex(p+.344*(B*cos(a)+U*sin(a)))
				tool.add_vertex(p+.344*(B*cos(b)+U*sin(b)))
	_pane=StandardMaterial3D.new()
	_pane.cull_mode=BaseMaterial3D.CULL_DISABLED
	_pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_pane.roughness=.102
	_pane.metallic=.319
	set_glazing(.238)
	var glass:=MeshInstance3D.new()
	glass.name="Triplex"
	glass.mesh=tool.commit()
	glass.material_override=_pane
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(glass)

	var lens:=SurfaceTool.new()
	lens.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a:=TAU*i/48.
		var b:=TAU*(i+1)/48.
		lens.set_normal(B)
		lens.add_vertex(Vector3.ZERO)
		lens.add_vertex(.137*(R*cos(a)+U*sin(a)))
		lens.add_vertex(.137*(R*cos(b)+U*sin(b)))
	var disc:=lens.commit()
	for i in 2:
		for s in [-1,1]:
			var window:=MeshInstance3D.new()
			window.mesh=disc
			window.material_override=_pane
			window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			window.position=Vector3(s*.415,1.493,GATE_Z[i])
			_model.add_child(window)
			_discs[("A" if i==0 else "B")+str(s)]=window

func set_glazing(alpha:float)->void:
	if _pane:_pane.albedo_color=Color(.118,.271,.312,clampf(alpha,.0,1.))

func _illumination()->void:
	for i in 4:
		var p:=OmniLight3D.new()
		p.name="TransferLight"+str(i)
		p.light_color=[Color("ffddaa"),Color("c1e9ff"),Color("ffe3b8"),Color("badaee")][i]
		p.light_specular=.112 if i==0 else .193
		p.light_size=.094
		p.omni_attenuation=1.183
		p.omni_range=[2.545,2.998,2.816,2.867][i]
		p.shadow_enabled=false
		p.position=[Vector3(-.446,1.986,3.44),Vector3(.367,2.17,5.955),Vector3(-.412,2.201,7.881),Vector3(.317,2.209,9.754)][i]
		_model.add_child(p)
		_spots.append(p)
	set_lights(_power,_light_scale)

func set_lights(power:float=1.,light_scale:float=1.)->void:
	_power=clampf(power,0.,2.)
	_light_scale=clampf(light_scale,.0,3.)
	for i in _spots.size():
		var p:=_spots[i]
		p.light_energy=_light_scale*_power*[.794,.781,.693,.827][i]
		p.visible=p.light_energy>.001 and (i>0 or extension>.62)
	_signal(_time)

func _signal(seconds:float)->void:
	if not _metal:return
	var code:=Vector3(.998,.043,.007)
	var pulse:=.0
	if extension>.001:
		code=Vector3(1.,.331,.012)
		pulse=.428+.372*sin(6.5*seconds)
	if locked>=.999:
		code=Vector3(.043,.467,1.)
		pulse=.316+.277*sin(3.2*seconds)
	if balanced():
		code=Vector3(.008,.871,.348)
		pulse=.0
	_metal.set_shader_parameter("status_color",code)
	_metal.set_shader_parameter("power",Vector4(_power,pulse,.0,.0))

func set_pressure(bell_bar:float,unsealed_bar:=1.04)->void:
	target_bar=clampf(bell_bar,.0,10.)
	start_bar=clampf(unsealed_bar,.0,10.)
	if _skeleton:_gauges()

func _gauges()->void:
	lock_bar=lerpf(start_bar,target_bar,equalized)
	var dial:float=(.5-.1*lock_bar)*PI*1.5
	for t in ["A","B"]:
		_bone("Gauge"+t+"Out",Basis(B,dial))
		_bone("Gauge"+t+"In",Basis(-B,dial))
	for s in [-1,1]:
		_bone("Feed"+str(s),Basis(R*s,(.5-.1*target_bar)*PI*1.5))

func _gate(tag:String,t:float)->void:
	var travel:=smoothstep(.21,1.,t)
	var latch:=smoothstep(.0,.21,t)
	var thrust:=smoothstep(.0,.118,t)
	var lateral:=smoothstep(.113,.21,t)
	for s in [-1,1]:
		_bone("Shut"+tag+str(s),Basis.IDENTITY,R*(s*travel*.922))
		_discs[tag+str(s)].position.x=s*(.415+travel*.922)
		_bone("Knob"+tag+str(s),Basis(B*s,-3.673*maxf(latch,equalized*.73)))
		for j in 2:
			for side in [-1,1]:
				var key:="Dog"+tag+str(s)+str(j)+str(side)
				if _mounts.has(key):
					_bone(key,Basis.IDENTITY,R*(s*.277*lateral))
					_bone("Tongue"+key.substr(3),Basis.IDENTITY,B*(side*.237*thrust))

func _travel()->void:
	var offset:=STROKE*(1.-extension)
	var rise:=.808*smoothstep(.207,1.043,offset)
	var delta:=Vector3(.0,rise,offset)
	_bone("Collar",Basis.IDENTITY,delta)
	var protected:float=.796*smoothstep(.007,.417,offset)*(1.-smoothstep(.991,1.826,offset))
	_bone("Skirt",Basis.IDENTITY,B*protected)
	var frame:=Basis(R,atan2(rise,4.283-offset))
	for s in [-1,1]:
		for i in 2:
			var key:=str(s)+str(i)
			_bone("Jaw"+key,Basis.IDENTITY,R*s*lerpf(.177,-.009,smoothstep(.512,1.,locked)))
			_bone("Arm"+key,Basis(U,-s*1.16*(1.-smoothstep(.0,.751,locked))))
			_bone("Cylinder"+key,frame)
			_bone("Plunger"+key,frame)
	if _spots.size()>0:_spots[0].visible=extension>.62 and _spots[0].light_energy>.001

## The first four channels are independent values in [0,1].
## The station-side gate follows A when omitted. Pressure never overrides the latch.
func set_dock(reach:float,clamp_amount:float,balance:float,inner:float,outer:float=-1.,seconds:float=.0)->void:
	if not _skeleton:return
	_time=seconds
	var last_ext:=extension
	var last_latch:=locked
	var last_bar:=equalized
	var last_a:=gate_a
	var last_b:=gate_b
	extension=clampf(reach,0.,1.)
	locked=clampf(clamp_amount,0.,1.) if extension>=.999 else .0
	equalized=clampf(balance,.0,1.) if locked>=.999 else .0
	gate_a=clampf(inner,0.,1.) if balanced() else .0
	gate_b=gate_a if outer<.0 else (clampf(outer,0.,1.) if balanced() else .0)
	if not _initialized or last_ext!=extension or last_latch!=locked:_travel()
	if not _initialized or last_bar!=equalized:_gauges()
	if not _initialized or last_a!=gate_a or last_bar!=equalized:_gate("A",gate_a)
	if not _initialized or last_b!=gate_b or last_bar!=equalized:_gate("B",gate_b)
	if not _initialized or last_ext!=extension or last_latch!=locked or last_bar!=equalized or (extension>.001 and not balanced()):_signal(seconds)
	_initialized=true

func balanced()->bool:
	return extension>=.999 and locked>=.999 and equalized>=.999

func passable()->bool:
	return balanced() and gate_a>.969 and gate_b>.969

func bell_transform(rise:float=1.)->Transform3D:
	return Transform3D(Basis.IDENTITY,U*(DECK_OFFSET-5.214*(1.-clampf(rise,.0,1.))))

## A reversible example. The caller may instead key each channel in set_dock().
func cycle(bell,seconds:float)->void:
	set_dock(smoothstep(4.,7.1,seconds),smoothstep(7.1,8.26,seconds),smoothstep(8.26,11.4,seconds),
		smoothstep(12.53,14.74,seconds),smoothstep(13.55,CYCLE_SECONDS,seconds),seconds)
	if is_instance_valid(bell):
		var relative:=bell_transform(smoothstep(0.,4.,seconds))
		if bell.get_parent()==self:bell.transform=relative
		else:bell.global_transform=global_transform*relative
		var opening:=smoothstep(11.4,13.82,seconds) if balanced() else .0
		bell.pose("idle",.0,.0,seconds,{"hatch":opening,"pressure":target_bar})

func path_height(z:float)->float:
	var y:=.013*smoothstep(2.14,2.327,z)*(1.-smoothstep(2.537,2.686,z))
	y+=.025*smoothstep(2.519,2.701,z)*(1.-smoothstep(11.245,11.376,z))
	for k in GATE_Z:
		y+=.015*(1.-smoothstep(.341,.424,absf(k-z)))
	return y

## z in station metres. 'assisted' selects the second member of the single-file pair.
func passage_transform(z:float,assisted:=false,exiting:=true)->Transform3D:
	var facing:=Basis(U,PI) if exiting else Basis.IDENTITY
	var point:=Vector3(0.,.0,z)
	if assisted:point+=facing*Vector3(.038,.0,.801)
	point.y=path_height(point.z)
	return Transform3D(facing,point)

func pose_passenger(actor,z:float,phase:float,seconds:float,assisted:=false,exiting:=true,speed:=.7)->void:
	var t:=passage_transform(z,assisted,exiting)
	if actor.get_parent()==self:actor.transform=t
	else:actor.global_transform=global_transform*t
	actor.pose("assist",phase,speed,seconds,{"assisted":assisted,"belt_open":1.,"column":true,"cabin":true})

## Gate index 0 = B6 side, 1 = station side. Frame +Z is the side facing the operator.
func wheel_transform(index:int=0,station_side:=true)->Transform3D:
	var direction:=1 if station_side else -1
	var tag:="A" if index==0 else "B"
	var key:="Knob"+tag+str(direction)
	var facing:=Basis.IDENTITY if station_side else Basis(U,PI)
	if not _mounts.has(key):return Transform3D.IDENTITY
	var unit:=_skeleton.get_bone_global_pose(_mounts[key])
	return Transform3D(unit.basis*_back*facing,unit.origin)

func button_transform(index:int=0,station_side:=true)->Transform3D:
	var direction:=1 if station_side else -1
	var x:=(-1.205 if index==0 else 1.205)+.073
	var p:=Vector3(direction*x,1.168,GATE_Z[clampi(index,0,1)]+direction*.407)
	return Transform3D(Basis.IDENTITY if station_side else Basis(U,PI),p)

func camera_transform(shot:String)->Transform3D:
	var s:Array=POSES.get(shot,POSES.aisle)
	return Transform3D(Basis.looking_at(s[1]-s[0],U),s[0])

func camera_fov(shot:String)->float:
	return POSES.get(shot,POSES.aisle)[2]
