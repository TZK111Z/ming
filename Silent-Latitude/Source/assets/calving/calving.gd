extends Node3D
## Pressure bloom over the 418 m gauge. All movement is sampled from absolute time.
## The caller owns the camera and all overlays. This node never makes a camera current.
const Drift=preload("res://assets/calving/drift.gdshader")
const Spray=preload("res://assets/calving/spray.gd")
const Course=preload("res://assets/calving/sounding.gd")
const Anchorage=preload("res://assets/calving/anchorage.gd")
const Pack=preload("res://assets/calving/nerite.glb")
const Glacier=preload("res://assets/calving/glacier.gdshader")
const Tide=preload("res://assets/calving/lead.gdshader")
const Polar=preload("res://assets/calving/polar.gdshader")
const Store=preload("res://world/store.gd")
const Plan=preload("res://world/plan.gd")
const Ocean=preload("res://world/ocean.gd")
const TextureIce=preload("res://assets/surfaces/ice_wall.png")
const Soundings=preload("res://assets/calving/coast.png")
const Foam=preload("res://assets/calving/cream.png")
const Compression=preload("res://assets/calving/rime.png")
var _ready_for_seek:=false
var _grade:=-1
var _seconds:=-999.
var _origin:=Transform3D.IDENTITY
var _store:=Store.new()
var _sea:Ocean
var _ice:Node3D
var _harbour:Node3D
var _parts:Dictionary={}
var _library:Dictionary={}
var _cache:Dictionary={}
var _spray:=Spray.new()
var _docks:=Anchorage.new()
var _finishes:Array[ShaderMaterial]=[]
var _sky:Environment
var _lens:=CameraAttributesPractical.new()
var _moon:DirectionalLight3D
var _rim:DirectionalLight3D
var _areas:Array=[]
var _drift:ShaderMaterial
var _fines:MultiMesh

func duration()->float:
	return Course.END

func shot_at(seconds:float)->int:
	return Course.index(seconds)

func setup()->void:
	if _ready_for_seek:return
	_ice=Node3D.new()
	_ice.name="Survey"
	add_child(_ice)
	_harbour=Node3D.new()
	_harbour.name="Float"
	add_child(_harbour)
	build_sky()
	build_water()
	build_snow()
	build_ice()
	_spray.setup(_ice,_library,Ocean.frost_detail())
	_docks.setup(_store,_sea,_ice,_harbour)
	_ready_for_seek=true
	level(2)
	pose(.0)

func build_sky()->void:
	_sky=Environment.new()
	_sky.background_mode=Environment.BG_SKY
	var dome:=Sky.new()
	dome.process_mode=Sky.PROCESS_MODE_QUALITY
	dome.radiance_size=Sky.RADIANCE_SIZE_256
	var polar:=ShaderMaterial.new()
	polar.shader=Polar
	polar.set_shader_parameter("vapour",Ocean.frost_detail())
	dome.sky_material=polar
	_sky.sky=dome
	_sky.background_energy_multiplier=.518
	_sky.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	_sky.ambient_light_color=Color("6798be")
	_sky.ambient_light_energy=.257
	_sky.ambient_light_sky_contribution=.579
	_sky.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	_sky.tonemap_mode=Environment.TONE_MAPPER_ACES
	_sky.tonemap_exposure=1.017
	_sky.tonemap_white=4.16
	_sky.adjustment_enabled=true
	_sky.adjustment_contrast=1.047
	_sky.adjustment_saturation=.957
	_sky.glow_enabled=true
	_sky.glow_intensity=.768
	_sky.glow_strength=.925
	_sky.glow_hdr_threshold=1.12
	_sky.glow_bloom=.016
	_sky.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:_sky.set_glow_level(i,[.0,.053,.19,.281,.206,.104,.051][i])
	_sky.fog_enabled=true
	_sky.fog_light_color=Color("6085af")
	_sky.fog_light_energy=.336
	_sky.fog_density=.00512
	_sky.fog_sky_affect=.328
	_sky.fog_aerial_perspective=.428
	_sky.fog_sun_scatter=.082
	_sky.volumetric_fog_density=.0026
	_sky.volumetric_fog_albedo=Color("7c94bf")
	_sky.volumetric_fog_anisotropy=.433
	_sky.volumetric_fog_length=96.
	_sky.volumetric_fog_ambient_inject=.121
	_sky.volumetric_fog_temporal_reprojection_enabled=false
	_sky.ssao_radius=2.09
	_sky.ssao_intensity=2.456
	_sky.ssao_power=1.427
	_moon=DirectionalLight3D.new()
	_moon.name="PolarKey"
	_moon.light_color=Color("83b1ec")
	_moon.light_energy=.411
	_moon.light_specular=.243
	_moon.light_volumetric_fog_energy=.224
	_moon.basis=Basis.looking_at(Vector3(-.71,-.429,-.286))
	_moon.directional_shadow_max_distance=136.
	_moon.directional_shadow_fade_start=.782
	_moon.directional_shadow_split_1=.113
	_moon.directional_shadow_split_2=.283
	_moon.directional_shadow_split_3=.538
	_moon.directional_shadow_blend_splits=true
	_moon.shadow_normal_bias=1.454
	_moon.shadow_bias=.056
	_moon.shadow_blur=1.61
	add_child(_moon)
	_rim=DirectionalLight3D.new()
	_rim.name="NorthLight"
	_rim.light_color=Color("91beee")
	_rim.light_energy=.246
	_rim.light_specular=.126
	_rim.light_volumetric_fog_energy=.173
	_rim.basis=Basis.looking_at(Vector3(.3,-.186,.83))
	add_child(_rim)

func build_water()->void:
	var region:=Plan.new("lee","418","")
	region.weather_scale=Course.STORM
	region.index=0
	region.climate="shelf"
	_sea=Ocean.new()
	_sea.name="LongWave"
	add_child(_sea)
	_sea.sea_scope=342.
	_sea.setup(region,_store,1,.0,6)
	var surface:=_sea.swell
	surface.shader=Tide
	surface.set_shader_parameter("current_map",Ocean.frost_detail())
	surface.set_shader_parameter("shore",Soundings)
	surface.set_shader_parameter("film",Foam)
	surface.set_shader_parameter("scope",_sea.sea_scope)
	surface.set_shader_parameter("strength",Course.SURF)
	surface.set_shader_parameter("shift",Course.SHIFT)
	_sea.ocean.custom_aabb=AABB(Vector3(-343.,-6.,-343.),Vector3(686.,12.,686.))

func build_snow()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=147213
	_drift=ShaderMaterial.new()
	_drift.shader=Drift
	_drift.render_priority=2
	var card:=QuadMesh.new()
	card.size=Vector2.ONE
	card.material=_drift
	_fines=MultiMesh.new()
	_fines.mesh=card
	_fines.transform_format=MultiMesh.TRANSFORM_3D
	_fines.use_custom_data=true
	_fines.instance_count=6224
	for i in _fines.instance_count:
		_fines.set_instance_transform(i,Transform3D.IDENTITY)
		_fines.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	_fines.custom_aabb=AABB(Vector3(-71.,-17.,-123.),Vector3(159.,92.,258.))
	var snow:=MultiMeshInstance3D.new()
	snow.name="WindborneIce"
	snow.multimesh=_fines
	snow.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)

func build_ice()->void:
	for i in 5:
		var finish:=ShaderMaterial.new()
		finish.shader=Glacier
		finish.set_shader_parameter("layers",TextureIce)
		finish.set_shader_parameter("rime_map",Compression)
		finish.set_shader_parameter("grain",Ocean.frost_detail())
		finish.set_shader_parameter("kind",float(i))
		finish.set_shader_parameter("basin",Transform3D.IDENTITY)
		_finishes.append(finish)
	var limit:=Pack.instantiate()
	for obj:MeshInstance3D in limit.find_children("*","MeshInstance3D",true,false):
		var key:=str(obj.name)
		_library[key]=obj.mesh
		if key.begins_with("Cake"):continue
		var kind:=0
		if key in ["Monolith","Scarp"]:kind=1
		if key in ["PressureWest","PressureEast","Prow"]:kind=2
		if key=="Spires":kind=3
		var inst:=MeshInstance3D.new()
		inst.mesh=obj.mesh
		inst.name=key
		inst.material_override=_finishes[kind]
		if key in ["East","West","Spires"]:add_child(inst)
		else:_ice.add_child(inst)
		if key=="Spires":
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key in ["Monolith","Scarp","PressureEast","PressureWest","Prow"]:
			inst.lod_bias=2.24
		_parts[key]=inst
	limit.free()
	loose_ice(false)
	loose_ice(true)

func reserved(field:Dictionary,p:Vector2,r:float)->bool:
	var low:=Vector2i(((p-Vector2.ONE*r)*.166667).floor())
	var high:=Vector2i(((p+Vector2.ONE*r)*.166667).floor())
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var cell:=Vector2i(x,z)
			if field.has(cell):
				for entry:Vector3 in field[cell]:
					if Vector2(entry.x,entry.z).distance_squared_to(p)<(entry.y+r)*(entry.y+r):return true
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var cell:=Vector2i(x,z)
			if not field.has(cell):field[cell]=[]
			field[cell].append(Vector3(p.x,r,p.y))
	return false

func loose_ice(port:bool)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=78831 if port else 198304
	var clouds:={}
	var disks:={}
	if port:
		for lamp in [Vector2(-9.47,-102.3),Vector2(14.63,-102.16)]:reserved(disks,lamp,2.686)
	else:
		for lamp in [Vector2(19.39,-96.3),Vector2(7.6,-149.44),Vector2(34.72,-149.44)]:reserved(disks,lamp,3.446)
		# Open sightline between the white-water impact and the survey beacon.
		reserved(disks,Vector2(-12.15,21.071),13.119)
		reserved(disks,Vector2(-2.36,41.418),7.27)
	var root:=_harbour if port else _ice
	for i in (598 if port else 1073):
		var p:=Vector2(rng.randf_range(-48.,47.),rng.randf_range(-174.,53.))
		var radius:=rng.randf_range(.061,.644)
		if i<55:radius=rng.randf_range(2.44,7.85)
		elif i<173:radius=rng.randf_range(.55,2.361)
		var padding:=radius*1.557+.034
		if port:
			if p.x< -4. and p.y> -30.-padding:continue
			if absf(p.x)<15.+padding:continue
			if p.x>36.-padding:continue
		else:
			if p.y> -60.-padding and p.y< -24.+padding:continue
			if p.y< -56. and p.x>17.-padding:continue
			if p.y> -2. and p.y<11.+padding:continue
			if p.x< -37.+padding and p.y> -1. and p.y<25.+padding:continue
			if p.x< -41.+padding:continue
			if p.x< -16.74+padding and p.y> -77.131-padding and p.y< -55.+padding:continue
			if p.x< -4.+padding and p.y<10.+padding and p.y> -62.-padding:continue
			if p.length()<14.+padding:continue
			if p.distance_to(Vector2(4.,-19.))<9.+padding:continue
			if p.distance_to(Vector2(7.,17.))<9.+padding:continue
			if p.x>36.-padding:continue
		if reserved(disks,p,padding):continue
		var tag:=rng.randi_range(1,7) if radius<2. else rng.randi_range(7,10)
		var key:="Cake%02d"%tag
		var height:=pow(radius,.574)*rng.randf_range(.49,1.382)
		var b:=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.BACK,rng.randf_range(-.116,.116))
		var xf:=Transform3D(b.scaled_local(Vector3(radius,height,radius*rng.randf_range(.52,1.03))),Vector3(p.x,.0,p.y))
		if not clouds.has(key):clouds[key]=[]
		clouds[key].append(xf)
	for key:String in clouds:
		var list:Array=clouds[key]
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=_library[key]
		mesh.instance_count=list.size()
		for i in list.size():mesh.set_instance_transform(i,list[i])
		var field:=MultiMeshInstance3D.new()
		field.name=key+"_Drift"
		field.multimesh=mesh
		field.material_override=_finishes[4]
		field.lod_bias=.612
		if int(key.right(2))<7:field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(field)
		_areas.append(field)

func level(quality:int)->void:
	var q:=clampi(quality,0,3)
	if q==_grade:return
	_grade=q
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	_sky.volumetric_fog_enabled=forward and q>=2
	_sky.ssao_enabled=forward and q>=2
	_sky.glow_enabled=q>0
	_sky.fog_density=.00375 if _sky.volumetric_fog_enabled else .00453
	_moon.shadow_enabled=q>=1
	_moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon.directional_shadow_max_distance=[64.,81.,124.,158.][q]
	_fines.visible_instance_count=[968,2484,4563,6224][q]
	_spray.level(q)
	_docks.level(q)
	for mat in _finishes:mat.set_shader_parameter("detail",float(q)/3.)
	if not _cache.has(q):
		var grid:=PlaneMesh.new()
		grid.size=Vector2.ONE
		grid.material=_sea.swell
		var n:int=[128,186,262,346][q]
		grid.subdivide_depth=n
		grid.subdivide_width=n
		_cache[q]=grid
	_sea.ocean.mesh=_cache[q]
	_sea.swell.set_shader_parameter("quality",float(q))

func pose(seconds:float)->void:
	if not _ready_for_seek:setup()
	var t:=clampf(seconds,.0,duration())
	if is_inside_tree() and _origin!=global_transform:
		_origin=global_transform
		for mat in _finishes:mat.set_shader_parameter("basin",_origin.affine_inverse())
	if _seconds==t:return
	_seconds=t
	var port:=t>=Course.QUAY
	_harbour.visible=port
	_ice.visible=not port
	var shot:=shot_at(t)
	var centre:=Vector2(-17.7,-20.49)
	if shot==1:centre=Vector2(.0,-35.)
	if shot in [2,3]:centre=Vector2(-22.6,-4.343)
	if shot==4:centre=Vector2(.0,.0)
	if shot==5:centre=Vector2(19.,-45.11)
	if port:centre=Vector2(.0,-7.)
	_docks.move(t)
	_drift.set_shader_parameter("seconds",t)
	_drift.set_shader_parameter("guide",_docks.guide_light())
	_sea.ocean.position=Vector3(centre.x,.0,centre.y)
	_sea.seconds=t
	var sea:=_sea.swell
	sea.set_shader_parameter("water_seconds",t)
	sea.set_shader_parameter("centre",centre)
	sea.set_shader_parameter("harbour",1. if port else .0)
	for mat in _finishes:mat.set_shader_parameter("epoch",t)
	if not port:
		_spray.seek(t)
		var falling:=Course.Keel.at(t)
		var chip:=Course.striker(t)
		var buoy:=_docks.gauge.position
		_parts["Monolith"].transform=falling
		_parts["PressureEast"].transform=Course.raft(t,true)
		_parts["PressureWest"].transform=Course.raft(t,false)
		_parts["Prow"].transform=chip
		sea.set_shader_parameter("break_face",Vector4(falling.origin.x,falling.origin.y,falling.basis.x.x,-falling.basis.x.y))
		sea.set_shader_parameter("ice_line",Course.jaws(t))
		sea.set_shader_parameter("gauge",Vector4(buoy.x,buoy.z,chip.origin.x,chip.origin.z))
		sea.set_shader_parameter("beacon",_docks.radiance)

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not _ready_for_seek:setup()
	var t:=clampf(seconds,.0,duration())
	level(quality)
	if _seconds!=t:pose(t)
	var trace:=Course.lens_at(t)
	var local:Transform3D=trace[0]
	lens.global_transform=global_transform*local
	var size:=lens.get_viewport().get_visible_rect().size
	var aspect:=clampf(size.x/maxf(size.y,1.),.8,2.29)
	var aperture:=tan(deg_to_rad(float(trace[1])*.5))
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.fov=rad_to_deg(2.*atan(aperture*(16./9.)/aspect))
	lens.attributes=_lens
	var shot:=shot_at(t)
	var focus:Vector3=trace[2]
	var point:=-(local.affine_inverse()*focus).z
	var amount:float=[.0,.021,.016,.0,.038,.0,.027,.0][shot]
	var deep:=amount>.0 and _grade>=2 and RenderingServer.get_current_rendering_method()=="forward_plus"
	_lens.dof_blur_far_enabled=deep
	_lens.dof_blur_far_distance=point*1.254
	_lens.dof_blur_far_transition=point*1.773
	_lens.dof_blur_near_enabled=deep
	_lens.dof_blur_near_distance=point*.329
	_lens.dof_blur_near_transition=point*.264
	_lens.dof_blur_amount=amount
	lens.near=.092
	lens.far=835.
	lens.environment=_sky
