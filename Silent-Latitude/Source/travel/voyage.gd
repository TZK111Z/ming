extends Node3D
## Shared contract for the K-26, H42 and Kestrel sequences. The unit of all
## simulations is metres and seconds. This object owns no GUI or persistent files.
const Inputs=preload("res://core/controls.gd")
const Equipment=preload("res://core/loadout.gd")
const Library=preload("res://world/store.gd")
var info:Dictionary
var id:=""
var kind:=""
var gear:Equipment
var depot:Library
var visual:=false
var options:Dictionary
var quality:=2
var reduced:=false
var camera:Camera3D
var elapsed:=.0
var distance:=.0
var steps:=0
var finished:=false
var decisions:Dictionary={}
var pending_choice:=""
var objective:=""
var detail:=""
var ordinal:=0
var total:=0
var marker:=Vector3.INF
var range_m:=-1.
var speed:=0.
var integrity:=100.
var interaction:=""
var use_button:=Inputs.INTERACT
var hints:Array=[]
var guide_for:=.0
var manual_guide:=.0
var symbols:Array=[]
var notices:Array=[]
var events:Array=[]
var waiting:Array=[]
var running:=false
var requested_save:=false
var chapter_entry:=false
var last_checkpoint:={}
var tag:=""
var ready_state:=false
var active_time:=.0
var alerts:=[]
var sound_state:={}
var held_back:=false

func setup(place:Dictionary,suit:Equipment,library:Library,picture:=true,settings:={},saved:={}) -> void:
	info=place
	id=info.id
	kind=info.mode
	gear=suit
	depot=library
	visual=picture
	if not saved.is_empty() and saved.has("kit"):gear.unpack(saved.kit)
	gear.history[id]=true
	decisions=gear.decisions
	_configure(settings)
	build()
	ready_state=true
	if not saved.is_empty() and saved.get("map","")==id and saved.has("travel"):
		_load_slot(saved)
	else:
		chapter_entry=true
		requested_save=true
		waiting.push_front(["location",info.index,info.title,info.chapter_name])
	guide_for=9.
	if visual:
		set_view()
		render(0.,1.)

func _configure(settings:Dictionary) -> void:
	options=settings
	quality=int(settings.get("quality",2))
	reduced=settings.get("reduce",false)

func apply_options(settings:Dictionary) -> void:
	_configure(settings)
	if visual and ready_state:set_view()

## Methods supplied by the specific vehicle.
func build() -> void:pass
func set_view() -> void:pass
func simulate(_dt:float,_c:Inputs.Command) -> void:pass
func render(_dt:float,_alpha:float) -> void:pass
func serialize() -> Dictionary:return {}
func restore(_data:Dictionary) -> void:pass
func safe() -> bool:return true
func choice(_key:String,_value:String) -> void:pass
func passage() -> Array:return []

func post(e:Array) -> void:
	if running:events.append(e)
	else:waiting.append(e)

func task(index:int,count:int,title:String,instructions:String,where:=Vector3.INF) -> void:
	var changed:=index!=ordinal or title!=objective
	ordinal=index
	total=count
	objective=title
	detail=instructions
	marker=where
	if changed:
		guide_for=8.
		post(["objective",str(index),title,instructions])

func say(key:String) -> void:
	if not key.is_empty():post(["line",key])

func toast(text:String,seconds:=2.7,alarm:=false) -> void:
	notices.push_front([text,seconds,alarm])
	if notices.size()>3:notices.pop_back()

func signal_point(name0:String,world:Vector3,state:=0) -> void:
	symbols.append({"text":name0,"p":world,"type":state})

func checkpoint(note:="") -> void:
	tag=note
	requested_save=true

func ask(key:String) -> void:
	if pending_choice!="" or key.is_empty():return
	pending_choice=key
	post(["choice",key])

func decide(value:String) -> void:
	if pending_choice=="":return
	var key:=pending_choice
	pending_choice=""
	if not value.is_empty():decisions[key]=value
	choice(key,value)

func complete() -> void:
	if finished:return
	finished=true
	requested_save=false
	post(["complete",id])

func can_save() -> bool:
	return ready_state and not finished and pending_choice=="" and safe()

func show_route(seconds:float) -> void:
	manual_guide=maxf(manual_guide,seconds)
	guide_for=maxf(guide_for,seconds)

func tick(dt:float,c:Inputs.Command) -> Array:
	events.clear()
	events.append_array(waiting)
	waiting.clear()
	if finished or pending_choice!="":return events
	running=true
	steps+=1
	elapsed+=dt
	gear.seconds+=dt
	guide_for=maxf(0.,guide_for-dt)
	manual_guide=maxf(0.,manual_guide-dt)
	active_time=maxf(0.,active_time-dt)
	if c.tap(Inputs.PING):
		show_route(7.81)
		events.append(["ping"])
	elif c.tap(Inputs.SCAN):show_route(6.4)
	if c.tap(Inputs.RADIO):events.append(["radio"])
	for k in range(notices.size()-1,-1,-1):
		notices[k][1]-=dt
		if notices[k][1]<=0.:notices.remove_at(k)
	if ready_state:simulate(dt,c)
	if requested_save and can_save():
		post(["save",chapter_entry])
		chapter_entry=false
		requested_save=false
	running=false
	return events

func pack() -> Dictionary:
	return {"mode":kind,"map":id,"kit":gear.pack(),"elapsed":elapsed,"travel":serialize(),"waypoint":tag,"distance":distance,"steps":steps,
		"state":[ordinal,total,objective,detail],"version":1}.duplicate(true)

func _load_slot(saved:Dictionary) -> void:
	tag=saved.get("waypoint","")
	elapsed=float(saved.get("elapsed",0.))
	distance=float(saved.get("distance",0.))
	steps=int(saved.get("steps",0))
	var state:Array=saved.get("state",[])
	if state.size()==4:
		ordinal=int(state[0]);total=int(state[1]);objective=state[2];detail=state[3]
	chapter_entry=false
	requested_save=false
	waiting.clear()
	notices.clear()
	restore(saved.travel.duplicate(true))
