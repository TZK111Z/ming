extends "res://assets/machines/cast.gd"
## Reversible two-person performance. All IK is solved anew at the requested time.
const VISOR=preload("res://assets/worklight/divers.gdshader")
const Cue=preload("res://assets/worklight/cues.gd")
const DOWN:=Vector3.DOWN
const AHEAD:=Vector3.FORWARD
const ZERO:=Vector3.ZERO
# start, land, root x / z, yaw, lead foot. Shoes stay planted between steps.
const LEAH:=[
	[.0,.0,-.624,1.528,-1.141,0],
	[.62,1.683,-.596,1.494,-1.375,1],
	[7.323,8.185,-.737,1.56,-1.257,0],
	[9.193,10.106,-.648,1.544,-1.292,1],
	[12.245,13.304,-.726,1.368,-.687,0],
	[13.304,14.137,-.964,1.188,.224,0],
	[16.688,17.761,-.943,1.226,-.12,1],
	[18.481,20.783,-1.196,1.253,.144,0],
	[24.718,25.935,-1.026,1.393,-.628,1],
	[25.935,26.89,-.69,1.526,-1.194,1],
	[29.536,30.701,-.358,1.512,-1.156,1],
	[31.782,32.637,-.51,1.474,-1.144,0],
	[35.343,36.381,-.401,1.505,-1.419,1],
	[38.923,39.734,-.579,1.57,-1.226,0],
	[42.052,43.201,-.641,1.565,-.541,0]]
const FINN:=[
	[.0,.0,.627,1.614,1.158,1],
	[4.585,5.488,.574,1.563,1.418,1],
	[6.451,7.315,.564,1.582,1.237,0],
	[12.273,13.267,.691,1.457,.883,1],
	[13.267,14.197,.828,1.261,.39,1],
	[19.243,20.115,.779,1.272,.414,0],
	[22.67,23.476,.897,1.241,-.053,1],
	[24.931,26.134,.751,1.367,.83,0],
	[26.192,27.321,.561,1.579,1.314,0],
	[30.328,31.069,.523,1.589,1.34,0],
	[32.753,33.839,.491,1.515,1.092,1],
	[35.119,36.319,.466,1.536,1.356,0],
	[39.093,40.006,.59,1.627,1.298,1],
	[40.621,41.482,.689,1.689,1.14,1],
	[42.088,43.203,.763,1.403,.596,1],
	[43.203,44.171,.843,1.223,.087,1]]

var at_time:=.0
var beam:=Transform3D.IDENTITY
var target:=Vector3.ZERO
var torso:=Transform3D.IDENTITY
var hands:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var anchors:=[Vector3.ZERO,Vector3.ZERO]
var grips:=Vector2.ZERO
var held:=Vector2.ZERO
var arm_shortfall:=Vector2.ZERO
var _side:=0
var _sign:=0.
var _wrist:=Transform3D.IDENTITY
var _pole:=Vector3.ZERO
var _grip:=.0
var _point:=.0
var _three:=.0

var shoulder:=Vector3.ZERO
func dress(id:int)->void:
	setup(str(id))
	_metal.shader=VISOR
	_metal.set_shader_parameter("brine",SALT)
	_metal.set_shader_parameter("stencils",SIGNS)
	_metal.set_shader_parameter("cast_labels",LABELS)
	_metal.set_shader_parameter("number_offset",Vector2((id-1)*.25,.0))
	if id>1:set_livery(WATCH[id-1])

func prepare(t:float,handlamp:Transform3D)->void:
	at_time=t
	beam=handlamp
	pose("idle",0.,0.,t,{"belt_open":1.})
	_metal.set_shader_parameter("power",Vector4(.058,.0,.0,.0))
	_metal.set_shader_parameter("bench_power",Cue.mains(t))
	_metal.set_shader_parameter("beam_origin",beam.origin+beam.basis.z*.214)
	_metal.set_shader_parameter("beam_axis",beam.basis.z)
	_metal.set_shader_parameter("beam_power",Cue.switch_on(t))
	_body(t)
	torso=transform*joint_frame("Chest")

func respond(other:Vector3,arm:Vector3)->void:
	var t:=at_time
	target=other
	shoulder=arm
	_focus(t)
	held=Vector2.ZERO
	for i in 2:
		_start_arm(i,t)
		if number==1:_teach(i,t)
		else:_watch(i,t)
		_finish_arm()
	_last_grip=Vector2(-1.,-1.)

func world(key:String)->Transform3D:
	return transform*joint_frame(key)

static func _station(item:Array)->Transform3D:
	return Transform3D(Basis(Vector3.UP,item[4]),Vector3(item[2],.0,item[3]))

func _stance(t:float)->Array:
	var stances:=LEAH if number==1 else FINN
	var current:=_station(stances[0])
	var soles:=[current,current]
	var weight:=.0
	var rise:=.0
	var offset:=.0
	for j in range(1,stances.size()):
		var step:Array=stances[j]
		var t0:float=step[0]
		if t<=t0:break
		var t1:float=step[1]
		var next:=_station(step)
		var last:=_station(stances[j-1])
		if t>=t1:
			current=next
			soles=[next,next]
			continue
		var u:=(t-t0)/(t1-t0)
		current=current.interpolate_with(next,smoothstep(.0,1.,u))
		for i in 2:
			var lead:bool=step[5]==i
			var v:=clampf((u-(.035 if lead else .499))/.457,.0,1.)
			var sole:=last.interpolate_with(next,smoothstep(.0,1.,v))
			var lift:=sin(v*PI)
			sole.origin+=U*lift*(.031+.022*last.origin.distance_to(next.origin))
			sole.basis=sole.basis*_rot(sin(v*TAU)*.085)
			soles[i]=sole
			weight+=lift*(1.-i*2)*.026
			rise+=lift*.012
		offset-=.016*pow(sin(u*TAU),2.)
		break
	transform=current
	var inv:=current.affine_inverse()
	for i in 2:
		var s:=float(i*2-1)
		var local:=Transform3D(_rot(0.,-.125*s),Vector3(s*.169,.104,.013+s*(.044 if number==1 else -.052)))
		var foot:Transform3D=inv*soles[i]*local
		soles[i]=foot
		anchors[i]=current*foot.origin
	return [soles,weight,offset+rise]

func _body(t:float)->void:
	var gait:=_stance(t)
	var feet:Array=gait[0]
	var first:=number==1
	var sec:=.0 if first else 1.472
	var breath:=sin(t*2.092+sec)+.261*sin(t*3.541+sec)
	var x:float=gait[1]+sin(t*1.923+sec)*.0081
	var y:float=gait[2]+breath*.0045-.021
	var z:=sin(t*1.478+sec)*.012
	var chest:=Vector3.ZERO
	if first:
		var duck:=Cue.beat(t,16.992,18.031,24.806,25.922)
		var w:=Cue.beat(t,7.132,7.561,8.273,9.307)
		var call:=Cue.beat(t,30.165,30.829,31.136,31.811)
		var pull:=Cue.beat(t,36.046,36.631,38.869,39.367)
		x+=Cue.f(t,[0.,-.022,1.637,.022,3.321,.039,4.431,-.022,6.23,-.036,7.643,.039,11.22,-.023,13.49,.023,14.671,-.054,16.73,.028,17.842,.027,19.61,-.069,23.3,-.091,24.697,-.032,26.04,.019,28.39,-.045,31.23,.015,32.727,-.044,36.281,.031,39.317,.017,42.31,-.02])
		y+=-.224*duck-.047*w-.03*call-.033*pull
		y+=Cue.f(t,[17.936,.0,18.45,-.024,19.33,-.016,20.96,.032,22.712,.018,23.604,.049,24.72,.0,27.241,-.031,28.582,.0,33.21,-.018,34.684,.0,37.323,-.025,37.886,.006,38.339,-.01,39.44,.0])
		z+=.074*duck+.068*w-.032*call
		z+=Cue.f(t,[32.27,.0,34.191,-.024,35.589,-.043,36.427,-.01,37.339,.024,38.19,-.058,38.931,-.013,39.449,.054,40.722,-.021,42.04,.0])
		chest=Cue.v(t,[
			0.,Vector3(-.067,.271,.061),1.572,Vector3(-.044,-.123,-.041),
			2.273,Vector3(-.08,-.171,-.043),3.414,Vector3(.016,-.181,.03),
			4.48,Vector3(.031,-.072,.067),5.18,Vector3(-.07,-.038,.032),
			6.364,Vector3(-.189,-.094,.052),7.068,Vector3(-.162,-.064,.03),
			7.529,Vector3(.207,-.266,-.137),8.53,Vector3(.079,-.181,-.041),
			9.472,Vector3(-.068,-.142,.041),10.848,Vector3(-.174,-.259,-.079),
			11.396,Vector3(-.113,-.113,-.062),12.233,Vector3(.041,.092,.058),
			13.437,Vector3(-.075,.385,.065),14.843,Vector3(-.257,.12,.109),
			16.02,Vector3(-.241,-.024,.025),16.89,Vector3(-.172,-.186,-.074),
			17.878,Vector3(-.575,-.017,.058),18.388,Vector3(-.625,-.039,.053),
			19.468,Vector3(-.619,.185,-.032),20.876,Vector3(-.569,.245,.031),
			22.752,Vector3(-.516,.184,.09),23.501,Vector3(-.592,.276,.063),
			24.795,Vector3(-.609,.187,-.039),25.864,Vector3(-.177,-.337,-.112),
			26.558,Vector3(-.041,-.214,.012),27.713,Vector3(-.146,-.187,.171),
			28.641,Vector3(.062,.016,-.115),29.86,Vector3(-.079,-.173,-.011),
			30.867,Vector3(-.131,-.061,.053),31.846,Vector3(-.027,.104,.111),
			32.468,Vector3(-.173,.369,.016),33.521,Vector3(-.09,.009,-.033),
			34.637,Vector3(.031,-.145,.043),35.318,Vector3(-.092,-.198,-.064),
			36.328,Vector3(-.131,.043,-.074),36.988,Vector3(-.102,.077,-.061),
			37.358,Vector3(.022,.113,.038),38.181,Vector3(-.168,.121,-.029),
			38.935,Vector3(-.101,.141,-.072),39.377,Vector3(.123,-.231,-.137),
			40.254,Vector3(-.039,-.161,.041),40.872,Vector3(-.167,-.123,.067),
			41.724,Vector3(-.116,-.064,.042),42.687,Vector3(-.047,.319,.02),
			44.,Vector3(-.103,-.1,.027)])
	else:
		var bow:=Cue.beat(t,11.083,11.957,12.048,12.782)
		var deny:=Cue.beat(t,34.636,35.304,35.532,36.165)
		var recoil:=Cue.beat(t,40.445,40.978,41.641,42.477)
		x+=Cue.f(t,[0.,.033,3.693,-.032,5.129,-.041,6.981,-.032,9.607,.054,11.971,.028,13.928,-.025,15.321,-.042,17.766,-.049,18.709,.012,20.47,-.039,24.668,.022,26.142,-.017,28.26,.046,29.684,-.041,33.259,.021,34.592,-.037,36.283,-.053,37.671,-.04,39.125,.033,42.716,.016,44.,-.06])
		y+=-.056*bow-.017*deny-.047*recoil
		y+=Cue.f(t,[0.,.0,7.362,-.018,10.137,.0,17.5,.0,18.697,-.043,20.583,.0,24.82,.0,27.865,-.026,29.345,.0,31.702,-.021,33.585,.0,36.469,-.026,37.153,-.012,37.436,-.032,37.972,-.009,39.266,-.018,40.22,.0,42.75,-.034,44.,-.211])
		z+=.051*deny+.058*recoil
		z+=Cue.f(t,[0.,.0,35.431,.0,36.411,-.036,37.302,-.07,38.2,.023,38.907,-.049,39.33,.068,40.4,.0,43.22,.0,44.,.048])
		chest=Cue.v(t,[
			0.,Vector3(-.029,.076,-.016),2.231,Vector3(-.113,.121,.061),
			3.919,Vector3(.019,.061,-.077),4.686,Vector3(-.082,.136,-.064),
			5.662,Vector3(-.174,-.062,.041),6.314,Vector3(-.133,-.011,.057),
			7.336,Vector3(-.197,-.105,-.02),8.537,Vector3(.038,-.002,-.067),
			9.484,Vector3(-.032,.197,.022),10.61,Vector3(-.012,.219,.049),
			11.016,Vector3(.059,.204,-.027),11.971,Vector3(-.433,.248,.06),
			12.823,Vector3(-.029,-.231,-.046),14.281,Vector3(-.109,-.141,.043),
			16.977,Vector3(-.102,.044,.069),17.996,Vector3(-.194,.073,.015),
			19.52,Vector3(-.18,.147,.022),20.627,Vector3(-.071,.053,.045),
			22.658,Vector3(-.035,.008,-.017),23.495,Vector3(-.213,-.149,-.052),
			24.911,Vector3(-.059,.026,.033),26.122,Vector3(-.021,.261,-.039),
			27.324,Vector3(-.105,.207,-.113),28.192,Vector3(-.198,.121,.225),
			29.302,Vector3(-.048,.004,.02),30.948,Vector3(.039,.112,-.066),
			32.265,Vector3(-.131,-.156,.013),33.418,Vector3(-.072,.07,-.084),
			34.216,Vector3(.001,.257,-.119),35.342,Vector3(.092,.34,.017),
			36.406,Vector3(-.109,-.103,.081),37.345,Vector3(-.188,-.126,.049),
			38.143,Vector3(.057,.038,-.017),38.96,Vector3(-.068,-.118,.017),
			39.351,Vector3(.129,.091,.088),40.499,Vector3(-.063,.193,-.064),
			40.91,Vector3(.216,.269,-.136),41.779,Vector3(.099,.199,-.087),
			42.482,Vector3(-.067,-.128,.068),43.627,Vector3(-.346,.094,.04),
			44.,Vector3(-.503,.196,.019)])
	chest+=Vector3(breath*.01,sin(t*2.834+sec)*.012,sin(t*3.08+sec)*.006)
	var pelvis:=Basis.from_euler(chest*Vector3(.36,.366,.31))
	var delta:=Vector3(x,y,z)
	for i in 2:
		var limb:Dictionary=_legs[i]
		var foot:Transform3D=feet[i]
		var root_joint:Vector3=_at.Hips+pelvis*(limb.a-_at.Hips)
		var diff:Vector3=root_joint+delta-foot.origin
		var reach:float=limb.upper+limb.lower-.001
		var lim:=sqrt(maxf(.0,reach*reach-diff.x*diff.x-diff.z*diff.z))
		delta.y=minf(delta.y,lim+foot.origin.y-root_joint.y)
	_bone("Hips",pelvis,delta)
	_bone("Chest",pelvis.transposed()*Basis.from_euler(chest))
	for i in 2:
		var foot:Transform3D=feet[i]
		_ik(i,pelvis,_at.Hips,delta,foot.origin,foot.basis,foot.basis*AHEAD+R*((i*2-1)*.12))

func _eyes(pt:Vector3)->Vector3:
	var u:=torso.basis.transposed()*(pt-world("Head").origin-U*.112).normalized()
	var yaw:=atan2(-u.x,maxf(-u.z,.197))
	var turn:=clampf(.858*yaw,-1.013,1.013)
	var lift:=clampf(.797*asin(clampf(u.y,-1.,1.)),-.564,.516)
	return Vector3(lift,turn,.0)

func _attention(t:float,points:Array)->Vector3:
	var j:=Cue.between(t,points)
	var q:=_eyes(points[j+1])
	if j+2>=points.size():return q
	return q.lerp(_eyes(points[j+3]),smoothstep(points[j],points[j+2],t))

# Small accented nods give cadence behind the opaque helmets.
const INFLECTION:=[1.56,2.333,3.134,4.682,5.228,6.087,7.846,8.593,9.773,10.408,11.322,12.49,12.865,14.343,15.319,16.583,17.996,18.469,20.168,20.9,22.561,23.73,24.59,25.376,26.656,27.483,28.186,29.79,30.537,31.78,32.992,34.363,35.62,37.205,37.724,38.514,39.246,40.481,41.64]
func _focus(t:float)->void:
	var first:=number==1
	var p:=target
	var look:=Vector3.ZERO
	if first:
		var circuit:=Vector3(-.012,2.938,.281)
		var high:=Vector3(-.581,3.354,1.413)
		p=_attention(t,[
			0.,Cue.mark(t),.569,Cue.mark(t),1.36,target,
			3.211,target,3.768,circuit,4.386,circuit,4.801,high,
			5.258,beam.origin,5.975,beam.origin,6.573,target,7.235,beam.origin,
			7.623,Vector3(-.047,1.875,1.917),8.137,beam.origin,8.881,target,
			11.439,target,11.969,target-Vector3.UP*.21,12.347,target,
			13.256,Cue.mark(t),15.732,Cue.mark(t),16.33,Cue.POINTER,
			17.125,Cue.POINTER,17.669,Cue.handle(t),18.826,Cue.handle(t),
			19.57,Cue.mark(t),21.661,Cue.POINTER,22.126,Vector3(.91,1.82,.44),
			22.777,Vector3(.867,1.751,.473),23.361,Cue.mark(t),24.813,Cue.POINTER,
			25.41,Vector3(.899,1.883,.5),25.967,target,27.411,target,
			27.942,Vector3(-.112,1.332,1.743),28.551,target,
			31.247,target,31.829,Cue.POINTER,32.631,Vector3(.641,.779,.712),
			33.105,target,34.194,target,34.733,beam.origin,35.164,target,35.611,beam.origin,
			36.646,beam.origin,37.072,target,37.673,target,38.012,beam.origin,
			38.691,beam.origin,38.967,target,39.458,beam.origin,39.986,target,
			41.732,target,42.357,Cue.POINTER,43.063,Vector3(.693,1.174,.5),
			43.677,target,44.,target])
		look=Cue.v(t,[
			.0,Vector3(.03,.07,-.032),1.473,Vector3(.039,-.059,-.07),
			2.472,Vector3(-.017,.031,.075),3.255,Vector3(.064,-.028,-.087),
			4.426,Vector3(.035,-.018,.014),5.237,Vector3(-.03,.024,.145),
			6.248,Vector3(.11,-.065,.166),7.355,Vector3(-.044,-.336,-.182),
			8.113,Vector3(-.052,.106,.123),9.706,Vector3(.06,-.02,-.061),
			10.897,Vector3(-.064,.094,.197),11.607,Vector3(.049,-.031,.061),
			12.326,Vector3(.06,-.092,-.083),13.358,Vector3(.04,.024,-.02),
			15.247,Vector3(.022,-.043,-.107),17.531,Vector3(.039,.025,.059),
			20.565,Vector3(-.084,.064,.092),21.774,Vector3(.021,-.071,-.056),
			23.031,Vector3(.07,-.089,.108),24.607,Vector3(.006,.021,.017),
			26.126,Vector3(-.022,.109,-.081),27.624,Vector3(.042,-.073,.216),
			28.674,Vector3(.063,.013,-.073),30.853,Vector3(-.062,.087,.11),
			32.242,Vector3(.113,-.02,-.101),33.549,Vector3(.049,.026,-.139),
			34.816,Vector3(-.081,-.05,.076),35.524,Vector3(.041,-.049,.038),
			36.934,Vector3(-.015,.097,.145),37.225,Vector3(.06,-.137,.061),
			37.745,Vector3(.053,.083,-.032),38.409,Vector3(-.036,.02,.044),
			39.421,Vector3(.132,-.113,-.107),40.586,Vector3(-.099,.094,.173),
			41.372,Vector3(.055,-.018,.089),42.17,Vector3(.092,.047,-.054),
			43.812,Vector3(.031,-.11,.132)])
		for i in INFLECTION.size():
			var dt:float=t-INFLECTION[i]
			if dt<-.19 or dt>.297:continue
			var q:float=.038+.022*sin(i*68.2)+.021*cos(i*17.41)
			look.x+=q*(.341*Cue.beat(dt,-.19,-.117,-.102,-.033)-Cue.beat(dt,-.107,.016,.028,.21)+.33*Cue.beat(dt,.085,.211,.225,.297))
			look.z+=.29*q*sin(dt*17.1+i*2.19)
	else:
		p=_attention(t,[
			.0,Vector3(.267,1.581,.49),.84,target,2.092,target,2.453,Vector3(-.27,1.528,1.789),
			2.976,target,3.762,target,4.137,Vector3(.231,3.055,.823),
			4.49,Vector3(.237,3.045,.811),5.247,beam.origin,6.15,beam.origin,6.612,target,
			9.939,target,10.257,Vector3(-.191,1.225,1.885),10.646,target,
			11.388,target,11.963,Vector3(-.313,.362,1.568),12.748,target,
			13.236,Cue.mark(t),16.12,Cue.mark(t),16.64,Cue.POINTER,
			17.542,Cue.POINTER,18.067,Cue.handle(t),19.587,Cue.handle(t),
			20.309,Cue.mark(t),21.619,Cue.POINTER,22.418,Vector3(1.268,1.581,.5),
			23.411,Vector3(.967,1.732,.5),24.924,Vector3(.891,1.916,.471),25.608,target,
			26.707,target,27.243,Vector3(-.167,1.348,1.75),28.26,target,31.141,target,
			31.721,Vector3(.694,1.11,.491),32.279,Vector3(.687,.875,.693),
			33.106,target,34.613,target,35.223,beam.origin,35.764,target,
			36.051,target,36.397,beam.origin,37.114,beam.origin,37.616,target,
			38.61,target,39.023,beam.origin,40.258,beam.origin,40.738,target,
			41.046,Vector3(.007,1.922,1.92),41.667,target,
			42.256,target,42.807,Vector3(.862,1.847,.467),43.346,Vector3(.68,.81,.642),
			44.,Vector3(.671,.782,.641)])
		look=Cue.v(t,[
			.0,Vector3(.028,.018,.02),2.838,Vector3(.017,.05,-.064),
			3.101,Vector3(-.122,-.038,-.037),3.454,Vector3(.069,.024,-.041),
			4.568,Vector3(.074,.01,.122),5.342,Vector3(-.031,-.031,-.023),
			6.741,Vector3(-.133,.084,.084),7.429,Vector3(-.018,.026,-.116),
			8.66,Vector3(.074,-.063,.151),9.973,Vector3(.017,.04,.092),
			10.642,Vector3(-.031,-.051,-.069),11.134,Vector3(.126,.03,-.088),
			11.939,Vector3(-.026,-.043,.036),12.75,Vector3(.089,-.014,-.144),
			14.31,Vector3(.044,.013,.044),16.73,Vector3(-.072,-.076,.068),
			18.32,Vector3(.058,-.042,-.12),22.417,Vector3(.031,-.038,-.081),
			24.769,Vector3(-.064,.064,.06),25.543,Vector3(-.012,-.086,-.106),
			26.918,Vector3(.086,.021,.049),27.687,Vector3(-.011,-.051,.169),
			28.146,Vector3(-.049,.131,.282),28.556,Vector3(.082,-.068,-.234),
			29.117,Vector3(.022,.07,.053),30.461,Vector3(-.026,-.065,-.126),
			31.239,Vector3(.089,-.084,-.117),32.263,Vector3(.034,.031,.08),
			33.172,Vector3(.107,-.051,-.14),33.578,Vector3(-.094,.031,-.107),
			34.189,Vector3(.131,.148,-.182),35.235,Vector3(.044,-.096,.042),
			36.262,Vector3(-.073,-.092,.076),37.317,Vector3(.043,.044,.168),
			38.163,Vector3(.11,.184,-.037),38.721,Vector3(-.034,-.131,.051),
			39.475,Vector3(-.137,-.104,.103),39.966,Vector3(-.083,.143,.144),
			40.777,Vector3(.126,.173,-.153),41.319,Vector3(-.04,-.094,-.074),
			41.878,Vector3(.112,.028,.118),42.702,Vector3(-.036,.034,-.07),
			44.,Vector3(.074,.039,-.027)])
	var turn:=p.y
	var lift:=p.x
	var sway:=.011*sin(t*3.241+number)+.0045*sin(t*5.681+number*3.36)
	_bone("Head",_rot(lift+look.x+sway,turn+look.y+sway*.861,look.z+sway*.438))


# Finger direction and palm normal are specified in stage space.
func _palm(d:Vector3,n:Vector3)->Basis:
	d=d.normalized()
	var x:=(-_sign*n).slide(d).normalized()
	return Basis(x,-d,x.cross(-d))

func _start_arm(i:int,t:float)->void:
	_side=i
	_sign=float(i*2-1)
	var phase:=.4+number*3.462+i*2.918
	var breath:=sin(t*2.282+phase)
	var sway:=sin(t*1.921+phase)*.021+.004*sin(t*3.431+phase)
	var elbow:=Vector3(_sign*.534,-.627,.884)
	var root:=world("Arm%d"%i).origin
	var delta:=Vector3(_sign*(.086+sway),-.499+breath*.024,-.141+sway)
	delta+=Vector3(0.,.074,-.181)*Cue.beat(t,16.713,17.982,24.734,25.681)*(1. if number==1 else .0)
	_pole=torso.basis*elbow
	_wrist=Transform3D(torso.basis*_rot(.142+breath*.067,.064*_sign,-.011*_sign),root+torso.basis*delta)
	_grip=.297+.061*breath
	_point=.0
	_three=.0

func _reach(w:float,goal:Transform3D,pole:Vector3,g:float,index:=.0,three:=.0,arc:=Vector3.ZERO,turn:=0)->void:
	if w<=0.:return
	if turn:
		# Authored direction for turns through a half rotation. A shortest-arc
		# slerp can otherwise change side as an adjacent body pose changes.
		var q:=(_wrist.basis.transposed()*goal.basis).get_rotation_quaternion()
		if q.y*float(turn)<.0:q=-q
		var rot:=Basis(Quaternion.IDENTITY.slerpni(q,w))
		_wrist=Transform3D(_wrist.basis*rot,_wrist.origin.lerp(goal.origin,w))
	else:
		_wrist=_wrist.interpolate_with(goal,w)
	_wrist.origin+=arc*sin(w*PI)
	_pole=_pole.lerp(torso.basis*pole,w)
	_grip=lerpf(_grip,g,w)
	_point=lerpf(_point,index,w)
	_three=lerpf(_three,three,w)

func _shape(weight:float,p:Vector3,d:Vector3,n:Vector3,g:float,index:=.0,three:=.0,arc:=Vector3.ZERO,pole:=Vector3.ZERO,turn:=0)->void:
	if weight<=0.:return
	if pole==Vector3.ZERO:pole=Vector3(_sign*.693,-1.,.306)
	_reach(weight,Transform3D(_palm(d,n),p),pole,g,index,three,arc,turn)

func _finish_arm()->void:
	var id:=_side
	var inv:=transform.affine_inverse()
	var arm_dir:=world("Arm%d"%id).origin.direction_to(_wrist.origin)
	var ref:=_pole.slide(arm_dir).normalized()
	var desired:=_wrist.basis.y.slide(arm_dir)
	var amount:=float(held[id])
	if number==2 and id==0:amount=maxf(amount,Cue.ease(at_time,42.61,43.863))
	var adjusted:=_pole
	if amount>.0001 and desired.length_squared()>.0001:
		var offset:=ref.signed_angle_to(desired.normalized(),arm_dir)
		var fade:=smoothstep(.012,.268,desired.length())*(1.-smoothstep(2.662,PI,absf(offset)))
		var shift:=clampf(offset*.726,-1.031,1.031)
		adjusted=ref.rotated(arm_dir,shift*fade*amount)
	_guided_hand(id,inv*_wrist.origin,inv.basis*_wrist.basis,inv.basis*adjusted)
	# Turn the palm on the shaft to follow a high beam. Preserve both the
	# barrel centre and the shaft direction as the forearm changes angle.
	var on_lamp:=float(held[id]) if (number==2 and id==0 and at_time<39.3) or (number==1 and id==1 and at_time>35.) else 0.
	if on_lamp>0.:
		var along:=world("Forearm%d"%id).origin.direction_to(_wrist.origin)
		var amount0:=along.angle_to(-_wrist.basis.y)
		if amount0>1.01:
			var shaft:=_wrist.basis.z
			var projected:=along.slide(shaft)
			var scale:=smoothstep(.11,.426,projected.length())
			var delta:=(-_wrist.basis.y).signed_angle_to(projected.normalized(),shaft)
			var step:=minf(.311,(amount0-1.01)*.852)*on_lamp*scale
			var b:=Basis(shaft,clampf(delta,-step,step))*_wrist.basis
			var grip_local:=Vector3(-_sign*.052,-.071,-.004)
			var moved:=_wrist*grip_local-b*grip_local
			if moved.distance_to(world("Arm%d"%id).origin)<.578:
				_wrist=Transform3D(b,moved)
				_guided_hand(id,inv*_wrist.origin,inv.basis*b,inv.basis*adjusted)
	# Independent pronation about the elbow-to-wrist axis. Keep the shoulder,
	# bent elbow and palm contacts fixed. Correct unsupported transitional bends.
	var key:=str(id)
	var arm:=joint_frame("Arm"+key)
	var elbow:=joint_frame("Forearm"+key)
	var hand:=joint_frame("Hand"+key)
	var axis:=elbow.origin.direction_to(hand.origin)
	var flexion:=axis.angle_to(-hand.basis.y)
	var wide:=float(held[id])
	if number==2 and id==1:wide=Cue.beat(at_time,5.348,5.482,6.413,6.671)
	if number==2 and id==0:wide=maxf(wide,Cue.ease(at_time,42.474,43.937))
	if flexion>1.029:
		var bend:=(flexion-1.029)/flexion*(1.-wide)
		var corr:=Quaternion.IDENTITY.slerp(Quaternion(-hand.basis.y,axis),bend)
		hand.basis=Basis(corr)*hand.basis
	var spin:=(hand.basis*elbow.basis.transposed()).get_rotation_quaternion()
	var turn:=wrapf(2.*atan2(Vector3(spin.x,spin.y,spin.z).dot(axis),spin.w),-PI,PI)
	var fraction:=clampf(1.-smoothstep(2.28,3.13,absf(turn)),.0,1.)
	var value:=clampf(turn*.548,-1.14,1.14)
	var wind:=value*fraction
	if id==1 and number==1:
		# Broad, deliberate rotation of the cuff at the count and the flinch.
		var count:=Cue.beat(at_time,.68,1.347,3.04,4.156)
		var shade:=Cue.beat(at_time,7.067,7.485,8.524,9.445)
		wind=lerpf(wind,.167*count-.654*shade,Cue.beat(at_time,.43,.68,3.603,4.342)+Cue.beat(at_time,6.618,6.942,8.901,9.547))
	if id==1 and number==2:
		wind=lerpf(wind,.21,Cue.beat(at_time,4.533,4.881,7.21,7.477))
	var fore:=Basis(axis,wind)*elbow.basis
	_bone("Forearm"+key,arm.basis.transposed()*fore)
	_bone("Hand"+key,fore.transposed()*hand.basis)
	grips[id]=_grip
	hands[id]=_wrist
	arm_shortfall[id]=world("Hand%d"%id).origin.distance_to(_wrist.origin)
	_digits(id,_grip)
	if amount>.0001:_cylinder(id,amount,on_lamp>.0)
	if (id==0 and number==2) or (id==1 and number==1):
		var ready:=Cue.ease(at_time,35.584,36.038) if number==1 else 1.-Cue.ease(at_time,39.184,39.436)
		if ready>.0001:
			var rest:=Vector3(-.143-.611*_grip,_sign*.44*_grip,-_sign*.14*_grip)
			var lift:=Vector3(-.119,.247*_sign,-1.176*_sign)
			var curl:=Vector3(-.09,.507*_sign,-.88*_sign)
			_bone("Thumb"+key,Basis.from_euler(rest.lerp(lift,ready).lerp(curl,on_lamp)))
	if id==1 and number==1:
		var place:=Cue.beat(at_time,17.436,17.792,25.238,25.514)
		if place>.0001:
			var rest:=Vector3(-.143-.611*_grip,.44*_grip,-.14*_grip)
			var wide_thumb:=Vector3(.228,.292,-1.268)
			var clasp:=Vector3(.12,.331,-1.16)
			_bone("Thumb"+key,Basis.from_euler(rest.lerp(wide_thumb,place).lerp(clasp,amount)))
	var extend:=maxf(_point,_three)
	if extend>.0001:
		for j in 4:
			var w:=extend if j==0 else (_three if j<3 else .0)
			if w<.001:continue
			var digit:=str(id)+str(j)
			var angle:=lerpf(.029*(j-1.5),.264*(1-j),_three)
			var g:=clampf(_grip*(.953+.039*j),.0,1.)
			_bone("Digit"+digit,_rot(angle,.0,-_sign*lerpf(.11+1.123*g,.027,w)))
			_bone("Curl"+digit,_rot(.0,.0,-_sign*lerpf(.151+1.417*g,.051,w)))

func _cylinder(id:int,amount:float,small:bool)->void:
	# The original knurled crank is 98 mm across. The 44 mm torch admits a
	# very different thumb placement and substantially more finger curl.
	var g:=(.083 if id==1 else .061) if small else (.144 if id==1 else .154)
	var near:=Vector4(.78,.90,.84,.75) if small else Vector4(.64,.74,.68,.549)
	var far:=Vector4(.815,.93,.853,.51) if small else Vector4(.356,.358,.395,.314)
	var thumb:=Vector3(-.09,.507*_sign,-.88*_sign) if small else Vector3(.12,.331*_sign,-1.16*_sign)
	for j in 4:
		var normal:=clampf(g*(.953+.039*j),.0,1.)
		var digit:=str(id)+str(j)
		_bone("Digit"+digit,_rot(.029*(j-1.5),.0,-_sign*lerpf(.11+1.123*normal,near[j],amount)))
		_bone("Curl"+digit,_rot(.0,.0,-_sign*lerpf(.151+1.417*normal,far[j],amount)))
	var init:=Vector3(-.143-.611*g,_sign*.44*g,-_sign*.14*g)
	_bone("Thumb"+str(id),Basis.from_euler(init.lerp(thumb,amount)))

func _show_target(w:float,pt:Vector3)->void:
	if w<=0.:return
	var joint:=world("Arm0").origin
	var ray:=(pt-joint+Vector3(.0,.126,-.013)).normalized()
	var d:=(ray+Vector3(.073,.057,.012)).normalized()
	var rot:=_palm(d,Vector3(1.,-.42,.051))
	var end:=pt-d*.083-rot*Vector3(.009,-.155,-.039)
	var p:=joint+(end-joint).limit_length(.552)
	_reach(w,Transform3D(rot,p),Vector3(-.77,-1.,.234),.816,1.,0.,Vector3(-.129,.042,-.093))

func _teach(i:int,t:float)->void:
	var p1:=world("Arm%d"%i).origin
	var ripple:=Vector3(sin(t*5.31),sin(t*4.111),sin(t*3.27))*.009
	var duck:=Cue.beat(t,17.053,18.046,24.897,25.936)
	if i==0:
		# Reach toward the work lights, then let the gesture trail off.
		var flick:=Cue.beat(t,3.113,3.938,4.505,5.255)
		var drop:=Cue.ease(t,4.117,4.451)
		_shape(flick,p1+Vector3(.198,lerpf(.145,-.074,drop),-.256),Vector3(.389,.927-drop*.993,-.521),Vector3(.416,-.34,.86),lerpf(.637,.341,drop),1.-drop,.0,Vector3(.086,.054,.041))
		# She indicates the silver strip first, then the stationary wedge.
		var witness:=Cue.beat(t,13.517,14.563,17.013,17.764)
		var trace:=Cue.f(t,[14.11,.0,15.069,-.206,15.744,.071,16.108,.0,16.962,1.])
		var aim:=Cue.mark(t).lerp(Cue.POINTER,maxf(trace,0.))
		aim+=Vector3(-.096,.056,.0)*minf(.0,trace)*5.+ripple
		_show_target(witness,aim)
		# Crouch, free palm braced against her thigh.
		var brace:=Cue.v(t,[17.21,Vector3(-1.271,.792,.981),18.346,Vector3(-1.227,.624,1.044),20.795,Vector3(-1.494,.674,1.152),24.756,Vector3(-1.456,.649,1.129),25.81,Vector3(-1.288,.931,1.291)])
		_shape(duck,brace,Vector3(-.061,-1.,-.183),Vector3(1.,-.3,-.219),.261,.0,.0,Vector3(-.107,.057,.063),Vector3(-.712,.021,.76))
		# A little victorious tap over the sternum after the pull.
		var mine:=Cue.beat(t,39.022,39.714,41.574,42.563)
		var beat:=Cue.beat(t,39.961,40.137,40.191,40.324)+Cue.beat(t,40.372,40.502,40.593,40.786)
		var q:=torso*Vector3(-.146,.236,-.332+.035*beat)
		_shape(mine,q,torso.basis*Vector3(.789,.379,.09),torso.basis*B,.323,.0,.0,Vector3(-.044,.084,-.123))
		return

	# Three. The wrist turns to face Finn after she counts it off.
	var count:=Cue.beat(t,.734,1.598,2.881,4.202)
	var rot:=Cue.ease(t,2.023,2.681)
	var palm:=Cue.v(t,[.0,Vector3(-.332,1.313,1.825),1.612,Vector3(-.143,1.424,1.683),2.335,Vector3(-.087,1.461,1.653),2.921,Vector3(-.081,1.424,1.665),3.791,Vector3(-.241,1.249,1.838)])
	_shape(count,palm+ripple,Vector3(.019+rot*.18,1.,-.081),Vector3(-.533+rot*.431,-.082,-1.),.946,.0,Cue.ease(t,.931,1.522),Vector3(.085,.127,.048))
	# Lamp in the eyes. Fast recoil followed by a slower peek round the glove.
	var shade:=Cue.beat(t,7.062,7.558,8.522,9.627)
	var gaze:=Cue.v(t,[7.124,Vector3(-.316,1.279,1.967),7.536,Vector3(-.373,1.496,1.782),7.918,Vector3(-.343,1.529,1.73),8.438,Vector3(-.28,1.439,1.732),9.332,Vector3(-.277,1.167,1.873)])
	_shape(shade,gaze+ripple,Vector3(.151,1.,-.128),Vector3(.994,-.188,-.127),.048,.0,.0,Vector3(.093,.142,.036))
	# "Something nice". A small invitation, fingers slowly curling in.
	var ask:=Cue.beat(t,9.046,9.757,11.738,12.944)
	var curl:=Cue.beat(t,9.818,10.326,10.376,10.757)+Cue.beat(t,10.853,11.162,11.254,11.678)
	var open:=Cue.v(t,[9.,Vector3(-.396,1.241,1.863),9.743,Vector3(-.284,1.232,1.887),10.222,Vector3(-.256,1.286,1.834),10.81,Vector3(-.218,1.252,1.867),11.398,Vector3(-.269,1.274,1.841),12.016,Vector3(-.264,1.161,1.802)])
	_shape(ask,open+ripple,Vector3(1.,.063+.476*curl,-.199),Vector3(.0,1.,-.073),.116+.391*curl,.0,.0,Vector3(.047,.016,.124))
	# The actual stock crank. The barrel does not spin in the glove.
	var span:=Cue.beat(t,17.193,18.109,24.877,25.489)
	var hold:=Cue.beat(t,18.047,18.221,24.794,25.025)
	held[1]=hold
	_reach(span,Cue.crank(t),Vector3(.79,-.236,.679),.144+.499*hold,.0,.0,Vector3(.043,.061,.112))
	# Describe a turning cage with the raised index, two unequal revolutions.
	var around:=Cue.beat(t,25.816,26.57,28.457,29.211)
	var a:=TAU*Cue.f(t,[26.513,.0,28.567,1.811])
	var radius:=Cue.f(t,[26.42,.0,26.984,.061,27.71,.092,28.684,.031])
	var orbit:=Vector3(cos(a)*radius*1.062,sin(a)*radius*.695+.012*sin(a*2.),sin(a)*radius*.781)
	var pos:=Vector3(-.273,1.331,1.798)+orbit+ripple
	_shape(around,pos,Vector3(.163,.881,-.06)+orbit*4.43,Vector3(.466,.0,-.593),.756,1.,.0,Vector3(.079,.048,.069))
	# Contact with the near shoulder, release and a glance to the controls.
	var touch:=Cue.beat(t,29.782,30.772,31.293,32.091)
	var tap:=Cue.beat(t,30.729,30.887,30.944,31.04)
	var withdraw:=Cue.ease(t,31.18,31.377)
	var near:=shoulder+Vector3(-.243,.075+.036*withdraw,.026+.071*withdraw)+U*.039*tap
	_shape(touch,near,Vector3(.77,-.211,-.199),Vector3(.061,-1.,.123),.143,.0,.0,Vector3(-.034,.136,.163))
	# She sweeps the same arm away from his shoulder, back to the controls.
	var offer:=Cue.beat(t,31.196,31.884,32.988,33.817)
	var invit:=Cue.v(t,[31.19,Vector3(.071,1.431,1.626),31.946,Vector3(-.081,1.319,1.294),32.643,Vector3(-.063,1.311,1.242),33.261,Vector3(-.12,1.157,1.404)])
	_shape(offer,invit+ripple,Vector3(.673,.173,-.736),Vector3(.091,.937,.234),.138,.261,.0,Vector3(.061,.114,-.058),Vector3.ZERO,-1 if t<32.0 else 0)
	# First the open request, then a feint. She catches the front half.
	var take:=Cue.beat(t,33.694,34.579,36.496,36.728)
	var reach:=Cue.v(t,[33.67,Vector3(-.293,1.114,1.879),34.564,Vector3(-.118,1.263,1.826),34.947,Vector3(-.045,1.314,1.815),35.367,Vector3(-.153,1.213,1.864),35.761,Vector3(-.098,1.256,1.838),36.326,Vector3(-.081,1.308,1.784)])
	_shape(take,reach+ripple,Vector3(.942,.218,-.334),Vector3(.03,1.,.09),.144,.0,.0,Vector3(.078,.047,.056))
	var catches:=Cue.ease(t,35.793,36.382)
	var close:=Cue.ease(t,36.211,36.528)
	held[1]=maxf(close,held[1])
	var finger_pole:=Vector3(.687,-1.,.317).lerp(Vector3(.349,-1.088,-.441),Cue.ease(t,42.13,43.021))
	_reach(catches,Cue.grasp(t,1,beam),finger_pole,.083+.701*close,.0,.0,Vector3(.122,-.181,.019))


func _watch(i:int,t:float)->void:
	var ripple:=Vector3(sin(t*4.221),sin(t*5.227),sin(t*3.214))*.009
	# Palms go up half a beat apart in mock surrender.
	var off:=.123*i
	var up:=Cue.beat(t,40.123+off,40.796+off,41.568+off,42.752+off)
	var p:=world("Arm%d"%i).origin
	var motion:=sin(t*5.691+off)*.036
	var surrender:=p+torso.basis*Vector3(_sign*(.134+motion),.111+.032*i,-.271)
	_shape(up,surrender+ripple,torso.basis*Vector3(_sign*.19,1.,-.123),torso.basis*AHEAD,.071,.0,.0,Vector3(.081,.097,.024))
	if i==0:
		# Release follows the first tug. The fingers are still reaching for
		# the barrel as it leaves the glove.
		var pull:=Cue.beat(t,38.92,39.305,39.964,40.743)
		var hand:=Cue.v(t,[39.015,Vector3(.049,1.342,1.86),39.374,Vector3(.217,1.316,1.944),39.686,Vector3(.162,1.285,1.946),40.076,Vector3(.263,1.343,1.901)])
		_shape(pull,hand+ripple,Vector3(-.932,.281,-.101),Vector3(.073,.892,-.146),.23)
		var stay:=1.-Cue.ease(t,39.019,39.271)
		var grip:=1.-Cue.ease(t,38.856,39.091)
		held[0]=grip
		var flex:=Cue.beat(t,22.733,23.426,25.576,26.533)
		var wrist_pole:=Vector3(-.69,-1.,.325).lerp(Vector3(-.41,-1.136,-.571),flex)
		_reach(stay,Cue.grasp(t,0,beam),wrist_pole,.061+.707*grip,.0,.0,Vector3(.01,-.124,.037))
		# He finally stops arguing and reaches for the second crank himself.
		var try:=Cue.ease(t,42.39,44.16)
		var other:=Vector3(.906,1.141,.0)+Cue.HANDLE
		var d:=Vector3(.371,-.927,.0).normalized()
		var b:=Basis(d.cross(AHEAD),-d,B)
		var reach:=Transform3D(b,other-b*Vector3(.079,-.073,-.005))
		_reach(try,reach,Vector3(-.74,-.383,.58),.154+.353*Cue.ease(t,43.84,44.18),.0,.0,Vector3(-.193,.083,.253))
		return

	# He feels for the switch with his opposite index.
	var strut:=Cue.beat(t,4.677,5.554,6.416,7.324)
	var press:=Cue.beat(t,5.989,6.186,6.413,6.56)
	var button:=beam.origin+beam.basis.y*(.092-.0528*press-Cue.button_travel(t))
	var finger:=Vector3(-.292,-.437,.853).normalized()
	var point:=_palm(finger,Vector3(-.061,-.897,-.109))
	_reach(strut,Transform3D(point,button-point*Vector3(-.01,-.154,-.039)),Vector3(.931,-.037,.622),.709,1.,.0,Vector3(-.132,.082,-.061),1 if t>6.29 else 0)
	# He accepts the praise in an exaggerated little bow.
	var bow:=Cue.beat(t,9.972,10.885,12.278,13.325)
	var chest:=torso*Vector3(.103,.222,-.303)
	_shape(bow,chest,torso.basis*Vector3(-.83,.425,.134),torso.basis*B,.162,.0,.0,Vector3(-.105,.071,-.114))
	var tipsy:=Cue.beat(t,27.572,28.021,28.494,29.458)
	var point_up:=p+torso.basis*Vector3(.183,.042,-.293)
	_shape(tipsy,point_up,torso.basis*Vector3(.227,.647,-.433),torso.basis*Vector3(.194,-.669,-.71),.111,.0,.0,Vector3(.011,.117,-.074))
	# A hand gesturing to the lamp, with the other hand firmly round it.
	var keep:=Cue.beat(t,33.083,33.831,34.626,35.614)
	var pos:=Cue.v(t,[33.16,Vector3(.409,1.166,1.258),33.928,Vector3(.241,1.263,1.351),34.466,Vector3(.189,1.314,1.439),35.415,Vector3(.343,1.164,1.392)])
	_shape(keep,pos+ripple,Vector3(-.491,.257,.853),Vector3(-.221,-.81,.011),.621,.961,.0,Vector3(-.011,.082,-.117))
