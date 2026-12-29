extends Node3D
## Floating ice and buoyage, evaluated against the pilot's moving chart.
const Chart=preload("res://travel/sea/chart.gd")
const Store=preload("res://world/store.gd")
const Ocean=preload("res://world/ocean.gd")
const OPTIC=preload("res://travel/sea/optic.gdshader")
const Snow=preload("res://travel/sea/snowcap.gd")
var sea:Ocean
var lib:Store
var chart:Chart
var trip
var tier:=2
var bergs:Array=[]
var buoys:Array=[]
var pulses:Array=[]
var glows:Dictionary={}
var fields:Dictionary={}
var rng:=RandomNumberGenerator.new()

func setup(stage,library:Store,water:Ocean,shore) -> void:
	trip=stage
	sea=water
	lib=library
	chart=stage.route
	tier=stage.quality
	rng.seed=939 if chart.lee else 1486
	for item in chart.rafts:
		var root:=Node3D.new()
		add_child(root)
		var r:=item.radius
		var h:=item.height
		var name0:String=["pan_a","pan_b","pan_c","pan_b","pan_a"][item.style]
		if r>=8.5:name0="floe_pressure"
		if item.pair!=0 or (h/r>.32 and r>11.):name0="floe_crown"
		_ice(root,name0,Vector3(r*1.932,h*1.947,r*1.95),Vector3(0.,-.084,0.),.0,true)
		if h>2.6 and item.pair==0:
			for k in range(1+item.number%3):
				var x:=(rng.randf()-.5)*r*.84
				var yaw0:=rng.randf_range(0.,TAU)
				var p:=Vector3(x,h*.51,(rng.randf()-.5)*r*.41)
				var size:=Vector3(r*.85,h*1.34,r*.64)
				_ice(root,"floe_pressure" if k!=1 else "floe_crown",size,p,yaw0,false)
		if r>31.:
			for k in 3:
				var x:=r*(float(k)-1.)*.35
				var pos:=Vector3(x,h*.39,-r*.191)
				_ice(root,"floe_crown",Vector3(r*.83,h*(1.64+.53*k),r*.84),pos,.76*k,true)
		bergs.append(root)
	for n in chart.candles:_gate_buoys(n)
	for item in shore.signs:
		var lens:=light_at(self,item[0],item[1],item[2])
		lens.visibility_range_end=512.
	for i in 240:
		var n:=rng.randf_range(74.,chart.end-77.)
		var lead:=chart.lead(n,0.)
		var s:=chart.section(n)
		var x:=lerpf(lead.x,s.y if i%2==0 else s.z,rng.randf_range(.36,.96))
		for j in rng.randi_range(2,6):
			var pt:=Vector3(x+rng.randf_range(-3.,3.),-.097,-n+rng.randf_range(-2.,2.))
			var size:=rng.randf_range(.21,1.21)
			sea.shape("chip",pt,rng.randf_range(0.,TAU),Vector3(size,size*.57,size*.86),"floe",rng.randf_range(-.69,.69),false)
	lib.flush(self)

func _ice(parent:Node3D,key:String,extent:Vector3,origin:Vector3,angle:float,shadow:bool) -> void:
	if not fields.has(key):
		var parts:Array=[]
		for pair in lib.geometry(key if key.begins_with("floe") else "geology/"+key):
			var mesh:=Snow.coat(pair[0],sea._material("shelf"),.422 if key.begins_with("floe") else .622)
			parts.append([mesh,pair[1]])
		fields[key]=parts
	for pair in fields[key]:
		var root:=MeshInstance3D.new()
		root.mesh=pair[0]
		root.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box:AABB=pair[1]*pair[0].get_aabb()
		var ratio:=extent/box.size
		var centre:=box.get_center()
		if key.begins_with("floe") and shadow:
			ratio.y=extent.y*.537/maxf(.01,box.end.y)
			centre.y=0.
		var m:=Basis(Vector3.UP,angle).scaled_local(ratio)
		root.transform=Transform3D(m,origin-m*centre)*pair[1]
		parent.add_child(root)

func _gate_buoys(n:float) -> void:
	# Give the aids room to swing around their sinkers. The passage is wider
	# than the cutter even in the narrowest ice pressure lead.
	for side:float in [-1.,1.]:
		var fixed:=Vector2.INF
		for offset:float in [0.,-8.,8.,-16.,16.,-26.,26.]:
			if fixed.is_finite():break
			for distance:float in [16.,19.,13.,23.,11.,25.,9.]:
				var y:=n+offset
				var p:=chart.lead(y,0.)+Vector2(distance*side,0.)
				var s:=chart.section(y)
				if p.x<s.y+2. or p.x>s.z-2.:continue
				if chart.ice_free(p,1.92,-1.):
					fixed=p
					break
		if not fixed.is_finite():continue
		var root:=Node3D.new()
		add_child(root)
		var key:="buoy_port" if side<0. else "buoy_starboard"
		var near:=lib.dynamic(key,root)
		var far:=lib.dynamic(key+"_far",root)
		var color:=Color("ff3f1f") if side<0. else Color("21ffa9")
		light_at(root,Vector3(0,2.645,0),color,1.29)
		buoys.append([fixed,root,near,far,side])

func light_at(parent:Node3D,p:Vector3,col:Color,extent:float) -> MeshInstance3D:
	var key:=col.to_html()+str(extent)
	if not glows.has(key):
		var glow:=ShaderMaterial.new()
		glow.shader=OPTIC
		glow.set_shader_parameter("lamp",col)
		glow.set_shader_parameter("extent",extent)
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		quad.material=glow
		glows[key]=quad
	var lens:=MeshInstance3D.new()
	lens.mesh=glows[key]
	lens.position=p
	lens.extra_cull_margin=3.
	lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(lens)
	return lens

func sample(p:Vector2,tm:float) -> float:
	var v:=sin(p.x*.36+p.y*.44+tm*1.57)*.071
	v+=sin(p.x*.102+p.y*.311+tm*.97)*(.074+.1*trip.flood)
	return v

func update(tm:float) -> void:
	var eye:Vector2=trip.ship.p
	var reach:float=[274.,395.,526.,582.][trip.quality]
	var near_dist:=Vector4(170.,170.,170.,170.)
	var ice_x:=Vector4(6000.,6000.,6000.,6000.)
	var ice_z:=ice_x
	var radius:=Vector4.ZERO
	for item in chart.rafts:
		var root:Node3D=bergs[item.number]
		var in_view:=absf(item.anchor.y-eye.y)<reach+item.radius
		if root.visible!=in_view:root.visible=in_view
		if not in_view:continue
		var p:=item.at(tm)
		var pos:Vector3=trip.world(p,sample(p,tm)*.57)
		var gap:=eye.distance_to(p)-item.radius
		var farthest:=near_dist.max_axis_index()
		if gap<near_dist[farthest]:
			near_dist[farthest]=gap
			ice_x[farthest]=pos.x
			ice_z[farthest]=pos.z
			radius[farthest]=item.radius*.889
		var turn:=Basis(Vector3.UP,item.yaw(tm))
		var loose:=clampf(5./item.radius,.18,1.)
		var roll:=sin(tm*.93+item.phase)*loose*.065
		root.transform=Transform3D(turn*Basis(Vector3.BACK,roll),pos)
	sea.swell.set_shader_parameter("ice_x",ice_x)
	sea.swell.set_shader_parameter("ice_z",ice_z)
	sea.swell.set_shader_parameter("radii",radius)
	for entry in buoys:
		var p:Vector2=entry[0]
		var root:Node3D=entry[1]
		var gap:=eye.distance_to(p)
		root.visible=gap<reach
		if not root.visible:continue
		entry[2].visible=gap<112.
		entry[3].visible=gap>=112.
		root.rotation=Vector3(.117*sin(tm*1.84+p.y),.234*p.y,.114*cos(tm*1.18-p.x))
		root.position=trip.world(clear_hull(p),sample(p,tm))

func clear_hull(p:Vector2) -> Vector2:
	var h=trip.ship
	if p.distance_squared_to(h.p)>100.:return p
	var span:=Vector2(3.47,8.31)
	var local:Vector2=h.relative(p)/span
	if local.length()>=1.:return p
	if local.length()<.04:local=Vector2.RIGHT
	local=local.normalized()*span
	return h.p+h.starboard()*local.x-h.forward()*local.y
