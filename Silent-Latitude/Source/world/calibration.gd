extends Node3D
## A temporary, coaxial view of the actual two physical winch spindles.
const Board=preload("res://core/puzzle.gd")
const Play=preload("res://core/expedition.gd")
var eye:Camera3D
var level:Play
var item:Dictionary={}
var key:=""
var hidden:=false
var keep_manual:=false

func attach(game:Play,board:Board)->bool:
	if not game.visual or not game.dressing.mechanics:return false
	var mechanics=game.dressing.mechanics
	key=str(board.config.get("rig",board.id+"_rig"))
	if not mechanics.named.has(key):return false
	item=mechanics.named[key]
	if item.key!="index_winder":return false
	level=game
	level.add_child(self)
	transform=item.root.global_transform
	keep_manual=level.player.manual_override
	level.player.manual_override=true
	level.player.model.visible=false
	level.player.halo.visible=false
	level.player.light.visible=false
	level.player.impulse_light.visible=false
	hidden=true
	eye=Camera3D.new()
	add_child(eye)
	eye.position=Vector3(0.,1.044,4.12)
	eye.near=.047
	eye.far=114.
	eye.current=true
	emit_light(Vector3(-1.574,2.761,2.16),Color("abdffc"),1.323,4.987)
	emit_light(Vector3(1.718,1.14,2.915),Color("ffdda1"),.937,4.218)
	emit_light(Vector3(.52,.197,1.917),Color("94c4e9"),.676,2.487)
	paint(board,.0,true)
	return true

func emit_light(p:Vector3,tint:Color,power:float,reach:float)->void:
	var fill:=OmniLight3D.new()
	fill.light_color=tint
	fill.light_energy=power
	fill.light_specular=.145
	fill.omni_range=reach
	fill.light_volumetric_fog_energy=.103
	fill.light_size=.32
	fill.position=p
	fill.shadow_enabled=false
	add_child(fill)

func paint(board:Board,dt:float,snap:=false)->void:
	if not hidden:return
	var vertical:=get_viewport().get_visible_rect().size.y
	eye.fov=rad_to_deg(2.*atan(vertical/(2.*3.621*274.)))
	var pair:=Vector2(-15.*board.readings[0],-15.*board.readings[1])
	var machinery=level.dressing.mechanics
	machinery.show_index(key,pair,not snap and not level.player.reduced)
	machinery.preview_index(key,dt)
	eye.current=true

func close()->void:
	if hidden and is_instance_valid(level):
		var player=level.player
		var mechanics=level.dressing.mechanics
		if not level.flags.get(item.wake,false):
			mechanics.reset_index(key)
		else:
			mechanics.show_index(key,Vector2.ZERO,false)
			item.preview=false
		player.manual_override=keep_manual
		player.camera.current=true
		player.picture_at(1.)
		hidden=false
	queue_free()
