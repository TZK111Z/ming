extends RefCounted
## Lens marks in the rigid bridge frame. FOV is vertical at 16:9, framed at 2.29:1.
const Cue=preload("res://assets/wheelhouse/cues.gd")
# Dolly start, end. Eyeline start, end. Lens, blur, lean, hand-follow.
const STATIONS:=[

	[Vector3(-0.684,2.641,1.964),Vector3(-0.538,2.483,1.95),Vector3(-0.127,2.408,2.326),Vector3(-0.121,2.396,2.36),32.6,0.117,-0.019,0.],
	[Vector3(-0.535,2.656,-2.768),Vector3(-0.579,2.719,-2.434),Vector3(0.256,2.569,-1.558),Vector3(0.164,2.69,0.272),50.5,0.109,-0.015,0.],
	[Vector3(1.392,2.769,-1.592),Vector3(1.425,2.998,-1.513),Vector3(0.084,2.616,-0.6),Vector3(-0.113,2.577,-1.447),45.,0.103,0.016,0.],
	[Vector3(-0.038,2.923,-1.617),Vector3(-0.084,2.783,-1.707),Vector3(-0.339,2.229,-1.777),Vector3(-0.339,2.226,-1.942),23.8,0.115,0.064,0.],
	[Vector3(-0.052,2.895,0.065),Vector3(-0.144,2.811,0.228),Vector3(0.058,2.745,-1.621),Vector3(0.005,2.77,-1.366),37.,0.021,0.011,0.],
	[Vector3(0.13,2.092,-1.071),Vector3(0.221,2.187,-0.925),Vector3(-0.219,2.147,-1.541),Vector3(-0.174,2.461,-1.32),27.6,0.121,-0.035,0.935],
	[Vector3(0.041,2.774,-2.762),Vector3(-0.145,2.676,-2.639),Vector3(0.001,2.743,-1.162),Vector3(0.009,2.71,-1.216),36.7,0.103,-0.009,0.],
	[Vector3(-0.148,2.411,-1.97),Vector3(0.061,2.556,-1.911),Vector3(0.039,2.564,-1.339),Vector3(0.068,2.578,-1.353),21.1,0.146,-0.059,0.667],
	[Vector3(0.033,2.795,-2.644),Vector3(0.337,2.699,-2.717),Vector3(0.083,2.769,-1.226),Vector3(0.289,2.621,-1.592),38.5,0.078,-0.018,0.],
	[Vector3(0.176,2.351,-2.157),Vector3(0.21,2.311,-2.163),Vector3(0.101,2.187,-1.817),Vector3(0.102,2.179,-1.826),31.5,0.123,-0.026,0.],
	[Vector3(-0.127,2.824,-1.933),Vector3(0.106,2.778,-2.133),Vector3(0.428,2.136,-1.951),Vector3(0.416,2.164,-1.936),38.6,0.084,-0.086,0.],
	[Vector3(1.361,2.429,-2.099),Vector3(1.389,2.571,-1.979),Vector3(0.913,2.264,-1.905),Vector3(0.918,2.213,-1.978),32.5,0.122,0.031,0.],
	[Vector3(0.149,2.741,-1.502),Vector3(0.473,2.856,-2.573),Vector3(0.517,2.737,-3.956),Vector3(0.769,2.895,-14.472),40.,0.048,0.009,0.]
]

static func dolly(t:float)->Array:
	var i:=Cue.shot(t)
	var p:=STATIONS[i] as Array
	var f:=clampf((t-Cue.CUTS[i])/(Cue.CUTS[i+1]-Cue.CUTS[i]),.0,1.)
	var x:=.623*f+.377*smoothstep(.0,1.,f)
	var eye:Vector3=p[0].lerp(p[1],x)
	var point:Vector3=p[2].lerp(p[3],x)
	if p[7]>.0:
		point=point.lerp(Cue.key(t)*Vector3(.0,.0,.058),p[7])
	var at:=eye.distance_to(point)
	var wobble:=minf(1.,at)*Vector3(.004*sin(t*4.192),.0042*sin(t*2.872),.0038*cos(t*3.527))
	eye+=wobble
	point+=wobble*.426
	var frame:=Basis.looking_at(point-eye,Vector3.UP)
	var lean:float=p[6]+.0051*sin(t*1.711)-Cue.ship(t).basis.get_euler().z*.317
	frame*=Basis(Vector3.BACK,lean)
	var fov:float=p[4]
	if i==1:
		var rack:=smoothstep(.398,.667,f)
		var near:=Cue.v(t,[1.945,Vector3(.299,2.701,-1.636),3.919,Vector3(.131,2.749,-1.399)])
		var far:=Cue.v(t,[1.945,Vector3(.042,2.743,1.706),2.688,Vector3(.015,2.718,1.521),3.921,Vector3(.131,2.649,.486)])
		at=lerpf(eye.distance_to(near),eye.distance_to(far),rack)
	if i==8:
		var rate:=smoothstep(.047,.741,f)
		at=lerpf(at,eye.distance_to(Vector3(.362,2.731,-1.769)),rate)
	if i==10:at=eye.distance_to(Cue.wheels(t)*Vector3(-.111,.157,.016))*.979
	if i==12:
		at=lerpf(1.31,102.,smoothstep(.176,.716,f))
		fov=lerpf(fov,29.4,smoothstep(.12,1.11,f))
	return [Transform3D(frame,eye),fov,at,p[5]]
