extends Node3D
## Positive local Z is the face of the sealed compartment.
var key: String
var info: Dictionary
var opened:=0.0
var target:=false
var unlocked:=false
var paused:=false
var sealed:=false
var left: Node3D
var right: Node3D
var plate: StaticBody3D
var skin: StandardMaterial3D
var lamp: OmniLight3D
var sign_text := ""
var hold:=0.0
var lock_until:=0.0
var seen:=false
var models_enabled:=true
var panel_origin:=Vector3.ZERO
var auto_on:=true
var trigger:=false

func build(spec: Dictionary,store,with_model:=true) -> void:
	info=spec
	key=spec.id
	sealed=spec.sealed
	auto_on=not spec.manual
	models_enabled=with_model
	unlocked=spec.need=="" and spec.power and not sealed
	plate=StaticBody3D.new()
	plate.collision_layer=1
	plate.collision_mask=0
	plate.set_meta("hatch",key)
	add_child(plate)
	store.shape(plate,Vector3(0,1.5,-.085),Vector3(2.38,3,.22))
	if with_model:
		right=store.dynamic("door_leaf",self)
		left=store.dynamic("door_leaf",self)
		left.scale.x=-1
		skin=StandardMaterial3D.new()
		skin.emission_enabled=true
		skin.emission_energy_multiplier=3.2
		var bar:=BoxMesh.new()
		bar.size=Vector3(.73,.043,.038)
		bar.material=skin
		for z in [.20,-.38]:
			var lens:=MeshInstance3D.new()
			add_child(lens)
			lens.mesh=bar
			lens.position=Vector3(0,3.13,z)
			lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_color()
	panel_origin=position+transform.basis*Vector3(1.47,1.35,.29)
	place(0.0)

func _color() -> void:
	if skin:
		var c:=Color("21d6bf") if unlocked else Color("fa4b28")
		skin.albedo_color=c
		skin.emission=c
		skin.emission_energy_multiplier=4.5 if opened<.34 else 1.25

func place(fraction: float) -> void:
	var had:=opened
	opened=clampf(fraction,0.0,1.0)
	if right:
		right.position.x=.6+opened*1.22
		left.position.x=-right.position.x
		if (had<.34)!=(opened<.34): _color()
	plate.collision_layer=1 if opened<.62 else 0

func tick(dt: float,player: Vector3,clearance: bool,bystander:=false) -> int:
	var clear:=clearance and not sealed
	if unlocked!=clear:
		unlocked=clear
		_color()
	var local:=transform.affine_inverse()*player
	var near:=absf(local.x)<1.53 and absf(local.z)<2.65 and absf(local.y)<2.7
	var inside:=absf(local.x)<1.6 and absf(local.z+.085)<.96 and absf(local.y)<2.7
	if near or bystander: hold=1.3
	else: hold=maxf(0,hold-dt)
	if lock_until>0: lock_until=maxf(0,lock_until-dt)
	var wanted:=unlocked and ((auto_on and (near or bystander)) or trigger or (target and hold>0))
	if not info.close and seen and unlocked: wanted=true
	if (inside or bystander) and opened>.18: wanted=true
	if lock_until>0 and not inside: wanted=false
	if paused: return 0
	var event:=0
	if target!=wanted:
		event=1 if wanted else -1
		target=wanted
		if target: seen=true
	if (target and opened<1) or (not target and opened>0):
		place(move_toward(opened,1.0 if target else 0.0,dt*info.speed*(1.36 if target else .92)))
	if trigger and opened>=1: trigger=false
	return event
