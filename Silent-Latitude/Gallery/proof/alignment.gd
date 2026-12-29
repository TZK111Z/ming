extends RefCounted
const Film=preload("frame.gd")
const ORDER:=[8,16,24]
var selected:=0
var best:=[]
var presses:=[]
var chosen:=0
var roll:=0
var shots:=0
var attempts:=0
var success:=false
var elapsed:=0.
var hints:=0
var desired:=Vector3.ZERO
var view:=Vector3.ZERO
var original:=Vector3.ZERO
var light:=0
var pose:=0
var req_light:=false
var req_pose:=false
var req_zoom:=false
var gaps:=Vector3.ZERO
var near:=Vector3.ZERO
var ready:=false
var score:=0
var rating:=0
var last_rate:=0
var stamp:=""
var fresh:=false
var path:=""
var warning:=""
var recover:=false
var bounds:=Vector3.ZERO
var had_all:=false

func _init()->void:
	for i in 24:
		best.append(0)
		presses.append(0)

func completed(group:=-1)->int:
	var n:=0
	for i in 24:
		if (group<0 or group==floori(i/8.)) and int(best[i])>0:n+=1
	return n

func stars(group:=-1)->int:
	var n:=0
	for i in 24:
		if (group<0 or group==floori(i/8.)) and int(best[i])>=96:n+=1
	return n

func highlight(slot:int)->void:
	selected=posmod(slot,24)
	roll=floori(selected/8.)

func next_incomplete(start:int)->int:
	for j in 24:
		var i:=posmod(start+j,24)
		if best[i]==0:return i
	return posmod(start,24)

func aim(slot:int)->void:
	highlight(slot)
	chosen=selected
	desired=Film.stamp(selected)
	req_zoom=selected>=2
	req_light=selected>=8
	req_pose=selected>=16
	bounds=[Vector3(10.,7.,.126),Vector3(8.,6.,.104),Vector3(7.,5.,.092)][roll]
	var dir:=1 if selected%3==2 or selected%4==0 else -1
	var yaw:float=desired.x+dir*(51.+7.*roll+posmod(17*chosen,42))
	var pitch:=clampf(desired.y+(19.+posmod(3*chosen,11))*(1. if desired.y<16. else -1.),-3.,55.)
	if chosen==0:pitch=desired.y
	var span:=desired.z if not req_zoom else (desired.z*(1.412 if selected%2==0 else .701))
	original=Vector3(yaw,pitch,span)
	attempts=0
	elapsed=.0
	hints=0
	reset()

func reset()->void:
	var target:Array=Film.C[chosen]
	view=original
	pose=posmod(int(target[2])+(1 if chosen%2 else 2),3) if req_pose else int(target[2])
	light=posmod(int(target[7])+1+chosen%3,4) if req_light else int(target[7])
	success=false
	hints=0
	measure()

func jog(delta:Vector3)->void:
	view.x=wrapf(view.x+delta.x,-180.,180.)
	view.y=clampf(view.y+delta.y,-4.,62.) if chosen!=0 else desired.y
	if req_zoom:view.z=clampf(view.z*exp(delta.z),.547,2.163)
	measure()

func measure()->void:
	gaps=Vector3(wrapf(desired.x-view.x,-180.,180.),desired.y-view.y,log(desired.z/view.z))
	near=gaps.abs()/bounds
	var action:=1 if Film.C[chosen][2]!=pose else 0
	var lamp:=1 if Film.C[chosen][7]!=light else 0
	var z:=near.z if req_zoom else .0
	var layers:=1.+float(chosen!=0)+float(req_zoom)
	var err:float=near.x+near.y+z
	ready=near.x<=1.0001 and near.y<=1.0001 and z<=1.0001 and action==0 and lamp==0
	var grade:=1.-exp(-.157*err/layers)
	score=clampi(roundi(100.*(1.-grade)-18.*lamp-17.*action),0,99)
	if ready:
		score=clampi(roundi(100.-22.*err/layers),78,100)
	else:score=mini(77,score)
	rating=0 if not ready else (3 if score>=96 else (2 if score>=88 else 1))
	
func guide(strength:=1,pad:=false)->String:
	var target:Array=Film.C[chosen]
	if ready:return "现在可以按快门了。继续微调可以提高匹配度。"
	if req_pose and pose!=target[2]:
		return ("把动作切换到「"+Film.entry(chosen).actions[target[2]]+"」。") if strength>=2 else "先比较运动部件的位置，切换模型动作。"
	if req_light and light!=target[7]:
		return "切换到「"+Film.COLOR[target[7]]+"」光源。" if strength>=2 else "留意背景和金属边缘的颜色。两张图的光源不同。"
	var s:=""
	if near.x>1.:
		s=("左转" if gaps.x>0. else "右转") if pad else ("按 A" if gaps.x>0. else "按 D")
		s+=" 调整水平角度"
		if strength>=2:s+="，还差 %.0f°"%absf(gaps.x)
	elif near.y>1.:
		s=("上移" if gaps.y>0. else "下移") if pad else ("按 W" if gaps.y>0. else "按 S")
		s+=" 调整拍摄高度"
		if strength>=2:s+="，还差 %.0f°"%absf(gaps.y)
	elif req_zoom:
		s="按 "+(("LB" if pad else "Q")+" 拉远" if gaps.z>0. else ("RB" if pad else "E")+" 推近")
		if strength>=2:s+="，让机位的倍率达到 %.2f×"%(1./desired.z)
	return s+"。"

func expose()->bool:
	measure()
	shots+=1
	attempts+=1
	presses[chosen]+=1
	success=ready
	last_rate=rating
	fresh=false
	had_all=completed()==24
	if success:
		fresh=best[chosen]<=0
		best[chosen]=maxi(int(best[chosen]),score)
		stamp="特写" if rating==3 else ("精印" if rating==2 else "定影")
	return success

func encode()->Dictionary:
	return {"format":1,"selected":selected,"best":best.duplicate(),"releases":presses.duplicate()}

func unpack(data:Variant)->bool:
	if typeof(data)!=TYPE_DICTIONARY or data.get("format")!=1:return false
	if not _number(data.get("selected"),0,23):return false
	if typeof(data.get("best"))!=TYPE_ARRAY or typeof(data.get("releases"))!=TYPE_ARRAY:return false
	if data.best.size()!=24 or data.releases.size()!=24:return false
	var count:=0
	for i in 24:
		if not _number(data.best[i],0,100) or not _number(data.releases[i],0,999999999):return false
		if data.best[i]>0 and (data.best[i]<78 or data.releases[i]==0):return false
		count+=int(data.releases[i])
	for i in 24:
		best[i]=int(data.best[i])
		presses[i]=int(data.releases[i])
	shots=count
	highlight(int(data.selected))
	return true

func _number(x,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(x)) and float(x)==floorf(float(x)) and x>=lo and x<=hi

func read_from(base:String)->void:
	path=base.path_join("展厅记录").path_join("复拍.json")
	for suffix in ["",".bak",".next"]:
		if not FileAccess.file_exists(path+suffix):continue
		var file:=FileAccess.open(path+suffix,FileAccess.READ)
		if file==null:continue
		if file.get_length()>65536:
			file.close()
			continue
		var content:=file.get_as_text()
		file.close()
		var js:=JSON.new()
		if js.parse(content)==OK and unpack(js.data):
			recover=suffix!=""
			if recover:warning="已从上一次的副本恢复复拍记录。"
			return

func checkpoint()->bool:
	if path=="":return true
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return _error()
	var f:=FileAccess.open(path+".next",FileAccess.WRITE)
	if not f:return _error()
	var json:=JSON.stringify(encode())
	f.store_string(json)
	f.flush()
	var err:=f.get_error()
	f.close()
	if err!=OK or FileAccess.get_file_as_string(path+".next")!=json:return _error()
	if not recover and FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path,path+".bak")!=OK:return _error()
	if DirAccess.rename_absolute(path+".next",path)!=OK:return _error()
	recover=false
	warning=""
	return true

func _error()->bool:
	warning="暂时无法保存复拍进度。请将展厅放到可写目录。"
	return false
