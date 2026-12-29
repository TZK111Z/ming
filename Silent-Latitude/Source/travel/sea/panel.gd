extends "res://ui/travel.gd"
## Relative-motion marine display. The cutter is fixed heading-up. Ranges
## are in metres; the lateral current readout is in knots, signed starboard.
const CENTRE:=Vector2(1569,855)
const R:=119.
const GLOW:=Color("a7eff1")
const WATER:=Color("07161fe7")
var scope:=170.
var unit:=1.
var east:=Vector2.RIGHT
var north:=Vector2.UP
var origin_xy:=Vector2.ZERO

func instruments() -> void:
	if mode==0 and compass_time<=0.:return
	var t=trip
	if t.ship==null:return
	var hull=t.ship
	var chart=t.route
	if t.limit>0. and t.range_m<104.:scope=clampf(37.+t.range_m*.816,42.,119.)
	else:scope=clampf(ourspeed()*4.85+103.,121.,186.)
	if t.scan_age<5. and t.stop_radius<.1:scope*=1.14
	unit=R/scope
	east=hull.starboard()
	north=hull.forward()
	origin_xy=hull.p
	var heading:float=hull.heading
	var danger:float=t.risk
	var scan:float=t.scan_age
	var visibility:=1.-smoothstep(4.6,6.81,scan)
	var c:=CENTRE
	gradient(Rect2(1459.,731.,402.,250.),Color(WASH,0.),Color(WASH,.78))
	circle(c.x,c.y,R+7.,Color(WASH,.66))
	circle(c.x,c.y,R,WATER)
	for i in [1,2]:
		circle(c.x,c.y,R*i/3.,Color(DIM,.27),1.)
	for i in 12:
		var direction:=Vector2.UP.rotated(i*TAU/12.-heading)
		var a:=c+direction*R
		var b:=c+direction*(R-7.5 if i%3==0 else R-4.)
		strip(a.x,a.y,b.x,b.y,Color(PAPER,.47 if i%3==0 else .22),1.35)
	# Display the two charted shores and the forecast line through the pack.
	var start_n:=origin_xy.y-scope
	var step:=scope*.069
	var last_left:=Vector2.ZERO
	var last_right:=Vector2.ZERO
	var last_course:=Vector2.ZERO
	var last_valid:=false
	for i in range(31):
		var n:=start_n+i*step
		var bank:Vector3=chart.section(n)
		var l:=_offset(Vector2(bank.y,n))
		var r:=_offset(Vector2(bank.z,n))
		var ty:=clampf((n-origin_xy.y)/maxf(5.,hull.velocity.y),0.,18.)
		var p:=_offset(chart.lead(n,t.elapsed+ty))
		var valid:bool=n>=-30. and n<=chart.end+8.
		if i>0:
			_ray(last_left,l,Color(GRAY,.7),2.73)
			_ray(last_right,r,Color(GRAY,.7),2.73)
			if valid and last_valid:
				_ray(last_course,p,Color(accent,.73 if n>=origin_xy.y else .23),1.74)
				if i%4==0 and p.length()<R-8.:circle(c.x+p.x,c.y+p.y,2.56,accent)
		last_left=l
		last_right=r
		last_course=p
		last_valid=valid
	var look_t:=minf(7.8,scope/maxf(1.,trip.speed))
	for ice in chart.rafts:
		if absf(ice.anchor.y-origin_xy.y)>scope+ice.radius+8.:continue
		var p:=_offset(ice.at(t.elapsed))
		var radius:float=ice.radius*unit
		if p.length()>R+radius:continue
		var dist:=minf(R,p.length()+radius)-maxf(-R,p.length()-radius)
		if dist<1.:continue
		var mark:=c+p.limit_length(R-dist*.5)
		var attn:=maxf(0.,1.-smoothstep(.0,32.,p.length()/unit-ice.radius))
		var pale:=Color("98bac7").lerp(AMBER,attn)
		circle(mark.x,mark.y,maxf(1.8,dist*.5),Color(pale,.57))
		if visibility>.0 and p.length()<R-5.:
			var future:=_offset(ice.at(t.elapsed+look_t))
			_ray(p,future,Color(AMBER,visibility),1.87)
			if future.length()<R-radius:
				circle(c.x+future.x,c.y+future.y,radius,Color(AMBER,.69*visibility),1.25)
	if t.job=="tow":
		var end:=_offset(hull.tug)
		_ray(Vector2.ZERO,end,AMBER,1.4)
		circle(c.x+end.x,c.y+end.y,4.,AMBER)
	var forward:Vector2=_offset(hull.p+hull.velocity*3.5)
	_ray(Vector2.ZERO,forward,Color(WHITE,.72),1.56)
	var point:=_offset(t.way)
	var direction:=point.normalized()
	if t.range_m<scope-11.:
		var destination:=_offset(t.target)
		hexagon(c.x+destination.x,c.y+destination.y,6.57,AMBER,false,PI*.5,2.2)
	else:
		var tip:=c+direction*(R+3.)
		var side:=direction.orthogonal()
		polygon(PackedVector2Array([tip,tip-direction*13.+side*6.,tip-direction*10.,tip-direction*13.-side*6.]),AMBER)
	var centre:=c+Vector2(.0,-.1)
	polygon(PackedVector2Array([centre+Vector2(0,-11),centre+Vector2(-5,7),centre+Vector2(0,4),centre+Vector2(5,7)]),WHITE)
	if scan<1.32 and not reduced:
		circle(c.x,c.y,R*scan/1.32,Color(accent,(1.-scan/1.32)*.831),1.81)
	circle(c.x,c.y,R,Color(GRAY,.57),1.28)
	arc(c.x,c.y,R+4.,-1.889,-1.251,RED if danger>.64 else accent,3.38)
	var card:=Vector2.UP.rotated(-heading)*(R-16.)
	label(c.x+card.x,c.y+card.y,"N",16,WHITE,MONO,1,-1.,2)
	_readouts(t,chart,hull)

func _offset(p:Vector2) -> Vector2:
	var d:=p-origin_xy
	return Vector2(d.dot(east),-d.dot(north))*unit

func _ray(a:Vector2,b:Vector2,color:Color,weight:float) -> void:
	# Clip each chart segment to the circular bezel, including two outside
	# endpoints on opposite sides when zoomed for docking.
	var d:=b-a
	if d.length_squared()<.01:return
	var t:=-a.dot(d)/d.length_squared()
	var r:=R*R-(a+d*t).length_squared()
	if r<=0.:return
	var half:=sqrt(r/d.length_squared())
	var i:=maxf(0.,t-half)
	var j:=minf(1.,t+half)
	if i>=j:return
	var x:=CENTRE+a+d*i
	var y:=CENTRE+a+d*j
	strip(x.x,x.y,y.x,y.y,color,weight)

func ourspeed() -> float:
	return absf(trip.speed)

func _readouts(t,chart,hull) -> void:
	var x:=1715.
	var heading:=wrapi(roundi(rad_to_deg(hull.heading)),0,360)
	var drift:float=hull.current.dot(east)
	var unit_kn:=absf(drift)*1.944
	var correction:float=angle_difference(hull.heading,atan2(t.way.x-origin_xy.x,t.way.y-origin_xy.y))
	var caution:=absf(correction)>1.11
	var title:="稳船" if hull.dp else "倒车" if hull.lever<-.1 else "快航" if hull.rpm>.828 else "巡航" if hull.released else "待命"
	if t.job=="tow":title="拖带"
	if t.risk>.75 and (t.limit<=0. or t.range_m>74.):title="避让"
	var color:=RED if title=="避让" else accent
	label(x,762.,"船艏",18,GRAY,MEDIUM,0,-1.,2)
	label(1844.,762.,"%03d°"%heading,25,WHITE,NUMBERS,2,-1.,2)
	strip(x,785.,1847.,785.,Color(DIM,.5),1.2)
	label(x,807.,"修正",18,GRAY,MEDIUM,0,-1.,2)
	var change:=roundi(absf(rad_to_deg(correction)))
	var side:="右" if correction>.0 else "左"
	label(1845.,807.,("%s %d°"%[side,change]) if change>2 else "直行",20,AMBER if caution else WHITE,MEDIUM,2,-1.,2)
	label(x,843.,"横流",18,GRAY,MEDIUM,0,-1.,2)
	label(1845.,843.,("←" if drift<0 else "→")+" %.1f kn"%unit_kn,18,AMBER if unit_kn>2. else PAPER,MEDIUM,2,-1.,2)
	label(x,884.,title,19,color,MEDIUM,0,-1.,2)
	label(1845.,884.,"%d %%"%roundi(hull.rpm*100.),19,WHITE,MONO,2,-1.,2)
	for j in 16:
		rect(x+j*8.25,905.,6.,9.,color if j/16.<hull.rpm else Color(DIM,.38))
	if t.job=="tow":
		label(x,946.,"张力",18,GRAY,MEDIUM,0,-1.,2)
		label(1845.,946.,"%d %%"%roundi(hull.strain*100.),19,AMBER,MONO,2,-1.,2)
	elif t.gate_index>=0 and chart.gates[t.gate_index]-origin_xy.y<226.:
		label(x,946.,"冰隙",18,GRAY,MEDIUM,0,-1.,2)
		var width:float=t.expected.y
		label(1845.,946.,"%.1f m"%width,19,AMBER if width<16. else accent,NUMBERS,2,-1.,2)
	else:
		label(x,946.,"量程",18,GRAY,MEDIUM,0,-1.,2)
		label(1845.,946.,"%d m"%roundi(scope),19,GRAY,NUMBERS,2,-1.,2)

