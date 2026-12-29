extends RefCounted
## Hand-set sites share the station kit, with dedicated silhouettes for the
## meteorology, cable transfer and harbour scenes. All construction offsets are SI.
const Mission=preload("res://travel/iceway/main.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const Plots=preload("res://travel/iceway/plots.gd")
const Wayside=preload("res://travel/iceway/wayside.gd")
var m:Mission
var road:Survey
var site:Plots
var side:Wayside
var host:Node3D
var turbine:=[]
var night:=false
var quarry:=false
var blue:StandardMaterial3D
var steel:StandardMaterial3D
var gold:StandardMaterial3D
var amber:StandardMaterial3D
var dark:StandardMaterial3D
var lamp:StandardMaterial3D
var deck:StandardMaterial3D
var ivory:StandardMaterial3D
var wire:StandardMaterial3D
var black:StandardMaterial3D
var cream:StandardMaterial3D
var pilotlight:StandardMaterial3D
var resin:StandardMaterial3D
var concrete:StandardMaterial3D
var ballast:StandardMaterial3D

func build(root:Node3D,mission:Mission,plots:Plots,fixtures:Wayside) -> void:
    m=mission
    road=m.route
    site=plots
    side=fixtures
    host=root
    night=m.id=="moraine"
    quarry=m.id=="quarry"
    steel=side.steel
    gold=side.gold
    dark=side.shell
    amber=side.amber
    blue=site.paint("dock light",Color("b1d8f3"),.06,.29,2.66)
    lamp=site.paint("sodium light",Color("ffb76c"),.08,.32,3.47)
    deck=site.paint("crash pad",Color("343b42"),.343,.473)
    concrete=site.paint("pile cap",Color("6b716e"),.13,.64)
    ivory=site.paint("warm white",Color("dadbce"),.15,.41)
    pilotlight=side.red
    cream=site.paint("white led",Color("f2eddd"),.08,.35,2.67)
    black=site.paint("transfer tube",Color("2d3030"),.24,.493)
    wire=site.paint("overhead bus",Color("222832"),.35,.46)
    resin=site.paint("galvanized",Color("55707e"),.47,.346)
    ballast=site.paint("base",Color("525951"),.21,.684)
    for a in road.works:_site(a.s,a.d,a.key)
    _services()
    _end_cap()

func _place(key:String,s:float,t:Transform3D,x:=.0,y:=.0,z:=.0,yaw:=.0,scale_:=Vector3.ONE,reach:=312.,shadow:=true,skin:Material=null) -> void:
    var b:=Basis(Vector3.UP,yaw).scaled_local(scale_)
    site.model(key,s,t*Transform3D(b,Vector3(x,y,z)),reach,shadow,skin)

func _base(s:float,t:Transform3D,w:float,h:float,depth:=1.18) -> void:
    site.box(s,t,Vector3(.0,-.5*depth,.0),Vector3(w,depth,h),concrete,361.)
    site.box(s,t,Vector3(.0,.013,.0),Vector3(w+.086,.161,h+.089),deck,341.)
    for k in [-1.,1.]:
        site.box(s,t,Vector3(.0,-.132,k*h*.5),Vector3(w-.31,.111,.071),steel,247.)
        for j in [-1.,1.]:
            site.box(s,t,Vector3(k*.5*w,-.331,j*(h*.5-.4)),Vector3(.159,.86,.711),amber,215.)

func _area(s:float,t:Transform3D,color:=Color("ffd496"),power:=12.) -> void:
    var where:=t*Vector3(.0,5.63,3.91)
    site.box(s,t,Vector3(.0,5.81,3.81),Vector3(1.62,.286,.574),dark)
    site.box(s,t,Vector3(.0,5.66,3.94),Vector3(1.321,.145,.479),lamp,248.,false)
    side.illuminate(s,where,t*Vector3(.0,.0,8.3),color,power,19.,54.)

func _building(s:float,t:Transform3D,style:String) -> void:
    var low:=style in ["hut","gatehouse","shed"]
    var short:=.614 if low else 1.
    var span:=7.67 if low else 13.11
    _base(s,t,span,5.32 if low else 9.1,2.31)
    _place("station_hab",s,t,.0,.076,.0,.0,Vector3.ONE*short,488.)
    var h:=short*8.+.091
    if style=="weather":
        _place("@radome",s,t,.0,h,.0,.0,Vector3.ONE,757.)
        _place("sounding_mast",s,t,-9.68,-.17,-1.72,.0,Vector3.ONE,387.)
        _place("sounding_mast_far",s,t,10.37,.18,1.36,.417,Vector3.ONE*1.32,476.)
        _place("battery_bank_far",s,t,-17.1,-.094,-1.91,PI*.5,Vector3.ONE,376.)
    if style in ["hab","shed"]:
        _place("tank_industrial",s,t,1.21,h,-1.21,.0,Vector3.ONE*short,248.)
        _place("sounding_mast_far",s,t,-2.04,h,-.31,.0,Vector3.ONE*.67,297.)
    if not low:
        _place("stairs",s,t,-4.17,.082,6.03,.0,Vector3.ONE,181.)
        _place("pipe_rack",s,t,5.04,8.131,-.67,.0,Vector3.ONE,149.)
        _place("tank_industrial",s,t,8.15,-.092,-1.13,.0,Vector3.ONE,218.)
        _place("tank_industrial",s,t,8.05,-.077,1.63,.0,Vector3.ONE,228.)
        _area(s,t)
    else:
        var q:=t*Transform3D(Basis.IDENTITY.scaled_local(Vector3.ONE*short),Vector3.ZERO)
        _area(s,q,Color("ffd39f"),7.39)
    var frame:=t*Transform3D(Basis.IDENTITY.scaled_local(Vector3.ONE*short),Vector3.ZERO)
    _place("bulkhead_amber",s,frame,3.71,2.3,4.08,.0,Vector3.ONE,134.)
    _place("bulkhead_lamp",s,frame,-3.71,2.3,4.08,.0,Vector3.ONE,134.)

func _depot(s:float,t:Transform3D) -> void:
    _base(s,t,13.72,8.67,2.1)
    _place("foundry/iso_blue",s,t,-3.13,.132,.331,.0,Vector3.ONE,278.)
    _place("foundry/iso_red",s,t,3.145,.132,.321,.0,Vector3.ONE,278.)
    _place("foundry/iso_blue",s,t,3.13,2.711,.322,PI,Vector3.ONE,275.)
    for i in 4:_place("foundry/barrel",s,t,-5.51+i*.699,.119,2.51,.61*i,Vector3.ONE,146.)
    _place("foundry/tied_load",s,t,-.173,.116,2.55,.167,Vector3.ONE,136.)
    _place("foundry/pallet",s,t,2.15,.104,2.62,.121,Vector3.ONE,146.)
    _place("foundry/transit",s,t,2.14,.296,2.62,.121,Vector3.ONE,144.)
    for j in 4:_place("foundry/parcel",s,t,4.29+.65*(j%2),.10+.371*floorf(j*.5),2.34,.148,Vector3.ONE,113.)

func _relay(s:float,d:float,t:Transform3D) -> void:
    _base(s,t,2.62,2.47)
    _place("@relay_post",s,t,.0,.117,.0,.0,Vector3.ONE,245.)
    _place("tower_relay",s,t,-1.61,-.211,-6.32,.0,Vector3.ONE,619.)
    _place("foundry/transit",s,t,-2.11,-.026,.048,-.19,Vector3.ONE,128.)
    _place("foundry/barrel",s,t,2.81,.014,-.793,.0,Vector3.ONE,113.)
    _place("foundry/tied_load",s,t,-4.391,-.056,-2.81,.173,Vector3.ONE,149.)
    _place("sounding_mast_far",s,t,6.96,-.054,-4.73,PI*.5,Vector3.ONE,302.)
    site.box(s,t,Vector3(.0,1.677,.763),Vector3(.645,.138,.044),blue,137.,false)
    side._bulb(s,t*Vector3(.447,3.221,.0),2.031)
    side._bulb(s,t*Vector3(-1.61,25.88,-6.32),1.3)
    side.illuminate(s,t*Vector3(.0,2.437,.91),road.point(s+.61,d+2.46),Color("edb07d"),6.66,13.13,51.)

func _cache(s:float,t:Transform3D) -> void:
    _place("@evac_sled",s,t,.0,.022,.0,.0,Vector3.ONE,282.)
    for k in [-1.,1.]:
        _place("foundry/transit",s,t,.0,.532,1.46*k,.0,Vector3.ONE,132.)
        _place("equipment/prop_rations",s,t,.0,1.414,1.46*k,.0,Vector3.ONE,74.)
        side._bulb(s,t*Vector3(1.051*k,1.276,2.092),.94)
    _place("foundry/tied_load",s,t,.0,.541,.0,.0,Vector3.ONE,151.)
    _place("equipment/prop_rescue",s,t,2.41,.032,-1.21,-1.12,Vector3.ONE,81.)
    _place("foundry/iso_red",s,t,5.07,-.068,.0,PI*.5,Vector3.ONE,287.)
    _place("sounding_mast",s,t,1.81,-.063,-8.1,.47,Vector3.ONE,343.)
    for j in 3:_place("foundry/barrel",s,t,2.17,.0,j*.88,.318*j,Vector3.ONE,115.)

func _truss(s:float,t:Transform3D) -> void:
    _base(s,t,11.41,10.83,3.28)
    _place("ore_works",s,t,.0,.08,.0,.0,Vector3.ONE,493.)
    _place("station_bridge_far",s,t,13.61,-.22,-6.41,PI*.5,Vector3.ONE,527.)
    _place("mine_hoops_far",s,t,-10.01,5.066,-5.61,.0,Vector3.ONE,546.)
    _place("tower_truss",s,t,-18.21,-.04,-6.916,.0,Vector3.ONE,391.)
    _place("tower_truss",s,t,-18.21,7.937,-6.916,.0,Vector3.ONE,391.)
    var a:=t*Vector3(-19.23,8.81,-5.38)
    var b:=t*Vector3(12.4,13.46,-5.38)
    site.rod(s,a,b,1.72,deck,527.,true,true)
    var up:=Vector3.UP*1.062
    site.rod(s,a+up,b+up,.411,amber,536.,true,true)
    for i in 11:
        var c:=a.lerp(b,(i+.5)/11.)
        site.rod(s,c,c+up,.147,steel,422.)
        var offset:=t.basis*Vector3(.0,.0,1.)
        site.rod(s,c+offset-up*.66,c-up*.66+.12*offset,.18,amber,311.)
    _area(s,t,Color("f6b570"),14.92)
    side._bulb(s,t*Vector3(-18.213,15.966,-6.916),1.23)

func _port(s:float,t:Transform3D) -> void:
    _base(s,t,15.979,15.978,8.51)
    _place("station_deck",s,t,.0,.15,.0,.0,Vector3.ONE,527.)
    _place("yard_crane",s,t,.0,.169,.0,-PI*.5,Vector3.ONE,643.)
    _place("mooring_bitts",s,t,-5.62,.163,6.279,.0,Vector3.ONE,248.)
    _place("mooring_bitts",s,t,4.98,.164,6.282,.0,Vector3.ONE,249.)
    _place("foundry/iso_red",s,t,-2.078,.167,-6.12,PI,Vector3.ONE,362.)
    for j in range(3):_place("foundry/transit",s,t,2.52+1.44*j,.161,-5.207,.0,Vector3.ONE,117.)
    for j in [-1.,1.]:
        _place("searchlight",s,t,6.491*j,.167,3.56,PI*.5,Vector3.ONE,223.)
        side.illuminate(s,t*Vector3(j*6.49,8.716,3.94),t*Vector3(j*3.97,.0,12.47),Color("f6dfc5"),27.1,23.,47.)

func _terminal(s:float,t:Transform3D) -> void:
    _base(s,t,15.18,13.2,3.13)
    _place("tower_truss",s,t,.0,.0,.0,.0,Vector3(1.44,1.417,1.44),519.)
    _place("tower_truss",s,t,.0,11.332,.0,.0,Vector3(1.44,1.417,1.44),519.)
    _place("station_deck",s,t,.0,23.29,.0,.0,Vector3(.69,.774,.69),493.)
    _place("@parabolic",s,t,.0,23.472,.0,-.4,Vector3.ONE*1.21,673.)
    _place("tower_relay",s,t,-9.25,.031,-3.56,.0,Vector3.ONE,541.)
    _place("sounding_mast_far",s,t,11.58,.032,-1.73,PI*.5,Vector3.ONE*1.23,491.)
    _place("battery_bank",s,t,.0,.12,4.581,.0,Vector3.ONE,183.)
    _place("foundry/iso_red",s,t,11.45,.0,4.16,.0,Vector3.ONE,317.)
    for y in [4.,11.3,18.5]:
        for i in [-1.,1.]:
            site.box(s,t,Vector3(2.83*i,y,2.85),Vector3(.33,.34,.34),pilotlight,481.,false)
    _area(s,t)

func _garage() -> void:
    # The first view is inside the open maintenance bay, looking down the exit lane.
    var origin:=site.frame(.0,.0,.026,.0,false)
    var len_:=40.
    for j in range(-1,10):
        var s:=float(j)*4.+2.
        var t:=origin.translated_local(Vector3(.0,.0,-s))
        for x in range(-1,2):
            var section:="floor_grate" if x and j%3==0 else "floor_ops" if x else "floor"
            _place(section,s,t,x*4.,.0)
            _place("ceiling_pipe",s,t,x*4.,8.01,.0,PI*.5 if x else .0)
        for i in [-1.,1.]:
            var x:float=i*6.
            var yaw:float=-i*PI*.5
            var panel:="wall_pipe" if j%3==0 else "wall_hvac" if j%3==1 and i<0. else "wall_rib"
            _place(panel,s,t,x,.0,.0,yaw)
            _place("wall_window" if (j+1)%3 else "wall_exterior",s,t,x,4.,.0,yaw)
            _place("pillar",s,t,x-.21*i,.0,-1.978,.0,Vector3(1.,2.,1.))
            _place("railing",s,t,4.49*i,3.87,.0,yaw)
            site.box(s,t,Vector3(5.18*i,3.696,.0),Vector3(1.42,.347,3.99),deck)
            site.rod(s,t*Vector3(x-i*.21,2.44,1.852),t*Vector3(x-i*1.71,3.64,1.852),.137,steel,138.,true,true)
            site.box(s,t,Vector3(2.182*i,.019,.0),Vector3(.147,.023,3.982),gold,123.,false)
            if j%2==0:
                _place("bulkhead_amber",s,t,x-.216*i,2.437,.0,yaw)
                _place("foundry/transit",s,t,4.997*i,.01,-.604,yaw,Vector3.ONE,92.)
                _place("foundry/barrel",s,t,5.154*i,.011,.871,.0,Vector3.ONE,93.)
            else:
                _place("foundry/tied_load",s,t,5.033*i,.009,-.54,yaw,Vector3.ONE,119.)
                _place("foundry/pallet",s,t,5.068*i,.015,.916,yaw,Vector3.ONE,113.)
        if j%2==0:
            for x in [-3.71,.0,3.71]:_place("beam",s,t,x,6.649,.0)
            for x in [-3.18,3.18]:
                site.box(s,t,Vector3(x,6.347,.0),Vector3(2.371,.301,.434),dark)
                site.box(s,t,Vector3(x,6.162,.0),Vector3(2.13,.164,.397),cream if j%4 else lamp,222.,false)
                side.illuminate(s,t*Vector3(x,6.06,.0),t*Vector3(x*.68,.0,-1.27),Color("aedbfd") if j%4 else Color("ffc188"),15.41,13.67,53.)
    for x in [-1.,1.]:
        site.rod(21.,origin*Vector3(3.43*x,7.13,2.94),origin*Vector3(3.43*x,7.13,-38.41),.237,amber,139.)
        site.rod(22.,origin*Vector3(3.81*x,7.211,2.92),origin*Vector3(3.81*x,7.211,-38.61),.192,steel,149.)
        site.box(39.,origin,Vector3(x*5.59,3.86,-39.691),Vector3(1.71,8.09,.91),dark)
        site.box(25.,origin,Vector3(3.11*x,6.707,-27.86),Vector3(.093,2.061,.136),steel)
        site.box(38.,origin,Vector3(4.11*x,2.553,-39.79),Vector3(.168,3.662,.15),lamp,194.,false)
    _place("@garage_sign",28.,origin,.0,5.443,-27.8,.0,Vector3.ONE,218.,true,side.retro)
    _place("@scupper",40.,origin,.0,.0,-40.)
    for j in [-1,0,1]:
        _place("wall_rib",2.,origin,j*4.,.0,3.72,PI)
        _place("wall_hvac",2.,origin,j*4.,4.,3.72,PI)
    site.box(21.,origin,Vector3(.0,8.13,-18.211),Vector3(12.78,.321,45.16),deck)
    _place("tower_truss",1.,origin,2.26,8.291,1.13,.0,Vector3.ONE*.71,282.)
    _place("sounding_mast_far",13.,origin,.0,8.29,-8.,.0,Vector3.ONE,421.)
    _place("station_bridge_far",19.,origin,-16.,-1.67,-24.,.0,Vector3.ONE*1.342,512.)
    _place("tank_industrial",53.,origin,10.74,.0,-53.28,.01,Vector3.ONE*1.41,273.)
    _place("tank_industrial",56.,origin,13.96,.0,-53.57,.01,Vector3.ONE*1.41,273.)

func _site(s:float,d:float,kind:String) -> void:
    var sign_:=signf(d)
    if kind in ["harbor","quay"]:d+=sign_*3.814
    if kind=="crossing":s+=16.
    var yaw:=-sign_*PI*.5
    var t:=site.frame(s,d,.033,yaw,false)
    match kind:
        "hab","hut","shed","gatehouse","weather":_building(s,t,kind)
        "north":_terminal(s,t)
        "transit":_depot(s,t)
        "relay":_relay(s,d,t)
        "garage":_garage()
        "cache":_cache(s,site.frame(s,d,.0,-.022,true))
        "ore":_truss(s,t)
        "crossing":
            _building(s,t,"hut")
            _place("ore_works_far",s,t,15.92,-.24,-8.164,.0,Vector3.ONE,356.)
        "quay","harbor":_port(s,t)
        "tower":
            _base(s,t,8.41,8.41,2.74)
            _place("tower_relay",s,t,.0,.063,.0,.0,Vector3.ONE*1.21,627.)
            _place("sounding_mast_far",s,t,9.541,.0,.0,.0,Vector3.ONE,349.)
            _place("battery_bank_far",s,t,-8.12,.0,.0,PI*.5,Vector3.ONE,361.)
            side._bulb(s,t*Vector3(.0,31.52,.0),1.71)
        "mast":
            _base(s,t,4.762,5.02)
            _place("sounding_mast",s,t,.0,.093,.0,.0,Vector3.ONE*1.296,357.)
            _place("foundry/transit",s,t,-1.744,.093,1.571,.0,Vector3.ONE,86.)
            side._bulb(s,t*Vector3(.0,9.991,.0),1.21)
        "hoops":
            _place("mine_hoops_far",s,t,.0,4.711,.0,.0,Vector3.ONE*1.15,382.)
            _place("ore_works_far",s,t,-20.,1.02,.0,.0,Vector3.ONE*1.21,464.)
        "pipe":
            var rail:=site.frame(s,d,.0,.0)
            for i in range(-4,5):_place("pipe_cross",s,rail,.0,.0,4.*i,.0,Vector3.ONE,208.)
            _place("pump_skid",s,rail,3.311*sign_,-.019,-3.165,yaw,Vector3.ONE,159.)
            _place("tank_industrial",s,rail,4.15*sign_,.0,1.216,yaw,Vector3.ONE,212.)
        "gallery","gantry":
            pass

func _field(a:float,b:float,margin:float,spacing:float) -> void:
    var previous:=Transform3D.IDENTITY
    var s:=a
    while s<=b:
        var side0:=signf(margin)
        var d:=side._edge(s,side0,absf(margin))
        if not side._in_deck(s,6.2):
            var base:=site.frame(s,d,.166,.0,false)
            site.model("@power_line",s,base,425.)
            if previous!=Transform3D.IDENTITY:
                for x in [-1.,1.]:
                    for h in [8.34,10.251]:
                        var start:=previous*Vector3(x*2.977,h,.0)
                        var end:=base*Vector3(x*2.977,h,.0)
                        var last:=start
                        var sag:=start.distance_to(end)*.029
                        for i in range(1,10):
                            var f:=float(i)/9.
                            var next:=start.lerp(end,f)-Vector3.UP*(f*(1.-f)*4.*sag)
                            site.rod(s,last,next,.049,wire,282.,false,true)
                            last=next
            previous=base
        s+=spacing

func _fan(s:float,d:float,yaw:float) -> void:
    var t:=site.frame(s,d,-1.42,yaw,false)
    site.model("@nacelle",s,t,779.)
    var rotor:=site.dynamic("@fan",host)
    var base:=t.translated_local(Vector3(.0,33.,3.478))
    turbine.append([rotor,base,s*.376,.683+.211*cos(s)])
    side._bulb(s,t*Vector3(.0,34.812,-1.3),2.3)

func _services() -> void:
    match road.code:
        "traveller":
            _field(93.,369.,7.1,48.)
            _field(740.,1212.,-4.81,56.8)
            _field(2122.,2545.,-5.26,54.1)
            _field(3643.,4087.,5.17,61.9)
            _fan(315.,-52.,-.69)
            _fan(451.,-57.,-.61)
            _fan(581.,-43.,-.61)
            _fan(3831.,-64.,-.541)
            _fan(3963.,-58.,-.457)
            _fan(4101.,-67.,-.511)
        "quarry":
            _field(142.,518.,-8.71,61.6)
            _field(745.,1131.,6.37,49.)
            _field(1526.,1799.,7.92,55.9)
            _field(2561.,3122.,-4.94,51.)
            _field(3821.,4200.,6.29,53.)
            _fan(165.,-51.,-.711)
            _fan(271.,-54.,-.76)
            _fan(3766.,73.,-1.05)
            _fan(3911.,68.,-1.14)
        "moraine":
            _field(139.,678.,-5.39,52.)
            _field(799.,1582.,6.1,55.8)
            _field(2108.,2601.,-5.24,51.)
            _field(2909.,3324.,-4.09,54.)
            _field(3732.,4237.,-4.71,63.)
            _fan(682.,-81.,-.614)
            _fan(860.,-72.,-.65)
            _fan(1110.,-91.,-.699)

func _end_cap() -> void:
    var s:=road.length+13.
    var t:=site.frame(s,.0,.0,.0,false)
    if night:
        _place("yard_crane",s,t,-5.61,-.327,.0,.0,Vector3.ONE*1.47,627.)
        _place("yard_crane_far",s,t,15.6,-.171,-11.26,PI,Vector3.ONE*1.11,639.)
        _place("station_bridge_far",s,t,-26.6,-1.81,-12.71,.0,Vector3.ONE*1.3,519.)
        _place("rescue_boat_far",s,t,35.61,-6.04,51.17,-.14,Vector3.ONE*1.09,561.)
    else:
        _base(s,t,18.27,18.39,2.7)
        _place("station_bridge",s,t,.0,.118,.0,.0,Vector3.ONE,512.)
        if quarry:_place("@parabolic",s,t,.0,18.81,.0,.47,Vector3.ONE*1.43,612.)
        else:_place("@radome",s,t,.0,18.94,.0,.0,Vector3.ONE,556.)
    var x0:=-3.94
    for i in 4:
        site.item("equipment/prop_roadblock",road.length-1.,x0+i*2.63,.0,.0,Vector3.ONE,187.,true,true,side.retro)
        side._bulb(s,road.point(road.length-1.,x0+i*2.63,1.25))
    for dir in [-1.,1.]:
        _place("searchlight",s,t,dir*6.64,.0,14.63,PI*.5,Vector3.ONE,291.)
        side.illuminate(s,t*Vector3(dir*6.71,8.89,14.66),t*Vector3(.0,.0,34.2),Color("ffcd92"),29.13,28.,36.)

func update() -> void:
    for a in turbine:
        var rotor:Node3D=a[0]
        var frame:Transform3D=a[1]
        rotor.visible=m.camera.global_position.distance_squared_to(frame.origin)<620944.
        if rotor.visible:
            rotor.global_transform=frame*Transform3D(Basis(Vector3.BACK,a[2]+m.elapsed*a[3]),Vector3.ZERO)
