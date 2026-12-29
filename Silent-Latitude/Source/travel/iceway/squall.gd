extends RefCounted
## Haze, low polar sun, windborne crystals and sea. All settings live on the
## mission camera or on children of its scene. The campaign world is untouched.
const Mission=preload("res://travel/iceway/main.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const WINDPACK=preload("res://travel/iceway/spindrift.png")
const CLOUD=preload("res://assets/surfaces/polar_sky.png")
const HORIZON=preload("res://world/horizon.gdshader")
const FLURRY=preload("res://world/flurry.gdshader")
const SWELL=preload("res://world/swell.gdshader")
const PARTICLES:=15842
var stage:Mission
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var flakes:=MultiMeshInstance3D.new()
var field:=ShaderMaterial.new()
var surface:=ShaderMaterial.new()
var sea:=MeshInstance3D.new()
var night:=false
var dawn:=false
var forward:=false
var hardware:=2
var exposure:=1.
var flash_safe:=false
var sun_start:=1.
var grey:=Color.WHITE
var air:=Color.WHITE
var haze:=.0
var cabin:=false

func build(root:Node3D,m:Mission) -> void:
    stage=m
    night=m.id=="moraine"
    dawn=m.id=="quarry"
    forward=RenderingServer.get_current_rendering_method()=="forward_plus"
    m.camera.environment=env
    env.background_mode=Environment.BG_SKY
    var sky:=Sky.new()
    var sphere:=ShaderMaterial.new()
    sphere.shader=HORIZON
    sphere.set_shader_parameter("panorama",CLOUD)
    sphere.set_shader_parameter("sky_power",.56 if night else 1.39 if dawn else 1.26)
    sphere.set_shader_parameter("sky_tint",Color("9aaed1") if night else Color("ffdbc3") if dawn else Color("f1f8ff"))
    sky.sky_material=sphere
    sky.radiance_size=Sky.RADIANCE_SIZE_128
    env.sky=sky
    env.sky_rotation=Vector3(.0,-.77 if night else .58 if dawn else -.91,.0)
    env.background_energy_multiplier=1.
    env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_color=Color("8ba4be") if night else Color("94a7b7")
    env.ambient_light_sky_contribution=.67 if night else .76
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode=Environment.TONE_MAPPER_ACES
    env.tonemap_white=4.17
    env.ssao_radius=.91
    env.ssao_intensity=2.64
    env.ssao_power=1.36
    env.ssao_detail=.7
    env.ssao_light_affect=.28
    env.ssao_sharpness=.94
    env.ssil_radius=2.1
    env.ssil_intensity=.81
    env.ssr_max_steps=43
    env.ssr_depth_tolerance=.26
    env.adjustment_enabled=true
    env.adjustment_brightness=1.006
    env.adjustment_contrast=1.058
    env.adjustment_saturation=.923
    env.glow_intensity=.48
    env.glow_strength=.92
    env.glow_bloom=.009
    env.glow_hdr_threshold=1.17
    env.glow_hdr_scale=1.62
    env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    for j in 7:env.set_glow_level(j,[.0,.09,.23,.27,.17,.14,.044][j])
    env.fog_enabled=true
    grey=Color("5a7896") if night else Color("b9afb0") if dawn else Color("8ea7bd")
    air=Color("92abbe") if night else Color("bfced3") if dawn else Color("b4c8d8")
    env.fog_light_color=grey
    env.fog_sun_scatter=.046 if night else .231 if dawn else .132
    env.fog_sky_affect=.23
    env.volumetric_fog_albedo=Color("aec6d6")
    env.volumetric_fog_anisotropy=.47
    env.volumetric_fog_length=45.
    env.volumetric_fog_ambient_inject=.39
    env.volumetric_fog_temporal_reprojection_amount=.76
    sun_start=.51 if night else 1.48 if dawn else 1.08
    root.add_child(sun)
    sun.light_color=Color("93baff") if night else Color("ffcc99") if dawn else Color("d1e3ff")
    sun.light_indirect_energy=.36
    sun.light_specular=.73
    sun.light_volumetric_fog_energy=.15
    sun.light_angular_distance=.37
    sun.directional_shadow_max_distance=113.
    sun.directional_shadow_fade_start=.78
    sun.directional_shadow_blend_splits=true
    sun.shadow_normal_bias=.92
    sun.shadow_bias=.032
    sun.rotation_degrees=Vector3(-21.,-116.,.0) if night else Vector3(-18.42,131.,.0) if dawn else Vector3(-26.,-126.,.0)
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    field.shader=FLURRY
    field.set_shader_parameter("tint",Color("a5bccc") if night else Color("c7d4df"))
    field.set_shader_parameter("chart",Vector4(-4333.,-4333.,1.,1.))
    field.set_shader_parameter("ceiling",WINDPACK)
    field.set_shader_parameter("volume",33.)
    var quad:=QuadMesh.new()
    quad.material=field
    mm.mesh=quad
    mm.instance_count=PARTICLES
    var rng:=RandomNumberGenerator.new()
    rng.seed=15264
    for i in PARTICLES:
        mm.set_instance_transform(i,Transform3D.IDENTITY)
        mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    flakes.multimesh=mm
    flakes.custom_aabb=AABB(Vector3(-21.,-21.,-21.),Vector3(42.,42.,42.))
    flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(flakes)
    var unit:=PlaneMesh.new()
    unit.size=Vector2.ONE
    unit.subdivide_width=119
    unit.subdivide_depth=119
    surface.shader=SWELL
    surface.set_shader_parameter("scope",537.)
    surface.set_shader_parameter("current_map",WINDPACK)
    unit.material=surface
    sea.mesh=unit
    sea.custom_aabb=AABB(Vector3(-540.,-4.,-540.),Vector3(1080.,8.,1080.))
    sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(sea)

func configure() -> void:
    hardware=stage.quality
    flash_safe=bool(stage.options.get("photosafe",false))
    exposure=float(stage.options.get("exposure",100))*.01
    env.tonemap_exposure=exposure*(1.16 if night else 1.05 if dawn else 1.09)
    env.ssao_enabled=forward and hardware>=2
    env.ssil_enabled=forward and hardware>=3
    env.ssr_enabled=forward and hardware>=3
    env.glow_enabled=hardware>=1 and not flash_safe
    env.volumetric_fog_enabled=forward and hardware>=2
    sun.shadow_enabled=hardware>=1
    sun.directional_shadow_max_distance=[48.,69.,99.,131.][hardware]

func update(s:float,eye:Vector3) -> void:
    var now:=stage.elapsed
    var storm:=stage.weather
    var cover:=.0
    if stage.id=="traveller":cover=1.-smoothstep(34.,42.,s)
    if night:cover=smoothstep(1832.,1848.,s)*(1.-smoothstep(2052.,2062.,s))
    var snow:=storm*(1.-cover*.97)
    var wall:=smoothstep(.45,1.,storm)
    sun.light_energy=sun_start*(.99-storm*.36-wall*.39)
    env.fog_light_energy=(.406 if night else .678 if dawn else .72)+wall*(.056 if night else .251)
    env.ambient_light_energy=(.79 if night else .76 if dawn else .68)+storm*.104
    env.fog_light_color=grey.lerp(air,wall*.94)
    env.fog_density=.00456+.0032*storm+.0212*wall
    env.fog_sky_affect=.21+.731*wall
    if env.volumetric_fog_enabled:
        env.volumetric_fog_density=.00178+.0031*storm+.0056*wall
    var total:int=[3846,7153,11542,PARTICLES][hardware]
    flakes.multimesh.visible_instance_count=roundi(total*(.062+snow*.938))
    flakes.position=eye
    flakes.visible=cover<.99
    field.set_shader_parameter("eye",eye)
    field.set_shader_parameter("spray",(.23+.91*snow)*(.59 if stage.reduced else 1.))
    field.set_shader_parameter("current",Vector3(5.83 if night else 4.24 if dawn else 5.07,-1.37,.75))
    sea.visible=stage.route.read(stage.route.exposure,s)>.003
    if sea.visible:
        sea.position=Vector3(roundf(eye.x*.2)*5.,Survey.SEA,roundf(eye.z*.2)*5.)
        surface.set_shader_parameter("strength",.91+storm*1.4)
        surface.set_shader_parameter("water_seconds",now)
