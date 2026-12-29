extends RefCounted
## KESTREL. All points are in the vessel's own axes, metres above the waterline.
const DURATION:=24.
const CUTS:=[.0,1.945,3.929,5.925,8.043,10.023,11.782,13.185,14.527,16.638,18.829,20.519,22.106,24.]
const DECK:=1.266
const BANK:=Vector3(.520,2.061,-1.991)
const THRUST:=Vector3(.941,2.101,-1.936)
const IGNITION:=Vector3(.095,2.142,-1.827)
const PLOT:=Vector3(-.482,2.222,-1.919)
const SWITCH:=Vector3(-.126,2.365,2.352)
const CLIP:=Vector3(-.235,2.059,-1.564)
const HANDLE:=Vector3(0.,0.,.118)
const PIN:=Vector3(0.,.0,.0)
const PIN_SIZE:=.023
const TAG_SIZE:=.019
const TILT:=.299289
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


static func wheels(t:float)->Transform3D:
	var yaw:=f(t,[.0,.071,1.183,.031,2.493,-.057,3.548,-.019,3.86,-.023,4.429,.0,20.477,.0,21.028,-.092,22.171,.352,22.62,.335,23.986,.062])
	return Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-15.))*Basis(Vector3.BACK,-yaw),BANK)

static func drive(t:float)->float:
	return f(t,[20.721,.0,20.897,.014,21.073,.009,21.745,.349,21.873,.336,22.603,.492,22.763,.48,24.,.496])

static func levers(t:float)->Transform3D:
	return Transform3D(Basis(Vector3.RIGHT,-.47*drive(t)),THRUST)

static func wake(t:float)->float:
	return smoothstep(17.988,18.07,t)

static func lock_angle(t:float)->float:
	return f(t,[17.737,.0,18.089,.574,18.173,.555,18.392,.788,18.543,.626,18.68,.644])

static func chart(t:float)->Vector3:
	return PLOT+v(t,[5.591,Vector3(.19,.024,.138),6.287,Vector3(.136,.0056,.132),6.758,Vector3(.169,.006,.055),7.196,Vector3(.157,.006,-.01),7.574,Vector3(.161,.006,-.061),7.738,Vector3(.167,.031,-.078),8.038,Vector3(.17,.038,-.085)])

static func shuttle(t:float)->float:
	return .008*beat(t,.786,.894,.961,1.102)

static func key(t:float)->Transform3D:
	# On its hook the spindle is vertical and the blade hangs down. Ada turns
	# it sideways to expose the bow. Song turns the blade down again to insert.
	var at:=IGNITION+Vector3.UP*.047
	var p:=v(t,[
		10.687,CLIP,10.927,CLIP+Vector3(.0,.011,.041),
		11.181,Vector3(-.226,2.174,-1.352),11.647,Vector3(-.189,2.423,-1.317),
		12.213,Vector3(.029,2.537,-1.365),12.704,Vector3(.066,2.548,-1.354),
		13.169,Vector3(.073,2.521,-1.331),13.396,Vector3(.055,2.527,-1.341),
		13.794,Vector3(.071,2.523,-1.342),14.007,Vector3(.084,2.51,-1.328),
		14.473,Vector3(.251,2.563,-1.361),15.254,Vector3(.243,2.51,-1.455),
		15.703,Vector3(.182,2.445,-1.624),16.321,Vector3(.108,2.335,-1.768),
		16.834,at+Vector3(.006,.098,.008),17.087,at+Vector3(.0,.024,.0),
		17.436,at,17.751,at,18.062,at-Vector3.UP*.002,18.581,at])
	var roll:=f(t,[10.936,.0,11.625,.484,12.211,1.411,12.518,1.557,13.451,1.628,13.941,1.579,14.548,1.173,15.251,.715,16.342,.073,16.918,.0])
	var lean:=f(t,[10.936,.0,11.555,-.242,12.499,-.043,13.216,-.063,13.87,-.114,14.813,-.235,15.858,-.143,16.835,.0])
	var yaw:=f(t,[10.919,.0,11.249,-.186,12.289,.069,13.314,.048,13.849,-.019,14.523,.248,15.211,.057,16.904,.0])
	var yaw_lock:=Basis(Vector3.UP,-lock_angle(t))
	var flat:=Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP)
	var tremor:=beat(t,10.728,11.231,16.152,16.981)
	p+=Vector3(sin(t*7.117),cos(t*6.833),sin(t*3.781))*.0036*tremor
	return Transform3D(yaw_lock*Basis.from_euler(Vector3(lean,yaw,roll))*flat*Basis(Vector3.BACK,.441*beat(t,14.649,15.698,15.902,16.967)),p)

static func blade(t:float,i:int)->Transform3D:
	var side:=float(i*2-1)
	var phase:=fposmod(t+.386,3.26)
	var arc:=.652*cos(TAU*minf(phase/.96,1.))
	var frame:=Basis(Vector3.RIGHT,-TILT)
	var anchor:=Vector3(.0,2.17,-2.692)+frame*Vector3(.507*side,1.122,-.052)
	return Transform3D(frame*Basis(Vector3.BACK,side*arc),anchor)

static func ship(t:float)->Transform3D:
	var roll:=.025*sin(1.124*t+.264)+.011*sin(1.734*t+1.364)+.003*cos(t*3.11)
	var pitch:=.018*sin(1.357*t+.413)+.008*sin(t*.703+.873)+.011*drive(t)
	var lift:=.117*sin(1.164*t+1.078)+.075*cos(1.853*t-.072)
	var drift:=Vector3(.274*sin(t*.318),lift,-.109*t-.815*pow(maxf(.0,t-21.774),2.))
	return Transform3D(Basis.from_euler(Vector3(pitch,-.019*sin(t*.577)-.029*drive(t),roll)),drift)
