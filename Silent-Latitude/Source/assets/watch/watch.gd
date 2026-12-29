extends Node3D
## SQ-12. All vectors are in tower space. +Z points towards the patrol lane.
## The host owns target selection, occlusion queries, physics and alarm behaviour.
const STRUCTURE=preload("res://assets/watch/sq12.glb")
const METAL=preload("res://assets/watch/finish.gdshader")
const SHAFT=preload("res://assets/watch/shaft.gdshader")
const FLAKES=preload("res://assets/watch/flakes.gdshader")
const PLATES=preload("res://assets/watch/plates.png")
const BRINE=preload("res://assets/machines/brine.png")
const PIVOT:=Vector3(0.,10.75,0.)
# Optional host hitboxes in local space. No colliders are created here.
const PANEL_CENTER:=Vector3(-.286,1.371,1.365)
const PANEL_SIZE:=Vector3(1.353,1.749,.316)
const SWITCH_CENTER:=Vector3(-.565,1.198,1.409)
const SWITCH_SIZE:=Vector3(.563,.504,.238)
const OFFSET:=.918
const LIMIT:=74.
const LOW:=15.
const HIGH:=72.
const HALF_ANGLE:=6.2
const MAX_REACH:=44.
const FORWARD:=Vector3.BACK
const COLD:=Color("d7edff")
const AMBER:=Color("ffe493")
const ALERT:=Color("ff5c24")
var _model:Node3D
var _head:Node3D
var _mount:Node3D
var _optic:Node3D
var _lamp:SpotLight3D
var _fog:MeshInstance3D
var _dust:MultiMeshInstance3D
var _hull:ShaderMaterial
var _volume:ShaderMaterial
var _snow:ShaderMaterial
var _serial:=1
var _time:=.0
var _target:=Vector3(0.,.0,24.)
var _power:=1.
var _warning:=.0
var _reach:=MAX_REACH
var _gain:=1.
var _density:=1.
var _guard:=true
var _shadow:=true
var _forward:=(Vector3(0.,0.,24.)-PIVOT).normalized()

func setup()->void:
	if is_instance_valid(_model):
		return
	_model=STRUCTURE.instantiate()
	_model.name="SQ12"
	add_child(_model)
	_hull=ShaderMaterial.new()
	_hull.shader=METAL
	_hull.set_shader_parameter("brine",BRINE)
	_hull.set_shader_parameter("plates",PLATES)
	for part:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		part.material_override=_hull
		if part.name=="Xenon":
			_head=part
		elif part.name=="Yoke":
			_mount=part
			part.lod_bias=.34
		else:
			# Keep the reflector round and simplify the lattice first.
			part.lod_bias=.138
	assert(_head!=null and _mount!=null,"The SQ-12 GLB needs the original Yoke and Xenon objects.")
	_optic=Node3D.new()
	_optic.name="Aperture"
	add_child(_optic)
	_make_light()
	_make_volume()
	_make_snow()
	set_number(_serial)
	pose(_time,_target,_power,_warning,_reach)

func _make_light()->void:
	_lamp=SpotLight3D.new()
	_lamp.name="ColdArc"
	_lamp.basis=Basis(Vector3.UP,PI)
	_lamp.spot_angle=HALF_ANGLE
	_lamp.spot_angle_attenuation=.441
	_lamp.spot_attenuation=.39
	_lamp.light_specular=.804
	_lamp.light_indirect_energy=.173
	_lamp.light_volumetric_fog_energy=.0
	_lamp.shadow_enabled=_shadow
	var gl:=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	_lamp.shadow_normal_bias=1.23 if gl else .531
	_lamp.shadow_bias=1.68 if gl else .039
	_lamp.shadow_blur=1.12
	_lamp.distance_fade_enabled=true
	_lamp.distance_fade_begin=78.
	_lamp.distance_fade_shadow=58.
	_lamp.distance_fade_length=12.
	_optic.add_child(_lamp)

func _make_volume()->void:
	var shell:=CylinderMesh.new()
	shell.height=1.
	shell.bottom_radius=1.
	shell.top_radius=1.
	shell.radial_segments=32
	shell.rings=0
	_volume=ShaderMaterial.new()
	_volume.shader=SHAFT
	_volume.set_shader_parameter("brine",BRINE)
	_volume.set_shader_parameter("density",_density)
	_volume.set_shader_parameter("guard",_guard)
	_volume.render_priority=1
	_fog=MeshInstance3D.new()
	_fog.name="ScatteredLight"
	_fog.mesh=shell
	_fog.material_override=_volume
	_fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_optic.add_child(_fog)

func _make_snow()->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=161
	var rng:=RandomNumberGenerator.new()
	rng.seed=194521
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_color(i,Color.WHITE)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	_snow=ShaderMaterial.new()
	_snow.shader=FLAKES
	_snow.render_priority=2
	_dust=MultiMeshInstance3D.new()
	_dust.name="SnowInArc"
	_dust.multimesh=mm
	_dust.material_override=_snow
	_dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_dust.custom_aabb=AABB(Vector3(-2.41,-2.41,-2.41),Vector3(4.82,4.82,16.96))
	_optic.add_child(_dust)

func _aim(target:Vector3)->Vector2:
	var delta:=target-PIVOT
	var planar:=sqrt(delta.x*delta.x+delta.z*delta.z)
	var yaw:=atan2(delta.x,delta.z) if planar>.000001 else .0
	var pitch:=atan2(-delta.y,planar) if delta.length_squared()>.000001 else deg_to_rad(HIGH)
	return Vector2(clampf(yaw,deg_to_rad(-LIMIT),deg_to_rad(LIMIT)),clampf(pitch,deg_to_rad(LOW),deg_to_rad(HIGH)))

func axis_for(target:Vector3)->Vector3:
	var a:=_aim(target)
	return Vector3(sin(a.x)*cos(a.y),-sin(a.y),cos(a.x)*cos(a.y))

func center_for(target:Vector3)->Vector3:
	return PIVOT+OFFSET*axis_for(target)

func light_center()->Vector3:
	return PIVOT+OFFSET*_forward

func light_axis()->Vector3:
	return _forward

func beam_reach()->float:
	return _reach

func set_number(number:int)->void:
	_serial=clampi(number,1,8)
	if _hull!=null:
		var offset:=_serial-1
		_hull.set_shader_parameter("serial",Vector2((offset%4)*.25,floori(offset*.25)*.125))
		_snow.set_shader_parameter("seed",float(_serial)*3.1297)

func set_intensity(scale_factor:float)->void:
	_gain=clampf(scale_factor,.0,6.)
	if _lamp!=null:_energise()

func set_shadows(enabled:bool)->void:
	_shadow=enabled
	if _lamp!=null:_lamp.shadow_enabled=enabled

func set_depth_guard(enabled:bool)->void:
	_guard=enabled
	if _volume!=null:_volume.set_shader_parameter("guard",enabled)

func set_haze(scale_factor:float)->void:
	_density=clampf(scale_factor,.0,4.)
	if _volume!=null:
		_volume.set_shader_parameter("density",_density)
		_energise()

func pose(seconds:float,target:Vector3,powered:float=1.,alert:float=0.,reach:float=44.)->void:
	_time=seconds
	_target=target
	_power=clampf(powered,.0,1.)
	_warning=clampf(alert,.0,1.)
	_reach=clampf(reach,.0,MAX_REACH)
	var angles:=_aim(target)
	var pan:=Basis(Vector3.UP,angles.x)
	var tilt:=pan*Basis(Vector3.RIGHT,angles.y)
	_forward=tilt.z
	if not is_instance_valid(_model):
		return
	_mount.transform=Transform3D(pan,PIVOT-pan*PIVOT)
	_head.transform=Transform3D(tilt,PIVOT-tilt*PIVOT)
	_optic.transform=Transform3D(tilt,light_center())
	_energise()

func _energise()->void:
	var hue:=COLD.lerp(AMBER,smoothstep(.0,.457,_warning)).lerp(ALERT,smoothstep(.457,1.,_warning))
	var linear:=hue.srgb_to_linear()
	var tint:=Vector3(linear.r,linear.g,linear.b)
	var intensity:=_power*_gain
	var lit:=intensity>.0005 and _reach>.04
	_lamp.visible=lit
	# The same pass paints the struck face at spot_range, even with haze disabled.
	_fog.visible=lit
	_dust.visible=lit
	_lamp.light_color=hue
	_lamp.light_energy=intensity*(14.63+5.74*_warning)
	_lamp.spot_range=maxf(.04,_reach)
	_hull.set_shader_parameter("drive",Vector4(_time,_power,_warning,_gain))
	_hull.set_shader_parameter("arc_tint",tint)
	if lit:
		var slope:=tan(deg_to_rad(HALF_ANGLE))
		var extent:=minf(MAX_REACH+.24,_reach*1.328)
		var radius:=.317+extent*slope
		_fog.custom_aabb=AABB(Vector3(-radius,-radius,-.02),Vector3(radius*2.,radius*2.,extent+.04))
		var optics:=Vector4(_time,intensity,_reach,slope)
		for m:ShaderMaterial in [_volume,_snow]:
			m.set_shader_parameter("optics",optics)
			m.set_shader_parameter("tint",tint)
