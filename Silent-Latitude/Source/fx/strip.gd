extends MultiMeshInstance3D
## A single bounded stream of independent optical sprites drawn with one call.
var limit:=0
var used:=0
var compact:=true
var material:ShaderMaterial

func setup(shader:Shader,count:int,priority:int,extra:={}) -> void:
	material=ShaderMaterial.new()
	material.shader=shader
	material.render_priority=priority
	for key in extra:material.set_shader_parameter(key,extra[key])
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.material=material
	var bundle:=MultiMesh.new()
	bundle.transform_format=MultiMesh.TRANSFORM_3D
	bundle.mesh=plane
	bundle.use_colors=true
	bundle.use_custom_data=true
	bundle.instance_count=count
	bundle.visible_instance_count=0
	bundle.custom_aabb=AABB(-Vector3.ONE*1000.,Vector3.ONE*2000.)
	multimesh=bundle
	limit=count
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	visible=false

func start() -> void:used=0

func add_sprite(tf:Transform3D,albedo:Color,custom:Color) -> void:
	if used>=limit:return
	multimesh.set_instance_transform(used,tf)
	multimesh.set_instance_color(used,albedo)
	multimesh.set_instance_custom_data(used,custom)
	used+=1

func finish() -> void:
	visible=used>0
	multimesh.visible_instance_count=used
