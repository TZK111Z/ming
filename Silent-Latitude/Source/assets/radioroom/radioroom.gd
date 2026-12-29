extends Node3D
## Kestrel, 04 Nov 2038. All movement is a function of the external editing clock.
## +Z towards the operator. Desk surface at Y=0, print line at C.
const PATH:="res://assets/radioroom/"
const X:=Vector3.RIGHT
const U:=Vector3.UP
const C:=Vector3(.0,.196,.0)
const D:=Vector3(.0,.8,-.6)
const N:=Vector3(.0,.6,.8)
const ADVANCE:=.00582
const LEFT:=-.084
const DOWN:=23.22
const START:=[1.51,2.76,4.40,6.85,9.30,11.75,14.20,16.65,19.10,21.17]
const LENGTH:=[.93,1.29,1.72,1.72,1.72,1.72,1.72,1.72,1.62,1.18]
const CUTS:=[.0,1.51,2.74,4.40,5.35,6.85,7.80,9.30,10.25,11.75,12.70,14.20,15.15,16.65,17.60,19.10,21.17,22.48,23.98,28.]
var _ocean:ShaderMaterial
var _windows:ShaderMaterial
var _landscape:MeshInstance3D
var _glass:MeshInstance3D
var _env:=Environment.new()
var _film:=CameraAttributesPractical.new()
var _rigs:Dictionary={}
var _finish:ShaderMaterial
var _stock:ShaderMaterial
var _ink:ShaderMaterial
var _grain:Texture2D
var _pages:Array[Texture2D]=[]
var _copy:=-1
var _ready_for_wire:=false
var _desk:SpotLight3D
var _moon:OmniLight3D
var _soft:OmniLight3D
var _led:OmniLight3D
var _level:=0.
var _last_quality:=-1

func duration()->float:
	return 28.

func setup()->void:
	if _ready_for_wire:return
	_grain=load(PATH+"surface.png")
	_pages=[load(PATH+"amendment.png"),load(PATH+"roll_call.png")]
	_finish=_coat("finish")
	_finish.set_shader_parameter("atlas",load(PATH+"badges.png"))
	_finish.set_shader_parameter("watch",load(PATH+"watch.png"))
	_stock=_coat("paper")
	_ink=_coat("ribbon")
	_mount("telex")
	_mount("wire_room")
	_mount("wheelhouse")
	_sheet(false)
	_sheet(true)
	_room()
	_weather()
	_ready_for_wire=true
	pose(0.,true)

func _coat(key:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=load(PATH+key+".gdshader")
	mat.set_shader_parameter("grain",_grain)
	return mat

func _mount(key:String)->void:
	var module:Node3D=(load(PATH+key+".glb") as PackedScene).instantiate()
	module.name=key.to_pascal_case()
	add_child(module)
	for item in module.find_children("*","MeshInstance3D",true,false):
		item.material_override=_finish
		# Bevel, lettering and carriage pins are visible from this close.
		item.lod_bias=32.
		item.extra_cull_margin=.15
	var sk:Skeleton3D=module.find_children("*","Skeleton3D",true,false)[0]
	var axis:=sk.get_bone_global_rest(0).basis
	var back:=axis.inverse()
	for i in range(1,sk.get_bone_count()):
		_rigs[str(sk.get_bone_name(i))]=[sk,i,axis,back,sk.get_bone_rest(i).origin]

func _joint(key:String,rotation_basis:=Basis.IDENTITY,offset:=Vector3.ZERO)->void:
	var rig:Array=_rigs[key]
	var sk:Skeleton3D=rig[0]
	var axis:Basis=rig[2]
	var back:Basis=rig[3]
	sk.set_bone_pose_rotation(rig[1],(back*rotation_basis*axis).orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_position(rig[1],rig[4]+back*offset)

func _sheet(cloth:bool)->void:
	var vs:=PackedVector3Array()
	var ns:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var cols:=260 if cloth else 26
	var rows:=1 if cloth else 56
	for r in rows+1:
		var v:float=-.0059+.00275*(2*r-1) if cloth else (r-26)*.0028 if r<26 else (r-26)*.00378
		var roll:=.027
		var vec:=C+D*v
		var normal:=N
		if cloth:vec+=N*.00157
		elif v<.0:
			vec=C+roll*(D*sin(v/roll)+N*(cos(v/roll)-1.))
			normal=D*sin(v/roll)+N*cos(v/roll)
		for j in cols+1:
			var x:=j/float(cols)
			vs.push_back(vec+X*((x-.5)*(.216 if cloth else .2)))
			ns.push_back(normal)
			uv.push_back(Vector2(x,float(r) if cloth else -v))
			if j>0 and r>0:
				var i:=vs.size()-1
				idx.append_array(PackedInt32Array([i-cols-2,i-1,i,i-cols-2,i,i-cols-1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vs
	arrays[Mesh.ARRAY_NORMAL]=ns
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var paper:=MeshInstance3D.new()
	paper.name="CarbonRibbon" if cloth else "Dispatch"
	paper.mesh=mesh
	paper.material_override=_ink if cloth else _stock
	paper.extra_cull_margin=.014
	add_child(paper)

func _omni(p:Vector3,tint:Color,power:float,radius:float,falloff:=1.0)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.light_color=tint
	light.light_energy=power
	light.omni_range=radius
	light.omni_attenuation=falloff
	light.position=p
	add_child(light)
	return light

func _room()->void:
	_env.background_mode=Environment.BG_COLOR
	_env.background_color=Color("274659")
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color=Color("92b8d6")
	_env.ambient_light_energy=.43 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else .241
	_env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	_env.tonemap_mode=Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure=1.16
	_env.tonemap_white=6.
	_env.glow_enabled=true
	_env.glow_intensity=.396
	_env.glow_strength=.874
	_env.glow_bloom=.021
	_env.glow_hdr_threshold=1.19
	_env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	_env.ssao_radius=.059
	_env.ssao_intensity=1.39
	_env.ssao_power=1.21
	_env.ssao_detail=.89
	_env.ssao_light_affect=.28
	_env.ssao_ao_channel_affect=.11
	_env.ssao_horizon=.037
	_env.ssao_sharpness=.836
	_desk=SpotLight3D.new()
	_desk.name="BakeliteDeskLamp"
	add_child(_desk)
	var p:=Vector3(.230,.542,.224)
	_desk.transform=Transform3D(Basis.looking_at(C-p,U),p)
	_desk.light_color=Color("ffd2a1")
	_desk.spot_attenuation=1.79
	_desk.spot_angle=54.2
	_desk.spot_angle_attenuation=.62
	_desk.spot_range=1.52
	_desk.shadow_bias=.013
	_desk.shadow_normal_bias=.267
	_desk.shadow_blur=1.36
	_desk.light_specular=.712
	_desk.shadow_opacity=.79
	_desk.light_size=.008
	_moon=_omni(Vector3(-.234,.663,-.414),Color("85c6f2"),1.66,1.89,1.16)
	_moon.name="Window"
	_moon.shadow_normal_bias=.747
	_moon.light_specular=.529
	_moon.shadow_bias=.03
	_moon.shadow_opacity=.56
	_soft=_omni(Vector3(-.19,.512,.56),Color("c6d3e1"),.178,1.23,1.15)
	_soft.name="PaperBounce"
	_soft.light_specular=.303
	_omni(Vector3(.191,.519,.259),Color("ffbe77"),.041,.332,1.13)
	_omni(Vector3(.647,.328,.469),Color("ffba78"),.307,.967,1.1)
	_led=_omni(Vector3(.162,.231,.014),Color("42ffbf"),.0,.24,1.1)
	_led.name="ArchiveIndicator"

func _dial_cover()->void:
	var varnish:=_coat("lacquer")
	for pane in [
		[Vector3(-.548,.385,.1094),Vector2(.117,.057)],
		[Vector3(-.402,.390,.1027),Vector2(.112,.037)],
		[Vector3(-.550,.250,.1027),Vector2(.131,.041)],
		[Vector3(-.438,.249,.1027),Vector2(.064,.026)],
		[Vector3(-.544,.123,.1027),Vector2(.108,.035)]
	]:
		var panel:=MeshInstance3D.new()
		var glass:=QuadMesh.new()
		glass.size=pane[1]
		panel.mesh=glass
		panel.position=pane[0]
		panel.material_override=varnish
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)

func _weather()->void:
	_dial_cover()
	var sky:=Sky.new()
	var dome:=_coat("sky")
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":dome.set_shader_parameter("display_gamma",.45)
	sky.sky_material=dome
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	_env.sky=sky
	_env.background_mode=Environment.BG_SKY
	_env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	_ocean=_coat("ocean")
	_windows=_coat("rain")
	var plane:=PlaneMesh.new()
	plane.size=Vector2(350.,161.)
	plane.subdivide_width=158
	plane.subdivide_depth=96
	_landscape=MeshInstance3D.new()
	_landscape.name="Windward"
	_landscape.mesh=plane
	_landscape.position=Vector3(0.,-4.15,-84.)
	_landscape.material_override=_ocean
	_landscape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_landscape)
	var glazing:=QuadMesh.new()
	glazing.size=Vector2(2.673,.992)
	_glass=MeshInstance3D.new()
	_glass.name="SaltSpray"
	_glass.mesh=glazing
	_glass.position=Vector3(.0,.780,-.448)
	_glass.material_override=_windows
	_glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_omni(Vector3(-.524,.366,.19),Color("ffab55"),.027,.29,1.01)
	_omni(Vector3(.981,.578,-.269),Color("ffaa63"),.117,.71,1.16)
	_omni(Vector3(-.624,.479,-2.117),Color("aacff6"),1.139,3.4,.98)
	_omni(Vector3(1.4,.927,-2.941),Color("fc994c"),1.71,2.06,.981)

func _quality(value:int)->void:
	if _last_quality==value:return
	_last_quality=value
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	_env.ssao_enabled=value>1 and forward
	_desk.shadow_enabled=value>0
	_moon.shadow_enabled=value>1

## The carriage makes a full return before the ratchet advances to a fresh line.
## No per-frame integration; the ribbon never drifts from its imprint after seeking.
func mechanism(seconds:float,crew:bool)->Dictionary:
	var t:=clampf(seconds,.0,28.)
	var row:=0
	for i in range(1,10):
		if t<START[i]:break
		row=i
	var u:=t-float(START[row])
	var span:=float(LENGTH[row])
	var lead:=clampf(u/span,.0,1.)
	var is_name:=row>=2 and row<8
	var end_x:=.082 if row!=9 else (-.008 if crew else .025)
	var x:=lerpf(LEFT,end_x,lead)
	if is_name:
		x=lerpf(LEFT,.0176,clampf(u/.87,.0,1.)) if u<=.87 else lerpf(.0176,end_x,clampf((u-.87)/.85,.0,1.))
	var stride:=.235 if row<2 else .342 if row<9 else .313
	var after:=u-span
	var back:=smoothstep(.017,stride,after)
	var head:=lerpf(x,LEFT,back)
	var feed:=ADVANCE*row+smoothstep(.089,stride+.043,after)*(.017 if row==9 else ADVANCE)
	var hit:=smoothstep(-.023,.013,u)*(1.-smoothstep(-.009,.029,after))
	var stepper:=fposmod(36.*u+row*.347,1.)
	var pin:=smoothstep(.12,.49,stepper)*(1.-smoothstep(.49,.961,stepper))*hit
	var advance:=row*.166+(x-LEFT)
	var flutter:=sin(71.*after)*smoothstep(.086,.21,after)*(1.-smoothstep(stride,stride+.146,after))
	var red:=0.
	if row==0:red=1.-smoothstep(-.061,-.057,x)
	if is_name:red=1.-smoothstep(-.075,-.068,x)
	if row==8:
		for band in [Vector2(-.053,-.044),Vector2(.007,.013),Vector2(.059,.069)]:
			red+=smoothstep(band.x-.0015,band.x,x)*(1.-smoothstep(band.y,band.y+.0015,x))
	var travel:=smoothstep(22.55,23.04,t)*(1.-smoothstep(23.53,23.96,t))
	var press:=smoothstep(23.07,DOWN,t)*(1.-smoothstep(23.39,23.51,t))
	var done:=1. if t>=DOWN else .0
	var lamp:=smoothstep(.463,.681,t)*(1.-smoothstep(22.42,22.86,t))*(.87+.13*sin(t*164.))
	var level:=.071+lamp*(.433+.113*sin(33.*t)+.117*cos(12.7*t)+.173*hit)
	return {"row":row,"head":head,"extent":x,"feed":feed,"hit":hit,"advance":advance,
		"pin":pin,"flutter":flutter,"red":red,"travel":travel,"press":press,"done":done,
		"level":level,"lamp":lamp,"ink":smoothstep(DOWN-.006,DOWN,t)}

func pose(seconds:float,crew:bool)->void:
	if not _ready_for_wire:setup()
	var t:=clampf(seconds,.0,28.)
	var k:=mechanism(t,crew)
	var feed:float=k.feed
	var shift:float=k.advance
	var e:float=k.pin
	var stamp:float=k.press
	var hit:float=k.hit
	if _copy!=int(crew):
		_copy=int(crew)
		_stock.set_shader_parameter("page",_pages[_copy])
	_stock.set_shader_parameter("telegraph",Vector4(feed,k.row,k.extent,k.ink))
	_stock.set_shader_parameter("flutter",k.flutter)
	_ink.set_shader_parameter("stroke",Vector4(k.head,hit*(.932+.068*e),shift,k.red))
	_joint("Carrier",Basis.IDENTITY,X*float(k.head)-D*(.00021*e))
	_joint("Hammer",Basis.IDENTITY,-N*.00254*e+D*(.00032*e))
	_joint("Feed",Basis(X,-feed/.027))
	for i in 2:
		var side:=str(i)
		_joint("Pinch"+side,Basis(X,feed/.00837))
		_joint("Spool"+side,Basis(U,-shift*.117/.02395))
		_joint("Guide"+side+"0",Basis(U,shift*.117/.004))
		_joint("Guide"+side+"1",Basis(U,-shift*.117/.004))
	_joint("Validation",Basis.IDENTITY,-X*(.06926*float(k.travel)))
	_joint("Seal",Basis.IDENTITY,-N*(.02595*stamp))
	_level=k.level
	_joint("Monitor",Basis(Vector3.BACK,.43-.868*_level))
	_joint("Second",Basis(Vector3.BACK,-TAU*t/60.))
	_windows.set_shader_parameter("clock",t)
	_ocean.set_shader_parameter("clock",t)
	var sign_off:=smoothstep(23.22,23.271,t)
	var pulse:=smoothstep(.67,.78,sin(t*3.1))
	var supply:=.989+.007*sin(t*7.21)+.004*cos(t*31.41)-e*.007
	_finish.set_shader_parameter("relay",Vector4(_level,k.lamp,sign_off,pulse))
	_finish.set_shader_parameter("supply",supply)
	_desk.light_energy=.298*supply
	_led.light_energy=.018*sign_off
	_moon.light_energy=1.183+.067*sin(t*.941)

func shot_at(seconds:float)->int:
	var shot:=0
	for i in range(1,CUTS.size()-1):
		if seconds<float(CUTS[i]):break
		shot=i
	return shot

func _take(seconds:float)->Array:
	var i:=shot_at(seconds)
	var t:=clampf(seconds,.0,28.)
	var u:float=clampf((t-CUTS[i])/(CUTS[i+1]-CUTS[i]),.0,1.)
	var ease:=smoothstep(.0,1.,u)
	var at:=C
	var eye:=C
	var width:=.214
	var focus:=.0
	var blur:=.061
	var turn:=0.
	var handheld:=.0004
	var up:=U.lerp(D,.47)
	match i:
		0:
			at=Vector3(-.133,.349,.018).lerp(Vector3(-.021,.211,.036),u)
			eye=Vector3(-.614,.544,1.14).lerp(Vector3(-.449,.518,.882),u)
			width=1.78-.445*u
			blur=.092
			handheld=.0022
			turn=-.009+.006*u
			up=U
		1:
			at=C+D*.001+X*(-.026+.016*u)
			eye=at+N*.258-X*(.096-.029*u)+D*.019
			width=.219-.025*u
			turn=.013-.006*u
		2:
			at=C+D*.004+X*(-.026+.016*u)
			eye=at+N*(.234-.018*u)+X*(.026-.029*u)+D*.031
			width=.172+.009*u
		3,5,7,9,11,13:
			var n:=(i-3)>>1
			var slide:=float([-.039,.022,-.057,.033,-.031,.012][n])
			var spread:=float([.126,.127,.146,.139,.129,.174][n])
			at=C+D*(.0049+.00148*n)+X*(-.042+.014*u)
			eye=at+N*(.184+.006*n)+D*(.012+.002*n)+X*(slide+.015*u)
			width=spread+.006*u
			turn=.01*sin(n*1.37)+.006*u
			handheld=.00024
		4:
			at=Vector3(-.483+.026*u,.366,.104)
			eye=at+Vector3(.103-.036*u,.041,.327)
			width=.349-.031*u
			blur=.089
			up=U
			turn=.014
		6:
			at=Vector3(-.149+.047*u,.195,.037)
			eye=at+Vector3(-.129,.163-.047*u,.171)
			width=.153+.009*u
			blur=.092
			up=U
		8:
			at=Vector3(-.500+.048*u,.018,.281)
			eye=at+Vector3(-.081-.031*u,.281,.204)
			width=.389-.036*u
			blur=.093
			up=U
		10:
			at=Vector3(.235+.112*u,.542,-1.589)
			eye=Vector3(-.254+.064*u,.502,.288)
			width=1.05-.086*u
			blur=.055
			focus=.795+.573*u
			turn=-.004+.009*u
			up=U
		12:
			at=Vector3(.418-.023*u,.024,.179)
			eye=at+Vector3(.066-.015*u,.298,.203-.027*u)
			width=.365-.057*u
			blur=.091
			up=U
		14:
			at=C+D*(.01+.009*u)+X*(.035-.019*u)
			eye=at+Vector3(.372-.077*u,.22,.347)
			width=.397-.064*u
			blur=.097
			up=U
		15:
			at=C+D*.013+X*(-.008+.013*u)
			eye=at+N*(.267-.029*u)+X*(.016-.028*u)+D*.011
			width=.197+.004*u
		16:
			at=C+D*.012+X*(-.007+.005*u)
			eye=at+N*(.244-.012*u)+X*(-.023-.015*u)-D*.008
			width=.201-.009*u
			turn=.006
		17:
			at=C+D*.020+X*(.083-.026*ease)+N*(.019-.012*ease)
			eye=at+N*.198+X*(.114-.038*u)+D*(.129-.034*u)
			width=.136+.015*u
			blur=.081
			handheld=.00027
		_:
			at=C+D*(.0499-.0006*u)
			eye=at+N*(.296-.019*u)+X*(.006-.012*u)+D*(.009-.006*u)
			width=.223-.011*u
			turn=.003-.005*u
			blur=.034
			handheld=.00012
	at+=handheld*(X*sin(2.13*t)+D*.623*cos(1.763*t))
	eye+=handheld*(X*.683*sin(3.324*t)+U*.627*sin(2.22*t))
	var view:=Basis.looking_at(at-eye,up)*Basis(Vector3.BACK,turn)
	var distance:=eye.distance_to(at)
	return [Transform3D(view,eye),distance+focus,width,distance,blur]

func apply_camera(lens:Camera3D,seconds:float,quality:int)->void:
	if not _ready_for_wire:setup()
	_quality(quality)
	var attitude:=global_transform.basis.get_euler()
	if _env.sky_rotation!=attitude:_env.sky_rotation=attitude
	var take:=_take(seconds)
	var ratio:=2.29
	if lens.is_inside_tree():
		var size:=lens.get_viewport().get_visible_rect().size
		ratio=size.x/maxf(size.y,1.)
	lens.global_transform=global_transform*take[0]
	lens.projection=Camera3D.PROJECTION_PERSPECTIVE
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.near=.0035
	lens.far=183.
	lens.fov=rad_to_deg(2.*atan(take[2]/(2.*take[3]*ratio)))
	if lens.environment!=_env:lens.environment=_env
	if lens.attributes!=_film:lens.attributes=_film
	var z:float=take[1]
	var dof:=quality>0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	_film.dof_blur_near_enabled=dof
	_film.dof_blur_far_enabled=dof
	_film.dof_blur_near_distance=z*.838
	_film.dof_blur_near_transition=z*.438
	_film.dof_blur_far_distance=z*1.165
	_film.dof_blur_far_transition=z*.747
	_film.dof_blur_amount=take[4]
