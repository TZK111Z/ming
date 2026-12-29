extends RefCounted
## Portable campaign archive. Two generations per document. A write only replaces
## the older generation and is not accepted until it can be read back.
const Controls=preload("res://core/controls.gd")
const NAME:="SLAT"
const FORMAT:=3
const TAGS:=["auto","quick","manual1","manual2","manual3","manual4"]
const SLOT_NAMES:=["自动检查点","快速存档","手动存档 1","手动存档 2","手动存档 3","手动存档 4"]
const LIMIT_BYTES:=10*1024*1024
const DIFFICULTIES:=["故事","救援","极夜"]
const DEFAULTS:={
	"quality":2,"fov":71.,"exposure":100,"scale":100,"cap":2,"vsync":true,"display":1,"window":1,"taa":true,
	"master":83,"score":67,"voice":100,"foley":87,"wind":86,"tight":false,
	"sens":1.,"pad":1.,"assist":true,"invert":false,"toggle_aim":false,"toggle_crouch":false,"toggle_run":false,
	"caption":true,"caption_size":1,"caption_box":true,"hud":1,"solid_hud":false,"ui_scale":1,"reticle":0,
	"reduce":false,"shake":.78,"bob":.78,"photosafe":false,"color_mode":0,"guide":1,"tutorial":true,
	"hints":true,"pause_focus":true,"hold_time":.49,"binds":{}
}
const STEPS:={
	"quality":[0,3,1],"fov":[54.,90.,1.],"exposure":[65,145,5],"scale":[50,135,5],
	"cap":[0,5,1],"display":[0,1,1],"window":[0,4,1],"master":[0,100,5],"score":[0,100,5],
	"voice":[0,100,5],"foley":[0,100,5],"wind":[0,100,5],"sens":[.1,4.,.1],"pad":[.1,3.,.1],
	"caption_size":[0,3,1],"hud":[0,2,1],"reticle":[0,3,1],"ui_scale":[0,2,1],"guide":[0,2,1],
	"shake":[.0,1.,.1],"bob":[.0,1.,.1],"color_mode":[0,2,1],"hold_time":[.1,1.,.1]
}
const RATES:=[30,60,90,120,144,0]
const RESOLUTIONS:=[Vector2i(1280,720),Vector2i(1440,810),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
const CATEGORIES:=["画面","声音","操作","辅助","按键"]
const PANELS:=[
	["display","window","quality","scale","taa","vsync","cap","exposure","fov"],
	["master","score","voice","foley","wind","tight"],
	["sens","invert","pad","assist","toggle_aim","toggle_crouch","toggle_run","pause_focus","hold_time"],
	["caption","caption_size","caption_box","guide","hints","tutorial","hud","solid_hud","reticle","ui_scale","reduce","shake","bob","photosafe","color_mode"],
	[]
]
const LABELS:={
	"quality":"画面质量","fov":"垂直视野","exposure":"亮度","scale":"内部渲染比例","cap":"帧率上限",
	"vsync":"垂直同步","display":"显示方式","window":"窗口分辨率","taa":"时间抗锯齿",
	"master":"总音量","score":"音乐","voice":"对白","foley":"动作与设备","wind":"环境","tight":"夜间动态范围",
	"sens":"鼠标灵敏度","pad":"摇杆灵敏度","assist":"瞄准与载具辅助","invert":"垂直翻转",
	"toggle_aim":"瞄准方式","toggle_crouch":"蹲伏方式","toggle_run":"冲刺方式",
	"caption":"字幕","caption_size":"字幕尺寸","caption_box":"字幕底色","hud":"穿戴显示","solid_hud":"高对比度读数","ui_scale":"界面文字",
	"reticle":"准星","reduce":"减少镜头运动","shake":"受击晃动","bob":"行走起伏","photosafe":"减弱闪光",
	"color_mode":"信号配色","guide":"路径指引","tutorial":"操作教学","hints":"解谜提示","pause_focus":"失去焦点时暂停",
	"hold_time":"长按确认时长"
}
const OPTIONS:={
	"quality":["低","中","高","极高"],"display":["窗口","全屏"],"cap":["30","60","90","120","144","无限制"],
	"caption_size":["小","标准","大","特大"],"hud":["精简","标准","隐去"],"ui_scale":["紧凑","标准","加大"],
	"reticle":["精密","中心点","十字","关闭"],"color_mode":["海洋青","明黄","淡紫"],
	"guide":["仅手动","智能","持续"]
}
const HELP:={
	"display":"进入全屏后使用桌面分辨率。可用 Alt + Enter 快速切换。",
	"window":"窗口模式下生效。尺寸过大时按工作区等比缩小。",
	"quality":"控制阴影、环境遮蔽、反射和粒子密度。极高会额外计算间接光。",
	"scale":"保留清晰的界面文字。降低场景分辨率能减少显卡负担。",
	"taa":"平滑电线、护栏和薄冰边缘。关闭后改用屏幕空间快速抗锯齿。",
	"exposure":"调整场景曝光，直到能看清暗处的结构。",
	"tight":"降低突发巨响与安静对白之间的音量差。",
	"assist":"手柄瞄准时轻微修正角度。键鼠和手柄均可辅助履带车纠偏、潜器对位与船舵回正。极夜难度关闭船舵辅助。",
	"pause_focus":"切换到其他窗口时暂停游戏，并释放鼠标指针。",
	"guide":"仅手动时用定位键、终端或声呐呼出路线。智能模式还会在目标变化时显示引导。",
	"hints":"允许在维护屏查看下一步建议。关闭后不会影响机关规则。",
	"reduce":"关闭镜头呼吸、步态起伏和交互推镜，降低驾驶时的颠簸。",
	"photosafe":"降低爆破、工具点火和警示灯的亮度，尽量避免连续闪烁。",
	"solid_hud":"在任务、生命、弹量和载具仪表下加深底色。面对雪地和强光时更容易看清文字。",
	"hud":"精简模式保留交互与危险提示。隐去模式仍显示必要操作和已开启的字幕，可手动呼出指引。"
}
var folder:=""
var shots:=""
var options:=DEFAULTS.duplicate(true)
var journal:={"opened":{},"awards":{},"best":{},"records":{},"known":{},"endings":{},"films":{},"latest_film":"","last_projection":"","trips":0,"playtime":0.,"last":"","last_map":"","run":""}
var default_journal:Dictionary
var pocket:Dictionary={}
var latest:Dictionary={}
var sequence:=0
var session:=""
var error:=""
var ready:=false
var can_write:=false
var restored_backup:=false
var saved_bytes:=0
var automatic_id:=""
var debug:=false
var memory:Dictionary={}
var pending_auto:=false
var pending_record:=false
var pending_entries:Dictionary={}

func connect_archive(test_root:="") -> bool:
	var project:=ProjectSettings.globalize_path("res://").trim_suffix("/")
	var house:=OS.get_executable_path().get_base_dir() if not OS.has_feature("editor") else project.get_base_dir().path_join("Studio/Dev")
	if test_root!="":
		house=test_root.simplify_path()
		debug=true
	folder=house.path_join("Save")
	shots=house.path_join("Photos")
	default_journal=journal.duplicate(true)
	var status:=DirAccess.make_dir_recursive_absolute(folder)
	can_write=status==OK
	if can_write:DirAccess.make_dir_recursive_absolute(shots)
	else:error="存档目录不可写。请将游戏放在有写入权限的位置。"
	var device:=read("settings")
	options=validate(device)
	var archive:=read("journal")
	for key in journal:
		if not archive.has(key):continue
		var expected:=typeof(journal[key])
		if expected==TYPE_DICTIONARY:
			if archive[key] is Dictionary:journal[key]=archive[key]
		elif expected==TYPE_STRING:
			if archive[key] is String:journal[key]=archive[key]
		elif archive[key] is float or archive[key] is int:
			journal[key]=int(archive[key]) if expected==TYPE_INT else float(archive[key])
	session=journal.get("run","")
	refresh_slots()
	ready=true
	return can_write

static func validate(input:Dictionary) -> Dictionary:
	var out:=DEFAULTS.duplicate(true)
	for key in out:
		if not key in input:continue
		var val=input[key]
		if key=="binds" and val is Dictionary:
			var layout:={}
			for id in Controls.DEFAULTS:
				var q=val.get(str(id),null)
				if q is float or q is int:layout[str(id)]=int(q)
			out.binds=layout
		elif key in STEPS and (val is float or val is int) and is_finite(float(val)):
			var limits:Array=STEPS[key]
			var value:=clampf(float(val),float(limits[0]),float(limits[1]))
			if out[key] is int:out[key]=roundi(value)
			else:out[key]=value
		elif val is bool and out[key] is bool:out[key]=val
	return out

func _path(tag:String,index:int) -> String:
	return folder.path_join(tag+"_"+str(index)+".sav")

func _unseal(path:String,tag:String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file:return {}
	var bytes:=file.get_length()
	if bytes<45 or bytes>LIMIT_BYTES:
		file.close()
		return {}
	var header:=file.get_line().split("|")
	if header.size()!=6 or header[0]!=NAME or int(header[1])!=FORMAT or header[2]!=tag or not header[3].is_valid_int():
		file.close()
		return {}
	var payload:=file.get_buffer(bytes-file.get_position()).get_string_from_utf8()
	file.close()
	if payload.length()!=int(header[4]) or payload.sha256_text()!=header[5]:return {}
	var parser:=JSON.new()
	if parser.parse(payload)!=OK or not parser.data is Dictionary:return {}
	if not _acceptable(tag,parser.data):return {}
	return {"serial":int(header[3]),"value":parser.data}

func _acceptable(tag:String,data:Dictionary) -> bool:
	if tag in ["settings","journal"]:return true
	if not data.get("stamp") is Dictionary:return false
	if not data.get("snapshot") is Dictionary:return false
	var state:Dictionary=data.snapshot
	var map_id=state.get("map")
	if not map_id is String or not map_id.is_valid_identifier() or map_id.length()>64:return false
	if not state.get("kit") is Dictionary:return false
	if state.get("entry",false):return true
	if state.get("mode","field")!="field":return true
	if not state.get("player") is Dictionary or not state.get("arena") is Dictionary:return false
	var coords=state.player.get("pos")
	return coords is Array and coords.size()==3 and state.has("act") and state.has("flags")

func read(tag:String) -> Dictionary:
	var vacant:={}
	if not tag.is_valid_identifier() or folder.is_empty():return vacant
	var chosen:={}
	var high:=-1
	var bank:=-1
	var failed:=false
	for i in 2:
		var path:=_path(tag,i)
		if not FileAccess.file_exists(path):continue
		var doc:=_unseal(path,tag)
		if doc.is_empty():
			failed=true
			continue
		if doc.serial>high:
			bank=i
			high=doc.serial
			chosen=doc.value
	if failed and bank>=0:restored_backup=true
	if bank>=0:
		latest[tag]=[bank,high]
		sequence=maxi(sequence,high)
	if tag in pending_entries:return pending_entries[tag].duplicate(true)
	if tag in memory and (bank<0 or (tag=="auto" and pending_auto)):
		chosen=memory[tag].duplicate(true)
	return chosen

func _time_id() -> int:
	sequence=maxi(sequence+1,int(Time.get_unix_time_from_system()*1000.))
	return sequence

func store(tag:String,info:Dictionary) -> bool:
	if not tag.is_valid_identifier() or tag.length()>84 or not _acceptable(tag,info):
		error="存档内容不完整，已保留原有进度。"
		return false
	if not can_write:
		error="存档目录不可写，本次会话的检查点仅保留在内存中。"
		return false
	if not tag in latest:read(tag)
	var slot:int=1-int(latest.get(tag,[1])[0])
	var path:=_path(tag,slot)
	var payload:=JSON.stringify(info,"",false,true)
	var serial:=_time_id()
	var header:="%s|%d|%s|%d|%d|%s\n"%[NAME,FORMAT,tag,serial,payload.length(),payload.sha256_text()]
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file:
		error="无法写入文件。上一个存档仍然保留。"
		return false
	file.store_string(header)
	file.store_string(payload)
	file.flush()
	saved_bytes=file.get_position()
	file.close()
	var check:=_unseal(path,tag)
	if check.get("serial",-1)!=serial:
		error="写入后校验失败，已保留上一份存档。"
		return false
	latest[tag]=[slot,serial]
	error=""
	return true

func refresh_slots() -> void:
	pocket.clear()
	automatic_id=""
	var last:=-1
	for key in TAGS:
		var data:=read(key)
		if data.has("stamp"):
			pocket[key]=data.stamp
			var seq:=int(data.stamp.get("order",0))
			if seq>last:last=seq; automatic_id=key

func settings() -> bool:
	options=validate(options)
	return store("settings",options)

func begin() -> void:
	session=str(_time_id())
	journal.run=session
	journal.trips=int(journal.get("trips",0))+1
	journal.last=""
	journal.last_map=""

func save_record() -> bool:
	pending_record=not store("journal",journal)
	return not pending_record

func remember(id:String,entry:Dictionary) -> void:
	journal.records[id]=entry.duplicate(true)

func unlock(id:String) -> bool:
	if journal.opened.has(id):return false
	journal.opened[id]=true
	return true

func write_save(id:String,snapshot:Dictionary,note:Dictionary) -> bool:
	if not id in TAGS and not id.begins_with("entry_"):return false
	var stamp:Dictionary=note.duplicate(true)
	var map_id:String=snapshot.get("map","")
	var gear:Dictionary=snapshot.get("kit",{})
	stamp.map=map_id
	stamp.run=session
	stamp.time=Time.get_datetime_string_from_system(false,true).left(16)
	stamp.order=_time_id()
	stamp.seconds=gear.get("seconds",0.)
	stamp.difficulty=int(gear.get("difficulty",1))
	stamp.hp=roundi(gear.get("hp",0.))
	stamp.saves=id
	var data:={"stamp":stamp,"snapshot":snapshot.duplicate(true)}
	if not _acceptable(id,data):return false
	var ok:=store(id,data)
	if id=="auto":
		memory[id]=data
		pending_auto=not ok
	elif id.begins_with("entry_"):
		if ok:pending_entries.erase(id)
		else:pending_entries[id]=data
		return ok
	elif not ok:return false
	if id in TAGS:
		pocket[id]=stamp
		automatic_id=id
		journal.last=id
		journal.last_map=map_id
		journal.run=session
		unlock(map_id)
		# The save's verified bank is authoritative. The index can be repaired
		# independently, without overwriting the backup with a duplicate save.
		if ok:save_record()
		return ok
	return true

func has_pending() -> bool:
	return pending_auto or pending_record or not pending_entries.is_empty()

# Keep the last good bank intact until this exact snapshot passes verification.
func flush_pending() -> bool:
	if not has_pending():return true
	if not can_write:
		can_write=DirAccess.make_dir_recursive_absolute(folder)==OK
		if not can_write:return false
		DirAccess.make_dir_recursive_absolute(shots)
	if pending_auto:
		if not memory.has("auto") or not store("auto",memory.auto):return false
		pending_auto=false
	for key in pending_entries.keys():
		if store(key,pending_entries[key]):pending_entries.erase(key)
	save_record()
	return not has_pending()

func take(id:String) -> Dictionary:
	if not id in TAGS and not id.begins_with("entry_"):return {}
	var data:=read(id)
	if data.is_empty() and id in memory:data=memory[id].duplicate(true)
	if data.has("snapshot"):
		session=data.stamp.get("run",session)
		return data.snapshot
	error="没有找到可恢复的进度。"
	return {}

func value_text(key:String) -> String:
	var val=options[key]
	if key in OPTIONS:return OPTIONS[key][int(val)]
	if key=="window":
		var s:Vector2i=RESOLUTIONS[int(val)]
		return "%d × %d"%[s.x,s.y]
	if val is bool:
		if key.begins_with("toggle_"):return "切换" if val else "按住"
		return "开启" if val else "关闭"
	if key in ["shake","bob"]:return "%d%%"%roundi(100.*float(val))
	if key in ["master","score","voice","foley","wind","exposure","scale"]:return "%d%%"%int(val)
	if key=="fov":return "%d°"%int(val)
	if key=="hold_time":return "%.1f 秒"%float(val)
	if key in ["pad","sens"]:return "%.1f ×"%float(val)
	return str(val)

func nudge(key:String,dir:int,loop:=true) -> bool:
	if key not in options:return false
	var value=options[key]
	if value is bool:options[key]=not bool(value)
	elif key in STEPS:
		var limits:Array=STEPS[key]
		# Compare enum indices as exact integers. Snapping 3.0 at a decimal
		# step can give 3.0000000000000004 and wrap the last item to zero.
		var adjusted:=float(value)+float(dir)*float(limits[2])
		if value is int:adjusted=roundf(adjusted)
		else:adjusted=snappedf(adjusted,.00001)
		if loop and key in OPTIONS.keys()+["window"]:
			if adjusted>limits[1]:adjusted=limits[0]
			if adjusted<limits[0]:adjusted=limits[1]
		if value is int:options[key]=clampi(roundi(adjusted),limits[0],limits[1])
		else:options[key]=clampf(adjusted,limits[0],limits[1])
	else:return false
	return value!=options[key]

static func duration(seconds:float) -> String:
	var whole:=maxi(0,floori(seconds))
	return "%02d:%02d:%02d"%[floori(whole/3600.),floori(whole/60.)%60,whole%60]
