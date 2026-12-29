extends RefCounted
## Night Desk | deterministic reconstruction, one card per watch member.
const Trace=preload("trace.gd")
const TIMECODE:=[6.25,23.81,40.12,61.42,83.06,109.47]
const TRACKS:=[1,1,1,0,2,0]
const SPEEDS:=["9.5","19","38"]
const INITIAL:=[-6,7,-9,4,-7,9]
const REVERSED:=[false,true,false,false,true,true]
const OWNER:=[2,4,1,0,3,5]
const NUMBERS:=["01","02","03","04","05","06"]
const NAMES:=["莉娅·沃德","费恩·沃德","马利克","伊内斯","耿岳","贡纳"]
const DUTY:=["领队","初潜","联络","医护","管线","设备"]
const CARDS:=["第三条航线","试压的那天","院子里的秋千","小一点的月亮","一箱橘子","夜里的雾号","留一盏灯","有人在听"]
const LETTERS:=[
	"女儿把厨房那块花玻璃叫作塔台。\n\n周五最后一班飞机要是晚了，她就拿着两根胡萝卜，站在窗前给人家指挥降落。",
	"昨晚试压，你在玻璃外张着手。我以为你是跟爸爸说再见。\n\n出来才知道，你是在比谁的手指长。再等一年，兴许真能比过我。",
	"搬家的时候没舍得扔那块木板。现在院子里有棵大梧桐，最矮的那根枝丫正合适。\n\n下回我姐来的时候，瞒着她给装上。",
	"小时候停电，我弟怕黑。我就在墙上照个月亮，他把两根手指伸进光里，变一只兔子出来。\n\n这回一起下水，他偷偷带了两节新电池。",
	"箱子还在桌底。过来换药的小孩都说不饿，眼睛却一直往那边瞟。\n\n你下回送夜宵，记得从东门进。门开着，橘子皮的味儿就能飘到整条走廊。",
	"小伙子穿着救生衣来敲我的门。他说我睡着的声音像港口的雾号。\n\n我说，那怎么不回去睡？他说，刚才您不响了，我过来看看。"
]
const NOTE:=[
	"记录员在带盒上画了三架飞机。他说，联络员每讲一次，窗外就多出一座机场。",
	"试压表背面有个铅笔画的手印。画这张卡的人负责管线，他的铜环紧挨在医护那一枚的后面。",
	"这张卡背面的地址涂改了两回。领队说，弟弟在六月搬了家，自己还没去过。",
	"旧课件的开头，领队把手电递给弟弟。到了录音的最后一句，她又改了主意。",
	"原封签上写着「夜班护士收」。值班室留了张便条，请医护把空箱子还给送餐的人。",
	"交班表的背面有同样的笑话。那一晚的设备值班员睡在末铺，铜环号也最大。"
]
const FIRST:=[
	"北岸收报台把夜班的邮袋递给你。里面有六张没署名的画，还有一卷不能正常播放的磁带。",
	"井下的人画了家里的厨房窗。每幅画旁边都夹着一段录音的索引。",
	"今夜你坐第七把椅子。对齐每段录音的两条声纹，再替六张画找到寄信人。"
]
const FAREWELL:=[
	["你在第七张卡上画了一盏灯。","换班时，接线员问，这是谁家的窗。","你指了指对面。天还没亮，玻璃上映着你们两个人。"],
	["第七张卡上，只有一把空椅子。","新来的接线员把它夹在玻璃边。话筒里响起很轻的一声咳嗽。","他拉过椅子，按下了通话键。\n「我在。慢慢说。」"]
]
const WIDTH:=104
const MAX_SHIFT:=12
var found:=[false,false,false,false,false,false]
var offsets:=[]
var reversals:=[]
var rates:=[]
var assigned:=[-1,-1,-1,-1,-1,-1]
var checked:=[false,false,false,false,false,false]
var tries:=0
var nudges:=0
var turns:=0
var listens:=0
var elapsed:=.0
var current:=0
var complete:=false
var choice:=-1
var unlocked:=0
var started:=false
var version:=1
var valid_save:=true
var warning:=""
var streak:=0
var path:=""
var message:=""
var parity:=[]
var alignment:=0.
var visual:=[]
var original:=[]

func _init()->void:
	restart(false)

func restart(keep:=true)->void:
	found.fill(false)
	assigned.fill(-1)
	checked.fill(false)
	rates=[1,1,1,1,1,1]
	offsets=INITIAL.duplicate()
	reversals=REVERSED.duplicate()
	tries=0
	turns=0
	listens=0
	nudges=0
	elapsed=.0
	started=false
	choice=-1
	if not keep:unlocked=0
	complete=false
	current=0
	probe()

func select(slot:int)->void:
	current=posmod(slot,6)
	probe()

func pending(from:=0)->int:
	for j in 6:
		var key:=posmod(from+j,6)
		if not found[key]:return key
	return -1

func pending_mail(from:=0)->int:
	for j in 6:
		var key:=posmod(from+j,6)
		if assigned[key]<0:return key
	return -1

func count()->int:return found.count(true)
func addressed()->int:return 6-assigned.count(-1)
func arrived()->int:return checked.count(true)

func _read(row:Array,v:float)->float:
	if v<0. or v>row.size()-1:return .0
	var i:=clampi(floori(v),0,row.size()-1)
	return lerpf(row[i],row[mini(i+1,row.size()-1)],v-i)/64.

func probe()->void:
	var row:Array=Trace.SAMPLES[current]
	var backwards:bool=reversals[current]
	var offset:int=offsets[current]
	var speed:float=pow(2.,int(rates[current])-int(TRACKS[current]))
	var extent:=float(row.size()-1)*.5
	var sum:=.0
	var dist:=.0
	visual.clear()
	original.clear()
	for j in WIDTH:
		var x:=j-(WIDTH-1)*.5
		var p:=_read(row,x+extent)
		var q:=_read(row,(x-offset)*speed*(-1. if backwards else 1.)+extent)
		dist+=absf(q-p)
		sum+=p+q
		visual.append(q)
		original.append(p)
	alignment=1.-dist/maxf(.0001,sum)

func aligned()->bool:return alignment>.9995
func percentage()->int:return 100 if aligned() else mini(99,roundi(alignment*100.))

func shift(v:int)->void:
	if found[current]:return
	offsets[current]=clampi(int(offsets[current])+v,-MAX_SHIFT,MAX_SHIFT)
	turns+=1
	probe()

func reverse()->void:
	if found[current] or current==0:return
	reversals[current]=not reversals[current]
	turns+=1
	probe()

func speed(step:int=1)->void:
	if found[current] or current<3:return
	rates[current]=posmod(int(rates[current])+step,3)
	turns+=1
	probe()

func reset_signal()->void:
	if found[current]:return
	offsets[current]=INITIAL[current]
	reversals[current]=REVERSED[current]
	rates[current]=1
	probe()

func hint(direct:=false)->String:
	if aligned():return "波形重合了。确认收录这段声音。"
	if rates[current]!=TRACKS[current]:
		return ("带速调到 "+SPEEDS[TRACKS[current]]+" cm/s。") if direct else "比较两排波形的宽度。过宽时调快，过窄时调慢。"
	if reversals[current]:
		return "翻转下方波形的方向，再对齐高峰。" if direct else "找一处最大的峰谷。它在另一条带子的哪一端？"
	if direct:
		return "把下方波形向%s移 %d 格。"%["右" if offsets[current]<0 else "左",absi(offsets[current])]
	return "两排起伏已经相同。向左或向右拨动，让最高点上下对齐。"

func recover()->bool:
	if not aligned():return false
	found[current]=true
	listens+=1
	return true

func assign(to:int)->bool:
	if to<0 or to>=6 or checked[current] or not found[current]:return false
	var occupied:=assigned.find(to)
	if occupied>=0 and checked[occupied]:return false
	if occupied>=0:assigned[occupied]=assigned[current]
	assigned[current]=to
	return true

func inspect()->Array:
	var gained:=[]
	if addressed()<6 or count()<6:return gained
	tries+=1
	for i in 6:
		if assigned[i]==OWNER[i] and not checked[i]:
			checked[i]=true
			gained.append(i)
	return gained

func decide(n:int)->void:
	if n<0 or n>1 or arrived()!=6:return
	choice=n
	complete=true
	unlocked|=1<<n

func encode()->Dictionary:
	return {"edition":version,"active":started,"current":current,"found":found.duplicate(),"offset":offsets.duplicate(),
		"reversed":reversals.duplicate(),"rates":rates.duplicate(),"owner":assigned.duplicate(),"checked":checked.duplicate(),
		"tries":tries,"nudges":nudges,"turns":turns,"listens":listens,"elapsed":elapsed,"choice":choice,"prior":unlocked}

func _valid_num(value,lo:int,hi:int)->bool:
	if typeof(value) not in [TYPE_FLOAT,TYPE_INT]:return false
	return is_finite(value) and float(value)==floorf(value) and value>=lo and value<=hi

func decode(blob:Variant)->bool:
	if typeof(blob)!=TYPE_DICTIONARY or not _valid_num(blob.get("edition"),1,1):return false
	if typeof(blob.get("active"))!=TYPE_BOOL or not _valid_num(blob.get("current"),0,5):return false
	for k in ["tries","nudges","turns","listens"]:
		if not _valid_num(blob.get(k),0,99999999):return false
	if not _valid_num(blob.get("choice"),-1,1) or not _valid_num(blob.get("prior"),0,3):return false
	if typeof(blob.get("elapsed")) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(blob.elapsed) or blob.elapsed<0.:return false
	for k in ["owner","found","offset","rates","reversed","checked"]:
		if typeof(blob.get(k))!=TYPE_ARRAY or blob[k].size()!=6:return false
	var taken:=[]
	for i in 6:
		if typeof(blob.found[i])!=TYPE_BOOL or typeof(blob.checked[i])!=TYPE_BOOL or typeof(blob.reversed[i])!=TYPE_BOOL:return false
		if not _valid_num(blob.owner[i],-1,5):return false
		if not _valid_num(blob.offset[i],-MAX_SHIFT,MAX_SHIFT) or not _valid_num(blob.rates[i],0,2):return false
		if blob.found[i] and (blob.offset[i]!=0 or blob.reversed[i] or blob.rates[i]!=TRACKS[i]):return false
		if i<3 and blob.rates[i]!=1:return false
		if i==0 and blob.reversed[i]:return false
		if blob.owner[i]>=0:
			if taken.has(int(blob.owner[i])) or not blob.found[i]:return false
			taken.append(int(blob.owner[i]))
		if blob.checked[i] and blob.owner[i]!=OWNER[i]:return false
	if blob.choice>=0 and (not blob.checked.all(func(x):return x==true) or (int(blob.prior)&(1<<int(blob.choice)))==0):return false
	for i in 6:
		assigned[i]=int(blob.owner[i])
		offsets[i]=int(blob.offset[i])
		rates[i]=int(blob.rates[i])
		found[i]=blob.found[i]
		reversals[i]=blob.reversed[i]
		checked[i]=blob.checked[i]
	tries=int(blob.tries)
	nudges=int(blob.nudges)
	turns=int(blob.turns)
	listens=int(blob.listens)
	elapsed=float(blob.elapsed)
	choice=int(blob.choice)
	unlocked=int(blob.prior)
	complete=choice>=0
	started=blob.active
	select(int(blob.current))
	return true

func connect_folder(base:String)->void:
	path=base.path_join("展厅记录").path_join("值班席.json")
	for suffix in ["",".bak",".next"]:
		if not FileAccess.file_exists(path+suffix):continue
		var f:=FileAccess.open(path+suffix,FileAccess.READ)
		if not f:continue
		if f.get_length()>131072:
			f.close()
			continue
		var text:=f.get_as_text()
		f.close()
		var parser:=JSON.new()
		if parser.parse(text)==OK and decode(parser.data):
			if suffix!="":warning="已从副本恢复短篇记录"
			return

func checkpoint()->bool:
	if path=="":return true
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return _warn()
	var temp:=path+".next"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return _warn()
	var text:=JSON.stringify(encode())
	f.store_string(text)
	f.flush()
	var err:=f.get_error()
	f.close()
	if err!=OK or FileAccess.get_file_as_string(temp)!=text:return _warn()
	if FileAccess.file_exists(path) and warning.is_empty():
		if DirAccess.copy_absolute(path,path+".bak")!=OK:return _warn()
	if DirAccess.rename_absolute(temp,path)!=OK:return _warn()
	valid_save=true
	warning=""
	return true

func _warn()->bool:
	valid_save=false
	warning="短篇进度仅在本次运行中保留。请将展厅放到可写文件夹。"
	return false
