extends RefCounted
## The shared stage clock. Coordinates are metres in the bay, +Z facing the crew.
const DURATION:=44.0
const CUTS:=[0.,1.811,5.26,6.659,9.825,13.532,17.373,19.926,21.774,25.062,29.462,33.378,36.705,39.471,42.36,44.0]
const HUB:=Vector3(-.906,1.141,0.)
const POINTER:=Vector3(-.906,1.883,.499)
const HANDLE:=Vector3(-.270974,-.372956,.742)
const COLOURS:=[Color("de531c"),Color("e9a129")]

static func ease(t:float,a:float,b:float)->float:
	return smoothstep(a,b,t)

static func beat(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

static func between(t:float,points:Array)->int:
	var n:=0
	while n+2<points.size() and t>=points[n+2]:
		n+=2
	return n

static func f(t:float,points:Array)->float:
	if t<=points[0]:return points[1]
	var n:=between(t,points)
	if n+2>=points.size():return points[n+1]
	return lerpf(points[n+1],points[n+3],smoothstep(points[n],points[n+2],t))

static func v(t:float,points:Array)->Vector3:
	if t<=points[0]:return points[1]
	var n:=between(t,points)
	if n+2>=points.size():return points[n+1]
	var p:Vector3=points[n+1]
	return p.lerp(points[n+3],smoothstep(points[n],points[n+2],t))

static func shot(t:float)->int:
	var n:=0
	while n<CUTS.size()-2 and t>=CUTS[n+1]:n+=1
	return n

static func detent(t:float,a:float,b:float)->float:
	# The worm drive coasts past the stop very slightly and settles in the notch.
	return 1.032*smoothstep(a,b,t)-.032*smoothstep(b,b+.095,t)

static func turn(t:float)->Vector2:
	# Initial +4/-6 in 24 positions. Four trim teeth centre just A.
	# Then one more trim and one common turn bring BOTH marks under their keys.
	var trim:=detent(t,18.324,18.62)+detent(t,18.742,19.016)+detent(t,19.223,19.638)+detent(t,20.19,20.898)
	trim+=detent(t,22.883,23.39)
	var common:=detent(t,23.822,24.598)
	return Vector2(60.-15.*trim+15.*common,-90.+15.*trim+15.*common)

static func handle(t:float)->Vector3:
	return HUB+HANDLE.rotated(Vector3.BACK,deg_to_rad(turn(t).x))

static func mark(t:float)->Vector3:
	return HUB+Vector3(0.,.576,.499).rotated(Vector3.BACK,deg_to_rad(turn(t).x))

static func mains(t:float)->float:
	return 1.-beat(t,4.177,4.239,4.318,4.375)*.862-smoothstep(4.443,4.548,t)

static func button_travel(t:float)->float:
	# The glove sits on the knurl for a fraction of a second before it clicks.
	return .0032*beat(t,6.196,6.26,6.341,6.405)

static func switch_on(t:float)->float:
	return smoothstep(6.242,6.294,t)

# Central switch location in the two-colour lamp. Holders grasp the barrel 66 mm
# either side. Motion is given in stage space so neither actor drives the other.
const TORCH:=[
	0.,Vector3(.302,1.032,1.976),
	2.43,Vector3(.243,1.083,1.934),
	3.57,Vector3(.30,1.056,1.913),
	4.48,Vector3(.327,1.026,1.91),
	4.74,Vector3(.305,1.082,1.895),
	5.394,Vector3(.132,1.281,1.637),
	5.731,Vector3(.121,1.294,1.628),
	6.28,Vector3(.116,1.281,1.615),
	6.464,Vector3(.122,1.252,1.65),
	6.893,Vector3(.14,1.312,1.76),
	7.276,Vector3(.158,1.453,1.915),
	7.599,Vector3(.169,1.429,1.927),
	8.394,Vector3(.201,1.415,1.93),
	8.923,Vector3(.228,1.309,1.89),
	9.346,Vector3(.277,1.122,1.914),
	10.113,Vector3(.306,1.085,1.952),
	10.787,Vector3(.291,1.132,1.947),
	11.317,Vector3(.302,1.104,1.89),
	12.037,Vector3(.248,1.052,1.821),
	12.746,Vector3(.193,1.282,1.651),
	13.48,Vector3(.273,1.365,1.189),
	14.311,Vector3(.391,1.411,.876),
	15.378,Vector3(.413,1.426,.887),
	16.736,Vector3(.387,1.511,.909),
	17.415,Vector3(.426,1.52,.911),
	18.217,Vector3(.477,1.253,.895),
	19.548,Vector3(.413,1.218,.908),
	20.027,Vector3(.468,1.387,.932),
	21.114,Vector3(.465,1.545,.921),
	22.418,Vector3(.478,1.516,.892),
	23.68,Vector3(.619,1.481,.847),
	24.742,Vector3(.637,1.491,.85),
	25.508,Vector3(.505,1.397,.953),
	26.561,Vector3(.224,1.343,1.451),
	27.462,Vector3(.266,1.256,1.80),
	28.129,Vector3(.319,1.117,1.947),
	28.865,Vector3(.237,1.331,1.873),
	29.33,Vector3(.248,1.222,1.848),
	30.53,Vector3(.231,1.207,1.851),
	31.317,Vector3(.197,1.173,1.879),
	32.408,Vector3(.175,1.219,1.832),
	33.423,Vector3(.127,1.375,1.767),
	34.126,Vector3(.206,1.441,1.864),
	34.627,Vector3(.134,1.48,1.827),
	35.331,Vector3(.262,1.347,1.929),
	35.846,Vector3(.211,1.301,1.859),
	36.374,Vector3(.008,1.313,1.797),
	36.932,Vector3(.024,1.342,1.789),
	37.314,Vector3(-.064,1.361,1.803),
	37.563,Vector3(-.02,1.342,1.799),
	37.885,Vector3(.035,1.336,1.806),
	38.173,Vector3(.061,1.295,1.816),
	38.45,Vector3(.033,1.311,1.825),
	38.784,Vector3(-.016,1.352,1.812),
	39.015,Vector3(-.039,1.362,1.805),
	39.376,Vector3(-.241,1.477,1.842),
	39.705,Vector3(-.213,1.456,1.873),
	40.24,Vector3(-.221,1.381,1.836),
	40.786,Vector3(-.154,1.495,1.925),
	41.614,Vector3(-.183,1.447,1.915),
	42.113,Vector3(-.25,1.365,1.893),
	42.721,Vector3(-.153,1.342,1.563),
	43.481,Vector3(-.214,1.437,1.339),
	44.,Vector3(-.257,1.382,1.351)]
# Heading, elevation, roll (degrees). The third act echoes the first.
const ANGLES:=[
	0.,Vector3(39,-58,7),2.21,Vector3(53,-47,2),3.46,Vector3(38,-57,-4),
	4.538,Vector3(39,-62,-3),5.414,Vector3(54,-18,2),6.071,Vector3(59,-9,2),
	6.41,Vector3(57,-14,4),6.875,Vector3(48,-11,-1),7.219,Vector3(58,18,8),
	7.484,Vector3(62,16,6),8.276,Vector3(68,14,2),8.938,Vector3(58,-6,-2),
	9.607,Vector3(24,-31,5),10.86,Vector3(19,-27,1),
	11.442,Vector3(27,-30,3),12.179,Vector3(34,-39,1),13.1,Vector3(42,5,2),
	14.041,Vector3(51,7,1),16.,Vector3(58,14,-5),19.,Vector3(53,-13,-6),
	23.,Vector3(0,26,1),24.7,Vector3(-12,29,5),
	25.675,Vector3(19,-8,2),26.619,Vector3(24,-9,-2),27.711,Vector3(46,-7,-9),
	28.159,Vector3(40,-44,-22),28.65,Vector3(22,-14,8),29.207,Vector3(39,-19,1),
	31.106,Vector3(31,-29,4),32.633,Vector3(26,-19,3),33.494,Vector3(23,8,-6),
	34.198,Vector3(16,19,-16),34.781,Vector3(18,13,-4),35.312,Vector3(27,-2,6),
	35.82,Vector3(14,-12,8),36.376,Vector3(8,-3,6),37.32,Vector3(16,2,2),
	37.94,Vector3(3,6,15),38.19,Vector3(3,-7,9),38.692,Vector3(10,-9,2),
	39.005,Vector3(7,-3,-3),39.382,Vector3(-14,13,-26),
	39.879,Vector3(-23,3,-14),40.29,Vector3(-34,-6,-8),40.794,Vector3(-57,16,5),
	41.622,Vector3(-64,15,2),42.097,Vector3(-54,-9,-1),42.683,Vector3(-19,-9,-8),
	43.241,Vector3(-51,13,-4),43.918,Vector3(-55.6,-29.,-1),44.,Vector3(-55.6,-29.,-1)]

static func lamp(t:float)->Transform3D:
	var move:=beat(t,13.269,14.334,24.969,25.863)
	var p:=v(t,TORCH)
	var e:=v(t,ANGLES)*(PI/180.)
	var aim:=Basis.from_euler(Vector3(e.y,e.x,e.z))
	if move>0.:
		var target:=v(t,[
			13.26,Vector3(-.39,1.256,.503),14.848,mark(t),
			15.958,mark(t)+Vector3(-.04,.03,0.),17.094,POINTER,
			17.43,POINTER,18.178,handle(t),19.465,handle(t),
			20.134,mark(t),20.691,mark(t),21.39,POINTER,
			22.501,POINTER,23.928,Vector3(.952,1.634,.509),
			24.803,Vector3(.899,1.788,.505),25.51,Vector3(.764,1.527,.505)])
		var r:=Basis.looking_at(target-p,Vector3.UP)*Basis(Vector3.BACK,e.z)
		aim=aim.slerp(r,move)
	var tremor:=Vector3(sin(t*5.632),sin(t*4.053+.241),cos(t*4.396))*.0034
	tremor+=Vector3(sin(t*13.59),sin(t*12.577),cos(t*15.667))*.00122
	aim=aim*Basis.from_euler(tremor*2.143)
	return Transform3D(Basis(-aim.x,aim.y,-aim.z),p+tremor*.61)

static func grasp(t:float,i:int,torch:Transform3D)->Transform3D:
	# The longitudinal axis sits in the valley across the glove. The wrist roll
	# and the switch roll are independent while both hands share the barrel.
	var s:=float(i*2-1)
	var axis:=torch.basis.z
	var side:=axis.cross(Vector3.UP).normalized()
	var uplift:=side.cross(axis)
	var roll:=f(t,[0.,45.,2.46,64.,4.543,59.,5.548,94.,6.314,92.,7.192,104.,8.356,95.,9.756,51.,11.129,58.,12.436,85.,14.238,122.,16.986,128.,19.25,135.,21.473,127.,23.13,109.,24.538,104.,25.57,75.,26.783,97.,28.123,51.,28.932,67.,30.248,62.,32.25,44.,33.418,51.,34.453,43.,35.83,51.,36.467,58.,37.379,64.,38.211,41.,38.967,55.,39.351,82.,40.192,71.,41.37,91.,42.162,94.,43.07,110.,44.,134.])
	var d:=s*side*cos(deg_to_rad(roll))+uplift*sin(deg_to_rad(roll))
	var b:=Basis(d.cross(axis),-d,-axis)
	b=Basis(-b.x,b.y,-b.z)
	var seat:=.066+.008*beat(t,22.148,22.744,25.216,25.976)
	var grip:=torch.origin+axis*(s*seat)
	return Transform3D(b,grip-b*Vector3(-s*.052,-.071,-.004))

static func crank(t:float)->Transform3D:
	var a:=deg_to_rad(f(t,[17.32,-103.,18.22,-128.,19.548,-144.,20.72,-142.,23.396,-137.,24.65,-146.]))
	var d:=Vector3(cos(a),sin(a),0.)
	var axis:=Vector3.FORWARD
	var b:=Basis(d.cross(axis),-d,-axis)
	return Transform3D(b,handle(t)-b*Vector3(-.079,-.073,-.005))

static func suspension(t:float,anchor:Vector3,length:float,side:float)->Transform3D:
	# Light steel pendant and much heavier snatch block suspended from the rail.
	# A small impulse reaches them with each stop, then decays under cable drag.
	var omega:=sqrt(9.80665/length)
	var theta:=.0037*sin(omega*t+side*.391)
	for strike in [18.62,19.016,19.638,20.898,23.39,24.598]:
		var late:float=t-strike
		if late>0.:theta+=.00281*exp(-late*.761)*sin(omega*late)
	var r:=Basis.from_euler(Vector3(theta*.406,.007*sin(t*.926+side*1.374),side*theta))
	return Transform3D(r,anchor-r*anchor)
