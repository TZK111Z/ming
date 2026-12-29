extends Node3D
## Local scene ownership keeps mission cut-ins and reloads independent.
const Weather=preload("res://travel/sea/weather.gd")
const Coast=preload("res://travel/sea/shore.gd")
const Drift=preload("res://travel/sea/pack_ice.gd")
const Rig=preload("res://travel/sea/rigging.gd")
const Tender=preload("res://travel/sea/bridge.gd")
const Store=preload("res://world/store.gd")

var wildlife:=preload("res://world/fauna.gd").new()
var trip
var sky:=Weather.new()
var shore:=Coast.new()
var pack:=Drift.new()
var cutter:=Tender.new()
var rig:=Rig.new()
var eye:=Camera3D.new()
var library:=Store.new()

func setup(stage) -> void:
	trip=stage
	for item in [sky,shore,pack,cutter,rig,eye]:add_child(item)
	sky.setup(stage,library)
	shore.setup(stage,library,sky.sea)
	pack.setup(stage,library,sky.sea,shore)
	cutter.commission(stage,sky.sea)
	rig.setup(stage,cutter,pack)
	add_child(wildlife)
	wildlife.channel(trip,sky.sea)
	eye.far=981.
	eye.current=true

func adjust() -> void:
	sky.adjust()
	cutter.quality=trip.quality

func draw_frame(dt:float,alpha:float) -> void:
	var tm:float=maxf(0.,trip.elapsed-(1.-alpha)/60.)
	var where:Vector3=trip.world(trip.ship.p,2.8)
	sky.update_sea(where,tm)
	cutter.move_boat(dt,alpha,tm)
	cutter.place_eye(eye,dt,tm)
	if sky.sea.snow:
		sky.sea.snow.position=eye.position
		sky.sea.squall.set_shader_parameter("eye",eye.position)
	pack.update(tm)
	wildlife.sky(eye.position,tm,trip)
	rig.update(tm,alpha)

