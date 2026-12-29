extends Node3D
## Water, hydraulic oil and markings are projected on the real mesh. The projection
## never adds a second plane and therefore follows both the raised tread and seams.
const Plan=preload("plan.gd")
const MATERIALS="res://assets/surfaces/salt/"
var atlas:Dictionary={}
var rng:=RandomNumberGenerator.new()
var limit:=235
var count:=0
var plan:Plan
var quality:=2

func tex(id:String) -> Texture2D:
	if not atlas.has(id):atlas[id]=load(MATERIALS+id+".png")
	return atlas[id]

func lay(id:String,p:Vector3,span:Vector2,yaw:float,opacity:float,surface:="coarse",wall:=false,col:=Color.WHITE) -> void:
	if count>=limit:return
	var n:=Decal.new()
	n.texture_albedo=tex(id)
	n.texture_orm=tex(surface)
	n.size=Vector3(span.x,.698 if wall else .163,span.y)
	n.normal_fade=.44
	n.upper_fade=.4
	n.lower_fade=.42
	n.modulate=Color(col,opacity)
	n.albedo_mix=.942
	n.distance_fade_enabled=true
	n.distance_fade_begin=33. if span.x>2.3 else 21.
	n.distance_fade_length=7.12
	n.transform=Transform3D(Basis(Vector3.UP,yaw)*(Basis(Vector3.RIGHT,PI*.5) if wall else Basis.IDENTITY),p-Vector3.UP*.012)
	add_child(n)
	count+=1

func trail(p:Vector3,q:Vector3,wet:=true,power:=.88) -> void:
	var move:Vector3=(q-p).slide(Vector3.UP)
	var n:=floori(move.length()/.556)
	if n==0:return
	var dir:=move.normalized()
	var side:=dir.cross(Vector3.UP)
	var heading:=atan2(-dir.x,-dir.z)
	for k in n:
		var x:=float(k)/n
		var u:=1. if k%2==0 else -1.
		var at:=p.lerp(q,x)+side*(u*.127+rng.randf_range(-.04,.04))
		lay("sole" if wet else "slush",at,Vector2(.201,.419),heading-u*rng.randf_range(.08,.18),power*(1.-x*.74)*rng.randf_range(.78,1.),"glaze" if wet else "coarse")

func wet_at(p:Vector3,span:float,scale:float) -> void:
	lay("brine_"+str(rng.randi_range(0,2)),p,Vector2(span,span*rng.randf_range(.56,1.23)),rng.randf_range(0.,PI),scale,"glaze")

func dust_at(p:Vector3,span:float,scale:float) -> void:
	lay("grit_"+str(rng.randi_range(0,1)),p,Vector2(span*1.47,span*.892),rng.randf_range(0.,PI),scale)

func _trace(gate:Dictionary) -> void:
	var d:Vector2i=gate.dir
	var t:Vector3=Plan.normal(d)
	var a:Vector2i=gate.cell
	var p:=plan.point(a)+t*2.
	var origin:Dictionary=plan.cells[a]
	var into:Dictionary=plan.cells[a+d]
	var snow:bool=into.open or origin.open
	var angle:=Plan.yaw_facing(-d)
	if origin.floor!="floor_mesh":
		if snow:
			lay("frost",p-t*1.13,Vector2(4.3,3.74),angle,.61)
		else:
			lay("scuff",p,Vector2(2.33,5.91),angle,rng.randf_range(.28,.47))
	var p0:=p-t*2.81
	if into.style=="clinic" and origin.style!="clinic":
		lay("cross",p0,Vector2(1.6,1.6),angle,.913,"paint",false,Color("51afa3"))
	elif into.style in ["warehouse","engine","pump","blackout","pump_room"]:
		for s in [-1.,1.]:
			lay("hazard",p+t*.406*s,Vector2(2.77,.28),angle,.87,"paint")
	elif into.floor!="floor_mesh" and gate.get("mark",true) and origin.floor!="floor_mesh":
		lay("arrow",p0,Vector2(1.166,1.53),angle,.86,"paint",false,Color("ffe8a4") if snow else Color("e7fffa"))
	if snow:
		var to:Vector3=t if origin.open else -t
		trail(p-to*.73,p+to*rng.randf_range(3.85,5.55),false)
		wet_at(p+to*1.82,2.711,.68)

func build(data:Plan,q:int) -> void:
	if q<1 or RenderingServer.get_current_rendering_method()=="gl_compatibility":return
	plan=data
	quality=q
	rng.seed=data.id.hash()+910
	limit=[0,167,292,389][clampi(q,0,3)]
	if data.id=="dock":
		wet_at(Vector3(.243,0.,.312),3.346,.94)
		wet_at(Vector3(-.722,0.,-1.813),2.533,.813)
		wet_at(Vector3(.631,0.,-3.891),1.248,.71)
		trail(Vector3(.11,0.,.44),Vector3(-.218,0.,-8.328),true,1.)
		trail(Vector3(-.299,0.,-11.12),Vector3(-6.607,0.,-18.15),true,.818)
	if data.id=="wards":
		trail(Vector3(40.138,0.,-54.588),Vector3(47.223,0.,-48.391),false,.527)
		for i in 4:
			wet_at(Vector3(51.995,0.,-33.998+i*5.416),5.28,.748)
	if data.id=="muster":
		for v in data.encounters.get("hoses",[]):wet_at(v,3.57,.863)
	for v in data.encounters.get("trails",[]):trail(v[0],v[1],v[2],v[3])
	for e in data.portals.values():
		if e.kind=="door":_trace(e)
	for s in data.props:
		if count>=limit*.71:break
		if s.get("lift",0.)>.133:continue
		if s.kind in ["pressure","barrel","valve","pump_skid","battery_bank","equipment/prop_powerdrum"] and rng.randf()<.78:
			wet_at(s.p,rng.randf_range(1.47,3.815),rng.randf_range(.43,.747))
		elif s.kind in ["pillar","freight","equipment/prop_bootrack","equipment/prop_cart","iso_red","iso_blue","equipment/prop_stretcher"] and rng.randf()<.69:
			dust_at(s.p,rng.randf_range(2.87,4.42),.48)
		elif s.kind in ["terminal_row","desk","seat","reception","plotter","locker"] and rng.randf()<.338:
			dust_at(s.p+Basis(Vector3.UP,s.yaw).z*.604,2.124,.313)
	var pool:=plan.cells.keys()
	# Shuffle with local state. Instancing a level never advances global random streams.
	for j in range(pool.size()-1,0,-1):
		var k:=rng.randi_range(0,j)
		var temp=pool[j];pool[j]=pool[k];pool[k]=temp
	for c in pool:
		if count>=limit:break
		var tile:Dictionary=plan.cells[c]
		if tile.has("ramp") or tile.get("pit",false):continue
		var n:=rng.randf()
		var here:=plan.point(c,rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
		var wet:bool=tile.style in ["engine","pump","tunnel","blackout","pump_room","cryo"] or tile.get("wet",false)
		if wet and n<.345:wet_at(here,rng.randf_range(2.479,5.73),rng.randf_range(.521,.865))
		elif tile.open and n<.333:lay("frost",here,Vector2(6.1,5.24),rng.randf()*TAU,.66)
		elif n<.166:dust_at(here,rng.randf_range(1.712,4.988),.43 if wet else .293)
		if tile.open or rng.randf()>(.51 if wet else .148):continue
		for d in Plan.DIRS:
			if plan.seam(c,d)!="wall" or tile.get("walls",{}).has(d):continue
			var nrm:=Plan.normal(d)
			var p:=plan.point(c)+nrm*1.775+Vector3.UP*2.231+nrm.cross(Vector3.UP)*rng.randf_range(-.9,.9)
			lay("seep_"+str(rng.randi_range(0,1)),p,Vector2(rng.randf_range(.65,2.466),rng.randf_range(2.644,4.33)),Plan.yaw_facing(-d),.344 if wet else .212,"coarse",true)
			break
