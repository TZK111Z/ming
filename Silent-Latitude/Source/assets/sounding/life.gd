extends Node3D
const School=preload("res://assets/narrows/shoal.gd")
const Pearl=preload("nectar.gdshader")
const Vein=preload("vein.png")
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.BACK
const ORIGIN=Vector3(1.246,2.387,-8.372)
const FISH=38
# Fixed lane offsets solved against each fish's swept capsule at 48 Hz.
# Their curved trajectories and steering delays remain independent.
const LANES={
	1:Vector3(.0109,.0205,.0072),2:Vector3(.0167,-.0025,-.0016),
	3:Vector3(.0122,-.0060,-.0025),4:Vector3(-.0101,.0005,.0226),
	5:Vector3(.0098,-.1632,-.0225),6:Vector3(-.0939,.0327,.0048),
	8:Vector3(.0011,-.0042,-.0013),10:Vector3(.0016,-.0001,-.0004),
	12:Vector3(.0070,.0474,.0275),13:Vector3(-.0172,-.0652,-.0334),
	14:Vector3(.0097,-.0004,-.0217),16:Vector3(.0123,.0120,.0114),
	17:Vector3(-.0033,-.0213,-.0417),19:Vector3(-.0110,.0162,.0039),
	20:Vector3(.0115,-.0124,-.0006),22:Vector3(-.1079,-.0325,.0281),
	23:Vector3(-.0117,.0058,.0024),26:Vector3(-.0294,-.0055,-.0087),
	28:Vector3(-.0015,.0001,.0004),31:Vector3(-.0332,-.0467,-.0235),
	32:Vector3(-.0263,.0484,.0025),36:Vector3(-.0006,-.0007,.0016),
	37:Vector3(.1083,.1111,-.0934),}
const JELLIES=[
	[ORIGIN,1.03,.0],[Vector3(-2.31,2.661,-8.61),.83,.417],
	[Vector3(-1.911,1.693,-10.414),.76,.163],[Vector3(.428,4.176,-8.075),.59,.934],
	[Vector3(-2.491,3.387,-7.04),1.01,.239],[Vector3(-2.018,1.704,-7.176),.899,.756],
	[Vector3(-2.719,.91,-9.056),.681,.634],[Vector3(3.266,3.993,-10.184),.581,.721],
	[Vector3(2.814,.617,-5.587),.82,.453]]
var jelly:Array[Node3D]=[]
var washes:Array[ShaderMaterial]=[]
var school:=School.new()
var offsets:=PackedVector3Array()
var swarm:=PackedVector3Array()
var time:=-1.
var hero:Node3D
var tier:=2

func build(parts:Dictionary)->void:
	add_child(school)
	school.setup(FISH,78665)
	swarm.resize(FISH)
	offsets.resize(FISH)
	for i in LANES:offsets[i]=LANES[i]
	for i in JELLIES.size():
		var k:Array=JELLIES[i]
		var body:=Node3D.new()
		body.name="Aurelia%02d"%i
		add_child(body)
		if i==0:hero=body
		jelly.append(body)
		var list:Array=["Gastric","Fimbriate","Umbrella"] if not i else ["Medusa"]
		for part:String in list:
			var paint:=ShaderMaterial.new()
			paint.shader=Pearl
			paint.set_shader_parameter("vein",Vein)
			paint.set_shader_parameter("offset",k[2])
			paint.set_shader_parameter("detail",1. if part=="Umbrella" else .0)
			paint.render_priority=-3+list.find(part)
			washes.append(paint)
			var node:=MeshInstance3D.new()
			node.name=part
			node.mesh=parts[part]
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin=.26
			node.material_override=paint
			body.add_child(node)

func level(q:int)->void:
	tier=q
	school._mesh.visible_instance_count=[18,27,35,FISH][q]
	for i in jelly.size():jelly[i].visible=i<[3,6,8,9][q]

static func bell(t:float,i:int)->Transform3D:
	var k:Array=JELLIES[i]
	var a:=t-19.25
	var phase:=float(k[2])*TAU
	var cycle:=a*4.342+phase
	var current:=Vector3(.134*sin(.574*a+phase),.094*a-.0187*sin(cycle),-.111*a+.028*sin(.659*a+phase))
	var bearing:=Basis.from_euler(Vector3(.139+.221*sin(a*.421+phase),.122*a+phase,.137*sin(.537*a+.837+phase)-.229))
	return Transform3D(bearing.scaled_local(Vector3.ONE*float(k[1])),k[0]+current)

func _point(i:int,t:float)->Vector3:
	var d:=school._rest[i]*Vector3(1.47,1.29,1.173)
	var info:=school._traits[i]
	var a:=info.x
	var tau0:=t-15.316
	var tail:=tau0-.32*d.z
	var jitter:=Vector3(.061*sin(tail*1.22+a),.039*sin(tail*2.11-a),.058*cos(a+.857*tail))
	var sign_x:=1. if d.x>.0 else -1.
	var offset:=.36*info.z+.38*d.z+.211*absf(d.x)
	var panic:=smoothstep(-.773+offset,1.536+offset,tau0)
	var recede:=smoothstep(.772,3.428,tau0)
	var spread:=Vector3(sign_x*(1.916+info.z*.253),d.y*.971+.16*sin(a),.477+info.z*.516)
	var lead:=Vector3(-.807+.163*sin(.81*tau0),3.718-.122*tau0,-13.116+.375*tau0)
	lead+=Vector3(.423*sign_x,.274*sin(a),.391)*recede
	return lead+d+jitter+spread*panic+offsets[i]

func _school(t:float)->void:
	for i in FISH:
		var info:=school._traits[i]
		var d:=_point(i,t)
		var v:=(_point(i,t+.02)-_point(i,t-.02))*25.
		var effort:=clampf(v.length()*.6+.509,.713,1.25)
		var cycle:=info.y*t+.974*smoothstep(14.89,17.01,t)+.184*sin(t*1.843+info.x)
		var bank:=.087*sin(info.x+2.163*t)-.281*v.x
		var frame:=Basis.looking_at(v.normalized(),U)*Basis(F,bank)
		var sz:=info.w*1.061
		swarm[i]=d
		school._mesh.set_instance_transform(i,Transform3D(frame.scaled_local(Vector3.ONE*sz),d))
		school._mesh.set_instance_custom_data(i,Color(fposmod(cycle,1.),effort,info.z,clampf(.5+1.15*bank,.0,1.)))

func sample(t:float)->void:
	time=t
	school.visible=t>=7.7083 and t<21.375
	if school.visible:_school(t)
	var live:=t>=10.25 and t<25.709
	for i in jelly.size():
		var item:=jelly[i]
		item.visible=live and i<[3,6,8,9][tier]
		if live:item.transform=bell(t,i)
	if live:
		var flare:=.829+.239*exp(-pow((t-18.78)*1.139,2.))
		for m in washes:
			m.set_shader_parameter("age",t)
			m.set_shader_parameter("brightness",flare)
