extends RefCounted
## Road, ridge and coastline share one cross-section mesh. Deck surfaces are
## independent strips so that waves and the underside are visible through the gap.
const Survey=preload("res://travel/iceway/survey.gd")
const Plots=preload("res://travel/iceway/plots.gd")
const WINDPACK=preload("res://travel/iceway/spindrift.png")
const SHINGLE=preload("res://travel/iceway/scree.png")
const ROAD=preload("res://travel/iceway/highway.gdshader")
const STRATUM=preload("res://travel/iceway/outcrop.gdshader")
const STEEL=preload("res://assets/structure/sk_deck_albedo.png")
const LAYERS=preload("res://assets/surfaces/ice_wall.png")
const RIBS:=64
const SPAN:=2.
var parent:Node3D
var road:Survey
var site:Plots
var side:=PackedFloat32Array()
var snow:=FastNoiseLite.new()
var rock:=FastNoiseLite.new()
var shelf:=ShaderMaterial.new()
var granite:=ShaderMaterial.new()
var crust:=ShaderMaterial.new()
var land:=ShaderMaterial.new()
var span:=ShaderMaterial.new()
var random:=RandomNumberGenerator.new()
var cuttings:=false
var salt:=false
var shafts:=[]
var verts:=0
var tris:=0

func build(root:Node3D,plots:Plots) -> void:
    site=plots
    road=site.route
    salt=road.code=="moraine"
    cuttings=road.code=="quarry"
    parent=Node3D.new()
    root.add_child(parent)
    parent.name="Iceway"
    for m in [land,span]:
        m.shader=ROAD
        m.set_shader_parameter("shingle",SHINGLE)
        m.set_shader_parameter("windpack",WINDPACK)
        m.set_shader_parameter("steel",STEEL)
        m.set_shader_parameter("bridge",m==span)
    for m in [shelf,granite,crust]:
        m.shader=STRATUM
        m.set_shader_parameter("layers",LAYERS)
        m.set_shader_parameter("shingle",SHINGLE)
        m.set_shader_parameter("fines",WINDPACK)
        m.set_shader_parameter("mineral",1. if m==granite else .27 if m==shelf else .0)
        m.set_shader_parameter("snowfall",.31 if m==crust else -.17 if m==granite else -.02)
        m.set_shader_parameter("surface",Survey.SEA)
        m.set_shader_parameter("wet",.83)
    random.seed=road.survey_seed*23
    snow.seed=road.survey_seed
    snow.frequency=.0137
    snow.fractal_octaves=4
    rock.seed=road.survey_seed+337
    rock.frequency=.164
    rock.fractal_octaves=3
    var right:=[.68,1.34,2.02,2.75,3.41,3.95,4.38,4.86,5.39,6.,6.65,7.45,8.49,9.77,11.2,12.74,13.77,15.42,16.85,18.34,19.95,21.72,23.26,24.88,26.34,28.33,30.41,33.46,37.3,43.,50.,61.,74.,93.,118.,146.,183.,231.,298.,390.,568.,802.]
    for i in range(right.size()-1,-1,-1):side.append(-right[i])
    side.append(.0)
    side.append_array(PackedFloat32Array(right))
    for a in road.works:
        var w:=43. if a.key in ["ore","north","weather","garage","hab","quay","harbor","gantry","gallery"] else 24.
        shafts.append([a.s,w,a.d])
    for a in road.decks:shafts.append([.5*(a[0]+a[1]),.5*(a[1]-a[0])+13.,a[2]])
    var distance:=int(road.length)
    for start in range(-256,distance+257,RIBS*2):
        _fill(start)
    for a in road.decks:_bridge(a)
    _outcrops()
    _erratics()

func animate(tr:Transform3D,weather:float,time:float) -> void:
    var hit:=Vector4(tr.origin.x,tr.origin.z,tr.basis.x.x,tr.basis.x.z)
    for m in [land,span]:
        m.set_shader_parameter("carrier",hit)
        m.set_shader_parameter("wind",weather)
        m.set_shader_parameter("age",time)

func _shore(s:float) -> float:
    if salt:
        return 11.+23.*smoothstep(4086.,4322.,s)
    return 13.+54.*(1.-smoothstep(45.,219.,s))

func _dock(s:float) -> float:
    if cuttings:return .0
    if salt:return smoothstep(3022.,3211.,s)
    return (1.-smoothstep(178.,478.,s))+smoothstep(1401.,1541.,s)*(1.-smoothstep(1937.,2156.,s))

func _apron(s:float) -> float:
    if cuttings and s>1191. and s<1481.:
        return smoothstep(1191.,1268.,s)*(1.-smoothstep(1421.,1481.,s))
    return (1.-smoothstep(58.,114.,s))+smoothstep(road.length-181.,road.length-66.,s)

func _padding(s:float) -> Vector2:
    var amount:=Vector2.ZERO
    for a in shafts:
        var square:=1.-smoothstep(a[1]*.59,a[1],absf(s-a[0]))
        if a[2]<=.0:amount.x=maxf(amount.x,square)
        if a[2]>=.0:amount.y=maxf(amount.y,square)
    return amount

func _channel(s:float) -> float:
    for a in road.decks:
        if s<a[0] or s>a[1]:continue
        return minf(smoothstep(a[0],a[0]+9.,s),1.-smoothstep(a[1]-9.,a[1],s))
    return .0

func _fill(start:float) -> void:
    var width:=side.size()
    var n:=(RIBS+1)*width
    var vertex:=PackedVector3Array()
    var normal:=PackedVector3Array()
    var colors:=PackedColorArray()
    var coords:=PackedVector2Array()
    var mask:=PackedVector2Array()
    var index:=PackedInt32Array()
    vertex.resize(n)
    normal.resize(n)
    colors.resize(n)
    coords.resize(n)
    mask.resize(n)
    index.resize(RIBS*(width-1)*6)
    var at:=0
    var ii:=0
    for j in RIBS+1:
        var s:=start+j*SPAN
        var center:=road.centre(s)
        var dir:=road.right(s)
        var camber:=road.read(road.bank,s)
        var gap:=road.read(road.branch,s)
        var edges:=road.margins(s)
        var half:=road.lane_width(s)
        var sea:=_dock(s)
        var deck:=_channel(s)
        var shore:=_shore(s)
        var gravel:=road.read(road.surface,s)
        var glaze:=road.read(road.glaze,s)
        var yard:=_apron(s)
        var flat:=_padding(s)
        var gutter:=sin(.299*s)*.011
        var split_:=absf(gap)>.97
        var span_:=17.1 if cuttings or salt else 11.2
        for i in width:
            var d:=side[i]
            var ad:=absf(d)
            var x:=clampf(d,-46.,46.)
            var pos:=center+dir*x+Vector3(d-x,.0,.0)
            var edge:=maxf(-edges.x-d,d-edges.y)
            if split_:edge=minf(edge,absf(d-gap)-half)
            var lane:=minf(ad,absf(d-gap))
            var crown:=minf(1.,lane*.22)
            pos.y+=camber*clampf(d,-26.,26.)-.082*crown*crown+.014*gravel*sin(.571*s+.87*d)+gutter-.004
            var rock_face:=.0
            if edge>-.43:
                var n1:=snow.get_noise_2d(pos.x,pos.z)
                var n2:=rock.get_noise_2d(pos.x,pos.z)
                var apron:=maxf(yard,flat[int(d>.0)])
                var outer:=smoothstep(.7,4.8,edge)
                var frost:=smoothstep(-.37,1.46,edge)
                var bank:=frost*(.409+.279*n2+.368*n1+sin(s*.173+d*.083)*.054)
                bank*=1.-.85*apron
                var pause:=smoothstep(18.,54.,ad)
                var uplands:=smoothstep(3.8,33.,edge)*(1.-apron*(1.-pause))
                var cliff:=smoothstep(3.8,10.6,edge)*smoothstep(.11,.54,n1+.19)*uplands
                var spur:=(absf(n1)*span_+n2*1.9)*uplands
                spur+=cliff*span_*.42+(10.+span_*1.28*n1+n2*6.)*smoothstep(53.,169.,ad)
                pos.y+=bank+outer*(.233*n2+.25*n1-.139)*(.11+.89*(1.-apron))+spur
                rock_face=clampf(.84*cliff+.273*uplands*(gravel+.631*n1),.0,1.)
                if d>shore-2. and sea>.0:
                    var shore_mix:=sea*smoothstep(shore-2.,shore+(13. if salt else 24.)+3.*n1,d)
                    pos.y=lerpf(pos.y,Survey.SEA-6.76+n2*2.34,shore_mix)
                    rock_face=maxf(rock_face,shore_mix)
            if deck>.0:
                var void_:float=deck*(1.-smoothstep(32.,54.,ad))
                pos.y=lerpf(pos.y,Survey.SEA-4.871 if s>2600. or not salt else 2.45,void_)
                rock_face=maxf(rock_face,void_)
            vertex[at]=pos
            coords[at]=Vector2(d,s)
            mask[at]=Vector2(gap,edge)
            colors[at]=Color(gravel,glaze,yard,rock_face)
            if j<RIBS and i<width-1:
                index[ii]=at
                index[ii+1]=at+width
                index[ii+2]=at+1
                index[ii+3]=at+width
                index[ii+4]=at+width+1
                index[ii+5]=at+1
                ii+=6
            at+=1
    for a in n:
        var l:=a-1 if a%width>0 else a
        var r:=a+1 if a%width<width-1 else a
        var back:=a-width if a>=width else a
        var fwd:=a+width if a<n-width else a
        normal[a]=(vertex[r]-vertex[l]).cross(vertex[fwd]-vertex[back]).normalized()
    _draw(vertex,normal,coords,mask,colors,index,land,start)

func _draw(v:PackedVector3Array,n:PackedVector3Array,uv:PackedVector2Array,u2:PackedVector2Array,c:PackedColorArray,idx:PackedInt32Array,mat:Material,s:float) -> void:
    var mesh:=ArrayMesh.new()
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=v
    arrays[Mesh.ARRAY_NORMAL]=n
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_TEX_UV2]=u2
    arrays[Mesh.ARRAY_COLOR]=c
    arrays[Mesh.ARRAY_INDEX]=idx
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh.surface_set_material(0,mat)
    verts+=v.size()
    tris+=int(idx.size()/3.)
    var stone:=MeshInstance3D.new()
    parent.add_child(stone)
    stone.mesh=mesh
    stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mat==span else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _bridge(parts:Array) -> void:
    var v:=PackedVector3Array()
    var n:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var mask:=PackedVector2Array()
    var c:=PackedColorArray()
    var idx:=PackedInt32Array()
    var at:=0
    var w:float=parts[3]*.5
    for seg in range(parts[0]-1,parts[1]+2):
        var s:=float(seg)
        for i in 7:
            var d:=w*(float(i)/3.-1.)+float(parts[2])
            v.append(road.point(s,d,.008))
            n.append(road.frame(s,d).y)
            uv.append(Vector2(d,s))
            mask.append(Vector2(parts[2],absf(d-parts[2])-w))
            c.append(Color(.31,.38 if salt and s<2200. else .76,.0,.0))
            if seg<parts[1]+1 and i<6:
                idx.append_array(PackedInt32Array([at,at+7,at+1,at+7,at+8,at+1]))
            at+=1
    _draw(v,n,uv,mask,c,idx,span,parts[0])

func r(a:float,b:float) -> float:
    return random.randf_range(a,b)

func _shore_point(s:float,d:float,h:float) -> Vector3:
    var x:=clampf(d,-46.,46.)
    var q:=road.centre(s)+road.right(s)*x+Vector3(d-x,h,.0)
    return q

func _outcrops() -> void:
    # A steep quarry is confined by parallel buttresses. The ice plateau has
    # low wind-cut shelves, a few broad peaks, and short rafts of sea ice.
    for edge in [-1.,1.]:
        var sign_:float=edge
        var s:=-286.
        while s<road.length+296.:
            s+=r(103.,157.)
            var shelf_edge:=sign_>.0 and _dock(s)>.49
            var d:=sign_*r(163.,263.)
            var scale_:=Vector3(r(.94,1.34),r(1.13,1.94),r(.84,1.12))
            if salt or cuttings:scale_.y*=1.42
            if shelf_edge:d=sign_*r(216.,554.)
            var q:=_shore_point(s,d,r(-11.,2.))
            var t:=Transform3D(Basis(Vector3.UP,PI*.5+r(-.21,.19)).scaled_local(scale_),q)
            var mat:=granite if (cuttings or salt) and random.randf()<.74 else shelf
            site.model("@spur_"+str(random.randi_range(0,3)),s,t,1032.,false,mat)
        s=-96.
        while s<road.length+156.:
            s+=r(14.,34.7)
            var left:=road.read(road.branch,s)*sign_
            var rim:=maxf(11.,left+8.)
            var clear:=_padding(s)[int(sign_>.0)]>.21 or _apron(s)>.05
            var coastal:=sign_>.0 and _dock(s)>.34
            if coastal:
                if _dock(s)>.87:
                    for i in random.randi_range(1,4):
                        var q:=_shore_point(s+r(-12.,12.),r(_shore(s)+21.,137.),.0)
                        q.y=Survey.SEA+r(-.43,-.062)
                        var m:String="geology/pan_"+["a","b","c"][i%3]
                        var k:=r(.57,1.91)
                        site.model(m,s,Transform3D(Basis(Vector3.UP,r(-PI,PI)).scaled_local(Vector3(k,r(.79,2.13),k)),q),540.,false,shelf)
                continue
            if clear:rim+=31.
            var wall:=salt or cuttings
            var d:=sign_*(rim+r(12.,37.))
            var hazard:=absf(road.read(road.bends,s))
            var broad:=r(.668,1.24)*(1.-clampf(hazard*11.,.0,.25))
            var tall:=r(.72,1.39) if wall else r(.31,.91)
            if s<528. and not wall:tall*=.61
            var q:=_shore_point(s,d,-1.41+r(-3.7,.3))
            var rot:=road.frame(s,.0,false)*Basis(Vector3.UP,PI*.5+r(-.26,.26))
            var t:=Transform3D(rot.scaled_local(Vector3(broad,tall,r(.74,1.13))),q)
            var kind:="shelf_a" if random.randf()>.47 else "shelf_b"
            if (wall and random.randf()<.113) or random.randf()<.018:kind="spire_a" if random.randf()>.5 else "spire_b"
            site.model("geology/"+kind,s,t,667.,wall and not clear,granite if wall and random.randf()>.11 else shelf)
    # High terminal silhouettes hide the far ends of the valley from chase views.
    for a in [-171.,road.length+163.]:
        for j in range(-2,3):
            var t:=Transform3D(Basis(Vector3.UP,r(-.57,.57)).scaled_local(Vector3(1.34,2.12,1.43)),road.point(a,j*136.,-5.7))
            site.model("@spur_"+str((j+2)%4),a,t,1024.,false,granite if cuttings else shelf)

func _erratics() -> void:
    for edge in [-1.,1.]:
        var sign_:float=edge
        var s:=-62.
        while s<road.length+74.:
            s+=r(4.2,14.)
            if _channel(s)>.0:continue
            var side_id:=int(sign_>.0)
            var berm:=road.margins(s)[side_id]
            berm=maxf(berm,road.read(road.branch,s)*sign_+road.lane_width(s))
            var yard:=_apron(s)>.21 or _padding(s)[side_id]>.54
            var gravel:=road.read(road.surface,s)
            var windy:=road.read(road.drift,s)
            var cap:=random.randf()<.11+.65*windy+.3*(1.-gravel)
            if cap:
                var d:=(berm+r(1.7,3.6))*sign_
                var k:=r(.69,2.12)
                var kind:="snow_crest" if random.randf()>.39 else "snow_long"
                site.item("geology/"+kind,s,d,.051,PI*.5+r(-.22,.22),Vector3(k,r(.76,1.91)*(.48 if yard else 1.),r(.91,1.72)),189.,false,true,crust)
            if yard or (_dock(s)>.48 and sign_>.0):continue
            if random.randf()<.26+.62*gravel:
                var dist:=r(4.18,15.7)
                var k:=minf(dist*.146,r(.25,.98))
                var h:=r(.56,1.83)
                var mat:=granite if random.randf()<gravel+.37 else shelf
                var kind:="scarp" if random.randf()>.51 else "boulder"
                site.item("geology/"+kind,s,(berm+dist)*sign_,-.36,r(-PI,PI),Vector3(k,k*h,k),303.,true,false,mat)
            if random.randf()<gravel*.78+.18:
                for j in random.randi_range(2,7):
                    var ds:=s+r(-2.51,2.51)
                    var k:=r(.057,.86)
                    var d:=(berm+r(.02,3.8))*sign_
                    site.item("geology/"+("chip" if j%2 else "chunk"),ds,d,k*.115+.087,r(-PI,PI),Vector3(k,k,k),87.,false,true,granite)
