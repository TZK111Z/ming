extends RefCounted
## All persistent suit, equipment and material state. Damage is measured in armour units.
const TOOLS:=["driver","breach","lance"]
const NAMES:=["D-12 铆钉枪","B-6 破拆器","L-4 磁轨矛"]
const AMMO_NAMES:=["复合铆钉","破拆弹","导磁矛"]
const SPEC:= [
	{"mag":12,"reserve":144,"rpm":400.,"load":1.66,"damage":19.0,"pellets":1,"err":.013,"kick":.019,"weak":2.6,"stagger":12.0,"range":55.,"noise":26.0,"through":0,"falloff":22.0},
	{"mag":6,"reserve":42,"rpm":91.,"load":2.10,"damage":14.0,"pellets":8,"err":.073,"kick":.093,"weak":1.7,"stagger":17.0,"range":30.,"noise":34.,"through":0,"falloff":8.0},
	{"mag":4,"reserve":24,"rpm":64.,"load":2.25,"damage":148.0,"pellets":1,"err":.004,"kick":.064,"weak":2.35,"stagger":108.0,"range":85.,"noise":37.,"through":3,"falloff":66.0}
]
const SUPPLIES:=["急救剂","声诱饵","电气元件","隔热板","滤罐"]
const PARTS:=["clamps","muzzle","rail","pads","fins","coolant","pulse","source","insulator"]
const PART_NAMES:=["导钉夹","束流环","分流器","复合内衬","弹性关节","加热套管","相位锁定","备用电容","陶瓷夹层"]
const EFFECTS:=["铆钉枪装填量提升到 16 枚","破拆弹散布减少，近距离冲击增强","磁轨矛蓄力所需时间缩短 28%","提高防护服耐久上限 25 点","冲刺时消耗的体力更少，落地更轻","急救剂额外恢复 25 点耐久","声呐标记弱点时间延长 3 秒","声呐冷却时间缩短 30%","抵御电弧与冻伤，减少 40% 环境伤害"]
const COSTS:=[3,4,4,4,3,3,3,4,3]
const DEPOT:=["急救剂","声诱饵","替换装甲","铆钉补给","破拆弹补给","磁轨矛补给"]
const PRICE:=[2,1,2,1,1,1]
const RESTORE:=[1,2,28,32,8,4]
const PERKS:={"clamps":0,"muzzle":1,"rail":2,"pads":3,"fins":4,"coolant":5,"pulse":6,"source":7,"insulator":8}

var hp:=100.0
var plates:=18.0
var gas:=100.0
var battery:=100.0
var kits:=2
var lures:=2
var parts:=0
var filters:=2
var mags:=[12,0,0]
var rounds:=[36,0,0]
var guns:=[true,false,false]
var spent:={}
var selected:=0
var upgrades:={}
var tools:={}
var history:={}
var artifacts:={}
var decisions:={}
var totals:={"kills":0,"weak":0,"shots":0,"hits":0,"deaths":0,"scans":0,"rescued":0,"distance":0.0,"craft":0,"stealth":0,"impacts":0,"repairs":0}
var seconds:=0.0
var difficulty:=1

func cap() -> float:
	return 125.0 if upgrades.has("pads") else 100.0

func magazine(gun: int) -> int:
	return int(SPEC[gun].mag)+ (4 if gun==0 and upgrades.has("clamps") else 0)

func power_time() -> float:
	return .62 if upgrades.has("rail") else .86

func scan_cd() -> float:
	return 6.3 if upgrades.has("source") else 9.0

func scan_duration() -> float:
	return 8.0 if upgrades.has("pulse") else 5.0

func heal_amount() -> float:
	return 78.0 if upgrades.has("coolant") else 53.0

func give(gun: int, n: int) -> int:
	if gun<0 or gun>=3 or not guns[gun]: return 0
	var received:=mini(n,int(SPEC[gun].reserve)-int(rounds[gun]))
	rounds[gun]+=received
	return received

func acquire(gun: int) -> bool:
	if gun<0 or gun>=3 or guns[gun]: return false
	guns[gun]=true
	mags[gun]=magazine(gun)
	give(gun,[24,12,6][gun])
	return true

func can_load(gun: int) -> bool:
	return guns[gun] and mags[gun]<magazine(gun) and rounds[gun]>0

func load_mag(gun: int) -> int:
	if not can_load(gun): return 0
	var n:=mini(magazine(gun)-int(mags[gun]),int(rounds[gun]))
	rounds[gun]-=n
	mags[gun]+=n
	return n

func cycle(dir: int) -> int:
	var id:=selected
	for i in 3:
		id=posmod(id+dir,3)
		if guns[id]: return id
	return selected

func craft(index: int) -> bool:
	if index<0 or index>=PARTS.size(): return false
	if parts<COSTS[index] or upgrades.has(PARTS[index]): return false
	parts-=COSTS[index]
	upgrades[PARTS[index]]=true
	if index==3: hp+=25
	totals.craft+=1
	return true

func supply_free(i:int) -> int:
	if i<0 or i>=DEPOT.size():return 0
	if i==0:return 5-kits
	if i==1:return 5-lures
	if i==2:return ceili(50.-plates)
	if not guns[i-3]:return 0
	return SPEC[i-3].reserve-rounds[i-3]

func assemble(i:int) -> int:
	var n:=supply_free(i)
	if n<=0 or parts<PRICE[i]:return 0
	var count:=mini(n,RESTORE[i])
	match i:
		0:kits+=count
		1:lures+=count
		2:plates=minf(50.,plates+count)
		_:give(i-3,count)
	parts-=PRICE[i]
	totals.craft+=1
	return count

func heal() -> float:
	if hp<=0 or hp>=cap() or kits<=0: return 0.0
	var amount:=minf(cap()-hp,heal_amount())
	hp+=amount
	kits-=1
	totals.repairs+=1
	return amount

func sustain(amount: float, hazard:=false, bypass:=false) -> float:
	if hp<=0 or amount<=0: return 0
	var scaled: float=amount*[.58,1.,1.36][difficulty]
	if hazard and upgrades.has("insulator"): scaled*=.60
	var absorb:=minf(plates,scaled*.72) if not bypass else 0.
	plates-=absorb
	hp=maxf(0,hp-(scaled-absorb))
	totals.impacts+=1
	return scaled

func pack() -> Dictionary:
	var data:={}
	for key in ["hp","plates","gas","battery","kits","lures","parts","filters","mags","rounds","guns","selected","spent","upgrades","tools","history","artifacts","decisions","totals","seconds","difficulty"]:
		data[key]=get(key)
	return data.duplicate(true)

func unpack(data: Dictionary) -> void:
	var items:=data.duplicate(true)
	for key in ["hp","plates","gas","battery","seconds"]:
		if items.has(key): set(key,float(items[key]))
	for key in ["kits","lures","parts","filters","selected","difficulty"]:
		if items.has(key): set(key,int(items[key]))
	for key in ["mags","rounds","guns"]:
		if items.get(key) is Array and items[key].size()==3:
			for i in 3:
				if key=="guns": guns[i]=bool(items[key][i])
				else: get(key)[i]=maxi(0,int(items[key][i]))
	for key in ["spent","upgrades","tools","history","artifacts","decisions","totals"]:
		if items.get(key) is Dictionary: get(key).merge(items[key],true)
	guns[0]=true
	if selected<0 or selected>=3 or not guns[selected]: selected=0
	difficulty=clampi(difficulty,0,2)
	hp=clampf(hp,0,cap())
	plates=clampf(plates,0,60.)
	gas=clampf(gas,0,100.)
	battery=clampf(battery,0,100.)
	for i in 3:
		mags[i]=mini(mags[i],magazine(i))
		rounds[i]=mini(rounds[i],SPEC[i].reserve)
