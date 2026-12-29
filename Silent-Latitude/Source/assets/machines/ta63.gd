extends "res://assets/machines/rig.gd"
## TA-63 two-track quarter-inch archive reproducer, coordinates in cabinet space.
## Driver owns tape position, input and sound. No implicit scene clock.

const ENAMEL=preload("res://assets/machines/ta63_surface.gdshader")
const TAPE=preload("res://assets/machines/ta63_tape.gdshader")
const OPTICS=preload("res://assets/machines/ta63_optics.gdshader")
const PRINT=preload("res://assets/machines/ta63_print.png")
const CABINET:=AABB(Vector3(-1.05,.0,-.45),Vector3(2.10,2.05,.90))
const IPS15:=.381
const MAX_PACK:=.164
const MIN_PACK:=.0576
const REEL_RAD:=.1778
const TAPE_WIDTH:=.00635
const RIBBON_HALF:=.0005
const CX:=-.034
const CY:=1.607
const TZ:=.296
const TRACKS:=["A","B"]
const VU_DB:=[-30.,-20.,-15.,-10.,-8.,-7.,-5.,-3.,-2.,-1.,.0,1.,2.,3.]
const VU_ARC:=[-56.,-43.,-34.,-25.,-21.,-16.,-10.,-3.,4.5,13.,23.,33.,44.,56.]
const RIG_KEYS:=["rew","stop","play","fwd","cue"]
const IDLE_STATE:=[.0,1.,.0,.0,.0]
var position_01:=.0
var tape_speed:=.0
var tape_id:="A"
var level_01:=.0
var reel_radius:=Vector2(MAX_PACK,MIN_PACK)
var reel_angle:=Vector2.ZERO
var roller_angle:=PackedFloat32Array()
var meter_angle:=Vector2.ZERO
var ribbon_path:=PackedVector3Array()
var ribbon_guides:=PackedVector3Array()
var guide_radii:=PackedFloat32Array()
var counter_value:=.0
var program_seconds:=120.
var clock:=.0
var power:=1.
var _splice:=.0
var _idler_phase:=.0
var _idler_speed:=.0
var _ribbon:MeshInstance3D
var _key:=1
var _hold:=PackedFloat32Array(IDLE_STATE)
var _track:=.0
var _jaw:=.0
var _vu:=.0
var _detune:=.0
var _scan:=.0
var _force_search:=false
var _needle_target:=.0
var _signal_drive:=.0
var _previous:=-1.
var _on:=false
var _ribbon_index:=PackedInt32Array()

func equipment_types()->Dictionary:
	return {"ta63":1.}

func setup(machine_kind:String="ta63")->void:
	_on=false
	super.setup(machine_kind)
	if not _skeleton:return
	_metal.shader=ENAMEL
	_metal.set_shader_parameter("brine",SALT)
	_metal.set_shader_parameter("printing",PRINT)
	# The new ArrayMesh has no surfaces, even if the previous setup was also parked.
	ribbon_path=PackedVector3Array()
	_ribbon=MeshInstance3D.new()
	_ribbon.name="QuarterInchTape"
	_ribbon.mesh=ArrayMesh.new()
	var coat:=ShaderMaterial.new()
	coat.shader=TAPE
	coat.set_shader_parameter("brine",SALT)
	_ribbon.material_override=coat
	_model.add_child(_ribbon)
	_optics()
	_previous=-1.
	_hold=PackedFloat32Array(IDLE_STATE)
	_on=true
	transport(.0,.0,"A",.0,.0)

func _optics()->void:
	var shield:=ShaderMaterial.new()
	shield.shader=OPTICS
	shield.set_shader_parameter("brine",SALT)
	var windows:=[["Counter",Vector3(CX-.024,1.183,.3174),Vector2(.131,.033)]]
	if _mounts.has("Meter0"):
		for j in 2:
			windows.append(["Meter"+str(j),Vector3(.718,1.747-.257*j,.3218),Vector2(.317,.16)])
	for part in windows:
		var panel:=MeshInstance3D.new()
		panel.name="Lens"+part[0]
		var glass:=QuadMesh.new()
		glass.size=part[2]
		panel.mesh=glass
		panel.position=part[1]
		panel.material_override=shield
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_model.add_child(panel)

## Total duration represented by one end-to-end scrub, at 15 ips reference speed.
func set_duration(seconds:float)->void:
	program_seconds=clampf(seconds,1.,14400.)
	if _on:
		if _jaw>.945:_idler_phase=fposmod(-position_01*program_seconds*IPS15/.0288,TAU)
		_idler_speed=.0
		_write()

func set_power(value:float)->void:
	power=clampf(value,.0,1.8)
	if _on:_lights()

## Optional separate centre-zero search signal. Pass NAN to restore automatic mode.
func set_search(deviation:float=NAN)->void:
	_force_search=is_finite(deviation)
	_needle_target=clampf(deviation,-1.,1.) if _force_search else .0
	if _on:
		_detune=_search_target()
		_indicators()

func _search_target()->float:
	if _force_search:return _needle_target
	return clampf(tape_speed*.458,-1.,1.)*(1.-level_01)

static func _dial(value:float)->float:
	var db:=clampf(linear_to_db(maxf(value,.00001)/.705),-30.,3.)
	for j in range(1,VU_DB.size()):
		if db<=VU_DB[j]:
			return remap(db,VU_DB[j-1],VU_DB[j],VU_ARC[j-1],VU_ARC[j])
	return 56.

static func _button(speed:float)->int:
	if absf(speed)<.001:return 1
	if absf(speed)<.48:return 4
	if speed<.0:return 0
	if speed>1.4:return 3
	return 2

## Position is absolute. Signed speed acts on the tension, scan and clutch mechanisms.
## A and B are simultaneous mono paths on one tape. Both use the same counter.
func transport(normalized_position:float,speed:float,tape:String="A",level:float=.0,seconds:float=.0)->void:
	if not _on:return
	var p:=clampf(normalized_position,.0,1.)
	var v:=clampf(speed,-96.,96.)
	var track:="B" if tape.to_upper().ends_with("B") else "A"
	var strength:=clampf(level,.0,1.)
	if _previous==seconds and p==position_01 and v==tape_speed and track==tape_id and strength==level_01:return
	var dt:=seconds-_previous
	var instant:=_previous<.0 or dt<=.0 or dt>.27
	clock=seconds
	_previous=seconds
	position_01=p
	tape_speed=v
	tape_id=track
	level_01=strength
	_key=_button(v)
	var active:=absf(v)>.001
	var clamp_on:=active and absf(v)<1.5
	var spring:=1. if instant else 1.-exp(-38.*dt)
	var switch:=1. if instant else 1.-exp(-22.*dt)
	for j in 5:_hold[j]=lerpf(_hold[j],float(j==_key),spring)
	_track=lerpf(_track,float(track=="B"),switch)
	_jaw=lerpf(_jaw,float(clamp_on),switch)
	# A disengaged pinch roller coasts independently of the reels on a fast search.
	var next_length:=program_seconds*IPS15*p
	if instant or absf(_splice-next_length)>1.8:
		_idler_phase=fposmod(-next_length/.0288,TAU) if clamp_on else .0
		_idler_speed=.0
	else:
		if _jaw>.945:_idler_speed=(_splice-next_length)/(.0288*dt)
		else:_idler_speed*=exp(-15.4*dt)
		_idler_phase=fposmod(_idler_phase+_idler_speed*dt,TAU)
	_scan=lerpf(_scan,clampf(v*.197,-1.,1.),switch)
	_signal_drive=lerpf(_signal_drive,float(active),switch)
	_vu=lerpf(_vu,strength,1. if instant else 1.-exp(-(29. if _vu<strength else 11.)*dt))
	_detune=lerpf(_detune,_search_target(),1. if instant else 1.-exp(-19.*dt))
	_write()

## JSON-safe. Capturing the short-lived needle and pressure-arm states also makes
## restoring a save on the exact frame of a channel change unambiguous.
func snapshot()->Dictionary:
	return {"p":position_01,"speed":tape_speed,"tape":tape_id,"level":level_01,"seconds":clock,
		"power":power,"duration":program_seconds,"manual":_force_search,"search":_needle_target,
		"keys":Array(_hold),"selector":_track,"clutch":_jaw,"scan":_scan,
		"drive":_signal_drive,"vu":_vu,"deviation":_detune,
		"idler":_idler_phase,"coast":_idler_speed}

func restore(data:Dictionary)->void:
	if not _on:setup()
	if not _on:return
	_previous=-1.
	program_seconds=clampf(data.get("duration",120.),1.,14400.)
	power=clampf(data.get("power",1.),.0,1.8)
	_force_search=data.get("manual",false)
	_needle_target=clampf(data.get("search",.0),-1.,1.)
	transport(data.get("p",.0),data.get("speed",.0),data.get("tape","A"),data.get("level",.0),data.get("seconds",.0))
	if data.has("keys"):
		var k:=PackedFloat32Array(data["keys"])
		if k.size()==5:_hold=k
	_track=data.get("selector",_track)
	_jaw=data.get("clutch",_jaw)
	_scan=data.get("scan",_scan)
	_signal_drive=data.get("drive",_signal_drive)
	_vu=data.get("vu",_vu)
	_detune=data.get("deviation",_detune)
	_idler_phase=data.get("idler",_idler_phase)
	_idler_speed=data.get("coast",_idler_speed)
	_write()

func _lights()->void:
	_metal.set_shader_parameter("drive",Vector4(power,_track,tape_speed,level_01))
	_metal.set_shader_parameter("lamps",Vector3(float(_key),_vu,smoothstep(.879,.982,level_01)))

func _indicators()->void:
	var flutter:=_signal_drive*.87*sin(clock*33.71)*_vu
	meter_angle=Vector2(-deg_to_rad(_dial(_vu)+flutter),-deg_to_rad(54.5*_detune))
	for j in 2:
		var k:="Meter"+str(j)
		if _mounts.has(k):_bone(k,Basis(B,meter_angle[j]))
	if _mounts.has("Selector"):_bone("Selector",Basis(B,lerpf(.672,-.672,_track)))
	if _mounts.has("Shuttle"):_bone("Shuttle",Basis(B,-position_01*TAU*program_seconds*.441-_scan*.115))
	_lights()

func _write()->void:
	var p:=position_01
	_splice=program_seconds*IPS15*p
	# Conservation of wound area. Integrating ds/r(s) analytically gives stable
	# rotors on both reverse playback and direct time jumps.
	var r0:=sqrt(lerpf(MAX_PACK*MAX_PACK,MIN_PACK*MIN_PACK,p))
	var r1:=sqrt(lerpf(MIN_PACK*MIN_PACK,MAX_PACK*MAX_PACK,p))
	reel_radius=Vector2(r0,r1)
	reel_angle=Vector2(2.*_splice/(r0+MAX_PACK),2.*_splice/(r1+MIN_PACK))
	roller_angle=PackedFloat32Array()
	for j in 2:
		var key:=str(j)
		_bone("Reel"+key,Basis(B,reel_angle[j]+(.319 if j==0 else -.372)))
		var scale0:=reel_radius[j]/MAX_PACK
		var dim:=_back*Basis.from_scale(Vector3(scale0,scale0,1.))*_axis
		_skeleton.set_bone_pose_scale(_mounts["Pack"+key],dim.get_scale())
		var side:=j*2.-1.
		var sway:=side*(.036*(scale0-.6)+.053*_signal_drive)+.058*_scan
		sway+=.009*sin(reel_angle[j]*.47+clock*4.)*_signal_drive
		_bone("Sweep"+key,Basis(B,sway))
		_bone("Dancer"+key,Basis(B,-_splice/.026-sway))
		_bone("Outer"+key,Basis(B,_splice/.029))
		_bone("Guide"+key,Basis(B,_splice/.026))
		roller_angle.append_array(PackedFloat32Array([_splice/.029,-_splice/.026,_splice/.026]))
	_bone("Capstan",Basis(B,_splice/.0126))
	_bone("Clamp",Basis(B,.162*(1.-_jaw)))
	_bone("Pinch",Basis(B,_idler_phase-.162*(1.-_jaw)))
	counter_value=p*10000.
	for j in 5:
		var x:=pow(10.,4-j)
		var y:=floorf(counter_value/x)
		var rem:=fposmod(counter_value,x)
		var move:=rem if j==4 else smoothstep(x-1.,x,rem)
		_bone("Count"+str(j),Basis(R,TAU*.1*fposmod(y+move,10.)))
		_bone("Key"+str(j),Basis.IDENTITY,-B*.0096*_hold[j])
	_indicators()
	_thread_path()

# Fixed topology for patching the strip under live playback and for DCC replay.
# One micron guards the terminal contacts against bind-space float rounding.
const PACK_JOIN:=RIBBON_HALF+.000001
const ARC_SAMPLES:=[38,22,12,3,3,3,4,12,22,38]
func _thread_path()->void:
	# Signed guide radii express opposite wraps on the tension arms. Each straight
	# leg is the analytic common tangent, followed by the corresponding contact arc.
	ribbon_guides=PackedVector3Array([anchor("Reel0"),anchor("Outer0"),anchor("Dancer0"),anchor("Guide0"),
		Vector3(CX-.112,1.322,TZ),Vector3(CX-.036,1.318,TZ),Vector3(CX+.044,1.322,TZ),
		anchor("Capstan"),anchor("Guide1"),anchor("Dancer1"),anchor("Outer1"),anchor("Reel1")])
	guide_radii=PackedFloat32Array([reel_radius.x+PACK_JOIN,.029,-.026,.026,.025,.025,.025,.0126,.026,-.026,.029,reel_radius.y+PACK_JOIN])
	var normals:=PackedVector3Array()
	for j in range(11):
		var sep:=ribbon_guides[j+1]-ribbon_guides[j]
		var k:=(guide_radii[j]-guide_radii[j+1])/sep.length()
		var tangent:=sep.normalized()
		normals.append(tangent*k+tangent.cross(B)*sqrt(maxf(1.-k*k,.0)))
	var points:=PackedVector3Array([ribbon_guides[0]+normals[0]*guide_radii[0]])
	for j in range(1,11):
		var arc:=normals[j-1].signed_angle_to(normals[j],B)
		var n:int=ARC_SAMPLES[j-1]
		for t in range(n+1):
			points.append(ribbon_guides[j]+normals[j-1].rotated(B,arc*float(t)/n)*guide_radii[j])
	points.append(ribbon_guides[11]+normals[10]*guide_radii[11])
	_ribbon.material_override.set_shader_parameter("travel",_splice)
	if points==ribbon_path:return
	ribbon_path=points
	_make_strip(points)

func _make_strip(pts:PackedVector3Array)->void:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	if _ribbon_index.size()!=24*(pts.size()-1):
		_ribbon_index.clear()
		for i in range(1,pts.size()):
			for j in 4:
				var ix:=8*i+2*j
				_ribbon_index.append_array(PackedInt32Array([ix-8,ix-7,ix,ix-7,ix+1,ix]))
	var length:=.0
	for i in pts.size():
		var p:=pts[i]
		if i>0:length+=p.distance_to(pts[i-1])
		var v0:=pts[maxi(0,i-1)].direction_to(p)
		var v1:=p.direction_to(pts[mini(i+1,pts.size()-1)])
		var d:=(v0+v1).normalized()
		var n:=d.cross(B).normalized()
		var dx:=n*RIBBON_HALF
		var lip:=B*TAPE_WIDTH*.5
		var c0:=p+dx-lip
		var c1:=p+dx+lip
		var c2:=p-dx+lip
		var c3:=p-dx-lip
		verts.append_array(PackedVector3Array([c0,c1,c1,c2,c2,c3,c3,c0]))
		norms.append_array(PackedVector3Array([n,n,B,B,-n,-n,-B,-B]))
		var lower:=Vector2(length,.0)
		var upper:=Vector2(length,.826)
		var side0:=Vector2(length,.89)
		var side1:=Vector2(length,1.)
		uvs.append_array(PackedVector2Array([lower,upper,side0,side1,lower,upper,side0,side1]))
	var mesh:=_ribbon.mesh as ArrayMesh
	var surface:=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_NORMAL]=norms
	surface[Mesh.ARRAY_TEX_UV]=uvs
	surface[Mesh.ARRAY_INDEX]=_ribbon_index
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)

const SHOTS:={
	"rear":[Vector3(-2.644,1.936,-3.025),Vector3(.0,1.098,-.084),39.],
	"files":[Vector3(-.812,.777,2.034),Vector3(.0,.568,.27),41.],
	"tray":[Vector3(-.339,1.351,1.053),Vector3(.017,.951,.29),41.],
	"console":[Vector3(.023,1.449,1.824),Vector3(-.011,1.386,.284),43.],
	"spool":[Vector3(.632,1.635,.938),Vector3(CX+.232,1.605,.287),31.],
	"edge":[Vector3(.659,1.423,.561),Vector3(CX+.341,1.449,.291),32.],
	"gate":[Vector3(.114,1.064,.763),Vector3(.033,1.291,.291),22.],
	"vu":[Vector3(.792,1.789,.836),Vector3(.718,1.747,.319),24.],
	"room":[Vector3(1.697,1.685,3.579),Vector3(.0,1.076,.0),41.],
	"front":[Vector3(.0,1.317,3.031),Vector3(.0,1.017,.167),45.],
	"monitor":[Vector3(-1.137,1.474,1.169),Vector3(-.737,1.391,.281),52.],
	"phone":[Vector3(-1.047,1.369,.976),Vector3(-.812,1.267,.316),43.],
	"shuttle":[Vector3(.995,1.193,.821),Vector3(.722,1.073,.302),42.],
	"reels":[Vector3(-.148,1.646,1.522),Vector3(CX,1.584,.295),33.],
	"hub":[Vector3(-.017,1.837,.821),Vector3(CX-.232,1.602,.296),35.],
	"repro":[Vector3(.115,1.257,.807),Vector3(-.038,1.31,.294),32.],
	"guide":[Vector3(-.616,1.294,.618),Vector3(CX-.312,1.343,.277),31.],
	"counter":[Vector3(-.191,1.229,.719),Vector3(CX-.024,1.18,.296),24.],
	"keys":[Vector3(.214,1.286,.873),Vector3(CX,1.065,.31),39.],
	"track":[Vector3(.328,1.42,1.141),Vector3(.714,1.259,.302),34.],
	"meters":[Vector3(.56,1.584,1.049),Vector3(.714,1.616,.313),42.],
	"search":[Vector3(.537,1.663,.779),Vector3(.717,1.49,.307),29.],
	"operator":[Vector3(.076,1.612,1.435),Vector3(.014,1.385,.282),54.]
}
func camera_transform(shot:String="operator")->Transform3D:
	var a:Array=SHOTS.get(shot,SHOTS.operator)
	return Transform3D(Basis.looking_at(a[1]-a[0],U),a[0])
func camera_fov(shot:String="operator")->float:
	return SHOTS.get(shot,SHOTS.operator)[2]

const PANEL:={
	"a":Vector3(.585,1.245,.274),"b":Vector3(.851,1.245,.274),
	"selector":Vector3(.718,1.229,.313),"shuttle":Vector3(.718,1.011,.301),
	"vu":Vector3(.718,1.747,.3218),"search":Vector3(.718,1.49,.3218),
	"counter":Vector3(CX-.024,1.183,.3174),"reset":Vector3(CX+.127,1.172,.29),
	"head":Vector3(CX-.036,1.293,TZ),"handset":Vector3(-.824,1.302,.414),
	"left":Vector3(CX-.232,CY,.328),"right":Vector3(CX+.232,CY,.328)
}
func control_point(control:String)->Vector3:
	var n:=control.to_lower()
	var id:=RIG_KEYS.find(n)
	if id>=0:return anchor("Key"+str(id))+B*.013
	if n=="selector":return PANEL.selector+Basis(B,lerpf(.672,-.672,_track))*U*.023
	if n=="shuttle":return PANEL.shuttle+Basis(B,-position_01*TAU*program_seconds*.441-_scan*.115)*R*.045
	return PANEL.get(n,Vector3.ZERO)
func active_button()->String:
	return RIG_KEYS[_key]
