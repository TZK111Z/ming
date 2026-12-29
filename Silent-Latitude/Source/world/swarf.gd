extends MeshInstance3D
## One draw for a shower of short, hot steel chips. A moving point and a previous
## sample define each camera-facing streak. The light is tied to chip batches.
const Hot=preload("swarf.gdshader")
static var ribbons:ArrayMesh
var iron:ShaderMaterial
var glow:OmniLight3D
var offset:=.0
var born:=.0
var base:=0.
var recent:=false
var time:=0.

func _build(count:int=286)->ArrayMesh:
	var v:=PackedVector3Array()
	var corners:=PackedVector2Array()
	var keys:=PackedColorArray()
	var faces:=PackedInt32Array()
	var rng:=RandomNumberGenerator.new()
	rng.seed=901127
	for i in count:
		var seed0:=Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
		for j in 4:
			v.append(Vector3.ZERO)
			corners.append(Vector2(1. if j in [1,2] else .0,1. if j>=2 else .0))
			keys.append(seed0)
		for j in [0,1,2,0,2,3]:faces.append(i*4+j)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_COLOR]=keys
	a[Mesh.ARRAY_TEX_UV]=corners
	a[Mesh.ARRAY_INDEX]=faces
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.custom_aabb=AABB(Vector3(-4.8,-3.1,-3.3),Vector3(9.6,7.42,8.4))
	return m

func prime(variant:float)->void:
	if not ribbons:ribbons=_build()
	mesh=ribbons
	offset=fposmod(variant*3.17,9.25)
	iron=ShaderMaterial.new()
	iron.shader=Hot
	iron.set_shader_parameter("phase",offset)
	material_override=iron
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	glow=OmniLight3D.new()
	glow.light_color=Color(1.,.433,.169)
	glow.omni_range=5.616
	glow.omni_attenuation=1.08
	glow.light_energy=.0
	glow.position=Vector3(.117,.526,.47)
	glow.shadow_enabled=false
	glow.light_specular=.7
	add_child(glow)

func update_rings(dt:float,t:float,rpm:float,on:bool,reduced:bool)->void:
	if on:
		if not recent:born=t-1.067
		base=t
	recent=on
	visible=(on or (t-base<1.13 and base>0.)) and rpm>.036
	if not visible:
		glow.light_energy=.0
		return
	time=t
	var q:=fposmod(t+offset,.953)/.953
	var fire:=pow(maxf(.0,sin(PI*q)),3.)*(.83+.17*sin(t*8.58+offset))
	iron.set_shader_parameter("clock_seconds",t)
	iron.set_shader_parameter("rate",rpm)
	iron.set_shader_parameter("end_gap",.0 if on else t-base)
	iron.set_shader_parameter("dampen",.338 if reduced else 1.)
	var wanted:float=2.57*rpm*(.129+fire*.874) if on else .0
	if reduced:wanted=.457*rpm if on else .0
	glow.light_energy=lerpf(glow.light_energy,wanted,1.-exp(-dt*24.))
