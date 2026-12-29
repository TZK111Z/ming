extends RefCounted
## Survey coordinates use east and north. Samples at two metre intervals are
## shared by visual shoreline, sounding overlay, planner and hull contacts.
const SOUTH:=-146.
const ENTRY:=-41.
const STEP:=2.
const RADAR_RANGE:=186.
const RADAR_SCAN:=335.
const STRIP:=128.

# Northing, centre easting, west/east reach. Breakwaters and berths have
# straight sections cut into the contour below. All distances in metres.
const ANCHORAGE:=[
	[-150,-12,65,91],[-70,0,48,61],[0,0,52,63],[91,0,43,75],
	[189,23,97,125],[331,112,170,102],[445,147,154,46],[544,124,76,37],
	[685,18,52,102],[823,-108,92,72],[907,-136,95,144],
	[990,-136,124,159],[1090,-166,79,126],[1212,-265,54,61],
	[1296,-299,74,126],[1394,-268,72,191],[1532,-117,85,166],
	[1650,-66,74,56],[1743,-34,39,70],[1875,90,137,78],
	[2005,181,160,84],[2088,212,91,72],[2160,212,115,78],
	[2241,189,147,104],[2375,87,157,173],[2506,-3,135,259],
	[2610,-38,80,201],[2723,-11,41,65],[2829,65,52,42],
	[2941,106,56,34],[3035,123,95,107],[3151,185,124,151],
	[3277,216,101,65],[3351,216,61,48],[3430,216,42,51],
	[3520,216,55,78],[3580,219,132,65]]
const LEE:=[
	[-150,0,105,111],[-69,0,68,81],[0,0,60,63],[85,0,46,56],
	[225,-54,139,95],[365,-106,128,111],[502,-123,71,86],
	[622,-81,59,63],[734,-33,76,101],[812,-21,81,76],
	[918,-11,110,160],[1015,64,143,118],[1115,119,67,56],
	[1204,142,54,92],[1290,142,84,84],[1381,108,97,61],
	[1515,4,186,128],[1597,-38,243,131],[1702,-44,126,188],
	[1795,-86,84,104],[1910,-183,76,113],[2050,-225,64,74],
	[2132,-231,65,122],[2258,-236,140,161],[2350,-226,92,155],
	[2497,-154,82,99],[2630,-43,106,58],[2740,-22,68,70],
	[2840,4,75,85],[2972,92,149,55],[3096,129,177,121],
	[3170,121,113,187],[3321,24,79,69],[3420,-2,68,70],
	[3522,-17,58,106],[3647,-98,68,118],[3750,-145,150,96],
	[3850,-144,123,84],[3948,-144,75,56],[4034,-144,78,91],
	[4110,-137,54,126]]

# Fixed survey obstructions, plus drift along each local tidal ellipse.
# A fifth column specifies a safe diversion around a central formation.
const SHELTERED_PACK:=[
	[191,-22,9,2],[264,39,15,5],[336,-48,24,9],[439,-23,12,4],
	[545,25,11,3],[628,-33,16,4],[705,38,19,5],[794,-37,20,4],
	[861,37,17,5],[920,71,26,7],[1017,-76,23,7],[1100,38,22,5],
	[1173,-26,13,4],[1279,-6,25,3,39],[1330,92,32,6],[1380,-22,12,4],
	[1465,52,19,7],[1519,-44,20,7],[1601,30,13,8],[1664,-27,16,5],
	[1756,30,12,5],[1822,-43,16,6],[1908,43,19,6],[2011,-43,17,6],
	[2096,-61,32,3],[2233,-42,16,3],[2281,31,14,5],[2374,-31,12,4],
	[2506,8,39,0,-55],[2574,109,55,7],[2622,-35,13,5],[2710,26,11,7],
	[2772,-25,10,3],[2836,29,14,6],[2921,-25,12,4],[3004,39,20,7],
	[3074,-43,23,6],[3156,61,32,9],[3251,-26,14,6],[3313,34,13,5]]
const PRESSURE_PACK:=[
	[149,-29,12,6],[219,35,15,8],[280,-44,22,3],[364,-37,14,10],
	[444,39,13,10],[522,-29,14,7],[607,22,12,4],[685,-22,12,4],
	[905,36,16,8],[983,-49,25,8],[1062,29,13,4],[1122,-22,11,4],
	[1175,39,16,5],[1380,31,15,7],[1465,-58,27,5],[1546,25,12,4],
	[1644,-77,23,8],[1765,68,29,9],[1825,-41,17,5],[1882,49,24,6],
	[1946,-38,18,7],[2042,30,11,5],[2136,-33,16,5],
	[2216,78,30,6],[2345,-36,16,8],[2422,31,14,4],[2506,-27,14,5],
	[2575,35,12,6],[2641,-37,17,6],[2842,34,15,5],[2915,-32,12,6],
	[2992,32,12,5],[3106,2,42,0,-67],[3163,112,47,7],
	[3231,-36,17,5],[3325,24,9,6],[3523,-22,10,5],[3583,39,18,4],
	[3687,-39,20,4],[3774,35,15,6],[3829,-52,24,8]]

class Floe:
	var anchor:=Vector2.ZERO
	var radius:=0.
	var reach:=0.
	var phase:=.0
	var rate:=.0
	var style:=0
	var height:=0.
	var spin:=0.
	var pair:=0
	var number:=0
	func at(t:float) -> Vector2:
		if reach<.01:return anchor
		var a:=t*rate+phase
		if pair!=0:
			# Long staved rafts spread and close while translating together.
			return anchor+Vector2(reach*sin(a)+pair*4.4*cos(a*1.71),1.25*sin(a*1.24))
		return anchor+Vector2(reach*sin(a),reach*.42*cos(a*.91))
	func velocity(t:float) -> Vector2:
		var a:=t*rate+phase
		if pair!=0:return Vector2(reach*cos(a)-pair*7.524*sin(a*1.71),1.55*cos(a*1.24))*rate
		return Vector2(reach*cos(a),-reach*.3822*sin(a*.91))*rate
	func yaw(t:float) -> float:
		return spin+.086*sin(t*rate*.51+phase)

var lee:=false
var end:=0.
var berth:=Vector2.ZERO
var pier:=Vector2.ZERO
var survey:=Vector2.ZERO
var gates:Array[float]=[]
var islands:Array[Vector2]=[]
var rafts:Array[Floe]=[]
var rivals:Array[Floe]=[]
var buckets:Dictionary={}
var sounding:=PackedVector3Array()
var candles:=PackedFloat32Array()
var recovery:=PackedFloat32Array()
var _seed:=RandomNumberGenerator.new()

func _init(storm:bool) -> void:
	lee=storm
	end=3948. if lee else 3430.
	_seed.seed=960328 if lee else 528416
	var poles:=LEE if lee else ANCHORAGE
	var i:=0
	for k in range(1+int((end+146.-SOUTH)/STEP)):
		var y:=SOUTH+k*STEP
		while i+2<poles.size() and y>poles[i+1][0]:i+=1
		var a:Array=poles[i]
		var b:Array=poles[i+1]
		var t:=inverse_lerp(a[0],b[0],y)
		var tx:=smoothstep(0.,1.,t)
		var x:=cubic_interpolate(a[1],b[1],poles[maxi(0,i-1)][1],poles[mini(i+2,poles.size()-1)][1],t)
		var l:=x-lerpf(a[2],b[2],tx)+_rough(y)
		var r:=x+lerpf(a[3],b[3],tx)-_rough(y+291.5)
		l=lerpf(-7.,l,smoothstep(32.,103.,absf(y)))
		r=lerpf((-144. if lee else 216.)+7.,r,smoothstep(52.,136.,absf(y-end)))
		# The deployment boat, western hoist piles and two ice arch
		# abutments extend slightly into the natural waterline.
		l=lerpf(-3.87,l,smoothstep(2.3,5.7,absf(y+16.)))
		if lee:
			l=lerpf(-164.,l,smoothstep(29.,97.,absf(y-end)))
		else:
			r=lerpf(227.,r,smoothstep(35.,92.,absf(y-2160.)))
			r=lerpf(minf(r,-181.),r,smoothstep(27.,71.,absf(y-1279.)))
		sounding.append(Vector3(x,l,r))
	berth=point(end,.5)
	pier=point(2258.,10.) if lee else Vector2(222.,2160.)
	survey=point(418.,-29.) if lee else point(973.,-7.)
	if lee:
		gates.assign([812.,1290.,2740.,3420.])
		candles=PackedFloat32Array([104,255,407,578,710,929,1076,1176,1394,1510,1640,1826,1944,2106,2230,2387,2538,2644,2855,2954,3070,3198,3334,3515,3638,3763,3886])
		recovery=PackedFloat32Array([0,119,304,478,645,732,895,1045,1203,1415,1509,1647,1792,1919,2091,2210,2294,2468,2601,2811,2953,3256,3347,3484,3610,3726,3878])
	else:
		candles=PackedFloat32Array([107,225,382,495,614,755,881,1044,1189,1282,1407,1554,1702,1838,1974,2092,2249,2395,2488,2583,2671,2795,2903,3029,3171,3301,3376])
		recovery=PackedFloat32Array([0,114,214,392,492,593,753,899,997,1134,1232,1398,1572,1702,1861,1978,2103,2214,2326,2411,2603,2741,2881,3040,3201,3350])
	for row in (PRESSURE_PACK if lee else SHELTERED_PACK):
		add_ice(point(row[0],row[1]),row[2],row[3])
		if row.size()==5:islands.append(Vector2(row[0],row[4]))
	for y in gates:
		for side in [-1,1]:
			var ice:=add_ice(point(y,side*32.),22.,10.2)
			ice.pair=side
			ice.rate=.093 if y<2000. else .124
			ice.phase=y*.039
			ice.height=4.4 if side<0 else 3.5
			rivals.append(ice)
	# Broken pack occupies the shoulders. Exclude both berths, moorings
	# and launch sites so a player can reverse or swing around there.
	for side in [-1.,1.]:
		var y:=126.
		while y<end-130.:
			y+=_seed.randf_range(25.,64.)
			var s:=section(y)
			var width:=absf((s.y if side<0 else s.z)-s.x)
			if width<58. or absf(y-pier.y)<74.:continue
			var r:=minf(_seed.randf_range(4.,19.),.24*width)
			var p:=Vector2(s.x+side*(width-r*_seed.randf_range(.47,1.8)),y)
			if absf(p.x-s.x)<r+36. or not ice_free(p,r+8.,-1.):continue
			add_ice(p,r,_seed.randf_range(1.,4.))

func _rough(n:float) -> float:
	return sin(n*.109)*2.5+sin(n*.281)*1.4+sin(n*.0221)*3.6+cos(n*.451)*.75

func section(y:float) -> Vector3:
	var sample_id:=clampf((y-SOUTH)/STEP,0.,sounding.size()-1.001)
	var i:=int(sample_id)
	return sounding[i].lerp(sounding[i+1],sample_id-i)

func point(y:float,offset:=0.) -> Vector2:
	return Vector2(section(y).x+offset,y)

func lead(y:float,tm:float) -> Vector2:
	var p:=point(y)
	for island in islands:
		var d:=absf(y-island.x)
		if d<125.:p.x+=island.y*(1.-smoothstep(26.,125.,d))
	for i in gates.size():
		var d:=absf(y-gates[i])
		if d<98.:
			var shift:=gate(i,tm).x-section(gates[i]).x
			p.x+=shift*(1.-smoothstep(21.,98.,d))
	if not lee:p.x+=4.*(1.-smoothstep(15.,69.,absf(y-2160.)))
	return p

func gate(i:int,tm:float) -> Vector2:
	var a:=rivals[i*2]
	var b:=rivals[i*2+1]
	var l:=a.at(tm).x+a.radius
	var r:=b.at(tm).x-b.radius
	return Vector2((l+r)*.5,r-l)

func next_gate(n:float) -> int:
	for i in gates.size():
		if gates[i]>n-12.:return i
	return -1

func add_ice(p:Vector2,r:float,width:float) -> Floe:
	var ice:=Floe.new()
	ice.number=rafts.size()
	ice.anchor=p
	ice.radius=r
	ice.reach=width
	ice.spin=_seed.randf_range(-PI,PI)
	ice.phase=_seed.randf_range(0.,TAU)
	ice.rate=_seed.randf_range(.051,.127)
	ice.style=_seed.randi_range(0,4)
	ice.height=r*_seed.randf_range(.083,.39)
	if r>32.:ice.height=r*.72
	rafts.append(ice)
	for i in range(floori((p.y-r-26.)/STRIP),floori((p.y+r+26.)/STRIP)+1):
		if not buckets.has(i):buckets[i]=[]
		buckets[i].append(ice)
	return ice

func ice_free(p:Vector2,rad:float,tm:float) -> bool:
	for ice:Floe in rafts:
		var pos:=ice.anchor if tm<0. else ice.at(tm)
		if p.distance_squared_to(pos)<pow(rad+ice.radius+(ice.reach if tm<0. else 0.),2.):return false
	return true

func loose(tm:float) -> Vector2:
	var p:=point(1702.,14.) if lee else survey
	return p+Vector2(sin(.089*tm)*9.+sin(.157*tm)*1.2,cos(.073*tm)*4.1)

func flow(p:Vector2,tm:float) -> Vector2:
	var y:=p.y
	var open:=smoothstep(31.,120.,minf(y,end-y))
	var x:=sin(y*.009+tm*.04)*.71+sin(y*.024-tm*.088)*.31
	var z:=sin(y*.016+tm*.039+p.x*.009)*.44+.21
	if lee:
		var sum:=0.
		for n in gates:
			sum+=1.-smoothstep(34.,136.,absf(y-n))
		x+=sum*(1.01+sin(tm*.077+y*.009))+.47
		z+=cos(tm*.061+y*.031)*.53
	else:
		x-=1.3*(1.-smoothstep(43.,264.,absf(y-2496.)))
	return Vector2(x,z)*open

func weather(y:float,tm:float) -> float:
	var sea:=smoothstep(68.,328.,minf(y,end-y))
	var front:=1.-smoothstep(52.,366.,absf(y-(2907. if lee else 2368.)))
	var squall:=sin(tm*.062+y*.0087)*.085+.035*cos(y*.024+tm*.083)
	return clampf((.36 if lee else .12)+.32*sea+.4*front+squall,.09,1.)
