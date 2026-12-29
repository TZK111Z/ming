extends Node3D
## Absolute-time minke. Put this root at the point in the mean water plane
## where the whale should blow. In its local frame, heading is -Z, up is +Y.
## setup() once. pose(t) drives a surfacing, swim(t) drives a stationary pass.

const STUDY := preload("minke.glb")
const SKIN := preload("minke.gdshader")
const BREATH := preload("breath.gdshader")
const WASH := preload("wake.gdshader")
const GRAIN := preload("grain.png")
const SPEED := 2.68
const LENGTH := 8.257
const NOSE := 3.4
const ANCHOR := 7
const DORSUM := [.059,.186,.226,.271,.315,.373,.446,.528,.564,.612,.663,.691,.709,.719,.718,.7,.683,.662,.632,.595,.559,.522,.474,.435,.387,.341,.299,.258,.221,.176,.112,.047,.021]
const BREADTH := [.01,.186,.263,.329,.387,.429,.474,.512,.550,.594,.628,.653,.668,.673,.666,.651,.623,.591,.552,.501,.448,.399,.355,.309,.268,.229,.19,.152,.121,.104,.111,.102,.01]

var wind := Vector3(2.73,0.,-.34) # world metres per second
var _body:Node3D
var _coat:ShaderMaterial
var _fog:MultiMeshInstance3D
var _spray:ShaderMaterial
var _wash:MeshInstance3D
var _froth:ShaderMaterial
var _sea:ShaderMaterial
var _surface_mesh:MeshInstance3D
var _stations:=PackedVector4Array()
var _waterline:=PackedVector4Array()
var _swell:=Vector2.ZERO
var _wave_speed:=1.
var _t:=0.
var _cruise:=false
var _stroke:=1.

func setup(breath:=true, wake:=true) -> void:
	if _body:return
	_stations.resize(35)
	_waterline.resize(17)
	_body=STUDY.instantiate()
	_body.name="Drift"
	add_child(_body)
	_coat=_surface(SKIN)
	for child in _body.find_children("*","MeshInstance3D",true,false):
		child.material_override=_coat
		child.custom_aabb=AABB(Vector3(-1.89,-4.,-4.),Vector3(3.78,8.,9.61))
		child.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if wake:_build_wash()
	if breath:_build_breath()
	swim(0.)

func tie_sea(swell:ShaderMaterial=null, plane:MeshInstance3D=null) -> void:
	## Ocean.swell is read only. Supplying Ocean.ocean too lets the wake
	## follow the exact triangles of the adaptive sea at every graphics tier.
	_sea=swell
	_surface_mesh=plane

func _surface(shader:Shader) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("grain",GRAIN)
	return mat

func _build_breath() -> void:
	var points:=MultiMesh.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	points.mesh=quad
	points.transform_format=MultiMesh.TRANSFORM_3D
	points.use_custom_data=true
	points.instance_count=944 if _wash else 384
	var rng:=RandomNumberGenerator.new()
	rng.seed=716198
	for i in points.instance_count:
		points.set_instance_transform(i,Transform3D.IDENTITY)
		var u:=((i+.5)/384.) if i<384 else ((i-383.5)/560.)
		points.set_instance_custom_data(i,Color(u,rng.randf(),rng.randf(),rng.randf()))
	points.custom_aabb=AABB(Vector3(-15.,-2.,-15.),Vector3(30.,8.,30.))
	_fog=MultiMeshInstance3D.new()
	_fog.name="Condensation"
	_fog.multimesh=points
	_spray=_surface(BREATH)
	_fog.material_override=_spray
	_fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(_fog)

func _build_wash() -> void:
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(9.,11.)
	sheet.subdivide_width=83
	sheet.subdivide_depth=83
	_wash=MeshInstance3D.new()
	_wash.name="Rising wake"
	_wash.mesh=sheet
	_wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash.custom_aabb=AABB(Vector3(-4.9,-1.,-6.),Vector3(9.8,2.,12.))
	_wash.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_froth=_surface(WASH)
	_wash.material_override=_froth
	add_child(_wash)

func _cell(local:float, extent:float, count:int) -> float:
	# Invert swell's monotone cubic spacing in either horizontal dimension.
	var lo:=-1.
	var hi:=1.
	var target:=local/extent
	for i in 12:
		var x:=(lo+hi)*.5
		if x*(.071+.929*x*x)<target:lo=x
		else:hi=x
	return (.5+.25*(lo+hi))*count

func _sync_patch() -> void:
	var grid:=Vector4.ZERO
	if _sea and is_instance_valid(_surface_mesh) and _surface_mesh.mesh is PlaneMesh:
		var scope:Variant=_sea.get_shader_parameter("scope")
		var plane:=_surface_mesh.mesh as PlaneMesh
		if scope!=null and float(scope)>1. and plane.subdivide_width==plane.subdivide_depth:
			var count:=plane.subdivide_width+1
			var p:=_surface_mesh.global_position
			var a:=global_position-p
			var extent:=float(scope)
			var x0:=floorf(_cell(a.x-7.5,extent,count))
			var x1:=ceilf(_cell(a.x+7.5,extent,count))
			var z0:=floorf(_cell(a.z-7.5,extent,count))
			var z1:=ceilf(_cell(a.z+7.5,extent,count))
			if maxf(x1-x0,z1-z0)<=84.:
				grid=Vector4(p.x,p.z,extent,count)
				_froth.set_shader_parameter("cells",Vector4(x0,z0,x1,z1))
	_froth.set_shader_parameter("grid",grid)

func _ocean(t:float) -> void:
	_swell=Vector2(t,0.)
	_wave_speed=1.
	if not _sea:return
	var clock:Variant=_sea.get_shader_parameter("water_seconds")
	var scale_factor:Variant=_sea.get_shader_parameter("wave_speed")
	var offset:Variant=_sea.get_shader_parameter("shift")
	var strength:Variant=_sea.get_shader_parameter("strength")
	if scale_factor!=null:_wave_speed=float(scale_factor)
	_swell.x=(t if clock==null or float(clock)<0. else float(clock))*_wave_speed
	if offset!=null:_swell.x+=float(offset)
	if strength!=null:_swell.y=float(strength)

func _sea_trim(t:float) -> float:
	# One gentle correction for the water column displaced by the surfacing.
	# Do not make an eight metre animal follow every capillary wave.
	if _swell.y==0.:return 0.
	var p:=global_position if is_inside_tree() else position
	var w:=Vector2(p.x,p.z)
	var a:=_swell.x+(t-_t)*_wave_speed
	var h:=.119*sin(w.dot(Vector2(.832,-.554))*.42+a*1.84)
	h+=.052*sin(w.dot(Vector2(.227,.974))*.804+a*2.62)
	return h*_swell.y*(1.-smoothstep(1.17,3.53,absf(t-.67)))

func _level(t:float) -> float:
	var a:=absf(.86*(t-.16))
	# log(cosh(a)), written this way to keep large timeline seeks finite.
	return -.282-SPEED*.546/.86*(a+log(1.+exp(-2.*a))-log(2.))+_sea_trim(t)

func _pitch(s:float) -> float:
	var head:float
	var effort:float
	if _cruise:
		head=.019*sin(_t*2.32+.23)
		effort=_stroke
	else:
		var age:=_t-.16-maxf(.0,s-2.)*.342
		head=atan(-.546*tanh(.86*age))
		effort=.078+.91*smoothstep(1.13,3.09,absf(_t-.83))
	var aft:=minf(7.32,s)
	var phase:=_t*2.32-.89*(aft-5.82)+.75
	var blade:=smoothstep(6.97,7.69,s)
	var flex:=lerpf(.527*cos(phase),-.307*cos(phase-1.19),blade)
	return head+effort*flex*pow(smoothstep(3.27,7.24,s),1.88)

func _spine() -> void:
	# Midpoint integration conserves axial arc length. Each vertex follows
	# the local moving frame rather than scaling a section of the animal.
	var y:=.0
	var z:=1.75-NOSE
	var h:=_pitch(1.75)
	for i in range(ANCHOR,-1,-1):
		_stations[i]=Vector4(y,z,cos(h),sin(h))
		y+=.25*sin(h)
		z-=.25*cos(h)
	y=0.
	z=1.75-NOSE
	for i in range(ANCHOR+1,35):
		var angle:=_pitch(.25*i)
		var half:=(h+angle)*.5
		y-=.25*sin(half)
		z+=.25*cos(half)
		_stations[i]=Vector4(y,z,cos(angle),sin(angle))
		h=angle
	_coat.set_shader_parameter("spine",_stations)
	var paddle:=.125*sin(1.72*_t)+.048*cos(2.46*_t)
	var feather:=.047*sin(1.82*_t-1.175)
	var shut:=1.
	if not _cruise:
		paddle+=.131*exp(-pow((_t-.84)/.78,2.))-.18*exp(-pow((_t-1.96)/.76,2.))
		feather+=.16*exp(-pow((_t-1.578)/.641,2.))
		shut=1.-smoothstep(-.12,.003,_t)*(1.-smoothstep(.32,.56,_t))
	_coat.set_shader_parameter("muscle",Vector4(paddle,feather,sin(2.32*_t-2.38),shut))
	var tide:float=global_position.y if is_inside_tree() else position.y
	_coat.set_shader_parameter("water",Vector4(_t,_swell.x,-1. if _cruise else _swell.y,tide))

func _nozzle(t:float) -> Vector3:
	var h:=atan(-.546*tanh(.86*(t-.16)))
	var p:=Vector3(0.,_level(t)+.538*cos(h)+.064*sin(h),-SPEED*t+.538*sin(h)+.064*(1.-cos(h)))
	return (global_transform if is_inside_tree() else transform)*p

func _interaction() -> void:
	if _fog:
		_fog.visible=not _cruise and _t>=(-.36 if _wash else 0.) and _t<2.66
		if _fog.visible:
			var b:=global_basis if is_inside_tree() else basis
			_spray.set_shader_parameter("event_time",_t)
			_spray.set_shader_parameter("release_a",_nozzle(0.))
			_spray.set_shader_parameter("release_b",_nozzle(.408))
			_spray.set_shader_parameter("wind",wind)
			_spray.set_shader_parameter("outwards",b.x.normalized())
			_spray.set_shader_parameter("direction",-b.z.normalized())
	if _wash:
		_wash.visible=not _cruise and _t>-.74 and _t<6.
		if _wash.visible:
			for i in 17:
				var k:=i*2
				var p:=_stations[k]
				_waterline[i]=Vector4(p.x+_body.position.y,BREADTH[k],float(DORSUM[k])*p.z,p.y+_body.position.z)
			_froth.set_shader_parameter("rings",_waterline)
			_froth.set_shader_parameter("station_z",_body.position.z)
			_froth.set_shader_parameter("event_time",_t)
			_froth.set_shader_parameter("sea",_swell)
			_sync_patch()
			var fin:=_stations[22]
			_froth.set_shader_parameter("blade",Vector4(fin.x+_body.position.y,fin.y+_body.position.z,fin.z,fin.w))
			if _fog and _fog.visible:
				_spray.set_shader_parameter("rings",_waterline)
				_spray.set_shader_parameter("sea",_swell)

func pose(t:float) -> void:
	## One full approach/breath/dive. t=0 is the beginning of the exhalation.
	if not _body:setup()
	_t=t
	_cruise=false
	_ocean(t)
	_body.position=Vector3(0.,_level(t),1.714-SPEED*t)
	_spine()
	_interaction()

func swim(t:float, effort:=1.) -> void:
	## No forward translation. Position the root on an authored underwater path.
	if not _body:
		setup()
	_t=t
	_cruise=true
	_stroke=clampf(effort,.0,1.23)
	_body.position=Vector3(.0,.031*sin(2.32*t-.8),.0)
	_spine()
	_interaction()

func point_at(station:float, height:=.0) -> Vector3:
	## World-space camera target. Station is distance from the nose in metres.
	if not _body:setup()
	var at:=clampf(station*4.,.0,33.999)
	var k:=floori(at)
	var p:=_stations[k].lerp(_stations[k+1],at-k)
	var local:=_body.position+Vector3(.0,p.x+height*p.z,p.y+height*p.w)
	return (global_transform if is_inside_tree() else transform)*local
