extends RefCounted
## Road signs, raised edge markers, reflective guide rails and industrial fixtures.
const Mission=preload("res://travel/iceway/main.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const Plots=preload("res://travel/iceway/plots.gd")
const Grade=preload("res://travel/iceway/grade.gd")
const SCARS=preload("res://assets/equipment/salt.png")
const WEAVE=preload("res://assets/equipment/keel.png")
const BRIGHT=preload("res://travel/iceway/reflector.gdshader")
const LAMP=preload("res://travel/iceway/waylight.gdshader")
const VEHICLE=preload("res://assets/equipment/cat_paint.gdshader")
var m:Mission
var road:Survey
var site:Plots
var earth:Grade
var host:Node3D
var retro:=ShaderMaterial.new()
var marker:=ShaderMaterial.new()
var paint:=ShaderMaterial.new()
var lens:=SphereMesh.new()
var gold:StandardMaterial3D
var white:StandardMaterial3D
var amber:StandardMaterial3D
var shell:StandardMaterial3D
var steel:StandardMaterial3D
var red:StandardMaterial3D
var warning:StandardMaterial3D
var dark:StandardMaterial3D
var line:StandardMaterial3D
var lamps:=[]
var slots:Array[SpotLight3D]=[]
var occupied:=[]
var last:=INF
var active:=0
var safe:=false
var night:=false
var quarry:=false
var deck_count:=0
var snowposts:=0
var signs:=0
var seed0:=RandomNumberGenerator.new()

func build(root:Node3D,mission:Mission,plots:Plots,surface:Grade) -> void:
    m=mission
    road=m.route
    site=plots
    host=root
    earth=surface
    night=m.id=="moraine"
    quarry=m.id=="quarry"
    seed0.seed=road.survey_seed+71
    retro.shader=BRIGHT
    retro.set_shader_parameter("scars",SCARS)
    retro.set_shader_parameter("night",1. if night else .0)
    marker.shader=LAMP
    lens.radius=.073
    lens.height=.141
    lens.radial_segments=8
    lens.rings=3
    lens.material=marker
    paint.shader=VEHICLE
    paint.set_shader_parameter("salt",SCARS)
    paint.set_shader_parameter("weave",WEAVE)
    paint.set_shader_parameter("weather",1.)
    paint.set_shader_parameter("grit",.62)
    gold=site.paint("deck line",Color("eab241"),.061,.62,.17)
    white=site.paint("road white",Color("ddded5"),.11,.57,.07)
    amber=site.paint("hazard",Color("dc772e"),.29,.55)
    shell=site.paint("graphite",Color("303a41"),.41,.4)
    steel=site.paint("metal",Color("7d8a8f"),.59,.39)
    red=site.paint("strobe",Color("fb3a17"),.12,.26,2.07)
    warning=site.paint("work lights",Color("ffb55a"),.12,.27,3.09)
    dark=site.paint("tyres",Color("20262c"),.08,.67)
    line=site.paint("weld",Color("6390a2"),.42,.44)
    _landmarks()
    _bridges()
    _obstacles()
    _stops()
    _stakes()
    _poles()
    for i in 10:
        var light:=SpotLight3D.new()
        light.shadow_enabled=false
        light.light_volumetric_fog_energy=.69
        light.visible=false
        host.add_child(light)
        slots.append(light)

func configure() -> void:
    active=[3,5,7,10][m.quality]
    safe=bool(m.options.get("photosafe",false))
    marker.set_shader_parameter("safe_mode",1. if safe else .0)
    last=INF

func illuminate(s:float,p:Vector3,at:Vector3,tint:Color,energy:float,reach:float,angle:float) -> void:
    lamps.append([s,p,at,tint,energy,reach,angle])

func _lights(s:float) -> void:
    var nearby:=[]
    for a in lamps:
        var d:=absf(a[0]-s)
        if d>73.:continue
        nearby.append([d,a])
    nearby.sort_custom(func(a,b):return a[0]<b[0])
    for i in slots.size():
        var lamp:=slots[i]
        lamp.visible=i<nearby.size() and i<active
        if not lamp.visible:continue
        var a:Array=nearby[i][1]
        var vec:Vector3=a[2]-a[1]
        var up:=Vector3.FORWARD if absf(vec.normalized().y)>.99 else Vector3.UP
        lamp.global_transform=Transform3D(Basis.looking_at(vec,up),a[1])
        lamp.light_color=a[3]
        lamp.light_energy=a[4]*(1. if night else .86)
        lamp.spot_range=a[5]
        lamp.spot_angle=a[6]
        lamp.spot_angle_attenuation=.93
    last=s

func update() -> void:
    if absf(m.truck.s-last)>.89:_lights(m.truck.s)
    retro.set_shader_parameter("headlamp",m.lights*.5)
    retro.set_shader_parameter("snow",m.weather)
    marker.set_shader_parameter("time_s",m.elapsed)
    marker.set_shader_parameter("power",(.94+.61*m.weather)*(.72 if safe else 1.))

func _edge(s:float,sign_:float,extra:float) -> float:
    var margin:=road.margins(s)[int(sign_>.0)]
    var gap:=road.read(road.branch,s)
    if absf(gap)>.07:margin=maxf(margin,sign_*gap+road.lane_width(s))
    return sign_*(margin+extra)

func _in_deck(s:float,pad:=.0) -> bool:
    for p in road.decks:
        if s>=p[0]-pad and s<=p[1]+pad:return true
    return false

func _reserve(s:float,d:float,w:float) -> void:
    occupied.append([s,d,w])

func _occupied(s:float,d:float) -> bool:
    for item in occupied:
        if absf(s-item[0])<item[2] and absf(d-item[1])<3.93:return true
    return false

func _sign(s:float,side:float,kind:String,center:=.0) -> void:
    var small:=kind in ["right","left","limit"]
    var d:=_edge(s,side,1.74 if small else 3.17)+center
    var yaw:=-side*(.237 if small else .185)
    var t:=site.frame(s,d,.14,yaw,false)
    site.model("@sign_"+kind,s,t,259.,true,retro)
    _reserve(s,d,4.1 if small else 7.4)
    signs+=1

func _landmarks() -> void:
    var list:=[]
    match m.id:
        "traveller":
            list=[[66,1,"obs"],[215,-1,"limit"],[713,1,"ice"],[1121,-1,"relay"],[1426,1,"bridge"],
                [1524,1,"bridge"],[1651,1,"limit"],[2157,1,"cache"],[2647,-1,"wind"],[3060,1,"obs"],[3609,1,"wind"],[3970,-1,"obs"]]
        "quarry":
            list=[[113,1,"point"],[400,-1,"shelter"],[952,1,"limit"],[1173,1,"freight"],
                [1290,1,"freight"],[1712,-1,"turn"],[1889,1,"turn"],[2639,1,"open"],
                [2911,-1,"ice"],[3452,1,"point"],[3827,-1,"limit"],[4185,1,"point"]]
        "moraine":
            list=[[116,1,"south"],[494,-1,"detour"],[647,-1,"detour"],[973,-1,"mine"],
                [1053,-1,"bay"],[1522,1,"south"],[1742,-1,"limit"],[2225,-1,"crane"],
                [2670,-1,"cross"],[2775,1,"bay"],[3082,1,"wind"],[3327,-1,"ice"],
                [3647,-1,"wind"],[4020,-1,"crane"],[4283,1,"harbor"]]
    for a in list:_sign(a[0],a[1],a[2])
    for j in range(1,road.yaw_keys.size()):
        var a:Array=road.yaw_keys[j-1]
        var b:Array=road.yaw_keys[j]
        var delta:float=b[1]-a[1]
        if absf(delta)<27.:continue
        var side:=-signf(delta)
        for i in 3:
            var s:=lerpf(a[0],b[0],.29+float(i)*.208)
            if _in_deck(s,11.) or _occupied(s,_edge(s,side,1.71)):continue
            _sign(s,side,"right" if side<.0 else "left")

func _bulb(s:float,point:Vector3,k:=1.) -> void:
    site.send(lens,s,Transform3D(Basis.IDENTITY.scaled_local(Vector3.ONE*k),point),292.,false)

func _marker(s:float,d:float) -> void:
    if _occupied(s,d):return
    var pos:=site.frame(s,d,.012,.0,false)
    site.model("equipment/prop_snowpost",s,pos,119.,false,retro)
    _bulb(s,pos*Vector3(.0,2.021,.0),.761)
    snowposts+=1

func _stakes() -> void:
    var s:=43.
    while s<road.length-19.:
        var side:=1.
        var storm:=road.read(road.drift,s)
        var gap:=road.read(road.branch,s)
        if not _in_deck(s,3.4):
            for j in 2:
                side=1. if j==1 else -1.
                var d:=_edge(s,side,.92)
                _marker(s,d)
                if side*gap>13.6:
                    _marker(s,gap-side*(road.lane_width(s)+.82))
                    _marker(s,side*(road.margins(s)[j]+.82))
        s+=15.1 if absf(gap)>1.1 else lerpf(27.7,15.3,storm)

func _poles() -> void:
    for z in road.lamp_posts:
        var j:=0
        for s0 in range(z[0],z[1],z[2]):
            var s:=float(s0)
            var side:=1. if j%2 else -1.
            j+=1
            if _in_deck(s,6.) or _occupied(s,_edge(s,side,1.61)):continue
            if absf(s-road.gate_s)<13. or absf(s-road.loading_s)<21.:continue
            var d:=_edge(s,side,1.61)
            var t:=site.frame(s,d,.0,PI if side<.0 else .0,false)
            site.model("@stanchion",s,t,314.)
            site.box(s,t,Vector3(-2.24,8.101,.0),Vector3(.941,.05,.651),warning,264.,false)
            illuminate(s,t*Vector3(-2.24,8.03,.0),t*Vector3(-6.91,.0,-1.51),Color("ffd6a5") if j%3 else Color("bce2ff"),16.4,21.,49.)

func _bridges() -> void:
    for a in road.decks:
        var deck_start:=float(a[0])
        var length:=float(a[1])-deck_start
        var middle:=float(a[2])
        var width:=float(a[3])
        var count:=ceili(length/6.)
        var step:=length/count
        var tunnel:=night and deck_start<2000.
        for i in count:
            var s:=deck_start+(i+.5)*step
            var base:=site.frame(s,middle,-.091)
            site.box(s,base,Vector3(.0,-.242,.0),Vector3(width,.458,step+.01),shell,589.)
            for x in [-1.,1.]:
                var d:float=middle+x*(.5*width-.027)
                var side_tf:=site.frame(s,d,.011)
                side_tf.basis=side_tf.basis.scaled_local(Vector3(1.,1.,(step+.011)/6.))
                site.model("@span_rail",s,side_tf,397.,true)
                if i%2==0:_bulb(s,side_tf*Vector3(.0,1.269,-1.5),.711)
            if i%3==0:site.model("@pier",s,site.frame(s,middle,-.43,.0,false),684.)
        if tunnel:
            var pieces:=ceili(length/5.)
            var pitch:=length/pieces
            for i in pieces:
                var s:=deck_start+pitch*(i+.5)
                var tf:=site.frame(s,middle,-.18)
                tf.basis=tf.basis.scaled_local(Vector3(1.,1.,(pitch+.013)/5.))
                site.model("@arch",s,tf,513.)
                if i%3:continue
                var lit:=warning if i%6 else white
                site.box(s,tf,Vector3(.0,6.135,.0),Vector3(2.46,.19,.42),shell)
                site.box(s,tf,Vector3(.0,6.02,.0),Vector3(2.16,.13,.31),lit,243.,false)
                illuminate(s,tf*Vector3(.0,5.91,.0),tf*Vector3(.0,.0,-2.41),Color("ffc286") if i%6 else Color("b7d6f8"),10.93,17.6,56.)
        deck_count+=1

func _strip(s:float,d:float,w:float,z:float,mat:Material) -> void:
    site.box(s,site.frame(s,d,.019),Vector3.ZERO,Vector3(w,.011,z),mat,118.,false)

func _stops() -> void:
    for a in road.waypoints:
        if a.kind=="pass":continue
        var s:float=a.s
        var d:float=a.d
        var span:=5.51 if a.kind in ["finish","gate","crossing"] else 4.31
        if a.kind=="load":span=4.11
        for x in [-1.,1.]:
            var t:float=d+x*span*.5
            for i in range(-4,4):_strip(s+float(i)*1.91+.955,t,.143,1.91,gold)
            for j in [-1.,1.]:
                _strip(s+j*7.54,t-.51*x,1.137,.173,gold)
        if a.kind in ["gate","crossing","finish","load"]:
            for j in 4:_strip(s+7.54,d+j*.86-1.29,.61,.19,white)
            for k in range(3,18):
                _strip(s-k*3.41,d,.109,1.98,gold)
        if a.kind=="load":
            for j in 5:_strip(s+2.52+j*.36,d+1.6,.601,.143,gold)
            _strip(s,d+1.6,.601,.113,white)
        for hand in [-1.,1.]:
            var a0:=Vector3(0,0,0)
            var t:=site.frame(s-13.7,d,.019)
            a0=t*Vector3(hand*.74,.0,.46)
            site.rod(s,a0,t*Vector3(.0,.0,-.46),.096,gold,111.,false,true)

func _obstacles() -> void:
    for a in road.obstacles:
        var s:float=a.s
        var d:float=a.d
        var base:=site.frame(s,d)
        _reserve(s,d,5.8+float(a.depth))
        match a.type:
            "gate","drum","crossing":
                continue
            "wash","closed":
                var reverse:=s>1200. if night else s>1740.
                var angle:=PI if reverse else .0
                var yaw:=-1. if reverse else 1.
                for k in range(-2,3):
                    var x:=k*2.34
                    site.item("equipment/prop_roadblock",s,d+x,.012,angle,Vector3.ONE,163.,true,true,retro)
                    _bulb(s,road.point(s,d+x,1.22))
                var t:=site.frame(s+yaw*.7,d,1.728,angle)
                site.model("@sign_closure",s,t,228.,true,retro)
                for j in [-1.,1.]:
                    site.box(s,t,Vector3(1.84*j,-.441,-.243),Vector3(.17,2.71,.17),steel)
                    site.item("equipment/prop_triangle",s-yaw*4.74,d+2.817*j,.012,angle,Vector3.ONE,91.)
                if a.type=="wash":
                    for j in range(5):
                        site.item("geology/scarp",s+yaw*(2.43+.43*j),d+j*2.14-4.11,-.14,seed0.randf_range(-.85,.85),
                            Vector3(.94,seed0.randf_range(.63,1.41),1.43),322.,true,false,earth.shelf)
            "mud","drift","rubble":
                var snow:bool=a.type=="drift"
                var huge:bool=a.type=="rubble"
                var size:float=a.half
                var depth:float=a.depth
                var main:=earth.crust if snow else earth.granite
                if snow:
                    site.model("geology/snow_crest",s,base.scaled_local(Vector3(size*.49,size*1.48,depth*1.21)),267.,true,main)
                else:
                    site.model("geology/scarp",s,base.scaled_local(Vector3(size*.49,size*.71,depth*.91)),295.,true,main)
                for i in (27 if huge else 9):
                    var x:=d+seed0.randf_range(-size*.83,size*.83)
                    var at:=s+depth*seed0.randf_range(-1.4,.91)
                    var soil:=earth.crust if i%5==0 or snow else earth.granite
                    var scale_:=seed0.randf_range(.16,.53)*size
                    site.item("geology/"+("snow_silt" if snow else "chunk"),at,x,.053,seed0.randf_range(-1.6,1.6),
                        Vector3(scale_,scale_,scale_),184.,true,true,soil)
            "truck":
                var angle:=.033 if d<0. else PI-.037
                site.item("equipment/cat_far",s,d,.006,angle,Vector3(.956,1.,1.),257.,true,true,paint)
                site.item("equipment/prop_triangle",s-7.9,d-.32*signf(d),.006,0.,Vector3.ONE,99.)
                site.item("equipment/prop_flatwheel",s-3.7,d,.011,.31,Vector3.ONE,76.)
                site.item("geology/snow_long",s,d,.0,PI*.5,Vector3(1.54,1.18,2.08),152.,false,true,earth.crust)
                for j in 3:
                    site.item("foundry/parcel",s+3.+j*.59,d+.12*j,.0,.61*j,Vector3.ONE,81.)
            "trailer":
                var sc:=Vector3(a.depth*.311,.764,a.half*.78)
                var mat:="foundry/iso_red" if night else "foundry/iso_blue"
                site.item(mat,s,d,.747,PI*.5,sc,252.)
                site.box(s,base,Vector3(.0,.56,.0),Vector3(a.half*1.935,.374,a.depth*1.94),shell)
                site.item("equipment/prop_triangle",s-6.91,d,.008,-.243,Vector3.ONE,85.)
                for x in [-1.,1.]:
                    for z in [-1.,1.]:
                        var hub:=Vector3(x*a.half*.784,.409,z*a.depth*.68)
                        site.rod(s,base*(hub-Vector3.RIGHT*.224),base*(hub+Vector3.RIGHT*.224),.81,dark,164.)
                        site.rod(s,base*(hub-Vector3.RIGHT*.25),base*(hub+Vector3.RIGHT*.25),.49,steel,164.)
                    site.box(s,base,Vector3(x*.94*a.half,.56,a.depth*.986),Vector3(.141,.127,.075),red,154.,false)
