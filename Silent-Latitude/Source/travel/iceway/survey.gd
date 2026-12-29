extends RefCounted
## K-26 survey data and elevation profile. One coordinate system is shared by collision,
## route guidance, mesh construction, marker placement and the dashboard chart.
## Station s is horizontal distance in metres. d is positive to the driver's right.
const STEP := 2.
const START := 14.
const SEA := -2.25
const FULL := 0
const WHITE := 1
const GRIT := 2
const BLUE := 3
const DECK := 4
const YARD := 5

var code := ""
var route_name := ""
var survey_seed := 0
var length := 0.
var course := PackedVector3Array()
var heading := PackedFloat32Array()
var bends := PackedFloat32Array()
var surface := PackedFloat32Array()
var width := PackedFloat32Array()
var drift := PackedFloat32Array()
var exposure := PackedFloat32Array()
var forks := []
var works := []
var decks := []
var obstacles := []
var milestones := []
var dangers := []
var stripes := []
var waypoints := []
var gusts := []
var shingle := []
var slicks := []
var turnouts := []
var lamp_posts := []
var loading_s := 0.
var drum_s := 0.
var drum_d := 0.
var gate_s := 0.
var gate_d := 0.
var height_keys := []
var yaw_keys := []
var width_keys := []
var sea_keys := []
var wind_keys := []
var gravel_keys := []
var route_look := PackedFloat32Array()
var bank := PackedFloat32Array()
var branch := PackedFloat32Array()
var paving := PackedInt32Array()
var glaze := PackedFloat32Array()
var tier := PackedFloat32Array()

func setup(value: String) -> void:
    code = value
    match value:
        "traveller":_plateau()
        "quarry":_quarry()
        "moraine":_salt()
        _:push_error("Unknown K-26 survey "+value)
    _sample()
    _checks()

func stop(at: float, lane: float, kind: String, title: String, detail: String, prompt: String, event: String) -> void:
    waypoints.append({"s":at,"d":lane,"kind":kind,"title":title,"detail":detail,"button":prompt,"event":event})

func work(at: float, lane: float, key: String, yaw: float = 0.) -> void:
    works.append({"s":at,"d":lane,"key":key,"yaw":yaw})

func split(a: float, b: float, gap: float, ramp: float, choice: bool, name_: String) -> void:
    forks.append({"a":a,"b":b,"gap":gap,"ramp":ramp,"required":choice,"name":name_})

func block(at: float, lane: float, span: float, kind: String, depth: float = 1.8) -> void:
    obstacles.append({"s":at,"d":lane,"half":span*.5,"type":kind,"depth":depth*.5})

func _plateau() -> void:
    route_name = "长明站   /   旧气象站"
    survey_seed = 1147
    length = 4160.
    # Clockwise turns are positive. Long straights at the ice crossing and in both yards.
    yaw_keys = [[0,0],[81,0],[161,19],[264,21],[388,-24],[460,-26],[605,14],[690,20],
        [805,5],[951,-31],[1028,-32],[1140,-4],[1305,-4],[1400,12],[1475,16],[2033,16],
        [2152,-18],[2214,-23],[2366,-23],[2480,13],[2576,27],[2698,-12],[2781,-13],
        [2889,8],[2994,8],[3104,-14],[3260,-14],[3397,-42],[3488,-46],[3646,6],
        [3761,19],[3880,-11],[3944,-12],[4042,0],[4160,0]]
    height_keys = [[0,8],[114,8],[331,17],[479,12],[746,24],[983,14],[1200,11],[1320,11],
        [1510,5],[1648,4.2],[1900,4.2],[2098,10],[2224,17],[2367,17],[2632,9],[2864,21],
        [3108,37],[3312,33],[3524,46],[3664,49],[3851,42],[4036,53],[4160,53]]
    width_keys = [[0,4.21],[45,4.21],[94,7.65],[146,5.3],[442,4.65],[981,4.33],[1168,4.78],
        [1560,4.57],[1674,3.95],[1870,3.95],[1980,4.53],[2765,4.95],[3156,4.88],
        [3330,4.18],[3636,4.53],[3870,3.94],[4000,5.31],[4070,9.1],[4160,9.1]]
    wind_keys = [[0,.16],[123,.25],[437,.45],[685,.58],[984,.81],[1258,.39],[1532,.54],
        [1751,.82],[1888,.53],[2195,.29],[2323,.26],[2619,.64],[2861,.96],[3144,.88],
        [3405,.37],[3502,.43],[3730,.95],[3863,.72],[4002,.48],[4160,.24]]
    sea_keys = [[0,.78],[276,.53],[600,0],[1338,0],[1582,.95],[1912,1],[2183,.0],[4160,0]]
    gravel_keys = [[0,.52],[95,.32],[194,.03],[1680,.0],[2111,.06],[2327,.27],[2421,.05],[3914,.04],[4096,.43]]
    slicks = [[389,543,.66],[816,1032,.91],[1457,1677,.87],[1891,2053,.94],[2664,2879,.82],[3230,3591,.69],[3802,3967,.72]]
    split(1462.,2032.,18.,138.,true,"冰裂带")
    split(2764.,3298.,-15.,121.,false,"备用回路")
    turnouts = [[1161,1322,-1,4.1],[2191,2360,1,4.7],[3394,3492,-1,3.8]]
    decks = [[1674,1864,18.,9.2]]
    block(1633.,.0,12.4,"wash")
    block(1910.,.0,12.2,"wash")
    block(924.,3.32,2.36,"truck",5.22)
    block(2522.,-4.04,3.74,"drift")
    block(3430.,-6.5,2.4,"trailer",5.24)
    block(3730.,3.5,2.23,"drift")
    work(14.,0.,"garage")
    work(82.,-18.,"hab")
    work(109.,25.,"tower")
    work(357.,14.,"hut")
    work(665.,-15.,"mast")
    work(1237.,-10.6,"relay")
    work(1390.,18.,"transit")
    work(2272.,10.7,"cache")
    work(2527.,15.,"mast")
    work(3122.,14.,"mast")
    work(3699.,-16.,"transit")
    work(4016.,-19.,"mast")
    work(4115.,-22.,"weather")
    work(4100.,23.,"hab")
    work(4146.,21.,"mast")
    lamp_posts = [[44,162,28],[1192,1296,35],[2184,2374,39],[4000,4160,27]]
    dangers = [[785,952,"路肩有障碍，靠左"],[1444,1640,"前方冰裂，走右侧钢桥"],[1674,1864,"桥面结冰"],[2421,2530,"积雪占道，靠右"],[2814,3214,"横风，间歇白障"],[3678,3743,"右侧雪墙"]]
    stop(614.,.0,"pass","驶出长明站车库","跟随琥珀色反光柱。雪地车可在停车时原地转向。","","first_range")
    stop(1237.,-2.35,"relay","寻找仍在发报的导标","在左侧橙色中继箱旁减速，读取下一座导标。","接收路标信号","live_beacon")
    stop(2272.,2.5,"cache","走钢桥抵达救援物资点","冰裂带向右分流，过桥后在物资橇旁停下。","核对潜水组物资","supply_sled")
    stop(3260.,.0,"pass","穿过雪墙","风口两条车辙都通往坡顶，留意路边闪灯。","","wind_edge")
    stop(4130.,.0,"finish","停靠旧气象站","驶到气象塔前的黄色停车框内，停稳交接。","驻车，进入旧气象站","old_observatory")

func _quarry() -> void:
    route_name = "旧气象站   /   北岬"
    survey_seed = 2819
    length = 4360.
    yaw_keys = [[0,0],[91,0],[216,-27],[331,-37],[453,1],[530,16],[637,12],[769,-39],
        [878,-42],[1015,16],[1102,26],[1212,6],[1438,6],[1543,36],[1649,43],
        [1807,-12],[1935,-34],[2041,-35],[2182,11],[2311,32],[2411,31],[2586,-32],
        [2651,-37],[2833,35],[2963,49],[3100,18],[3255,-45],[3366,-38],[3541,34],
        [3654,32],[3815,-31],[3907,-28],[4043,8],[4168,14],[4237,0],[4360,0]]
    height_keys = [[0,53],[115,53],[362,37],[539,34],[773,24],[886,27],[1094,15],
        [1236,10],[1473,10],[1656,16],[1874,32],[2096,43],[2267,38],[2410,42],[2609,57],
        [2824,73],[2984,71],[3260,86],[3442,76],[3638,79],[3822,65],[4008,59],[4210,56],[4360,56]]
    width_keys = [[0,8.12],[106,6.8],[273,4.64],[506,4.18],[776,4.31],[1029,5.18],
        [1184,5.6],[1274,7.4],[1431,7.4],[1586,4.94],[1936,4.36],[2131,4.63],[2328,4.86],
        [2697,4.92],[2856,4.6],[3038,4.18],[3224,4.85],[3611,4.51],[3972,4.88],[4214,6.14],[4307,9.91]]
    wind_keys = [[0,.39],[325,.31],[486,.59],[678,.37],[985,.22],[1364,.11],[1620,.21],[1873,.53],
        [2025,.27],[2212,.21],[2406,.39],[2620,.65],[2786,.48],[3030,.63],[3310,.31],[3426,.57],[3690,.76],[3968,.28],[4208,.41]]
    sea_keys = [[0,0],[4360,0]]
    gravel_keys = [[0,.59],[121,.28],[305,.19],[618,.63],[1036,.84],[1344,.94],[1657,.89],
        [2024,.72],[2497,.48],[2813,.94],[3273,.68],[3433,.39],[3722,.17],[4114,.32],[4298,.64]]
    slicks = [[189,439,.68],[647,774,.63],[1722,1990,.81],[2391,2541,.62],[2982,3251,.86],[3648,3887,.93]]
    split(454.,769.,-11.7,92.,false,"料场支线")
    split(1828.,2276.,14.6,121.,false,"采石场旧道")
    turnouts = [[961,1081,-1,4.1],[1192,1498,1,5.2],[1247,1470,-1,2.4],[2912,3054,1,4.1],[4092,4194,-1,4.9]]
    loading_s=1350.
    drum_s=1342.8
    drum_d=5.91
    block(loading_s-7.2,drum_d,1.41,"drum",1.49)
    block(731.,3.41,2.4,"mud")
    block(1044.,-5.21,2.61,"truck",5.21)
    block(1623.,-3.97,3.4,"mud")
    block(2019.,-.0,2.11,"mud")
    block(2960.,6.81,2.31,"trailer",5.86)
    block(3498.,3.9,3.08,"drift")
    work(33.,-22.,"weather")
    work(85.,16.,"hut")
    work(379.,19.,"mast")
    work(615.,-29.,"ore")
    work(655.,-31.,"transit")
    work(988.,14.,"hut")
    work(1225.,-26.,"ore")
    work(1280.,19.,"transit")
    work(1347.,0.,"gantry")
    work(1406.,19.,"shed")
    work(1437.,-23.,"hab")
    work(1756.,-18.,"hoops")
    work(1957.,36.,"ore")
    work(2058.,-15.,"pipe")
    work(2459.,16.,"mast")
    work(2709.,-18.,"transit")
    work(2936.,18.,"hut")
    work(3191.,-24.,"mast")
    work(3600.,18.,"mast")
    work(3886.,-11.,"pipe")
    work(4061.,-16.,"transit")
    work(4232.,19.,"tower")
    work(4291.,-20.,"hab")
    work(4330.,22.,"north")
    lamp_posts = [[0,120,31],[1084,1566,33],[1828,2173,42],[2385,2511,39],[2850,3070,43],[4112,4360,31]]
    dangers = [[663,740,"右侧碎石"],[1200,1327,"卷盘在右侧，留出车尾空间"],[1574,1630,"左侧落石"],[1809,2018,"前方落石，建议走右侧支线"],[2675,2828,"长上坡右弯"],[3109,3268,"冰面急弯"],[3441,3506,"右侧积雪"]]
    stop(769.,.0,"pass","沿旧料道下到谷底","沿谷底输送廊寻找黄黑色装卸龙门架。","","valley_entry")
    stop(loading_s,2.04,"load","回收供电卷盘","从卷盘左侧驶过，在黄色框内停稳。让卷盘留在车尾右侧。","接上尾绞盘，吊装卷盘","drum_recovered")
    stop(2255.,.0,"pass","运送卷盘穿过采石场","重载制动距离更长。避开碎石，走右侧旧道。","","quarry_exit")
    stop(3256.,.0,"pass","攀上砾石谷北坡","在发卡弯前提前减速，观察坡顶风向标。","","ridge_pass")
    stop(4332.,1.31,"finish","把电缆送到北岬","驶入天线基座下的装卸区，停车交付卷盘。","驻车，移交供电卷盘","drum_delivered")
func _salt() -> void:
    route_name = "北岬   /   岸边吊机"
    survey_seed = 4973
    length = 4480.
    yaw_keys = [[0,0],[94,0],[172,18],[318,34],[413,21],[550,-6],[649,-8],[822,-8],
        [952,-21],[1049,-25],[1187,-25],[1332,6],[1436,9],[1537,17],[1666,44],
        [1846,16],[2065,16],[2211,-32],[2341,-41],[2504,6],[2592,17],[2726,-4],
        [2931,-4],[3054,31],[3187,48],[3348,-22],[3469,-34],[3678,27],[3799,26],
        [3964,-18],[4010,-19],[4158,6],[4296,0],[4480,0]]
    height_keys = [[0,56],[125,56],[294,41],[471,36],[641,28],[834,27],[1050,32],[1212,32],
        [1371,27],[1540,29],[1689,19],[1840,13],[2092,13],[2224,21],[2396,29],[2630,20],
        [2790,18],[2965,18],[3110,10],[3349,5.1],[3581,4.8],[3769,8],[3951,6],[4219,4.1],[4480,4.1]]
    width_keys = [[0,9.41],[164,5.21],[295,4.76],[481,4.93],[624,5.72],[818,5.16],[1370,4.64],
        [1619,4.16],[1784,4.83],[1841,4.32],[2137,4.3],[2348,4.54],[2648,5.41],[2784,5.48],
        [2950,5.41],[3104,4.69],[3269,4.03],[3721,3.83],[3999,4.61],[4181,5.12],[4311,8.71],[4480,9.94]]
    wind_keys = [[0,.12],[140,.31],[376,.69],[543,.39],[755,.31],[930,.62],[1092,.27],[1312,.21],
        [1543,.42],[1782,.26],[2022,.19],[2386,.54],[2758,.32],[3024,.34],[3320,.7],
        [3458,.91],[3667,.63],[3888,.9],[4135,.48],[4331,.23]]
    sea_keys = [[0,0],[2929,0],[3153,.74],[3433,.94],[3732,1],[4091,.82],[4261,1],[4480,1]]
    gravel_keys = [[0,.69],[184,.23],[502,.09],[614,.28],[959,.77],[1386,.83],[1610,.63],
        [2000,.94],[2234,.74],[2370,.87],[2796,.56],[3105,.17],[3440,.05],[3978,.064],[4231,.43],[4480,.69]]
    slicks = [[189,353,.64],[516,617,.66],[816,982,.56],[1579,1720,.74],[2225,2341,.69],
        [3018,3289,.88],[3414,3722,.91],[3871,4147,.84]]
    split(622.,1531.,-21.6,161.,true,"矿区绕行")
    split(2283.,2715.,14.2,124.,false,"皮带通廊")
    turnouts = [[476,589,1,3.11],[1727,1825,-1,3.8],[2743,2960,1,4.31],[4191,4350,-1,3.1]]
    decks = [[1832,2062,.0,9.48],[3376,3582,.0,8.74]]
    gate_s=1104.
    gate_d=-21.6
    block(794.,.0,13.6,"closed",3.)
    block(1036.,.0,15.4,"rubble",12.)
    block(1342.,.0,13.6,"closed",3.)
    block(gate_s,gate_d,10.8,"gate",.81)
    block(1701.,3.21,2.11,"drift")
    block(2472.,14.2,3.8,"trailer",5.4)
    block(2856.,0.,13.6,"crossing",2.1)
    block(3927.,-3.41,3.31,"drift")
    work(22.,-18.,"north")
    work(76.,22.,"hab")
    work(280.,-17.,"mast")
    work(540.,12.,"hut")
    work(758.,16.,"transit")
    work(861.,13.,"ore")
    work(1038.,-39.,"ore")
    work(1104.,-32.,"gatehouse")
    work(1196.,-37.,"transit")
    work(1380.,18.,"mast")
    work(1629.,-22.,"ore")
    work(1795.,14.,"pipe")
    work(1952.,.0,"gallery")
    work(2120.,-22.,"ore")
    work(2302.,16.,"pipe")
    work(2515.,-19.,"transit")
    work(2760.,20.,"ore")
    work(2856.,17.,"crossing")
    work(2948.,-16.,"transit")
    work(3114.,-18.,"mast")
    work(3668.,-17.,"mast")
    work(4093.,-16.,"hut")
    work(4249.,-20.,"transit")
    work(4330.,-18.,"shed")
    work(4410.,16.,"quay")
    work(4451.,-16.,"harbor")
    lamp_posts = [[0,113,32],[527,797,35],[989,1247,29],[1747,2138,29],[2650,3027,35],[3266,3774,48],[4144,4480,28]]
    dangers = [[431,615,"主路塌方，向左绕行"],[618,808,"左侧进入矿区"],[1011,1104,"矿区横闸"],[1627,1712,"右侧堆雪"],[1804,2041,"通廊限宽"],[2260,2491,"右侧旧道有货车"],[2740,2856,"道口停止线"],[3250,3560,"沿岸横风，桥面结冰"],[3867,3939,"左侧积雪"]]
    stop(605.,.0,"pass","沿盐脊下行","把器材送到岸边。前方主路封闭，留意黄黑绕行牌。","","salt_cut")
    stop(1087.,gate_d,"gate","从矿区旧路绕行","在封路牌前向左，沿旧运输线开到横闸读卡区。","操作横闸","haul_gate")
    stop(2055.,.0,"pass","穿过输送廊","沿弧形棚架下方通过。通廊出口有急弯。","","belt_gallery")
    stop(2838.,.0,"crossing","清空运矿道口","保持在左侧主车辙，停到第二处道口的黄线前。","将矿车移入侧线","clear_wagon")
    stop(3569.,.0,"pass","穿过沿岸栈桥","风从海面吹来，靠中间行驶，注意桥上的冰。","","sea_spray")
    stop(4451.,-.9,"finish","在岸边吊机下交货","跟随港区地面的黄色导引线，停在岸吊工作灯下。","驻车，移交器材","shore_lift")

func _curve(points: Array, s: float) -> float:
    for i in range(1, points.size()):
        if points[i][0]>=s:
            return lerpf(points[i-1][1], points[i][1], smoothstep(points[i-1][0], points[i][0], s))
    return points[-1][1]

func _sample() -> void:
    var n := int(length / STEP) + 1
    for k in n:
        var s := STEP * k
        var angle0 := deg_to_rad(_curve(yaw_keys, s))
        heading.append(angle0)
        var pos := Vector3.ZERO
        if k > 0:
            var mid := .5 * (angle0 + heading[-2])
            pos = course[k - 1] + Vector3(sin(mid), 0., -cos(mid)) * STEP
        pos.y = _curve(height_keys, s)
        course.append(pos)
        width.append(_curve(width_keys,s))
        drift.append(_curve(wind_keys,s))
        exposure.append(_curve(sea_keys,s))
        surface.append(_curve(gravel_keys,s))
        var ice := .0
        for j in slicks:
            if s>j[0] and s<j[1]:
                var ramp := minf((j[1]-j[0])*.27,42.)
                ice = j[2]*minf(smoothstep(j[0],j[0]+ramp,s),1.-smoothstep(j[1]-ramp,j[1],s))
        glaze.append(ice)
        var side := .0
        var direction := .0
        for a in forks:
            if s>=a.a and s<=a.b:
                side = a.gap * smoothstep(a.a,a.a+a.ramp,s) * (1. - smoothstep(a.b-a.ramp,a.b,s))
                if a.required or (code=="quarry" and a.a>1000.):direction=side
        branch.append(side)
        var active := WHITE if surface[-1]<.45 else GRIT
        if ice>.58:active=BLUE
        for j in decks:
            if s>=j[0] and s<=j[1]:active=DECK
        if s<90. or s>length-99. or (code=="quarry" and s>1250. and s<1447.):active=YARD
        paving.append(active)
        route_look.append(direction)
    for k in n:
        var bend := (heading[mini(n-1,k+1)] - heading[maxi(0,k-1)]) / (2.*STEP)
        bends.append(bend)
        bank.append(clampf(-bend*3.57, -.059, .059))
        tier.append((course[mini(n-1,k+1)].y - course[maxi(0,k-1)].y) / (2.*STEP))

func _checks() -> void:
    assert(course.size()>0 and course.size()==paving.size())
    for i in range(1,waypoints.size()):
        assert(waypoints[i].s>waypoints[i-1].s)
    for r in forks:assert(r.b-r.a>=r.ramp*2.)
    for i in course.size():
        assert(absf(bends[i])<.017 and absf(tier[i])<.149)

func read(fields: PackedFloat32Array, s: float) -> float:
    var x := clampf(s/STEP, .0, fields.size()-1.)
    var i := mini(int(x),fields.size()-2)
    return lerpf(fields[i],fields[i+1],x-i)

func centre(s: float) -> Vector3:
    var x := s / STEP
    var i := clampi(int(x),0,course.size()-2)
    return course[i].lerp(course[i+1],x-i)

func forward(s: float) -> Vector3:
    var a := read(heading,s)
    return Vector3(sin(a),0.,-cos(a))

func right(s: float) -> Vector3:
    var a := read(heading,s)
    return Vector3(cos(a),0.,sin(a))

func profile(s: float, d: float) -> float:
    var h := read(bank,s)*d
    var b := read(branch,s)
    var crown := minf(absf(d),absf(d-b))
    var ridge := minf(1.,crown*.22)
    var r := read(surface,s)
    return h-.082*ridge*ridge+r*.014*sin(.571*s+.87*d)+.011*sin(s*.299)

func point(s: float, d: float=.0, above: float=.0) -> Vector3:
    var q := centre(s) + right(s)*d
    q.y += profile(s,d) + above
    return q

func frame(s: float, d: float=.0, incline: bool=true) -> Basis:
    var r := right(s)
    if not incline:return Basis(r,Vector3.UP,-forward(s))
    r.y=read(bank,s)
    r=r.normalized()
    var f := (point(s+1.71,d)-point(s-1.71,d)).normalized()
    var up := r.cross(f).normalized()
    return Basis(r,up,r.cross(up))

func near_lane(s: float, d: float) -> float:
    var gap := read(branch,s)
    return gap if absf(gap-d)<absf(d) else .0

func margins(s: float) -> Vector2:
    var w := read(width,s)
    var result := Vector2(w,w)
    for t in turnouts:
        if s<t[0] or s>t[1]:continue
        var side := int(t[2]>0)
        result[side] += t[3]*smoothstep(t[0],t[0]+34.,s)*(1.-smoothstep(t[1]-34.,t[1],s))
    return result

func lane_width(s: float) -> float:
    return 4.16 if code=="moraine" else 4.29 if code=="traveller" else 4.52

func band(s: float, d: float) -> Vector2:
    var w := margins(s)
    var gap := read(branch,s)
    var a := Vector2(-w.x,w.y)
    if absf(gap) < .003:
        return a
    var b := Vector2(gap-lane_width(s),gap+lane_width(s))
    if a.x <= b.y+2.6 and b.x <= a.y+2.6:
        return Vector2(minf(a.x,b.x),maxf(a.y,b.y))
    return b if absf(gap-d)<absf(d) else a

func guide(s: float) -> float:
    var d := read(route_look,s)
    if code=="quarry" and absf(s-loading_s)<80.:
        d += 2.04*smoothstep(1270.,1331.,s)*(1.-smoothstep(1362.,1420.,s))
    for a in obstacles:
        if a.type not in ["mud","drift","truck"]:continue
        if absf(a.s-s)>57. or absf(a.d-d)>5.1:continue
        var bias := clampf(a.half+2.65-absf(a.d-d),.41,2.05)
        d -= signf(a.d-d)*bias*(1.-smoothstep(7.,54.,absf(a.s-s)))
    return d

func danger(s:float) -> String:
    for z in dangers:
        if s>=z[0] and s<=z[1]:return z[2]
    return ""

func weather(s: float, seconds: float) -> float:
    return clampf(read(drift,s)+.058*sin(seconds*.331+s*.007)+.026*cos(seconds*.911+s*.0123),.0,1.)
