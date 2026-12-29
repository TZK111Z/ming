extends Node3D
## Optional close-shot controls for static prop_ meshes. All times and poses are absolute.
## Add to a Node3D and call setup("roster"), setup("tapedeck") or setup("signout").
## Numbering follows the stamped units, 1 through 6. Positive local Z faces the player.
const NAMES := ["Leah Ward", "Finn Ward", "Malik", "Ines", "Yue", "Gunnar"]
const ROOT := "res://assets/equipment/prop_"
const PITCH := .107
const KEY_CENTRE := Vector3(0., .06988, .00862)
# The split rings hang at slightly different angles. Use each measured AABB offset.
const PIN_DEPTH := [.008620, .008584, .008424, .008275, .008135, .008005]
const TAG_BUSH := Vector3(0., .124, -.000076)
const KEY_REST := Vector3(0., .01662, .0158975)
const TAG_REST := Vector3(0., .14114, .0233935)
var _mode := ""
var _items := {}
var _members := {}

func _add(which: String) -> Node3D:
    var base := (load(ROOT + which + ".glb") as PackedScene).instantiate() as Node3D
    base.name = which
    add_child(base)
    _items[which] = base
    return base

func _read_parts(item: Node3D) -> void:
    for child: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
        _members[String(child.name)] = child

func _reset() -> void:
    for old: Node3D in _items.values():
        old.free()
    _items.clear()
    _members.clear()
    _indicator = null

func setup(kind: String = "roster") -> void:
    if _mode == kind:
        return
    _reset()
    _mode = kind
    var base := _add(kind)
    match kind:
        "roster":
            for i in range(1, 7):
                _add("tag%02d" % i)
                _add("key%02d" % i)
                set_tag(i, 0.)
                set_key(i, 0.)
        "signout":
            _read_parts(base)
        "tapedeck":
            _read_parts(base)
            _read_parts(_add("cassette"))
            _prepare_deck()
            tape(0., 0., 0.)

## Returns the live, movable piece or named part in this instance, without duplicating it.
func piece(which: String, number: int = 0) -> Node3D:
    if number > 0:
        which += "%02d" % number
    return _items.get(which, _members.get(which)) as Node3D

func _swing(basis_now: Basis, centre: Vector3, translation: Vector3) -> Transform3D:
    return Transform3D(basis_now, translation + centre - basis_now * centre)

## Set removal=0 to dock and 1 to pocket. With hide_end=false, 1 holds the item for inspection.
func set_key(number: int, removal: float, hide_end: bool = true) -> void:
    var item := piece("key", number)
    if not item:
        return
    var k := clampf(removal, 0., 1.)
    item.visible = k < 1. or not hide_end
    var pull := smoothstep(0., .69, k)
    var lift := smoothstep(.60, 1., k)
    var x := (number - 3.5) * PITCH
    var position_now := KEY_REST + Vector3(x + .018 * lift, .017 * lift, .052 * pull + .087 * lift)
    var hold := Basis.from_euler(Vector3(-.126, .394, -.168) * lift)
    var centre := KEY_CENTRE
    centre.z = PIN_DEPTH[number - 1]
    position_now.z += KEY_CENTRE.z - centre.z
    item.transform = _swing(hold, centre, position_now)

func set_tag(number: int, removal: float, hide_end: bool = true) -> void:
    var item := piece("tag", number)
    if not item:
        return
    var k := clampf(removal, 0., 1.)
    item.visible = k < 1. or not hide_end
    var clear_lip := smoothstep(0., .194, k)
    var pull := smoothstep(.15, .594, k)
    var lift := smoothstep(.486, 1., k)
    var x := (number - 3.5) * PITCH
    var offset := Vector3(x - .022 * lift, .00186 * clear_lip + .021 * lift, .039 * pull + .113 * lift)
    var swing := -.039 + .014 * float((number * 7) % 6)
    var hold := Basis.from_euler(Vector3(-.142 * lift, -.229 * lift, swing + .106 * lift))
    item.transform = _swing(hold, TAG_BUSH, TAG_REST + offset)

## Sign-out sheet annotations can be revealed independently during the scene.
func notes(blue: bool, pencil: bool) -> void:
    if _mode != "signout":
        return
    piece("BlueInk").visible = blue
    piece("Pencil").visible = pencil

# Coordinates include the handle and the cassette's head guide in their AABB centres.
const DECK_ORIGIN := Vector3(.00002808, 0., -.00818495)
const HINGE := DECK_ORIGIN + Vector3(0., .05392, -.0115)
const VU_AXIS := DECK_ORIGIN + Vector3(.03842, .06121, -.07312)
const SEATED := DECK_ORIGIN + Vector3(0., .03487, .02888)
var _indicator: StandardMaterial3D

func _prepare_deck() -> void:
    var lamp := piece("RunLamp") as MeshInstance3D
    _indicator = lamp.get_active_material(0).duplicate() as StandardMaterial3D
    _indicator.emission_enabled = true
    _indicator.emission = Color("ff5628")
    _indicator.emission_energy_multiplier = 0.
    lamp.material_override = _indicator

func _advance(seconds: float, force: float, level: float) -> void:
    var t := maxf(0., seconds)
    for i in 2:
        var reel := piece("Supply" if i == 0 else "TakeUp")
        var axis := Vector3(-.02125 if i == 0 else .02125, .00701836, -.00156)
        # Normal cassette speed is 47.625 mm/s at the capstan.
        var w := .047625 / (.01819 if i == 0 else .01367)
        reel.transform = _swing(Basis(Vector3.UP, fposmod(t * w, TAU)), axis, Vector3.ZERO)
    var reading := t / 1.78
    for i in 3:
        var step := pow(10., 2 - i)
        var before := floorf(reading / step)
        var number := fposmod(before, 10.) + smoothstep(step - .137, step, fposmod(reading, step))
        var at := DECK_ORIGIN + Vector3(.01646 + i * .01067, .05142, -.05374)
        var axis := Basis(Vector3.RIGHT, -number * TAU * .1)
        piece("Wheel%d" % i).transform = _swing(axis, at, Vector3.ZERO)
    var gain := clampf(level, 0., 1.)
    if level < 0.:
        gain = .474 + .137 * sin(17.31 * t) + .173 * sin(8.72 * t) + .076 * sin(33.41 * t)
    piece("Meter").transform = _swing(Basis(Vector3.UP, deg_to_rad(-92. * force * gain)), VU_AXIS, Vector3.ZERO)
    _indicator.emission_energy_multiplier = 2.74 * force

## Absolute insertion time, 0 empty to 1 seated. Decrease to eject.
## Press and release the mechanical play key with 'play'. Keep seconds fixed when paused.
## An optional 0..1 sound level drives the VU. Below zero, the pointer uses a visual proxy.
func tape(insertion: float, play: float, seconds: float, level: float = -1., hide_end: bool = true) -> void:
    if _mode != "tapedeck":
        return
    var u := clampf(insertion, 0., 1.)
    var pressed := clampf(play, 0., 1.) * smoothstep(.95, 1., u)
    var open := smoothstep(.021, .202, u) * (1. - smoothstep(.751, .969, u))
    var lid := _swing(Basis(Vector3.RIGHT, deg_to_rad(-89.7 * open)), HINGE, Vector3.ZERO)
    piece("DeckLid").transform = lid
    piece("DeckWindow").transform = lid
    var item := piece("cassette")
    item.visible = u > 0. or not hide_end
    var approach := smoothstep(.134, .569, u)
    var align := smoothstep(.168, .542, u)
    var settle := smoothstep(.544, .737, u)
    var offset := Vector3(-.036, .093, .141).lerp(Vector3(0., .039, 0.), approach)
    var orientation := Basis.from_euler(Vector3(.312, -.247, .214) * (1. - align))
    item.transform = Transform3D(orientation, SEATED + offset * (1. - settle))
    var stop := smoothstep(0., .047, u) * (1. - smoothstep(.062, .119, u))
    piece("Stop").position.y = -.00464 * stop
    piece("Play").position.y = -.00581 * pressed
    _advance(seconds, pressed, level)
