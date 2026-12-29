extends "res://travel/voyage.gd"
## K-26. Rendering is allocated only for a visible mission. The same 60 Hz survey,
## contact and objective logic runs in the campaign and the isolated driver tests.
const Survey=preload("res://travel/iceway/survey.gd")
const Carrier=preload("res://travel/iceway/carrier.gd")
const SAVE_VERSION:=1
const WINCH_S:=2.36

var route:=Survey.new()
var truck:=Carrier.new()
var job:=0
var target:Dictionary
var in_range:=false
var can_use:=false
var missed:=false
var cab:=true
var lights:=1
var look:=Vector2.ZERO
var previous_look:=Vector2.ZERO
var look_wait:=0.
var focus:=0.
var weather:=0.
var scan:=0.
var sweep:=0.
var gate:=.0
var siding:=.0
var lifting:=.0
var contact_cd:=.0
var holdoff:=.0
var last_hit:=.0
var warning:=""
var nearest:=.0
var fuel:=.97
var temperature:=52.
var checkpoints:=0
var reset_count:=0
var beat_state:={}
var supply_pose:=Transform3D.IDENTITY
var stage:Node3D

func build() -> void:
    route.setup(id)
    truck.setup(route,gear.difficulty)
    truck.loaded=(id=="moraine")
    truck.assist=bool(options.get("assist",true))
    fuel=.92 if id=="traveller" else .81 if id=="quarry" else .67
    lights=2 if id=="moraine" else 1
    cab=true
    _set_task()
    _observe()
    if visual:
        stage=(load("res://travel/iceway/stage.gd") as GDScript).new()
        add_child(stage)
        stage.call("build",self)

func set_view() -> void:
    truck.assist=bool(options.get("assist",true))
    if stage:
        stage.call("apply_view")

func render(dt:float,alpha:float) -> void:
    if stage:
        stage.call("show_frame",dt,clampf(alpha,0.,1.))

func passage() -> Array:
    var entries:=[]
    for i in range(job+1):
        var mark:Dictionary=route.waypoints[i]
        entries.append([mark.title,mark.detail])
    return entries

func _set_task() -> void:
    target=route.waypoints[job]
    task(job+1,route.waypoints.size(),target.title,target.detail,route.point(target.s,target.d,1.1))

func _sound(key:String) -> void:
    post(["sound","k26_"+key])

func _beat(key:String) -> void:
    if beat_state.has(key):return
    beat_state[key]=true
    post(["beat","k26_"+key])

func _controls(c:Inputs.Command,dt:float) -> void:
    if c.tap(Inputs.BASH):
        cab=not cab
        look=Vector2.ZERO
        previous_look=look
        focus=0.
        look_wait=.0
        _sound("view")
    if c.tap(Inputs.LIGHT):
        lights=(lights+1)%3
        toast(["关闭车灯","近光灯","远光灯及顶灯"][lights],1.62)
        _sound("switch")
    if c.tap(Inputs.SCAN):
        guide_for=8.41
        scan=4.42
        _sound("locator")
        toast("导标定位   /   "+target.title,2.05)
    if c.tap(Inputs.LOAD):
        recover(false)
    previous_look=look
    look_wait=maxf(0.,look_wait-dt)
    if c.look.length_squared()>.00000011:
        var factor:=1.-.47*focus
        look.x=wrapf(look.x+c.look.x*factor,-PI,PI)
        if cab:look.x=clampf(look.x,-1.96,1.96)
        look.y=clampf(look.y+c.look.y*factor,-.716 if cab else -.974,.85 if cab else .183)
        look_wait=1.28
    if look_wait<=.0 and not c.down(Inputs.AIM) and absf(truck.v)>1.2:
        look=look.lerp(Vector2.ZERO,1.-exp(-dt*4.15))
    focus=move_toward(focus,1. if c.down(Inputs.AIM) else .0,dt*4.7)

func recover(disabled:bool) -> void:
    var loc:=minf(truck.s,target.s+1.4)
    if target.kind=="load" and truck.s>target.s-5.5:loc=target.s-20.1
    truck.reset_near(loc)
    if disabled:integrity=63.
    reset_count+=1
    look=Vector2.ZERO
    previous_look=look
    contact_cd=.89
    holdoff=.0
    guide_for=5.64
    weather=route.weather(truck.s,elapsed)
    _sound("recover")
    toast("应急检修完成，车辆已回到路心" if disabled else "履带已回正",2.16)
    if stage:stage.call("snap_camera")

func _contact(dt:float) -> void:
    last_hit=maxf(.0,last_hit-dt*1.81)
    if truck.impact<1.9 or contact_cd>.0:return
    contact_cd=.819
    var amount:=clampf(truck.impact-1.76,.0,16.)
    var loss:float=(1.4*amount+.049*amount*amount)*[.53,1.,1.32][gear.difficulty]
    if truck.hit_name=="bank":loss*=.72
    integrity=maxf(0.,integrity-loss)
    last_hit=clampf(amount*.091,.2,1.)
    _sound("impact")
    if integrity<=.0:
        recover(true)
    elif loss>5.:
        toast("履带受撞击   −%d"%ceili(loss),1.71,true)

func _event() -> void:
    var code:String=target.event
    _beat(code)
    _sound("marker" if target.kind=="pass" else "latch")
    match target.kind:
        "relay":
            scan=3.18
            toast("收到导标，东侧便桥可通行",2.81)
        "cache":
            toast("救援物资编号已登记",2.86)
        "load":
            truck.loaded=true
            lifting=0.
            supply_pose=truck.transform_at(1.,false)
            _sound("winch")
            toast("尾绞盘已挂接，沿吊装线驶出",2.71)
        "gate":
            truck.gate_open=true
            _sound("gate")
            toast("横闸已解锁",2.04)
        "crossing":
            truck.siding_clear=true
            _sound("shunt")
            toast("道口已放行",2.23)
        "finish":
            truck.v=.0
            truck.freeze()
            distance=maxf(distance,.0)
            complete()
            return
    job+=1
    checkpoints+=1
    _set_task()
    checkpoint("K-26  /  "+str(target.title))

func _mission(dt:float,c:Inputs.Command) -> void:
    gate=move_toward(gate,1. if truck.gate_open else .0,dt*.96)
    siding=move_toward(siding,1. if truck.siding_clear else .0,dt*.55)
    if truck.loaded: lifting=move_toward(lifting,1.,dt/WINCH_S) if id=="quarry" else 1.
    _observe()
    var kind_:String=target.kind
    var drive_through:bool=kind_=="pass" and truck.s>=target.s
    if drive_through or (c.tap(Inputs.INTERACT) and can_use):
        _event()
        if not finished:_observe()
        return
    if missed and holdoff<=.0:
        toast("已经过目标，倒车或回正返回",3.95,true)
        holdoff=11.86
    elif c.tap(Inputs.INTERACT) and in_range and not can_use:
        if absf(truck.v)>1.5:
            toast("请在标记区停稳",1.74)
        elif kind_=="load":
            toast("车尾对向卷盘，留出数米空间",2.36)

func _observe() -> void:
    weather=route.weather(truck.s,elapsed)
    nearest=target.s-truck.s
    var delta:float=absf(truck.d-target.d)
    var kind_:String=target.kind
    var width_:float=5.72
    var radius:float=13.2
    var stop_speed:float=1.83
    match kind_:
        "pass":width_=24.;radius=4.
        "gate","crossing":radius=14.2;stop_speed=3.25
        "load":width_=6.21;radius=11.
        "finish":width_=7.61;radius=15.28;stop_speed=1.36
    in_range=absf(nearest)<=radius and delta<width_ and kind_!="pass"
    can_use=in_range and absf(truck.v)<=stop_speed
    var align_ok:=true
    if kind_=="load":
        var q:=truck.transform_at(1.,false).affine_inverse()*route.point(route.drum_s,route.drum_d,.15)
        align_ok=absf(q.x)<6.78 and q.z>=3.48 and q.z<12.03
        can_use=can_use and align_ok
    missed=nearest<-radius and kind_!="pass"
    if kind_=="load" and nearest<-4.58:missed=true
    range_m=sqrt(nearest*nearest+delta*delta)
    marker=route.point(target.s,target.d,1.24)
    interaction=target.button if can_use else ""
    if missed:
        warning="返回上一个目标"
    elif kind_=="load" and absf(nearest)<18. and not align_ok:
        warning="从左侧经过卷盘，将车尾对准吊点"
    elif in_range and absf(truck.v)>stop_speed:
        warning="刹车，停稳操作"
    elif kind_!="pass" and nearest<52. and nearest>radius:
        warning="前方停车区"
    else:
        warning=route.danger(truck.s)
    symbols.clear()
    if not can_use and absf(nearest)<74. and (kind_=="load" or kind_=="cache" or kind_=="gate" or kind_=="crossing"):
        if kind_=="load":
            signal_point("供电卷盘",route.point(route.drum_s,route.drum_d,1.68),1)
        else:signal_point("操作区",route.point(target.s,target.d,1.82),3)
    if scan>.0:
        for k in range(1,5):
            var at:=truck.s+21.*k
            if at<route.length-1. and at<target.s-8.:
                signal_point("·",route.point(at,route.guide(at),.42),3)
    hints=[[Inputs.JUMP,"刹车"],[Inputs.BASH,"切换视角"],[Inputs.LIGHT,"车灯"],[Inputs.SCAN,"导标"],[Inputs.LOAD,"回正"]]
    if missed:hints[4][1]="回到目标前"
    speed=truck.v
    sound_state={"drive":clampf(.157+.843*truck.power,.0,1.),"rush":clampf(.54*absf(speed)/Carrier.TOP+.49*weather,.0,1.),"strain":clampf(truck.skid+.81*truck.effort,.0,1.)}

func simulate(dt:float,c:Inputs.Command) -> void:
    contact_cd=maxf(.0,contact_cd-dt)
    holdoff=maxf(.0,holdoff-dt)
    scan=maxf(.0,scan-dt)
    _controls(c,dt)
    truck.difficulty=gear.difficulty
    truck.advance(dt,c.axes,c.down(Inputs.JUMP),weather,elapsed)
    distance+=truck.travelled
    _contact(dt)
    _mission(dt,c)
    if truck.prev_s<68. and truck.s>=68.:_beat(id+"_depart")
    if weather>.69 and not beat_state.has(id+"_squall"):_beat(id+"_squall")
    var phase_before:=sweep
    sweep=fposmod(sweep+dt*(.176+weather*.496),1.)
    if phase_before>.95 and sweep<.05 and weather>.62 and cab:_sound("wiper")
    temperature=lerpf(temperature,67.+truck.power*17.+float(truck.loaded)*4.,1.-exp(-dt*.052))
    fuel=maxf(.16,fuel-dt*(.00012+.00049*truck.power))

func safe() -> bool:
    return not finished

func serialize() -> Dictionary:
    var origin:=supply_pose.origin
    var e:=supply_pose.basis.get_euler()
    return {"version":SAVE_VERSION,"carrier":truck.state(),"job":job,"integrity":integrity,
        "cab":cab,"lights":lights,"look":[look.x,look.y,look_wait,focus],
        "cargo":truck.loaded,"loading":[origin.x,origin.y,origin.z,e.x,e.y,e.z,lifting],
        "gate":gate,"siding":siding,"opened":truck.gate_open,"clear":truck.siding_clear,
        "systems":[fuel,temperature,scan,sweep,contact_cd,holdoff,last_hit,weather],
        "checkpoints":checkpoints,"resets":reset_count,"beats":beat_state.duplicate()}

func restore(data:Dictionary) -> void:
    if int(data.get("version",0))!=SAVE_VERSION:return
    job=clampi(int(data.job),0,route.waypoints.size()-1)
    integrity=float(data.integrity)
    cab=bool(data.cab)
    lights=int(data.lights)
    look=Vector2(data.look[0],data.look[1])
    previous_look=look
    look_wait=float(data.look[2])
    focus=float(data.look[3])
    truck.loaded=bool(data.cargo)
    truck.gate_open=bool(data.opened)
    truck.siding_clear=bool(data.clear)
    truck.restore(data.carrier)
    var q:Array=data.loading
    supply_pose=Transform3D(Basis.from_euler(Vector3(q[3],q[4],q[5])),Vector3(q[0],q[1],q[2]))
    lifting=float(q[6])
    gate=float(data.gate)
    siding=float(data.siding)
    var a:Array=data.systems
    fuel=float(a[0])
    temperature=float(a[1])
    scan=float(a[2])
    sweep=float(a[3])
    contact_cd=float(a[4])
    holdoff=float(a[5])
    last_hit=float(a[6])
    weather=float(a[7])
    checkpoints=int(data.checkpoints)
    reset_count=int(data.resets)
    beat_state=data.beats.duplicate()
    _set_task()
    _observe()
    if stage:stage.call("snap_camera")
