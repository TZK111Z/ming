extends RefCounted
const Cue=preload("res://assets/worklight/cues.gd")
# Start/end dolly, start/end optical axis, gate, focus blur, roll, focal trim.
const PLAN:=[
	[Vector3(1.878,1.071,6.241),Vector3(1.213,1.194,5.963),Vector3(-.17,1.302,1.123),Vector3(-.123,1.321,1.121),43.84,.041,.009,.927],
	[Vector3(.897,1.563,2.81),Vector3(.891,1.612,2.712),Vector3(-.358,1.524,1.536),Vector3(-.397,1.523,1.55),28.4,.091,-.019,.986],
	[Vector3(-.518,1.855,2.203),Vector3(-.471,1.826,2.211),Vector3(.132,1.298,1.636),Vector3(.121,1.289,1.641),22.3,.112,.035,.985],
	[Vector3(.396,1.523,2.451),Vector3(.528,1.63,2.69),Vector3(-.432,1.552,1.556),Vector3(-.471,1.507,1.569),34.6,.079,-.027,1.063],
	[Vector3(-.963,1.518,3.373),Vector3(-.642,1.596,3.434),Vector3(.223,1.471,1.578),Vector3(.209,1.42,1.576),31.8,.072,.011,1.093],
	[Vector3(-2.193,1.321,1.314),Vector3(-1.513,1.762,1.389),Vector3(-1.289,1.447,.492),Vector3(-1.01,1.795,.483),31.8,.07,.014,.988],
	[Vector3(.075,.789,1.173),Vector3(-.009,.739,1.19),Vector3(-.722,.743,.683),Vector3(-1.03,.759,.686),29.9,.083,.026,.955],
	[Vector3(-.294,1.567,1.401),Vector3(-.377,1.579,1.369),Vector3(-1.022,1.714,.487),Vector3(-.893,1.823,.491),36.1,.072,.007,1.014],
	[Vector3(.013,2.494,2.612),Vector3(.009,2.292,2.572),Vector3(.012,1.759,.488),Vector3(.0,1.755,.483),39.9,.041,.0,.987],
	[Vector3(.082,1.344,4.189),Vector3(.36,1.233,3.631),Vector3(-.089,1.368,1.374),Vector3(-.043,1.428,1.54),33.9,.065,.014,.918],
	[Vector3(-.076,1.717,3.497),Vector3(-.383,1.667,3.351),Vector3(.061,1.442,1.51),Vector3(.117,1.425,1.501),34.7,.073,-.01,.958],
	[Vector3(-.407,1.412,2.884),Vector3(-.521,1.541,2.934),Vector3(.213,1.49,1.606),Vector3(.099,1.489,1.677),34.2,.066,.017,1.036],
	[Vector3(-.536,2.114,2.084),Vector3(-.352,2.148,2.051),Vector3(-.006,1.334,1.763),Vector3(-.03,1.311,1.793),23.4,.086,-.022,.982],
	[Vector3(.071,1.388,3.65),Vector3(-.348,1.437,3.703),Vector3(-.106,1.428,1.571),Vector3(.081,1.435,1.586),34.1,.066,.009,.952],
	[Vector3(-1.343,1.239,5.828),Vector3(-1.697,1.214,6.266),Vector3(.061,1.272,1.234),Vector3(.138,1.308,1.148),43.12,.038,-.008,.991]]

static func dolly(t:float)->Array:
	var index:=Cue.shot(t)
	var row:Array=PLAN[index]
	var u:=inverse_lerp(Cue.CUTS[index],Cue.CUTS[index+1],t)
	var v:=u*.531+.469*smoothstep(.0,1.,u)
	var fov:float=row[4]
	var roll:float=row[6]
	var centre:Vector3=lerp(row[2],row[3],v)
	var eye:Vector3=lerp(row[0],row[1],v)
	var focal_scale:float=row[7]
	match index:
		2:
			centre+=(Cue.lamp(t).origin-Vector3(.126,1.285,1.626))*.414
		3:
			var flare:=Cue.beat(t,7.166,7.59,7.713,8.83)
			eye+=Vector3(.016,.02,.071)*flare
			centre+=Vector3(-.078,-.019,.021)*flare
			roll+=flare*.018
		4:
			var bow:=Cue.beat(t,11.193,12.038,12.127,12.952)
			centre.y-=bow*.081
		5:
			centre=lerp(row[2],row[3], .192*v+.808*smoothstep(15.642,17.134,t))
			roll+=.024*sin(PI*v)
		6:
			centre=centre.lerp(Cue.handle(t)+Vector3(.019,-.019,-.016),.719)
		7:
			centre=lerp(row[2],row[3],.61*v+.39*smoothstep(20.186,20.918,t))
		9:
			centre=lerp(row[2],row[3],.302*v+.698*smoothstep(25.209,26.842,t))
			centre.y-=.064*(1.-smoothstep(25.129,26.386,t))
		11:
			centre.x+=.048*Cue.beat(t,34.729,35.344,35.476,36.191)
		12:
			var lug:=Cue.lamp(t).origin-Vector3(.0,1.314,1.811)
			centre+=lug*.624
			eye+=lug*.233+Vector3(-.044,.123,.031)*smoothstep(38.673,39.391,t)
			roll+=lug.x*.133
		13:
			centre.x+=.056*Cue.beat(t,40.247,40.978,41.524,42.283)
	var shake:=Vector3(sin(t*2.493+.495)+.237*sin(t*5.235),cos(t*2.634)+.343*sin(t*5.175),sin(t*2.731))
	var focus:=eye.distance_to(centre)*focal_scale
	eye+=shake*.0047
	centre+=Vector3(sin(t*2.117),cos(t*1.81),sin(t*2.453))*.0039
	var frame:=Basis.looking_at(centre-eye,Vector3.UP)*Basis(Vector3.BACK,roll+.0031*sin(t*2.077))
	return [Transform3D(frame,eye),fov,focus,float(row[5])]
