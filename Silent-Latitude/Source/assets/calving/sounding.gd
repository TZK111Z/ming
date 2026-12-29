extends RefCounted
## Metres in the gauge basin. The two sets use +X east, -Z north and 0 m at mean water.
const Keel=preload("res://assets/calving/keel.gd")
const Launch=preload("res://world/launch.gd")
const CUTS:=[0.,4.125,7.625,11.4583333333,15.625,19.5,24.875,29.,33.5]
const PRESS:=5.7916666667
const STRIKE:=16.8333333333
const SLAM:=12.
const QUAY:=24.875
const END:=33.5
const SEAM:=-42.6
const STORM:=.891
const SHIFT:=163.*.048
const SURF:=.68+STORM*.266

static func index(seconds:float)->int:
	for j in range(1,CUTS.size()):
		if seconds<CUTS[j]:return j-1
	return 7

static func jaws(seconds:float)->Vector4:
	var t:=seconds-PRESS
	var run:=minf(.0,t)
	var crush:=2.794*(1.-exp(-.711*maxf(.0,t)))
	var west:=.55+.973*run+.484*crush
	var east:=.55-.873*run-.516*crush
	var a:=crush*.0618
	# Exact contact of the lower facet, rotated around the moving port lip.
	var rise:=crush*(sin(a)+.916*cos(a))/(cos(a)-.916*sin(a))
	return Vector4(west,east,a,rise)

static func raft(seconds:float,starboard:bool)->Transform3D:
	var q:=jaws(seconds)
	var tide:=1.164+.056*sin(seconds*.719)+.028*sin(seconds*1.627)
	if starboard:
		return Transform3D(Basis(Vector3.BACK,-q.z),Vector3(q.y,tide+q.w+.0031,SEAM))
	return Transform3D(Basis.IDENTITY,Vector3(q.x,tide,SEAM))

static func wave_distance(p:Vector2)->float:
	var q:=(p-Vector2(-29.28,-5.74)).abs()-Vector2(10.5,5.16)
	return Vector2(maxf(.0,q.x),maxf(.0,q.y)).length()

static func pulse(p:Vector2,t:float)->float:
	if t<11.83 or t>=QUAY:return .0
	var r:=wave_distance(p)
	var u:=t-SLAM
	var a:=2.788*smoothstep(-.17,.191,u)/(1.+.038*r)
	var f:=r-4.384-9.67*u
	var h:=r-2.19-7.51*u
	var b:=r-.734-5.87*u
	var c:=r-1.522-8.12*(u-2.43)
	var swell:=exp(-.076*f*f)-.608*exp(-.038*h*h)+.369*exp(-.064*(b+5.23)*(b+5.23))
	return a*(swell+.237*exp(-.077*c*c)*smoothstep(1.98,2.97,u))

static func height(p:Vector2,t:float,short_scale:=1.)->float:
	var y:=.0
	for w in Launch.WAVES:
		y+=w[3]*sin((p.x*w[0]+p.y*w[1])*w[2]+(t+SHIFT)*w[4])
	return y*SURF*short_scale+pulse(p,t)

static func marker(seconds:float)->Transform3D:
	var tau:=maxf(.0,seconds-STRIKE)
	var breaker:=seconds-13.57
	var wash:=exp(-1.347*breaker*breaker)
	var bump:=exp(-.934*tau)
	var east:=.062*sin(.947*seconds)+.456*wash+.754*bump*sin(tau*2.746)
	var south:=.049*cos(seconds*.741)+.067*wash+.16*bump*sin(tau*2.642)
	var centre:=Vector2(east,south)
	var lead:=height(centre-Vector2(.741,.0),seconds-.072,.753)
	var trail:=height(centre+Vector2(.741,.0),seconds-.072,.753)
	var sampled:=height(centre,seconds-.069,.83)
	var lift:=.021+sampled*.54+(lead+trail)*.23-.114*bump*sin(5.54*tau)
	var pitch:=.038*cos(2.18*seconds)-.129*bump*sin(tau*4.863)
	var yaw:=.17*sin(.521*seconds)+.278*bump*sin(tau*2.17)
	var roll:=atan2(trail-lead,1.482)*.713+.038*cos(1.29*seconds)
	roll+=bump*(.632*sin(tau*4.41)-.074*sin(tau*8.3))
	var basis:=Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,yaw)
	return Transform3D(basis,Vector3(east,lift,south))

static func striker(seconds:float)->Transform3D:
	# The prow and the 758 mm float collar have different heave until just before contact.
	var tau:=seconds-STRIKE
	var u:=clampf((tau+3.638)/3.638,.0,1.)
	var rec:=maxf(.0,tau)
	var separation:=6.168*(1.-u*u*(2.-u))+.916*(1.-exp(-1.347*rec))+.243*rec
	var pinned:=1.-smoothstep(.024,.367 if tau>=.0 else .961,absf(tau))
	var slide:=.19+.281*cos(.726*seconds)+.436*rec
	var x:=-1.794-separation
	var y:=height(Vector2(x,slide),seconds-.044,.794)+.021
	var loose:=Vector3(x,y,slide)
	var impact:=marker(seconds)
	var n:=impact.basis.x
	var pin_point:=impact.origin-n*(1.78872+separation)
	var p:=loose.lerp(pin_point,pinned)
	var roll:=.076*cos(seconds*1.49)+.263*exp(-1.013*rec)*sin(4.285*rec)
	var yaw:=.133*sin(.694*seconds)-.433*rec
	var free:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,.051*sin(1.76*seconds))
	var basis:=free.slerp(impact.basis,pinned)
	return Transform3D(basis,p)

static func lens_at(t:float)->Array:
	var n:=index(t)
	var u:=clampf((t-CUTS[n])/(CUTS[n+1]-CUTS[n]),0.,1.)
	var s:=lerpf(u,u*u*(3.-2.*u),.236)
	var eye:=Vector3.ZERO
	var focus:=Vector3.FORWARD
	var fov:=45.
	var roll:=.0
	match n:
		0:
			eye=Vector3(21.62,27.491,81.136).lerp(Vector3(13.182,33.821,46.371),s)
			focus=Vector3(-11.751,10.77,-16.173).lerp(Vector3(-8.691,4.996,-27.123),s)
			fov=lerpf(42.3,43.7,s)
			roll=.012-.018*s
		1:
			eye=Vector3(6.861,8.936,-16.874).lerp(Vector3(3.177,5.474,-19.546),s)
			eye.y+=.065*sin(t*3.518)
			focus=Vector3(.852,1.111,-34.1).lerp(Vector3(.436,2.869,-35.461),s*s)
			fov=lerpf(38.671,42.364,s)
			var hit:=maxf(.0,t-PRESS)
			roll=.006*cos(t*1.836)+.021*sin(hit*12.41)*exp(-3.581*hit)
		2:
			var turn:=smoothstep(.19,1.23,u)
			eye=Vector3(-19.523,6.342,40.749).lerp(Vector3(-12.128,4.664,32.522),s)
			focus=Vector3(-42.691,17.923,-4.738).lerp(Vector3(-29.946,12.58,-6.17),turn)
			fov=lerpf(55.482,54.597,s)+.78*sin(u*PI)
			roll=.019-.031*s
		3:
			var hit:=maxf(.0,t-SLAM-.24)
			var shudder:=exp(-hit*1.652)*sin(hit*16.12)
			eye=Vector3(-4.776,8.396,47.095).lerp(Vector3(-1.561,6.64,43.634),s)
			focus=Vector3(-25.037,8.966,-5.56)
			focus.y+=2.668*sin(s*PI)-2.44*s+.17*shudder
			focus.x+=5.497*s
			fov=lerpf(39.7,43.3,s)
			roll=.0064*shudder
		4:
			var bump:=maxf(.0,t-STRIKE)
			eye=Vector3(2.131,2.271,8.049).lerp(Vector3(2.885,2.397,7.682),s)
			eye.y+=.091*sin(2.83*t)
			var q:=marker(t).origin
			focus=Vector3(-1.471,1.621,-.037).lerp(Vector3(.121,1.462,.0),smoothstep(.0,.657,s))+.516*q
			fov=lerpf(44.228,42.875,s)
			roll=.013*sin(t*1.813)+.029*exp(-3.32*bump)*sin(10.16*bump)
		5:
			eye=Vector3(4.235,8.433,18.481).lerp(Vector3(15.276,38.848,-6.183),s)
			eye.y-=2.746*sin(PI*s)
			focus=Vector3(11.657,1.481,-19.916).lerp(Vector3(27.824,1.534,-63.413),s)
			fov=lerpf(50.7,43.1,s)
			roll=.013*sin(u*PI)
		6:
			eye=Vector3(13.238,3.174,-16.674).lerp(Vector3(15.649,4.398,-10.478),s)
			eye.y+=.034*sin(2.644*t)
			focus=Vector3(.0,2.36,-.479)
			fov=lerpf(36.482,37.571,s)
			roll=.006*cos(1.679*t)
		7:
			eye=Vector3(6.138,4.398,20.751).lerp(Vector3(1.846,8.795,24.971),s)
			focus=Vector3(-.327,2.379,-.771).lerp(Vector3(.347,1.89,-2.167),s)
			fov=lerpf(38.858,43.079,s)
	var basis:=Basis.looking_at(focus-eye)*Basis(Vector3.BACK,roll)
	return [Transform3D(basis,eye),fov,focus]
