extends Node3D
## The two brass registers and the pressure transfer. The films and the field
## share the same occupants. A restored flag always means the action has finished.
const Ledger=preload("res://assets/machines/ledger.gd")
const Sleeve=preload("res://assets/machines/receipt.gd")
const Well=preload("res://assets/well/well.gd")
const Berth=preload("res://assets/machines/berth.gd")
const Bell=preload("res://assets/machines/transfer.gd")
const Habitat=preload("res://assets/habitat/habitat.gd")
const Player=preload("res://assets/machines/performance.gd")
const Transfer=preload("res://assets/machines/handover.gd")
const IDS:=["ring_1","ring_2","ring_3","ring_4","ring_5","ring_6"]
const SEATS:=["莉娅 · 沃德","费恩 · 沃德","马利克","伊内斯","耿岳","贡纳"]
const JOBS:=["钟内操纵","见习技师","生命维护","潜水医护","水下测绘","吊索领班"]
const MOVES:=["lift_bell","claw","equal","unseal"]
var board:Ledger
var arm:Sleeve
var well:Well
var dock:Berth
var bell:Bell
var ward:Habitat
var group:Transfer
var cast:Array=[]
var last_time:=-1.
var prior:=-100.
var last_reg:=-1.
var live:=false
var credits:=0.
var flag_times:Dictionary
var mask:=0

func mount(run)->void:
	var info:Dictionary=run.data.encounters.tally
	live=info.get("end",false)
	if not run.program.has("moor"):run.program.moor={}
	flag_times=run.program.moor
	credits=float(flag_times.get("extra",0.))
	if not run.visual:return
	board=Ledger.new()
	add_child(board)
	board.transform=Transform3D(Basis(Vector3.UP,atan2(float(info.face.x),float(info.face.y))),info.board)
	board.setup()
	if live:
		arm=Sleeve.new()
		add_child(arm)
		arm.transform=board.transform
		arm.setup()
		arm.visible=false
		dock=Berth.new()
		add_child(dock)
		dock.setup()
		dock.set_pressure(4.6,1.04)
		bell=Bell.new()
		dock.add_child(bell)
		bell.setup()
		bell.set_pressure(4.6,.341)
		bell.set_lights(1.)
		well=Well.new()
		add_child(well)
		well.setup()
		ward=Habitat.new()
		add_child(ward)
		ward.setup()
		ward.clock_start=16.*3600.+27.*60.+18.
		ward.set_pressure(4.6)
		ward.set_glazing(.151)
		for i in range(1,7):
			var actor:=Player.new()
			add_child(actor)
			actor.setup("%02d"%i)
			cast.append(actor)
		group=Transfer.new()
		group.setup(dock,bell,ward,cast)
	quality(run)
	display(run,.0)

func commit(run,id:String)->void:
	if not live:return
	if MOVES.has(id):
		flag_times[id]=run.sector_seconds
		credits+=[11.06,6.64,5.86,61.27][MOVES.find(id)]
		flag_times.extra=credits
	var slot:=IDS.find(id)
	if slot>=0:
		credits+=5.58
		flag_times.extra=credits
		run._push(["cinematic","receipt_"+str(slot+1)])
	last_time=-1.
	last_reg=-1.

func quality(run)->void:
	if not board:return
	var quality_id:=clampi(int(run.settings.get("quality",2)),0,3)
	board.set_light_scale(1.)
	if not live:return
	ward.set_quality(quality_id)
	ward.set_lights(1.,1.)
	well.set_lights(1.,1.)
	dock.set_lights(1.,1.)

func count(flags:Dictionary)->Array:
	var out:=[]
	mask=0
	for i in 6:
		var off:bool=flags.get(IDS[i],false)
		out.append(1. if off else .0)
		if off:mask|=1<<i
	return out

func physical(flags:Dictionary)->float:
	if flags.get("unseal",false):return 15.6+55.2
	if flags.get("equal",false):return 11.4
	if flags.get("claw",false):return 8.26
	if flags.get("lift_bell",false):return 4.
	return -2.6

func present(t:float,clock:float,water:float,full:=true)->void:
	if not live or not dock:return
	dock.cycle(bell,t)
	well.pose(t,water)
	if full:
		group.pose(maxf(.0,t-15.6),clock)
		last_time=clock
	else:ward.pose(clock)
	prior=t

func receipt(number:int,t:float,run)->void:
	if not arm:return
	arm.visible=t<3.56
	var cleared:=count(run.flags)
	cleared[number-1]=arm.fraction(t)
	board.pose(run.sector_seconds+credits-5.58+t,cleared)
	arm.pose(number,t,board)
	last_reg=-1.

func display(run,alpha:float)->void:
	if not board:return
	var time:float=run.sector_seconds+credits+alpha/60.
	if arm:arm.visible=false
	var changed:bool=last_reg<.0 or last_reg>time or time-last_reg>.052
	if live and not changed:
		for i in 6:
			if bool(mask&(1<<i))!=bool(run.flags.get(IDS[i],false)):
				changed=true
				break
	if changed:
		board.pose(time,count(run.flags))
		last_reg=time
	if not live:return
	var t:=physical(run.flags)
	var water:=time-1800. if t<.0 else 4.+maxf(.0,run.sector_seconds-float(flag_times.get("lift_bell",run.sector_seconds-18.)))+alpha/60.
	if t<.0 and water>-.4:water=-.4-fposmod(-time,1800.)
	var distance:float=run.player.position.distance_to(Vector3(.0,1.6,19.5 if t>16. else .0))
	var refresh:=distance<8.5 or time-last_time>(.079 if distance<19. else .287) or last_time<.0 or last_time>time or prior!=t
	present(t,time,water,refresh)
