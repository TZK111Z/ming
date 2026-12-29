extends RefCounted
## A separate projection scene. This path never calls _go, enter, complete,
## restore, choose, tick on a mission, or any form of save-slot write.
const Book=preload("res://story/repertory.gd")
const Gear=preload("res://core/loadout.gd")
const Field=preload("res://core/expedition.gd")
const Journey=preload("res://story/journey.gd")
var active:=""
var title:=""
var queue:=[]
var length:=0.

func begin(host,items:Array)->void:
	if host.world_state!="title" or items.is_empty():return
	if not host.can_draw:return
	queue=items.duplicate()
	next(host)

func next(host)->void:
	if queue.is_empty():
		back(host)
		return
	var key:String=queue.pop_front()
	var item:=Book.select(host.profile.journal,key)
	if item.is_empty():back(host);return
	host._change(project.bind(host,item),item.title,"过场回放   /   "+item.location,.257)

func project(host,m:Dictionary)->void:
	host._clear()
	active=m.key
	title=m.title
	length=m.length
	var ticket:Dictionary=host.profile.journal.films[active]
	var gear:=Gear.new()
	gear.decisions=ticket.get("choices",{}).duplicate()
	host.logbook.tool=null
	host.location=Journey.entry(m.map)
	host.kit=gear
	host.world_state="projection"
	host.mix.score(host.location.music)
	if host.location.mode=="field":
		var plan:=Journey.get_map(m.map)
		if plan==null or plan.errors.size()>0:
			missing(host)
			return
		var level:=Field.new()
		host.level=level
		host.add_child(level)
		level.setup(plan,gear,host.models,true,host.profile.options)
		Book.stage(level,ticket,m.clip)
		level.render(.0,1.)
	else:
		var mode:String=host.location.mode
		var voyage=host.ROUTES[mode][0].new()
		host.voyage=voyage
		host.add_child(voyage)
		voyage.setup(host.location,gear,host.models,true,host.profile.options)
		voyage.render(.0,1.)
	host._movie(m.clip)
	if not host.film:missing(host)

func missing(host)->void:
	restore(host)
	host.overlay.mark("这个片段暂时无法放映。",true,2.8)

func back(host)->void:
	host._change(restore.bind(host),"过场回放","",.21)

func restore(host)->void:
	var final:=active
	active=""
	queue.clear()
	host._home()
	host.front.focus_at(host.front.labels.find("theatre"))
	host._open("theatre",{"movie":final})

func pause_state(host)->Dictionary:
	var detail:="过场回放   /   "+str(host.location.title)
	if not queue.is_empty():detail+="\n后续还有 %d 段"%queue.size()
	var time_now:float=host.film.clock
	return {"active":true,"projection":true,"length":length,"film":true,"zone":title,"seconds":time_now,"objective":detail,"another":not queue.is_empty()}
