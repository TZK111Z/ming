extends RefCounted
## Movable site equipment. Loading and shunting sample saved simulation progress.
## No animation advances while the level is paused and no scene-only completion
## callback is needed by the route simulation.
const Mission=preload("res://travel/iceway/main.gd")
const Snowcat=preload("res://assets/equipment/snowcat.gd")
const Survey=preload("res://travel/iceway/survey.gd")
const Plots=preload("res://travel/iceway/plots.gd")
const Wayside=preload("res://travel/iceway/wayside.gd")
var m:Mission
var road:Survey
var site:Plots
var side:Wayside
var host:Node3D
var rig:Snowcat
var goods:Node3D
var pulley:Node3D
var gate:Node3D
var hinge:=Transform3D.IDENTITY
var shunt:Node3D
var rails:=Transform3D.IDENTITY
var guide:Node3D
var cables:Array[MeshInstance3D]=[]
var lines:Array[MeshInstance3D]=[]
var route_lamps:=[]
var fleet:=[]
var pickup:=Transform3D.IDENTITY
var drum_pose:=Transform3D.IDENTITY
var carriage:=Transform3D.IDENTITY
var red:StandardMaterial3D
var green:StandardMaterial3D
var white:StandardMaterial3D
var black:StandardMaterial3D
var copper:StandardMaterial3D
var fixed:StandardMaterial3D
var steel:StandardMaterial3D
var safety:StandardMaterial3D

func build(root:Node3D,mission:Mission,plots:Plots,fittings:Wayside) -> void:
    host=root
    m=mission
    road=m.route
    site=plots
    side=fittings
    red=side.red
    green=site.paint("signal green",Color("6bf2ae"),.06,.29,2.361)
    white=side.white
    black=side.dark
    copper=side.amber
    fixed=side.shell
    steel=side.steel
    safety=site.paint("towing amber",Color("eb982c"),.23,.661)
    if road.code=="quarry":_gantry()
    if road.code=="moraine":
        _gate()
        _crossing()
    _signals()

func attach(cat:Snowcat) -> void:
    rig=cat
    if m.id=="moraine":
        goods=site.dynamic("foundry/tied_load",rig.anchor("cargo"))
        goods.scale=Vector3.ONE*.914
    if goods:
        for j in 6:lines.append(_link(.052,safety,true))

func _link(d:float,mat:Material,flat:=false) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.mesh=site.unit(mat,not flat)
    node.set_meta("thick",d)
    node.set_meta("flat",flat)
    node.visible=false
    host.add_child(node)
    return node

func _pull(node:MeshInstance3D,a:Vector3,b:Vector3,along:=Vector3.FORWARD) -> void:
    var distance:=a.distance_to(b)
    node.visible=distance>.002
    if not node.visible:return
    var d:float=node.get_meta("thick")
    var span:=(b-a)/distance
    var x:=span.cross(along)
    if x.length_squared()<.00001:x=span.cross(Vector3.RIGHT)
    x=x.normalized()
    var z:=x.cross(span)
    var width:=.008 if node.get_meta("flat") else d
    var depth:=d if node.get_meta("flat") else d
    node.global_transform=Transform3D(Basis(x*width,span*distance,z*depth),(a+b)*.5)

func _beacon(where:Transform3D,kind:String) -> void:
    var anchor:=Node3D.new()
    host.add_child(anchor)
    anchor.global_transform=where
    var lamps:=[]
    for j in 2:
        var node:=MeshInstance3D.new()
        node.mesh=SphereMesh.new()
        anchor.add_child(node)
        node.position=Vector3(.0,.163-.326*j,.0)
        node.scale=Vector3(.224,.224,.10)
        node.material_override=red if j==0 else green
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        lamps.append(node)
    route_lamps.append([kind,lamps])

func _signals() -> void:
    for a in road.waypoints:
        if a.kind=="pass":continue
        var s:float=a.s
        var dx:float=-1. if a.kind in ["relay","crossing"] else 1.
        var d:float=a.d
        if a.kind in ["relay","gate","cache","crossing"]:
            d=road.band(s,d)[int(dx>.0)]+dx*.92
        else:d=road.margins(s).y+.83
        var t:=site.frame(s+5.65,d,.0,-dx*.067,false)
        site.model("@way_signal",s,t,196.)
        _beacon(t.translated_local(Vector3(.0,2.33,.232)),a.event)
        side.illuminate(s,t*Vector3(.0,2.713,.537),road.point(s,a.d),Color("ffd486"),5.91,14.91,42.)
        side._reserve(s+5.65,d,4.)

func _gate() -> void:
    var s:=road.gate_s
    var d:=road.gate_d
    var p:=site.frame(s+.24,d-4.78,.0,.0,false)
    site.model("@portal_drive",s,p,318.)
    gate=site.dynamic("@portal_boom",host)
    hinge=p.translated_local(Vector3(.0,1.31,.56))
    gate.global_transform=hinge
    var far:=site.frame(s,d+4.91)
    site.box(s,far,Vector3(.0,.634,.0),Vector3(.348,1.34,.354),copper)
    site.box(s,far,Vector3(.0,.749,.0),Vector3(.376,.536,.392),black)
    site.box(s,far,Vector3(.0,1.37,.0),Vector3(.312,.115,.382),steel)
    for j in 2:
        var x:=1. if j else -1.
        var base:=site.frame(s,d+5.231*x)
        site.box(s,base,Vector3(.0,.338,.0),Vector3(1.043,.606,2.531),fixed)
        for z in [-1.,1.]:
            site.box(s,base,Vector3(.0,.431,1.219*z),Vector3(.915,.198,.129),white)
        side.illuminate(s,base*Vector3(2.*x,4.7,.5),base*Vector3(-x*2.7,.0,2.81),Color("ffc592"),13.86,21.,48.)

func _crossing() -> void:
    var s:=2856.
    rails=site.frame(s,.0,.0,.0,false)
    for x in range(-20,32):
        var pos:=Vector3(float(x),-.154,.0)
        site.box(s,rails,pos,Vector3(.326,.256,2.322),fixed,257.)
    for z in [-1.,1.]:
        site.box(s,rails,Vector3(6.,-.025,.68*z),Vector3(52.,.079,.119),steel,249.)
        site.box(s,rails,Vector3(6.,.019,.68*z),Vector3(52.,.041,.067),white,249.)
    for i in [-1.,1.]:
        var t:=rails.translated_local(Vector3(8.66*i,.0,3.9))
        site.box(s,t,Vector3(.0,2.,.0),Vector3(.144,4.06,.144),steel)
        for a in [-1.,1.]:
            site.box(s,t,Vector3(.0,3.353,.19),Vector3(2.246,.247,.076),white,268.,true,Basis(Vector3.BACK,.61*a))
            site.box(s,t,Vector3(.0,3.353,.24),Vector3(1.692,.131,.061),copper,268.,true,Basis(Vector3.BACK,.61*a))
        site.box(s,t,Vector3(.0,1.8,.0),Vector3(.516,.884,.642),fixed)
        _beacon(t.translated_local(Vector3(.0,1.8,.337)),"clear_wagon")
    shunt=Node3D.new()
    host.add_child(shunt)
    for i in [-1.,1.]:
        var skip:=site.dynamic("@pit_wagon",shunt)
        skip.position.x=3.56*i
        skip.scale.x=.968
        fleet.append(skip)
    shunt.global_transform=rails.translated_local(Vector3(.0,.059,.0))

func _gantry() -> void:
    pickup=site.frame(road.drum_s,road.drum_d,.013)
    goods=site.dynamic("equipment/prop_powerdrum",host)
    goods.global_transform=pickup
    var s:=road.loading_s-4.41
    var structure:=site.frame(s,.0,.0,.0,false)
    site.model("@cantilever",s,structure,498.)
    carriage=structure.translated_local(Vector3(.0,7.421,.0))
    pulley=site.dynamic("@heavy_hook",host)
    pulley.global_transform=carriage.translated_local(Vector3(road.drum_d,.0,.0))
    guide=Node3D.new()
    host.add_child(guide)
    for i in 2:cables.append(_link(.042,steel))
    for i in 4:cables.append(_link(.036,copper))
    var beam:=MeshInstance3D.new()
    guide.add_child(beam)
    beam.mesh=site.unit(safety)
    beam.scale=Vector3(1.111,.152,.238)
    for x in [-2.881,5.801]:
        side.illuminate(s,structure*Vector3(x,7.136,.0),structure*Vector3(x*.68,.0,-2.1),Color("ffdfba"),18.32,21.4,43.)
    for j in range(-7,8,2):
        site.box(s,structure,Vector3(6.986,.006,j*1.317),Vector3(.145,.018,1.64),side.gold)
    for j in range(4):
        for x in [-10.91,13.65]:
            site.box(s,structure,Vector3(x,.338,2.91-1.832*j),Vector3(.826,.674,1.737),copper)
            site.box(s,structure,Vector3(x,.432,2.91-1.832*j),Vector3(.835,.301,1.742),black)

func _payload(t:float,deck:Transform3D) -> Transform3D:
    if not m.truck.loaded:return pickup
    if t>=1.:return deck
    var x:=smoothstep(.164,.84,t)
    var y:=smoothstep(.052,.476,t)
    var settle:=smoothstep(.68,.982,t)
    var carried:=m.supply_pose
    var bed:=carried*Vector3(.0,1.1185,1.571)
    var aim:=pickup.interpolate_with(deck,x)
    var mid:=pickup.origin.lerp(bed,x)
    aim.origin=mid.lerp(deck.origin,smoothstep(.29,.92,t))
    aim.origin.y=lerpf(pickup.origin.y,maxf(deck.origin.y,bed.y)+.729,y)
    aim.origin.y=lerpf(aim.origin.y,deck.origin.y,settle)
    aim.basis=aim.basis*Basis(Vector3.BACK,.033*sin(t*TAU)*sin(t*PI))
    return aim

func _sling(t:float,drum:Transform3D) -> void:
    if not m.truck.loaded:t=.0
    var release:=smoothstep(.82,1.,t)
    var carrier:=carriage.affine_inverse()*drum.origin
    var run:=clampf(carrier.x,-9.11,11.8)
    var ready:=carriage.translated_local(Vector3(run,.0,.0))
    if t>=1.:
        var anchored_d:=(carriage.affine_inverse()*m.supply_pose.origin).x
        ready=carriage.translated_local(Vector3(clampf(anchored_d,-9.11,11.8),.0,.0))
    pulley.global_transform=ready
    var spread:=drum.translated_local(Vector3(.0,1.531,.0))
    var clear:=ready.translated_local(Vector3(.0,-1.725,.0))
    spread=spread.interpolate_with(clear,release)
    guide.global_transform=spread
    for j in 2:
        var sign_:=-1. if j==0 else 1.
        var x:=sign_*.418
        _pull(cables[j],ready*Vector3(x,-.645,.14),spread*Vector3(x,.065,.0))
        for z in 2:
            var pivot:=spread*Vector3(sign_*.503,-.071,.0)
            var catch:=drum*Vector3(sign_*.501,.15,.232 if z==0 else -.232)
            var lifted:=pivot+spread.basis*Vector3(.0,-1.38,.164 if z==0 else -.164)
            _pull(cables[2+j*2+z],pivot,catch.lerp(lifted,release))

func sample(factors:Dictionary) -> void:
    if road.code!="quarry":return
    var t:=m.lifting
    var deck:=rig.anchor("cargo")
    var hull:=deck.get_parent() as Node3D
    drum_pose=_payload(t,deck.global_transform)
    if not m.truck.loaded or t>=1.:return
    var start:=hull.global_transform*Vector3(.013,.649,2.477)
    var stop:=drum_pose*Vector3(.0,.141,-.53)
    var end:=start.lerp(stop,smoothstep(.0,.128,t)*(1.-smoothstep(.465,.689,t)))
    factors["tailgate"]=smoothstep(.12,.43,t)*(1.-smoothstep(.78,.997,t))
    factors["hook_open"]=1.-smoothstep(.0,.14,t)
    if t<.689:
        factors["winch_target"]=hull.to_local(end)
        factors["winch_slack"]=.079+.184*sin(PI*clampf(t*7.,.0,1.))

func update() -> void:
    if gate:
        gate.global_transform=hinge*Transform3D(Basis(Vector3.BACK,1.472*smoothstep(.0,1.,m.gate)),Vector3.ZERO)
        gate.visible=absf(m.truck.s-road.gate_s)<301.
    if shunt:
        shunt.global_transform=rails.translated_local(Vector3(17.94*smoothstep(.0,1.,m.siding),.059,.0))
        shunt.visible=absf(m.truck.s-2856.)<313.
    for flag in route_lamps:
        var complete:=m.beat_state.has(flag[0])
        flag[1][0].visible=not complete
        flag[1][1].visible=complete
    if not goods:return
    var deck:=rig.anchor("cargo").global_transform
    if road.code=="quarry":
        drum_pose=_payload(m.lifting,deck)
        goods.global_transform=drum_pose
        goods.visible=m.truck.loaded or absf(m.truck.s-road.drum_s)<184.
        _sling(m.lifting,drum_pose)
    var height:=1.062 if road.code=="quarry" else 1.229
    var radius:=.551 if road.code=="quarry" else .589
    var fraction:=smoothstep(.89,1.,m.lifting) if road.code=="quarry" else 1.
    if fraction<.011:
        for node in lines:node.visible=false
        return
    for i in 2:
        var z:=-.318 if i==0 else .318
        var path:=[Vector3(-.743,.0,z),Vector3(-radius,height,z),Vector3(radius,height,z),Vector3(.743,.0,z)]
        for j in 3:
            var a:Vector3=deck*path[j]
            var b:Vector3=deck*path[j+1]
            _pull(lines[i*3+j],a,a.lerp(b,fraction),deck.basis.z)
