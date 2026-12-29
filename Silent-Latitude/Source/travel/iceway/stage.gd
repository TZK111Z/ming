extends Node3D
## Camera and model driver. No input polling, timers or independent game clock.
const Mission=preload("res://travel/iceway/main.gd")
const Snowcat=preload("res://assets/equipment/snowcat.gd")
const Plots=preload("res://travel/iceway/plots.gd")
const Grade=preload("res://travel/iceway/grade.gd")
const Weather=preload("res://travel/iceway/squall.gd")
const Wayside=preload("res://travel/iceway/wayside.gd")
const Yard=preload("res://travel/iceway/yard.gd")
var side:=Wayside.new()
const Works=preload("res://travel/iceway/works.gd")
var works:=Works.new()
var yard:=Yard.new()
var mission:Mission
var cat:=Snowcat.new()
var camera:=Camera3D.new()
var site:=Plots.new()
var surface:=Grade.new()
var sky:=Weather.new()
var eased_yaw:=.0
var eased_cam:=Vector3.ZERO
var snap:=true
var cabin:=true
var eye_fov:=71.
var shake:=.78
var bob:=.78
var safe:=false
var quality:=2
var cursor:=-1
var cost:={}

func build(m:Mission) -> void:
    mission=m
    name="K26"
    var t:=Time.get_ticks_usec()
    add_child(camera)
    camera.current=true
    camera.near=.035
    camera.far=878.
    m.camera=camera
    sky.build(self,m)
    cost["sky"]=(Time.get_ticks_usec()-t)*.001
    t=Time.get_ticks_usec()
    site.open(self,m.route,m.depot)
    surface.build(self,site)
    cost["terrain"]=(Time.get_ticks_usec()-t)*.001
    t=Time.get_ticks_usec()
    side.build(self,m,site,surface)
    yard.build(self,m,site,side)
    works.build(self,m,site,side)
    cost["works"]=(Time.get_ticks_usec()-t)*.001
    t=Time.get_ticks_usec()
    site.finish(m.quality)
    cost["batches"]=(Time.get_ticks_usec()-t)*.001
    t=Time.get_ticks_usec()
    add_child(cat)
    cat.setup()
    yard.attach(cat)
    cost["rig"]=(Time.get_ticks_usec()-t)*.001
    snap_camera()

func snap_camera() -> void:
    snap=true
    cursor=-1

func apply_view() -> void:
    quality=mission.quality
    safe=bool(mission.options.get("photosafe",false))
    eye_fov=clampf(float(mission.options.get("fov",71.)),54.,90.)
    shake=clampf(float(mission.options.get("shake",.78)),.0,1.)
    bob=clampf(float(mission.options.get("bob",.78)),.0,1.)
    site.configure(quality)
    sky.configure()
    side.configure()

func show_frame(dt:float,alpha:float) -> void:
    var m:=mission
    var tr:=m.truck
    var body:=tr.transform_at(alpha,false)
    var frame:=tr.transform_at(alpha,true)
    var motion:=.19 if m.reduced else .49+.51*bob
    frame=body.interpolate_with(frame,motion)
    cat.global_transform=frame
    if cabin!=m.cab:
        snap_camera()
        cabin=m.cab
    var ahead:=minf(.0,m.look.y)
    var pitch:=-.157+.061*m.focus
    var factors:={"engine":true,"cabin":cabin,"hands":true,"legs":true,"view_pitch":pitch,"real_lights":true,
        "lights":m.lights>0,"spot":m.lights==2,"work_lights":m.lights==2,"beacon":not safe and m.lifting>.0 and m.lifting<1.,
        "spot_pitch":-.123+.18*ahead,"spot_yaw":-.2*m.look.x if cabin else -.13*tr.wheel,
        "lamp_gain":.93 if m.id=="moraine" else .81,"reverse":tr.v<-.11,"brake":tr.brake>.18,
        "rear_view":false,"dimmer":.85 if m.id=="moraine" else .98,"steering":-tr.wheel,
        "throttle":absf(tr.throttle),"oil_temp":m.temperature,"fuel":m.fuel,"wipers":.24+.74*m.weather,
        "roughness":(.18+.37*m.route.read(m.route.surface,tr.s)+.26*tr.skid)*bob,
        "reduced":m.reduced,"frost":.18+.61*m.weather,"lod":"near"}
    yard.sample(factors)
    cat.drive(dt,tr.v,-tr.rate,factors)
    yard.update()
    var gaze:=Vector2(lerp_angle(m.previous_look.x,m.look.x,alpha),lerpf(m.previous_look.y,m.look.y,alpha))
    var impact:=m.last_hit*shake*(.13 if m.reduced else 1.)
    if cabin:
        var eye:=cat.camera_anchor().global_transform
        var turn:=Basis(Vector3.UP,-gaze.x)*Basis(Vector3.RIGHT,gaze.y+pitch)
        var offset:=Vector3(.031*tr.lateral,-.014*absf(tr.lateral),.005*tr.acceleration)*motion
        offset+=Vector3(.0038*sin(31.*m.elapsed),-.0097*sin(42.*m.elapsed),.021*cos(21.*m.elapsed))*impact
        eye.origin+=eye.basis*offset
        eye.basis=eye.basis*Basis(Vector3.RIGHT,-pitch)*turn*Basis(Vector3.BACK,-.016*tr.lateral*motion)
        camera.global_transform=eye.orthonormalized()
        camera.fov=lerpf(eye_fov,maxf(36.,eye_fov*.684),m.focus)
    else:
        _chase(body,gaze,impact,dt,alpha)
    side.update()
    works.update()
    sky.update(tr.s,camera.global_position)
    surface.animate(body,m.weather,m.elapsed)
    snap=false

func _chase(body:Transform3D,gaze:Vector2,impact:float,dt:float,alpha:float) -> void:
    var m:=mission
    var tr:=m.truck
    var s:=lerpf(tr.prev_s,tr.s,alpha)
    var yaw:=lerp_angle(tr.prev_yaw,tr.yaw,alpha)
    eased_yaw=yaw if snap else lerp_angle(eased_yaw,yaw,1.-exp(-dt*(8. if m.reduced else 5.71)))
    var orientation:=Basis(Vector3.UP,-eased_yaw-gaze.x)
    var elevation:=.31-gaze.y
    var length:=7.48+absf(tr.v)*.087
    var offset:=orientation*Vector3(.0,sin(elevation),cos(elevation))*length
    var aim:=body.origin+Vector3.UP*1.27
    var source:=aim+offset
    var h:=tr.s+offset.dot(m.route.forward(s))
    source.y=maxf(source.y,m.route.centre(h).y+1.64)
    var roof:=.0
    if m.id=="traveller":roof=1.-smoothstep(39.,49.,s)
    if m.id=="moraine":roof=smoothstep(1825.,1843.,s)*(1.-smoothstep(2062.,2076.,s))
    if roof>.0:source.y=minf(source.y,aim.y+lerpf(12.,3.06,roof))
    if snap:eased_cam=source
    else:eased_cam=eased_cam.lerp(source,1.-exp(-dt*15.18))
    var target:=aim-orientation.z*1.77
    var origin:=eased_cam+Vector3.UP*(.069*impact*sin(m.elapsed*21.))
    camera.global_transform=Transform3D(Basis.looking_at(target-origin,Vector3.UP),origin)
    camera.fov=lerpf(clampf(eye_fov*.84,49.,68.),44.,m.focus)
