extends Node3D
## A continuous, snow-packed pull-off on the road between the inland stations.
## The travel survey and the on-foot scenes shade their ground in the same units.
const Road=preload("res://travel/iceway/grade.gd")
const Plan=preload("plan.gd")
const Ocean=preload("ocean.gd")
const Depot=preload("store.gd")
const SKIN:=1<<12
const CAP:=72
var edge:Vector2
var center:Vector2
var broad:=FastNoiseLite.new()
var corrugation:=FastNoiseLite.new()
var rand:=RandomNumberGenerator.new()
var mat:=ShaderMaterial.new()
var hill:=MeshInstance3D.new()
var windmills:Array=[]
var prints:Array[Dictionary]=[]
var next:=0
var count:=0
var chart:Plan
var depot:Depot
var ice:Ocean
var road_axis:=0.
var bay:=Vector2.ZERO
var shore:=false
var basin_cut:=false
var seawall_edge:=.0
var exposure:=.0
var compact:=.0
var quality:=2
static var rubber:ImageTexture
static var relief:ImageTexture
static var sole:ImageTexture
var time:=0.

func stage(spec:Plan,library:Depot,surface:Ocean,tier:int)->void:
	chart=spec
	depot=library
	ice=surface
	quality=tier
	rand.seed=87394+chart.index*58
	broad.seed=rand.randi()
	broad.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	broad.frequency=.0091
	broad.fractal_type=FastNoiseLite.FRACTAL_FBM
	broad.fractal_octaves=5
	corrugation.seed=rand.randi()
	corrugation.noise_type=FastNoiseLite.TYPE_SIMPLEX
	corrugation.frequency=.178
	corrugation.fractal_octaves=3
	edge=Vector2(chart.bounds.size)*2.
	center=Vector2(chart.bounds.position)*4.-Vector2.ONE*2.+edge
	shore=chart.encounters.get("coastline",false)
	basin_cut=chart.encounters.has("quay")
	if basin_cut:seawall_edge=chart.encounters.quay.bank
	exposure=chart.weather_scale
	compact=chart.encounters.get("gravel",.091)
	var berth:Vector2=chart.encounters.get("parking",Vector2.ZERO)
	bay=berth*4.
	road_axis=bay.x
	mat.shader=Road.ROAD
	mat.set_shader_parameter("windpack",Road.WINDPACK)
	mat.set_shader_parameter("shingle",Road.SHINGLE)
	mat.set_shader_parameter("steel",Road.STEEL)
	mat.set_shader_parameter("wind",minf(exposure*.869,1.))
	mat.set_shader_parameter("carrier",Vector4(bay.x,bay.y,1.,.0))
	mat.set_shader_parameter("bridge",false)
	_make_field()
	_horizon()
	if not rubber:_sole_maps()
	for bundle in chart.setpieces:
		if bundle.get("type","")=="windrotor":_turbine(bundle)

func _steps(mid:float,r:float)->PackedFloat32Array:
	# Keep the flat, playable part fine. The slope spacing increases quadratically
	# on leaving the marked yard, keeping the silhouette dense at the highway.
	var out:=PackedFloat32Array()
	var span:=ceilf((r+8.)*.5)*2.
	var stride:=2. if quality<2 else 1.
	for i in range(63,0,-1):out.append(mid-(span+1.12*i+.079*i*i))
	for i in int(2*span/stride)+1:out.append(mid-span+i*stride)
	for i in range(1,64):out.append(mid+span+1.12*i+.079*i*i)
	return out

func _road(z:float)->float:
	return road_axis+(2.2*sin(z*.047)+5.1*cos(z*.026))*smoothstep(bay.y+10.,bay.y+98.,z)

func _height(x:float,z:float)->float:
	var q:=Vector2(x,z)-center
	var out:=q.abs()-edge
	var border:=maxf(out.x,out.y)
	var base:=corrugation.get_noise_2d(x,z)
	var low:=.024*base-.017
	if basin_cut and x<seawall_edge+14.:
		# The basalt shelf turns down under the steel pile cap. Keep water deep
		# even under the western lip so the hook can swing and descend freely.
		var runout:=smoothstep(.0,10.,seawall_edge+14.-x)
		var loose:=smoothstep(3.,34.,maxf(.0,absf(z+12.)-38.))
		var edge0:=clampf(runout-loose*(1.-smoothstep(.0,19.,seawall_edge-x)),.0,1.)
		if edge0>.0001:
			return lerpf(low,ice.tide-18.3+base*2.137,edge0)
	if border<.0:
		var local:=chart.cells.get(Plan.cell_of(Vector3(x,0.,z)),{}) as Dictionary
		if local.get("windpack",false):return low
		return minf(-.056,low)
	var range0:=smoothstep(.0,67.,border)
	var shelf:float=broad.get_noise_2d(x,z)
	var wash:=1.-smoothstep(4.5,14.,absf(x-_road(z))) if z>bay.y-3. else .0
	var escape:=smoothstep(.0,9.5,border)
	var rim:=escape*(1.028+.983*base)
	var ridge:=range0*(14.71+21.*shelf+base*1.41)
	if shore:
		var seawall:=smoothstep(-.19,.68,-q.x/maxf(.1,edge.x))
		var inland:=smoothstep(-.93,.18,-q.y/maxf(.1,edge.y))
		seawall*=inland
		var chute:=smoothstep(3.,35.+minf(12.,shelf*22.),border)
		var beach:=chute*(ice.tide-3.9+base*4.4)
		var bluff:=lerpf(rim+ridge,beach,seawall)
		return low+(1.-wash)*bluff
	return low+lerpf(rim+ridge,shelf*range0*1.47,wash)

func _make_field()->void:
	var xi:=_steps(center.x,edge.x)
	var zi:=_steps(center.y,edge.y)
	var n:=xi.size()
	var m:=zi.size()
	var p:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var trim:=PackedVector2Array()
	var weights:=PackedColorArray()
	var norm:=PackedVector3Array()
	var face:=PackedInt32Array()
	var pad:float=chart.encounters.get("parking_width",5.46)
	for z in zi:
		var line:=_road(z)
		for x in xi:
			var h:=_height(x,z)
			var r:float=(absf(x-line)-pad)+maxf(.0,bay.y-4.75-z)
			var rough:=broad.get_noise_2d(x,z)
			var apron:=1.-smoothstep(7.,18.,Vector2(x*.691,z).distance_to(Vector2(bay.x*.691,bay.y)))
			var lip:=smoothstep(.43,4.,h)
			var quarry:=clampf(compact+rough*.14+lip*.67+apron*.097,.0,1.)
			p.append(Vector3(x,h,z))
			uv.append(Vector2(x-line,z))
			trim.append(Vector2(.0,r))
			weights.append(Color(quarry,.236+.127*rough,apron,.071+.453*lip))
	for j in m:
		for i in n:
			var k:=i+j*n
			var dx:=p[k+1 if i<n-1 else k]-p[k-1 if i>0 else k]
			var dz:=p[k+n if j<m-1 else k]-p[k-n if j>0 else k]
			norm.append(dz.cross(dx).normalized())
			if i<n-1 and j<m-1:
				face.append(k)
				face.append(k+1)
				face.append(k+n)
				face.append(k+1)
				face.append(k+n+1)
				face.append(k+n)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=p
	data[Mesh.ARRAY_NORMAL]=norm
	data[Mesh.ARRAY_COLOR]=weights
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=trim
	data[Mesh.ARRAY_INDEX]=face
	var sheet:=ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	hill.mesh=sheet
	hill.material_override=mat
	hill.layers=1|SKIN
	hill.name="Windpack"
	add_child(hill)

func _horizon()->void:
	var inward:=Vector3(center.x,0.,center.y)
	var radius:=edge.length()
	for j in 15:
		var a:float=j*TAU/15.+rand.randf_range(-.116,.116)
		if shore and sin(a)<-.44:continue
		var high:float=rand.randf_range(.946,1.73)
		var loc:=inward+Vector3(sin(a),0.,cos(a))*(radius+162.+rand.randf_range(-26.,35.))
		loc.y=-5.74
		ice.shape("massif_%d"%rand.randi_range(0,5),loc,a+rand.randf_range(-.36,.357),Vector3(1.427,high,1.316),"moraine",.0,false)
	for j in 82:
		var a:float=j*TAU/82.+rand.randf_range(-.015,.015)
		if shore and sin(a)<-.44:continue
		var dist:=rand.randf_range(38.,104.)
		var q:=Vector2(sin(a),cos(a))
		var at:=center+q*(minf(edge.x/maxf(.002,absf(q.x)),edge.y/maxf(.002,absf(q.y)))+dist)
		if absf(at.x-_road(at.y))<15. and at.y>bay.y-4.:continue
		var scale0:=rand.randf_range(.57,1.26)
		var y:=_height(at.x,at.y)-rand.randf_range(2.95,6.134)
		var label:="scarp" if j%3==0 else "boulder"
		if dist>62. and j%3==0:
			label="spire_a" if j%2==0 else "spire_b"
			y-=7.21
		ice.shape(label,Vector3(at.x,y,at.y),a*.963,Vector3(scale0*2.2,scale0*1.72,scale0*1.8),"moraine",rand.randf_range(-.11,.11))
	if shore:
		for j in 20:
			var p:=Vector3(center.x-edge.x-46.-float(j%3)*22.,ice.tide,center.y+rand.randf_range(-.9,.75)*edge.y)
			ice.flotsam(p,21.,19.,6)
	# Drift tongues collect on the lee side of isolated shacks, never inside them.
	for c in chart.cells:
		var floor0:Dictionary=chart.cells[c]
		if not floor0.get("windpack",false):continue
		for v in Plan.DIRS:
			var n:Dictionary=chart.cells.get(c+v,{})
			if n.has("open") and (n.open or chart.seam(c,v)=="door"):continue
			var a:=Plan.yaw_facing(-v)
			var side:=Basis(Vector3.UP,a)
			var pos:=chart.point(c)+side*Vector3(rand.randf_range(-.213,.221),-.092,-1.76 if n.is_empty() else -.994)
			if not n.is_empty() and rand.randf()<.47:continue
			var tall:=rand.randf_range(.462,1.56)
			var shape:="snow_long" if rand.randf()<.65 else "snow_crest"
			ice.shape(shape,pos,a+rand.randf_range(-.069,.069),Vector3(rand.randf_range(.81,1.18),tall,rand.randf_range(.77,1.452) if n.is_empty() else rand.randf_range(.57,.841)),"drift")
	# Plough berms lead to the parking bay. Leave an opening around the carrier.
	for s in [-1.,1.]:
		for j in 25:
			var z:=bay.y+13.+j*3.82
			var x:float=_road(z)+s*(6.45+rand.randf_range(.0,.412))
			var h:=_height(x,z)
			if j%2==0:
				depot.model("equipment/prop_snowpost",Vector3(x,h-.14,z),s*PI*.5)
			ice.shape("snow_long",Vector3(x,h-.06,z),PI*.5+rand.randf_range(-.118,.099),Vector3(1.273,rand.randf_range(.861,2.987),rand.randf_range(1.21,1.746)),"drift")

func _turbine(item:Dictionary)->void:
	var p:Vector3=item.p
	p.y+=_height(p.x,p.z)
	var frame:=Transform3D(Basis(Vector3.UP,float(item.yaw)),p)
	depot.transformed("@nacelle",frame)
	var rotor:=depot.dynamic("@fan",self)
	var phase:=rand.randf_range(.0,TAU)
	var axis:=frame.translated_local(Vector3(.0,33.,3.478))
	rotor.transform=axis.rotated_local(Vector3.BACK,phase)
	windmills.append([rotor,axis,phase,float(item.speed)])
	var mat0:=depot.material("up_top",Color("fa390d"),.05,.29,3.684)
	depot.prism(frame.translated_local(Vector3(.0,34.817,-1.3)),Vector3(.32,.247,.317),mat0,false)

static func _press(x:float,y:float)->float:
	# A separate heel with 3 lateral lugs and an upper sole with alternating chevrons.
	var run:float=clampf((y+.1)*4.,0.,1.)
	var toe:float=clampf((-y-.519)*2.04,0.,1.)
	var heel:float=clampf((y-.644)*2.69,0.,1.)
	var a:=absf(x-.075*sin((.88-y)*3.14))
	var profile:=.903-.158*run-.76*toe*toe-.468*heel*heel-.116*exp(-pow(absf(y-.171)*5.483,2.))
	var outer:float=1.-smoothstep(profile-.079,profile+.049,a)
	var foot:float=outer*(1.-smoothstep(.882,1.,absf(y)))
	var trench:=absf(fposmod(6.94*y-.494*a,1.)-.5)
	var lug:=smoothstep(.037,.149,trench)
	var brace:=smoothstep(.0,.108,absf(a-.484))
	var arch:=.91*smoothstep(.027,.147,absf(y-.234))
	var taper:=1.-smoothstep(profile-.23,profile-.057,a)
	var heel_tread:=smoothstep(.062,.131,absf(fposmod(7.81*y,.93)-.515))
	if y>.24:lug=heel_tread
	return foot*(.17+.12*taper+.7*arch*(lug*.88+.12)*(.41+.59*brace))

static func _sole_maps()->void:
	const W:=94
	const H:=181
	var color:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	var nmap:=Image.create(W,H,false,Image.FORMAT_RGB8)
	var dark:=Image.create(W,H,false,Image.FORMAT_RGB8)
	var rough:=FastNoiseLite.new()
	rough.seed=183
	rough.frequency=.336
	for v in H:
		for u in W:
			var x:float=(u-W*.5)*2.57/W
			var y:float=(v-H*.5)*2.31/H
			var s:=rough.get_noise_2d(u,v)
			var depth:=_press(x+s*.027,y+s*.013)
			var du:=_press(x-.048,y)-_press(x+.048,y)
			var dv:=_press(x,y-.023)-_press(x,y+.023)
			var axis:=Vector3(-du,dv,.676).normalized()
			var op:=clampf(depth*(.87+s*.33),.0,.89)
			color.set_pixel(u,v,Color(.289,.416,.529,op))
			nmap.set_pixel(u,v,Color(axis.x*.5+.5,axis.y*.5+.5,axis.z*.5+.5))
			dark.set_pixel(u,v,Color(1.-depth*.338,.6-.29*depth,.0))
	color.generate_mipmaps()
	nmap.generate_mipmaps()
	dark.generate_mipmaps()
	rubber=ImageTexture.create_from_image(color)
	relief=ImageTexture.create_from_image(nmap)
	sole=ImageTexture.create_from_image(dark)

func leave_print(origin:Vector3,yaw:float,side:int,speed:float,crouch:bool)->void:
	if absf(origin.y)>.275:return
	var floor0:Dictionary=chart.cells.get(Plan.cell_of(origin),{})
	if not floor0.get("windpack",false):return
	var id:=next
	next=(next+1)%CAP
	count+=1
	if id>=prints.size():
		var n:=Decal.new()
		n.cull_mask=SKIN
		n.texture_albedo=rubber
		n.texture_normal=relief
		n.texture_orm=sole
		n.normal_fade=.26
		n.albedo_mix=.902
		n.lower_fade=.1
		n.upper_fade=.1
		n.distance_fade_enabled=true
		n.distance_fade_begin=13.
		n.distance_fade_length=9.
		add_child(n)
		prints.append({"mark":n,"start":time,"alpha":1.})
	var stamp:Dictionary=prints[id]
	var emitter:Decal=stamp.mark
	var axes:=Basis(Vector3.UP,yaw)
	var center0:=origin+axes*Vector3(side*(.133 if crouch else .108),0.,-.034-speed*.018)
	center0.y=-.023
	emitter.size=Vector3(.23,.231,.407+.084*smoothstep(3.5,7.5,speed))
	emitter.transform=Transform3D(Basis(Vector3.UP,yaw-side*.111-rand.randf_range(-.072,.082)),center0)
	emitter.visible=true
	stamp.start=time
	stamp.alpha=.804 if crouch else 1.126
	emitter.modulate=Color(Color.WHITE,stamp.alpha)

func step(dt:float,calm:bool)->void:
	time+=dt
	if dt<=0.:return
	mat.set_shader_parameter("age",time)
	for row in windmills:
		row[2]=fposmod(row[2]+dt*row[3]*(.62 if calm else 1.),TAU)
		row[0].transform=row[1].rotated_local(Vector3.BACK,row[2])
	for track in prints:
		var a:float=(time-track.start)*maxf(.42,exposure)
		var n:Decal=track.mark
		if a>42.:n.visible=false
		elif a>10.:
			n.modulate=Color(Color.WHITE,track.alpha*(1.-smoothstep(10.,42.,a)))
