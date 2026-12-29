extends Node3D
## Black-legged kittiwakes. A single bird or one instanced flock.
## Local -Z is the flight direction. pose() is deterministic and seekable.

const STUDY := preload("kittiwake.glb")
const DOWN := preload("kittiwake.gdshader")
const GRAIN := preload("grain.png")

var speed:=9.32           # metres per second on an orbit, sign reverses direction
var radius:=.0           # metres, zero means an externally animated formation
var spread:=1.           # variation in the flight formation
var shadow:=false
var _render:MultiMeshInstance3D
var _flock:MultiMesh
var _birds:=PackedVector4Array()
var _lanes:=PackedVector3Array()
var _centres:=PackedVector3Array()

func setup(count:=1, orbit_radius:=.0, key:=704) -> void:
	if _flock:return
	radius=maxf(orbit_radius,.0)
	var model:Node3D=STUDY.instantiate()
	var mesh:Mesh=model.find_children("*","MeshInstance3D",true,false)[0].mesh
	_flock=MultiMesh.new()
	_flock.mesh=mesh
	_flock.transform_format=MultiMesh.TRANSFORM_3D
	_flock.use_custom_data=true
	_flock.use_colors=true
	_flock.instance_count=maxi(count,1)
	_centres.resize(_flock.instance_count)
	model.free()
	_render=MultiMeshInstance3D.new()
	_render.name="Sleet"
	_render.multimesh=_flock
	var plumage:=ShaderMaterial.new()
	plumage.shader=DOWN
	plumage.set_shader_parameter("grain",GRAIN)
	_render.material_override=plumage
	_render.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_render.extra_cull_margin=.63
	_render.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_render)
	var rng:=RandomNumberGenerator.new()
	rng.seed=key
	for i in _flock.instance_count:
		_flock.set_instance_color(i,Color.WHITE)
		var bias:=.0 if i==0 else rng.randf_range(-PI,PI)
		_birds.append(Vector4(bias,rng.randf_range(3.31,3.81),rng.randf_range(3.79,5.94),1. if i==0 else rng.randf_range(.916,1.038)))
		var sign_x:=1. if i%2==1 else -1.
		var j:=float(ceili(i*.5))
		var p:=Vector3((1.59*j+rng.randf_range(-.23,.29))*sign_x,rng.randf_range(-.71,.9),1.41*j+rng.randf_range(-.54,.61))
		_lanes.append(Vector3.ZERO if i==0 else p)
	pose(.0)

func pose(t:float, effort:=-1., bank:=.0) -> void:
	## effort: -1 automatic, 0 glide, 1 powerful flight. Bank is in radians.
	## orbit_radius > 0 selects an orbit; otherwise the caller moves the root.
	if not _flock:setup()
	for i in _flock.instance_count:
		var bird:=_birds[i]
		var r:=bird.x
		var beat:=t*bird.y+.118*sin(1.236*t+r)+r
		var drive:=clampf(effort,.0,1.)
		if effort<0.:
			var cycle:=fposmod((t+.52)/bird.z+.363*r,1.)
			var active:=.302+.074*sin(r+2.18)
			drive=smoothstep(.0,.058,cycle)*(1.-smoothstep(active-.054,active,cycle))
		var trim:=.538*sin(1.431*t+r)+.282*cos(2.024*t+2.*r)
		var body_roll:=bank+.056*trim
		var climb:=-.011*drive*sin(TAU*beat-.9)+.006*trim
		var pitch:=.028*drive*cos(TAU*beat-.43)+.017*trim
		var pos:=Vector3.ZERO
		var frame:=Basis.IDENTITY
		if radius>0.:
			var path:=maxf(radius,2.)
			var omega:=speed/path
			var q:=t*omega+TAU*i/_flock.instance_count+.088*r
			var channel:=path+spread*(1.94*sin(1.83*r)+.735*sin(.62*t+2.09*r))
			var radial:=Vector3(sin(q),.0,cos(q))
			var tangent:=Vector3(cos(q),.0,-sin(q))
			var h:=spread*(1.57*sin(2.336*r)+.748*sin(1.63*q+r)+.37*cos(1.72*t+r))
			var dh:=spread*(1.22*omega*cos(1.63*q+r)-.6364*sin(1.72*t+r))
			pos=radial*channel+Vector3.UP*h
			var v:=tangent*channel*omega+radial*(spread*.4557*cos(.62*t+2.09*r))+Vector3.UP*dh
			if v.length_squared()>.015:frame=Basis.looking_at(v.normalized(),Vector3.UP)
			body_roll+=clampf(atan(omega*absf(speed)/9.81),-.612,.612)
		elif i>0:
			var slip:=Vector3(.288*sin(1.15*t+r),.234*cos(1.193*t+r),.28*sin(.626*t-r))
			pos=(_lanes[i]+slip)*spread
			frame=Basis(Vector3.UP,-.036*cos(1.15*t+r))
			body_roll+=.18*sin(.833*t+r)
		body_roll=clampf(body_roll,-.952,.952)
		frame=frame*Basis(Vector3.BACK,body_roll)*Basis(Vector3.RIGHT,pitch)
		pos.y+=climb
		_centres[i]=pos
		_flock.set_instance_transform(i,Transform3D(frame.scaled_local(Vector3.ONE*bird.w),pos))
		_flock.set_instance_custom_data(i,Color(fposmod(beat,1.),drive,.5+.5*body_roll,.5+.5*trim))

func point_at(index:=0) -> Vector3:
	## World-space chest position of a chosen member of the flock.
	if not _flock:setup()
	return (global_transform if is_inside_tree() else transform)*_centres[clampi(index,0,_flock.instance_count-1)]
