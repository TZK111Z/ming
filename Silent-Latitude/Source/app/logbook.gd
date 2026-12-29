extends RefCounted
## One profile has a station-wide collection, while a save has its own discoveries.
const Journey=preload("res://story/journey.gd")
const Tracks=preload("res://story/tracks.gd")
const Profile=preload("profile.gd")
const Gear=preload("res://core/loadout.gd")
const Mixer=preload("mixer.gd")
var file:Profile
var tool:Gear
var place:={}
var dirty:=false
var until_write:=0.
var grants:Array[String]=[]
var announced:={}
var tally:={}
var previous:=""
var last_save:=""
var completed:={}
var entry_secs:=0.
var seconds_before:=0.

func setup(p:Profile) -> void:
	file=p

func use_loadout(suit:Gear,entry:Dictionary) -> void:
	tool=suit
	place=entry
	entry_secs=tool.seconds
	if not tool.tools.has("calls"):tool.tools.calls={}
	if not tool.tools.has("extreme"):tool.tools.extreme=tool.difficulty==2
	if not tool.tools.has("completed"):tool.tools.completed={}
	if not tool.tools.has("evidence"):tool.tools.evidence=[]
	completed=tool.tools.completed
	previous=tool.tools.get("last_call","")
	tally=tool.totals

func tick(dt:float,active:bool) -> void:
	if active:
		file.journal.playtime+=dt
		seconds_before+=dt
		if seconds_before>60.:
			dirty=true
			seconds_before=.0
	until_write=maxf(0.,until_write-dt)
	if dirty and until_write<=0.:flush()

func flush() -> void:
	if not dirty:return
	dirty=not file.save_record()
	until_write=4.25

func enter(id:String,kit:Gear) -> void:
	use_loadout(kit,Journey.entry(id))
	tool.history[id]=true
	if file.unlock(id):dirty=true
	if not file.latest.has("entry_"+id) and not file.read("entry_"+id).has("snapshot"):
		var state:={"entry":true,"map":id,"kit":kit.pack()}
		file.write_save("entry_"+id,state,stamp(place.description))
		dirty=true
	if id=="pylon":award("snow")

func stamp(step:String) -> Dictionary:
	return {"zone":place.get("title",""),"chapter":Journey.title_for(place.get("id","")),"step":step}

func heard(key:String,item:Dictionary) -> void:
	if item.is_empty() or not tool:return
	tool.tools.calls[key]=true
	tool.tools.last_call=key
	if not file.journal.known.has(key):
		file.journal.known[key]=place.title
		dirty=true
	previous=key

func lines_in_archive(live:=true) -> Array:
	var a:=[]
	var list:Dictionary=tool.tools.get("calls",{}) if live and tool else file.journal.known
	for key in list:
		if not key in Tracks.ITEMS:continue
		var t:Dictionary=Tracks.ITEMS[key]
		if not t.has("text"):continue
		a.append({"title":t.speaker+"　"+String(t.text).left(10)+("…" if String(t.text).length()>10 else ""),"from":t.from+"    /    "+str(file.journal.known.get(key,"")),"voice":key,"body":t.text,"seconds":t.seconds})
	return a

func collect(info:Dictionary) -> void:
	if info.is_empty():return
	var id:String=info.get("entry",info.get("id",""))
	if id.is_empty():return
	var record:={
		"from":info.get("from",place.title),"title":info.get("title",info.get("label",place.title)),
		"body":info.get("body",""),"zone":place.title,"id":id
	}
	if info.has("line") and record.body=="":
		var text:=PackedStringArray()
		for cue in Mixer.sequence(info.line):
			var t:Dictionary=Tracks.ITEMS[cue]
			text.append(t.text)
		record.body="\n\n".join(text)
		record.from="随身录音  /  "+place.title
		if id=="early_holt":record.title="霍尔特的修订日志"
	if record.body=="":return
	tool.artifacts[id]=true
	file.remember(id,record)
	if id=="watch_list":award("pencil")
	if id=="quiet_run":award("silent")
	if id=="kitchen":award("kitchen")
	if tool.artifacts.size()>=12:award("sound")
	dirty=true

func award(id:String) -> void:
	if not id in Journey.AWARDS or file.journal.awards.has(id):return
	file.journal.awards[id]=true
	grants.append(id)
	dirty=true

func check() -> void:
	if tally.get("weak",0)>=12:award("eyes")
	if tally.get("scans",0)>=20:award("resonance")
	if tally.get("craft",0)>=5:award("tinker")
	if tool.difficulty<2:tool.tools.extreme=false
	if "archive" in tool.decisions:award("curator")
	if tool.decisions.get("headlight","")=="dark" and completed.get("umbilical",false):award("light")

func complete(id:String,duration:float) -> void:
	completed[id]=true
	var record:Dictionary=file.journal.best
	if duration>0. and (not id in record or duration<float(record[id])):record[id]=duration
	if id=="winding":award("lesson")
	if id=="six":
		tool.totals.rescued=6
		var finale:String=tool.decisions.get("ending","crew")
		award("bell")
		award("missing")
		check()
		if tool.tools.get("extreme",false) and completed.size()>=Journey.LIST.size():award("north")
		file.journal.endings[finale]={"seconds":tool.seconds,"difficulty":tool.difficulty,"archive":tool.decisions.get("archive","public")}
	check()
	dirty=true
	flush()

func store(id:String,snapshot:Dictionary,step:String) -> bool:
	last_save=id
	check()
	var ok:=file.write_save(id,snapshot,stamp(step))
	if ok:dirty=file.pending_record
	return ok

func terminal_data(live:bool) -> Dictionary:
	var notes:={"calls":lines_in_archive(live),"decisions":Journey.labels(),"awards":Journey.medals(file.journal.awards)}
	if live:notes.kit=tool
	return notes
