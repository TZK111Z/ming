extends RefCounted
## Tracked-vehicle dynamics. The centre is expressed in survey coordinates s,d.
## Linear and lateral velocities remain in the vehicle frame. Heading is absolute.
## The Frenet Jacobian accounts for the different lengths of inside and outside lines.
const Survey=preload("res://travel/iceway/survey.gd")
const HALF_WIDTH:=1.172
const HALF_LENGTH:=2.31
const GRAVITY:=9.81
const TOP:=15.92
const REVERSE:=5.32
const BASE_MASS:=1.
const PAYLOAD:=.224
const ANGULAR_DRAG:=8.8

var road:Survey
var s:=0.
var d:=0.
var yaw:=0.
var v:=0.
var side:=0.
var rate:=0.
var throttle:=0.
var brake:=0.
var wheel:=0.
var acceleration:=0.
var grip:=1.
var ice:=0.
var wind:=0.
var bump:=0.
var skid:=0.
var lateral:=0.
var effort:=0.
var power:=0.
var prev_s:=.0
var prev_d:=.0
var prev_yaw:=.0
var difficulty:=1
var assist:=true
var loaded:=false
var gate_open:=false
var siding_clear:=false
var impact:=0.
var hit_name:=""
var travelled:=0.
var roll:=.0
var pitch:=.0
var prev_roll:=.0
var prev_pitch:=.0
var edge_contact:=false

func setup(track:Survey, difficulty_:int) -> void:
    road=track
    difficulty=difficulty_
    park(Survey.START)

func park(at:float) -> void:
    s=clampf(at,Survey.START,road.length-9.)
    d=road.guide(s)
    yaw=road.read(road.heading,s)
    v=0.
    side=.0
    rate=.0
    throttle=.0
    brake=.0
    wheel=.0
    acceleration=.0
    grip=1.
    ice=road.read(road.glaze,s)
    wind=.0
    bump=.0
    skid=.0
    effort=.0
    power=.0
    impact=.0
    lateral=.0
    roll=.0
    pitch=.0
    freeze()

func freeze() -> void:
    prev_s=s
    prev_d=d
    prev_yaw=yaw
    prev_roll=roll
    prev_pitch=pitch

func physical_width(relative_yaw:float) -> float:
    return absf(cos(relative_yaw))*HALF_WIDTH + absf(sin(relative_yaw))*HALF_LENGTH

func locked(type:String) -> bool:
    match type:
        "drum":return not loaded
        "gate":return not gate_open
        "crossing":return not siding_clear
    return true

func blocked(at:float,lane:float) -> bool:
    for item in road.obstacles:
        if absf(item.s-at)<item.depth+3.1 and absf(item.d-lane)<item.half+1.61 and locked(item.type):
            return true
    return false

func reset_near(limit:float) -> void:
    var at:=clampf(minf(s,limit)-5.67,Survey.START,road.length-15.)
    while at>Survey.START and blocked(at,road.guide(at)):
        at=maxf(Survey.START,at-3.18)
    park(at)

func advance(dt:float, axes:Vector2, holding:bool, gale:float, seconds:float) -> void:
    freeze()
    impact=.0
    edge_contact=false
    hit_name=""
    var f:=clampf(axes.y,-1.,1.)
    var turn:=clampf(axes.x,-1.,1.)
    var opposite:=f*v<-.085
    var pedal:=1. if holding else minf(1.,absf(f)*1.31) if opposite else 0.
    throttle=move_toward(throttle,.0 if holding or opposite else f,dt*(4.41 if absf(f)>.01 else 8.61))
    brake=move_toward(brake,pedal,dt*(8.74 if pedal>.0 else 12.34))
    var wheel_dt:=3.26 if absf(turn)>.01 else 5.72
    wheel=move_toward(wheel,turn,dt*wheel_dt)
    var tangent:=road.read(road.heading,s)
    var relative:=wrapf(yaw-tangent,-PI,PI)
    var a:=absf(v)
    var mass:=BASE_MASS+PAYLOAD if loaded else BASE_MASS
    var w:=road.band(s,d)
    var edge:=maxf(w.x-d,d-w.y)
    var packed:=smoothstep(-1.31,.82,edge)
    edge_contact=packed>.62
    var grade:=road.read(road.tier,s)*cos(relative)+road.read(road.bank,s)*sin(relative)
    var gravel:=road.read(road.surface,s)
    ice=road.read(road.glaze,s)
    var soft:=.78 if difficulty==0 else 1.05 if difficulty==2 else 1.
    grip=clampf(1.-soft*(.40*ice+.146*gravel+.37*packed),.41,1.)
    var cornering:=absf(wheel)*smoothstep(4.,16.,a)
    # A torque-limited diesel drive. Peak power flattens out near 57 km/h.
    var top:=(TOP-1.17*float(loaded)) if throttle>=0. else REVERSE
    var speed_fraction:=minf(a/top,1.)
    var engine:=throttle*(3.81 if throttle>=0. else 2.93)*(1.-.35*speed_fraction)*grip/mass
    if a>=top-.21 and engine*v>0.:engine*=1.-smoothstep(top-.21,top,a)
    var drag:=.284+.00391*a*a+.326*gravel+packed*(1.25+.36*a)+.67*cornering
    if absf(f)<.016:drag+=.65
    var decel:=drag + brake*(8.21 if holding else 7.16)*sqrt(grip)/sqrt(mass)
    var prev_v:=v
    if absf(v)<.13 and absf(throttle)<.052:
        v=.0
    else:
        v+=dt*(engine-GRAVITY*grade)
        v=move_toward(v,0.,dt*decel)
    v=clampf(v,-REVERSE,TOP)
    if v*prev_v<0. and brake>.016:v=.0
    acceleration=lerpf(acceleration,(v-prev_v)/dt,1.-exp(-11.*dt))
    var reduced_mass:=1./sqrt(mass)
    var yaw_limit:=(1.47/(1.+a*.097))*reduced_mass
    # Skid steering permits stationary turns and does not invert when reversing.
    var target:=wheel*yaw_limit*(.716+.284*grip)
    if holding:target*=.67
    if assist and absf(turn)<.032 and absf(wheel)<.31 and v>1.4:
        # Damp small deviations on straights. The driver chooses every branch.
        var nudge:=wrapf(road.read(road.heading,s+minf(8.,v*.39))-yaw,-PI,PI)
        var scale:=.81 if difficulty==0 else .426 if difficulty==1 else .18
        target+=clampf(nudge*1.56,-.24,.24)*scale*(1.-smoothstep(.11,.43,absf(nudge)))
    rate=lerpf(rate,target,1.-exp(-ANGULAR_DRAG*dt*(.62+.38*grip)))
    yaw=wrapf(yaw+rate*dt,-PI,PI)
    var local_angle:=relative+rate*dt*.5
    wind=gale*gale*(1.368*sin(.294*seconds+s*.009)+.876*sin(.87*seconds+.0217*s)+.694*cos(.438*seconds+.041*s))
    var lateral_g:=road.read(road.bank,s)*cos(relative)-road.read(road.tier,s)*sin(relative)
    var cross:=wind*soft - GRAVITY*lateral_g
    var drift_force:=v*rate
    var traction:=12.82*grip*grip+.81
    side+=dt*((cross*minf(1.,a*.26)-drift_force)*soft)
    side*=exp(-dt*traction)
    side=clampf(side,-3.11,3.11)
    if a<.16:side=.0
    var cosine:=cos(local_angle)
    var sine:=sin(local_angle)
    var ds:=(v*cosine-side*sine)*dt/maxf(.53,1.-d*road.read(road.bends,s))
    var dd:=(v*sine+side*cosine)*dt
    s+=ds
    d+=dd
    var old_dist:=s
    if s<5.52 or s>road.length-4.21:
        s=clampf(s,5.52,road.length-4.21)
        if absf(old_dist-s)>.00001:collide("end",absf(v),true)
    var new_tangent:=road.read(road.heading,s)
    var heading_error:=wrapf(yaw-new_tangent,-PI,PI)
    var span:=physical_width(heading_error)
    # Do not jump to the other lane of a fork while cutting a corner.
    var center_band:=road.band(s,prev_d+dd*.35)
    var deck:int=road.paving[clampi(roundi(s/Survey.STEP),0,road.paving.size()-1)]
    var room:=.04 if deck==Survey.DECK else .56
    if s<41. and road.code=="traveller":room=-.14
    var inside:=clampf(d,center_band.x+span-room,center_band.y-span+room)
    if absf(inside-d)>.00001:
        d=inside
        var inward:=signf(.5*(center_band.x+center_band.y)-d)
        var crash:=absf(dd)/dt
        if inward*dd<0.:
            collide("rail" if deck==Survey.DECK else "bank",crash, false)
            var square:=new_tangent+(.0 if cos(heading_error)>.0 else PI)
            yaw=lerp_angle(yaw,square,1.-exp(-dt*2.77))
            v=move_toward(v,0.,dt*(1.36+crash*.42))
        edge_contact=true
    var reach:=absf(cos(heading_error))*HALF_LENGTH+absf(sin(heading_error))*HALF_WIDTH
    for item in road.obstacles:
        if absf(item.s-s)>reach+item.depth or absf(item.d-d)>span+item.half or not locked(item.type):
            continue
        var xlimit:float=span+item.half
        var zlimit:float=reach+item.depth
        var front:bool=absf(prev_s-item.s)>=zlimit-.022 or zlimit-absf(s-item.s)<xlimit-absf(d-item.d)
        if front:
            s=item.s+(-zlimit-.026 if prev_s<=item.s else zlimit+.026)
            collide(item.type,absf(v),true)
        else:
            d=item.d+(-xlimit-.031 if prev_d<=item.d else xlimit+.031)
            collide(item.type,absf(dd/dt),false)
    travelled=maxf(.0,minf(hypot2(s-prev_s,d-prev_d),dt*17.2))
    var wobble_rate:=.186+.36*gravel+.431*packed+.112*ice
    var ripple:=sin(4.51*s+d*2.31)+.41*sin(8.74*s+.63*d)+.36*sin(11.31*s+4.*d)
    bump=lerpf(bump,wobble_rate*minf(1.,a/5.31)*ripple,1.-exp(-dt*21.))
    lateral=lerpf(lateral,clampf(rate*v/7.41,-1.,1.),1.-exp(-dt*6.19))
    roll=lerpf(roll,.039*lateral+.011*bump+.0031*wind,1.-exp(-dt*6.91))
    pitch=lerpf(pitch,clampf(acceleration*.0057,-.041,.025)+.0074*bump,1.-exp(-dt*7.46))
    skid=clampf(absf(side)*.623+ice*.48*brake+.19*absf(wheel)*smoothstep(5.,14.,a),.0,1.)
    effort=clampf(absf(throttle)*.71+.18*absf(rate)+.296*packed+maxf(.0,grade*1.85)+.09*float(loaded),.0,1.)
    power=lerpf(power,clampf(.41*effort+.61*a/TOP,.0,1.),1.-exp(-dt*3.7))

func hypot2(x:float,y:float) -> float:
    return sqrt(x*x+y*y)

func collide(which:String, amount:float, head_on:bool) -> void:
    if amount>=impact:
        impact=amount
        hit_name=which
    side=.0
    if head_on:
        v=-v*.108 if amount>1.47 else 0.
        throttle=.0
        rate*=.52
    else:
        rate*=.932
        if amount>4.:v*=.85

func transform_at(alpha:float, suspended:bool) -> Transform3D:
    var st:=lerpf(prev_s,s,alpha)
    var cross:=lerpf(prev_d,d,alpha)
    var tangent:=road.read(road.heading,st)
    var a:=lerp_angle(prev_yaw,yaw,alpha)
    var basis:=road.frame(st,cross)*Basis(Vector3.UP,tangent-a)
    var origin:=road.point(st,cross)
    if suspended:
        basis=basis*Basis(Vector3.RIGHT,lerpf(prev_pitch,pitch,alpha))*Basis(Vector3.BACK,lerpf(prev_roll,roll,alpha))
        origin.y+=.016*bump
    return Transform3D(basis,origin)

func state() -> Array:
    return [s,d,yaw,v,side,rate,throttle,brake,wheel,acceleration,roll,pitch,bump,wind,grip,ice,skid,power,effort,lateral]

func restore(fields:Array) -> void:
    assert(fields.size()==20)
    s=clampf(fields[0],5.52,road.length-4.21)
    d=fields[1]
    yaw=fields[2]
    v=fields[3]
    side=fields[4]
    rate=fields[5]
    throttle=fields[6]
    brake=fields[7]
    wheel=fields[8]
    acceleration=fields[9]
    roll=fields[10]
    pitch=fields[11]
    bump=fields[12]
    wind=fields[13]
    grip=fields[14]
    ice=fields[15]
    skid=fields[16]
    power=fields[17]
    effort=fields[18]
    lateral=fields[19]
    freeze()
