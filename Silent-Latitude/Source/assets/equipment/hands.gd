## Camera-space first person assembly. All motion is a pure sample of caller time/state.
## +X right, +Y up, -Z forward. Authoring helpers accept Blender millimetres.
extends Node3D

const BASE := "res://assets/equipment/"
const FINISH := preload("res://assets/equipment/patina.tres")
const OPTIC := preload("res://assets/equipment/optic.gdshader")
const READER := preload("res://assets/equipment/waveform.gdshader")
const DIAL := preload("res://assets/equipment/dial.gdshader")
const MUZZLES := {"driver":Vector3(0,.002,-.493),"breach":Vector3(0,.002,-.425),"lance":Vector3(0,.002,-.635)}
var _weapons: Dictionary={}
var _moving: Dictionary={}
var _hardware: ShaderMaterial
var _lure: Node3D
var _counter: ShaderMaterial
var _core: ShaderMaterial
var _radar: ShaderMaterial
var _optic: ShaderMaterial
var _reader: Node3D
var _badge: Node3D
var _ring: Node3D
var _read_key: Node3D
var _read_thumb: MeshInstance3D
var _record: ShaderMaterial
var _gun: Node3D
var _support: Node3D
var _hand: Node3D
var _right: Node3D
var _vial: Node3D
var _plunger: Node3D
var _trigger: MeshInstance3D
var _rthumb: MeshInstance3D
var _suit: Node3D
var _thumb: MeshInstance3D
var _digits: MeshInstance3D
var _tip := Vector3.ZERO
var _ready_model := false

## Shared PBR surface for floor pickups. Preserve the scene's normal shadow settings.
static func finish_prop(instance:Node3D) -> void:
    if instance is MeshInstance3D:
        (instance as MeshInstance3D).material_override=FINISH
    for part in instance.find_children("*","MeshInstance3D",true,false):
        (part as MeshInstance3D).material_override=FINISH

# Local basis in the Blender workshop. Positive yaw shifts the muzzle to camera left.
func _p(x:float,y:float,z:float) -> Vector3:
    return Vector3(x,z,-y)*.001

func _b(yaw:float,pitch:float,roll:float) -> Basis:
    return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.FORWARD,roll)

func _load_part(key:String,parent:Node3D) -> Node3D:
    var path := BASE+key+".glb"
    if not ResourceLoader.exists(path):
        return null
    var scene := load(path) as PackedScene
    if not scene:
        return null
    var model := scene.instantiate() as Node3D
    parent.add_child(model)
    var meshes := model.find_children("*","MeshInstance3D",true,false)
    if model is MeshInstance3D:
        meshes.append(model)
    for item in meshes:
        var m := item as MeshInstance3D
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        m.ignore_occlusion_culling=true
        m.lod_bias=128.0
        m.material_override=_hardware
        _moving[key+"/"+String(m.name)]=m
    return model

func _screen(parent:Node3D,frame:Transform3D,size:Vector2,monitor:bool=false) -> ShaderMaterial:
    var plane := QuadMesh.new()
    plane.size=size
    var mat := ShaderMaterial.new()
    mat.shader=DIAL
    mat.set_shader_parameter("monitor",1.0 if monitor else 0.0)
    var node := MeshInstance3D.new()
    node.name="Pulse" if monitor else "Charge"
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    node.ignore_occlusion_culling=true
    node.mesh=plane
    node.material_override=mat
    node.transform=frame
    parent.add_child(node)
    return mat

func _setup_contact() -> void:
    _badge=Node3D.new()
    _badge.name="Access"
    add_child(_badge)
    _reader=Node3D.new()
    _reader.name="Archive"
    add_child(_reader)
    _load_part("contact",_reader)
    for key:String in ["BadgePlate","KeyRing"]:
        var member:=_moving.get("contact/"+key) as MeshInstance3D
        if member:
            member.owner=null
            member.reparent(_badge,false)
    _ring=_moving.get("contact/KeyRing") as Node3D
    _read_key=_moving.get("contact/ReadKey") as Node3D
    _read_thumb=_moving.get("contact/ReaderThumb") as MeshInstance3D
    if _moving.has("contact/Recorder"):
        _record=_screen(_reader,Transform3D(Basis.IDENTITY,_p(0.,-18.79,1.)),Vector2(.112,.061))
        _record.shader=READER
    _reader.visible=false
    _badge.visible=false

func setup() -> void:
    if _ready_model:
        return
    _ready_model=true
    _hardware=FINISH
    _gun=Node3D.new()
    _gun.name="Grip"
    add_child(_gun)
    _support=Node3D.new()
    _support.name="Brace"
    add_child(_support)
    for key:String in MUZZLES:
        var model := _load_part(key,_gun)
        if model:
            _weapons[key]=model
    _load_part("sleeves",_gun)
    var core := _moving.get("lance/Core") as MeshInstance3D
    if core:
        _core=_hardware.duplicate() as ShaderMaterial
        core.material_override=_core
    _hand=Node3D.new()
    _hand.name="Knuckles"
    _support.add_child(_hand)
    _right=Node3D.new()
    _right.name="RightArm"
    add_child(_right)
    for part_name:String in ["Palm","Fingers","Thumb","Suit","Band","Glove","RTip","Pointer","Vial","Plunger"]:
        var member := _moving.get("sleeves/"+part_name) as Node3D
        if not member:
            continue
        # Imported scene ownership is no longer valid after the socket split.
        member.owner=null
        if part_name in ["Glove","RTip","Pointer","Plunger","Vial"]:
            member.reparent(_right,false)
        elif part_name in ["Band","Suit"]:
            member.reparent(_support,false)
        else:
            member.reparent(_hand,false)
    _suit=_moving.get("sleeves/Suit") as Node3D
    _rthumb=_moving.get("sleeves/RTip") as MeshInstance3D
    _trigger=_moving.get("sleeves/Pointer") as MeshInstance3D
    _thumb=_moving.get("sleeves/Thumb") as MeshInstance3D
    _digits=_moving.get("sleeves/Fingers") as MeshInstance3D
    _vial=_moving.get("sleeves/Vial") as Node3D
    _plunger=_moving.get("sleeves/Plunger") as Node3D
    if _weapons.has("lance"):
        _optic=_screen(_weapons["lance"],Transform3D(Basis.IDENTITY,_p(0.,30.1,92.)),Vector2(.052,.052))
        _optic.shader=OPTIC
    _lure=_load_part("prop_lure",_hand)
    if _lure:
        _lure.transform=Transform3D(Basis(Vector3.RIGHT,-PI*.5),_p(0.,228.,-14.))
    var panel := _b(deg_to_rad(-13.),deg_to_rad(-27.),0)
    _counter=_screen(_gun,Transform3D(panel,_p(-8,-.5,5)+panel*Vector3(0,0,.00952)),Vector2(.051,.027))
    if _moving.has("sleeves/Band"):
        _radar=_screen(_support,_watch(),Vector2(.048,.048),true)
    _setup_contact()
    pose("driver","idle",0.,0.)

func _watch() -> Transform3D:
    var u := _p(.79,.354,.5).normalized()
    var n := _p(0,-.816,.578).normalized()
    var v := n.cross(u).normalized()
    n=u.cross(v).normalized()
    return Transform3D(Basis(u,v,n),_p(-66,274,-70)-u*.089+n*.068)

func _pulse(x:float,a:float,b:float,c:float,d:float) -> float:
    return smoothstep(a,b,x)*(1.-smoothstep(c,d,x))

func _pivot(r:Basis,q:Vector3) -> Transform3D:
    return Transform3D(r,q-r*q)

func _grasp(release:float,clench:float,press:float,wrap:float,pinch:float,rail:float,wheel:float) -> void:
    var t := _p(28.,21.,-76.)
    if _trigger:
        if _trigger.get_blend_shape_count()>1:
            _trigger.transform=Transform3D.IDENTITY
            _trigger.set_blend_shape_value(1,press*(1.-wrap))
        else:
            _trigger.transform=_pivot(Basis(Vector3.UP,.091*press),t)
        if _trigger.get_blend_shape_count()>=1:
            _trigger.set_blend_shape_value(0,wrap)
    if _rthumb and _rthumb.get_blend_shape_count()>=2:
        _rthumb.set_blend_shape_value(0,wrap)
        _rthumb.set_blend_shape_value(1,0.)
    if _digits and _digits.get_blend_shape_count()>=2:
        _digits.set_blend_shape_value(0,release)
        _digits.set_blend_shape_value(1,clench)
    if _thumb and _thumb.get_blend_shape_count()>=2:
        _thumb.set_blend_shape_value(0,release)
        _thumb.set_blend_shape_value(1,clench)
    for part:MeshInstance3D in [_digits,_thumb]:
        if part and part.get_blend_shape_count()>=5:
            part.set_blend_shape_value(2,pinch)
            part.set_blend_shape_value(3,rail)
            part.set_blend_shape_value(4,wheel)

# The collar and ampoule use the same contact frame as their Blender originals.
func _inject(wrist:Transform3D,p:float) -> void:
    var a := (wrist.basis*Vector3(.358,.862,.364)).normalized()
    var seat := wrist*Vector3(.051,0.,-.068)+.058*a
    var x := wrist.basis.x
    x=(x-a*x.dot(a)).normalized()
    var engage := _pulse(p,.374,.484,.644,.733)
    var act := _pulse(p,.51,.557,.644,.697)
    var reach := _pulse(p,.207,.387,.705,.842)
    var r := Basis(x,a,x.cross(a))*Basis(Vector3.UP,.316+engage*.21)
    var tip := seat+a*(.056-.064*engage)
    tip+=_p(731.,-37.,-247.)*(1.-reach)
    _right.transform=Transform3D(r,tip-r*_p(0,29,-252))
    if _rthumb and _rthumb.get_blend_shape_count()>=2:
        _rthumb.set_blend_shape_value(0,1.-act)
        _rthumb.set_blend_shape_value(1,act)
    if _plunger:
        _plunger.position=_p(0,0,-8.*act)

func _throw_pose(p:float,rest:Transform3D) -> Transform3D:
    # Stow, cradle, wind up and release on the controller's .37 event.
    var lower := _pulse(p,.0,.112,.127,.192)
    var wind := _pulse(p,.125,.253,.29,.37)
    var strike := smoothstep(.256,.425,p)
    var reach := _pulse(p,.127,.238,.52,.891)
    var centre := _p(-171.-68.*wind+129.*strike,377.-56.*wind+257.*strike,-76.+113.*wind+37.*strike)
    var shoulder := _b(.55+.19*strike,-.06,-.38+.25*strike)*Basis(Vector3.RIGHT,.93-.69*strike)
    var r := shoulder*_watch().basis.inverse()
    var support := rest.interpolate_with(Transform3D(r,centre-r*_p(0.,304.,-14.)),reach)
    support.origin+=_p(-121.,-18.,-317.)*lower
    support.origin+=_p(-173.,-14.,-129.)*_pulse(p,.598,.726,.737,.92)
    return support

# The wrist stays on the cuff as the glove turns independently around the wheel.
func _reach(rest:Transform3D,goal:Transform3D,w:float,offset:Vector3,tilt:float,roll:float) -> void:
    var socket := _p(-66.,274.,-70.)
    var target := (rest*socket).lerp(goal*socket,w)+offset
    var glove := rest.basis.slerp(goal.basis,w)
    var axis := Basis(Vector3.BACK,tilt*w)*glove*Basis(_watch().basis.x,roll*w)
    _support.transform=Transform3D(axis,target-axis*socket)
    _hand.transform=_pivot(axis.inverse()*glove,socket)
    if _suit: _suit.transform=Transform3D.IDENTITY

# The neutral handle runs along authors' +Y. Lay it upright in view space.
func _contact_plane(frame:Transform3D,anchor:Vector3) -> Transform3D:
    var turn := frame.basis*Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.DOWN)
    return Transform3D(turn,frame.origin-turn*anchor)

func _terminal_pose(rest:Transform3D,p:float,vf:float,motion:float) -> void:
    var up := _pulse(p,.0,.302,.714,1.)
    var read := _pulse(p,.181,.392,.606,.825)
    var tap := _pulse(p,.471,.527,.552,.63)
    var watch := _watch()
    var frame := _b(.172-.109*read,.046-.126*read,-.23+.22*read+.055*tap)
    var point := _p(-104.+20.*read,304.-31.*read+9.*tap,-56.+22.*read-8.*tap)
    point.z/=lerpf(1.,vf,.61)
    var goal := Transform3D(frame,point)*watch.affine_inverse()
    var pivot := watch.origin
    var axis := rest.basis.slerp(goal.basis,up)
    var dest := (rest*pivot).lerp(point,up)+_p(-86.,-15.,-113.)*sin(up*PI)*motion
    _support.transform=Transform3D(axis,dest-axis*pivot)
    var wrist := _p(-66.,274.,-70.)
    var turn := up*(-1.978-.226*read+.036*tap)
    _hand.transform=_pivot(Basis(watch.basis.x,turn),wrist)
    if _suit:_suit.transform=_pivot(Basis(watch.basis.x,turn*.46),wrist)

func _badge_pose(rest:Transform3D,p:float,vf:float,motion:float) -> void:
    var grip := _pulse(p,.0,.194,.807,1.)
    var draw := _pulse(p,.174,.394,.629,.829)
    var check := _pulse(p,.355,.483,.566,.72)
    var brake := _pulse(p,.27,.394,.409,.513)
    var tremor := sin((p-.371)*24.)*exp(-absf(p-.395)*9.)*motion
    var to_pocket := _p(-113.,-132.,-307.-59.*vf)*(1.-draw)
    var centre := _p(-135.+31.*check,374.-58.*check,-34.+9.*brake+13.*check)
    centre.z/=lerpf(1.,vf,.57)
    centre+=to_pocket+_p(-37.,1.,11.)*sin(draw*PI)
    var pose_b := _b(-.38+.264*draw+.142*check,.387-.437*draw+.086*check,.46-.236*draw-.153*check+.033*tremor)
    var frame := Transform3D(pose_b,centre)
    _badge.transform=frame
    _badge.visible=p>=.192 and p<.812
    if _ring:
        var wobble := (.48*(1.-draw)-.321*brake+.27*tremor)*motion
        _ring.transform=_pivot(Basis(Vector3.RIGHT,wobble)*Basis(Vector3.BACK,.12*tremor),Vector3.UP*.066)
    var anchor := _contact_plane(frame,_p(-8.,341.,23.))
    _reach(rest,anchor,grip,_p(-31.,0.,-46.)*sin(grip*PI),.065,-.404)

func _reader_pose(rest:Transform3D,p:float,vf:float,motion:float) -> void:
    var lift := _pulse(p,.119,.358,.68,.888)
    var reach := _pulse(p,.025,.338,.678,.959)
    var join := _pulse(p,.18,.344,.678,.80)
    var settle := _pulse(p,.292,.451,.591,.753)
    var button := _pulse(p,.447,.492,.521,.572)
    var recoil := (_pulse(p,.455,.5,.511,.559)-.41*_pulse(p,.528,.577,.594,.661))*motion
    var position_b := _p(3.-19.*settle,377.-40.*settle+4.*recoil,-70.+13.*settle-2.*recoil)
    position_b.z/=lerpf(1.,vf,.57)
    var direction := _b(-.094+.138*settle,-.193+.093*settle,-.125+.158*settle+.018*recoil)
    var off := _p(425.,-41.,-404.*pow(1.-lift,2.2))*(1.-lift)+_p(4.,-31.,21.)*sin(lift*PI)
    var angle := direction*_b(-.398*(1.-lift),.331*(1.-lift),-.584*(1.-lift))
    _reader.transform=Transform3D(angle,position_b+off)
    _reader.visible=p>=.116 and p<=.884
    var held := Transform3D(direction,position_b).interpolate_with(_reader.transform,join*join)
    var anchor := _contact_plane(held,_p(-3.,319.,84.))
    var approach := (1.-join)*reach
    _reach(rest,anchor,reach,_p(-141.,18.,-67.)*approach+_p(-55.,0.,-48.)*sin(reach*PI),.012,-.21)
    if _read_key:_read_key.position=_p(0.,2.54*button,0.)
    if _read_thumb:_read_thumb.set_blend_shape_value(0,button)
    if _record:
        _record.set_shader_parameter("seek",.146+.582*smoothstep(.468,.718,p))
        _record.set_shader_parameter("press",button)
        _record.set_shader_parameter("play",p)

func _valve_pose(rest:Transform3D,p:float,opts:Dictionary) -> void:
    var turn := smoothstep(.22,.80,p)
    var angle := deg_to_rad(34.-100.*turn)
    var lift := _pulse(p,.0,.22,.8,1.)
    var clinch := _pulse(p,.122,.219,.8,.873)
    var hub:Vector3=opts.get("valve_hub",Vector3(.061,-.048,-.843))
    if hub.z>-.095 or not hub.is_finite(): hub=Vector3(.061,-.048,-.843)
    var rail := Basis(Vector3.BACK,angle)
    var at := hub+rail*Vector3(-.246,0.,0.)
    # Match the visible wheel even when the camera lowers the whole viewmodel
    # to stop it going through close bulkheads.
    var depth := clampf(-hub.z,.416,.563)
    at*=depth/-hub.z
    at.x=clampf(at.x,-.375,.128)
    at.y=clampf(at.y,-.263,.174)
    at+=_p(-52.,-84.,-27.)*(1.-clinch)
    var plane := Transform3D(rail,at)
    var anchor := _contact_plane(plane,_p(0.,305.,-29.))
    _reach(rest,anchor,lift,_p(-77.,-12.,-38.)*sin(PI*lift),-.92*angle-.104,.17-.42*turn)

func pose(kind:String,state:String,phase:float,time:float,options:Dictionary={}) -> void:
    if not _ready_model:
        setup()
    if not _weapons.has(kind):
        kind="driver"
    for key:String in _weapons:
        (_weapons[key] as Node3D).visible=key==kind
    var p := clampf(phase,0.,1.)
    var ads := clampf(float(options.get("ads",0.)),0.,1.)
    var reduced := bool(options.get("reduced",false))
    var sway:Vector2=options.get("sway",Vector2.ZERO)
    var motion := .32 if reduced else 1.
    var running := clampf(float(options.get("sprint_mix",1. if state=="sprint" else 0.)),0.,1.)
    var fatigue := clampf(float(options.get("fatigue",0.)),0.,1.)
    var action := float(options.get("stride_phase",p))*TAU
    var breath := sin(time*1.93)*.79+sin(time*3.86+.8)*.21
    breath+=fatigue*(sin(time*3.83)*1.14+sin(time*7.66-.6)*.35)
    var pos := _p(172,251,-141)
    var angles := Vector3(.112,-.036,-.089)
    var mag := Transform3D.IDENTITY
    var slide := 0.
    var hand := Transform3D.IDENTITY
    var scan := 0.
    var dose := 0.
    var use := 0.
    var spread := 0.
    var curl := 0.
    var twist := 0.
    var squeeze := 0.
    var pinch := 0.
    var rail := 0.
    var wheel := 0.
    var terminal := 0.
    var carry := false
    var w := (1.-ads)*motion
    var boost := clampf(float(options.get("speed",0.))/4.5,0.,1.)
    var amt := float(options.get("charge",0.))
    var target := _p(0,246,-92 if kind=="lance" else -79)
    var pump := 0.
    var pressure := float(options.get("ammo",6))/6.
    var charge := clampf(amt,0.,1.)
    if kind=="breach":
        angles+=Vector3(-.018,.002,-.026)
        pos+=_p(12,2,-4)
    elif kind=="lance":
        angles+=Vector3(-.009,-.014,-.013)
        pos+=_p(12,4,-4)
        angles.z+=charge*motion*.0034*sin(time*64.)
    var fov := clampf(float(options.get("fov",72.)),43.,96.)
    var vf := tan(deg_to_rad(fov)*.5)/.726543
    pos.x*=lerpf(1.,vf,.66)
    pos.y*=lerpf(1.,vf,.74)
    pos.z/=lerpf(1.,vf,.46)
    target.z/=lerpf(1.,vf,.68)
    pos+=w*_p(1.7*sin(time*1.4),breath*2.2,breath*3.4)
    pos+=w*_p(-sway.x*8.,0.,-sway.y*5.)
    angles+=w*Vector3(sway.x*.023,-sway.y*.019,-sway.x*.048+.009*breath)
    if state=="walk" or state=="sprint" or options.has("stride_phase"):
        var pace := smoothstep(.012,.73,boost)
        var stride := motion*pace
        if state in ["reload","scan","use","throw","heal","melee","badge","valve","terminal","inspect"]:
            stride*=1.-.72*_pulse(p,.0,.23,.68,1.)
        running=smoothstep(0.,1.,running)
        var step := cos(action*2.-.5)
        var travel := sin(action)
        pos+=stride*_p(-travel*9.,step*4.,step*5.2-absf(sin(action))*.93)
        angles+=stride*Vector3(.013*travel,.012*step,.023*sin(action-.65))
        if running>.0001:
            pos+=running*(_p(36,-30,-37)+motion*_p(13.*travel,11.*cos(action),11.*step))
            angles+=running*(Vector3(.41,-.17,.29)+motion*Vector3(.05*travel,.041*step,.075*cos(action)))
    pos=pos.lerp(target,ads)
    angles*=1.-ads
    var rest_t := Transform3D(_b(angles.x,angles.y,angles.z),pos)
    if state=="fire":
        var k := 1.48 if kind=="breach" else (1.22 if kind=="lance" else 1.)
        var punch := smoothstep(0.,.067,p)*(1.-smoothstep(.076,.53,p))
        var tail := _pulse(p,.19,.55,.58,1.)
        var force := k*(1.-ads*.37)*(.49+.51*motion)
        pos+=force*_p(3.3*punch,-33*punch+4.7*tail,-3*punch+2.2*tail)
        angles+=force*Vector3(-.013*punch,.097*punch-.017*tail,.038*punch-.014*tail)
        slide=_pulse(p,.015,.114,.17,.43)
        squeeze=_pulse(p,0.,.065,.18,.427)
        if kind=="breach":
            pump=_pulse(p,.23,.492,.576,.839)
            pressure+=.15*slide-.22*pump
            hand.origin=_p(0,-29*pump,0)
            angles+=Vector3(.013,-.027,.036)*pump*(1.-ads)
            pos+=_p(0,7.,-8.)*pump*(1.-ads)
        elif kind=="lance":
            charge=maxf(charge,1.-smoothstep(.04,.385,p))
    elif state=="reload":
        var hold := _pulse(p,.0,.194,.766,1.)
        var jerk := _pulse(p,.617,.659,.669,.75)
        pos+=_p(27*hold,30*hold,87*hold+10*jerk)
        angles+=Vector3(.10*hold,.01*hold+.026*jerk,.83*hold)
        var pull := _pulse(p,.213,.387,.503,.668)
        var out := _pulse(p,.289,.414,.488,.59)
        var latch := _pulse(p,.025,.192,.698,.904)
        var emerge := _pulse(p,.464,.529,.532,.607)
        var release := _pulse(p,.004,.059,.102,.192)+_pulse(p,.699,.745,.822,.905)
        mag.origin=_p(-19*out-48*emerge,-8*out+13*emerge,-128*pull-238*out)
        hand.origin=_p(0,-162,-121)*latch+mag.origin+_p(-18,0,-48)*release
        spread=release*.71
        curl=.061*latch*(1.-release)
        angles+=Vector3(-.052,.062,-.081)*pull
        pos+=_p(11,-9.,-11.)*pull
        slide=_pulse(p,.648,.723,.738,.81)
        if kind=="breach":
            pump=_pulse(p,.859,.921,.935,1.)
            pressure=lerpf(pressure*(1.-pull),1.,smoothstep(.615,.782,p))
            hand.origin+=_p(0,-29*pump,0)
    elif state=="scan":
        scan=_pulse(p,0.,.251,.741,1.)
        pos+=_p(102,-16,-228)*scan
        angles+=Vector3(-.27,-.49,.29)*scan
        spread=.76*sin(scan*PI)
        curl=smoothstep(.39,.97,scan)
        twist=-2.09*scan
    elif state=="melee":
        var wind := _pulse(p,0.,.17,.18,.398)
        var hit := _pulse(p,.19,.394,.445,.95)
        pos+=_p(23*wind-113*hit,-46*wind+155*hit,27*wind+64*hit)
        angles+=Vector3(-.11*wind+.43*hit,-.14*wind+.062*hit,.18*wind-.4*hit)
    elif state=="equip":
        var down := 1.-smoothstep(.04,.84,p)
        pos+=_p(66,-52,-283)*down
        angles+=Vector3(-.36,-.82,.47)*down+Vector3(.0,.035,0.)*_pulse(p,.57,.83,.84,1.)
    elif state=="use":
        use=_pulse(p,.0,.377,.61,1.)
        pos+=_p(72,-15,-204)*use
        angles+=Vector3(-.21,-.46,.27)*use
        spread=use*(1.-.23*_pulse(p,.354,.46,.551,.722))
        twist=-2.68*use
    elif state=="terminal":
        terminal=_pulse(p,.099,.272,.753,.912)
        var tuck := _pulse(p,.0,.241,.76,1.)
        pos+=_p(91.,-16.,-222.)*tuck
        angles+=Vector3(-.23,-.46,.31)*tuck
        spread=.481*sin(PI*tuck)
        curl=.824*_pulse(p,.168,.327,.734,.851)
    elif state=="badge":
        var tuck := _pulse(p,.0,.215,.755,1.)
        pos+=_p(72.,-23.,-231.)*tuck
        angles+=Vector3(-.209,-.447,.21)*tuck
        pinch=_pulse(p,.082,.185,.816,.917)
        spread=(1.-pinch)*.78*_pulse(p,.0,.083,.89,.982)
    elif state=="inspect":
        var tuck := _pulse(p,.0,.145,.863,1.)
        pos+=_p(286.,-37.,-536.)*tuck
        angles+=Vector3(-.265,-.519,.39)*tuck
        rail=_pulse(p,.244,.347,.679,.758)
        spread=(1.-rail)*.752*_pulse(p,.0,.107,.797,.985)
    elif state=="valve":
        var tuck := _pulse(p,.0,.22,.8,1.)
        pos+=_p(83.,-24.,-228.)*tuck
        angles+=Vector3(-.243,-.43,.257)*tuck
        wheel=_pulse(p,.124,.219,.80,.892)
        spread=(1.-wheel)*.834*_pulse(p,.0,.097,.917,1.)
    elif state=="throw":
        var tuck := _pulse(p,.0,.209,.62,.962)
        pos+=_p(66,-27,-137)*tuck
        angles+=Vector3(-.14,-.29,.19)*tuck
        spread=.61*_pulse(p,.0,.061,.091,.15)+_pulse(p,.326,.411,.638,.908)
    elif state=="heal":
        var lower := _pulse(p,0.,.163,.844,1.)
        dose=_pulse(p,0.,.314,.713,1.)
        carry=p>=.18 and p<=.844
        pos+=_p(139,-35,-451)*lower
        angles+=Vector3(-.21,-.62,.39)*lower
        curl=smoothstep(.39,.98,dose)
        twist=-2.205*dose
        spread=.72*sin(dose*PI)
    var r := _b(angles.x,angles.y,angles.z)
    var gun_t := Transform3D(r,pos)
    _gun.transform=gun_t
    _support.transform=gun_t*hand
    _right.transform=gun_t
    if _lure: _lure.visible=state=="throw" and p>=.109 and p<.37
    if _vial: _vial.visible=carry
    if _plunger: _plunger.visible=carry
    if kind=="lance" and state in ["idle","walk","fire"]:
        squeeze=maxf(squeeze,.72*smoothstep(.01,.90,charge))
    _grasp(spread,curl,squeeze,1. if carry else 0.,pinch,rail,wheel)
    var trigger_piece:=_moving.get(kind+"/Trigger") as Node3D
    if trigger_piece:
        trigger_piece.transform=_pivot(Basis(Vector3.RIGHT,-.269*squeeze),_p(0.,65.,-55.))
    _reader.visible=false
    _badge.visible=false
    var face := _watch()
    _hand.transform=_pivot(Basis(face.basis.x,twist),_p(-66.,274.,-70.))
    if _suit:
        _suit.transform=_pivot(Basis(face.basis.x,twist*.49),_p(-66.,274.,-70.))
    if state=="throw":
        _support.transform=_throw_pose(p,rest_t)
    if scan>0.:
        var aim := Transform3D(_b(.05,-.064,-.247),_p(-27,284,-24))
        _support.transform=gun_t.interpolate_with(aim*face.affine_inverse(),scan)
        _support.position+=_p(-189.,-15.,-108.)*sin(scan*PI)
    if use>0.:
        var u := _p(.515,.823,.193).normalized()
        var v := _p(.08,-.46,.79).normalized()
        v=(v-u*v.dot(u)).normalized()
        var aim := Transform3D(Basis(u,v,u.cross(v)),_p(-153,410,-97))
        _support.transform=gun_t.interpolate_with(aim*face.affine_inverse(),use)
        _support.position+=_p(-126.,-25.,-121.)*sin(use*PI)
    if dose>0.:
        var nudge := _pulse(p,.482,.519,.535,.611)
        var aim := Transform3D(_b(.08,-.108,-.138),_p(-84,377,-99))
        aim.origin+=_p(-1.5,4.,-6.5)*nudge
        _support.transform=rest_t.interpolate_with(aim*face.affine_inverse(),dose)
        _support.position+=_p(-154.,-45.,-74.)*sin(dose*PI)
        if carry:
            _inject(_support.transform*face,p)
    if state=="terminal":
        _terminal_pose(rest_t,p,vf,motion)
    elif state=="badge":
        _badge_pose(rest_t,p,vf,motion)
    elif state=="inspect":
        _reader_pose(rest_t,p,vf,motion)
    elif state=="valve":
        _valve_pose(rest_t,p,options)
    var magazine := _moving.get(kind+"/Cartridge") as Node3D
    var bolt := _moving.get(kind+"/Slide") as Node3D
    if magazine:
        magazine.transform=mag
    if bolt:
        bolt.position=_p(0,-28.*slide,0)
    if kind=="driver":
        var extension := _moving.get("driver/Clamp") as Node3D
        if extension:
            extension.visible=int(options.get("max_ammo",12))>12
            extension.transform=mag
    elif kind=="breach":
        var grip := _moving.get("breach/Pump") as Node3D
        var needle := _moving.get("breach/Needle") as Node3D
        var gauge := _b(deg_to_rad(-15),deg_to_rad(-21),0)
        if grip: grip.position=_p(0,-29*pump,0)
        if needle:
            var axis := gauge*Vector3.BACK
            var pivot := _p(-66,35,16)+axis*.006
            var spin := Basis(axis,lerpf(1.86,-1.26,pressure))
            needle.transform=Transform3D(spin,pivot-spin*pivot)
    elif kind=="lance":
        if _optic:
            _optic.set_shader_parameter("power",charge)
            _optic.set_shader_parameter("alignment",ads)
        if _core:
            _core.set_shader_parameter("core_power",charge)
        for side in [-1,1]:
            var shroud := _moving.get("lance/DoorL" if side==-1 else "lance/DoorR") as Node3D
            if shroud:
                shroud.position=_p(6.*float(side),-24.,-5.)*charge
    _tip=gun_t*(MUZZLES[kind] as Vector3)
    _counter.set_shader_parameter("count",float(options.get("ammo",12)))
    _counter.set_shader_parameter("unlock",_pulse(p,.217,.301,.61,.662) if state=="reload" else 0.)
    _counter.set_shader_parameter("capacity",float(options.get("max_ammo",12)))
    _counter.set_shader_parameter("charge",charge)
    _counter.set_shader_parameter("impulse",motion*slide if state=="fire" else 0.)
    _counter.set_shader_parameter("lamp",float(bool(options.get("light",false))))
    if _radar:
        _radar.set_shader_parameter("terminal",terminal)
        _radar.set_shader_parameter("link_stage",smoothstep(.23,.561,p))
        _radar.set_shader_parameter("pulse",scan)
        _radar.set_shader_parameter("heat",_pulse(p,.416,.56,.675,.832) if state=="heal" else 0.)
        _radar.set_shader_parameter("sweep",fmod(p*3.,1.))
        _radar.set_shader_parameter("clock",time)

func muzzle() -> Vector3:
    return transform*_tip
