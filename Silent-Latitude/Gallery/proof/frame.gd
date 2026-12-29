extends RefCounted
## Oblique projection is constant across the proof frame and the reference negative.
const Book=preload("res://catalog.gd")
const LABELS:=["第一卷　换班之前","第二卷　设备间","第三卷　安全距离"]
const NUMS:=["01   /   ON DUTY","02   /   IN THE SHOP","03   /   KEEP CLEAR"]
const ROLLS:=[
	"有人给夜班拍了一卷照片，冲出来才发现，没有一张大合影。八次按下快门的声音拼到一起，也算人到齐了。",
	"有两张底片在海水里粘住了。分开以后，在其中一张的背后，还能隐约看见另一个挂环。",
	"每次拍照，镜头总离工作面远一步。直到最后，那个拿相机的人才看见了自己的影子。"
]
const COLOR:=["北窗","钨丝","极夜","漫射"]
const C:=[
	[0,1,1,0.48,188,4,0.96,0,"第一班","宋澈刚办完交接。我说稍微往右一点，他把耳机往右拨了拨。","留意头盔圆形耳罩和面罩的相对位置。"],
	[5,0,0,0.26,122,19,0.921,0,"出车检查","车门上有一排刻痕。我起初以为是冰划的，后来才知道，司机每见一次太阳就在上面刻一道。","驾驶室上沿和履带的透视要一致。"],
	[1,1,0,0.38,162,7,1.238,1,"回话","每次船身撞上碎冰，耳机里都会响一下。艾达能分清哪一下是宋澈在敲话筒。","看耳机和护目镜的距离。"],
	[12,1,1,0.423,12,17,1.46,0,"两次敲击之间","旧水听器的游标总慢半格。这一点对齐以后，原先当作回声的东西就分成了两声。","对比显示屏的四条边。"],
	[8,0,0,0.322,-42,12,0.913,2,"最后一个位置","等人到齐才关舱。谁坐在舱门旁边，谁就要隔着窗子数最后一遍。","观察圆窗和锁舌的相对位置。"],
	[3,2,0,0.544,32,13,0.88,0,"借来的外套","同一件外套经手四个人。有人把名字缝进袖口，另一个人只画了只小鸭子。","从背后的气瓶架入手。"],
	[21,1,0,0.732,-18,10,1.38,1,"收带前","这盘磁带的引带断过。用铅笔轻轻转，听见纸胶带刮过的声音就停。","比一比盘芯高度和磁带厚度。"],
	[2,1,1,0.252,126,17,1.332,0,"冬天的袖章","莉娅嫌合影里看不清队徽，非要补拍一张。这是第一卷的最后一格。","队徽的边缘是参照物。"],
	[6,0,1,0.362,21,19,0.87,2,"两只手","第一只手夹紧时，电流会把另一只手的工作灯压暗一点。","钳口和后方推进器互相遮挡。"],
	[9,0,1,0.52,-107,14,0.861,1,"最后一夹","一整夹钉子刚好够补甲板上的一条裂缝。旧清单上每夹都写着舱号。","看弹匣底部的投影和金属高光。"],
	[7,1,0,0.69,32,18,1.31,3,"深水样本","第一管底泥用来测盐度。第二管一直留在设备间，让后来的人看看那一层白色是什么。","先对齐取样头，再看阴影边缘。"],
	[4,2,2,0.45,145,24,1.371,1,"口述记录","霍尔特把指令念了两次。录到第三遍时，他摘下了手表，放在话筒够不到的地方。","胸前的挂具有一条明亮的边。"],
	[10,1,2,0.42,-59,16,1.146,0,"余压","维修工给压力表换了圈新密封垫。涂上的一点红漆，是借来指甲油点的。","以压力表和上沿的夹角为准。"],
	[11,0,0,0.61,-132,17,0.836,2,"通电试验","电一通，整张检修台都亮了。工程师让我把照明灯关掉，重新拍一次。","注意护罩一线和背景的冷暖。"],
	[22,1,0,0.091,7,7,1.296,3,"登记","这里不照姓名，只照挂钩。只要少一个环，值班员就得去更衣室再看一遍。","看翻牌和环底的垂直关系。"],
	[23,0,1,0.388,37,6,1.108,1,"收工铃","总回收台停下后，过一会儿才能听见铃声。地面的人已经脱了手套，还在等最后一响。","两侧桥架和中央绳索给出纵深。"],
	[13,0,1,0.573,126,18,0.89,0,"跨沟","它过沟的时候先缩低机身。要拍清落脚顺序，就得把相机贴近地面。","腿节的角度和机头高度都很重要。"],
	[14,2,0,0.17,101,38,1.48,2,"抬头","巡航时，扇叶把人呼出的雾卷成一条线。我换了个位置，才把涵道拍全。","对照涵道轮廓和灯色。"],
	[15,0,2,0.725,189,15,0.914,3,"值守","电闸拉下去以后，枪管还会沿俯仰轴往下落。大家都站在它背后。","三脚之间的空隙可以校正水平方向。"],
	[16,1,1,0.496,249,13,1.62,1,"第一道缝","锯盘停转并不能让人马上靠近。等槽里的冰屑落尽，还能听见几声轻响。","看锯盘和滑台的重叠。"],
	[17,0,1,0.568,217,12,0.81,2,"起吊","支撑缸伸到头，顶上有一圈金属突然变得很亮。这一格就拍在那时。","先调作业动作，再校正左右两臂。"],
	[18,0,1,0.515,162,21,0.921,0,"前方留空","两扇护板打开的那一刻，下面露出了铲斗。我是在防护玻璃后面拍的。","双护板之间的夹角提供动作线索。"],
	[19,0,1,0.512,128,7,0.923,3,"放绳","绞盘放绳时大家都仰着脸。照片冲出来以后，我才发现没有把人拍进去。","比较两对旋翼与吊钩的相对高度。"],
	[20,0,1,0.596,164,16,0.987,2,"回收完毕","最后一格有一道漏光。冲相纸的时候我把那条白边留下了，看着像天快要亮了。","六条腿之间的间隙能帮你判断高度。"]
]
static func plate(k:int)->String:return "res://proof/plates/f%02d.jpg"%k
static func entry(k:int)->Dictionary:return Book.ITEMS[C[k][0]]
static func stamp(k:int)->Vector3:return Vector3(C[k][4],C[k][5],C[k][6])
static func target(k:int)->Vector3:
	var point:Array=entry(k).cams[C[k][1]]
	return Vector3(point[0],point[1],point[2])
static func action(piece,k:int,n:int)->void:
	piece.mode(n)
	piece.age=2.071
	piece.seek(C[k][3])
static func light(studio,k:int,n:int)->void:
	studio.design(n)
	studio.place_lights(deg_to_rad(C[k][4]))
static func compose(studio,k:int,at:Vector3,viewport:Vector2,box:Rect2)->Vector2:
	var point:=target(k)
	var h:float=entry(k).cams[C[k][1]][3]*at.z
	var distance:=h/(2.*tan(deg_to_rad(15.68)))
	var yaw:=deg_to_rad(at.x)
	var pitch:=deg_to_rad(at.y)
	var unit:float=studio.unit
	var eye:=point+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	var floor_level:float=studio.ground+.008*unit
	if eye.y<floor_level:eye.y=floor_level
	var focus:Camera3D=studio.focus
	focus.look_at_from_position(eye,point,Vector3.UP)
	var near0:=maxf(.0009,minf(unit*.018,distance*.056))
	var height0:=h*near0/distance*viewport.y/box.size.y
	var middle:=box.get_center()/viewport
	var shift:=Vector2((.5-middle.x)*viewport.aspect(),middle.y-.5)
	focus.set_frustum(height0,height0*shift,near0,unit*128.)
	return focus.unproject_position(point)
static func frame_rect(view:Vector2)->Rect2:
	var h:=minf((view.x-865.)*.75,minf(790.,view.y-311.))
	var w:=h*4./3.
	var x:=maxf(58.,(view.x-w-791.)*.5)
	return Rect2(x,view.y*.5-h*.5-17.,w,h)
