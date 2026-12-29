extends RefCounted
## The mission camera can visit a distant work frame without changing the
## vehicle’s survey fix, choice flags, thrust, scoring clock or cable geometry.
const Map=preload("res://travel/trench/chart.gd")
const U=Vector3.UP
var r
var v
var o
var bell
var t:=.0
var clip:=""
var start:=.0
var pivot:=Transform3D.IDENTITY
var lamp:OmniLight3D
var edge:OmniLight3D
var cabin:Environment
var probe:SpotLight3D
var inside:=false
var delta:=.0
var initial:=Transform3D.IDENTITY

func prepare(reel)->void:
	r=reel
	v=r.route
	o=v.ocean
	start=v.elapsed
	bell=o.work.bell
	pivot=bell.global_transform
	initial=o.h42.global_transform
	r.lens.environment=o.surroundings
	r.lens.near=.026
	r.lens.far=o.camera.far
	r.blackout=.772
	r.tail=.0
	clip=r.clip
	match clip:
		"contact":
			r.duration=24.617
			r.fx_chain([[.177,"surge",-15.,.646],[1.937,"plate",-19.,.664],[3.091,"link_low",-11.,.739],
				[5.76,"creak",-17.,.679],[7.614,"spray",-19.,.514],[9.892,"plate",-12.,.581],
				[12.861,"bolt",-16.,1.21],[16.22,"creak",-14.,.794],[20.913,"link_low",-9.,.694],
				[21.829,"clicker",-10.,1.026],[23.423,"relay",-11.,.673]])
			for i in 3:
				r.fx(4.055+.44*i,"tap_"+str(1+i),-11.,.819)
				r.fx(13.976+.44*i,"tap_"+str(4+i),-4.,.971)
		"descent":
			r.duration=23.083
			r.beats=[[11.574,"station_diagnostics_8"]]
			r.fx_chain([[.218,"plate",-14.,.628],[1.719,"surge",-15.,.533],[3.613,"bolt",-11.,.577],
				[5.212,"creak",-10.,.863],[6.091,"gate_on",-12.,.746],[7.526,"ignition",-14.,.521],
				[8.762,"plate",-12.,.654],[10.378,"creak",-9.,.619],[11.322,"link_low",-14.,.744],
				[12.954,"bolt",-16.,.784],[14.412,"gate_off",-13.,.749],[16.633,"link",-16.,.698],
				[18.91,"surge",-12.,.629],[21.057,"clicker",-11.,.822],[22.016,"link_low",-12.,.919]])
	lamp=_lamp("89d1ff",6.383)
	edge=_lamp("ff9e5b",7.428)
	probe=SpotLight3D.new()
	r.add_child(probe)
	probe.light_color=Color("b4edff")
	probe.light_specular=.682
	probe.light_volumetric_fog_energy=.637
	probe.spot_angle=35.621
	probe.spot_angle_attenuation=1.311
	probe.spot_attenuation=.523
	probe.spot_range=15.31
	probe.shadow_enabled=r.quality==3
	cabin=Environment.new()
	cabin.background_mode=Environment.BG_COLOR
	cabin.background_color=Color("072331")
	cabin.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cabin.ambient_light_color=Color("71abc9")
	cabin.ambient_light_energy=.194
	cabin.tonemap_mode=Environment.TONE_MAPPER_ACES
	cabin.tonemap_exposure=1.037
	cabin.ssao_enabled=r.fast
	cabin.ssao_intensity=1.679
	cabin.ssao_power=1.498
	cabin.ssao_radius=.37
	cabin.glow_enabled=r.fast
	cabin.glow_intensity=.469
	cabin.glow_bloom=.052

func _lamp(tint:String,dist:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	r.add_child(l)
	l.light_color=Color(tint)
	l.omni_range=dist
	l.light_specular=.468
	l.light_volumetric_fog_energy=.369
	l.omni_attenuation=1.217
	l.light_energy=.0
	return l

func _u(a:float,b:float)->float:return clampf((t-a)/(b-a),.0,1.)
func _d(a:float,b:float)->float:return lerpf(_u(a,b),smoothstep(a,b,t),.261)

func _take(id:int,k:String,from:Vector3,to:Vector3,fov:float,blur:=.019,roll:=.0)->void:
	r.cut(id,k)
	r._frame(from,to,r.frame_distance(fov),roll if not r.reduced else .0,blur)

func _probe(eye:Vector3,aim:Vector3,w:float)->void:
	probe.visible=true
	probe.global_transform=Transform3D(Basis.looking_at(eye.direction_to(aim),U),eye)
	probe.light_energy=w

func _local(id:int,k:String,chair:int,travel:float,depth:float,zoom:=.0)->void:
	var ref:Transform3D=bell.global_transform*bell.camera_transform(k,chair)
	r.cut(id,"B6 "+k)
	r.mark(ref,bell.camera_fov(k)+zoom,depth,.031,Vector3(.017*travel,.0,.076*travel))

func cleanup()->void:
	o.h42.visible=true
	o.h42.global_transform=initial
	o.wildlife.visible=true
	for m in o.particles:m.visible=true
	probe.visible=false
	lamp.visible=false
	edge.visible=false
	v.render(.0,1.)

func sample(seconds:float)->void:
	t=seconds
	var remote:bool=(t>=3.451 and t<19.889) if clip=="contact" else t<18.176
	o.clock=start+t
	o.h42.visible=not remote
	o._pose(1.)
	probe.visible=false
	lamp.light_energy=.0
	edge.light_energy=.0
	inside=false
	if clip=="contact":_contact()
	else:_descent()
	var p:Vector3=r.lens.global_position
	r.lens.environment=cabin if inside else o.surroundings
	r.lens.near=.012 if inside else .019
	r.lens.far=18. if inside else o.camera.far
	o.wildlife.visible=not inside
	if remote:
		o.instrumentation.light_energy=.0
		var save:Transform3D=o.h42.transform
		o.h42.position=p
		o.work.sample(t,.0)
		o.h42.transform=save
		if clip=="contact" and t>=8.133:_cabin()
	o.wildlife.dive(p,t)
	o.bed.sample(t)
	o.yard.sample(t if remote else start,p)
	for i in o.clouds.size():
		var mat:ShaderMaterial=o.clouds[i]
		mat.set_shader_parameter("travel_time",t)
		mat.set_shader_parameter("power",.211 if remote else 1.)
		mat.set_shader_parameter("forward",-r.lens.global_basis.z)
		mat.set_shader_parameter("river",v.sub.water)
		mat.set_shader_parameter("kick",.0)
		mat.set_shader_parameter("scan",.0)
		if i!=2:o.particles[i].position=p
		o.particles[i].visible=not inside

func _pilot(id:int,a:float)->void:
	var u:=smoothstep(a,r.duration,t)
	var lens:Transform3D=o.camera.global_transform
	var tf:=lens.translated_local(Vector3(.026,-.066,-.062)*(1.-u))
	tf.basis*=Basis(Vector3.RIGHT,.159*(1.-u))
	r.cut(id,"pilot")
	r._pose(tf,9.,lerpf(49.582,o.camera.fov,u),.0)

func _cabin()->void:
	bell.visible=true
	bell.set_lights(.728,true)
	for i in 6:
		var a=o.work.divers[i]
		a.visible=true
		if i==0:bell.pose_passenger(a,1,"spoon",_u(13.296,15.696),t,{"window":1,"spoon":true})
		else:bell.pose_passenger(a,i+1,"sit",.0,t)
	if inside:
		var light:Vector3=bell.window_transform(1)*Vector3(-.248,1.657,-.392)
		lamp.global_position=pivot*light
		lamp.omni_range=1.338
		lamp.light_energy=.259
func _contact()->void:
	var boat:Transform3D=o.h42.global_transform
	if t<3.451:
		var q:=_d(.0,3.451)
		_take(0,"under ice",boat*Vector3(-3.926+1.93*q,.633+.261*q,2.425),boat*Vector3(.0,.448,.0),41.27,.027,-.063+.034*q)
		lamp.global_position=boat*Vector3(-1.962,1.684,.681)
		lamp.light_energy=1.173
		r.chip(.833,3.401,"冰下的六号钟","H–42   /   102 M","脐带缆    ·    东段",.491)
	elif t<6.839:
		var q:=_d(3.451,6.839)
		var node:Transform3D=o.work.service[0].clamps[0].global_transform
		var p:=node*Vector3(-.212+.232*q,.134,.0)
		_take(1,"clamp",node*Vector3(-.967+1.394*q,.912,-1.367+.425*q),p,46.723,.033)
		_probe(node*Vector3(-.871,1.634,-1.839),p,1.314)
		r.note(3.916,5.92,"〔 电缆深处的敲击声 〕")
	elif t<9.131:
		var q:=_d(6.839,9.131)
		var p:=pivot*Vector3(.0,2.067,.0)
		_take(2,"sink",p+Vector3(-7.761+1.879*q,1.89+1.477*q,-7.246),p,42.557,.016,.043-.083*q)
		_probe(p+Vector3(-2.551,6.614,-3.113),p,4.617)
	elif t<12.183:
		var q:=_d(9.131,12.183)
		var frame:Transform3D=pivot*bell.pane_transform(1)
		var p:=frame*Vector3(.0,.0,.076)
		_take(3,"glass",frame*Vector3(-.597+.683*q,.219-.119*q,1.929-.973*q),p,48.347,.036,.02*q)
		lamp.global_position=frame*Vector3(-.806,.318,1.041)
		lamp.omni_range=4.847
		lamp.light_energy=.323
	elif t<15.869:
		inside=true
		_local(4,"tap",1,.5-_u(12.183,15.869),.415,4.388)
	elif t<17.968:
		inside=true
		var target:Transform3D=pivot*bell.seat_transform(2)
		var q:=_d(15.869,17.968)
		_take(5,"brother",target*Vector3(.511-.362*q,1.178,-.924),target*Vector3(.0,1.126,-.038),44.463,.051)
	elif t<19.889:
		inside=true
		_local(6,"wheel",1,.5-_u(17.968,19.889),.827,.0)
	elif t<22.154:
		var q:=_d(19.889,22.154)
		_take(7,"receiver",boat*Vector3(1.631-.566*q,.747,1.485),boat*Vector3(.0,.446,.646),38.317,.042)
		lamp.global_position=boat*Vector3(1.098,1.238,1.634)
		lamp.omni_range=3.917
		lamp.light_energy=.958
		r.chip(20.089,22.12,"重复信号","H–42   /   被动声呐","三次敲击    ·    方向已标记",.261)
	else:_pilot(8,22.154)

func _descent()->void:
	var pivot0:Vector3=v.chart.drills[0][0]
	var hook:Vector3=Map.hook_location(v.chart.overhead[0],t,v.cursor)
	if t<4.538:
		var q:=_d(.0,4.538)
		var aim:=pivot0+Vector3(-1.26,.134-.948*q,.0)
		var a:=aim+Vector3(10.638-6.237*q,.675+1.87*q,-10.731)
		_take(0,"cage",a,aim,51.367,.017,-.046+.071*q)
		_probe(pivot0+Vector3(3.547,4.732,-3.327),pivot0+Vector3(.0,.0,1.387),3.736)
		r.chip(.827,4.336,"钻台基座","H–42   /   151 M","回收程序    ·    警戒状态",.61)
	elif t<7.731:
		var q:=_d(4.538,7.731)
		var p:=pivot0+Vector3(.0,-1.262,.0)
		_take(1,"auger",p+Vector3(3.108+.061*q,.857-1.638*q,2.471-.529*q),p,46.821,.039)
		lamp.global_position=p+Vector3(1.271,.746,1.935)
		lamp.light_energy=1.74
		edge.global_position=p+Vector3(1.554,3.618,-1.231)
		edge.light_energy=.88
	elif t<10.637:
		var q:=_d(7.731,10.637)
		var root:Vector3=v.chart.overhead[0][0]
		var p:=root+Vector3(2.732+q,1.97,-6.793)
		_take(2,"sweep",p,root.lerp(hook,.743),51.842,.02)
		_probe(root+Vector3(-3.472,4.51,-3.23),hook,5.872)
	elif t<13.515:
		var q:=_d(10.637,13.515)
		var p:=hook+Vector3(.0,-.543,.0)
		_take(3,"pin",p+Vector3(-1.83+q*.38,1.134-1.176*q,-2.747),p,41.928,.045)
		lamp.global_position=p+Vector3(-.996,1.143,-1.274)
		lamp.light_energy=1.193
		edge.global_position=p+Vector3(1.23,2.369,-1.274)
		edge.light_energy=.93
	elif t<16.758:
		var q:=_d(13.515,16.758)
		var p:=pivot*Vector3(.0,2.713,.0)
		_take(4,"fall",p+Vector3(3.684,-.684-1.315*q,4.968),p+Vector3(.0,1.136-1.743*q,.0),48.142,.031)
		_probe(p+Vector3(-1.835,5.323,3.137),p,3.641)
	elif t<18.176:
		var q:=_d(16.758,18.176)
		var p:=pivot*Vector3(.251,1.38,-1.971)
		_take(5,"mate",p+Vector3(-2.622+.44*q,.489-.119*q,-1.774),p,41.196,.037)
		lamp.global_position=p+Vector3(-1.478,.546,-1.246)
		lamp.light_energy=.867
	elif t<20.826:
		var q:=_d(18.176,20.826)
		var boat:Transform3D=o.h42.global_transform
		_take(6,"overhead",boat*Vector3(-1.839+1.732*q,1.826,-2.83),boat*Vector3(.027,.318,.817),42.695,.022)
		lamp.global_position=boat*Vector3(-1.41,1.855,-.839)
		lamp.light_energy=.842
	else:_pilot(7,20.826)
