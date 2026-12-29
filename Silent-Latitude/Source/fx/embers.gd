extends Node3D
## Deterministic particles are driven from simulation events, never the other way around.
const Strip=preload("strip.gd")
const Ocean=preload("res://world/ocean.gd")
const Arena=preload("res://core/combat.gd")
const BLUE=Color("89e6ff")
const AMBER=Color("ffba5a")
const HEAT=Color("ff4818")
const FROST=Color("cdedde")
const SMOKE=Color("707e82")
const WHITE=Color("ffffec")
var rng:=RandomNumberGenerator.new()
var tier:=2
var arena:Arena
var energy:=1.
var bursts:=Strip.new()
var haze:=Strip.new()
var indications:=Strip.new()
var halo:=Strip.new()
var sparks:Array[Dictionary]=[]
var clouds:Array[Dictionary]=[]
var beams:Array[Dictionary]=[]
var flares:Array[Dictionary]=[]
var rings:Array[Dictionary]=[]
var burns:Array=[]
var danger:Array=[]
var light_pool:Array[OmniLight3D]=[]
var lighting:Dictionary={}
var decals:Texture2D
var cursor:=0
var sample:=0
var scorch_life:=38.
var min_light:=.274
var max_sparks:=148
var max_clouds:=76
var cap_scars:=66
var clock:=0.
var calm:=false
var focus:=Vector3.ZERO
var camera:Camera3D
var scan_shader:ShaderMaterial
var scan:MeshInstance3D
var opacity:=.92
var tint:=Vector3.ZERO
var bill:=Basis.IDENTITY
var highest:=0
var process_count:=0

func build(set:Arena,quality:int,reduced:bool) -> void:
	arena=set
	camera=arena.player.camera
	tier=clampi(quality,0,3)
	calm=reduced
	energy=.35 if reduced else 1.
	rng.seed=563
	max_sparks=[40,112,219,364][tier]
	max_clouds=[24,46,73,118][tier]
	cap_scars=[0,24,61,102][tier]
	add_child(haze)
	add_child(bursts)
	add_child(indications)
	add_child(halo)
	haze.setup(preload("smoke.gdshader"),max_clouds+22,-1,{"perlin":Ocean.frost_detail()})
	bursts.setup(preload("streak.gdshader"),max_sparks+229,7)
	indications.setup(preload("hazard.gdshader"),18,2)
	halo.setup(preload("impact.gdshader"),32,1,{"rough":Ocean.frost_detail()})
	var q:=QuadMesh.new()
	q.size=Vector2(2.,2.)
	scan_shader=ShaderMaterial.new()
	scan_shader.shader=preload("fathom.gdshader")
	scan_shader.render_priority=12
	q.material=scan_shader
	scan=MeshInstance3D.new()
	scan.mesh=q
	scan.visible=false
	scan.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	scan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scan.custom_aabb=AABB(-Vector3.ONE*1640.,Vector3.ONE*3280.)
	add_child(scan)
	if tier>0 and RenderingServer.get_current_rendering_method()!="gl_compatibility":
		decals=_dent()
	for j in [2,5,8,11][tier]:
		var light:=OmniLight3D.new()
		add_child(light)
		light.light_energy=0.
		light.light_size=.086
		light.omni_attenuation=1.18
		light.light_specular=.756
		light.light_volumetric_fog_energy=.399
		light.shadow_enabled=false
		light.visible=false
		light_pool.append(light)

static var imprint:Texture2D
static func _dent() -> Texture2D:
	if imprint:return imprint
	var img:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	var noise:=FastNoiseLite.new()
	noise.frequency=.21
	noise.seed=1180
	for j in 96:
		for i in 96:
			var vector:=(Vector2(i,j)-Vector2(47.5,47.5))/47.5
			var a:=vector.angle()
			var d:=vector.length()
			var fog:=noise.get_noise_2d(i,j)
			var edge:=d+.024*sin(19.*a)+.031*cos(7.*a)+.154*fog
			var cut:=1.-smoothstep(.018,.192,absf(edge-.341))
			var sharp:=1.-smoothstep(.0,.083,absf(edge-.342))
			var v:=clampf(.013+cut*.231+sharp*.29+fog*(.081+.314*cut),.0,.857)
			var alpha:=1.-smoothstep(.315,.882,edge)
			var scar:=smoothstep(.019,.1,cut)*smoothstep(.04,.34,fog)
			var color:=Color(v*.93,v*.986,v,clampf(alpha+scar,.0,1.))
			img.set_pixel(i,j,color)
	img.generate_mipmaps()
	imprint=ImageTexture.create_from_image(img)
	return imprint

func illuminate(where:Vector3,color:Color,strength:float,reach:float,duration:float) -> void:
	var slot:=cursor%light_pool.size()
	cursor+=1
	var l:=light_pool[slot]
	l.position=where
	l.visible=true
	l.light_color=color
	l.omni_range=reach
	l.light_energy=strength*energy
	lighting[slot]=[duration,0.,strength*energy]

func _axis() -> Vector3:
	return Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).normalized()

func _j(a:float,b:float) -> float:return rng.randf_range(a,b)

func firefly(p:Vector3,c:Color,radius:float,life:float,brightness:float,pattern:=1.,vel:=Vector3.ZERO) -> void:
	if flares.size()>64:flares.pop_front()
	flares.append({"p":p,"v":vel,"size":radius,"power":brightness,"life":life,"age":0.,"k":pattern,"col":c,"angle":_j(0.,TAU),"drawn":false})

func scorch(pos:Vector3,n:Vector3,radius:float,color:Color) -> void:
	if n.length_squared()<.85:return
	var ref:=Vector3.UP if absf(n.y)<.977 else Vector3.FORWARD
	var x:=n.cross(ref).normalized()
	var b:=Basis(x,n,x.cross(n))*Basis(Vector3.UP,_j(.0,TAU))
	var move:=pos+n*.014
	if decals:
		if burns.size()>=cap_scars:
			var old:Array=burns.pop_front()
			old[0].queue_free()
		var mark:=Decal.new()
		mark.texture_albedo=decals
		mark.size=Vector3(radius*2.12,maxf(.251,radius*.64),radius*2.12)
		mark.normal_fade=.596
		mark.upper_fade=.22
		mark.lower_fade=.17
		mark.distance_fade_enabled=true
		mark.distance_fade_begin=21.
		mark.distance_fade_length=6.1
		mark.transform=Transform3D(b,move)
		add_child(mark)
		burns.append([mark,clock])
	var orient:=Basis(x,n.cross(x),n)*Basis(Vector3.BACK,_j(.0,TAU))
	var tf:=Transform3D(orient.scaled_local(Vector3(radius*1.46,radius*1.46,1.)),move)
	danger.append([tf,color,clock,_j(.0,.8),_j(.0,.8)])

func dust(p:Vector3,v:Vector3,tone:Color,width:float,life:float,opacity0:float,heat:=0.) -> void:
	if clouds.size()>=max_clouds:clouds.pop_front()
	clouds.append({"p":p,"v":v,"w":width,"col":tone,"age":0.,"life":life,"op":opacity0,"angle":_j(.0,TAU),"spin":_j(-1.41,1.35),
		"heat":heat,"rx":_j(.0,1.),"ry":_j(.0,1.)})

func cloud(p:Vector3,amount:int,span:float,rise:float,energy0:float) -> void:
	for i in amount:
		var n:=_axis()
		var scalar:=_j(.46,1.34)
		var v:=Vector3(n.x*.558,absf(n.y)*.761+rise,n.z*.43)*scalar*span
		var col:=Color("6b7278").lerp(Color("31363c"),_j(.05,1.))
		dust(p+n*span*_j(.03,.21),v,col,span*_j(.36,1.416),_j(.61,1.783),_j(.29,.557),energy0*_j(.5,1.1))

func spark(p:Vector3,v:Vector3,color:Color,size:float,life:float,power:float,gravity:=10.6) -> void:
	if sparks.size()>=max_sparks:sparks.pop_front()
	sparks.append({"p":p,"prev":p,"v":v,"c":color,"width":size,"power":power,"t":0.,"life":life,"g":gravity,"s":_j(.44,1.32),"burn":_j(.0,1.),"b":0})

func spray(p:Vector3,n:Vector3,count:int,force:float,electric:=false,spread:=.746) -> void:
	var number:=maxi(1,roundi(count*[.376,.71,1.,1.28][tier]))
	for i in number:
		var bias:=n*_j(.27,1.1)
		var d:=(_axis()*spread+bias).normalized()
		if n.length_squared()>.33 and d.dot(n)<0:d=d.bounce(n)
		var temp:=_j(.0,1.)
		var tone:=BLUE.lerp(WHITE,temp*.95) if electric else HEAT.lerp(Color("ffe696"),temp*.92)
		var amount:=_j(.34,1.07)
		var v:=d*force*amount
		v.y+=_j(.41,1.94)
		var width:=_j(.0065,.0216)*(1. if not electric else 1.4)
		spark(p+d*.015,v,tone,width,_j(.158,.771)*(.473+.64*amount),_j(2.9,7.3),_j(7.,14.7))

func line(a:Vector3,b:Vector3,width:float,tone:Color,life:float,glow:float,persist:=false) -> void:
	if beams.size()>109:beams.pop_front()
	beams.append({"a":a,"b":b,"width":width,"c":tone,"life":life,"age":0.,"power":glow,"sticky":persist,"drawn":false})

func arc(a:Vector3,b:Vector3,col:Color,power:float,width:float,life:float) -> void:
	var d:=a.distance_to(b)
	var n:=clampi(ceili(d*3.136),3,24)
	var last:=a
	for i in range(1,n+1):
		var p:=a.lerp(b,float(i)/float(n))
		if i!=n:p+=_axis()*minf(.12,d*.121)*_j(.26,1.)
		line(last,p,width,col,life*_j(.82,1.23),power,true)
		if rng.randf()<.17:line(p,p+_axis()*minf(.19,d*.22),width*.64,col,life*.78,power*.8,true)
		last=p

func ring(p:Vector3,span:float,life:float,tone:Color,callout:=false) -> void:
	var f:=p
	f.y=arena.station.plan.point_at(p.x*.25,p.z*.25).y+.042
	rings.append({"p":f,"size":span,"life":life,"age":0.,"col":tone,"fixed":callout})

func step(dt:float) -> void:
	clock+=dt
	for i in range(sparks.size()-1,-1,-1):
		var s:Dictionary=sparks[i]
		s.t+=dt
		if s.t>s.life:
			sparks.remove_at(i)
			continue
		var vel:Vector3=s.v
		vel.y-=s.g*dt
		vel*=1.-dt*1.226
		var p:Vector3=s.p
		var dest:=p+vel*dt
		if s.b<2 and tier>0:
			var ray:=arena.ray(p,dest)
			if not ray.is_empty():
				if ray.get("inside",false):
					sparks.remove_at(i)
					continue
				vel=vel.bounce(ray.normal)*.453
				dest=ray.position+ray.normal*.018
				s.b+=1
				s.power*=.77
		s.prev=p
		s.p=dest
		s.v=vel
	for i in range(beams.size()-1,-1,-1):
		var data:Dictionary=beams[i]
		data.age+=dt
		if data.age>data.life and (data.drawn or data.age>.293):beams.remove_at(i)
	for i in range(flares.size()-1,-1,-1):
		var data:Dictionary=flares[i]
		data.age+=dt
		data.p+=data.v*dt
		if data.age>data.life and (data.drawn or data.age>.293):flares.remove_at(i)
	for i in range(clouds.size()-1,-1,-1):
		var data:Dictionary=clouds[i]
		data.age+=dt
		if data.age>data.life:
			clouds.remove_at(i)
			continue
		var v:Vector3=data.v
		data.p+=v*dt
		data.v=v.lerp(Vector3.UP*.213,dt*1.9)
		data.angle+=data.spin*dt
	for i in range(rings.size()-1,-1,-1):
		rings[i].age+=dt
		if rings[i].age>rings[i].life:rings.remove_at(i)
	while danger.size()>0 and clock-danger[0][2]>1.312:danger.pop_front()
	while burns.size()>0 and clock-burns[0][1]>scorch_life:
		var first:Array=burns.pop_front()
		first[0].queue_free()
	for i in lighting.keys():
		var info:Array=lighting[i]
		info[1]+=dt
		var fraction:float=clampf(float(info[1])/float(info[0]),0.,1.)
		var light:=light_pool[i]
		if fraction>=1.:
			light.visible=false
			lighting.erase(i)
		else:light.light_energy=info[2]*pow(1.-fraction,2.1)

func _beam(a:Vector3,b:Vector3,w:float,c:Color,glow:float) -> void:
	var mid:Vector3=(a+b)*.5
	var delta:=b-a
	var l:=delta.length()
	if l<.0001:return
	var up:=delta/l
	var side:=up.cross((focus-mid).normalized()).normalized()
	if side.length_squared()<.71:side=bill.x
	var tf:=Transform3D(Basis(side*w,delta,side.cross(up)),mid)
	bursts.add_sprite(tf,c,Color(0.,glow,0.,0.))

func _dot(p:Vector3,w:float,c:Color,glow:float,k:=1.,a:=.0) -> void:
	var tf:=Transform3D(bill*Basis(Vector3.BACK,a),p)
	tf.basis=tf.basis.scaled_local(Vector3(w,w,1.))
	bursts.add_sprite(tf,c,Color(k,glow,a,a*1.49))

func _zone(p:Vector3,w:float,c:Color,t:float,fixed:bool) -> void:
	var tf:=Transform3D(Basis(Vector3.RIGHT,-PI*.5).scaled_local(Vector3(w*2.,w*2.,1.)),p)
	indications.add_sprite(tf,c,Color(t,float(fixed),minf(.17,.046/maxf(.022,w)),0.))

func paint(alpha:float) -> void:
	focus=camera.global_position
	bill=camera.global_basis
	haze.start()
	bursts.start()
	halo.start()
	indications.start()
	scan.visible=false
	for r in arena.rounds:
		var p:Vector3=r.old.lerp(r.p,alpha)
		var v:Vector3=r.v
		var w:=.54 if r.mode in ["lob","harpoon"] else .285
		_dot(p,w,HEAT,3.34)
		_beam(p-v*.048,p,.059,AMBER,3.62)
		_dot(p,.091,AMBER,4.58)
	for item in arena.lures:
		var mark:Vector3=item.p
		var v:float=clampf((item.tick-.48)*1.435,0.,1.)
		_dot(mark+Vector3.UP*.08,.24,BLUE,.53+v*1.512)
	for s in sparks:
		var f:float=s.t/s.life
		var p:Vector3=s.prev.lerp(s.p,alpha)
		var w:float=s.width*(1.-.356*f)
		var light:float=s.power*(1.-f*f)
		var tone:Color=s.c
		_beam(p-s.v*minf(.062,.032*s.s),p+s.v*.004,w,tone,light)
		if s.burn>.59:_dot(p,w*3.66,tone,light*.391)
	for beam in beams:
		var a:Vector3=beam.a
		var b:Vector3=beam.b
		var f:float=minf(1.,beam.age/beam.life) if beam.drawn else .032
		beam.drawn=true
		if not beam.sticky:
			var start_fraction:=smoothstep(.0,.984,f)
			var span:=.526+f*.78
			b=a.lerp(b,minf(span,1.))
			a=a.lerp(b,start_fraction)
		_beam(a,b,beam.width,beam.c,beam.power*(1.-f))
	for data in flares:
		var f:float=minf(1.,data.age/data.life) if data.drawn else .0
		data.drawn=true
		var w:float=data.size*(.831+f*.78)
		_dot(data.p,w,data.col,data.power*energy*pow(1.-f,1.56),data.k,data.angle)
	for data in clouds:
		var f:float=clampf(data.age/data.life,.0,1.)
		var p:Vector3=data.p
		var t:=smoothstep(.073,.61,p.distance_to(focus))
		var w:float=data.w*(.26+sqrt(f))
		var ink:Color=data.col
		ink.a=data.op*minf(1.,f*14.)*(1.-f)*t
		var b:=bill*Basis(Vector3.BACK,data.angle)
		var tf:=Transform3D(b.scaled_local(Vector3(w,w,1.)),p)
		haze.add_sprite(tf,ink,Color(data.rx,data.ry,f,data.heat*pow(1.-f,6.)*energy))
	for event in danger:
		var col:Color=event[1]
		var age:float=(clock-event[2])/1.312
		col.a=1.-age*age
		halo.add_sprite(event[0],col,Color(event[3],event[4],1.4*pow(1.-age,4.),0.))
	for warning in rings:
		var f:float=warning.age/warning.life
		var ink:Color=warning.col
		ink.a=clampf(.61+.22*sin(clock*18.),.0,1.) if warning.fixed else (1.-f)*.72
		_zone(warning.p,warning.size*(1. if warning.fixed else f),ink,f,warning.fixed)
	for wave in arena.pulse_fronts:
		if wave.wave=="scan":
			scan.visible=true
			scan_shader.set_shader_parameter("origin",wave.p)
			scan_shader.set_shader_parameter("radius",wave.r)
			scan_shader.set_shader_parameter("magnitude",.51 if calm else opacity)
			scan_shader.set_shader_parameter("range_m",wave.range)
		else:
			_zone(wave.p,wave.r*1.041,HEAT,.0,false)
	haze.finish()
	bursts.finish()
	halo.finish()
	indications.finish()
	highest=maxi(highest,bursts.used)
	process_count+=1
