## K‑26 tracked carrier visual rig. The host moves and collides its own body.
## Axes +Y up, -Z forward. Distances metres, speeds m/s, angles radians.
extends Node3D

const BASE := "res://assets/equipment/"
const PAINT := preload("res://assets/equipment/cat_paint.gdshader")
const GLASS := preload("res://assets/equipment/cat_glass.gdshader")
const SPRAY := preload("res://assets/equipment/salt.png")
const WEAVE := preload("res://assets/equipment/keel.png")
const HALF_GAUGE := .877
const LINKS := 68
const WEIGHT := Vector3(0,.964,0)
const EYE := Vector3(-.476,2.044,-.021)
const HOOK := Vector3(0,.753,2.467)
# (aft, height, effective radius), ordered around the outside of the roadwheels.
const RUN := [Vector3(1.210,.359,.304),Vector3(1.724,.534,.343),Vector3(-1.737,.551,.345),Vector3(-1.209,.359,.304)]

var _ready_model := false
var _part: Dictionary[String,MeshInstance3D] = {}
var _anchors: Dictionary[String,Node3D] = {}
var _emit: Dictionary[String,ShaderMaterial] = {}
var _upper: Node3D
var _body: Node3D
var _detail: Node3D
var _under: Node3D
var _far: Node3D
var _hitch: Node3D
var _close := true
var _hardware: ShaderMaterial
var _inside: ShaderMaterial
var _rolling: ShaderMaterial
var _front: ShaderMaterial
var _sides: ShaderMaterial
var _lamps: Array[SpotLight3D]=[]
var _ref: Texture2D
var _map_mat: ShaderMaterial
var _belt: Array[MultiMesh]=[]
var _wheels: Array[MeshInstance3D]=[]
var _phase := [0.,0.]
var _spin := [[0.,0.,0.],[0.,0.,0.]]
var _segments: Array[Vector4]=[]
var _angles: Array[float]=[]
var _length := 0.
var _pitch := 0.
var _motor := .0
var _rpm := .0
var _oil := 30.
var _v := .0
var _angle := .0
var _clock := .0
var _rattle := .0
var _ground := .0
var _sway := Vector3.ZERO
var _last_speed := .0
var _started := false

func _node(parent:Node3D,key:String,position0:=Vector3.ZERO) -> Node3D:
    var n:=Node3D.new()
    n.name=key
    parent.add_child(n)
    n.position=position0
    return n

func _mark(key:String,pos:Vector3,parent:Node3D=null) -> Node3D:
    var p:=_node(_body if parent==null else parent,key,pos)
    _anchors[key]=p
    return p

func anchor(key:String) -> Node3D:
    return _anchors.get(key) as Node3D

func camera_anchor() -> Node3D:
    return anchor("driver")

func set_map(texture:Texture2D) -> void:
    _ref=texture
    if _map_mat:
        _map_mat.set_shader_parameter("chart",_ref)
        _map_mat.set_shader_parameter("external_map",_ref!=null)

func _coat(weather:float=0.,grit:float=0.) -> ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=PAINT
    m.set_shader_parameter("salt",SPRAY)
    m.set_shader_parameter("weave",WEAVE)
    m.set_shader_parameter("weather",weather)
    m.set_shader_parameter("grit",grit)
    return m

func _pane(front:bool) -> ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=GLASS
    m.set_shader_parameter("salt",SPRAY)
    m.set_shader_parameter("front",front)
    return m

func _load(key:String,parent:Node3D,material:Material) -> Node3D:
    var scene:=load(BASE+"cat_"+key+".glb") as PackedScene
    var module:=scene.instantiate() as Node3D
    parent.add_child(module)
    var meshes:=module.find_children("*","MeshInstance3D",true,false)
    if module is MeshInstance3D:
        meshes.append(module)
    for item in meshes:
        var m:=item as MeshInstance3D
        var k:=String(m.name)
        _part[k]=m
        m.material_override=material
        m.lod_bias=2.
        if k.ends_with("Emit"):
            var lamp:=_coat()
            m.material_override=lamp
            _emit[k]=lamp
            m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if material==_inside:
            m.lod_bias=4.
    return module

# All exported load-bearing parts share a vehicle-local origin.
func _pivot(k:String,c:Vector3) -> Node3D:
    var m:=_part[k]
    var n:=_node(m.get_parent() as Node3D,k+"Axle",c)
    m.owner=null
    m.reparent(n,false)
    m.position-=c
    return n

func _light(key:String,power:float,reach:float,cone:float,col:Color) -> void:
    var light:=SpotLight3D.new()
    light.light_color=col
    light.light_energy=power
    light.spot_range=reach
    light.spot_attenuation=1.23
    light.spot_angle=cone
    light.spot_angle_attenuation=1.75
    light.shadow_enabled=false
    light.light_volumetric_fog_energy=.46
    light.visible=false
    _anchors[key].add_child(light)
    _lamps.append(light)

func setup() -> void:
    if _ready_model:
        return
    _hardware=_coat(.91)
    _inside=_coat()
    _rolling=_coat(.89,.92)
    _front=_pane(true)
    _sides=_pane(false)
    _under=_node(self,"Undercarriage")
    _upper=_node(self,"Suspension",WEIGHT)
    _body=_node(_upper,"Platform",-WEIGHT)
    _detail=_node(_body,"Near")
    _load("chassis",_under,_rolling)
    _load("hull",_detail,_hardware)
    _load("cab",_detail,_hardware)
    _load("windows",_body,_sides)
    _part["Windshield"].material_override=_front
    for key in ["Windshield","PortGlass","PaneL","PaneR"]:
        _part[key].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _part[key].gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    _build_tracks()
    _hitch=_pivot("Hook",HOOK)
    _mark("tow",HOOK_OFFSET,_hitch)
    _mark("driver",EYE).rotation.x=deg_to_rad(-12.)
    _mark("passenger",Vector3(.476,EYE.y,EYE.z)).rotation.x=deg_to_rad(-12.)
    _mark("cargo",Vector3(0,1.1185,1.571))
    _mark("exit_l",Vector3(-1.66,.04,0),self)
    _mark("exit_r",Vector3(1.66,.04,0),self)
    _mark("head_l",Vector3(-.802,1.027,-2.42)).rotation.x=-.084
    _mark("head_r",Vector3(.802,1.027,-2.42)).rotation.x=-.084
    _mark("reverse",Vector3(0,1.25,2.47)).rotation=Vector3(-.29,PI,0)
    _build_interior()
    _build_driver()
    _build_fixtures()
    _prepare_lod()
    _build_access()
    _build_rear()
    _light("head_l",10.2,31.,31.,Color("fff4df"))
    _light("head_r",10.2,31.,31.,Color("fff4df"))
    _light("spot",17.7,53.,19.,Color("eefaff"))
    _light("reverse",3.7,8.,58.,Color("f4faff"))
    _ready_model=true
    drive(0.,0.,0.,{"engine":false})

func _build_tracks() -> void:
    # Tangent points of the four support circles. Compute the exact closed path once.
    for j in 4:
        var a:Vector3=RUN[j]
        var b:Vector3=RUN[(j+1)%4]
        var dir:=Vector2(b.x-a.x,b.y-a.y)
        _angles.append(dir.angle()-acos((a.z-b.z)/dir.length()))
    for j in 4:
        var a:Vector3=RUN[j]
        var b:Vector3=RUN[(j+1)%4]
        var span:=fposmod(_angles[j]-_angles[(j+3)%4],TAU)
        var line:=sqrt((b.x-a.x)**2+(b.y-a.y)**2-(b.z-a.z)**2)
        var tangent:=_length+span*a.z
        _segments.append(Vector4(_length,tangent,tangent+line,_angles[j]))
        _length=tangent+line
    _pitch=_length/LINKS
    var templates:=_load("rolling",_under,_rolling)
    templates.visible=false
    for j in 2:
        var x:float=HALF_GAUGE*(j*2-1)
        var mult:=MultiMesh.new()
        mult.transform_format=MultiMesh.TRANSFORM_3D
        mult.mesh=_part["Shoe"].mesh
        mult.instance_count=LINKS
        var rail:=MultiMeshInstance3D.new()
        _under.add_child(rail)
        rail.name="TrackR" if j==1 else "TrackL"
        rail.multimesh=mult
        rail.material_override=_rolling
        rail.lod_bias=1.5
        rail.position.x=x
        mult.custom_aabb=AABB(Vector3(-.29,-.018,-2.19),Vector3(.58,1.04,4.37))
        _belt.append(mult)
        for k in 7:
            var type:="Bogie" if k<5 else ("Drive" if k==5 else "Idler")
            var wheel:=MeshInstance3D.new()
            wheel.name=type+str(j)+str(k)
            wheel.mesh=_part[type].mesh
            wheel.material_override=_rolling
            wheel.lod_bias=1.75
            _under.add_child(wheel)
            wheel.position=Vector3(x,.359,1.210-k*.605) if k<5 else Vector3(x,RUN[k-4].y,RUN[k-4].x)
            _wheels.append(wheel)

func _advance_tracks(dt:float,speed:float,yaw_rate:float,force:bool=false) -> void:
    var radii:=[.277,.343,.313]
    for j in 2:
        var displacement:=dt*(speed+(j*2-1)*HALF_GAUGE*yaw_rate)
        if is_zero_approx(displacement) and not force:
            continue
        _phase[j]=fposmod(_phase[j]+displacement,_pitch)
        for k in 3:
            _spin[j][k]=fposmod(_spin[j][k]-displacement/radii[k],TAU)
        if not _close:
            continue
        var outboard:=Basis(Vector3.UP,PI) if j==0 else Basis.IDENTITY
        for k in 7:
            _wheels[j*7+k].basis=Basis(Vector3.RIGHT,_spin[j][maxi(0,k-4)])*outboard
        var seg:=0
        for i in LINKS:
            var d:float=_phase[j]+i*_pitch
            while seg<3 and d>=_segments[seg].z:
                seg+=1
            var s:=_segments[seg]
            var c:Vector3=RUN[seg]
            var angle:=s.w+minf(0.,d-s.y)/c.z
            var n:=Vector2.from_angle(angle)
            var p:=Vector2(c.x,c.y)+c.z*n+Vector2(-n.y,n.x)*maxf(0.,d-s.y)
            var tangent:=Vector3(0,n.x,-n.y)
            var frame:=Basis(Vector3.RIGHT,tangent.cross(Vector3.RIGHT),tangent)
            _belt[j].set_instance_transform(i,Transform3D(frame,Vector3(0,p.y,p.x)))

func _gain(part:String,power:float) -> void:
    if _last_gain.get(part,-99.)!=power:
        _emit[part].set_shader_parameter("gain",power)
        _last_gain[part]=power

func _lights(options:Dictionary,speed:float) -> void:
    var lamps:=bool(options.get("lights",false))
    var spot:=bool(options.get("spot",false))
    var braking:=bool(options.get("brake",false))
    var backing:=bool(options.get("reverse",speed<-.15))
    var beacon:=bool(options.get("beacon",false))
    var flash:=beacon and fposmod(_clock*1.59,1.)<.44
    var real:=bool(options.get("real_lights",true))
    if not _close:
        _gain("FarHeadEmit",3.54 if lamps else 0.)
        _gain("FarTailEmit",2.47 if braking else .61 if lamps else .0)
        _gain("FarBackEmit",2.37 if backing else .0)
        _gain("FarSpotEmit",4.33 if spot else .0)
    _gain("HeadEmit",3.9 if lamps else 0.)
    _gain("RedEmit",2.51 if braking else (.64 if lamps else 0.))
    _gain("TurnEmit",2.27 if flash else 0.)
    _gain("ReverseEmit",2.63 if backing else 0.)
    var gain:=clampf(float(options.get("lamp_gain",1.)),0.,3.)
    for j in _lamps.size():
        _lamps[j].light_energy=gain*[10.2,10.2,17.7,3.7][j]
    _lamps[0].visible=real and lamps
    _lamps[1].visible=real and lamps
    _lamps[2].visible=real and spot
    _lamps[3].visible=real and backing

func _suspension(dt:float,speed:float,yaw_rate:float,options:Dictionary) -> void:
    var on:=bool(options.get("engine",true))
    var amount:=clampf(float(options.get("roughness",.4)),0.,1.)
    var reduced:=bool(options.get("reduced",false))
    var acceleration:=clampf((speed-_last_speed)/maxf(.001,dt),-9.,7.) if _started and dt>0. else 0.
    _last_speed=speed
    var mag:=absf(speed)
    var scale_motion:=.22 if reduced else 1.
    var strength:=scale_motion*amount*smoothstep(.02,4.,mag+absf(yaw_rate))
    var mix:=1.-exp(-dt*8.) if _started else 1.
    _motor=lerpf(_motor,1. if on else .0,mix)
    _v=lerpf(_v,mag,mix)
    var target:=float(options.get("rpm",742.+minf(2875.,mag*183.+absf(yaw_rate)*489.+maxf(0.,acceleration)*85.)))
    _rpm=lerpf(_rpm,clampf(target,.0,4500.) if on else .0,mix)
    _oil=clampf(float(options.get("oil_temp",lerpf(_oil,43.+_rpm*.016 if on else -18.,1.-exp(-dt*.019)))),-30.,140.)
    _angle=lerpf(_angle,clampf(float(options.get("steering",yaw_rate*1.12)),-1.,1.)*.71,mix)
    # Bounded phase accumulators avoid precision loss on long routes.
    _clock=fposmod(_clock+dt,600.)
    _rattle=fposmod(_rattle+dt*TAU*maxf(7.,_rpm/60.),TAU)
    _ground=fposmod(_ground+dt*(mag+absf(yaw_rate)*HALF_GAUGE)*4.6,TAU*10.)
    var pitch:=clampf(acceleration*.0034,-.027,.022)
    var roll:=clampf(-speed*yaw_rate*.006,-.038,.038)
    var rise:=clampf(float(options.get("bump",0.)),-.045,.078)
    _sway=_sway.lerp(Vector3(pitch,rise,roll),1.-exp(-dt*10.))
    var shake:=sin(_rattle)*scale_motion*_motor
    var grit:=sin(_ground*.7)+.45*sin(_ground*1.9)+.33*sin(_ground*3.2)
    _upper.position=WEIGHT+Vector3.UP*(_sway.y*scale_motion+grit*.009*strength+shake*.00091)
    _upper.rotation=Vector3(_sway.x*scale_motion+sin(_ground+.1)*strength*.009+shake*.00064,0.,_sway.z*scale_motion+sin(_ground*.8)*.013*strength)
    _hitch.rotation=Vector3(0.,0.,(_sway.z*2.6+sin(_ground*.5)*strength*.05+shake*.005)*scale_motion)

func drive(dt:float,speed:float,yaw_rate:float,options:Dictionary={}) -> void:
    if not _ready_model:
        return
    dt=maxf(0.,dt)
    var seated:=bool(options.get("cabin",false))
    var changed:=_lod(options,seated)
    _advance_tracks(dt,speed,yaw_rate,not _started or changed)
    _suspension(dt,speed,yaw_rate,options)
    _lights(options,speed)
    if _close:
        _instruments(options,speed)
        _drive_pose(seated and bool(options.get("hands",true)))
    _fixtures(dt,options,seated)
    _rear_feed(dt,speed,options,seated)
    _access(options)
    for material in [_front,_sides]:
        material.set_shader_parameter("cabin",seated)
        material.set_shader_parameter("frost",clampf(float(options.get("frost",.35)),0.,1.))
    _part["Windshield"].visible=bool(options.get("glass",true))
    _part["PortGlass"].visible=_part["Windshield"].visible
    _anchors["driver"].rotation.x=clampf(float(options.get("view_pitch",deg_to_rad(-12.))),-1.45,1.45)
    if dt>0.:
        _started=true

const LCD := preload("res://assets/equipment/cat_lcd.gdshader")
var _meter: ShaderMaterial
var _hands: Array[Node3D]=[]
var _clocks: Array[Node3D]=[]
var _face := Basis(Vector3.RIGHT,deg_to_rad(-24.))
var _map_frame := Basis(Vector3.UP,deg_to_rad(-20.))*Basis(Vector3.RIGHT,deg_to_rad(-19.))
func _lcd(parent:Node3D,frame:Transform3D,dims:Vector2,navigation:bool) -> ShaderMaterial:
    var screen:=MeshInstance3D.new()
    var plane:=QuadMesh.new()
    var m:=ShaderMaterial.new()
    m.shader=LCD
    m.set_shader_parameter("navigation",navigation)
    plane.size=dims
    screen.mesh=plane
    screen.material_override=m
    screen.transform=frame
    screen.name="Chart" if navigation else "Odometer"
    screen.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(screen)
    return m

func _build_interior() -> void:
    _part["CabLiner"].material_override=_inside
    _load("inner",_detail,_inside)
    _load("dashboard",_detail,_inside)
    var origin:=Vector3(-.476,1.594,-.895)
    var i:=0
    for key in ["OilEmit","SpeedEmit","TachEmit","FuelEmit"]:
        var offset:=Vector3([-.262,-.128,.128,.262][i],0.,.0378)
        _clocks.append(_pivot(key,origin+_face*offset))
        i+=1
    _meter=_lcd(_detail,Transform3D(_face,origin+_face.z*.0457),Vector2(.078,.076),false)
    var centre:=Vector3(.032,1.623,-.851)+_map_frame*Vector3(-.012,.001,.0457)
    var holder:=_mark("map",centre)
    holder.basis=_map_frame
    _map_mat=_lcd(holder,Transform3D.IDENTITY,Vector2(.260,.160),true)
    set_map(_ref)

func _instruments(options:Dictionary,speed:float) -> void:
    var fuel:=clampf(float(options.get("fuel",.82)),0.,1.)
    var readings:=[(_oil+20.)/160.,_v*.06,_rpm*.00025,fuel]
    for i in 4:
        _clocks[i].basis=Basis(_face.z,deg_to_rad(128.-256.*clampf(readings[i],0.,1.)))
    var dim:=clampf(float(options.get("dimmer",1.)),0.,1.)
    var live:=maxf(_motor,1. if options.get("aux_power",false) else 0.)
    var intensity:=live*dim
    _gain("DialEmit",.94*intensity)
    for key in ["OilEmit","SpeedEmit","TachEmit","FuelEmit"]:
        _gain(key,1.42*intensity)
    _gain("EngineEmit",1.97*_motor)
    _gain("BeamEmit",2.14 if options.get("lights",false) else 0.)
    _gain("BrakeEmit",2.32 if options.get("brake",false) else 0.)
    _meter.set_shader_parameter("speed",_v*3.6)
    _meter.set_shader_parameter("rpm",_rpm)
    _meter.set_shader_parameter("gear",-1. if options.get("reverse",speed<-.15) else (1. if speed>.11 else 0.))
    _meter.set_shader_parameter("power",intensity)
    var g:=global_basis.z if is_inside_tree() else basis.z
    _map_mat.set_shader_parameter("heading",atan2(-g.x,g.z))
    _map_mat.set_shader_parameter("charge",fuel)
    _map_mat.set_shader_parameter("power",intensity)

const WHEEL_CENTRE := Vector3(-.476,1.438,-.609)
const WHEEL_RADIUS := .184
const FOREARM := .308
const UPPER_ARM := .348
var _wheel: Node3D
var _driving: Node3D
var _skeleton: Skeleton3D
var _rim:=Basis(Vector3.RIGHT,deg_to_rad(-23.))
var _hand_joints: Array[Vector2i]=[]
var _bind: Array[Basis]=[]

func _build_driver() -> void:
    _load("steering",_detail,_inside)
    _wheel=_pivot("Wheel",WHEEL_CENTRE)
    _driving=_load("gloves",_detail,_inside)
    var bones:=_driving.find_children("*","Skeleton3D",true,false)
    if not bones.is_empty():
        _skeleton=bones.front() as Skeleton3D
    for key in ["L","R"]:
        var wrist:=_skeleton.find_bone("Wrist"+key)
        var elbow:=_skeleton.find_bone("Elbow"+key)
        _hand_joints.append(Vector2i(wrist,elbow))
        _bind.append(_skeleton.get_bone_global_rest(wrist).basis.orthonormalized())
        _bind.append(_skeleton.get_bone_global_rest(elbow).basis.orthonormalized())
        _hands.append(_part["Grip"+key])
        for name0 in ["Grip"+key,"Sleeve"+key]:
            var m:=_part[name0]
            m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
            m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            m.ignore_occlusion_culling=true
            m.lod_bias=16.
            if name0.begins_with("Sleeve"):
                m.custom_aabb=AABB(Vector3(-1.08,1.11,-.81),Vector3(1.24,.84,1.1))

func _drive_pose(show_driver:bool) -> void:
    _wheel.basis=Basis(_rim.z,_angle)
    _driving.visible=show_driver
    if not show_driver:
        return
    # Wrist follows the leather grip exactly. The elbow pole is low and to the outside.
    for j in 2:
        var s:=float(2*j-1)
        var turn:=_angle+(deg_to_rad(32.) if j else deg_to_rad(-35.))
        var grip:=_rim*Basis(Vector3.BACK,turn)
        var centre:=WHEEL_CENTRE+grip.x*(s*WHEEL_RADIUS)
        _hands[j].transform=Transform3D(grip,centre)
        var wrist:=centre+grip*Vector3(.00516*s,-.031,.07116)
        var shoulder:=Vector3(EYE.x+s*.192,1.751,.009)
        var axis:=(shoulder-wrist).normalized()
        var reach:=clampf(wrist.distance_to(shoulder),.123,FOREARM+UPPER_ARM-.002)
        var projection:=(reach*reach+FOREARM*FOREARM-UPPER_ARM*UPPER_ARM)/(2.*reach)
        var bend:=sqrt(maxf(0.,FOREARM*FOREARM-projection*projection))
        var pole:=Vector3(1.32*s,-.71,.19).slide(axis).normalized()
        var elbow:=wrist+axis*projection+pole*bend
        var arm:=(elbow-wrist).normalized()
        var upper:=(shoulder-elbow).normalized()
        var normal:=grip*Vector3(-s*.34,.918,.17)
        var right:=normal.cross(arm).normalized()
        var lower:=Basis(right,arm.cross(right),arm)
        var high:=Basis(Quaternion(arm,upper))*lower
        var joints:=_hand_joints[j]
        _skeleton.set_bone_global_pose(joints.x,Transform3D(lower*_bind[j*2],wrist))
        _skeleton.set_bone_global_pose(joints.y,Transform3D(high*_bind[j*2+1],elbow))

const LIGHT_AXIS := Vector3(0.,2.590,-1.255)
var _spot_turn: Node3D
var _spot_tilt: Node3D
var _blades: Array[Node3D]=[]
var _glass_frame := Basis(Vector3.RIGHT,atan(.262))
var _clean := .0
var _blade_cycle := .0
var _wash_rate := .0
var _map_light: OmniLight3D
var _legs: Node3D
var _pedals: Array[Node3D]=[]
var _feet: Array[Node3D]=[]
var _pedal_angle:=[0.,0.]

func _build_fixtures() -> void:
    _load("fixtures",_detail,_hardware)
    _spot_turn=_pivot("SpotYaw",LIGHT_AXIS)
    _spot_tilt=_pivot("SpotHead",LIGHT_AXIS)
    var lens:=_part["SpotEmit"]
    lens.owner=null
    lens.reparent(_spot_tilt,false)
    lens.position-=LIGHT_AXIS
    _mark("spot",Vector3(0,0,-.142),_spot_tilt)
    var wind:=Vector3(0,1.928,-1.266)
    for j in 2:
        var p:=wind+_glass_frame*Vector3(.170*(2*j-1),-.455,0)
        _blades.append(_pivot("WiperR" if j else "WiperL",p))
    _map_light=OmniLight3D.new()
    _map_light.position=Vector3(-.281,1.802,-.583)
    _map_light.omni_range=1.221
    _map_light.omni_attenuation=1.843
    _map_light.light_color=Color("99dfdd")
    _map_light.shadow_enabled=false
    _map_light.light_specular=.13
    _map_light.visible=false
    _detail.add_child(_map_light)
    _legs=_load("legs",_detail,_inside)
    for key in ["Brake","Throttle"]:
        var x:float=-.476+(.139 if key=="Throttle" else -.139)
        _pedals.append(_pivot(key+"Pedal",Vector3(x,1.382,-1.267)))
        _feet.append(_pivot(key+"Shoe",Vector3(x,1.162,-.695)))
    for name0 in ["Legs","BrakeShoe","ThrottleShoe"]:
        _part[name0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _part[name0].gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _fixtures(dt:float,options:Dictionary,seated:bool) -> void:
    var yaw:=float(options.get("spot_yaw",0.))
    var pitch:=clampf(float(options.get("spot_pitch",-.085)),-.41,.648)
    _spot_turn.basis=Basis(Vector3.UP,yaw)
    _spot_tilt.basis=_spot_turn.basis*Basis(Vector3.RIGHT,pitch)
    var lamps:=bool(options.get("lights",false))
    var beacon:=bool(options.get("beacon",false))
    _gain("SpotEmit",5.6 if options.get("spot",false) else 0.)
    _gain("WorkEmit",3.22 if options.get("work_lights",lamps) else 0.)
    _gain("ClearEmit",1.73 if options.get("brake",false) else .54 if lamps else 0.)
    _gain("BeaconEmit",.14+pow(maxf(0.,sin(_clock*TAU*1.59)),4.)*3.7 if beacon else 0.)
    _map_light.visible=seated and bool(options.get("real_lights",true)) and _motor>.01
    _map_light.light_energy=.087*_motor*clampf(float(options.get("dimmer",1.)),.0,1.)
    # Finish the current stroke on switch-off and park both wipers low.
    var command:=clampf(float(options.get("wipers",0.)),0.,1.)
    if command>.01 or _blade_cycle>0.:
        _wash_rate=lerpf(_wash_rate,.34+.88*command,1.-exp(-dt*13.))
        var cycle:=_blade_cycle+dt*_wash_rate
        if cycle>=.5:
            _clean=1.
        _blade_cycle=0. if command<=.01 and cycle>=1. else fposmod(cycle,1.)
    else:
        _clean=move_toward(_clean,0.,dt*.12)
    var a:=.115+.761*(1.-cos(_blade_cycle*TAU))
    var b:=.115+.761*(1.-cos((_blade_cycle-.013*sin(PI*_blade_cycle))*TAU))
    _blades[0].basis=Basis(_glass_frame.z,-a)
    _blades[1].basis=Basis(_glass_frame.z,b)
    _front.set_shader_parameter("sweep",Vector2(a,b))
    _front.set_shader_parameter("washed",_clean)
    var visible_legs:=seated and bool(options.get("legs",options.get("hands",true)))
    _legs.visible=visible_legs
    var stop:=bool(options.get("brake",false))
    var throttle:=float(options.get("throttle",clampf((_rpm-745.)/2180.,0.,1.)))
    var controls:=[1. if stop else .0,0. if stop else clampf(absf(throttle),0.,1.)]
    for j in 2:
        _pedal_angle[j]=lerpf(_pedal_angle[j],controls[j],1.-exp(-dt*11.))
        _pedals[j].rotation.x=-.113*_pedal_angle[j]
        _feet[j].rotation.x=-.127*_pedal_angle[j]

var _was_seated := false
var _last_gain: Dictionary[String,float]={}
var _ground_meshes: Array[GeometryInstance3D]=[]

func _prepare_lod() -> void:
    _far=_load("far",self,_hardware)
    _far.visible=false
    _hitch.reparent(_body,false)
    _spot_tilt.reparent(_body,false)
    # From the fixed eye point the undercarriage is entirely below the sealed floor.
    for child in _under.find_children("*","GeometryInstance3D",true,false):
        _ground_meshes.append(child as GeometryInstance3D)

func _lod(options:Dictionary,seated:bool) -> bool:
    var old:=_close
    var mode:=String(options.get("lod","auto"))
    var distance:=0.
    if is_inside_tree():
        var cam:=get_viewport().get_camera_3d()
        if cam:
            distance=cam.global_position.distance_to(global_position)
    if seated or mode=="near":
        _close=true
    elif mode=="far":
        _close=false
    else:
        _close=distance< (31. if _close else 26.)
    if old!=_close:
        _far.visible=not _close
        _detail.visible=_close
        _under.visible=_close
        _anchors["map"].visible=_close
        for key in ["SpotHead","SpotEmit","Hook","HookGate"]:
            _part[key].visible=_close
    if _was_seated!=seated:
        for item in _ground_meshes:
            item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if seated else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        _was_seated=seated
    return old!=_close

var _rear_stage: SubViewport
var _rear_camera: Camera3D
var _rear_unit: Node3D
var _rear_display: ShaderMaterial
var _refresh := .0

func _build_rear() -> void:
    var camera_mount:=_mark("rear",Vector3(.0,2.408,.826))
    camera_mount.rotation=Vector3(deg_to_rad(-15.4),PI,0.)
    var t:=Basis(Vector3.UP,deg_to_rad(-17.))
    _rear_unit=_node(_detail,"RearMonitor",Vector3(0.,2.249,-1.001)+t.z*.0346)
    _rear_unit.basis=t
    _rear_display=_lcd(_rear_unit,Transform3D.IDENTITY,Vector2(.283,.077),false)
    _rear_display.set_shader_parameter("video",true)
    _rear_unit.visible=false

func _rear_feed(dt:float,speed:float,options:Dictionary,seated:bool) -> void:
    var requested:=bool(options.get("rear_view",options.get("reverse",speed<-.15)))
    if not seated or not requested or not is_inside_tree() or DisplayServer.get_name()=="headless":
        _rear_unit.visible=false
        _refresh=0.
        return
    if not _rear_stage:
        _rear_stage=SubViewport.new()
        _rear_stage.name="RearCamera"
        _rear_stage.size=Vector2i(352,100)
        _rear_stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
        _rear_stage.disable_3d=false
        _rear_stage.gui_disable_input=true
        _rear_stage.positional_shadow_atlas_size=0
        add_child(_rear_stage)
        _rear_camera=Camera3D.new()
        _rear_camera.near=.045
        _rear_camera.far=78.
        _rear_camera.fov=32.
        _rear_stage.add_child(_rear_camera)
        _rear_display.set_shader_parameter("chart",_rear_stage.get_texture())
    _rear_unit.visible=true
    _refresh-=dt
    if _refresh<=0.:
        _refresh=1./clampf(float(options.get("rear_hz",10.)),3.,30.)
        _rear_camera.global_transform=_anchors["rear"].global_transform
        var host:=get_viewport().get_camera_3d()
        if host:
            _rear_camera.environment=host.environment
            _rear_camera.cull_mask=host.cull_mask
        _rear_stage.render_target_update_mode=SubViewport.UPDATE_ONCE

const TAIL_AXLE := Vector3(0.,1.112,2.246)
const HOOK_OFFSET := Vector3(.013,-.104,.010)
var _doors: Array[Node3D]=[]
var _door_glass: Array[Node3D]=[]
var _tailgate: Node3D
var _keeper: Node3D
var _wire: MultiMesh
var _lead: MultiMeshInstance3D

func _build_access() -> void:
    for j in 2:
        var side:="R" if j else "L"
        var s:=float(2*j-1)
        var axle:=Vector3(1.074*s,1.346,-.960)
        var door:=_pivot("Door"+side,axle)
        _doors.append(door)
        _door_glass.append(_pivot("Pane"+side,axle))
        var liner:=_part["Liner"+side]
        liner.owner=null
        liner.reparent(door,false)
        liner.position-=axle
        liner.material_override=_inside
        _mark("door_"+side.to_lower(),Vector3(1.144*s,1.391,.315)-axle,door)
    _tailgate=_pivot("Tailgate",TAIL_AXLE)
    _mark("tailgate",Vector3(0.,1.565,2.318)-TAIL_AXLE,_tailgate)
    _keeper=_pivot("HookGate",Vector3(.0,.717,2.468))
    _keeper.reparent(_hitch,false)
    _keeper.position-=HOOK
    _part["WinchSegment"].visible=false
    _lead=MultiMeshInstance3D.new()
    _lead.name="Reeving"
    _wire=MultiMesh.new()
    _wire.transform_format=MultiMesh.TRANSFORM_3D
    _wire.mesh=_part["WinchSegment"].mesh
    _wire.instance_count=96
    _wire.visible_instance_count=0
    _lead.multimesh=_wire
    _lead.material_override=_hardware
    _body.add_child(_lead)

func _access(options:Dictionary) -> void:
    for j in 2:
        var key:="door_r" if j else "door_l"
        var f:=smoothstep(0.,1.,float(options.get(key,0.)))
        _doors[j].rotation.y=deg_to_rad(72.)*(2*j-1)*f
        _door_glass[j].rotation.y=_doors[j].rotation.y if _close else 0.
        _door_glass[j].visible=bool(options.get("glass",true))
    _tailgate.rotation.x=PI*.5*smoothstep(0.,1.,float(options.get("tailgate",0.)))
    _keeper.rotation.z=-.81*clampf(float(options.get("hook_open",0.)),0.,1.)
    _hitch.position=HOOK
    _lead.visible=false
    if not options.get("winch_target") is Vector3:
        return
    var target:Vector3=options["winch_target"]
    var span:=target-HOOK
    if not target.is_finite() or span.length()<=HOOK_OFFSET.length()+.004:
        return
    # The hook eye is the pickup pivot. The host can place the wire end on a moving object.
    var roll:=1.23*smoothstep(.114,.529,span.length())
    _hitch.basis=Basis(span.normalized(),roll)*Basis(Quaternion(HOOK_OFFSET.normalized(),span.normalized()))
    _hitch.position=target-_hitch.basis*HOOK_OFFSET
    var finish:=_hitch.position
    var extent:=finish.distance_to(HOOK)
    var count:=clampi(ceili(extent/.124),1,96)
    var slack:=clampf(float(options.get("winch_slack",0.)),0.,minf(extent*.15,.84))
    _wire.custom_aabb=AABB(HOOK,Vector3.ZERO).expand(finish).grow(.056+slack)
    _wire.visible_instance_count=count
    var a:=HOOK
    for j in count:
        var f:=float(j+1)/count
        var b:=HOOK.lerp(finish,f)-Vector3.UP*(4.*slack*f*(1.-f))
        var z:=(b-a).normalized()
        var x:=(Vector3.UP if absf(z.y)<.98 else Vector3.RIGHT).cross(z).normalized()
        var frame:=Basis(x,z.cross(x),(b-a)/.124)
        _wire.set_instance_transform(j,Transform3D(frame,a))
        a=b
    _lead.visible=true
