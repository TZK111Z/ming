extends Node3D
## F-17 / FOREMAN. This node owns the ceiling, bridge and crusher, in arena metres.
## No clock, physics, target selection or damage model is attached to the machine.
const HULL:=preload("res://assets/machines/foreman.glb")
const SURFACE:=preload("res://assets/machines/foreman.gdshader")
const PAINT:=preload("res://assets/machines/foreman_ids.png")
const SALT:=preload("res://assets/machines/brine.png")
const STOW:=8.4
const SLUMP:=2.02
const LIMIT:=19.
const ENVELOPE:=3.5
const ARENA_BOUNDS:=AABB(Vector3(-25.3205,0.,-25.719),Vector3(50.641,22.6,51.438))
const U:=Vector3.UP
const F:=Vector3.BACK
const X:=Vector3.RIGHT

var _model:Node3D
var _skeleton:Skeleton3D
var _metal:ShaderMaterial
var _pools:Array[Light3D]=[]
var _nodes:={}
var _at:={}
var _rest:={}
var _axis:=Basis.IDENTITY
var _back:=Basis.IDENTITY
var _lamp_scale:=1.
var _wheels:=[]
var _tool:=Transform3D.IDENTITY
var _tips:=PackedVector3Array()
var _curl:=Vector3.ZERO
var _params:={}
var height:=STOW
var strike:=Vector3.ZERO
var travel:=Vector2.ZERO
var warning_ratio:=0.
var power:=1.
var clock:=0.

func setup()->void:
	if is_instance_valid(_model):
		remove_child(_model)
		_model.queue_free()
	_model=HULL.instantiate() as Node3D
	add_child(_model)
	_skeleton=_model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	_nodes.clear()
	_at.clear()
	_rest.clear()
	_wheels.clear()
	_pools.clear()
	_tips.resize(3)
	_metal=ShaderMaterial.new()
	_metal.shader=SURFACE
	_metal.set_shader_parameter("plates",PAINT)
	_metal.set_shader_parameter("brine",SALT)
	for mesh:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=_metal
		mesh.custom_aabb=AABB(Vector3(-25.8,-.025,-25.8),Vector3(51.6,22.7,51.6))
	for i in _skeleton.get_bone_count():
		var key:=_skeleton.get_bone_name(i)
		_nodes[key]=i
		_at[key]=_skeleton.get_bone_global_rest(i).origin
		_rest[key]=_skeleton.get_bone_rest(i).origin
		if key.begins_with("Travel") or key.begins_with("Traverse"):
			_wheels.append([key,key.begins_with("Travel")])
	_axis=_skeleton.get_bone_global_rest(0).basis
	_back=_axis.inverse()
	_illumination()
	pose(.0,Vector2.ZERO,.0,.0,.0,.0)

func _illumination()->void:
	var lamp:=SpotLight3D.new()
	lamp.name="TaskLight"
	lamp.spot_angle=41.
	lamp.spot_angle_attenuation=1.42
	lamp.spot_range=20.
	lamp.spot_attenuation=.583
	lamp.rotation.x=-PI*.5
	lamp.light_specular=.341
	lamp.shadow_enabled=false
	_model.add_child(lamp)
	_pools.append(lamp)
	for k in 2:
		var fill:=OmniLight3D.new()
		fill.name="Locator" if k==0 else "BridgeLight"
		fill.omni_range=5.8 if k==0 else 9.5
		fill.omni_attenuation=1.36
		fill.light_specular=.505
		fill.shadow_enabled=false
		_model.add_child(fill)
		_pools.append(fill)

## Changes real-time illumination only. Zero leaves the emissive lenses intact.
func set_light_scale(value:float)->void:
	_lamp_scale=clampf(value,.0,2.)
	if _pools.size()==3:
		_power_lamps()

func _power_lamps()->void:
	var hazard:=warning_ratio
	var pulse:=.5+.5*sin(9.171*clock-1.19)
	var amount:=_lamp_scale*power
	_metal.set_shader_parameter("drive",Vector4(power,hazard,pulse,1.-height/STOW))
	_pools[0].light_color=Color("c1dff6").lerp(Color("ff481a"),hazard)
	_pools[0].light_energy=(3.74+hazard*(1.83+pulse*2.31))*amount
	_pools[0].position=strike+U*2.584
	_pools[1].light_color=Color("ffab35").lerp(Color("ff3012"),hazard)
	_pools[1].light_energy=(.477+hazard*(2.02+pulse*.771))*amount
	_pools[1].position=strike+U*1.342
	_pools[2].light_color=Color("c6e4fb")
	_pools[2].light_energy=.819*amount
	_pools[2].position=Vector3(travel.x,17.352,travel.y)
	for light in _pools:
		light.visible=amount>.001

func _bone(name0:String,rotation0:Basis,delta:=Vector3.ZERO)->void:
	var i:int=_nodes[name0]
	_skeleton.set_bone_pose_rotation(i,(_back*rotation0*_axis).orthonormalized().get_rotation_quaternion())
	_skeleton.set_bone_pose_position(i,_rest[name0]+_back*delta)

func _aligned(k:String,a:String,b:String,p:Vector3,q:Vector3,alpha:Basis,beta:Basis)->void:
	var n0:Vector3=(_at[b+k]-_at[a+k]).normalized()
	var arm:=Basis(Quaternion(n0,(q-p).normalized()))
	_bone(a+k,alpha.transposed()*arm)
	_bone(b+k,beta.transposed()*arm)

func _finger(i:int,spread:float)->void:
	var k:=str(i)
	var a:Vector3=_at["Arm"+k]
	var b:Vector3=_at["Talon"+k]
	var c:Vector3=_at["Liner"+k]
	var d:Vector3=_at["Bender"+k]
	var e:Vector3=_at["Pin"+k]
	var g:Vector3=_at["Stem"+k]
	var ray:=Vector3(a.x,0.,a.z).normalized()
	var hinge:=ray.cross(U)
	var primary:=Basis(hinge,.610*spread)
	var secondary:=Basis(hinge,.947*spread)
	var knee:=a+primary*(b-a)
	var p:=a+primary*(d-a)
	var q:=knee+secondary*(e-b)
	var z:=a+primary*(g-a)
	_bone("Arm"+k,primary)
	_bone("Talon"+k,primary.transposed()*secondary)
	_aligned(k,"Liner","Stem",c,z,Basis.IDENTITY,primary)
	_aligned(k,"Bender","Pin",p,q,primary,secondary)
	var toe:=U*(STOW+.172)+ray*.718
	_tips[i]=_tool*(knee+secondary*(toe-b)-U*STOW)

func _drives(reach:float)->void:
	_bone("Bridge",Basis.IDENTITY,F*travel.y)
	_bone("Cross",Basis.IDENTITY,X*travel.x)
	_bone("Slide",Basis.IDENTITY,-U*(reach*.5))
	_bone("Inner",Basis.IDENTITY,-U*(reach*.5))
	var rolling:=Basis(X,travel.y/.243)
	var crossing:=Basis(F,-travel.x/.191)
	for item in _wheels:
		_bone(item[0],rolling if item[1] else crossing)
	for i in 4:
		var radial:=F.rotated(U,PI*.25+i*PI*.5)
		_bone("Winder"+str(i),Basis(U.cross(radial),-reach/.303))
	_bone("Collector",Basis(F,reach/.369))
	# The helical cable tightens without stretching its neutral axis.
	var axial:=4.001+reach
	var ratio:=sqrt(1.-(axial*axial-4.001*4.001)/pow(.212*15.5*TAU,2.))
	var radial_scale:=(_back*Basis.from_scale(Vector3(ratio,1.,ratio))*_axis).get_scale()
	for key in ["FeedBase","FeedTop"]:
		_skeleton.set_bone_pose_scale(_nodes[key],radial_scale)
	for i in 3:
		var ratio0:=(i+1)*.25
		var bow:=sin(PI*ratio0)
		var tail:=sin(1.937*clock+1.67*ratio0)
		var sag:=.174-.012*reach+.046*power*tail
		_bone("Flex"+str(i),Basis.IDENTITY,U*(reach*ratio0)+X*sag*bow+F*.046*power*tail*bow)

## Absolute input. Fully extended always means the lowest breaker tooth contacts
## the floor, even during shutdown. Retract drop when disarming the machine.
func pose(seconds:float,center:Vector2,drop:float,grip:float,warning:float,disabled:float)->void:
	if not is_instance_valid(_skeleton):return
	clock=seconds
	travel=center.clamp(Vector2(-LIMIT,-LIMIT),Vector2(LIMIT,LIMIT))
	var descent:=clampf(drop,.0,1.)
	var dead:=clampf(disabled,.0,1.)
	var closure:=clampf(grip,.0,1.)
	power=1.-smoothstep(.039,.841,dead)
	height=(STOW-SLUMP*dead)*(1.-descent)
	warning_ratio=clampf(warning,.0,1.)
	strike=Vector3(travel.x,height,travel.y)
	_drives(STOW-height)
	var yaw:=.287*dead+(.129*sin(seconds*.552)+.038*sin(seconds*.887))*(1.-warning_ratio)*power
	var spin:=Basis(U,yaw)
	_tool=Transform3D(spin,strike)
	_bone("Crown",spin)
	_bone("Driver",Basis(U,power*(.272*sin(seconds*.869)-warning_ratio*.853+closure*1.164-descent*.608)+dead*.14))
	for i in 3:
		var hanging:=.416+.196*sin(1.639+2.094395*i)
		_curl[i]=lerpf(1.-closure,hanging,dead)
		_finger(i,_curl[i])
	_power_lamps()
	_params={"seconds":seconds,"x":travel.x,"z":travel.y,"drop":descent,"grip":closure,"warning":warning_ratio,"disabled":dead}

func snapshot()->Dictionary:
	return _params.duplicate()

func restore(s:Dictionary)->void:
	if not is_instance_valid(_skeleton):setup()
	pose(s.get("seconds",.0),Vector2(s.get("x",.0),s.get("z",.0)),s.get("drop",.0),s.get("grip",.0),s.get("warning",.0),s.get("disabled",.0))

func tip(index:int)->Vector3:
	return _tips[posmod(index,3)] if _tips.size()==3 else Vector3.ZERO

func tool_frame()->Transform3D:
	return _tool

const CAMERAS:={
	"arena":[Vector3(19.663,2.155,23.186),Vector3(0,12.941,0),45,0],
	"runway":[Vector3(-11.6,3.88,22.24),Vector3(0,11.685,0),52,0],
	"approach":[Vector3(6.368,1.56,8.476),Vector3(0,11.583,0),49,0],
	"danger":[Vector3(0.57,1.596,5.974),Vector3(0,8.247,0),53,0],
	"overhead":[Vector3(0.017,1.583,0.811),Vector3(0,8.422,0),54,0],
	"halt":[Vector3(0.331,1.6,8.791),Vector3(0,2.916,0),48,1],
	"plunge":[Vector3(5.326,1.644,8.153),Vector3(0,3.503,0),48,1],
	"breakout":[Vector3(5.393,1.44,6.071),Vector3(0,2.548,0),44,1],
	"front":[Vector3(0,1.629,7.62),Vector3(0,2.633,0),46,2],
	"crush":[Vector3(-3.7,0.645,4.93),Vector3(0,1.863,0),48,2],
	"body":[Vector3(1.19,3.1,4.756),Vector3(0,3.69,0.937),39,2],
	"face":[Vector3(0.394,3.984,3.107),Vector3(0,3.86,1.192),40,2],
	"teeth":[Vector3(0.731,0.331,3.421),Vector3(0,0.942,0),41,2],
	"hydraulic":[Vector3(4.831,3.396,2.077),Vector3(1.45,3.161,0.598),61,2],
	"tines":[Vector3(2.631,0.351,3.421),Vector3(1.014,1.053,0.51),44,2],
	"rear":[Vector3(-4.94,4.378,-6.159),Vector3(0,2.528,0),49,2],
	"axis":[Vector3(4.321,9.211,6.633),Vector3(0,11.172,0),63,1],
	"roof":[Vector3(-6.377,12.253,7.193),Vector3(0,17.772,0),45,1],
	"cables":[Vector3(2.838,13.784,2.462),Vector3(0,14.777,0),61,1],
	"bogie":[Vector3(21.33,18.722,6.039),Vector3(23.96,20.597,0),42,0],
	"track":[Vector3(3.114,14.303,13.979),Vector3(0,18.927,0),37,0],
	"skew":[Vector3(4.262,2.67,-7.1),Vector3(0,4.637,0),45,1],
	"wide":[Vector3(0.518,2.788,23.158),Vector3(0,10.371,0),46,0],
	"cuff":[Vector3(-2.171,5.114,3.119),Vector3(0,4.928,0.058),40,2],
	"strike":[Vector3(0.363,0.143,1.581),Vector3(0,0.346,0.091),45,2],
	"spool":[Vector3(-3.615,15.459,1.61),Vector3(-1.4,16.207,0),60,1],
	"flyby":[Vector3(0.896,18.873,-8.427),Vector3(0,18.6,0),48,1],
	"lower":[Vector3(0,0.16,1.316),Vector3(0,0.1,0),51,2],
	"last":[Vector3(1.626,1.612,5.177),Vector3(0,8.739,0),58,1],
	"cradle":[Vector3(4.581,8.938,16.5),Vector3(0,9.684,0),74,1],
	"pursuit":[Vector3(19.761,1.53,18.79),Vector3(13,10.896,9),49,0],
	"battery":[Vector3(2.56,1.599,11.147),Vector3(-1.178,2.583,-1.167),43,0],
	"charge":[Vector3(2.154,1.591,15.854),Vector3(-1.72,6.073,-0.128),52,0],
}
func camera_transform(shot:String="front")->Transform3D:
	var values:Array=CAMERAS.get(shot,CAMERAS.front)
	var origin:Vector3=values[0]
	var focus:Vector3=values[1]
	var frame:=Transform3D.IDENTITY
	if values[3]==2:frame=_tool
	elif values[3]==1:frame.origin=Vector3(travel.x,.0,travel.y)
	return frame*Transform3D(Basis.IDENTITY,origin).looking_at(focus,U)

func camera_fov(shot:String="front")->float:
	return float(CAMERAS.get(shot,CAMERAS.front)[2])
