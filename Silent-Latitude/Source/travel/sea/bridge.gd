extends "res://world/launch.gd"
## Piloted variant of the same transverse-frame hull as the cutscene cutter.
## The bridge, linked wipers, self-centring wheel and jet buckets move locally.
const SPRAY=preload("res://travel/sea/spray.gdshader")
const DISPLAY=preload("res://travel/sea/display.gdshader")
const GLASS=preload("res://travel/sea/windshield.gdshader")
const WINDSCREEN:=.299289
const BANK:=Vector3(.520,2.061,-1.991)
const HELM:=Vector3(.523,2.765,-1.552)
var trip
var foam:=ShaderMaterial.new()
var foam_bank:=MultiMeshInstance3D.new()
var wheel:Node3D
var levers:Node3D
var arms:Array[Node3D]=[]
var blades:Array[Node3D]=[]
var screens:Array[ShaderMaterial]=[]
var canopy:ShaderMaterial
var chart_image:Image
var plot_texture:ImageTexture
var last_update:=-4.
var follow:=.0
var camera_spring:=.0
var cockpit_light:OmniLight3D

func commission(stage,gulf:Ocean) -> void:
	trip=stage
	outfit(stage.depot,gulf,stage.world(stage.ship.p,0.),-stage.ship.heading,stage.quality,"rescue_helm")
	model_key="rescue_boat"
	var lib:Store=stage.depot
	canopy=ShaderMaterial.new()
	canopy.shader=GLASS
	canopy.set_shader_parameter("grain",gulf.frost_detail())
	for child in craft.get_children():
		if not (child is MeshInstance3D):continue
		for s in child.mesh.get_surface_count():
			var material:Material=child.mesh.surface_get_material(s)
			if material!=null and material.resource_name.begins_with("SK_CabinGlass"):
				child.set_surface_override_material(s,canopy)
	wheel=lib.dynamic("helm_wheel",self)
	levers=lib.dynamic("helm_throttle",self)
	for i in 2:
		arms.append(lib.dynamic("helm_wiper",self))
		blades.append(lib.dynamic("helm_blade",self))
	chart_image=Image.create(464,268,false,Image.FORMAT_RGB8)
	chart_image.fill(Color("062934"))
	plot_texture=ImageTexture.create_from_image(chart_image)
	for i in 5:
		var mesh:=QuadMesh.new()
		mesh.size=Vector2(.335,.193)
		var mat:=ShaderMaterial.new()
		mat.shader=DISPLAY
		mat.set_shader_parameter("plot",plot_texture)
		mat.set_shader_parameter("device",i)
		screens.append(mat)
		mesh.material=mat
		var lcd:=MeshInstance3D.new()
		lcd.mesh=mesh
		lcd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x:float=[-.721,-.302,.117,.536,.955][i]
		var tilt:=Basis(Vector3.RIGHT,deg_to_rad(-22.))
		lcd.transform=Transform3D(tilt,Vector3(x,2.207,-2.272)+tilt*Vector3(-.008,.008,.0095))
		add_child(lcd)
	_overhead()
	_spray_bank()
	deck_light=_fill(Vector3(.12,3.471,3.546),Color("ffc27d"),1.21,5.56)
	var cabin:=_fill(Vector3(0.,2.894,-.77),Color("9dccdf"),.87,4.82)
	cabin.light_specular=0.
	cockpit_light=_fill(Vector3(.061,2.571,-1.54),Color("93dbe6"),.42,1.71)
	cockpit_light.light_specular=.0
	var panel:=_fill(Vector3(1.255,2.56,-1.735),Color("ff9648"),.42,1.57)
	panel.light_specular=.0
	for side:float in [-1.,1.]:
		pilot_lights.append(_fill(Vector3(side*1.587,3.786,-1.819),Color("ff4b26") if side<0 else Color("3dff84"),.71,1.65))
		var lamp:=SpotLight3D.new()
		add_child(lamp)
		lamp.position=Vector3(side*.688,3.94,-2.686)
		lamp.light_color=Color("e2f2ff")
		lamp.spot_angle=16.5
		lamp.spot_attenuation=1.066
		lamp.spot_angle_attenuation=2.27
		lamp.spot_range=106.
		lamp.light_energy=71.7
		lamp.light_size=.136
		lamp.light_volumetric_fog_energy=1.37
		lamp.light_specular=.41
		lamp.shadow_enabled=false
		lamps.append(lamp)

func _overhead() -> void:
	# Recessed ventilation returns and fastened pressure strips on the three
	# anti-glare housings. Use an isolated batch, independent of the shore.
	var batch:=Store.new()
	var lead:=batch.material("fascia",Color("536572"),.445,.49)
	var rubber:=batch.material("bead",Color("0c161c"),.043,.81)
	var seam:=batch.material("fold",Color("293d48"),.26,.61)
	var edge:=batch.material("hem",Color("819297"),.54,.47)
	var bolt:=CylinderMesh.new()
	bolt.top_radius=.0074
	bolt.bottom_radius=.0061
	bolt.height=.0028
	bolt.radial_segments=10
	bolt.rings=0
	bolt.material=batch.material("socket",Color("b6bcc0"),.42,.41)
	for panel:float in [-.828,0.,.828]:
		var local:=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-17.)),Vector3(panel,3.252,-2.514))
		for signum:float in [-1.,1.]:
			var shoulder:=local.translated_local(Vector3(.352*signum,-.113,-.065))
			batch.prism(shoulder,Vector3(.007,.003,.309),rubber,false)
			batch.prism(shoulder.translated_local(Vector3(-.004*signum,-.001,0.)),Vector3(.002,.002,.307),lead,false)
		for z:float in [-.204,.016]:
			var track:=local.translated_local(Vector3(0.,-.113,z))
			batch.prism(track,Vector3(.744,.004,.037),rubber,false)
			batch.prism(track.translated_local(Vector3.DOWN*.0026),Vector3(.734,.004,.028),seam,false)
			batch.prism(track.translated_local(Vector3(0.,-.004,.0117)),Vector3(.73,.0027,.0032),edge,false)
			batch.prism(track.translated_local(Vector3(0.,-.004,-.0127)),Vector3(.73,.002,.002),lead,false)
			for k in range(-2,3):
				var head:=track.translated_local(Vector3(k*.171,-.0057,0.))
				batch.push(bolt,head,false)
				batch.prism(head.translated_local(Vector3.DOWN*.00148).rotated_local(Vector3.UP,.29+.43*k),Vector3(.007,.0005,.0023),rubber,false)
		var recess:=local.translated_local(Vector3(-.111,-.113,-.086))
		batch.prism(recess,Vector3(.302,.002,.079),rubber,false)
		for i in 6:
			batch.prism(recess.translated_local(Vector3(0.,-.0019,.031-.0122*i)).rotated_local(Vector3.RIGHT,.45),Vector3(.291,.003,.008),seam,false)
	batch.flush(self)

func _spray_bank() -> void:
	foam.shader=SPRAY
	foam.set_shader_parameter("foam",sea.frost_detail())
	foam.set_shader_parameter("dusk",.83 if trip.lee else 0.)
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=foam
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=2612
	var rng:=RandomNumberGenerator.new()
	rng.seed=983146
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	mm.custom_aabb=AABB(Vector3(-11.,-2.,-9.),Vector3(22.,7.,37.))
	foam_bank.multimesh=mm
	foam_bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam_bank.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(foam_bank)

func _height(p:Vector3,tm:float) -> float:
	# This longer swell is the component felt under both forward chines.
	var first:=sin((p.x*.314-p.z*.949)*.145+tm*.984)*.207
	var second:=sin((p.x*.944+p.z*.33)*.236+tm*1.391)*.124
	return super._height(p,tm)+(first+second)*sea.weather

func sample_height(p:Vector3,elapsed:float) -> float:
	return _height(p,elapsed+float(sea.seed_value)*.048)

func move_boat(dt:float,alpha:float,clock:float) -> void:
	var h=trip.ship
	var xy:Vector2=h.last_p.lerp(h.p,alpha)
	track_origin=trip.world(xy,0.)
	heading=-lerp_angle(h.last_heading,h.heading,alpha)
	speed=h.surge
	turn_rate=h.turn
	step(dt,clock)
	foam.set_shader_parameter("drive",Vector4(clock,absf(speed),h.brake_heat,turn_rate))
	foam_bank.visible=absf(speed)>1. or h.brake_heat>.04
	foam_bank.multimesh.visible_instance_count=[730,1400,2140,2612][quality]
	sea.swell.set_shader_parameter("throttle",clampf(absf(speed)/14.4+h.brake_heat*.63,0.,1.))
	wheel.transform=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-15.))*Basis(Vector3.BACK,-1.74*h.rudder),BANK)
	levers.transform=Transform3D(Basis(Vector3.RIGHT,-.47*h.lever+.25*h.brake_heat),Vector3(.941,2.101,-1.936))
	var wiper_time:=fposmod(clock,2.04 if trip.lee else 3.26)
	var period:=1.01 if trip.lee else .96
	var arc:=.652*cos(TAU*minf(wiper_time/period,1.))
	if trip.reduced:arc=.652
	var tint:=Basis(Vector3.RIGHT,-WINDSCREEN)
	for i in 2:
		var s:=1. if i>0 else -1.
		var pivot:=Vector3(0.,2.17,-2.692)+tint*Vector3(.507*s,1.122,-.052)
		var lean:=tint*Basis(Vector3.BACK,s*arc)
		arms[i].transform=Transform3D(lean,pivot)
		blades[i].transform=Transform3D(tint,pivot+lean*Vector3(0.,-.562,0.))
	canopy.set_shader_parameter("rain",Vector4(trip.flood,clock,arc,float(trip.external)))
	canopy.set_shader_parameter("speed",speed)
	var beam_on:bool=trip.beam
	for i in lamps.size():
		var lamp:=lamps[i]
		lamp.visible=beam_on
		if beam_on:
			var look_x:=clampf(trip.gaze.x*.47,-.57,.57)
			var sweep:float=look_x+h.rudder*.11
			lamp.basis=Basis(Vector3.UP,-sweep)*Basis.looking_at(Vector3(.113*signf(lamp.position.x),-.132,-.986))
	for lamp in pilot_lights:lamp.visible=trip.external
	cockpit_light.visible=not trip.external
	if not trip.external:
		_raster(clock)
		var engine:=Vector4(clock,speed,h.rpm,fposmod(rad_to_deg(-heading),360.))
		var direction:Vector2=trip.way-xy
		var aim:=atan2(direction.x,direction.y)+heading
		var course:=Vector4(h.rudder,aim,h.strain,.96 if trip.lee else 1.23)
		for mat in screens:
			mat.set_shader_parameter("engine",engine)
			mat.set_shader_parameter("course",course)

func place_eye(camera:Camera3D,dt:float,clock:float) -> void:
	var quiet:bool=trip.reduced
	var options:Dictionary=trip.options
	var shake:float=0. if quiet else clampf(float(options.get("shake",.76)),0.,1.3)
	var bob:=.09 if quiet else clampf(float(options.get("bob",.77)),0.,1.28)
	var fov:=clampf(float(options.get("fov",71.)),52.,94.)
	var bump:float=trip.shake*shake
	var h=trip.ship
	if not trip.external:
		var eye:=HELM+Vector3(-turn_rate*.047,bob*.006*sin(clock*1.9),h.brake_heat*-.037)
		var wobble:=Vector3(sin(clock*55.),cos(clock*37.),sin(clock*21.))*bump*.017
		var look:=Basis(Vector3.UP,-trip.gaze.x)*Basis(Vector3.RIGHT,trip.gaze.y-deg_to_rad(10.5))
		var linear:=Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,trim*(.23+.57*bob))*Basis(Vector3.BACK,heel*(.23+.54*bob))
		camera.transform=Transform3D(linear*look,transform*(eye+wobble))
		camera.fov=fov
		camera.near=.035
		follow=heading
		camera_spring=0.
	else:
		var k:=1.-exp(-dt*6.4) if dt>0. else 1.
		follow=lerp_angle(follow,heading,k)
		var boom:=Basis(Vector3.UP,follow-trip.gaze.x)
		var hauling:=0.
		if trip.lee and trip.salvage_at>=0.:
			hauling=smoothstep(0.,2.61,clock-trip.salvage_at)
			if trip.transfer_at>=0.:hauling*=1.-smoothstep(.42,2.6,clock-trip.transfer_at)
		var dist:=16.71+absf(speed)*.119+hauling*9.47
		var angle:float=.311-trip.gaze.y+.093*hauling
		var pivot:=track_origin+Vector3.UP*(2.13+lift*.34*bob)
		var delta:=boom*Vector3(0.,sin(angle)*dist,cos(angle)*dist)
		var safety:=0.
		for i in range(4,10):
			var phase:=float(i)*.11
			var look:=pivot+delta*phase
			var north:=-look.z
			var s:Vector3=trip.route.section(north)
			if look.x<s.y+.87 or look.x>s.z-.87 or north>trip.route.end+31. or north<-36.:
				safety=maxf(safety,1.-phase)
			for ice in trip.route.buckets.get(floori(north/128.),[]):
				if look.y>ice.height*1.8+2.:continue
				var test:Vector2=Vector2(look.x,north)-ice.at(clock)
				if test.length()<ice.radius+1.2:safety=maxf(safety,1.-phase)
		camera_spring=lerpf(camera_spring,safety,1.-exp(-dt*9.)) if dt>0. else safety
		delta=delta.rotated(boom.x,-camera_spring*1.41)
		camera.position=pivot+delta
		var ahead:=pivot-boom.z*(5.9-hauling*6.13)
		var aim:=Basis.looking_at(ahead-camera.position)
		camera.basis=aim*Basis(Vector3.BACK,heel*.17*bob+sin(clock*52.)*bump*.011)
		camera.fov=clampf(fov*.897+absf(speed)*.19,52.,82.)
		camera.near=.17

func _raster(clock:float) -> void:
	if clock-last_update<.13:return
	last_update=clock
	var p:Vector2=trip.ship.p
	var u:Vector2=trip.ship.forward()
	var r:Vector2=trip.ship.starboard()
	var centre:=Vector2(232,200)
	chart_image.fill(Color("08252e"))
	for i in range(-11,51):
		var n:=p.y+i*4.
		var s:Vector3=trip.route.section(n)
		var track:Vector2=trip.route.lead(n,clock+maxf(.0,i*.32))-p
		var coord:=centre+Vector2(track.dot(r),-track.dot(u))*1.2
		chart_image.fill_rect(Rect2i(Vector2i(coord)-Vector2i(2,2),Vector2i(4,4)),Color("c1e5df"))
		for q in [Vector2(s.y,n),Vector2(s.z,n)]:
			var d:Vector2=q-p
			coord=centre+Vector2(d.dot(r),-d.dot(u))*1.2
			chart_image.fill_rect(Rect2i(Vector2i(coord)-Vector2i(4,3),Vector2i(8,7)),Color("487c89"))
	var dest:Vector2=trip.target-p
	var dot_pos:=centre+Vector2(dest.dot(r),-dest.dot(u))*1.2
	var offset:=Vector2i(dot_pos)-Vector2i(7,7)
	if offset.x>0 and offset.x<448 and offset.y>0 and offset.y<252:
		chart_image.fill_rect(Rect2i(offset,Vector2i(14,14)),Color("ff974a"))
		chart_image.fill_rect(Rect2i(offset+Vector2i(4,4),Vector2i(6,6)),Color("472824"))
	for ice in trip.route.rafts:
		if absf(ice.anchor.y-p.y)>240.:continue
		var d:Vector2=ice.at(clock)-p
		var xy:=centre+Vector2(d.dot(r),-d.dot(u))*1.2
		var radius:=maxi(2,roundi(ice.radius*1.081))
		for y in range(-radius,radius):
			var half:=roundi(sqrt(radius*radius-y*y))
			if half>0:chart_image.fill_rect(Rect2i(int(xy.x)-half,int(xy.y)+y,2*half,1),Color("8ec7cf"))
	plot_texture.update(chart_image)

