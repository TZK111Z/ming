extends Node3D
## Mooring at the west apron. The second lead bends to starboard.
const ICE=preload("res://assets/wheelhouse/shelf.gdshader")
const SURFACE=preload("res://assets/wheelhouse/waterline.gdshader")
const QUAY=preload("res://assets/wheelhouse/quay.gdshader")
const OPTIC=preload("res://assets/wheelhouse/optic.gdshader")
const FLAKES=preload("res://assets/wheelhouse/flakes.gdshader")
const GRAIN=preload("res://assets/wheelhouse/metal.png")
const SOUND=preload("res://assets/wheelhouse/sound.res")
const BUOY=preload("res://assets/structure/buoy_port.glb")
const CONE=preload("res://assets/structure/buoy_starboard.glb")
const HOUSE=preload("res://assets/structure/station_bridge_far.glb")
const TOWER=preload("res://assets/structure/tower_relay_far.glb")
const CRANE=preload("res://assets/structure/yard_crane_far.glb")
const TENDER=preload("res://assets/structure/work_rib.glb")
const SIGNALS:=[
	Vector3(0.,2.646,0.),Vector3(0.,2.646,0.),
	Vector3(0.,2.646,0.),Vector3(0.,2.646,0.)]
const LIGHTS:=[
	[Vector3(-6.96,2.227,-21.89),"fbbc72",1.018],
	[Vector3(-7.34,2.227,-12.43),"ffd290",.739],
	[Vector3(-8.47,22.417,-14.62),"ff5344",1.24],
	[Vector3(-30.,37.74,-37.),"ff4437",1.21],
	[Vector3(-6.439,12.43,-29.713),"ffaf62",2.116],
	[Vector3(-6.432,12.43,-43.392),"ffc47e",1.475],
	[Vector3(91.,40.92,-127.),"fa3025",1.674],
	[Vector3(85.,15.897,-127.),"f9b364",1.643],
	[Vector3(100.56,17.1,-119.31),"ffc673",1.227],
	[Vector3(87.81,27.981,-142.72),"ff5143",1.453]]
const LAMPS:=[
	Vector3(-14.39,0.,-107.),Vector3(17.61,0.,-107.),
	Vector3(28.46,0.,-225.),Vector3(60.46,0.,-225.)]
const YARDS:=[
	[TOWER,Vector3(-30.,12.,-37.),.0],
	[HOUSE,Vector3(-13.,12.,-37.),PI*.5],
	[CRANE,Vector3(-25.4,9.38,-16.),-.081],
	[HOUSE,Vector3(-31.,9.38,.0),PI*.5],
	[TOWER,Vector3(91.,15.21,-127.),-PI*.5],
	[HOUSE,Vector3(107.,15.21,-127.),-PI*.5],
	[CRANE,Vector3(91.,15.21,-143.),PI+.23],
	[HOUSE,Vector3(107.,15.21,-143.),.0]]
var sea:=ShaderMaterial.new()
var ice:=ShaderMaterial.new()
var snow:=ShaderMaterial.new()
var glints:Array[ShaderMaterial]=[]
var gates:Array[Node3D]=[]
var skiff:Node3D
var flurry:MultiMeshInstance3D
var coats:Dictionary={}

func _coat(id:int)->ShaderMaterial:
	if coats.has(id):return coats[id]
	var m:=ShaderMaterial.new()
	m.shader=QUAY
	m.set_shader_parameter("frost",GRAIN)
	m.set_shader_parameter("kind",id)
	coats[id]=m
	return m

func _stock(source:PackedScene,at:=Vector3.ZERO,angle:=.0)->Node3D:
	var item:=source.instantiate() as Node3D
	add_child(item)
	item.transform=Transform3D(Basis(Vector3.UP,angle),at)
	for shape:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
		shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in shape.mesh.get_surface_count():
			var ref:=shape.mesh.surface_get_material(s)
			var kind:=["SK_Epoxy","SK_Inox","SK_Visor","SK_Aviation","SK_Port","SK_Starboard"].find(ref.resource_name)
			shape.set_surface_override_material(s,_coat(maxi(0,kind)))
	return item

func setup()->void:
	sea.shader=SURFACE
	sea.set_shader_parameter("chop",GRAIN)
	ice.shader=ICE
	ice.set_shader_parameter("grain",GRAIN)
	var terrain:=MeshInstance3D.new()
	terrain.name="ShelteredWater"
	terrain.mesh=SOUND
	terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
	var m:={"Enamel":_coat(-1),"Wave":sea,"Shelf":ice}
	for s in SOUND.get_surface_count():
		terrain.set_surface_override_material(s,m[SOUND.surface_get_name(s)])
	for spec in YARDS:_stock(spec[0],spec[1],spec[2])
	skiff=_stock(TENDER)
	for i in 4:
		var buoy:=_stock(BUOY if i%2==0 else CONE)
		gates.append(buoy)
		_signal(buoy,SIGNALS[i],Color("ff3925") if i%2==0 else Color("20ff9c"),1.629)
	for spec in LIGHTS:_signal(self,spec[0],Color(spec[1]),spec[2])
	_weather()

func _signal(target:Node3D,p:Vector3,hue:Color,r:float)->void:
	var lens:=ShaderMaterial.new()
	lens.shader=OPTIC
	lens.set_shader_parameter("tint",hue)
	lens.set_shader_parameter("scale",r)
	var quad:=QuadMesh.new()
	quad.material=lens
	quad.size=Vector2.ONE
	var flare:=MeshInstance3D.new()
	flare.name="Beacon"
	flare.mesh=quad
	flare.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.position=p
	flare.extra_cull_margin=6.4
	target.add_child(flare)
	glints.append(lens)

func _weather()->void:
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	snow.shader=FLAKES
	mesh.material=snow
	var points:=MultiMesh.new()
	points.transform_format=MultiMesh.TRANSFORM_3D
	points.use_custom_data=true
	points.mesh=mesh
	points.instance_count=7923
	var rnd:=RandomNumberGenerator.new()
	rnd.seed=913647
	for j in points.instance_count:
		var p:=Vector3(rnd.randf_range(-24.,24.),rnd.randf_range(-.4,15.6),rnd.randf_range(-46.,12.))
		points.set_instance_transform(j,Transform3D(Basis.IDENTITY,p))
		points.set_instance_custom_data(j,Color(rnd.randf(),rnd.randf(),rnd.randf(),rnd.randf()))
	flurry=MultiMeshInstance3D.new()
	flurry.name="BlownSnow"
	add_child(flurry)
	flurry.multimesh=points
	flurry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flurry.extra_cull_margin=7.7

func _float_at(p:Vector3,t:float,k:float)->Transform3D:
	var a:=p.x*.33+p.z*.493+t*1.486
	var b:=-p.x*.818+p.z*.41-t*1.631
	var c:=p.x*.646+p.z*.787+t*2.514
	var h:=.201*sin(a)+.083*cos(b)+.059*sin(c)
	p.x+=.164*cos(t*.538+k)
	p.z+=.146*sin(t*.76+k)
	p.y+=h
	return Transform3D(Basis.from_euler(Vector3(.141*cos(a),.142*sin(t*.391+k),.124*sin(b))),p)

func pose(t:float,position_at_sea:Vector3)->void:
	sea.set_shader_parameter("seconds",t)
	ice.set_shader_parameter("seconds",t)
	snow.set_shader_parameter("seconds",t)
	sea.set_shader_parameter("vessel",position_at_sea)
	snow.set_shader_parameter("vessel",position_at_sea)
	for i in 4:gates[i].transform=_float_at(LAMPS[i],t,float(i))
	sea.set_shader_parameter("west",gates[0].position)
	sea.set_shader_parameter("east",gates[1].position)
	skiff.transform=_float_at(Vector3(-4.87,.01,-16.),t,.933)
	for i in glints.size():
		var lit:=1.
		if i<4:
			var s:=sin(PI*.872*t-.6*(i%2)+1.837)
			lit=.411+.91*smoothstep(-.49,.497,s)
		elif i in [6,7,10,13]:
			lit=.194+.877*smoothstep(.227,.792,sin(t*3.41+.137*i))
		glints[i].set_shader_parameter("pulse",lit)
