extends "res://travel/trench/fixtures.gd"
const Map=preload("res://travel/trench/chart.gd")
var trip
var chart:Map
var antennas:Array=[]
var cutters:Array=[]
var cranes:Array=[]
var marker_tools:Array=[]
var blinks:Array=[]
var cables:Array=[]
var guides:Array=[]
var tier:=2
var steel:StandardMaterial3D
var rust:StandardMaterial3D
var jacket:StandardMaterial3D
var enamel:StandardMaterial3D
var amber:StandardMaterial3D
var pale:StandardMaterial3D
var sand:StandardMaterial3D
var red:StandardMaterial3D
var foam:StandardMaterial3D

func build(t)->void:
	trip=t
	chart=t.chart
	storage=t.depot
	steel=finish("727a77",.815,.436)
	rust=finish("865038",.429,.723)
	jacket=finish("292f32",.113,.647)
	enamel=finish("d16e21",.323,.57)
	amber=finish("ffa337",.172,.517,2.38)
	pale=finish("8ce2f4",.122,.311,1.8)
	red=finish("dc3013",.129,.327,2.41)
	sand=finish("dba742",.14,.713)
	foam=finish("94b6bb",.032,.62)
	_structural()
	_doors()
	_leads()
	_markers()
	_works()

func _structural()->void:
	for item in chart.dressing:
		var node:=model(self,item.key,item.tf)
		restrict(node,item.tf.origin,79.)
	for d in chart.stations:
		if d.bench=="mast":
			var dish:=model(self,"sounding_array",Transform3D(Basis(U,d.yaw),d.pivot))
			var beacon:=light(dish,Vector3(.0,1.379,.0),"ff893b",1.22,3.63,d.i)
			antennas.append([dish,d,beacon])
			light(dish,Vector3(.0,.39,-1.53),"9ae0fa",.71,3.79)
			var base:Vector3=d.pivot-U*7.642
			var side:Vector3=Basis(U,d.yaw).x
			model(self,"bottom_cable",Transform3D(Basis(U,d.yaw+PI*.5),base+side*5.24),false)
			light(self,base+U*1.07+side*1.36,"69afea",.84,4.32)
	for ring:Array in chart.structures:
		var core:=empty(self,ring[1],Basis(U,ring[2]))
		restrict(core,ring[1],55.)
		if ring[0]=="wreck_breach":
			for side:float in [-1.,1.]:
				light(core,Vector3(side*2.446,.22,side*5.61),"77cbee",2.071,5.9)
				light(core,Vector3(-side*2.51,.41,side*5.57),"ef7934",1.137,4.2)
				for i in [-1.,1.]:
					var a:=Vector3(side*2.813,.49,i*5.586)
					tube(core,a-U*.125,a+U*.125,.077,pale)
			light(core,Vector3(-1.68,-.47,.39),"f45628",2.23,3.973,1.12)
			var cable:=[Vector3(-2.33,1.924,-7.17),Vector3(-2.62,.51,-3.89),Vector3(-2.71,.116,.1),Vector3(-2.61,1.425,5.91),Vector3(-2.34,2.05,7.11)]
			conduit(core,PackedVector3Array(cable),.041,jacket,8,4)
			for i in 14:
				var bolt:=Vector3(-2.47,-.91,-6.5+i)
				tube(core,bolt,bolt+F*.313,.034,amber,6)
		else:
			for end:float in [-1.,1.]:
				for side:float in [-1.,1.]:
					var p:=Vector3(side*2.69,-.04,end*5.74)
					light(core,p,"ffaa51",1.64,4.1,side+2.)
					tube(core,p-U*.089,p+U*.089,.078,amber)
			light(core,Vector3(.0,1.4,.0),"78d4fc",1.97,5.29)

func _doors()->void:
	for i in chart.drills.size():
		var d:Array=chart.drills[i]
		var auger:=model(self,"drill_auger",Transform3D(Basis(U,d[1]),d[0]))
		cutters.append([auger,d])
		restrict(auger,d[0],68.)
		var ta:=empty(self,d[0],Basis(U,d[1]))
		for side:float in [-1.,1.]:
			var pos:=Vector3(side*1.937,-2.713,1.47)
			light(ta,pos,"ff5728",2.31,5.22,float(i)+side+2.)
			tube(ta,pos-U*.137,pos+U*.137,.086,red)
	for d in chart.overhead:
		var top:Vector3=d[0]+U*15.8
		var parent:=empty(self,top)
		model(parent,"hoist_frame",Transform3D.IDENTITY)
		model(parent,"hoist_wrap",Transform3D(Basis.IDENTITY,-U*1.621))
		var wheel:=model(parent,"hoist_sheave",Transform3D(Basis.IDENTITY,-U*1.621))
		for j in range(-4,5):
			model(parent,"beam",Transform3D(Basis.IDENTITY,Vector3(4.*j,.26,.0)),false)
		var hook:=model(self,"winch_hook",Transform3D(Basis.IDENTITY,d[0]))
		var line:=model(self,"winch_rope",Transform3D.IDENTITY)
		var cap:=Vector3(.0,-.073,.0)
		tube(hook,cap,cap-U*.121,.078,red)
		light(hook,cap-U*.4,"fb7833",1.29,3.91,.1)
		cranes.append([hook,line,wheel,top-U*1.621+F*.78,d])
	if chart.id=="belly":
		for p in [Vector3(-7.,-10.,53.),Vector3(-25.,-8.,84.),Vector3(-23.,-5.,147.),Vector3(9.,-14.,184.),Vector3(8.,-23.,259.)]:
			for k in range(-1,2):
				model(self,"wreck_chain",Transform3D(Basis.IDENTITY,p+U*4.*k),false)

func _leads()->void:
	var sleeve:=finish("ffffff",.29,.61)
	var painted:=sleeve.duplicate() as StandardMaterial3D
	painted.vertex_color_use_as_albedo=true
	var connected:Vector3=Vector3.INF
	if chart.id=="suture":return
	for i in chart.leads.size():
		var path:PackedVector3Array=chart.leads[i].duplicate()
		if path.size()<2:continue
		if connected.is_finite():path.insert(0,connected)
		connected=path[path.size()-1]
		if chart.id=="roadstead" and i<3:continue
		if chart.id=="umbilical" and i>6:continue
		var a:=catmull(path,4)
		for j in a.size():
			var p:Vector3=a[j]
			p.y=maxf(p.y,chart.bed(p.x,p.z)+.092)
			a[j]=p
		var radius:=.09 if chart.id=="belly" else .063
		conduit(self,a,radius,painted,9,1,true)
		var mate:=PackedVector3Array()
		var bands:=[]
		var stakes:=[]
		var lights:=[]
		var along:=.0
		var final:Vector3=a[0]
		for j in a.size():
			var p:Vector3=a[j]
			var u:Vector3=a[maxi(j-1,0)].direction_to(a[mini(j+1,a.size()-1)])
			if u.length_squared()<.1:u=F
			var side:=u.cross(U).normalized()
			var q:Vector3=p+side*(.242+.048*cos(.73*p.z))
			q.y=maxf(q.y,chart.bed(q.x,q.z)+.063)
			mate.append(q)
			along+=p.distance_to(final)
			final=p
			if along>3.9:
				along-=3.9
				bands.append(rod_frame(p-u*.083,p+u*.083,radius*1.187))
				stakes.append(rod_frame(p-side*.136-U*.021,q+side*.093-U*.021,.041))
				lights.append(rod_frame(q+U*.069-u*.04,q+U*.069+u*.04,.039))
		if bands.size()>0:
			array(self,tube_mesh(10),bands,sand,33.)
			array(self,tube_mesh(8),stakes,steel,20.)
			if chart.id in ["umbilical","belly"]:array(self,tube_mesh(7),lights,amber,31.)
		if chart.id in ["umbilical","belly"]:
			var row:=conduit(self,mate,.048,enamel if chart.id=="umbilical" else jacket,8,1)
			cables.append(row)
		guides.append([i,a])
	if chart.id=="umbilical":
		# Both service leads converge at the shelter. Black/yellow tags
		# continue around the shadowed port side without a work light.
		for lane in [-1.,1.]:
			var route:=PackedVector3Array([Vector3(-7.,-30.,248.),Vector3(5.*lane,-31.7,259.),Vector3(9.*lane+7.,-32.4,270.),Vector3(5.*lane+8.,-33.27,281.),chart.bell+Vector3(1.82*lane,.816,.0)])
			var spline:=catmull(route,31)
			conduit(self,spline,.054,painted,8,1,true)
			var plates:=[]
			var trim:=[]
			for k in range(4,spline.size()-2,7):
				var p:=spline[k]
				var next:=spline[k+1]
				var u:=p.direction_to(next)
				plates.append(rod_frame(p-u*.118,p+u*.118,.089))
				trim.append(rod_frame(p-u*.026,p+u*.026,.09))
			array(self,tube_mesh(10),plates,sand,31.)
			array(self,tube_mesh(10),trim,jacket,31.)

func _markers()->void:
	for data:Array in chart.markers:
		var p:Vector3=data[0]
		var k:String=data[2]
		if k=="arm":continue
		var parent:=empty(self,p)
		if k=="buoy":
			tube(parent,U*(chart.datum-p.y-1.22),-U*(p.y-chart.bed(p.x,p.z)),.029,jacket)
			for j in range(-1,3):
				model(parent,"wreck_chain",Transform3D(Basis.from_scale(Vector3.ONE*.551),U*(float(j)*2.204)),false)
		if k=="ice":
			tube(parent,-U*.17,U*3.7,.021,steel)
			model(parent,"rescue_buoy",Transform3D(Basis.IDENTITY,U*.37),false)
		if k=="wall":
			tube(parent,-U*.7,U*.143,.039,steel)
		if k in ["dark","lit"]:
			var len:=p.y-chart.bed(p.x,p.z)
			tube(parent,-U*len,U*.129,.042,jacket)
			for i in 5:tube(parent,U*(i*.114-.417),U*(i*.114-.361),.045,amber if i==4 else sand)
		if k!="lamp":
			ball(parent,Vector3.ZERO,Vector3(.143,.172,.143),steel)
			tube(parent,-U*.021,U*.041,.151,amber)
			ball(parent,Vector3(.0,.071,-.128),Vector3.ONE*.066,amber)
		light(parent,-F*.31+U*.12,"ff9845",1.79,3.218,data[1]*.87)
		restrict(parent,p,50.)
		marker_tools.append([parent,data])

func _works()->void:
	if chart.id=="crown":
		for k in range(4):
			var p:=Vector3(2.+k*.03,14.7+k*3.612,260.)
			var point:=Vector3(4.,26.,250.)
			model(self,"beam",Transform3D(Basis.IDENTITY,point+R*(k*4.-4.)))
	if chart.id=="roadstead":
		var depth:=chart.datum
		var side:=empty(self,Vector3(.0,depth-.09,.0))
		tube(side,Vector3(-1.67,.14,-.71),Vector3(-1.67,-3.2,-.71),.023,jacket)
		model(side,"work_rib",Transform3D(Basis(U,-.767),Vector3(-2.57,.0,-2.76)))

func configure(q:int)->void:
	tier=q

func sample(stamp:float,p:Vector3)->void:
	cull(p,tier)
	sample_lights(stamp,p)
	for entry in antennas:
		var node:Node3D=entry[0]
		var d:Dictionary=entry[1]
		var adjusted:bool=trip.cursor>d.i
		var active:bool=trip.cursor==d.i and trip.mode>=2
		var yaw:float=d.yaw+(d.target if adjusted else trip.dial if active else .0)
		node.rotation.y=yaw
		entry[2].light_color=Color("6ffaff" if adjusted else "ff9841")
	for item in cutters:
		var d:Array=item[1]
		var stop:float=trip.passes[d[2]] if d[2]>=0 else -1.
		var drive:float=stamp if stop<.0 else minf(stamp,stop)
		item[0].rotation.y=d[1]+drive*d[3]*2.84
		item[0].position.y=d[0].y+.052*(1.+sin(4.07*drive))
	for item in cranes:
		var hook:Node3D=item[0]
		var cable:Node3D=item[1]
		var wheel:Node3D=item[2]
		var head:Vector3=item[3]
		var d:Array=item[4]
		var where:=Map.hook_location(d,stamp,trip.cursor)
		var line:=where-head
		var rest:=Basis(Quaternion(-U,line.normalized()))
		hook.transform=Transform3D(rest*Basis(U,.684*sin(stamp*.821+d[3])),where)
		cable.transform=Transform3D(rest.scaled_local(Vector3(1.,line.length(),1.)),head)
		wheel.rotation.x=(line.length()-8.7)/.78

