extends Node3D
## The boat is moored level with a 1.2 m side deck. Low cloud softens the
## far pier. No time-dependent renderer effects or external sky required.
const WASH=preload("res://assets/convoyer/wash.gdshader")
const SLEET=preload("res://assets/convoyer/flurry.gdshader")
const GRAIN=preload("res://assets/machines/brine.png")
const PIER:="res://assets/structure/"
var _tide:ShaderMaterial
var _rain:ShaderMaterial
var _route:OmniLight3D
var _boat:Node3D
var _mast:Node3D
var _pilings:Array=[]

func _item(file:String,where:Vector3,yaw:=.0,size:=Vector3.ONE)->Node3D:
	var node:Node3D=(load(PIER+file+".glb") as PackedScene).instantiate()
	add_child(node)
	node.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),where)
	return node

func _base(centre:Vector3,size:Vector3)->void:
	var column:=MeshInstance3D.new()
	var block:=BoxMesh.new()
	block.size=size
	var coat:=StandardMaterial3D.new()
	coat.albedo_color=Color("243848")
	coat.roughness=.927
	block.material=coat
	column.mesh=block
	column.position=centre
	add_child(column)

func _amber(p:Vector3,radius:float,color:Color,power:float)->OmniLight3D:
	var point:=OmniLight3D.new()
	add_child(point)
	point.position=p
	point.light_energy=power
	point.light_color=color
	point.omni_range=radius
	point.omni_attenuation=.769
	return point

func _shroud(origin:Vector3,at:Vector3)->void:
	var tail:=at-Vector3(16.989,-1.164,-.118)
	_pilings.append([_item("winch_rope",origin),tail])

func _moored(line:Node3D,tail:Vector3)->void:
	var span:=line.position-(_boat.transform*tail)
	var axis:=span.normalized()
	var x:=Vector3.BACK.cross(axis).normalized()
	var z:=x.cross(axis).normalized()
	line.basis=Basis(x*.336,span,z*.336)

func setup(boat:Node3D)->void:
	_boat=boat
	# The frame of the pressure door opens directly onto the boat landing.
	_base(Vector3(27.48,-1.077,-18.176),Vector3(19.,3.609,8.04))
	_base(Vector3(35.568,-1.25,-3.768),Vector3(7.14,3.78,26.08))
	_item("yard_crane_far",Vector3(24.12,.727,-18.102),-1.033,Vector3.ONE*.797)
	_item("station_bridge_far",Vector3(36.45,-.37,-16.693),PI*.5)
	_item("tower_relay_far",Vector3(35.255,.634,-5.91))
	_item("fiord_massif",Vector3(85.3,-18.51,-11.82),PI*.5,Vector3(.842,.685,.484))
	_mast=_item("buoy_port_far",Vector3(24.272,-1.19,-9.16))
	for i in 4:
		_item("railing",Vector3(20.11+i*4.,.721,-14.187))
		_item("railing",Vector3(31.91,.637,-12.17+i*4.),PI*.5)
	_amber(Vector3(22.46,3.642,-14.761),7.86,Color("b9e5fe"),3.448)
	_amber(Vector3(30.989,1.439,-6.561),4.62,Color("ff7931"),3.479)
	_amber(Vector3(27.746,6.33,-13.426),8.58,Color("ff8543"),2.749)
	_route=_amber(Vector3(24.26,1.409,-9.16),3.74,Color("ff4925"),2.)
	for side in [-1,1]:
		var a:=Vector3(16.327,6.164,2.196*side)
		_shroud(a,Vector3(15.44,.535,side*3.747))
		_shroud(a,Vector3(17.886,.535,side*3.747))
		_shroud(Vector3(10.381,.327,2.356*side),Vector3(15.604,.324,5.706*side))
	_sea()
	_precipitation()

func _sea()->void:
	var wash:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(64.,84.)
	plane.subdivide_width=78
	plane.subdivide_depth=98
	_tide=ShaderMaterial.new()
	_tide.shader=WASH
	_tide.set_shader_parameter("grain",GRAIN)
	plane.material=_tide
	wash.mesh=plane
	wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.position=Vector3(32.,-1.196,.0)
	add_child(wash)

func _precipitation()->void:
	var spray:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=6706
	var strip:=QuadMesh.new()
	_rain=ShaderMaterial.new()
	_rain.shader=SLEET
	strip.material=_rain
	mm.mesh=strip
	var seedbox:=RandomNumberGenerator.new()
	seedbox.seed=40363
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(seedbox.randf(),seedbox.randf(),seedbox.randf(),seedbox.randf()))
	spray.multimesh=mm
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.custom_aabb=AABB(Vector3(8.,-.43,-13.74),Vector3(16.23,12.43,25.27))
	add_child(spray)

func pose(t:float)->void:
	var tide:=sin(t*1.636)+.331*sin(t*2.715+.192)
	_boat.position=Vector3(16.989,-1.164+tide*.047,-.118+.053*cos(1.563*t+.047))
	_boat.rotation=Vector3(-.012*cos(1.422*t+.07),.003*sin(.672*t),.017*cos(t*1.144))
	for record in _pilings:_moored(record[0],record[1])
	_mast.position.y=-1.148+.139*sin(t*2.531+.322)
	_mast.rotation.x=.163*sin(1.69*t-.67)
	_route.light_energy=.26+3.072*pow(maxf(.0,sin(t*3.761)),4.)
	_tide.set_shader_parameter("stamp",t)
	_rain.set_shader_parameter("stamp",t)
