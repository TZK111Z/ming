extends "res://assets/machines/rig.gd"
## Stainless service spoon. Port is the handle grip. Weak is the lip contact.
const STEEL=preload("res://assets/machines/stainless.gdshader")
func equipment_types()->Dictionary:
	return {"spoon":1.0}

func setup(machine_kind:String="spoon")->void:
	super.setup(machine_kind)
	if not _model:return
	var stainless:=ShaderMaterial.new()
	stainless.shader=STEEL
	stainless.set_shader_parameter("salt",SALT)
	for mi:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mi.material_override=stainless

func grip_to_tip()->Vector3:
	return weakspot()-muzzle()
