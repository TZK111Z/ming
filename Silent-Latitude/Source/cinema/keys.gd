extends RefCounted
## K-26 at bay 03. Sequence arms the same truck and hands over on the live eye.
const Actor=preload("res://assets/machines/performance.gd")
const Vehicle=preload("res://assets/equipment/snowcat.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var r
var v
var cat:Vehicle
var singer:Actor
var body:=Transform3D.IDENTITY
var t:=.0
var start:=.0
var door:=.0
var light:OmniLight3D
var handle:Vector3
var last:=.0
var in_seat:=false
var engine:=false
var over:=false
var title:=""
var steps:Array[Node3D]=[]

func prepare(reel)->void:
	r=reel
	v=r.route
	title=v.id
	start=v.elapsed
	r.duration=23.786
	r.blackout=.771
	r.tail=.0
	cat=v.stage.cat
	body=cat.global_transform
	singer=Actor.new()
	r.add_child(singer)
	singer.setup("song")
	light=OmniLight3D.new()
	r.add_child(light)
	light.global_position=body*Vector3(-2.453,2.752,-1.176)
	light.light_color=Color("f3c595")
	light.light_energy=1.101
	light.light_specular=.451
	light.omni_range=4.591
	r.fx_chain([[.313,"gale",-15.,.788],[.722,"boot_2",-14.,.851],[1.236,"boot_7",-12.,.946],[1.784,"boot_4",-10.,.921],
		[2.284,"boot_3",-9.,.878],[2.851,"boot_9",-11.,.967],[3.429,"boot_1",-11.,.822],[4.369,"clicker",-12.,1.364],
		[4.574,"bolt",-9.,1.089],[4.761,"hinge",-10.,.916],[5.172,"boot_1",-13.,.769],[5.863,"boot_3",-14.,.712],
		[6.641,"boot_8",-10.,.884],[7.168,"plate",-11.,1.147],[7.667,"jangle",-12.,1.161],[8.387,"creak",-12.,.911],
		[8.921,"bolt",-15.,1.341],[9.23,"hinge",-11.,1.141],[10.132,"plate",-8.,.798],[10.173,"bolt",-7.,.693],
		[11.283,"relay",-8.,.896],[12.252,"clicker",-10.,.993],[12.578,"ignition",-7.,.794],[13.764,"gate_on",-11.,.677],
		[14.561,"link",-11.,1.213],[15.539,"relay",-9.,1.251],[16.896,"spray",-14.,.669],[18.521,"gate_on",-12.,.812],
		[19.379,"link_low",-13.,.761],[20.566,"hinge",-13.,.988],[21.879,"clicker",-12.,.933],[22.735,"link",-15.,1.141]])
	cat._motor=.0
	cat._rpm=.0
	cat._blade_cycle=.0
	cat._started=false
	for j in 3:
		var rung:Node3D=v.depot.dynamic("foundry/cab_step",r)
		steps.append(rung)
	steps.append(v.depot.dynamic("foundry/cab_jamb",r))
	r.lens.environment=v.stage.sky.env
	r.lens.near=.027
	r.lens.far=878.

func _w(a:float,b:float)->float:return smoothstep(a,b,t)
func _u(a:float,b:float)->float:return clampf((t-a)/(b-a),.0,1.)
func _glide(a:float,b:float)->float:return lerpf(_u(a,b),_w(a,b),.284)

func _camera(index:int,shot:String,place:Vector3,aim:Vector3,fov:float,blur:=.022,roll:=.0)->void:
	r.cut(index,"K26 "+shot)
	r._frame(body*place,body*aim,r.frame_distance(fov),.0 if r.reduced else roll,blur)

func _power()->void:
	in_seat=t>=8.554
	engine=t>=12.614
	door=_u(4.608,6.265)*(1.-_u(9.065,10.164))
	var throttle:float=.391*r._range(12.621,14.924,t,.738)+.12*r._range(17.692,19.16,t,.36)
	var a:=.316*_w(14.386,16.477)-.446*_w(16.743,18.624)+.13*_w(18.763,20.883)
	var aerial:=t>=16.424 and t<19.837
	var f:={"engine":engine,"cabin":in_seat and not aerial,"hands":in_seat and t>=10.245,"legs":in_seat,"view_pitch":-.157,"real_lights":true,
		"lights":t>=15.531,"work_lights":false,"spot":false,"brake":t>11.235 and t<20.678,"aux_power":t>=11.284,"beacon":false,
		"door_l":door,"lamp_gain":.81,"spot_pitch":-.12,"dimmer":.978,"steering":a,
		"throttle":throttle,"oil_temp":v.temperature,"fuel":v.fuel,"wipers":.24*_w(16.231,16.793),
		"roughness":.181,"reduced":r.reduced,"frost":.18,"rpm":743.+throttle*2.42e3,"lod":"near"}
	cat.drive(maxf(.0,t-last),.0,.0,f)
	body=cat.global_transform
	handle=cat.anchor("door_l").global_position
	light.visible=not in_seat
	if t>6.941 and not in_seat:
		light.position=body*Vector3(-2.294,.721,-.638)
		light.light_energy=.437
	var open:=_w(5.231,6.719)*(1.-_w(8.581,9.817))
	for j in steps.size():
		var rung:Node3D=steps[j]
		rung.visible=open>.012
		var y:=.0 if j==3 else .323+.309*j
		rung.global_transform=body*Transform3D(Basis.IDENTITY,Vector3(.488*(1.-open)-maxf(0.,2.-j)*.134,y+(.942-y)*(1.-open)*float(j<3),.02))
	v.stage.sky.update(v.truck.s,r.lens.global_position)
	v.stage.surface.animate(body,v.weather,start+t)
	last=t

func _turn(a:float)->Basis:
	return Basis(U,-.916+1.388*a)

func _plant(handle_pos:Vector3,face:Basis)->Vector3:
	var p:=handle_pos-face*Vector3(.193,1.391,-.561)
	p.y=.014
	return p

func _arms()->void:
	singer.visible=not in_seat
	if not singer.visible:return
	# As the door rotates on its hinge, step back to keep the grip under
	# the driver's right shoulder. Let go before reaching for the A pillar.
	var edge:=body.affine_inverse()*handle
	var swing:=smoothstep(.0,1.,door)
	var face:=_turn(swing)
	var h:=_plant(edge,face)
	var origin:=Vector3(-2.362,.014,5.359)
	var stride:=singer.get_stride()
	var d:=_u(.094,3.854)
	var take:=d*(1.198-.198*d)
	var foot:=origin.lerp(h,take)
	var look:=lerpf(-.132,-.916,_w(2.904,4.072))
	var orient:=Basis(U,look+1.388*swing)
	var speed:=1.337*(1.-_w(3.281,3.854))
	var cycle:=origin.distance_to(_plant(Vector3(-1.144,1.391,.315),_turn(.0)))*take/stride
	if t>4.608:
		foot=h
		speed=.643*r._range(4.677,6.271,t,.547)
		cycle-=swing*.826
	if t>6.265:
		foot=foot.lerp(Vector3(-1.877,.016,.017),_w(6.275,7.132))
		orient=orient.slerp(Basis(U,-PI*.5),_w(6.304,7.136))
		speed=.806*r._range(6.261,7.124,t,.334)
		cycle+=.748*_w(6.235,7.523)
	singer.global_transform=body*Transform3D(orient,foot)
	if t<7.124:
		singer.pose("walk",fposmod(cycle,1.),speed,t,{"air":.753})
		var grip:float=r._range(3.613,6.713,t,.811)
		if grip>.0:
			var p:=singer.to_local(handle)
			var target:=p+Vector3(.006,.021,.093)
			var wrist:=Basis(X,1.434)*Basis(Z,-.211)
			singer._guided_hand(1,target,wrist,Vector3(.75,-.941,.146),grip,Vector3(.016,.128,-.031))
			singer._digits(1,.181+.416*grip)
		var watch:int=singer._mounts.Head
		var q:Quaternion=singer._skeleton.get_bone_pose_rotation(watch)
		var tilt:Basis=singer._back*Basis.from_euler(Vector3(-.148*grip,-.115*grip-.286*_w(.0,2.713)*(1.-grip),.046*grip))*singer._axis
		singer._skeleton.set_bone_pose_rotation(watch,(q*tilt.get_rotation_quaternion()).normalized())
	else:
		_board()

func _board()->void:
	var a:=_w(7.109,7.591)
	var b:=_w(7.588,8.091)
	var c:=_w(8.096,8.655)
	var height:=.295*_w(7.493,7.898)+.297*_w(7.979,8.451)
	var drift:=_w(7.312,8.531)
	var hip:=Vector3(-1.872+.327*drift,.015+height,.018)
	singer.global_transform=body*Transform3D(Basis(U,-PI*.5),hip)
	singer.pose("idle",.0,.0,t,{"air":.723})
	var rot:=Basis(X,-.147)
	var delta:=Vector3(-.023*sin(t*5.),-.084,-.019)
	singer._bone("Hips",rot,delta)
	singer._bone("Chest",Basis(X,-.214))
	singer._bone("Head",Basis(X,.141))
	for j in 2:
		var side:=2.*j-1.
		var y:=.01 if j==0 else .013
		y+=.313*a+.618*c if j==0 else .619*b
		var inward:=lerpf(-1.881,-1.685+.143*j,a if j==0 else b)+.272*c*float(j==0)
		var lift:=sin(a*PI)+sin(c*PI) if j==0 else sin(b*PI)
		var sole:=Vector3(inward-.238*lift,y+.103+.102*lift,side*.142+.021)
		var p:=singer.to_local(body*sole)
		singer._ik(j,rot,singer._at.Hips,delta,p,Basis(X,-.207*lift),Vector3(.613*side,.0,-1.))
		var handle0:=singer.to_local(body*Vector3(-1.113,1.451+.377*drift,side*.364-.013))
		singer._guided_hand(j,handle0,Basis(X,1.527),Vector3(.677*side,-1.,.154))
		singer._digits(j,.397)
func sample(seconds:float)->void:
	t=seconds
	_power()
	_arms()
	if t<3.196:
		var q:=_glide(.0,3.196)
		_camera(0,"parked",Vector3(-3.877+.643*q,1.236-.633*q,-6.186+.921*q),Vector3(-.218,1.327,.638),39.732,.019)
		r.chip(.704,3.115,"冰原公路","K–26   /   03","第一程    ·    旧气象站   4.1 km",.44)
	elif t<4.023:
		var q:=_glide(3.196,4.023)
		_camera(1,"boots",Vector3(-2.373,.164,-.724-.069*q),Vector3(-1.519,.274,.813-.322*q),43.196,.043)
	elif t<4.937:
		var q:=_glide(4.023,4.937)
		r.cut(2,"K26 latch")
		r._frame(handle+body.basis*Vector3(-.393-.13*q,.311-.173*q,.592),handle,r.frame_distance(35.98),.0,.043)
	elif t<7.121:
		var q:=_glide(4.937,7.121)
		_camera(3,"port",Vector3(-3.943-.351*q,2.036-.247*q,2.741),Vector3(-1.533,1.284,.042),41.993,.041)
	elif t<8.554:
		var q:=_glide(7.121,8.554)
		_camera(4,"mount",Vector3(-2.821,.218,-1.457),Vector3(-1.562,.357+.287*q,-.038),40.328,.018)
	elif t<10.245:
		var q:=_glide(8.554,10.245)
		_camera(5,"shut",Vector3(-.392,1.944,.039),Vector3(-1.394,1.551,-.357+.348*q),51.606,.023)
	elif t<12.292:
		var q:=_glide(10.245,12.292)
		_camera(6,"controls",Vector3(-.214,1.842,-.184-.067*q),Vector3(-.431,1.492,-.783),45.623,.036)
	elif t<14.254:
		var q:=_glide(12.292,14.254)
		_camera(7,"tachometer",Vector3(-.204-.093*q,1.737,-.548),Vector3(-.349,1.611,-.853),29.16,.034)
	elif t<16.424:
		var q:=_glide(14.254,16.424)
		var p:=cat.anchor("map").global_position
		r.cut(8,"K26 map")
		r._frame(p+body.basis*Vector3(-.264+.164*q,.128,.318),p,r.frame_distance(35.164),.0,.028)
	elif t<19.837:
		var q:=_glide(16.424,19.837)
		cat._drive_pose(false)
		_camera(9,"headlamps",Vector3(2.151+.965*q,.473+.993*q,-5.11-1.011*q),Vector3(.063,1.239,-.328),43.196,.026)
	elif t<21.648:
		var q:=_glide(19.837,21.648)
		_camera(10,"wipers",Vector3(-.208,.0,0.)+Vehicle.EYE,Vector3(-.293,1.85+.216*q,-3.897),51.64,.016)
	else:
		var q:=_w(21.648,23.786)
		r.cut(11,"K26 driver")
		var lens:=cat.camera_anchor().global_transform
		var start_lens:=lens.translated_local(Vector3(.127,.016,-.013))
		start_lens.basis*=Basis(X,-.276)
		r._pose(start_lens.interpolate_with(lens,q),6.,lerpf(55.,v.stage.eye_fov,q),.0)
	v.stage.sky.update(v.truck.s,r.lens.global_position)

func cleanup()->void:
	for item in steps:item.visible=false
	singer.visible=false
	light.visible=false
	cat._started=false
	v.stage.snap_camera()
	v.render(.0,1.)
