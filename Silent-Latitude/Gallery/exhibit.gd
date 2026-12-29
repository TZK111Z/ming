extends Node3D
## The original rig scripts are mounted in metres. The viewer owns the posing clock.
const Crew=preload("res://assets/machines/performance.gd")
const Base=preload("res://assets/machines/rig.gd")
const Aux=preload("res://assets/machines/aux_rig.gd")
const H42=preload("res://assets/machines/twin_rov.gd")
const Bell=preload("res://assets/machines/transfer.gd")
const Cat=preload("res://assets/equipment/snowcat.gd")
const Tape=preload("res://assets/machines/ta63.gd")
const Board=preload("res://assets/machines/ledger.gd")
const Bridge=preload("res://assets/machines/foreman.gd")
const Patina=preload("res://assets/equipment/patina.tres")
const Dial=preload("res://assets/equipment/dial.gdshader")
const Lens=preload("res://assets/equipment/optic.gdshader")
const Wave=preload("res://assets/equipment/waveform.gdshader")
const CREW_BEATS={
	"song":["check_watch","talk","walk"],
	"ada":["radio","look","walk"],
	"leah":["spoon","radio","walk"],
	"night":["look","look","walk"],
	"holt":["talk","radio","check_watch"]
}
const DURATIONS={
	"snowcat":[9.,9.,6.],"bell":[10.,10.,7.],"twin_rov":[4.,5.,9.],"rov":[4.1,6.,4.],
	"driver":[2.85,3.,4.],"breach":[3.7,4.7,6.],"lance":[4.2,2.65,6.],"contact":[8.,5.,5.],
	"ta63":[120.,15.,15.],"ledger":[13.,9.,6.],"foreman":[9.,11.,8.]
}
const ELEVATION={"wisp":.146,"condor":.403,"twin_rov":.132,"rov":.128,"driver":.285,"breach":.236,"lance":.282,"contact":.111}
const R=Vector3.RIGHT
const U=Vector3.UP
const B=Vector3.BACK
var body
var article:Dictionary
var id:String
var lift:=0.
var phase:=0.
var beat:=0
var period:=1.0
var age:=0.
var tools:={}
var screen:ShaderMaterial
var lens:ShaderMaterial
var core:ShaderMaterial
var small_label:=""
var staff:=2
var rpm:=0.
var radius:=1.
var joint_count:=0
var faces:=0

func mount(info:Dictionary)->void:
	article=info
	id=info.id
	lift=-float(ELEVATION.get(id,0.))
	radius=float(article.cams[0][3])*.477
	match id:
		"snowcat":body=Cat.new()
		"twin_rov":body=H42.new()
		"bell":body=Bell.new()
		"ta63":body=Tape.new()
		"ledger":body=Board.new()
		"foreman":body=Bridge.new()
		"cutter","condor","bulwark":body=Aux.new()
		"driver","breach","contact","lance":body=Node3D.new()
		_:body=Crew.new() if article.group==0 else Base.new()
	add_child(body)
	if article.group==2:
		_tool_model()
	elif id in ["snowcat","ledger","foreman"]:
		body.setup()
	else:
		body.setup(id)
	if id=="twin_rov":body.set_lights(.045)
	if id=="bell":
		body.set_hatch(0.)
		body.set_lights(.59)
	if id=="ledger":body.set_light_scale(.43)
	if id=="foreman":body.set_light_scale(.62)
	if id=="ta63":
		body.set_duration(120.)
		body.set_power(1.)
	for mesh:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		mesh.lod_bias=48.
		for surface in mesh.mesh.get_surface_count():
			var n:int=mesh.mesh.surface_get_array_index_len(surface) if mesh.mesh is ArrayMesh else 0
			if n>0:faces+=int(n/3.)
	for sk:Skeleton3D in body.find_children("*","Skeleton3D",true,false):joint_count+=sk.get_bone_count()
	mode(0)

func mode(which:int)->void:
	beat=posmod(which,3)
	phase=0.
	period=float(DURATIONS.get(id,[3.9,4.2,4.4])[beat])
	if article.group==0:
		var act:String=CREW_BEATS[id][beat]
		period=1.12 if act=="walk" else 1.06+float(body.clip_duration("knock" if act=="spoon" else act))
		if id=="night" and beat==0:period=20.
	elif article.group==3 and beat==0:
		period=3.36 if id in ["sentry","wisp","condor"] else maxf(1.14,body.get_stride()*.95)
	step(0.)

func seek(fraction:float)->void:
	phase=clampf(fraction,.0,.99999)
	step(0.)

func step(dt:float)->void:
	age+=dt
	if dt>0.:phase=fposmod(phase+dt/period,1.)
	small_label=""
	match int(article.group):
		0:_character()
		1:_vehicle(dt)
		2:_tool_motion()
		3:_machine()
		4:_instrument()

func _pulse(v:float,q:float,w:float,e:float,r:float)->float:
	return smoothstep(q,w,v)*(1.-smoothstep(e,r,v))

func _character()->void:
	var act:String=CREW_BEATS[id][beat]
	var t:=phase
	var signs:={"in_place":true,"air":.68+.19*sin(age*.325)}
	if id=="night":
		if beat==0:
			staff=clampi(2+floori(phase*5.),2,6)
			t=fposmod(phase*5.,1.)
		body.set_number(staff)
		small_label="%02d   %s"%[staff,Board.PEOPLE[staff-1]]
		signs["look"]=.62*sin(age*.63)
	if act!="walk":
		t=clampf((t-.102)*1.412,0.,1.)
	body.pose(act,t,1.256 if act=="walk" else .0,age,signs)

func _vehicle(dt:float)->void:
	var w:=phase*TAU
	match id:
		"snowcat":
			var driving:=beat==0
			var angle:=.187*sin(w) if driving else .0
			var speed:=3.6+1.16*cos(w) if driving else .0
			body.drive(dt,speed,angle,{"lod":"near","engine":beat!=2,"roughness":.22,"cabin":false,
				"lights":beat!=2,"spot":beat==1,"spot_yaw":.884*sin(w),"spot_pitch":.168*sin(w*2.),
				"real_lights":false,"beacon":beat==1,"work_lights":beat==1,"brake":beat==2,
				"frost":.095,"wipers":.68 if beat==0 else 0.,"lamp_gain":.71})
		"bell":
			var hatch:=_pulse(phase,.059,.35,.664,.951) if beat==0 else (1. if beat==1 else 0.)
			body.set_exterior_visible(beat!=1)
			body.set_lights(.71,beat==2)
			body.set_pressure(1.+.14*(1.-hatch),.785)
			body.pose("idle",phase,.0,age,{"hatch":hatch,"throttle":.165 if beat==2 else .0,"window_opacity":.175})
			if beat==1:
				for n in 6:body.set_seat(n,.5-.5*cos(w+float(n)*.62))
			else:
				for n in 6:body.set_seat(n,.0)
		"twin_rov":
			var act:String=["inspect","grab","dock"][beat]
			var state:=phase
			if beat==1:
				if phase>.582:act="release"
				state=phase/.582 if phase<=.582 else (phase-.582)/.418
			if beat==2:
				if phase>.553:act="undock"
				state=phase/.553 if phase<=.553 else (phase-.553)/.447
			body.pose(act,state,.31,age,{"thrust":Vector3(.026,.05,.182),"helm":.086*sin(w)})
			body.position.y=.035*sin(w)
		"rov":
			body.pose(["sample","scan","idle"][beat],phase,.44,age,{"throttle":.58 if beat==2 else .146,"aim_pitch":-.065+.091*sin(w)})
			body.position.y=.018*sin(w)

func _machine()->void:
	var state:="idle"
	var p:=phase
	var speed:=.0
	var flags:={"aim_pitch":.121*sin(age*.74)}
	if beat==0:
		if not (id in ["sentry","wisp","condor"]):
			state="move"
			speed=float(body.get_stride())/period
	elif beat==1 or id=="boss":
		flags.alert=true
		flags.enraged=beat==2
		flags.variant=1 if beat==2 else 0
		if phase<.32:
			state="windup"
			p=phase/.32
		elif phase<.629:
			state="attack"
			p=(phase-.32)/.309
		elif phase<.912:
			state="recover"
			p=(phase-.629)/.283
		if id=="condor":flags.hoist_length=_pulse(phase,.091,.449,.623,.956)*.344
	else:
		state="stun" if phase>.119 and phase<.771 else "idle"
		flags.flash=.66*_pulse(phase,.096,.116,.132,.197)
	body.pose(state,p,speed,age,flags)

func _instrument()->void:
	var w:=TAU*phase
	match id:
		"ta63":
			var level:=.41+.23*sin(12.*age)+.14*sin(17.8*age)+.196*sin(6.01*age+.32)
			var speed:float=[1.,-8.,8.][beat]
			body.transport(1.-phase if beat==1 else phase,speed,"B" if beat==1 else "A",level if beat==0 else .0,age)
			small_label="%s   %03.1f s"%["B" if beat==1 else "A",body.position_01*120.]
		"ledger":
			var cleared:=[]
			for i in 6:
				var f:=float(i)
				if beat==0:cleared.append(smoothstep(.142+.103*f,.243+.103*f,phase)*(1.-smoothstep(.877,.994,phase)))
				elif beat==1:cleared.append(1.-smoothstep(.096+.106*f,.236+.106*f,phase))
				else:cleared.append(.33*_pulse(phase,.14*f,.14*f+.094,.14*f+.158,.14*f+.234))
			body.pose(age,cleared,.869)
			small_label="%02d  /  63"%int(body.count)
		"foreman":
			var drop:=_pulse(phase,.201,.467,.649,.943)
			var grip:=_pulse(phase,.484,.617,.831,.988)
			var hazard:=_pulse(phase,.012,.129,.469,.669)
			var travel:=Vector2.ZERO
			var down:=.0
			if beat==1:
				travel=Vector2(8.47*sin(w),6.48*cos(w))
				drop=.236-.218*cos(w*2.)
				grip=.425
				hazard=.0
			elif beat==2:
				drop=.0
				hazard=.0
				down=_pulse(phase,.067,.322,.676,.941)
			body.pose(age,travel,drop,grip,hazard,down)

func _tool_model()->void:
	var model:Node3D=load("res://assets/equipment/"+id+".glb").instantiate()
	body.add_child(model)
	for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		tools[str(m.name)]=m
		m.material_override=Patina
		if id=="contact" and str(m.name) not in ["Recorder","ReadKey"]:m.hide()
	if id=="contact":
		screen=_sheet(Wave,Vector2(.112,.061),Transform3D(Basis.IDENTITY,Vector3(.0,.001,.01879)))
		return
	var r:=Basis(U,deg_to_rad(-13.))*Basis(R,deg_to_rad(-27.))
	screen=_sheet(Dial,Vector2(.051,.027),Transform3D(r,Vector3(-.008,.005,.0005)+r.z*.00952))
	screen.set_shader_parameter("monitor",0.)
	if id=="lance":
		core=Patina.duplicate()
		tools.Core.material_override=core
		lens=_sheet(Lens,Vector2(.052,.052),Transform3D(Basis.IDENTITY,Vector3(0,.092,-.0301)))

func _sheet(shader:Shader,size:Vector2,frame:Transform3D)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	var plate:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=size
	plate.mesh=mesh
	plate.material_override=mat
	plate.transform=frame
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(plate)
	return mat

func _pivot(spin:Basis,center:Vector3)->Transform3D:
	return Transform3D(spin,center-spin*center)

func _tool_motion()->void:
	var p:=phase
	if id=="contact":
		var key:=_pulse(phase,.061,.112,.231,.287) if beat!=2 else .0
		tools.ReadKey.position.z=-.00254*key
		screen.set_shader_parameter("press",key)
		screen.set_shader_parameter("play",.52 if beat!=2 else 0.)
		screen.set_shader_parameter("seek",p if beat==0 else (.5-.49*cos(p*TAU*2.) if beat==1 else .337))
		return
	var heat:=.0
	var meter:=1.
	var kick:=.0
	var trigger:=.0
	var count:float={"driver":12.,"breach":6.,"lance":4.}[id]
	var capacity:=count
	match id:
		"driver":
			if beat==0:
				var local:=fposmod(p*6.,1.)
				if p<.667:
					trigger=_pulse(local,.03,.156,.43,.776)
					kick=_pulse(local,.144,.221,.337,.646)
				count-=clampf(floorf(6.*p+.829),0.,4.)
			tools.Clamp.visible=beat==2
			if beat==2:
				capacity=16.
				count=16.
			var slide:=_pulse(p,.082,.357,.631,.885) if beat==1 else .0
			tools.Cartridge.position=Vector3(.0,-.069,.018)*slide
			screen.set_shader_parameter("unlock",slide)
		"breach":
			if beat==0:
				trigger=_pulse(p,.04,.118,.247,.411)
				kick=_pulse(p,.126,.169,.223,.331)
				tools.Pump.position.z=.029*_pulse(p,.379,.501,.628,.799)
				meter=1.-_pulse(p,.124,.191,.55,.854)*.64
				if p>.15:count-=1.
			else:
				tools.Pump.position.z=.0
				meter=.5-.5*cos(TAU*p) if beat==1 else 1.
			var case:=Basis(U,deg_to_rad(-15.))*Basis(R,deg_to_rad(-21.))
			var axis:=case*B
			tools.Needle.transform=_pivot(Basis(axis,lerpf(1.86,-1.26,meter)),Vector3(-.066,.016,-.035)+axis*.006)
		"lance":
			heat=_pulse(p,.062,.488,.753,.952) if beat==0 else _pulse(p,.014,.437,.531,.627)
			if beat==2:heat=.5+.5*cos(TAU*p)
			if beat==1:
				kick=_pulse(p,.547,.581,.641,.902)
				trigger=_pulse(p,.092,.317,.573,.827)
				if p>.565:count-=1.
			core.set_shader_parameter("core_power",heat)
			lens.set_shader_parameter("power",heat)
			lens.set_shader_parameter("alignment",.947)
			for k in [-1,1]:
				var part:MeshInstance3D=tools["DoorL" if k<0 else "DoorR"]
				part.position=Vector3(float(k)*.006,-.005,.024)*heat
	tools.Trigger.transform=_pivot(Basis(R,-.269*trigger),Vector3(0.,-.055,-.065))
	tools.Slide.position.z=.028*kick
	screen.set_shader_parameter("charge",heat)
	screen.set_shader_parameter("count",count)
	screen.set_shader_parameter("capacity",capacity)
	screen.set_shader_parameter("impulse",kick)
