extends "res://travel/trench/fixtures.gd"
## Operable H42 worksites, dropped hardware, damaged nets and B6.
const Mission=preload("res://travel/trench/main.gd")
const Chart=preload("res://travel/trench/chart.gd")
const Vehicle=preload("res://assets/machines/twin_rov.gd")
const Head=preload("res://travel/trench/head.gd")
const Line=preload("res://assets/machines/umbilical.gd")
const Bell=preload("res://assets/machines/transfer.gd")
const Cast=preload("res://assets/machines/cast.gd")
const Weave=preload("res://travel/trench/net.gdshader")
const BASE:=Vector3(.0,.0,1.407)
const LINE_GAP:=.427
const RIDGE:=Vector3(.11,.248,1.488)
var trip:Mission
var chart:Chart
var h42:Vehicle
var bell:Bell
var socket:Vehicle
var divers:Array=[]
var cargo
var cable_starts:Array=[]
var service:Array=[]
var cuts:Array=[]
var cargo_kind:=""
var cage_label:=0
var tier:=2
var cable_frame:=Vector3.INF
var tether:MultiMeshInstance3D
var power_route:Array=[]
var stretch:StandardMaterial3D
var amber:StandardMaterial3D
var lightgold:StandardMaterial3D
var paint:StandardMaterial3D
var steel:StandardMaterial3D
var rubber:StandardMaterial3D
var framepaint:StandardMaterial3D
var black:StandardMaterial3D
var gray:StandardMaterial3D
var dark:StandardMaterial3D
var rust:StandardMaterial3D
var hazard:StandardMaterial3D

func build(t:Mission,h:Vehicle)->void:
	trip=t
	chart=t.chart
	h42=h
	storage=t.depot
	amber=finish("d48929",.355,.547)
	lightgold=finish("ff9a34",.172,.414,2.078)
	paint=finish("c34d1d",.217,.576)
	steel=finish("657375",.692,.576)
	rubber=finish("1b2325",.092,.838)
	framepaint=finish("3d5259",.371,.59)
	black=finish("202b30",.427,.65)
	gray=finish("b8b5a7",.337,.581)
	dark=finish("344146",.723,.58)
	rust=finish("824324",.546,.633)
	hazard=finish("edd034",.459,.606)
	if chart.id=="suture":
		cargo_kind="power_coupler"
		cage_label=2
	elif chart.id=="crown":
		cargo_kind="latch_body"
		cage_label=3
	else:cargo_kind="recovery"
	if chart.handoff>=0:
		cargo=Vehicle.new() if cargo_kind=="recovery" else Head.new()
		add_child(cargo)
		cargo.setup(cargo_kind)
	if chart.id=="suture":_umbilical()
	for d in chart.stations:
		if d.bench in ["net","lead","frame","tow","lock"]:_worksite(d)
	if chart.bell.is_finite():_bell()

func configure(q:int)->void:
	tier=q

func _mechanism(parent:Node3D,key:String,position0:Vector3=Vector3.ZERO)->Head:
	var rig:=Head.new()
	parent.add_child(rig)
	rig.setup(key)
	rig.position=position0
	return rig

func _worksite(d:Dictionary)->void:
	var origin:=empty(self,d.p,Basis(U,d.yaw))
	origin.name="Station%02d"%int(d.i)
	restrict(origin,d.p,55.)
	var work:={"d":d,"node":origin}
	match d.bench:
		"net":
			_net(origin,d)
			return
		"frame":
			work.tool=_mechanism(origin,"store_cage",BASE)
			if cargo_kind!="recovery":work.tool.set_livery(Color("d94119" if cargo_kind=="power_coupler" else "ca9021"))
		"lock":
			work.tool=_mechanism(origin,"switchgear",BASE)
			if d.k in ["valve","release"]:work.tool.set_livery(Color("d6421c"))
			if d.visual=="gate":work.gate=_gate(origin)
		"tow":
			work.tool=_mechanism(origin,"fairlead",BASE)
		"lead":
			work.tool=_mechanism(origin,"pair_fixture",BASE)
			work.pipes=[]
			work.clamps=[]
			for i in 2:
				var side:=1. if i==0 else -1.
				var p:=BASE+R*(LINE_GAP*side)
				var line:=Line.new()
				origin.add_child(line)
				line.setup("hose" if i==0 else "cable")
				line.position=p+U*.129
				line.set_span(Vector3(-.334,.047,.0),Vector3(.334,.047,.0))
				line.pose("idle",.0,.0,.0,Vehicle.line_settings())
				var clip:=Vehicle.new()
				origin.add_child(clip)
				clip.setup("line_clamp")
				clip.position=p
				if i==1:clip.set_livery(Color("34434b"))
				work.pipes.append(line)
				work.clamps.append(clip)
	_support(origin,d)
	work.lamp=light(origin,BASE+Vector3(-.53,.716,-.397),"ef913a",1.051,3.27,d.i)
	light(origin,BASE+Vector3(.543,.637,-.318),"84bfd6",.277,2.84)
	service.append(work)

func _support(parent:Node3D,d:Dictionary)->void:
	var depth:float=BASE.z
	var breadth:=.738 if d.bench=="tow" else .891 if d.bench=="frame" else 1.039 if d.bench=="lead" else .897
	var feet:=[]
	var stripes:=[]
	var bars:=[]
	var details:=[]
	var top:=BASE-U*.619
	var low:=.0
	for s:float in [-1.,1.]:
		var mark:=top+R*breadth*s
		var position0:=parent.transform*mark
		var l:=maxf(.213,d.p.y-.603-chart.bed(position0.x,position0.z)+.138)
		low=maxf(low,l)
		var end:=mark-U*l
		feet.append(rod_frame(end,mark,.097))
		ball(parent,mark,Vector3(.102,.11,.104),dark)
		tube(parent,end,end+U*.28,.16,framepaint)
		tube(parent,end+U*.093,end+U*.146,.216,steel)
		for j in range(ceili(l/2.)):
			var pt:=mark-U*(2.*j+.171)
			stripes.append(rod_frame(pt,pt+U*.134,.111))
			details.append(rod_frame(pt+F*.072,pt-U*1.161+F*.072,.038))
		for j in range(floori(l/2.)):
			var u:=mark-U*(2.*j+.057)
			var v:=u-U*1.93-R*(s*breadth*2.)
			bars.append(rod_frame(u,v,.043))
		var post:=BASE+R*(breadth+.18)*s+F*.751
		tube(parent,post-U*(l+.721),post+U*1.007,.076,framepaint)
		tube(parent,post+U*.71,post+U*1.072,.081,amber)
		tube(parent,post+U*.84,post+U*.938,.083,lightgold)
		conduit(parent,PackedVector3Array([BASE+Vector3(.36*s,-.23,.231),post-U*.324,post-U*1.56,post-U*minf(7.,l+.662)+F*.347]),.044,rubber,8,4)
	if feet.size():array(parent,tube_mesh(12),feet,steel)
	if stripes.size():array(parent,tube_mesh(9),stripes,amber)
	if details.size():array(parent,tube_mesh(7),details,rust)
	if bars.size():array(parent,tube_mesh(7),bars,dark)
	var spine:=BASE+F*.751
	tube(parent,spine-R*(breadth+.18)+U*.637,spine+R*(breadth+.18)+U*.637,.053,steel)
	var stack:=[]
	for i in range(-4,5):
		var p:=spine+R*i*.221+U*.637
		stack.append(rod_frame(p-R*.067,p+R*.067,.059))
	array(parent,tube_mesh(9),stack,amber)
	if d.bench=="tow":
		model(parent,"tower_truss",Transform3D(Basis.IDENTITY,spine+F*2.37-U*low),false)
		for i in range(1,ceili((low-7.1)/8.)):
			model(parent,"tower_truss",Transform3D(Basis.IDENTITY,spine+F*2.37-U*(low-i*8.)),false)

func _gate(origin:Node3D)->Node3D:
	var gate:=empty(origin,Vector3(.0,2.816,2.63))
	for i in 4:
		for k in 2:
			var offset:=Vector3(-2.+4.*k,-2.94+i*2.,.0)
			model(gate,"floor_grate",Transform3D(Basis(R,PI*.5).scaled_local(Vector3(1.,1.,.5)),offset),false)
	for side:float in [-1.,1.]:
		for j in range(-2,3):
			model(gate,"beam",Transform3D(Basis.IDENTITY,Vector3(2.*side,1.71*j,-.086)),false)
		model(origin,"tower_truss",Transform3D(Basis.IDENTITY,Vector3(6.11*side,-1.03,2.671)),true)
		for i in 6:
			var p:=Vector3(3.94*side,i*1.34-4.36,-.193)
			tube(gate,p,p+U*.67,.108,amber)
		light(gate,Vector3(side*3.66,.0,-.741),"cc783a",3.21,4.836)
	return gate

func _bell()->void:
	bell=Bell.new()
	add_child(bell)
	bell.setup()
	bell.position=chart.bell
	bell.pose("closed",.0,.0,.0,{"hatch":.0,"light":.34,"emergency":true})
	bell.set_pressure(4.6,.336)
	bell.set_lights(.58,true)
	socket=Vehicle.new()
	bell.add_child(socket)
	socket.setup("wetmate")
	socket.transform=Vehicle.port_on_bell()
	for index in range(1,7):
		var actor:=Cast.new()
		bell.add_child(actor)
		actor.setup("%02d"%index)
		bell.pose_passenger(actor,index,"sit",.0,.0)
		divers.append(actor)
	light(bell,Vector3(-.71,1.97,-2.083),"ef782c",.511,2.91,1.3)
	light(bell,Vector3(1.21,1.03,-1.691),"96ceea",.491,3.329)
	tube(bell,U*4.421,U*24.2,.047,steel)
	var chain:=[]
	for i in 15:
		var z:=4.71+i*1.19
		chain.append(rod_frame(U*z,U*(z+.19),.059))
	array(bell,tube_mesh(9),chain,amber)
	for side:float in [-1.,1.]:
		var off:=Vector3(side,.0,.0)
		var cable:=[Vector3(.995*side,1.064,-1.28),Vector3(1.364*side,.658,-1.85),
			Vector3(1.74*side,.275,-2.11),Vector3(2.81*side,.147,-3.21),Vector3(4.37*side,.113,-5.18),
			Vector3(6.38*side,.63,-8.67),Vector3(6.913*side,1.012,-12.951)]
		conduit(bell,PackedVector3Array(cable),.048,paint if side>0 else rubber,12,5)


func _fabric(side:float,width:float,metal:bool)->ArrayMesh:
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var normals:=PackedVector3Array()
	var n:=22
	var count:=31
	for j in count:
		var v:=float(j)/(count-1)
		var y:=lerpf(-3.32,3.964,v)
		for i in n:
			var u:=float(i)/(n-1)
			var tear:=.677*(1.-smoothstep(.23,1.42,absf(y)))+.092*sin(y*3.7+side)
			var x:float=side*lerpf(tear,width,u)
			var k:=j*n+i
			var z:=.159+.127*sin(x*4.61+y*1.383)+.134*cos(y*3.2+x*.71)*cos(x*8.383+y*1.6)
			var sag:=sin(PI*u)*(.272+.191*cos(y))
			pos.append(Vector3(x,y-sag,z*(.72 if metal else 1.139)))
			uv.append(Vector2(u,y))
			normals.append(Vector3.FORWARD)
			if i<n-1 and j<count-1:
				indices.append(k);indices.append(k+n);indices.append(k+1)
				indices.append(k+1);indices.append(k+n);indices.append(k+n+1)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=pos
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func _net(parent:Node3D,d:Dictionary)->void:
	var location:=Vehicle.CUT_LOCATION
	var metal:bool=d.line=="steel"
	var cable:=Line.new()
	parent.add_child(cable)
	cable.setup("cable")
	cable.transform=Vehicle.line_transform()
	var width:=5.37
	var net:=empty(parent,location)
	var items:=[]
	var black:=finish("353526",.119,.792)
	for side:float in [-1.,1.]:
		var mat:=ShaderMaterial.new()
		mat.shader=Weave
		mat.set_shader_parameter("side",side)
		mat.set_shader_parameter("thread",Color("736b5e" if metal else "887042" if trip.id=="roadstead" else "5f706a"))
		mat.set_shader_parameter("gauge",.067 if metal else .083)
		var fabric:=part(net,_fabric(side,width,metal),Transform3D.IDENTITY,mat,true)
		fabric.extra_cull_margin=1.41
		fabric.visibility_range_end=35.
		var post:=Vector3(side*width,.0,.301)
		var h:=maxf(4.,parent.position.y-chart.bed(parent.position.x,parent.position.z)+1.5)
		tube(net,post-U*h,post+U*4.138,.143,steel)
		tube(net,post+U*3.872,post+U*4.09,.168,amber)
		tube(net,post+U*3.974,post+U*4.016,.169,lightgold)
		for i in range(-4,5):tube(net,post+U*(i*.873),post+U*(i*.873+.14),.157,rust)
		var edges:=[]
		for j in 2:
			var start:=post+U*(3.979 if j==0 else -3.307)
			var target:=Vector3(.07*side,start.y,.227)
			var mid:=start.lerp(target,.5)-U*.36
			conduit(net,PackedVector3Array([start,mid,target]),.028,black,7,6)
			for i in range(7):
				var t:=i/7.
				var p:=start.lerp(target,t)-U*.32*sin(PI*t)
				ball(net,p,Vector3(.113,.077,.077),paint if j==0 and i%2==0 else gray if j==0 else dark)
		var jaw:=Vector3(side*.715,.0,.0)
		conduit(net,PackedVector3Array([jaw,Vector3(side*1.52,-.044,.159),post]),.027,jacket_mat(),8,5)
		var origin:=empty(net,jaw)
		for i in range(3):
			tube(origin,R*side*(.166*i+.027),R*side*(.166*i+.123),.036,amber)
		tube(origin,-R*.023,R*.046,.044,framepaint)
		for v in [-1.,1.]:
			var u:=R*side*.083
			var cap:=Vector3(side*.117,v*2.613,.271)
			var path:=PackedVector3Array([u,u+Vector3(.094*side,.481*v,.12),Vector3(-.316*side,1.44*v,.163),cap-u*4.])
			edges.append(conduit(origin,path,.017,black,7,5))
		items.append([fabric,mat,side,origin])
		light(net,Vector3(side*2.39,1.611,-.52),"e68e47",1.151,3.911)
	cuts.append([d,cable,items])

func jacket_mat()->StandardMaterial3D:
	return finish("353328",.11,.681)

func _umbilical()->void:
	# The payout segment and secured loops share the same catenary construction.
	var mat:=finish("dd7825",.296,.473)
	var n:=44
	tether=array(self,tube_mesh(7),_loops(Vector3.ZERO,F*.1,0.,n),mat,83.)
	tether.extra_cull_margin=25.1
	stretch=mat
	for step in chart.stations:
		if step.k=="collect":
			cable_starts.append(Vector3(step.p)+Basis(U,step.yaw)*Vector3(.327,-.097,1.679))
		if step.k=="clip":cable_starts.append(Vector3(step.p)+Basis(U,step.yaw)*RIDGE)
		if step.k=="unload":cable_starts.append(Vector3(step.p)+Basis(U,step.yaw)*Vector3(.165,.083,1.565))
	for i in range(cable_starts.size()-1):
		var a:Vector3=cable_starts[i]
		var b:Vector3=cable_starts[i+1]
		var span:=a.distance_to(b)
		var catenary:=array(self,tube_mesh(8),_loops(a,b,minf(5.71,span*.067),44),mat,84.)
		power_route.append(catenary)

func _loops(a:Vector3,b:Vector3,sag:float,n:int)->Array:
	var links:=[]
	var last:=a
	for i in range(1,n+1):
		var u:=float(i)/n
		var curve:=sin(u*PI)
		var p:=a.lerp(b,u)-U*sag*curve
		p.y=maxf(p.y,chart.bed(p.x,p.z)+.118)
		var dir:=last.direction_to(p)
		if dir.length_squared()<.1:p+=F*.003
		links.append(rod_frame(last-dir*.007,p+dir*.007,.029))
		last=p
	return links

func _towline(p:float)->void:
	if not tether:return
	var held:bool=trip.holding or (trip.goal.k=="collect" and p>=Mission.GRAB_WHEN)
	tether.visible=held
	for i in power_route.size():
		power_route[i].visible=i<trip.secured or trip.cursor>chart.discharge or (trip.cursor==chart.discharge and p>=.469)
	if not held:return
	var launch:Vector3=cable_starts[trip.secured]
	var pin:Vector3=cargo.transform*Vector3(.0,.07,.162)
	var slack:=minf(5.71,pin.distance_to(launch)*.076)*(1.-trip.sub.strain*.877)
	var links:=_loops(launch,pin,slack,tether.multimesh.instance_count)
	for i in links.size():tether.multimesh.set_instance_transform(i,links[i])

func _stands(stamp:float,p:float)->void:
	for work in service:
		var d:Dictionary=work.d
		var node:Node3D=work.node
		if not node.visible:continue
		var finished:bool=trip.cursor>d.i or trip.finished
		var current:bool=trip.cursor==d.i
		var act:bool=current and trip.mode==Mission.WORK
		var t:=1. if finished else p if act else .0
		var opts:={"secured":finished,"power":.46 if not current else .84}
		match d.bench:
			"frame":
				opts.label=cage_label
				opts.open=smoothstep(.112,.428,t) if d.k=="collect" else 1.-smoothstep(.617,.973,t)
			"lock":
				opts.mark=d.target
				opts.dial=d.target if finished else trip.dial if current else .0
				if d.k=="release":opts.dial=-.773*smoothstep(.23,.637,t)
				if work.has("gate"):work.gate.position.y=2.816+8.17*smoothstep(.141,.994,t)
			"tow":
				opts.close=smoothstep(.229,.728,t)
				opts.wheel=stamp*.342 if finished else 3.738*t
			"lead":
				for i in 2:
					var matched:bool=i==d.valid
					var flag:=smoothstep(.218,.782,t) if matched else 1.
					work.clamps[i].pose("close",flag,.0,stamp,{"power":1. if current and trip.selected==i else .277})
		work.tool.pose("idle",t,.0,stamp,opts)
		work.lamp.light_color=Color("68d2ae" if finished else "ed9135")
	for site in cuts:
		var d:Dictionary=site[0]
		if not site[1].get_parent().visible:continue
		var act:bool=trip.cursor==d.i and trip.mode==Mission.WORK
		var t:=p if act else 1.+clampf((stamp-trip.passes[d.i])/Vehicle.DURATIONS.cut,.0,.27) if trip.cursor>d.i else .0
		var opening:=smoothstep(.71,1.08,t)
		site[1].pose("cut",Vehicle.cut_progress(t),.0,stamp,Vehicle.line_settings())
		for element in site[2]:
			element[1].set_shader_parameter("stream_time",stamp)
			element[1].set_shader_parameter("open_fraction",opening)
			element[3].position.x=element[2]*(.715+opening*2.41)

func _ship(stamp:float,p:float)->void:
	if not bell:return
	var gap:=h42.position.distance_to(chart.bell)
	var docked:bool=trip.goal.keep or trip.finished
	var dock:bool=trip.goal.k=="port" and trip.mode==Mission.WORK
	bell.visible=gap<52.
	if not bell.visible:return
	var lit:=trip.lamp and chart.id=="umbilical" and gap<15.
	bell.pose("closed",.0,.0,stamp,{"hatch":.0,"light":.43,"emergency":not docked})
	bell.set_lights(.87 if docked else .57,not docked)
	socket.pose("docked" if docked else "dock" if dock else "idle",p if dock else .0,.0,stamp)
	for i in divers.size():
		var actor:Node3D=divers[i]
		var show:bool=gap<14. if tier>0 else gap<7.4
		actor.visible=show
		if show:bell.pose_passenger(actor,i+1,"sit",.0,stamp,{"seat_style":i+1,"look":(-.21 if lit else .11)})

func _cargo(stamp:float,p:float)->void:
	if not cargo:return
	var start:Dictionary=chart.stations[chart.handoff]
	var end:Dictionary=chart.stations[chart.discharge]
	var key:String=trip.goal.k
	var grabbed:bool=trip.cursor>chart.handoff or (key=="collect" and p>=Mission.GRAB_WHEN and trip.mode==Mission.WORK)
	var placed:bool=trip.cursor>chart.discharge or (key=="unload" and p>=.378 and trip.mode==Mission.WORK)
	var at:Dictionary=end if placed else start
	var static_tf:=Transform3D(Basis(U,at.yaw),at.p)*Vehicle.pickup_transform()
	var moving:=grabbed and not placed
	cargo.transform=h42.transform*h42.payload_transform() if moving else static_tf
	var state:="carry" if moving else "idle"
	if trip.mode==Mission.WORK and key in ["collect","unload"]:state=trip.goal.action
	cargo.pose(state,p,.0,stamp)
	cargo.visible=cargo.position.distance_to(h42.position)<43.

func sample(stamp:float,p:float)->void:
	cull(h42.position,tier)
	sample_lights(stamp,h42.position)
	_stands(stamp,p)
	_cargo(stamp,p)
	_towline(p)
	_ship(stamp,p)


func overrides(phase:float)->Dictionary:
	if trip.mode<Mission.TOOLS:return {}
	var d:=trip.goal
	var act:=trip.mode==Mission.WORK
	var t:=phase if act else .0
	var ret:={}
	match d.k:
		"pair":
			var i:=trip.selected
			var side:=1. if i==0 else -1.
			var tool:="left_" if i==0 else "right_"
			var lever:=smoothstep(.21,.627,t)
			var withdraw:=smoothstep(.721,.99,t)
			var gauntlet:=Vector3(side*.251,.187,1.19)
			var goal:=BASE+Vector3(side*LINE_GAP,.31-.146*lever,-.106-.103*(1.-smoothstep(.0,.21,t)))
			ret[tool+"target"]=goal.lerp(gauntlet,withdraw)
			ret[tool+"roll"]=side*.817
			ret[tool+"gap"]=.114-.069*sin(PI*t)
			ret[tool+"pitch"]=-.045-.193*lever
		"release","valve","tune":
			var theta:float=-.773*smoothstep(.23,.637,t) if d.k=="release" else trip.dial
			var grip:=BASE+Head.wheel(theta)
			var free:=Vector3(-.261,.183,1.142)
			ret.right_target=grip.lerp(free,smoothstep(.573,.99,t))
			ret.right_gap=.048+.073*smoothstep(.362,.699,t)
			ret.right_pitch=.0
			ret.right_roll=clampf(theta,-1.19,1.19)
		"clip":
			ret.left_target=Vector3(.182,.357,1.338)
			ret.left_gap=.046
			ret.left_pitch=.0
			ret.right_target=(BASE+Head.GATE_PIN).lerp(Vector3(-.251,.187,1.198),smoothstep(.623,.99,t))
			ret.right_gap=.04+.061*smoothstep(.467,.831,t)
			ret.right_pitch=.0
			ret.right_roll=.741*(1.-smoothstep(.229,.728,t))
	return ret



