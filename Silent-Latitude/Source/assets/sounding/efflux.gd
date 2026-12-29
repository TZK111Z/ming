extends MultiMeshInstance3D
## Trapped air, waterline re-entrainment and the short surge of gas through the
## initially flooded ducts. A tethered electric ROV has no continuous gas exhaust.
const Drive=preload("servo.gd")
const Film=preload("aeration.gdshader")
const U=Vector3.UP
const F=Vector3.BACK
const R=Vector3.RIGHT
var rng:=RandomNumberGenerator.new()
var paint:=ShaderMaterial.new()
var actor:Drive
var wash:Array[Transform3D]=[]
var pins:=PackedVector3Array()
var spray:Array=[]
var count:=0
const HZ=14.

func build(rig:Drive)->void:
	actor=rig
	rng.seed=1517
	# Resolve the original winch movement at the emitter, not at the viewer.
	for idx in ceili(Drive.FLY*HZ)+2:
		var t:=clampf(idx/HZ,.0,Drive.FLY)
		# The two ropes are not needed while sampling the trapped-air sources.
		# Solve the native mechanism and vehicle, without submitting 250
		# intermediate tube meshes to the renderer on startup.
		rig.crane.clock=Drive.crane_at(t)
		rig.crane._transport()
		rig.crane._launch_vehicle(rig.crane.clock,true)
		wash.append(rig.head.transform)
		pins.append(rig.crane.hook_frame.origin+rig.crane.position)
	rig.crane._last_clock=-1.
	_append_sheath()
	_disengage()
	_flush_ducts()
	# Prefix subsets on reduced quality still cover the entire action.
	for i in range(spray.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var hold=spray[j]
		spray[j]=spray[i]
		spray[i]=hold
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.use_colors=true
	mesh.mesh=QuadMesh.new()
	count=spray.size()
	mesh.instance_count=count
	for j in count:
		var d:Array=spray[j]
		mesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,d[0]))
		mesh.set_instance_custom_data(j,d[1])
		mesh.set_instance_color(j,d[2])
	mesh.custom_aabb=AABB(Vector3(-6.,.0,-33.),Vector3(12.,9.,30.))
	multimesh=mesh
	paint.shader=Film
	paint.render_priority=2
	material_override=paint
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.clear()
	wash.clear()
	pins.clear()

func _head(t:float)->Transform3D:
	if t>Drive.FLY:return actor.frame(t)
	var k:=maxf(.0,t*HZ)
	var j:=floori(k)
	return wash[j].interpolate_with(wash[j+1],k-j)

func _pin(t:float)->Vector3:
	var k:=clampf(t*HZ,.0,(Drive.FLY-.01)*HZ)
	var j:=floori(k)
	return pins[j].lerp(pins[j+1],k-j)

func _bubble(p:Vector3,v:Vector3,t:float,diameter:float,span:float,type:float)->void:
	spray.append([p,Color(v.x,v.y,v.z,t),Color(diameter/.052,rng.randf(),span/6.,type)])

func _rand(low:float,high:float)->float:
	return rng.randf_range(low,high)

func _turbulence(sigma:float)->Vector3:
	return Vector3(rng.randfn(),rng.randfn(),rng.randfn())*sigma

func _append_sheath()->void:
	for i in 1163:
		var a:=_rand(.0,TAU)
		var n:=Vector3(cos(a),.0,sin(a))
		var u:=pow(rng.randf(),2.54)
		var t:=-1.832+4.81*u
		var radius:=Vector3(.581,.0,.892)+Vector3.ONE*_rand(.038,.32)
		var base:=n*radius+Vector3(.0,_rand(-.147,.388),.143)
		var source:=_head(t)*base
		source.y+=.37*maxf(.0,-t)
		var velocity:=n*_rand(.193,1.027)+_turbulence(.23)
		var size:=.00729+.0411*pow(rng.randf(),2.611)
		_bubble(source,velocity,t,size,_rand(1.467,4.238),.11)
	for i in 284:
		var t:=_rand(.0,3.947)
		var side:=1. if i%2 else -1.
		var p:=Vector3(side*_rand(.068,.498),.761,_rand(-.551,.612))
		_bubble(_head(t)*p,_turbulence(.138)+U*.317,t,.00361+pow(rng.randf(),3.151)*.0181,_rand(1.39,3.482),.38)

func _disengage()->void:
	for i in 97:
		var t:=3.741+.749*rng.randf()
		var side:=1. if i%2 else -1.
		var pos:=_pin(t)+Vector3(_rand(-.036,-.012),_rand(-.008,.034),.056*side+.057*smoothstep(3.72,4.28,t))
		_bubble(pos,_turbulence(.104)+U*.128-R*.117,t,.00174+.00631*pow(rng.randf(),2.291),_rand(.714,2.015),.38)
	for i in 346:
		var t:=4.663+1.18*pow(rng.randf(),.681)
		var p:=_pin(t)+Vector3(_rand(-.114,.102),-.114,_rand(-.072,.116))
		_bubble(p,_turbulence(.168)+U*(t-4.7)*.611,t,.00223+.019*pow(rng.randf(),2.741),_rand(.69,1.274),.33)
	for i in 692:
		var a:=_rand(-PI,PI)
		var n:=Vector3(sin(a),.0,cos(a))
		var t:=5.647+_rand(.0,.517)
		var p:=Vector3(.0,_rand(7.83,7.979),-23.619)+n*_rand(.076,.194)
		var v:=n*_rand(.68,2.462)-U*_rand(.063,1.426)
		_bubble(p,v,t,.0029+.024*pow(rng.randf(),2.66),_rand(.614,1.559),.07)

func _flush_ducts()->void:
	for i in 1823:
		var t:=5.971+6.528*pow(rng.randf(),.686)
		var index:=i%2
		var p:Vector3=actor.head._at["Thruster"+str(index)]
		var f:=smoothstep(6.5,10.936,t)
		var a:=_rand(.0,TAU)
		var ray:=R*cos(a)+U*sin(a)
		var tang:=R*sin(a)-U*cos(a)
		var start:=p-F*.179+ray*_rand(.031,.109)
		var spin:=-1. if index else 1.
		var v:Vector3=-F*(.513+f*2.678)+spin*tang*_rand(.121,.317)+ray*_rand(.019,.377)
		var d:=.00226+pow(rng.randf(),2.683)*lerpf(.0157,.0089,f)
		var tf:=_head(t)
		_bubble(tf*start,tf.basis*v,t,d,_rand(.819,2.186),.97)
	for i in 318:
		var t:=_rand(7.616,10.334)
		var p:Vector3=actor.head._at["Thruster"+str(2+i%2)]
		var v:=U*_rand(.674,2.477)+_turbulence(.138)
		_bubble(_head(t)*(p+U*.167+_turbulence(.051)),v,t,_rand(.0021,.0063),_rand(1.072,3.078),.73)

func level(q:int)->void:
	multimesh.visible_instance_count=roundi(count*[.272,.518,.825,1.][q])

func sample(t:float,space:Transform3D)->void:
	visible=t<14.88
	if not visible:return
	paint.set_shader_parameter("basin",space.affine_inverse())
	paint.set_shader_parameter("age",t)
	paint.set_shader_parameter("beacon",actor.crane.position+actor.crane.hook_frame.origin)
