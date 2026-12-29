extends Node3D
## Running rigging for the port davit and tide-station tow. All lift
## progress is derived from the same saved times as the mission actions.
const Lead=preload("res://world/line_3d.gd")
const Pumps=preload("res://travel/sea/handling.gd")
const POST:=Vector3(-1.532,1.203,4.617)
const LIFT:=POST+Vector3.UP*1.622
const HOOK:=Vector3(1.537,1.024,0.)
const AFT:=Vector3(0.,1.409,6.31)
const CRANE:=Vector3(222.024,11.581,-2160.)
var trip
var cutter
var ice
var jib:Node3D
var cargo:Node3D
var gauge:Node3D
var sinker:Node3D
var optic:MeshInstance3D
var beacon:OmniLight3D
var line:=Lead.new()
var dock:=Lead.new()
var ties:Array[MultiMeshInstance3D]=[]
var pulse:=0.

func setup(stage,launch,pack) -> void:
	trip=stage
	cutter=launch
	ice=pack
	var depot=trip.depot
	for i in 2:
		var rope:=Lead.new()
		add_child(rope)
		rope.prepare(Color("bca27c"),.042,16)
		ties.append(rope)
	add_child(line)
	line.prepare(Color("f2aa44"),.031,21)
	add_child(dock)
	dock.prepare(Color("cdaf73"),.03,19)
	if stage.lee:
		gauge=depot.dynamic("buoy_tide",self)
		ice.light_at(gauge,Vector3(0.,2.773,0.),Color("ffb632"),1.96)
		sinker=depot.dynamic("buoy_sinker",self)
		ice.light_at(sinker,Vector3(.0,.76,.0),Color("ff912f"),1.26)
		cargo=depot.dynamic("buoy_tide",self)
	else:
		var fixed:Node3D=depot.dynamic("salvage_post",cutter)
		fixed.position=POST
		jib=depot.dynamic("salvage_jib",cutter)
		jib.position=LIFT
		cargo=depot.dynamic("drift_crate",self)
	beacon=OmniLight3D.new()
	beacon.position=Vector3(0.,2.74,0.) if stage.lee else Vector3(-.564,1.22,.231)
	beacon.light_color=Color("ffa727")
	beacon.light_size=.147
	beacon.light_specular=.19
	beacon.omni_range=4.5
	beacon.omni_attenuation=1.52
	beacon.distance_fade_enabled=true
	beacon.distance_fade_begin=54.
	beacon.distance_fade_length=11.
	cargo.add_child(beacon)
	optic=ice.light_at(cargo,beacon.position,Color("ff991a"),1.56)

func _floating(p:Vector2,tm:float,ctrl:=false) -> Transform3D:
	var pos:=p
	if not ctrl:pos=ice.clear_hull(p)
	var v:Vector3=trip.world(pos,0.)
	v.y=cutter.sample_height(v,tm)*.72+.057
	var roll:=sin(tm*1.61+p.y*.451)*.063
	var yaw:=sin(tm*.26+p.x*.17)*.534
	return Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll),v)

func update(tm:float,alpha:float) -> void:
	for i in ties.size():
		var rope=ties[i]
		rope.visible=not trip.ship.released and trip.ship.p.y<13.
		if rope.visible:
			var start:=Vector3(-7.84,1.69,1.32 if i==0 else -6.68)
			var bitt:=Vector3(-2.18,1.44,4.67 if i==0 else -4.77)
			rope.endpoints(start,cutter.transform*bitt,.377)
	line.visible=false
	dock.visible=false
	var distance:float=trip.ship.p.distance_to(trip.route.loose(tm))
	var onboard:bool=trip.salvage_at>=0. and trip.transfer_at<0.
	var latched:bool=trip.transfer_at>=0.
	pulse=.48+.52*pow(.5+.5*sin(tm*4.73),3.1) if not trip.options.get("photosafe",false) else .78
	beacon.light_energy=2.31*pulse
	optic.scale=Vector3.ONE*pulse
	cargo.visible=distance<572. or onboard or latched
	if trip.lee:
		gauge.transform=_floating(trip.route.survey,tm)
		sinker.transform=_floating(trip.route.pier,tm)
		gauge.visible=trip.ship.p.distance_to(trip.route.survey)<521.
		sinker.visible=trip.ship.p.distance_to(trip.route.pier)<521.
		if onboard:
			var spot:Vector2=trip.ship.last_tug.lerp(trip.ship.tug,alpha)
			cargo.transform=_floating(spot,tm,true)
			var delta:Vector3=cutter.position-cargo.position
			var forward:=atan2(delta.x,delta.z)
			cargo.basis=Basis(Vector3.UP,forward)*Basis(Vector3.RIGHT,.28*trip.ship.strain)
			var tow_from:=AFT
			if trip.ship.guide_t<2.2:tow_from=_link(trim_to_deck(spot),smoothstep(.85,2.19,trip.ship.guide_t))
			line.endpoints(cutter.transform*tow_from,cargo.transform*Vector3(0.,.768,.175),lerpf(.562,.069,trip.ship.strain))
		elif latched:
			var pos:Vector2=trip.transfer.lerp(trip.route.pier+Vector2(-1.97,0.),smoothstep(.0,2.13,tm-trip.transfer_at))
			cargo.transform=_floating(pos,tm)
			line.endpoints(sinker.position+Vector3.UP*.613,cargo.position+Vector3.UP*.729,.23)
		else:cargo.transform=_floating(trip.route.loose(tm),tm)
	else:
		_locker(tm,onboard,latched)

func trim_to_deck(spot:Vector2) -> Vector2:
	return trip.ship.relative(spot)

func _link(xy:Vector2,f:float) -> Vector3:
	var x:=clampf(xy.x,-2.2,2.2)
	var y:=clampf(xy.y,-5.7,5.69)
	if absf(x)<2.18 and absf(y)<5.:x=2.16*signf(x+.0001)
	return Vector3(x,1.617,y).lerp(AFT,f)

func _locker(tm:float,onboard:bool,latched:bool) -> void:
	var t:float=tm-trip.salvage_at
	var bearing:=-PI*.5
	if onboard:
		bearing=lerpf(bearing,-PI,smoothstep(.0,1.13,t))
		bearing=lerpf(bearing,.0,smoothstep(2.53,4.31,t))
		bearing=lerpf(bearing,-PI*.5,smoothstep(5.91,7.13,t))
	jib.rotation.y=bearing
	var arm:Vector3=jib.transform*HOOK
	var hoist_tip:Vector3=cutter.transform*arm
	var stay:=Vector3(-1.771,1.607,5.868)
	var lead:Vector3=cutter.transform*stay
	if onboard:
		optic.visible=t<1.74
		beacon.visible=t<1.74
		var spot:Vector2=Pumps.round_side(trip.grab_local,Vector2(-3.069,4.617),smoothstep(.0,1.52,t))
		var p:=Vector3(spot.x,.063,spot.y)
		if t>1.52:
			p=Vector3(arm.x,lerpf(.063,2.296,smoothstep(1.52,2.52,t)),arm.z)
			p.y=lerpf(p.y,1.349,smoothstep(4.31,5.47,t))
			if t>5.47:p=Vector3(0.,1.349,4.617)
		cargo.transform=cutter.transform*Transform3D(Basis.IDENTITY,p)
		lead=cargo.transform*Vector3(0.,1.119,0.)
		lead=lead.lerp(cutter.transform*stay,smoothstep(5.47,6.86,t))
		if t<1.267:
			var clip:Vector3=cutter.transform*_link(spot,0.)
			clip=clip.lerp(hoist_tip,smoothstep(.74,1.267,t))
			dock.endpoints(clip,lead,.156)
			lead=clip
	elif latched:
		optic.visible=false
		beacon.visible=false
		var u:float=tm-trip.transfer_at
		var start:Vector3=trip.world(trip.transfer,1.349)
		var phase:=smoothstep(.0,2.86,u)
		var base:=start.lerp(CRANE-Vector3.UP*1.119,phase)
		cargo.transform=Transform3D(Basis(Vector3.UP,sin(u*1.272)*.078),base)
		dock.endpoints(CRANE,cargo.transform*Vector3(0.,1.119,0.),.08*(1.-phase))
	else:
		cargo.transform=_floating(trip.route.loose(tm),tm)
	line.endpoints(hoist_tip,lead,.067 if onboard else .183)

