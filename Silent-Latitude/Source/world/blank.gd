extends Node3D
## Two shape keys in Blender, driven against actual tip height. Once flattened
## its final form is also visible in the arena and in the saved level.
const Piece=preload("res://assets/foundry/reclaim.glb")
const Surface=preload("res://fx/enamel.gdshader")
const Salt=preload("res://assets/machines/brine.png")
const LOC:=Vector3(.0,.008,3.757)
const OPEN:=1.527
const LOW:=.091
var steel:MeshInstance3D
var enamel:ShaderMaterial
var was:=-1.
var intermediate:=-1
var flat:=-1

func mount()->void:
	var part:=Piece.instantiate()
	add_child(part)
	position=LOC
	rotation.y=-.296
	steel=part.find_children("*","MeshInstance3D",true,false)[0]
	steel.extra_cull_margin=1.28
	enamel=ShaderMaterial.new()
	enamel.shader=Surface
	enamel.set_shader_parameter("salt",Salt)
	steel.material_override=enamel
	intermediate=steel.find_blend_shape_by_name("Buckle")
	flat=steel.find_blend_shape_by_name("Blank")
	assert(intermediate>=0 and flat>=0)
	height(OPEN)

func height(y:float)->void:
	var t:=clampf((OPEN-y)/(OPEN-LOW),.0,1.)
	if absf(t-was)<.000018:return
	was=t
	var latter:=clampf((t-.594)/.406,.0,1.)
	var early:=minf(1.,t/.594)
	steel.set_blend_shape_value(intermediate,early-latter)
	steel.set_blend_shape_value(flat,latter)
	enamel.set_shader_parameter("damage",t)
