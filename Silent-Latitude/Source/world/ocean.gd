extends Node3D
## The water and ice share world space. The rock, snow and floating ice instances
## are drawn from the same sealed meshes but shaded for different temperatures.
const Store=preload("store.gd")
const Plan=preload("plan.gd")
const BANDED=preload("res://assets/surfaces/ice_wall.png")
const SHELF=preload("ice.gdshader")
const SEA=preload("swell.gdshader")
const FLAKES=preload("flurry.gdshader")
static var erosion:Texture2D
var lib:Store
var chart:Plan
var grade:int
var materials:Dictionary={}
var ice_cache:Dictionary={}
var ocean:MeshInstance3D
var snow:MultiMeshInstance3D
var swell:ShaderMaterial
var squall:ShaderMaterial
var seed_value:int
var tide:=-4.
var rand:=RandomNumberGenerator.new()
var drift:=Vector3(3.1,-1.5,-.3)
var sea_scope:=380.
var near_render:=true
var weather:=1.
var gust:=1.0
var seconds:=0.

static func frost_detail() -> Texture2D:
	if erosion:return erosion
	var n:=FastNoiseLite.new()
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed=50428
	n.frequency=.0345
	n.fractal_type=FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves=5
	n.fractal_lacunarity=2.32
	n.fractal_gain=.51
	var field:=n.get_seamless_image(512,512,false,false,.22,true)
	field.convert(Image.FORMAT_RGB8)
	field.generate_mipmaps()
	erosion=ImageTexture.create_from_image(field)
	return erosion

func setup(plan:Plan,store:Store,quality:int,level:=-4.,key:=0) -> void:
	lib=store
	chart=plan
	grade=quality
	tide=level
	weather=chart.weather_scale
	seed_value=157+chart.index*811+key
	rand.seed=seed_value
	if chart.climate!="upland" or chart.encounters.get("coastline",false):_make_water()
	_make_snow()

func _make_water() -> void:
	swell=ShaderMaterial.new()
	swell.shader=SEA
	swell.set_shader_parameter("current_map",frost_detail())
	swell.set_shader_parameter("scope",sea_scope)
	swell.set_shader_parameter("strength",.68+weather*.266)
	swell.set_shader_parameter("shift",.048*seed_value)
	var surface:=PlaneMesh.new()
	surface.size=Vector2.ONE
	var n:int=[100,162,228,330][clampi(grade,0,3)]
	surface.subdivide_depth=n
	surface.subdivide_width=n
	surface.material=swell
	ocean=MeshInstance3D.new()
	ocean.mesh=surface
	ocean.custom_aabb=AABB(Vector3(-sea_scope,-3,-sea_scope),Vector3(sea_scope*2,6,sea_scope*2))
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	ocean.ignore_occlusion_culling=false
	add_child(ocean)
	ocean.position=Vector3(0,tide,0)

func _material(kind:String) -> ShaderMaterial:
	if materials.has(kind):return materials[kind]
	var mat:=ShaderMaterial.new()
	mat.shader=SHELF
	mat.set_shader_parameter("layers",BANDED)
	mat.set_shader_parameter("fines",frost_detail())
	mat.set_shader_parameter("surface",tide)
	match kind:
		"moraine":
			mat.set_shader_parameter("mineral",1.)
			mat.set_shader_parameter("age",.85)
		"floe":
			mat.set_shader_parameter("sea_motion",1.)
		"drift":
			mat.set_shader_parameter("snowfall",.993)
			mat.set_shader_parameter("wet",0.)
		"dirty":
			mat.set_shader_parameter("mineral",.47)
			mat.set_shader_parameter("age",1.)
	mat.set_shader_parameter("time_shift",seed_value*.048)
	materials[kind]=mat
	return mat

func shape(key:String,p:Vector3,yaw:=0.,scale_to:=Vector3.ONE,type:="shelf",roll:=0.,shadow:=true) -> void:
	var id:=key+"#"+type
	if not ice_cache.has(id):
		var data:=[]
		for pair in lib.geometry("geology/"+key):
			var mesh:Mesh=pair[0].duplicate()
			var mat:=_material(type)
			for i in mesh.get_surface_count():mesh.surface_set_material(i,mat)
			data.append([mesh,pair[1]])
		ice_cache[id]=data
	var basis3:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)
	var to_world:=Transform3D(basis3.scaled_local(scale_to),p)
	for pair in ice_cache[id]:
		lib.push(pair[0],to_world*pair[1],shadow)

func highlands(center:Vector3,radius:float,from_angle:float,arc:float,count:int,height:=1.) -> void:
	for j in count:
		var a:=from_angle+(j+rand.randf_range(-.136,.136))*arc/float(count)
		var direction:=Vector3(sin(a),0,cos(a))
		var p:=center+direction*radius*rand.randf_range(.843,1.298)
		p.y=tide-rand.randf_range(.488,4.)
		var key:="massif_"+str(rand.randi_range(0,3))
		var h:=rand.randf_range(.533,.902)*height
		shape(key,p,a+rand.randf_range(-.432,.461),Vector3(rand.randf_range(1.167,1.512),h,rand.randf_range(1.17,1.42)),"moraine",0.,false)

func cliff_span(center:Vector3,radius:float,from_angle:float,arc:float,count:int,kind:="shelf",height:=1.) -> void:
	for j in count:
		var a:=from_angle+(j+rand.randf_range(-.22,.22))*arc/float(count)
		var polar:=Vector3(sin(a),0,cos(a))
		var p:=center+polar*radius*rand.randf_range(.926,1.28)
		var shape_key:String=["shelf_a","shelf_b","spire_a","shelf_b","spire_b"][rand.randi_range(0,4)]
		p.y=tide-rand.randf_range(.38,3.)
		var w:=rand.randf_range(.73,1.41)
		var h:=rand.randf_range(.56,1.35)*height
		var tilt:=rand.randf_range(-.23,.23)
		shape(shape_key,p,a+rand.randf_range(-.54,.54),Vector3(w,h,rand.randf_range(.88,1.8)),kind,tilt,radius<70)

func flotsam(origin:Vector3,width:float,length_m:float,density:int,prefer_small:=false) -> void:
	for i in density:
		var p:=origin+Vector3(rand.randfn(0.,.5)*width,0,rand.randfn(0.,.5)*length_m)
		var u:=rand.randf()
		var key:="chip"
		if u>.63:key="chunk"
		if u>.91 and not prefer_small:key="pan_c"
		var s:=rand.randf_range(.34,1.25)
		p.y=tide+rand.randf_range(-.101,.069)
		if chart.id=="dock" and absf(p.x)<9.1 and p.z>21.89 and p.z<29.62:p.z+=8.66
		shape(key,p,rand.randf_range(0.,TAU),Vector3(s*1.09,s*.87,s),"floe",rand.randf_range(-.3,.3),i<5)
	for i in (0 if prefer_small else maxi(1,int(density*.047))):
		var p:=origin+Vector3(rand.randf_range(-.94,.81)*width,0.,rand.randf_range(-.9,.9)*length_m)
		p.y=tide-.056
		if chart.id=="dock" and absf(p.x)<13.5 and p.z>16.82 and p.z<36.:p.z+=20.18
		var s:=rand.randf_range(.64,1.39)
		shape("pan_a" if i%2==0 else "pan_b",p,rand.randf_range(0.,TAU),Vector3(s,s*.79,s),"floe",rand.randf_range(-.07,.07))

func _make_snow() -> void:
	if chart.climate in ["calm","dry","submerged","interior"]:return
	if chart.bounds.size.x<1 or chart.bounds.size.y<1:return
	var grid:=chart.bounds
	var ceiling:=Image.create(grid.size.x,grid.size.y,false,Image.FORMAT_RGB8)
	ceiling.fill(Color(0,0,0))
	for c in chart.cells:
		var tile:Dictionary=chart.cells[c]
		var h:float=tile.y+(.04 if tile.open else tile.height+.27)
		var ij:Vector2i=c-grid.position
		ceiling.set_pixelv(ij,Color(1.,clampf((h+64.)/128.,0.,1.),0.))
	squall=ShaderMaterial.new()
	squall.shader=FLAKES
	squall.set_shader_parameter("ceiling",ImageTexture.create_from_image(ceiling))
	squall.set_shader_parameter("chart",Vector4(grid.position.x*4.-2.,grid.position.y*4.-2.,grid.size.x*4.,grid.size.y*4.))
	squall.set_shader_parameter("stress",clampf(.65*weather+.3,.35,1.91))
	squall.set_shader_parameter("spray",clampf(weather*.95,.05,1.24))
	squall.set_shader_parameter("current",drift)
	var planes:=QuadMesh.new()
	planes.size=Vector2.ONE
	planes.material=squall
	var m:=MultiMesh.new()
	m.mesh=planes
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.instance_count=roundi([1200,2500,4700,7100][clampi(grade,0,3)]*clampf(weather,.18,1.78))
	for i in m.instance_count:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(rand.randf(),rand.randf(),rand.randf(),rand.randf()))
	m.custom_aabb=AABB(-Vector3.ONE*18.,Vector3.ONE*36.)
	snow=MultiMeshInstance3D.new()
	snow.multimesh=m
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(snow)

func step(p:Vector3,dt:float,calm:=false) -> void:
	seconds+=dt
	if ocean:
		ocean.position=Vector3(p.x,tide,p.z)
		swell.set_shader_parameter("water_seconds",seconds)
	if snow:
		snow.position=p
		squall.set_shader_parameter("eye",p)
		if calm and gust>0.:
			gust=0.
			squall.set_shader_parameter("spray",clampf(weather*.37,.02,.72))
		elif not calm and gust==0.:
			gust=1.
			squall.set_shader_parameter("spray",clampf(weather*.95,.05,1.24))
