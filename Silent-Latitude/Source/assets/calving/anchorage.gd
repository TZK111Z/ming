extends RefCounted
## C6 continuity. The dock edge, cleats, launch and survey marker match the LEE run.
const Course=preload("res://assets/calving/sounding.gd")
const Store=preload("res://world/store.gd")
const Ocean=preload("res://world/ocean.gd")
const Launch=preload("res://world/launch.gd")
const Flood=preload("res://assets/calving/flood.gdshader")
const Condensation=preload("res://assets/calving/spindrift.gdshader")
const Atlas=preload("res://assets/calving/density.png")
const Optical=preload("res://travel/sea/optic.gdshader")
var depot:Store
var water:Ocean
var home:Node3D
var outer:Node3D
var cutter:Launch
var gauge:Node3D
var amber:OmniLight3D
var glass:ShaderMaterial
var gates:Array=[]
var moor_lamps:Array=[]
var features:Array[Node3D]=[]
var radiance:=.0
var _bulbs:Array=[]
var _lantern:Array=[]
var _portholes:Array=[]
var _floating:=false
var _bank:Dictionary={}
var _beams:Array=[]
var _steam:MultiMeshInstance3D
var _mist:ShaderMaterial
var _flood:SpotLight3D

func setup(store:Store,sea:Ocean,parent:Node3D,port:Node3D)->void:
	depot=store
	water=sea
	outer=parent
	home=port
	gauge=depot.dynamic("buoy_tide",outer)
	gauge.name="Survey_418m"
	glass=flare(gauge,Vector3(0.,2.772,.0),Color("ffb634"),1.596)
	amber=bulb(gauge,Vector3(.0,2.81,.0),Color("ffa41b"),1.7,6.1)
	# A subdued bounce from the yellow reflector and agitated white water.
	var reflected:=bulb(gauge,Vector3(.76,1.673,1.546),Color("ffecbd"),1.862,3.378)
	reflected.light_specular=.163
	reflected.light_volumetric_fog_energy=.074
	duplicate_lens(gauge,"SK_Sodium",_lantern)
	for item in [[22.1,37.24,-57.71],[19.39,38.47,-96.3],[7.6,34.72,-149.44]]:
		gate(outer,Vector2(item[0],item[2]),false)
		gate(outer,Vector2(item[1],item[2]-.32),true)
	gate(home,Vector2(-9.476,-102.3),false)
	gate(home,Vector2(14.63,-102.16),true)
	dock()
	cutter=Launch.new()
	cutter.name="Kestrel"
	home.add_child(cutter)
	cutter.outfit(depot,water,Vector3.ZERO,.0,3)
	cutter.tether(Vector3(-7.84,1.69,1.32),Vector3(-2.18,1.44,4.67),Color("bca27c"),.042,.377)
	cutter.tether(Vector3(-7.84,1.69,-6.68),Vector3(-2.18,1.44,-4.77),Color("bca27c"),.042,.377)
	duplicate_lens(cutter.craft,"SK_Opal",_bulbs)
	duplicate_lens(cutter.craft,"SK_Visor",_portholes)
	for lamp in cutter.lamps:
		var led:=flare(cutter,lamp.position+Vector3.FORWARD*.148,Color("c8ecff"),.968)
		shaft(lamp,33.27,.29,.131,.0447)
		moor_lamps.append([lamp,led])
	vapour()

func shaft(lamp:SpotLight3D,span:float,slope:float,diameter:float,scatter:float)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=Flood
	mat.set_shader_parameter("motes",Ocean.frost_detail())
	mat.set_shader_parameter("span",span)
	mat.set_shader_parameter("spread",slope)
	mat.set_shader_parameter("mouth",diameter)
	mat.set_shader_parameter("colour",lamp.light_color)
	var shell:=CylinderMesh.new()
	shell.top_radius=1.
	shell.bottom_radius=1.
	shell.height=1.
	shell.radial_segments=27
	shell.rings=0
	shell.material=mat
	var size:=diameter+slope*span+.1
	var light:=MeshInstance3D.new()
	light.name="FrozenMist"
	light.mesh=shell
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	light.custom_aabb=AABB(Vector3(-size,-size,-span-.14),Vector3(2.*size,2.*size,span+.26))
	lamp.add_child(light)
	_beams.append([light,mat,scatter,lamp==_flood])

func vapour()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=867142
	var m:=MultiMesh.new()
	var card:=QuadMesh.new()
	card.size=Vector2.ONE
	_mist=ShaderMaterial.new()
	_mist.shader=Condensation
	_mist.set_shader_parameter("atlas",Atlas)
	_mist.set_shader_parameter("steam",true)
	card.material=_mist
	m.mesh=card
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.use_colors=true
	m.instance_count=211
	for i in m.instance_count:
		var start:=rng.randf_range(26.774,33.68)
		var gain:=exp(-pow((start-27.431)*1.341,2.))*.71+.394
		var p:=Vector3((1. if i%2==0 else -1.)*rng.randf_range(.784,1.149),rng.randf_range(.061,.31),rng.randf_range(6.38,6.928))
		var size:=rng.randf_range(.511,1.489)
		var duration:=rng.randf_range(.636,2.619)
		var axis:=Basis(Vector3.UP,rng.randf_range(.467,1.309)).scaled_local(Vector3(size,size*.672,duration))
		var h:=rng.randf_range(.259,1.393)
		var speed:=rng.randf_range(.631,2.142)
		m.set_instance_transform(i,Transform3D(axis,p))
		m.set_instance_custom_data(i,Color((start-24.)*.05,speed/28.,(28.+h)/64.,rng.randf()))
		m.set_instance_color(i,Color(1.,1.,1.,gain*rng.randf_range(.087,.271)))
	_steam=MultiMeshInstance3D.new()
	_steam.name="TransomSteam"
	_steam.multimesh=m
	_steam.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam.custom_aabb=AABB(Vector3(-2.,-1.,4.5),Vector3(12.,7.,9.))
	cutter.add_child(_steam)

func duplicate_lens(body:Node3D,label:String,out:Array)->void:
	# The source GLB is also in the playable chapter. Keep the emission local to the shot.
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		for slot in part.mesh.get_surface_count():
			var face:Material=part.mesh.surface_get_material(slot)
			if face is BaseMaterial3D and face.resource_name.begins_with(label):
				var lamp:=face.duplicate() as BaseMaterial3D
				part.set_surface_override_material(slot,lamp)
				out.append([lamp,lamp.emission_energy_multiplier])

func guide_light()->Vector4:
	if _floating:
		var fore:=cutter.transform*Vector3(.0,3.967,-2.634)
		return Vector4(fore.x,fore.y,fore.z,1.381)
	var pos:=gauge.transform*Vector3(.0,2.79,.0)
	return Vector4(pos.x,pos.y,pos.z,1.364*radiance)

func bulb(parent:Node3D,where:Vector3,colour:Color,power:float,range_m:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	parent.add_child(light)
	light.position=where
	light.light_color=colour
	light.light_energy=power
	light.light_size=.151
	light.light_specular=.398
	light.omni_range=range_m
	light.omni_attenuation=1.23
	light.light_volumetric_fog_energy=.391
	return light

func flare(parent:Node3D,where:Vector3,colour:Color,span:float)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=Optical
	material.set_shader_parameter("lamp",colour)
	material.set_shader_parameter("extent",span)
	var plane:=QuadMesh.new()
	plane.material=material
	var node:=MeshInstance3D.new()
	node.mesh=plane
	node.position=where
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-2.,-2.,-2.),Vector3(4.,4.,4.))
	parent.add_child(node)
	return material

func gate(parent:Node3D,p:Vector2,green:bool)->void:
	var post:=depot.dynamic("buoy_starboard_far" if green else "buoy_port_far",parent)
	var lens:=flare(post,Vector3(.0,2.645,.0),Color("68ffbe") if green else Color("ff4323"),1.367)
	gates.append([post,p,lens,green,parent==home])

func placed(key:String,mesh:Mesh,local:Transform3D,optional:=false,shadow:=true)->void:
	var tag:=key+("_outer" if optional else "_close")
	if not _bank.has(tag):_bank[tag]=[mesh,[],optional,shadow]
	_bank[tag][1].append(local)

func element(key:String,p:Vector3,yaw:=.0,s:=Vector3.ONE,low:=false)->void:
	var local:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(s),p)
	var number:=0
	var shadow:=not key in ["pile_frame_far","tire_fender_far","x_brace","tower_relay","railing"]
	for pair in depot.geometry(key):
		placed(key+str(number),pair[0],local*pair[1],low,shadow)
		number+=1

func slab(p:Vector3,dims:Vector3,colour:Color)->void:
	var plate:=BoxMesh.new()
	plate.size=Vector3.ONE
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=colour
	mat.metallic=.274
	mat.roughness=.418
	plate.material=mat
	placed("Pontoon_"+colour.to_html(false),plate,Transform3D(Basis.IDENTITY.scaled(dims),p))

func static_batches()->void:
	for tag:String in _bank:
		var cluster:Array=_bank[tag]
		var poses:Array=cluster[1]
		var node:GeometryInstance3D
		if poses.size()==1:
			var single:=MeshInstance3D.new()
			single.mesh=cluster[0]
			single.transform=poses[0]
			node=single
		else:
			var shared:=MultiMesh.new()
			shared.mesh=cluster[0]
			shared.transform_format=MultiMesh.TRANSFORM_3D
			shared.instance_count=poses.size()
			for i in poses.size():shared.set_instance_transform(i,poses[i])
			var group:=MultiMeshInstance3D.new()
			group.multimesh=shared
			node=group
		node.name=tag
		node.lod_bias=.562
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if not cluster[3]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		home.add_child(node)
		if cluster[2]:features.append(node)
	_bank.clear()

func dock()->void:
	var h:=1.38
	var yaw:=PI*.5
	for i in range(-1,2):
		var z:=16.*i
		element("station_deck",Vector3(-15.,h,z))
		slab(Vector3(-15.,-1.41,z),Vector3(15.998,2.863,15.988),Color("253439"))
		for k in [-6.,-2.,2.,6.]:
			var site:=Vector3(-7.,h,z+k)
			element("tire_fender" if i==0 else "tire_fender_far",site,yaw)
			element("mooring_bitts",site+Vector3(-.84,.0,-.68),yaw,Vector3.ONE,i!=0)
			if absf(k)==6.:
				slab(site+Vector3(-.15,.009,.0),Vector3(.297,.024,3.922),Color("ff9a34"))
			if i==0 and k==2.:element("boarding_ladder",site,yaw)
		if i!=0:
			for j in [-1,0,1]:
				element("railing",Vector3(-7.52,h,z+4.*j),yaw)
		element("station_deck",Vector3(-31.,h+8.,z))
		element("pile_frame_far",Vector3(-31.,h-1.346,z))
		element("pile_frame_far",Vector3(-31.,h-9.342,z))
		for j in [-1.,1.]:
			element("x_brace",Vector3(-19.,h,z+3.5*j),.0,Vector3.ONE,true)
		if i==0:element("station_hab",Vector3(-31.,h+8.,z),yaw)
		if i>0:element("tower_relay",Vector3(-31.,h+8.,z),.0)
	element("yard_crane",Vector3(-25.4,9.38,-16.),-.081)
	element("searchlight",Vector3(-15.,h,-3.43),yaw)
	element("station_bridge",Vector3(-12.,1.66,32.146),yaw)
	bulb(home,Vector3(-4.583,7.836,30.571),Color("90c6e1"),5.664,15.47)
	bulb(home,Vector3(-7.914,4.266,-14.486),Color("fcc783"),3.621,10.622)
	element("station_deck",Vector3(-12.,1.66,32.146))
	slab(Vector3(-12.,-1.41,32.146),Vector3(15.989,3.432,15.989),Color("253439"))
	static_batches()
	var work:=SpotLight3D.new()
	work.position=Vector3(-14.5,h+8.38,-3.4)
	work.basis=Basis.looking_at(Vector3(1.,-.52,.18))
	work.light_color=Color("ffdca6")
	work.light_energy=26.61
	work.spot_range=36.
	work.spot_angle=36.7
	work.spot_angle_attenuation=1.32
	work.spot_attenuation=.839
	work.light_specular=.63
	work.light_volumetric_fog_energy=1.138
	home.add_child(work)
	_flood=work
	_flood.shadow_bias=.089
	_flood.shadow_normal_bias=1.041
	_flood.shadow_blur=1.175
	shaft(work,18.74,.492,.494,.0236)
	flare(home,work.position,Color("ffce7d"),2.58)
	bulb(home,Vector3(-8.783,4.771,5.443),Color("ffad51"),4.252,12.41)
	bulb(home,Vector3(-21.73,12.363,-13.835),Color("ffa44d"),6.162,18.983)

func level(q:int)->void:
	for obj in features:obj.visible=q>=1
	for group in moor_lamps:group[0].visible=q>=1
	_flood.shadow_enabled=q>=2
	for beam in _beams:beam[0].visible=q>=1
	_steam.multimesh.visible_instance_count=[64,112,178,211][q]

func move(t:float)->void:
	var harbour:=t>=Course.QUAY
	_floating=harbour
	for item in gates:
		if item[4]!=harbour:continue
		var rod:Node3D=item[0]
		var p:Vector2=item[1]
		var phase:=t+(1.512 if item[3] else .0)+p.y*.031
		rod.position=Vector3(p.x,.051+Course.height(p,t,.71),p.y)
		rod.rotation.z=.061*sin(1.834*t+.39*p.x)
		var glow:ShaderMaterial=item[2]
		glow.set_shader_parameter("intensity",.578+.741*pow(.5+.5*cos(phase*3.772),3.17))
	if harbour:
		var powered:=smoothstep(25.312,25.721,t)
		var motor:=smoothstep(26.771,28.64,t)
		cutter.step(.0,t)
		_mist.set_shader_parameter("t",t)
		_steam.visible=t>=26.766
		for beam in _beams:
			beam[1].set_shader_parameter("seconds",t)
			beam[1].set_shader_parameter("output_level",beam[2]*(1. if beam[3] else powered))
		for item in _bulbs:item[0].emission_energy_multiplier=float(item[1])*(.003+1.11*powered)
		for item in _portholes:item[0].emission_energy_multiplier=float(item[1])*(1.031+1.232*powered)
		cutter.deck_light.light_energy=1.053+.397*powered
		water.swell.set_shader_parameter("throttle",motor*(.116+.011*sin(14.474*t)))
		for group in moor_lamps:
			var lamp:SpotLight3D=group[0]
			lamp.light_energy=39.1*powered
			group[1].set_shader_parameter("intensity",powered*(1.035 if t<29. else .079))
	else:
		gauge.transform=Course.marker(t)
		var blink:=pow(.5+.5*cos((t-16.58)*3.689),5.8)
		radiance=.186+1.347*blink
		for item in _lantern:item[0].emission_energy_multiplier=float(item[1])*(.112+1.131*blink)
		glass.set_shader_parameter("intensity",radiance)
		amber.light_energy=2.17*radiance
