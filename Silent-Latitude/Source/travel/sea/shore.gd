extends Node3D
## Soundings define the waterline. Raised shoulders, cap sheets, tide cracks,
## scree and distant mountain profiles break up the contour at different scales.
const Chart=preload("res://travel/sea/chart.gd")
const Store=preload("res://world/store.gd")
const Ocean=preload("res://world/ocean.gd")
const Snow=preload("res://travel/sea/snowcap.gd")
var sea:Ocean
var lib:Store
var chart:Chart
var rng:=RandomNumberGenerator.new()
var tier:=2
var lee:=false
var cones:Array[SpotLight3D]=[]
var signs:Array=[]
var stations:=[]
var towers:=[]
var local_faces:Dictionary={}

func setup(trip,library:Store,water:Ocean) -> void:
	lib=library
	sea=water
	chart=trip.route
	tier=trip.quality
	lee=chart.lee
	rng.seed=921041 if lee else 781401
	# Retain pronounced tensile fractures and soften the smaller intersections.
	for label in ["shelf_a","shelf_b","chunk","scarp","pan_c"]:
		var shapes:=[]
		for pair in lib.geometry("geology/"+label):
			shapes.append([Snow.coat(pair[0],sea._material("shelf"),.624),pair[1]])
		sea.ice_cache[label+"#shelf"]=shapes
	for side:float in [-1.,1.]:
		for i in range(-1,ceili(chart.end/128.)+1):
			var n:=128.*i
			_bank(side,n)
		_relief(side)
	_headlands()
	_moraine()
	_docks()
	_beacons()
	lib.flush(self)

func _dock(side:float,n:float) -> float:
	if side<0.:
		var origin:=1.-smoothstep(34.,72.,absf(n))
		return maxf(origin,1.-smoothstep(34.,72.,absf(n-chart.end))) if lee else origin
	var r:=1.-smoothstep(53.,93.,absf(n-chart.end))
	if not lee:r=maxf(r,1.-smoothstep(33.,68.,absf(n-2160.)))
	return r

func _profile(side:float,n:float) -> PackedVector3Array:
	var s:=chart.section(n)
	var x:=s.y if side<0. else s.z
	if side<0. and absf(n+16.)<7.:x=-7.
	var mask:=1.-_dock(side,n)
	var high:=smoothstep(.04,.91,sin(n*.0093+side*1.73)+sin(n*.0203+.73)*.5)
	var erosion:=sin(n*.71+side)*.51+.397*sin(n*.167)+sin(n*.107+side)*.35
	var floe:=.54+maxf(.0,erosion)*.6
	var h:=(1.69+high*(11.75+4.2*sin(.051*n+side)+1.49*sin(n*.297)))*mask
	var d:=.32+sin(n*.15+side)*.22
	var out:=PackedVector3Array()
	out.append(Vector3(x-side*.57,-4.35,-n))
	out.append(Vector3(x,.13,-n))
	out.append(Vector3(x+side*d,lerpf(.37,floe,mask),-n))
	out.append(Vector3(x+side*(1.74+erosion),.66+h*.23,-n))
	out.append(Vector3(x+side*(3.12+erosion*1.21),.754+h*.72,-n))
	out.append(Vector3(x+side*(5.53+erosion*1.8),.78+h*(1.+.079*erosion),-n))
	out.append(Vector3(x+side*(14.7+erosion*2.7),.74+h*(1.091+erosion*.08),-n))
	out.append(Vector3(x+side*52.,.46+h*.93,-n))
	out.append(Vector3(x+side*152.,.14+h*.51,-n))
	return out

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var normal:=(c-a).cross(b-a).normalized()
	st.set_normal(normal)
	st.set_color(col)
	for vertex:Vector3 in [a,b,c]:
		st.set_uv(Vector2(vertex.x,vertex.z)*.1)
		st.add_vertex(vertex)

func _bank(side:float,n:float) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=Vector3(chart.section(n+64.).x,0.,-n-64.)
	var last:=_profile(side,n)
	for j in range(1,81):
		var ring:=_profile(side,n+j*1.6)
		for k in range(1,ring.size()):
			var a:=last[k-1]-center
			var b:=last[k]-center
			var c:=ring[k-1]-center
			var d:=ring[k]-center
			var grain:=.418+sin(n*.117+j*.142)*.162+.097*cos(n*.251+j*.33+k*.267)
			var col:=Color(grain,.481,.83)
			if side<0.:
				_tri(st,a,b,c,col)
				_tri(st,c,b,d,col)
			else:
				_tri(st,a,c,b,col)
				_tri(st,c,d,b,col)
		last=ring
	st.generate_normals()
	var mesh:=st.commit()
	mesh.surface_set_material(0,sea._material("shelf"))
	var ridge:=MeshInstance3D.new()
	ridge.mesh=mesh
	ridge.position=center
	ridge.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(ridge)

func _relief(side:float) -> void:
	var n:=-80.
	while n<chart.end+164.:
		var s:=chart.section(n)
		var x:=s.y if side<0. else s.z
		var size:=rng.randf_range(.93,1.81)
		var back:=rng.randf_range(248.,412.)
		var face:="moraine" if rng.randf()<.81 else "shelf"
		var turn:=rng.randf_range(-.53,.53)
		var key:="fiord_massif" if rng.randf()>.51 else "fiord_basin"
		_local(key,Vector3(x+side*back,-6.,-n),PI*.5+turn,Vector3(size,size*rng.randf_range(.72,1.19),size),face,false)
		if _dock(side,n)<.3 and rng.randf()<.68:
			var p:=Vector3(x+side*rng.randf_range(104.,155.),-4.,-n)
			_local("fiord_basin" if key=="fiord_massif" else "fiord_massif",p,PI*.5+turn,Vector3(.72,.64,.74),"shelf",false)
		n+=rng.randf_range(100.,170.)
	n=-103.
	while n<chart.end+144.:
		var s:=chart.section(n)
		var x:=s.y if side<0. else s.z
		var high:=.72+.37*sin(.01251*n+side*.97)
		if _dock(side,n)<.082:
			var r:=rng.randf_range(.34,.96)
			var key:="shelf_b" if rng.randf()<.48 else "shelf_a"
			var min_in:=(18.8 if key=="shelf_b" else 13.4)*r
			var point:=Vector3(x+side*(min_in+8.1),-.94,-n)
			var shape:=Vector3(.68+r*.61,r*high*2.,r*.89)
			sea.shape(key,point,PI*.5+rng.randf_range(-.128,.128),shape,"shelf",.086*sin(n),tier>0)
			if rng.randf()<.26:
				var p:=Vector3(x+side*(34.+rng.randf_range(8.,22.)),0.,-n+13.)
				_local("floe_crown",p,rng.randf_range(-PI,PI),Vector3(1.95,1.92*high,1.36),"shelf",tier>0)
		n+=rng.randf_range(23.,57.)
	n=-82.
	while n<chart.end+110.:
		var s:=chart.section(n)
		var x:=s.y if side<0. else s.z
		if _dock(side,n)<.15:
			var p:=Vector3(x+side*2.1,.14,-n)
			var size:=rng.randf_range(.8,2.6)
			sea.shape("scarp",p,PI*.5+rng.randf_range(-.424,.424),Vector3(size*1.31,size*.87,size*.71),"shelf",rng.randf_range(-.234,.3),false)
			if rng.randf()<.72:
				var key:="chunk" if rng.randf()<.6 else "pan_c"
				sea.shape(key,Vector3(x-side*.24,.1,-n+1.6),n,Vector3(size*.54,size*.59,size*.67),"shelf",.37,false)
		n+=rng.randf_range(7.,16.)

func _local(key:String,at:Vector3,yaw:float,size:Vector3,type:String,shadows:bool) -> void:
	var uid:=key+"_"+type
	if not local_faces.has(uid):
		var cache:=[]
		for pair in lib.geometry(key):
			var m:Mesh=pair[0].duplicate()
			for k in m.get_surface_count():m.surface_set_material(k,sea._material(type))
			cache.append([m,pair[1]])
		local_faces[uid]=cache
	var tx:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at)
	for pair in local_faces[uid]:lib.push(pair[0],tx*pair[1],shadows)

func _moraine() -> void:
	if lee:
		# Luminous oceanographic marker array on the tidal run.
		var n:=1554.
		var pos:=chart.section(n)
		for i in 4:
			var node:=Vector3(pos.z+14.+i*3.,11.,-n+i*11.)
			lib.model("tower_truss",node+Vector3.DOWN*8.)
			lib.model("tower_truss",node)
			lib.model("tower_relay_far",node+Vector3.UP*8.)
			signs.append([node+Vector3.UP*33.45,Color("ff742b"),1.12])
		return
	# The left springing is embedded in the grounded berg at 1279 m.
	# Neither side narrows the ordinary charted clearance.
	_local("ice_span",Vector3(-238.,0.,-1279.),.0,Vector3(1.,.868,1.13),"shelf",true)
	var n:=1511.
	var x:=chart.section(n).y
	var r:=Transform3D(Basis(Vector3.UP,-.57)*Basis(Vector3.BACK,.23),Vector3(x-6.8,1.27,-n))
	lib.transformed("wreck_breach",r.scaled_local(Vector3.ONE*1.76))
	lib.transformed("bent_gantry",Transform3D(Basis(Vector3.UP,.359)*Basis(Vector3.BACK,-.61),Vector3(x-10.,4.,-n+17.)))
	lib.model("wreck_plate",Vector3(x-3.,2.51,-n+20.),-.711,Vector3(1.6,1.4,1.46))
	lib.model("wreck_anchor",Vector3(x-1.,1.1,-n+9.),.52)
	lib.model("wreck_chain",Vector3(x-1.,5.1,-n+7.1))
	_light(Vector3(x+6.,11.,-n+4.),Vector3(-1.,-.4,-.5),Color("9bcbe6"),9.,31.)
	signs.append([Vector3(x-6.8,15.98,-n),Color("f1723e"),1.04])

func _headlands() -> void:
	for end:float in [-57.,chart.end+51.]:
		var side:float=1. if end>0. else -1.
		var center:=chart.point(end)
		for i in range(-2,3):
			var p:=Vector3(center.x+i*41.,0.,-end-side*12.)
			sea.shape("shelf_a",p,i*.09,Vector3(1.51,.94,1.28),"shelf")
			p.z-=141.*side
			_local("fiord_basin" if i%2==0 else "fiord_massif",p,i*.62,Vector3(1.46,1.37,1.3),"moraine",false)
	# The faces below the solid aprons describe the same two transverse stops
	# the waterjet simulator uses when the skipper reverses into the quay.
	for end:float in [Chart.ENTRY,chart.end+34.]:
		var sign_n:=1. if end>0. else -1.
		var center:=chart.point(end)
		for i in range(-5,6):
			var p:=Vector3(center.x+i*16.,1.67,-end-sign_n*8.)
			lib.model("station_deck",p)
			_box(p-Vector3.UP*2.889,Vector3(15.986,3.27,15.983),"foot",Color("263941"))
			lib.model("pile_frame_far",p+Vector3(0.,-9.35,sign_n*1.25),0.,Vector3.ONE,false)

func _box(p:Vector3,size:Vector3,key:String,col:Color,yaw:=0.,glow:=0.) -> void:
	lib.prism(Transform3D(Basis(Vector3.UP,yaw),p),size,lib.material("kestrel_"+key,col,.41,.48,glow))

func _deck(x:float,n:float,y:float,building:="",yaw:=0.,stack:=1) -> void:
	for i in stack:
		lib.model("pile_frame" if i==0 else "pile_frame_far",Vector3(x,y-9.351-i*8.,-n))
	lib.model("station_deck",Vector3(x,y,-n))
	if building!="":lib.model(building,Vector3(x,y,-n),yaw)

func _portside(upper:float,start:float,side:float,run:int) -> void:
	var x:=upper+side*8.
	var h:=1.38
	var yaw:=-side*PI*.5
	for i in range(-run,run+1):
		var n:=start+i*16.
		_deck(x,n,h)
		_box(Vector3(x,-1.41,-n),Vector3(15.996,2.86,15.988),"foot",Color("263941"))
		for k in [-6.,-2.,2.,6.]:
			var station:=Vector3(upper,h,-n+k)
			lib.model("tire_fender",station,yaw)
			lib.model("mooring_bitts",station+Vector3(side*.84,0.,-.68),yaw)
			if absf(k)==6.:
				_box(station+Vector3(side*.15,.008,0.),Vector3(.27,.02,3.92),"edge",Color("ff9a34"))
			if i==0 and k==2.:lib.model("boarding_ladder",station,yaw)
		if i!=0:lib.model("railing",Vector3(upper+side*.52,h,-n),yaw)
		if i%2==0:
			lib.model("searchlight",Vector3(x,h,-n-3.43),yaw)
			_light(Vector3(x,h+8.34,-n-3.4),Vector3(-side,-.56,.01),Color("ede0ba"),19.,47.)
		if absi(i)==run:
			for j in 2:lib.model("railing",Vector3(x+side*(j*4.-1.4),h,-n-7.78*signf(i)))
		_deck(239.89 if start==2160. and i==0 else x+side*16.,n,h+8.,"" if ((start==0. and i==-1) or (start==chart.end and i==1) or (start==2160. and i==0)) else ("station_hab" if i%2==0 else "ore_works"),yaw,2)
		for j in [-1.,1.]:
			lib.model("x_brace",Vector3(x+side*12.,h,-n+j*3.5))
			_box(Vector3(x+side*8.,h+7.06,-n+j*5.69),Vector3(.21,.167,2.518),"bar",Color("ffe1ac"),0.,2.18)
	# Bold pier paint and two motionless green leading lights.
	for k in [-11.,11.]:
		var p:=Vector3(upper+side*.7,h,-start-k)
		_box(p+Vector3.UP*1.043,Vector3(.16,2.086,.16),"stanchion",Color("efa947"))
		_box(p+Vector3.UP*2.16,Vector3(.217,.289,.22),"pile",Color("36ffc8"),0.,6.)
		signs.append([p+Vector3.UP*2.13,Color("4effb6"),.64])
	stations.append(Vector3(x,1.2,-start))

func _docks() -> void:
	var end:=chart.end
	var x:=chart.berth.x
	_portside(-7.,0.,-1.,1)
	_portside(x+6.5,end,1.,1)
	_deck(-13.,37.,12.,"station_bridge",PI*.5,2)
	_deck(-30.,37.,12.,"tower_relay",0.,2)
	lib.model("yard_crane",Vector3(-25.4,9.38,16.),-.081)
	lib.model("station_bridge",Vector3(0.,1.67,49.))
	lib.model("work_rib",Vector3(-4.87,.01,16.))
	_deck(x+17.5,end-32.,12.7,"station_bridge",-PI*.5,2)
	_deck(x+33.5,end-32.,12.7,"tower_relay",0.,2)
	_deck(x+17.5,end+41.,17.,"ore_works",PI,3)
	lib.model("station_hab",Vector3(x-13.,1.67,-end-42.))
	lib.model("yard_crane",Vector3(x+24.32,9.38,-end-16.),PI+.043)
	lib.model("tower_relay",Vector3(x+7.,1.67,-end-44.))
	if not lee:
		_portside(227.,2160.,1.,1)
		lib.model("yard_crane",Vector3(239.89,9.38,-2160.),PI)
		_deck(248.,2110.,12.76,"station_bridge",-PI*.5,2)
		_deck(264.,2110.,12.76,"tower_relay",0.,2)
		_deck(248.,2126.,12.76,"ore_works",0.,2)
	else:
		_gantry(x,end+16.,57.,29.8,true)
		for side in [-1.,1.]:
			for k in 4:
				lib.model("tower_truss",Vector3(x+side*12.,k*8.+1.65,-end-42.))
			lib.model("station_deck",Vector3(x+side*12.,35.,-end-42.))
		_deck(x-32.,end+12.,10.4,"tower_relay",0.,2)
		_deck(x-32.,end-4.,10.4,"station_hab",0.,2)

func _gantry(x:float,n:float,width:float,height:float,lift:=false) -> void:
	var mat:=lib.material("kestrel_order",Color("354553"),.6,.48)
	var scale_y:=height/32.
	for s in [-1.,1.]:
		for k in range(5):
			lib.model("tower_truss",Vector3(x+width*.5*s,(k-1)*8.*scale_y,-n),0.,Vector3(1.7,scale_y,1.75))
		_deck(x+width*.5*s,n,height+1.34,"tower_relay_far",0.,4)
		_light(Vector3(x+s*width*.421,height-2.11,-n),Vector3(-s,-.87,.14),Color("b8dbde"),34.,93.)
	var span:=ceili(width/8.)
	var box:=width/span
	for s in [-1.,1.]:
		for i in span:
			var pos:=Vector3(x-width*.5+box*(i+.5),height,-n+s*2.7)
			lib.model("x_brace",pos,0.,Vector3(box/8.,.98,1.))
			lib.model("railing",pos+Vector3.UP*4.,0.,Vector3(box*.25,1.,1.))
		lib.prism(Transform3D(Basis.IDENTITY,Vector3(x,height-1.93,-n+s*2.7)),Vector3(width,2.,.81),mat)
		if lift:
			for i in range(-1,2):
				_box(Vector3(x+i*14.,height-2.99,-n+s*2.71),Vector3(9.,.129,.91),"bar",Color("ffe1ac"),0.,2.18)
	for j in 3:
		var p:=Vector3(x+(j-1)*8.,height+4.3,-n)
		lib.model("station_hab" if j==1 else "ore_works_far",p,PI,Vector3(.67,.81,.72))
	_box(Vector3(x,height+4.,-n),Vector3(width,.6,6.3),"span",Color("536371"))
	_box(Vector3(x,height-1.,-n),Vector3(width,.7,5.47),"support",Color("ed9142"))

func _beacons() -> void:
	var stops:Array=[127.,492.,865.,1497.,1926.,2467.,2998.,3223.] if not lee else [236.,479.,952.,1511.,1924.,2242.,2494.,2987.,3414.,3746.]
	for i in stops.size():
		var n:float=stops[i]
		var side:=1. if (i%2==0)!=lee else -1.
		var band:=chart.section(n)
		var x:float=(band.z if side>0. else band.y)+side*11.1
		var y:=15.21 if i%2==0 else 23.26
		var yaw:=-side*PI*.5
		_deck(x,n,y,"tower_relay",yaw,3)
		_light(Vector3(x-side*6.,y+.77,-n),Vector3(-side,-.42,.55),Color("fea054"),17.,76.)
		signs.append([Vector3(x,y+25.18,-n),Color("ff3823"),1.32])
		towers.append(Vector3(x,y,-n))
		if i%3!=1:
			_deck(x+side*16.,n,y,"station_bridge_far" if i%2==0 else "ore_works",yaw,3)
			_deck(x,n+16.,y,"yard_crane_far",.17 if side<0 else PI+.23,3)
			_deck(x+side*16.,n+16.,y,"station_hab",yaw,3)
	if lee:
		var site:=chart.section(2033.)
		_gantry(site.x,2033.,204.,16.9)
	else:
		var site:=chart.section(1733.)
		_gantry(site.x,1733.,152.,18.3)

func _light(p:Vector3,d:Vector3,c:Color,e:float,reach:float) -> void:
	var lamp:=SpotLight3D.new()
	lamp.position=p
	lamp.basis=Basis.looking_at(d.normalized())
	lamp.light_color=c
	lamp.light_energy=e
	lamp.light_specular=.57
	lamp.spot_angle=23.
	lamp.spot_range=reach
	lamp.spot_attenuation=1.12
	lamp.spot_angle_attenuation=2.11
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=139.
	lamp.distance_fade_length=52.
	lamp.light_volumetric_fog_energy=1.47
	add_child(lamp)
	cones.append(lamp)
