extends "res://assets/machines/performance.gd"
## A–04. The count is an instrument reading: the station chief does not
## approach the personnel labels, put his hands under a hood or turn a bib.

const SELECT_AT:=17.56
const TRAVEL_AT:=SELECT_AT-1.48*.474

func replay(t:float)->void:
	pose("press",clampf((t-TRAVEL_AT)/1.48,.0,1.),.0,t)

func _story(options:Dictionary)->void:
	var t:=_time
	var breath:=sin(2.033*t+.72)
	var counting:=_weight(t,1.61,2.971,9.52,10.34)
	# Follow the leading edge, catch another label and dip to the counter.
	var check:=0.
	var scan:=0.
	for j in 6:
		var arrival:=3.4+1.2*j
		check+=_weight(t,arrival-.136,arrival+.146,arrival+.352,arrival+.701)
		scan+=_weight(t,arrival-.548,arrival-.179,arrival+.047,arrival+.481)
	var approach:=smoothstep(.214,2.767,t)
	var halt:=smoothstep(9.53,10.96,t)
	var aside:=smoothstep(14.564,15.348,t)
	var returning:=smoothstep(18.4,19.78,t)
	var after:=smoothstep(20.123,22.711,t)
	var interest:=_weight(t,11.416,12.953,14.522,15.514)
	var call:=_weight(t,14.694,15.759,16.296,17.17)
	var expecting:=_weight(t,9.986,10.428,11.081,12.079)
	var heading:=lerpf(.985,.487,approach)
	heading+=counting*(.121*scan-.278*check)
	heading=lerpf(heading,.103,halt)
	heading+=.122*interest
	heading=lerpf(heading,-1.227,aside)
	heading+=returning*.736-.667*after
	heading+=.0132*sin(t*2.126)+.0217*breath
	var tilt:=-.104+.193*approach+.054*scan-.319*check
	tilt=lerpf(tilt,-.203,halt)+.416*interest-.076*expecting
	tilt=lerpf(tilt,.135,aside)-.113*call
	tilt-=.081*_weight(t,16.791,17.637,17.864,18.7)
	tilt-=.206*returning-.095*after
	tilt+=breath*.012+sin(t*5.647)*.006
	var roll:=-.013*scan-.106*interest+.147*call+.036*sin(t*.674)
	# Use the same solved fingertip arc and pad travel as the cabinet shots.
	var reach:=_weight(_phase,.04,.39,.687,.973)
	# Route the pad above the raised annular guard, then touch down normal
	# to the engraved face. The press itself still has the original 8 mm throw.
	var approach_clearance:=.112*sin(reach*PI)*smoothstep(.13,.84,reach)
	var route:=options.duplicate()
	route.target=SWITCH+Vector3.BACK*approach_clearance
	_push(route)
	var pressing:=press_fraction()
	var neutral:=1.-_weight(t,16.065,16.888,18.32,19.36)
	var shoulders:=.286*heading*neutral+.143*reach
	var spine:=.012*breath-.102*interest-.036*check-.044*expecting+.026*call
	var shift:=Vector3(-.022*interest+.011*call+.018*sin(.687*t),-.017*interest,-.047*interest+.016*call)
	if neutral>.0:
		_settle(_rot(-.022*interest,neutral*.043*heading),shift*neutral)
		_bone("Chest",_rot(spine*neutral,shoulders,neutral*(.019*sin(1.07*t)-.029*interest)))
	var nod:=tilt+.082*reach+.071*pressing-.611*neutral*spine
	_bone("Head",_rot(nod,clampf(heading-shoulders-.047*reach,-1.268,1.27),roll))
	# A counting hand briefly comes up in the gap to the left of the console.
	# At the interruption the wrist folds towards his own suit radio.
	var hand:=_weight(t,2.42,3.169,10.18,11.78)
	var open:=_weight(t,11.597,13.48,14.696,15.529)
	var radio:=_weight(t,14.941,15.812,16.524,18.392)
	var wrist:=Vector3(-.246+.043*check,1.221-.026*check,-.346-.031*scan)
	var arc:=Vector3(-.061,.013,-.051)
	var fingers:=_rot(1.04+.14*scan,.182-.126*check,.117)
	var effort:=maxf(.934*hand,_weight(t,11.597,13.48,16.524,18.392))
	var target:=wrist.lerp(Vector3(-.191,1.379,-.412),open)
	fingers=fingers.slerp(_rot(1.932,-.242,.074),open)
	target=target.lerp(Vector3(-.211,1.157,-.269),radio)
	fingers=fingers.slerp(_rot(2.461,-.387,.552),radio)
	_guided_hand(0,target,fingers,Vector3(-.831,-.476,.126),effort,arc)
	_hold(0,.24+.291*hand-.154*open+.237*radio+.111*check)
	if reach<=.0:_hold(1,.194+.168*interest+.071*hand+.013*breath)
