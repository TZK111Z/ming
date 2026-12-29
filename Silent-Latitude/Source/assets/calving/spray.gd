extends RefCounted
## A spray fan is a group of connected falling sheets, rolling vapour, beads and ice.
## Launch time and velocity are immutable per-instance values. No emitter state or TIME.
const Course=preload("res://assets/calving/sounding.gd")
const Rush=preload("res://assets/calving/rush.gdshader")
const Vapour=preload("res://assets/calving/spindrift.gdshader")
const Beads=preload("res://assets/calving/beads.gdshader")
const Spall=preload("res://assets/calving/spall.gdshader")
const Atlas=preload("res://assets/calving/density.png")
const Ice=preload("res://assets/calving/rime.png")
enum {MAT,SIZE,COUNT,BEGIN,END}
var _rng:=RandomNumberGenerator.new()
var _mats:Array[ShaderMaterial]=[]
var _forms:Array[Mesh]=[]
var _waves:Array=[]
var _groups:Array=[]
var _bank:Node3D
var _landings:Array=[]

func setup(root:Node3D,library:Dictionary,froth:Texture2D)->void:
	_bank=Node3D.new()
	_bank.name="BrokenWater"
	root.add_child(_bank)
	_rng.seed=644772008
	var card:=QuadMesh.new()
	card.size=Vector2.ONE
	_forms=[curtain(),card,card,library["Cake01"]]
	for id in 4:
		var m:=ShaderMaterial.new()
		m.shader=[Rush,Vapour,Beads,Spall][id]
		m.render_priority=[-1,0,1,0][id]
		_mats.append(m)
	_mats[0].set_shader_parameter("froth",froth)
	_mats[0].set_shader_parameter("rime",Ice)
	_mats[1].set_shader_parameter("atlas",Atlas)
	_waves=[[],[],[],[]]
	squeeze()
	compile_fan("Compression")
	shear()
	compile_fan("Fracture")
	slam()
	compile_fan("Impact")
	collar()
	compile_fan("Glance")
	crest()
	compile_fan("Roller")
	undertow()
	compile_fan("Rebound")
	chips_enter_water()
	compile_fan("ChipSpray")

func level(q:int)->void:
	for group in _groups:
		var node:MultiMeshInstance3D=group[MAT]
		var count:int=group[COUNT]
		var ratio:float=[
			[.76,.86,1.,1.],
			[.384,.618,.867,1.],
			[.187,.472,.748,1.],
			[.448,.677,.884,1.]
		][group[SIZE]][q]
		node.multimesh.visible_instance_count=ceili(count*ratio)

func seek(t:float)->void:
	for m in _mats:m.set_shader_parameter("t",t)
	for group in _groups:
		var inst:MultiMeshInstance3D=group[MAT]
		inst.visible=t>=group[BEGIN] and t<group[END]

func curtain()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	var v:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var ids:=PackedInt32Array()
	const N:=14
	const M:=15
	for row in M+1:
		for col in N+1:
			var uv:=Vector2(float(col)/N,float(row)/M)
			v.append(Vector3(uv.x-.5,uv.y,.0))
			tex.append(uv)
			if row<M and col<N:
				var i:=row*(N+1)+col
				ids.append_array(PackedInt32Array([i,i+1,i+N+1,i+N+1,i+1,i+N+2]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_INDEX]=ids
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func compile_fan(label:String)->void:
	for kind in 4:
		var events:Array=_waves[kind]
		if events.is_empty():continue
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.use_colors=true
		batch.mesh=_forms[kind]
		batch.instance_count=events.size()
		var first:=100.
		var last:=.0
		# Prefixes represent the same distribution at all four detail levels.
		for i in events.size():
			var j:=_rng.randi_range(i,events.size()-1)
			var pick:Array=events[j]
			events[j]=events[i]
			batch.set_instance_transform(i,pick[0])
			batch.set_instance_custom_data(i,pick[1])
			batch.set_instance_color(i,Color(1.,1.,1.,float(pick[2])))
			first=minf(first,pick[3])
			last=maxf(last,pick[4])
		var obj:=MultiMeshInstance3D.new()
		obj.name=label+["Curtain","Mist","Beads","Spalls"][kind]
		obj.multimesh=batch
		obj.custom_aabb=AABB(Vector3(-88.,-7.,-90.),Vector3(168.,64.,142.))
		obj.material_override=_mats[kind]
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		obj.visible=false
		_bank.add_child(obj)
		_groups.append([obj,kind,events.size(),first-.062,last+.062])
		events.clear()

func rnd(low:float,high:float)->float:
	return _rng.randf_range(low,high)

func toss(kind:int,point:Vector3,angle:float,t:float,aperture:float,elevation:float,life:float,kick:float,up:float,a:=1.)->void:
	var b:=Basis(Vector3.UP,angle).scaled_local(Vector3(aperture,elevation,life))
	var stream:=Color((t-4.)*.05,kick/28.,(up+28.)/64.,_rng.randf())
	var tail:=life
	if kind==0:tail+=up*.26
	_waves[kind].append([Transform3D(b,point),stream,a,t,t+tail])

func streak(point:Vector3,angle:float,t:float,size:float,kick:float,vy:float,ice:=false)->float:
	var arc:=(vy+sqrt(maxf(.0,vy*vy+19.62*maxf(.0,point.y+.18))))/9.81
	arc=maxf(arc,.23)
	if ice:toss(3,point,angle,t,size,size*rnd(.643,1.431),arc,kick,vy)
	else:toss(2,point,angle,t,size,rnd(1.15,2.77)*size,arc,kick,vy,rnd(.47,.98))
	return arc

func cloud(point:Vector3,angle:float,t:float,size:float,life:float,kick:float,up:float,opacity:float)->void:
	toss(1,point,angle,t,size,size*rnd(.81,1.36),life,kick,up,opacity)

func squeeze()->void:
	for i in 18:
		var d:=rnd(-.511,.71)
		var amp:=smoothstep(-.529,-.05,d)*(1.-smoothstep(.0,.911,d))
		var p:=Vector3(.54+rnd(-.49,.49),.023,rnd(-29.741,-28.821))
		toss(0,p,rnd(-.87,.87),Course.PRESS+d,rnd(.378,1.387),rnd(.49,.973),rnd(.318,.623),rnd(1.72,4.19),rnd(2.4,3.8)+amp*rnd(3.2,6.4))
	for i in 176:
		var p:=Vector3(.54+rnd(-.63,.69),.149,rnd(-29.19,-28.577))
		var angle:=rnd(-1.11,1.11)
		var start:=Course.PRESS+rnd(-.176,.454)
		cloud(p,angle,start,rnd(.329,1.48),rnd(.73,1.844),rnd(1.92,4.736),rnd(2.63,7.928),rnd(.28,.694))
	for i in 861:
		var d:=rnd(-.38,.73)
		streak(Vector3(rnd(-.19,1.15),.23,rnd(-29.475,-28.734)),rnd(-1.11,1.11),Course.PRESS+d,rnd(.008,.028),rnd(.71,5.32),rnd(2.16,8.31)*(1.-.37*absf(d)))
	for i in 198:
		var t:=Course.PRESS+pow(_rng.randf(),1.57)*1.473
		var edge:=Course.raft(t,true).origin
		var z:=rnd(-42.,-28.884)
		var p:=Vector3(edge.x-.133,edge.y+.361,z)
		var direction:=rnd(-2.19,-.516)
		if z> -30.:
			p.z=-28.988
			direction=rnd(-1.849,.47)
		if i%3==0:
			cloud(p,direction,t,rnd(.49,1.685),rnd(.814,2.29),rnd(.362,2.518),rnd(1.516,4.261),rnd(.23,.61))
		else:streak(p,direction,t,rnd(.012,.176),rnd(.634,4.517),rnd(1.26,5.18),true)

func shear()->void:
	for i in 214:
		var t:=rnd(7.612,11.407)
		var q:=Vector3(rnd(3.751,5.947),rnd(11.67,32.42),rnd(9.387,10.211))
		var p:=Course.Keel.at(t)*q
		var v:=(Course.Keel.at(t+.016)*q-p)/.016
		var push:=Vector3(maxf(.169,v.x)+rnd(.023,2.41),.0,rnd(1.753,4.286))
		var kick:=push.length()
		var angle:=atan2(push.x,push.z)
		if i%3==1:
			cloud(p,angle,t,rnd(1.15,3.46),rnd(1.891,3.731),kick*.77,v.y*.361+rnd(-1.779,.927),rnd(.087,.319))
		else:
			var radius:=.028+pow(_rng.randf(),3.81)*.518
			var arc:=streak(p,angle,t,radius,kick,v.y+rnd(-3.596,1.27),true)
			var q2:=p+push*arc
			if radius>.207 and t+arc<11.748 and q2.z>4.671:
				q2.y=Course.height(Vector2(q2.x,q2.z),t+arc)
				var side:=rnd(-1.282,1.493)
				var span:=radius*rnd(1.72,3.37)
				var speed:=rnd(.44,2.17)
				var impulse:=rnd(2.86,5.91)
				toss(1,q2,side,t+arc,span*1.124,span*1.371,.704,speed,.612*impulse,.524)
				_landings.append([q2,t+arc,radius])
	for i in 152:
		var t:=rnd(7.43,11.044)
		var y:=rnd(4.81,32.016)
		var p:=Vector3(-47.078+(t-7.429)*1.24,y,rnd(3.446,4.676))
		cloud(p,rnd(.62,1.583),t,rnd(1.16,5.126),rnd(2.118,4.332),rnd(.278,1.981),rnd(-2.761,1.54),rnd(.079,.248))
	for i in 12:
		var p:=Vector3(rnd(-46.481,-42.783),.05,rnd(-13.31,4.216))
		toss(0,p,rnd(.45,2.172),rnd(10.091,11.528),rnd(1.719,4.183),rnd(.42,.941),rnd(.59,1.393),rnd(1.161,3.279),rnd(4.554,7.661))

func chips_enter_water()->void:
	# Smaller fragment impacts break up into drops immediately.
	for entry in _landings:
		var p:Vector3=entry[0]
		var t:float=entry[1]
		var radius:float=entry[2]
		for k in 21:
			var angle:=rnd(-PI,PI)
			var size:=radius*rnd(.127,.647)
			var centre:=p+Vector3(sin(angle)*size,rnd(-.06,.042),cos(angle)*size)
			var at:=t+rnd(-.026,.053)
			if k%5==0:
				cloud(centre,angle,at,radius*rnd(.976,2.316),rnd(.411,.697),rnd(.913,1.363),rnd(1.271,3.63),rnd(.298,.591))
			else:streak(centre,angle,at,rnd(.009,.039),rnd(.67,2.393),rnd(1.414,4.773))
	_landings.clear()

func slam()->void:
	# Broad side, advancing nose and back face. Arc height follows the local impact speed.
	for jet in 66:
		var x:=rnd(-44.67,-14.219)
		var origin:=Vector3(x,.097,4.463+rnd(-.739,.78))
		var direction:=.166
		var gain:=1.
		if jet%7 in [0,2]:
			origin.z=rnd(-15.892,4.451)
			origin.x=rnd(-14.513,-12.691)
			direction=1.361+rnd(-.206,.33)
			gain=.955
		elif jet%7 in [4,5]:
			origin.z=rnd(-16.936,-15.474)
			direction=2.958
			gain=.821
		var factor:=smoothstep(-48.,-9.364,origin.x)
		var time:=11.634+factor*.341+rnd(-.123,.184)
		var power:=(7.179+10.927*factor)*rnd(.831,1.138)*gain
		var width:=rnd(2.372,6.684)
		var tilt:=direction+rnd(-.456,.446)
		var kick:=rnd(2.1,4.58)+factor*rnd(1.624,4.351)
		var window:=rnd(.643,1.294)
		toss(0,origin,tilt,time,width,rnd(.773,1.126),window,kick,power)
		toss(0,origin,tilt+rnd(-.386,.294),time+rnd(.121,.537),width*rnd(.661,1.342),rnd(.657,.956),window*1.367,kick*1.221,power*rnd(.394,.857))
		var tangent:=Vector3(cos(tilt),.0,-sin(tilt))
		for i in 166:
			var point:=origin+tangent*rnd(-.47,.47)*width
			var up:=power*rnd(.472,1.148)
			var lag:=pow(_rng.randf(),2.938)*window
			streak(point,tilt+rnd(-.587,.587),time+lag,rnd(.009,.061),kick*rnd(.67,1.46),up)
		for i in 3:
			var point:=origin+tangent*rnd(-.52,.52)*width
			streak(point,tilt+rnd(-.686,.627),time+rnd(.0,.533),rnd(.028,.158),kick*rnd(.331,1.083),power*rnd(.25,.87),true)
		for i in 14:
			var point:=origin+tangent*rnd(-.61,.61)*width
			var yaw:=tilt+rnd(-.483,.478)
			if i<2:
				cloud(point,yaw,time+rnd(.311,1.315),rnd(4.549,9.193),rnd(4.334,7.134),kick*rnd(.381,1.18),power*rnd(.218,.448),rnd(.093,.259))
			elif i<7:
				cloud(point,yaw,time+rnd(.0,.211),rnd(1.086,3.516),rnd(1.472,2.523),kick*rnd(.861,1.243),power*rnd(.927,1.281),rnd(.27,.68))
			elif i<11:
				cloud(point,yaw,time+rnd(.023,.413),rnd(2.511,6.491),rnd(2.791,4.589),kick*rnd(.772,1.29),power*rnd(.414,.917),rnd(.242,.611))
			else:
				cloud(point,yaw,time+rnd(.119,1.413),rnd(2.651,5.933),rnd(1.266,2.816),kick*rnd(.671,1.73),power*rnd(.214,.513),rnd(.233,.628))

func crest()->void:
	# Transfer the first pressure pulse into brief streaks of breaking white water.
	# Emit at the same rounded-rectangle crest as Course.pulse, using the local wave elevation.
	for i in 271:
		var a:=_rng.randf()
		var angle:=.0
		var p:=Vector2(-18.78,-.58)
		if a<.345:
			p.x=rnd(-39.78,-18.78)
		elif a<.817:
			angle=rnd(.0,PI*.5)
		else:
			angle=PI*.5
			p.y=rnd(-10.9,-.58)
		var t:=12.079+pow(_rng.randf(),1.117)*3.261
		var rad:=4.384+9.67*(t-12.)+rnd(-.82,.461)
		p+=Vector2(sin(angle),cos(angle))*rad
		if p.x>17.41:continue
		var source:=Vector3(p.x,Course.height(p,t,.921)-.038,p.y)
		var scale:=1.-.159*(t-12.)
		var direction:=angle+rnd(-.119,.126)
		var span:=rnd(1.124,3.123)
		var crosswind:=Vector3(cos(direction),.0,-sin(direction))
		cloud(source,direction,t,span,rnd(.493,1.063),rnd(7.582,10.168),rnd(.728,2.526)*scale,rnd(.193,.491)*scale)
		for k in 9:
			var point:=source+crosswind*rnd(-.64,.64)*span
			streak(point,direction+rnd(-.291,.314),t+rnd(-.023,.073),rnd(.013,.043)*scale,rnd(6.014,10.584),rnd(.669,3.526)*scale)
	for i in 77:
		var t:=rnd(13.341,13.907)
		var point:=Course.marker(t)*Vector3(rnd(-.846,-.519),rnd(.037,.186),rnd(-.627,.683))
		cloud(point,rnd(.496,2.537),t,rnd(.427,1.246),rnd(.477,1.084),rnd(.643,2.361),rnd(1.176,3.819),rnd(.216,.617))
		for k in 6:streak(point,rnd(.291,2.793),t,rnd(.012,.041),rnd(.819,3.427),rnd(1.561,4.29))

func undertow()->void:
	# A lower, more diffuse burst follows the first advancing blades of the slap.
	for i in 206:
		var t:=rnd(12.096,12.973)
		var p:=Vector3(rnd(-34.821,-14.638),.067,rnd(3.27,5.591))
		var angle:=rnd(-.457,.767)
		var up:=rnd(4.817,10.684)
		cloud(p,angle,t,rnd(1.083,3.636),rnd(1.416,2.483),rnd(3.08,5.897),up,rnd(.197,.547))
		if i%5==1:
			toss(0,p,angle,t,rnd(1.16,3.117),rnd(.426,.781),rnd(.369,1.137),rnd(3.691,5.982),up*1.077)
	for i in 106:
		var t:=rnd(12.047,12.527)
		var p:=Vector3(rnd(-24.1,-15.12),.02,rnd(2.517,4.629))
		cloud(p,rnd(.317,1.163),t,rnd(1.676,3.679),rnd(1.918,3.548),rnd(3.911,6.896),rnd(8.748,16.763),rnd(.17,.427))
	for i in 257:
		var p:=Vector3(rnd(-21.42,-15.45),.234,rnd(3.221,5.443))
		streak(p,rnd(.571,1.324),rnd(12.039,12.343),rnd(.013,.045),rnd(5.916,8.644),rnd(11.821,20.37))

func collar()->void:
	var contact:=Course.marker(Course.STRIKE)*Vector3(-.756,.221,.0)
	for i in 15:
		var point:=contact+Vector3(rnd(-.091,.076),-.267,rnd(-.314,.37))
		toss(0,point,rnd(-.824,.481)+(PI if i%3==1 else .0),Course.STRIKE+rnd(-.096,.197),rnd(.216,.739),rnd(.487,.937),rnd(.18,.416),rnd(.671,2.717),rnd(2.19,4.88))
	for i in 279:
		var point:=contact+Vector3(rnd(-.079,.017),rnd(-.196,.11),rnd(-.389,.391))
		var yaw:=rnd(-1.04,.587)+(PI if i%3==1 else .0)
		var t:=Course.STRIKE+rnd(-.023,.168)
		if i%9==0:streak(point,yaw,t,rnd(.012,.056),rnd(.772,3.738),rnd(1.424,4.861),true)
		elif i%5==0:cloud(point,yaw,t,rnd(.39,.728),rnd(.517,1.376),rnd(.772,2.616),rnd(1.19,3.84),rnd(.257,.632))
		else:streak(point,yaw,t,rnd(.007,.026),rnd(.518,3.697),rnd(2.717,5.612))
