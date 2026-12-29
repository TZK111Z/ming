extends "res://ui/travel.gd"
## Wet mate guide, pressure and trim. Derived entirely from navigational state.
const Deep=preload("res://travel/trench/main.gd")
const REFERENCE=Color("a8dce6a4")
const ETCH=Color("9ad3dc69")
const FACE=Color("041420e1")
const CONE=Color("6bdce82e")
const PI2:=PI*.5
var t:Deep
var last_goal:=-1

func has_work_panel() -> bool:
	return trip is Deep and (trip as Deep).mode!=Deep.FREE

func instruments() -> void:
	t=trip
	if t==null:return
	var minimal:=mode==0 and compass_time<=0.
	var free:=t.mode==Deep.FREE
	if t.scar>.005:
		var a:=t.scar*.2
		gradient(Rect2(area.position.x,area.position.y,186.,area.size.y),Color(RED,a),Color(RED,0.))
		gradient(Rect2(area.end.x-186.,area.position.y,186.,area.size.y),Color(RED,0.),Color(RED,a))
	if free:
		if not minimal:_hydrostat()
		if not minimal or t.sub.strain>.38 or t.sub.floor_m<1.23:_numbers()
		_sights()
		if t.sub.deploy_limit>.0:_tether()
		if t.pullback>.02:_recover()
	elif t.mode==Deep.ALIGN:_alignment()
	elif t.mode==Deep.TOOLS:
		if t.is_dial():_localizer()
		elif t.is_pair():_pair()
		else:_tool()
	else:_work()

func _ruler(p:Vector2,a:float,start_m:float,end_m:float,c:Color,width:=1.65)->void:
	var u:=Vector2.from_angle(a)
	var q:=p+u*start_m
	var r:=p+u*end_m
	strip(q.x,q.y,r.x,r.y,c,width)

func _triangle(p:Vector2,a:float,r:float,color:Color)->void:
	var q:=Vector2.from_angle(a)
	var h:=q.orthogonal()
	polygon(PackedVector2Array([p+q*r,p-q*r*.6+h*r*.69,p-.21*q*r,p-q*r*.6-h*r*.69]),color)

func _hydrostat()->void:
	var p:=Vector2(1558.,884.)
	var x:=p.x
	var y:=p.y
	var angle0:float=t.direction()
	var lateral:=clampf(-angle0,-PI,PI)-PI2
	circle(x,y,104.,FACE)
	circle(x,y,100.,ETCH,1.7)
	circle(x,y,53.,ETCH,1.2)
	circle(x,y,26.,Color(ETCH,.23),1.)
	for j in 48:
		var a:=j*TAU/48.
		_ruler(p,a,85. if j%12==0 else 91. if j%3==0 else 96.,100.,PAPER if j%12==0 else REFERENCE)
	var g:=Vector2.from_angle(-PI2)
	polygon(PackedVector2Array([p,p+Vector2.from_angle(-2.282)*78.,p+g*87.,p+Vector2.from_angle(-.86)*78.]),CONE)
	if t.sonar>.0:
		var r:=t.pulse_radius()*3.28
		if r<98.:
			circle(x,y,r,Color(accent,1.-smoothstep(62.,100.,r)),2.02)
		var sub:=t.sub
		for p0 in t.symbols:
			var disp:Vector3=sub.yaw_basis().inverse()*(p0.p-sub.hull)
			var b:=Vector2(-disp.x,-disp.z)*3.28
			if b.length()<91.:circle(x+b.x,y+b.y,4.,RED if int(p0.type)==2 else accent)
	var at:=p+Vector2.from_angle(lateral)*clampf(t.range_to_guide()*3.28,19.,82.)
	_ruler(p,lateral,13.,at.distance_to(p)-9.,AMBER,2.3)
	hexagon(at.x,at.y,6.,AMBER,false,PI2,2.)
	circle(at.x,at.y,1.978,AMBER)
	_triangle(p,-PI2,9.,WHITE)
	var w:Vector3=t.sub.yaw_basis().inverse()*t.sub.water
	var u:=Vector2(-w.x,-w.z)
	if u.length()>.027:
		var a:=u.angle()
		var b:=p+Vector2.from_angle(a)*69.
		_triangle(b,a,7.5,accent)
		_ruler(p,a,69.-clampf(u.length()*62.,10.,34.),61.,accent,2.)
	var err:float=t.pursuit.y-t.sub.hull.y
	if absf(err)>1.5:
		var line:="上浮" if err>0. else "下潜"
		gradient(Rect2(x-97.,739.,198.,35.),Color(WASH,.44),WASH)
		label(x,757.,line+"  %.1f m"%absf(err),19,AMBER,MEDIUM,1,-1.,2)
	elif t.sonar>.0:label(x,757.,"SONAR  /  %.0f m"%minf(t.pulse_radius(),30.),18,accent,MONO,1,-1.,3)

func _numbers()->void:
	var x:=1681.
	var y:=798.
	var sub:=t.sub
	var cross:Vector3=sub.yaw_basis().inverse()*sub.water
	var metres:=t.here_depth()
	var clearance:=minf(sub.surface_m,sub.floor_m)
	var below:=sub.surface_m>sub.floor_m
	var color0:=RED if clearance<.61 else AMBER if clearance<1.28 else accent
	var toward:="左" if cross.x>.0 else "右"
	var deg:=posmod(roundi(-rad_to_deg(sub.yaw)),360)
	rect(x-13.,y-19.,199.,211.,Color(FACE,.841))
	var labels:=["水深","离底" if below else "距冰","艏向","横流","灯光"]
	var values:=["%.1f m"%metres,"%.1f m"%maxf(0.,clearance),"%03d°"%deg,toward+" %.1f"%absf(cross.x),"近光" if t.dim else ("开" if t.lamp else "关")]
	var colors:=[PAPER,color0,PAPER,accent if absf(cross.x)>.11 else GRAY,AMBER if t.dim else GRAY]
	for j in 5:
		var y0:=y+float(j)*42.
		label(x,y0,labels[j],19,GRAY,MEDIUM)
		label(x+168.,y0,values[j],22,colors[j],NUMBERS if j<3 else MEDIUM,2)
		if j!=4:strip(x,y0+21.,x+168.,y0+21.,Color(ETCH,.23),1.)

func _tether()->void:
	var s:=t.sub
	var k:=s.strain
	var col0:Color=RED if k>.81 else AMBER if k>.46 else accent
	var x:=1516.
	var y:=656.
	rect(x,y,341.,62.,FACE)
	label(x+18.,y+24.,"电缆余量",20,GRAY,MEDIUM)
	label(x+323.,y+24.,"%.1f m"%s.tether_remaining,21,col0,NUMBERS,2)
	rect(x+18.,y+46.,305.,3.,ETCH)
	rect(x+18.,y+46.,305.*clampf(1.-s.lead_extension/s.deploy_limit,0.,1.),4.,col0)

func _sights()->void:
	if mode==0 and compass_time<.01:return
	var tint:=GREEN if t.ready_to_work else REFERENCE
	for i in [-1.,1.]:
		strip(C.x+20.*i,C.y,C.x+42.*i,C.y,tint,1.62)
		strip(C.x+42.*i,C.y-5.,C.x+42.*i,C.y+5.,tint,1.62)
	circle(C.x,C.y,2.23,tint)
	if t.sonar>.0:
		var a:=t.pulse_radius()
		if a<19.:circle(C.x,C.y,14.+a*9.,Color(accent,.372*(1.-a/19.)),1.748)
	if t.ready_to_work and not t.goal.scan:
		corner(C.x-56.,C.y-24.,112.,48.,10.,tint,2.1)

func _recover()->void:
	var p:=clampf(t.pullback/.84,0.,1.)
	arc(960.,451.,24.,-PI2,-PI2+TAU*p,AMBER,3.1)
	label(960.,394.,"收紧脐缆",21,AMBER,MEDIUM,1,-1.,3)

func _alignment()->void:
	var k:=clampf(t.snap_time/t.duration,0.,1.)
	var w:=lerpf(274.,126.,k)
	corner(C.x-w,C.y-.59*w,w*2.,w*1.18,19.,Color(PAPER,.734),2.3)
	label(C.x,692.,"作业对位   %02d %%"%roundi(k*100.),21,accent,MEDIUM,1,-1.,3)
	rect(C.x-113.,712.,226.,2.,ETCH)
	rect(C.x-113.,712.,226.*k,2.,accent)

func _tool()->void:
	var text0:String=Deep.TOOL_NAME.get(t.goal.k,"检修爪")
	var x:=C.x
	var y:=688.
	label(x,y,text0+"   /   已对位",21,GREEN,MEDIUM,1,-1.,3)
	corner(x-164.,y-198.,328.,164.,22.,Color(REFERENCE,.639),1.5)

func _work()->void:
	var pct:=t.phase
	var text0:String=Deep.TOOL_NAME.get(t.goal.k,"检修爪")
	if pct>.93:return
	var color0:=GREEN if t.contact else accent
	var x:=1531.
	var y:=883.
	gradient(Rect2(x-32.,y-32.,356.,72.),Color(FACE,0.),FACE)
	label(x+23.,y-3.,text0,20,color0,MEDIUM,0,-1.,2)
	label(x+296.,y-3.,"已接合" if t.contact else "作业中",19,PAPER,MEDIUM,2,-1.,2)
	rect(x+23.,y+21.,273.,3.,ETCH)
	rect(x+23.,y+21.,273.*pct,3.,color0)

func _pair()->void:
	var y:=625.
	for i in 2:
		var x:=C.x+(-1. if i==0 else 1.)*283.
		var choice:=t.selected==i
		var col0:=AMBER if choice else PAPER
		var bg:=FACE if choice else Color(FACE,.72)
		var n:="供气管" if i==0 else "加热电缆"
		var hot:=keys.hint(Controls.LEFT if i==0 else Controls.RIGHT)
		var wording:=n if t.identified else ("橙色卡箍" if i==0 else "黑色护套")
		var content:=maxf(29.,tw(hot,18,MEDIUM)+16.)+15.+tw(wording,21,MEDIUM)
		var width:=maxf(226.,content+38.)
		var left:=x-content*.5
		rect(x-width*.5,y-23.,width,47.,bg)
		var token_w:=cap(left,y,hot,col0,18)
		label(left+token_w+15.,y,wording,21,col0,MEDIUM)
		if choice:
			rect(x-width*.5,y+24.,width,3.,col0)
			_triangle(Vector2(x,y-48.),-PI2,10.,col0)
			strip(x,y-68.,x,y-94.,col0,2.)
		else:rect(x-width*.5,y+24.,width,1.,ETCH)

func _localizer()->void:
	var x:=1487.
	var y:=414.
	var ok:=t.aligned()
	var diff:=t.error_angle
	var gain:=1.-absf(diff)/PI
	var tint:=GREEN if ok else AMBER
	var tune:=t.is_tuning()
	var head:="水听器测向" if tune else "锁环对位"
	if t.goal.k=="signal":head="通讯解调"
	var size_y:=432. if tune else 334.
	rect(x,y,362.,size_y,FACE)
	strip(x,y,x+362.,y,tint,2.)
	label(x+21.,y+35.,head,23,PAPER,BOLD)
	label(x+341.,y+35.,"锁定" if ok else "调整",20,tint,MEDIUM,2)
	var p:=Vector2(x+181.,y+174.)
	circle(p.x,p.y,92.,Color(INK,.8))
	circle(p.x,p.y,90.,ETCH,1.65)
	circle(p.x,p.y,83.,Color(ETCH,.26),1.)
	var arc_angle:float=-t.goal.target-PI2
	var dial_angle:float=-t.dial-PI2
	var tolerance:=t.tolerance()
	arc(p.x,p.y,94.,arc_angle-tolerance,arc_angle+tolerance,Color(GREEN,.73),9.)
	for k in 48:
		var a:=TAU*k/48.
		_ruler(p,a,64. if k%6==0 else 71. if k%3==0 else 76.,81.,GRAY if k%6==0 else ETCH,2.05)
	_ruler(p,arc_angle,63.,99.,PAPER,3.2)
	_ruler(p,dial_angle,42.,89.,tint,4.)
	var tip:=p+Vector2.from_angle(dial_angle)*58.
	_triangle(tip,dial_angle,8.,tint)
	if ok:
		strip(p.x-16.,p.y,p.x-4.,p.y+11.,tint,3.)
		strip(p.x-4.,p.y+11.,p.x+16.,p.y-10.,tint,3.)
	else:
		label(p.x,p.y-3.,"%d°"%ceili(absf(rad_to_deg(diff))),29,PAPER,NUMBERS,1)
	if tune:
		var base:=y+358.
		var amp:=.26+.74*gain*gain
		rect(x+20.,base-74.,322.,77.,Color("173138b7"))
		for v in 9:strip(x+21.+v*40.,base-74.,x+21.+v*40.,base,Color(ETCH,.175),1.)
		for j in 3:strip(x+20.,base-16.-j*19.,x+342.,base-16.-j*19.,Color(ETCH,.198),1.)
		var time:=0. if reduced else t.elapsed*6.4
		for i in 105:
			var k:=float(i)
			var z:=k*.572
			var value:=.03+absf(sin(z*.39+time*.3)*cos(z*4.453+time))*.106
			value+=(.969-gain*.9)*maxf(exp(-pow((k-28.)*.216,2)),exp(-pow((k-75.)*.19,2)))
			for m in 3:
				var center:=52.+float(m-1)*8.-diff*4.74
				value+=exp(-pow((k-center)*.56,2))*amp*.912
			var x0:=x+24.+i*3.021
			strip(x0,base-4.,x0,base-4.-minf(67.,value*64.),tint if value>.55 else accent,2.)
		for j in [-1.,1.]:
			strip(p.x+j*43.,base-74.,p.x+j*43.,base,GRAY,1.9)
	var desc:="刻线已重合" if ok else "向左旋转" if diff>0. else "向右旋转"
	if tune and ok:desc="三脉冲已锁定"
	if not ok:
		var token:=keys.hint(Controls.LEFT if diff>0. else Controls.RIGHT)
		var content:=maxf(31.,tw(token,20,MEDIUM)+16.)+15.+tw(desc,22,MEDIUM)
		var left:=p.x-content*.5
		var token_w:=cap(left,y+size_y-33.,token,tint,20)
		label(left+token_w+15.,y+size_y-33.,desc,22,tint,MEDIUM)
	else:label(p.x,y+size_y-33.,desc,22,tint,MEDIUM,1)
