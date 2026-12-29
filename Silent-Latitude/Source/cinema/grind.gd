extends Node3D
## The sparks use the camera clock. The bounce is calculated from impact
## velocity and elevation so it can be replayed at any frame rate.
const Smoke=preload("res://fx/grind.gdshader")
const Salt=preload("res://assets/machines/brine.png")
var sparks:MultiMesh
var chips:MultiMesh
var dust:MultiMesh
var gust:ShaderMaterial
var motes:=[]
var scales:=[]
var clouds:=[]
var lamp:OmniLight3D
var quiet:=false
var dim:=false

func _batch(count:int,body:Mesh,mat:Material,custom:=false)->MultiMesh:
	var inst:=MultiMeshInstance3D.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.use_custom_data=custom
	mesh.instance_count=count
	mesh.mesh=body
	mesh.custom_aabb=AABB(Vector3(-18.,-.315,-18.),Vector3(36.,11.,36.))
	inst.multimesh=mesh
	inst.material_override=mat
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mesh

func setup(point:Vector3,low:bool,reduce:bool)->void:
	dim=low
	quiet=reduce
	position=point
	var gen:=RandomNumberGenerator.new()
	gen.seed=921823
	var hot:=StandardMaterial3D.new()
	hot.vertex_color_use_as_albedo=true
	hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	hot.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var iron:=StandardMaterial3D.new()
	iron.vertex_color_use_as_albedo=true
	iron.metallic=.411
	iron.roughness=.552
	gust=ShaderMaterial.new()
	gust.shader=Smoke
	gust.set_shader_parameter("smoke",Salt)
	for k in 2:
		var pop:int=(66 if low else 143) if k else (138 if low else 363)
		var part:=_batch(pop,BoxMesh.new(),iron if k else hot)
		if k:chips=part
		else:sparks=part
		for i in pop:
			var ang:=gen.randf_range(-PI,PI)
			var outwards:=Vector3(sin(ang),.0,cos(ang))
			var p:=outwards*gen.randf_range(.338,.722)+Vector3.UP*gen.randf_range(.072,.516)
			var v:=outwards*gen.randf_range(1.46 if k else 3.971,7.711 if k else 13.776)+Vector3.UP*gen.randf_range(-.66,5.21 if k else 3.86)
			var start:=pow(gen.randf(),2.15)*.22
			var w:=gen.randf_range(.010,.052) if k else gen.randf_range(.003,.011)
			var end:=gen.randf_range(1.49,3.04) if k else gen.randf_range(.37,1.23)
			var land:=(v.y+sqrt(v.y*v.y+19.62*p.y))/9.81
			var direction:=Vector3(gen.randf_range(-.78,.69),gen.randf_range(-.84,.735),gen.randf_range(-1.,1.)).normalized()
			var set0:=scales if k else motes
			set0.append([p,v,start,w,end,land,direction,gen.randf_range(-43.,57.)])
			if k:part.set_instance_color(i,[Color("b3a793"),Color("463a32"),Color("d59b27"),Color("dad8cd")][i%4])
	var n:=57 if low else 117
	dust=_batch(n,QuadMesh.new(),gust,true)
	for j in n:
		var a:=gen.randf()*TAU
		var radial:=Vector3(sin(a),.0,cos(a))
		clouds.append([radial,gen.randf_range(.3,1.3),gen.randf_range(.0,.793),gen.randf_range(1.357,3.835),
			gen.randf_range(.828,2.844),gen.randf_range(.14,1.51),gen.randf_range(.94,2.96),gen.randf(),gen.randf(),gen.randf_range(-1.371,1.377)])
	lamp=OmniLight3D.new()
	lamp.light_color=Color("ffb15c")
	lamp.position=Vector3.UP*.582
	lamp.omni_range=8.714
	lamp.light_specular=.816
	lamp.shadow_enabled=false
	add_child(lamp)
	visible=false

func _shower(t:float,hard:bool,group:Array,m:MultiMesh)->void:
	var count:=0
	for row in group:
		var dt:float=t-row[2]
		if dt<.0 or dt>=row[4]:continue
		var p:Vector3=row[0]
		var v:Vector3=row[1]
		var fall:float=dt
		var width:float=row[3]
		var end:float=row[4]
		var land:float=row[5]
		var spin:Vector3=row[6]
		var speed:float=row[7]
		var n:=0
		while fall>land and n<6:
			p+=v*land+Vector3.DOWN*4.905*land*land
			p.y=.0
			v.y=absf(v.y-9.81*land)*.38
			v.x*=.611
			v.z*=.611
			fall-=land
			land=2.*v.y/9.81
			n+=1
		var here:=p+v*fall+Vector3.DOWN*4.905*fall*fall
		here.y=maxf(width*.36,here.y)
		var k:=1.-smoothstep(end*.67,end,dt)
		var b:=Basis.IDENTITY
		if hard:
			b=Basis(spin,(dt-fall)*speed+fall*speed*.35).scaled_local(Vector3(width*1.83,width*.37,width)*maxf(.018,k))
		else:
			var travel:=v+Vector3.DOWN*9.81*fall
			if travel.length_squared()<.007:continue
			b=Basis.looking_at(travel,Vector3.UP).scaled_local(Vector3(width,width,.033+.018*travel.length()))
			var hot:float=(.561 if quiet else 1.)*(1.-.738*dt/end)
			m.set_instance_color(count,Color(4.29*hot,hot*(1.421-.796*dt/end),.211*hot,k))
		m.set_instance_transform(count,Transform3D(b,here))
		count+=1
	m.visible_instance_count=count

func at(t:float,lens:Camera3D)->void:
	visible=t>=.0 and t<4.692
	if not visible:return
	_shower(t,false,motes,sparks)
	_shower(t,true,scales,chips)
	gust.set_shader_parameter("tick",t)
	var power:=exp(-5.044*t)
	var count:=0
	for slot in clouds:
		var dt:float=t-slot[2]
		var dur:float=slot[3]
		if dt<.0 or dt>dur:continue
		var ray:Vector3=slot[0]
		var speed:float=slot[4]
		var lift:float=slot[5]
		var w:float=slot[6]
		var rot:float=slot[9]
		var pos:=ray*(float(slot[1])+speed*(1.-exp(-dt*1.921)))+Vector3.UP*(.21+lift*(1.-exp(-dt*.752)))
		var size:=w*minf(1.37,.118+dt*1.216)
		var face:Basis=lens.global_basis*Basis(Vector3.BACK,dt*rot)
		var opacity:=.181*smoothstep(.0,.257,dt)*(1.-smoothstep(.23,1.,dt/dur))
		dust.set_instance_transform(count,Transform3D(face.scaled_local(Vector3.ONE*size),pos))
		dust.set_instance_custom_data(count,Color(slot[7],slot[8],opacity,power))
		count+=1
	dust.visible_instance_count=count
	lamp.light_energy=power*(1.828 if quiet else 6.952)
	lamp.visible=not dim and t<1.37
