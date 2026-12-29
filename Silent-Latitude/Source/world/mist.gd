extends MultiMeshInstance3D
const Ocean=preload("ocean.gd")
var jet:ShaderMaterial
var base:=.134
func plume(from:Vector3,wind:Vector3,w:float,strength:float,colour:Color,seconds:float,num:=22) -> void:
	position=from
	base=strength
	var r:=RandomNumberGenerator.new()
	r.seed=absi(hash(from))+47
	jet=ShaderMaterial.new()
	jet.shader=preload("mist.gdshader")
	jet.set_shader_parameter("draft",wind)
	jet.set_shader_parameter("cloud",Ocean.frost_detail())
	jet.set_shader_parameter("shade",colour)
	jet.set_shader_parameter("opacity",base)
	jet.set_shader_parameter("radius",w)
	jet.set_shader_parameter("period",seconds)
	jet.set_shader_parameter("spread",w*.702)
	jet.set_shader_parameter("seed",r.randf_range(.25,52.71))
	var primitive:=QuadMesh.new()
	primitive.size=Vector2.ONE
	primitive.material=jet
	var bundle:=MultiMesh.new()
	bundle.transform_format=MultiMesh.TRANSFORM_3D
	bundle.use_custom_data=true
	bundle.mesh=primitive
	bundle.instance_count=num
	for i in num:
		bundle.set_instance_transform(i,Transform3D.IDENTITY)
		bundle.set_instance_custom_data(i,Color(float(i)/num,r.randf(),r.randf(),r.randf()))
	var length_m:=wind.length()*2.+w*3.
	bundle.custom_aabb=AABB(-Vector3.ONE*length_m,Vector3.ONE*length_m*2.)
	multimesh=bundle
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func intensity(k:float) -> void:
	visible=k>.01
	jet.set_shader_parameter("opacity",base*k)
