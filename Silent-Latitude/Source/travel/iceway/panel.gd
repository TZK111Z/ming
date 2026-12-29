extends "res://ui/travel.gd"
## Lean route strip for the right hand side of the campaign HUD. All geometry is
## drawn from the same survey as the tyres, lane guide and cockpit LCD.
const Mission=preload("res://travel/iceway/main.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const Carrier=preload("res://travel/iceway/carrier.gd")
const WINDOW=Rect2(1491.,748.,335.,171.)
const ORIGIN=Vector2(1654.,891.)
var survey:Survey
var tr:Carrier
var north:Vector3
var east:Vector3
var car:Vector3
var scale_m:=1.

func _point(s:float,d:float) -> Vector2:
    var v:=survey.point(s,d)-car
    return ORIGIN+Vector2(v.dot(east),-v.dot(north))*scale_m

func _path(points:PackedVector2Array,col0:Color,w:float) -> void:
    if points.size()>1:draw_polyline(points,col(col0),w,true)

func _ribbon(m:Mission) -> void:
    var s:=tr.s
    var look_distance:=clampf(44.+absf(tr.v)*5.86,69.,142.)
    scale_m=135./look_distance
    var angle:=lerp_angle(survey.read(survey.heading,s),tr.yaw,.51)
    east=Vector3(cos(angle),.0,sin(angle))
    north=Vector3(sin(angle),.0,-cos(angle))
    car=survey.point(s,tr.d)
    var base:=PackedVector2Array()
    var other:=PackedVector2Array()
    var course:=PackedVector2Array()
    var branches:=false
    var guided:=guide==2 or compass_time>.0 or m.scan>.0
    for i in range(-5,40):
        var at:=s+look_distance*i/37.
        if at<.0:continue
        if at>survey.length:break
        var b:=survey.read(survey.branch,at)
        var p:=_point(at,.0)
        var q:=_point(at,b)
        var g:=_point(at,survey.guide(at))
        if WINDOW.has_point(p):base.append(p)
        if WINDOW.has_point(q):other.append(q)
        branches=branches or absf(b)>.1
        if WINDOW.has_point(g):course.append(g)
    var swatch:=Color("508296bd")
    if branches:
        _path(other,Color(INK,.84),14.)
        _path(other,swatch,10.)
    _path(base,Color(INK,.84),14.)
    _path(base,swatch,10.)
    if guided:_path(course,accent,3.23)
    for a in survey.obstacles:
        if absf(a.s-s)>look_distance+26. or not tr.locked(a.type):continue
        var p:=_point(a.s,a.d)
        if not WINDOW.has_point(p):continue
        var key:=AMBER if a.type in ["drum","crossing","gate"] else RED
        var w:=clampf(a.half*scale_m,3.1,11.)
        strip(p.x-w-1.,p.y,p.x+w+1.,p.y,INK,7.3)
        strip(p.x-w,p.y,p.x+w,p.y,key,4.81)
    var goal:=_point(m.target.s,m.target.d)
    if guided and WINDOW.has_point(goal) and absf(m.target.s-s)<look_distance*1.27:
        circle(goal.x,goal.y,9.,INK)
        hexagon(goal.x,goal.y,7.5,GREEN if m.can_use else AMBER,false,PI*.5,2.31)
    var dir:=(tr.yaw-angle)
    var arrow:=Vector2(sin(dir),-cos(dir))
    var wing:=arrow.orthogonal()
    circle(ORIGIN.x,ORIGIN.y,13.,Color(INK,.94))
    polygon(PackedVector2Array([ORIGIN+arrow*11.,ORIGIN-arrow*8.+wing*8.,ORIGIN-arrow*4.,ORIGIN-arrow*8.-wing*8.]),WHITE)
    var h:="R" if tr.v<-.1 else "D" if tr.v>.1 else "N"
    label(1493.,890.,h,25,WHITE,NUMBERS,0,-1.,2)
    var d:=wrapi(roundi(rad_to_deg(tr.yaw)),0,360)
    label(1818.,890.,"%03d°"%d,19,GRAY,NUMBERS,2,-1.,2)
    var f:=fposmod(tr.s/10.,1.)*6.
    for j in 7:
        var y:=756.+j*18.+f
        strip(1493.,y,1507. if j%3==0 else 1500.,y,Color(DIM,.71),1.25)
    strip(1493.,920.,1821.,920.,Color(DIM,.39),1.56)
    strip(1493.,920.,1493.+328.*clampf(s/survey.length,.0,1.),920.,accent,2.66)

func instruments() -> void:
    var m:=trip as Mission
    if not m:return
    survey=m.route
    tr=m.truck
    var status:=m.warning
    var tone:=RED if m.missed or tr.edge_contact else AMBER
    if m.missed:status="已驶过目标，倒车或回正"
    elif m.can_use:status="已对准停车区";tone=GREEN
    elif m.id=="quarry" and tr.loaded and m.lifting<1.:
        status="吊装卷盘   %02d%%"%roundi(m.lifting*100.)
        tone=accent
    elif m.id=="moraine" and (m.gate>.0 and m.gate<1.):status="横闸上升"
    elif m.id=="moraine" and (m.siding>.0 and m.siding<1.):status="矿车驶入侧线"
    elif tr.skid>.64:status="履带打滑，松开油门"
    elif tr.edge_contact:status="注意路肩"
    var important:=not status.is_empty()
    var normal:=mode==1 or compass_time>.0
    if normal:
        var label0:="重载" if tr.loaded else "空载"
        if m.lights==.0:label0+="    车灯关"
        elif m.lights==2:label0+="    远光"
        elif tr.ice>.53:label0+="    薄冰"
        else:label0+="    近光"
        gradient(Rect2(1452.,683.,421.,307.),Color(WASH,.56),Color(WASH,.27),false)
        gradient(Rect2(1452.,683.,421.,82.),Color(WASH,.73),Color(WASH,.0),false)
        label(1492.,720.,label0,19,PAPER,MEDIUM,0,-1.,2)
        label(1819.,720.,"%.2f / %.2f km"%[tr.s*.001,survey.length*.001],19,GRAY,NUMBERS,2,-1.,2)
        _ribbon(m)
    if not normal and not important:return
    if not important:
        var pct:=roundi(tr.grip*100.)
        status="附着  %02d%%     风雪  %02d%%"%[pct,roundi(m.weather*100.)]
        tone=PAPER
    var sz:=roundi(19.*ui_scale)
    var w:=maxf(tw(status,sz,MEDIUM)+27.,332.)
    gradient(Rect2(1856.-w-47.,933.,w+47.,53.),Color(WASH,.04),Color(WASH,.851))
    rect(1844.,940.,3.,34.,tone if important else accent)
    label(1821.,955.,status,sz,tone,MEDIUM,2,-1.,2)
