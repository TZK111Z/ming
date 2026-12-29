extends "res://hud.gd"
const Film=preload("frame.gd")
const Bone=Color("f6e5be")
const Jade=Color("98e4c5")
const Brass=Color("ffb25f")
const Coal=Color("081117")
const Bakelite=Color("10232c")
const Tray=Color("162731")
const Mist=Color("a7c1ca")
const Seal=Color("ea683c")
const Title=Color("f2f3ea")
const Redline=Color("ff784b")
const NightBlue=Color("0c1a24")
var book
var pad:=false
var mid:=.0
var center:=.0
var upper:=.0
var frame:=Rect2()
var a:=0
var l:=0
var when:=.0
var good:=false
var feature:=[]
var item:={}

func key(input0:String,input1:String)->String:
	return input1 if pad else input0

func _draw()->void:
	if not gui or not gui.active or fonts.is_empty():return
	canvas=get_viewport_rect().size
	book=gui.guide
	frame=Film.frame_rect(canvas)
	when=gui.clock
	mid=canvas.x*.5
	center=canvas.y*.5
	upper=center-540.
	pad=gui.keymode=="pad"
	targets.clear()
	hot=""
	a=book.selected
	l=book.roll
	feature=Film.C[a]
	item=Film.entry(a)
	good=book.ready
	suppress=gui.show_help
	if gui.state=="roll":
		_contacts()
	else:
		_view()
		_side()
		if gui.exposure>.0:
			_box(frame.position.x,frame.position.y,frame.size.x,frame.size.y,Color(Bone,clampf(gui.exposure/.248,.0,1.)*.639))
		if gui.switching>.0:draw_rect(frame,Color(Coal,clampf(gui.switching/.27,.0,1.)))
	_ribbon()
	if suppress:
		suppress=false
		_instructions()
	elif gui.toast_time>.0:
		var w:=maxf(514.,_w(gui.message,21,B)+57.)
		_box(mid-w*.5,78.,w,56.,Color(Coal,.985))
		_box(mid-w*.5,78.,w,2.,Brass)
		_t(mid,106.,gui.message,21,Bone,B,1,w-17.)
	if not qa and (hot!="")!=hand:
		hand=hot!=""
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
		
func _iris(at:Vector2,r:float,c:Color)->void:
	draw_arc(at,r,.0,TAU,63,c,2.3,true)
	draw_arc(at,r*.78,.0,TAU,50,c,1.61,true)
	for j in 6:
		var v:=Vector2.from_angle(PI*.333*j)
		_line(at+v*r*.78,at+v.rotated(1.013)*r*.322,c,2.)
	_box(at.x+r-3.,at.y-r-1.,6.,6.,Seal)

func _ribbon()->void:
	var end:=canvas.x-53.
	_box(.0,.0,canvas.x,89.,Coal)
	_iris(Vector2(78.,45.),24.,Bone)
	_t(126.,42.,"底片室",28,Bone,B)
	_t(252.,45.,"R E P H O T O G R A P H Y",17,Mist,Code)
	_box(548.,26.,1.,39.,Rule)
	var name0:="复拍档案" if gui.state=="roll" else ("比对相机" if gui.state=="study" else "冲印记录")
	_t(584.,45.,name0,22,Paper,B)
	_t(735.,45.,"%02d / 24"%book.completed(),21,Jade,Code)
	_plain("quality",end-619.,45.,119.,"高画质" if gui.host.studio.high else "性能优先","",false,19)
	_plain("music",end-498.,45.,109.,"配乐 "+("关" if gui.host.deck.paused else "开"),"",false,19)
	_plain("help",end-379.,45.,173.,key("F1","Start")+"   玩法","question",false,19)
	_pill("back",end-195.,21.,195.,49.,key("Esc","B")+"    "+("回展厅" if gui.state=="roll" else "回底片室"),false,20)
	_box(48.,88.,canvas.x-96.,1.,Rule)

func _contacts()->void:
	_rect_tex("depth",.0,.0,canvas.x,canvas.y)
	var x:=maxf(mid-1046.,72.)
	var w:=canvas.x-x*2.
	var y:=upper+111.
	for n in 3:
		var u:=x+n*339.
		var selected:=n==l
		var hover:=_hot("tab/"+str(n),Rect2(u,y,316.,67.))
		if selected:_box(u,y+62.,304.,3.,Brass)
		if hover:_box(u,y,313.,63.,Color(Paper,.047))
		_t(u+8.,y+30.,Film.LABELS[n],25,Brass if selected else (Paper if hover else Mist),B if selected else N)
		_t(u+288.,y+30.,"%d/8"%book.completed(n),19,Brass if selected else Mist,Code,2)
	_t(x+w,y+34.,key("Q / E","LB / RB")+"    换卷        "+key("方向键","十字键")+"    选片        "+key("Enter","A")+"    开始复拍",21,Fog,N,2,w-1048.)
	var tile:=(w-57.)*.25
	var tall:=309.
	for i in 8:
		var k:=l*8+i
		var u:=x+(i%4)*(tile+19.)
		var v:=y+92.+(i>>2)*(tall+22.)
		var on:=k==a
		var over:=_hot("tile/"+str(k),Rect2(u,v,tile,tall))
		var age:=int(book.best[k])
		var glow:=Brass if on or over else (Jade if age>0 else Fog)
		_box(u,v,tile,tall,Color("101f29"))
		var width:=minf(tile-21.,322.)
		var body:=Rect2(u+(tile-width)*.5,v+10.,width,width*.75)
		_box(u+9.,v+10.,tile-18.,242.,Color("060c11"))
		draw_texture_rect(gui.shown[k],body,false,Color.WHITE if on or over or age>0 else Color("b3bbba"))
		for j in 8:
			for m in 2:_box(u+(tile-28. if m==1 else 17.),v+22.+29.7*j,12.,13.,Color(Soft,.211))
		_box(u+.5,v+.5,tile-1.,tall-1.,glow if on or over else Rule,2.)
		_box(u+17.,v+18.,61.,32.,Color(Coal,.939))
		_t(u+47.,v+34.,"%02d"%(k+1),19,glow,Code,1)
		if age>0:
			_box(u+tile-99.,v+18.,82.,32.,Color(Coal,.94))
			_t(u+tile-57.,v+34.,str(age)+" %",19,Jade,Code,1)
		_t(u+21.,v+280.,Film.C[k][8],22,glow,B,0,tile*.56)
		_t(u+tile-21.,v+280.,Film.entry(k).title,17,Mist,N,2,tile*.398)
	var q:=y+786.
	_box(x,q-23.,w,1.,Rule)
	if book.completed(l)==8:
		_paragraph(x,q+28.,Film.ROLLS[l],w-643.,23,Bone,35.,2)
	else:
		var headers:=["照着右侧底片，转动取景器中的模型。前三张会逐步教你调整方位、高度和远近。","第二卷要重新布光。先比较阴影的颜色，再把底片里的物体和眼前的轮廓对齐。","第三卷里的机器正在工作。切换动作，让锯盘、护板和支撑缸回到记录里的位置。"]
		_paragraph(x,q+20.,headers[l],w-616.,23,Bone,35.,2)
	_pill("next",x+w-582.,q+4.,258.,67.,key("空格","X")+"   "+("再拍一次" if book.completed()==24 else "下一张未拍"),false,21)
	_pill("go",x+w-308.,q+4.,308.,67.,key("Enter","A")+"    复拍  %02d"%(a+1),true,24,"",Brass)
	_t(x,canvas.y-47.,"长  明  站      /      工 程 摄 影 底 片       ·       2038",18,Soft,Code)
	_t(x+w,canvas.y-47.,"已冲印      %02d / 24        精选      %02d / 24"%[book.completed(),book.stars()],19,Jade,N,2)

func _view()->void:
	var b:=frame
	var x:=b.position.x
	var y:=b.position.y
	var w:=b.size.x
	var h:=b.size.y
	var r:=b.end.x
	var bottom:=b.end.y
	var confirming:bool=gui.state=="print"
	_box(.0,.0,canvas.x,y,Coal)
	_box(.0,y,x,h,Coal)
	_box(r,y,canvas.x-r,h,Coal)
	_box(.0,bottom,canvas.x,canvas.y-bottom,Coal)
	var glow:=Jade if good else Brass
	if not confirming:
		if gui.overlay:
			draw_texture_rect(gui.shown[a],b,false,Color(1.,1.,1.,.51))
		if gui.show_lines:
			for i in [1,2]:
				_box(x+w*i/3.,y,1.,h,Color(Bone,.179))
				_box(x,y+h*i/3.,w,1.,Color(Bone,.179))
			var at:=b.get_center()
			draw_arc(at,27.,.0,TAU,57,Color(glow,.639),1.2,true)
			for i in 4:
				var n:=Vector2.from_angle(i*PI*.5)
				_line(at+n*20.,at+n*36.,glow,1.7)
		_hot("drag",b)
	_box(x-1.,y-1.,w+2.,h+2.,Color(glow,.688),1.)
	for e in [Vector2(1.,1.),Vector2(1.,-1.),Vector2(-1.,1.),Vector2(-1.,-1.)]:
		var v:Vector2=b.get_center()+b.size*e*.5
		_line(v,v-Vector2(e.x*27.,0.),glow,3.)
		_line(v,v-Vector2(0.,e.y*27.),glow,3.)
	var sy:=y-21.
	_t(x,sy,"LIVE    /    "+item.en,18,Mist,Code)
	_t(r,sy,"N°  %02d    ·    %s"%[a+1,item.views[feature[1]]],18,glow,N,2)
	var u:=bottom+42.
	if confirming:
		_t(x,u,"冲印完成     /     %02d    "%(a+1)+feature[8],26,Bone,B)
		_t(r,u,"按下快门  %d  次     /     用时  %s"%[book.attempts,gui.host.deck.timecode(book.elapsed)],20,Mist,N,2)
		_t(x,u+68.,"按 "+key("P","X")+" 可将左侧复拍画面保存为无界面 PNG。",21,Soft)
		return
	var nx:=x
	var span:=(w-5.*12.)/6.
	var prompts:=[["A","←","左转"],["D","→","右转"],["W","↑","抬高"],["S","↓","降低"],["Q","LB","拉远"],["E","RB","推近"]]
	for j in 6:
		var pos:=nx+(span+12.)*j
		var row:Array=prompts[j]
		var locked:bool=(a==0 and j in [2,3]) or (not book.req_zoom and j>=4)
		if locked:
			if j%2==0:
				_box(pos,u-24.,span*2.+12.,50.,Color(Tint,.264))
				_t(pos+span+6.,u,"高度固定" if j<4 else "倍率固定",19,Soft,N,1)
		else:
			_pill("nudge/"+row[0],pos,u-24.,span,50.,key(row[0],row[1])+"  "+row[2],gui.keys.has(gui.CLICK[row[0]]),20,"",Brass)
	_pill("overlay",x,u+43.,264.,49.,key("Space","X")+"    底片叠印",gui.overlay,20,"",Jade)
	if pad:_t(x+294.,u+67.,"右摇杆   微调      左摇杆   调整机位",19,Mist,N)
	else:
		_pill("lines",x+278.,u+43.,189.,49.,"C    三分线",gui.show_lines,20,"",Jade)
		_t(x+492.,u+67.,"拖动取景器   /   滚轮变焦   /   Shift 微调",19,Mist,N,0,w-499.)

func _side()->void:
	var x:=frame.end.x+56.
	var w:=minf(729.,canvas.x-x-56.)
	var y:=upper+117.
	var r:=x+w
	var print0:bool=gui.state=="print"
	var c:=Jade if good else Brass
	_rect_tex("depth",x-16.,y-13.,w+32.,941.)
	_box(x-16.,y-13.,w+32.,941.,Rule,1.)
	x+=20.
	w-=40.
	r=x+w
	_t(x,y+33.,feature[8],34,Bone,B,0,w*.64)
	_t(r,y+33.,Film.NUMS[l],18,Mist,Code,2,w*.4)
	var art:=Rect2(x+7.,y+88.,436.,327.)
	var label:=art.end.x+25.
	var side:=r-label
	_box(x,y+81.,450.,366.,Bone)
	draw_texture_rect(gui.shown[a],art,false)
	_t(x+12.,y+430.,"SL   /   NEG   %02d    •    4 : 3"%(a+1),16,Bakelite,Code)
	_t(x+435.,y+430.,item.title,17,Bakelite,B,2,185.)
	_t(label,y+101.,"本次匹配",19,Mist,B)
	_t(label,y+166.,str(book.score)+"%",51,c,Strong,0,side)
	_box(label,y+212.,side,3.,Rule)
	_box(label,y+211.,side*float(book.score)/100.,4.,c)
	_t(label,y+250.,"最佳记录",18,Mist)
	_t(label,y+289.,str(book.best[a])+"%" if book.best[a]>0 else "—",25,Bone,Code,0,side)
	_t(label,y+346.,"底片编号",18,Mist)
	_t(label,y+388.,"%02d / 24"%(a+1),23,Fog,Code)
	if print0:
		_finish(x,y,w)
		return
	var names:=["方位","高度","倍率"]
	var captions:=["%03.0f°"%fposmod(book.view.x,360.),"%+.0f°"%book.view.y,"%.2f×"%(1./book.view.z)]
	var strip:=(w-24.)/3.
	for j in 3:
		var u:=x+(strip+12.)*j
		var v:=y+482.
		var ok:bool=book.near[j]<=1.0001
		var fixed:bool=(a==0 and j==1) or (not book.req_zoom and j==2)
		var err:float=book.gaps[j]
		var hue:=Soft if fixed else (Jade if ok else Brass)
		_box(u,v,strip,87.,Color(Tint,.73))
		_t(u+11.,v+24.,names[j],18,Mist)
		var state0:="固定" if fixed else ("已对齐" if ok else "待调")
		_t(u+strip-12.,v+24.,state0,17,hue,N,2)
		_t(u+11.,v+59.,captions[j],23,hue,Strong)
		_box(u+11.,v+82.,strip-22.,2.,Rule)
		_box(u+11.,v+82.,(strip-22.)*(1. if ok else maxf(.05,1.-float(book.near[j])*.122)),2.,hue)
	var slot:=(w-14.)*.5
	var named:=[Film.COLOR[book.light],item.actions[book.pose]]
	for n in 2:
		var left:=x+n*(slot+14.)
		var v:=y+589.
		var available:bool=book.req_light if n==0 else book.req_pose
		var okay:bool=feature[7]==book.light if n==0 else feature[2]==book.pose
		var action:=key("L","L3") if n==0 else key("X","R3")
		var job:="布光" if n==0 else "动作"
		if available:_pill("light" if n==0 else "pose",left,v,slot,57.,action+"   "+job+"   /   "+named[n],true,20,"",Jade if okay else Brass)
		else:
			_box(left,v,slot,57.,Color(Tint,.344))
			_t(left+slot*.5,v+28.,job+"已固定    "+named[n],19,Soft,N,1,slot-17.)
	var instruction:String=feature[10]
	if a==0:instruction=key("左右拖动模型或用 A 和 D 调整方位。","用左摇杆或十字键调整方位。")+"方位显示已对齐时，按快门。"
	elif a==1:instruction=key("用 W 和 S 调高度，A 和 D 调方位。","十字键上下调高度，左右调方位。")+"按叠印键能看到两幅画面重合。"
	elif a==2:instruction=key("滚轮或 Q 和 E 调倍率。按住 Shift 可微调。","用 LB 和 RB 调倍率，右摇杆可以微调机位。")
	if good:instruction="所有项目都已对齐。现在可以按快门，也可以继续微调到更高的匹配度。"
	elif gui.hint_time>.0:instruction=book.guide(gui.guide_level,pad)
	elif book.req_pose and feature[2]!=book.pose:instruction="动作还没选对。"+feature[10]
	elif book.req_light and feature[7]!=book.light:instruction="布光还没选对。"+feature[10]
	_box(x,y+678.,w,93.,Color(Tint,.793))
	_box(x,y+678.,4.,93.,c)
	_paragraph(x+21.,y+(711. if _w(instruction,21)>w-42. else 725.),instruction,w-42.,21,Bone if gui.hint_time>.0 else Fog,32.,2)
	_pill("reset",x,y+805.,w*.214,62.,key("R","Back")+"  复位",false,20)
	_pill("hint",x+w*.214+11.,y+805.,w*.226,62.,key("H","Y")+"   "+("精调" if gui.guide_level>0 else "提示"),false,20)
	var b:=x+w*.44+22.
	_pill("go",b,y+805.,r-b,62.,key("Enter","A")+"    按快门",true,23,"",c)
	_t(x+w*.5,y+899.,"可多次复拍，保留每张底片的最高匹配度。",17,Soft,N,1,w-6.)

func _finish(x:float,y:float,w:float)->void:
	var text0:="已完成全卷" if gui.roll_toast else ("新纪录" if book.score>gui.old_best else "复拍完成")
	if book.completed()==24 and gui.roll_toast:text0="影像档案齐全"
	_box(x,y+472.,w,1.,Rule)
	_t(x,y+518.,text0,30,Jade,B)
	var r:=x+w
	for i in 3:
		var p:=Vector2(r-24.-(2-i)*47.,y+516.)
		var c:=Brass if i<book.rating else Rule
		draw_arc(p,14.,.0,TAU,36,c,1.9,true)
		if i<book.rating:draw_circle(p,8.,c)
	_t(x,y+582.,"摄影手记   /   ROLL %02d"%(l+1),20,Brass,B)
	_paragraph(x,y+630.,feature[9],w,23,Bone,37.,4)
	_pill("save",x,y+802.,w*.246,65.,key("P","X")+"   保存照片",false,19)
	_pill("retry",x+w*.246+11.,y+802.,w*.22,65.,key("R","Y")+"   重拍",false,20)
	var u:=x+w*.466+22.
	_pill("go",u,y+802.,r-u,65.,key("Enter","A")+"    "+("回底片室" if gui.roll_toast else "下一张"),true,22,"",Jade)
	_t(x+w*.5,y+899.,"已完成  %02d / 24        96%% 以上计为精选"%book.completed(),18,Soft,N,1)

func _instructions()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Coal,.886))
	var x:=mid-578.
	var y:=center-384.
	_rect_tex("depth",x,y,1156.,768.)
	_box(x+.5,y+.5,1155.,767.,Rule,1.)
	_box(x,y,124.,4.,Brass)
	_t(x+57.,y+69.,"复拍任务",40,Bone,B)
	_t(x+1093.,y+71.,"F I E L D    A R C H I V E     /     24",19,Soft,Code,2)
	_paragraph(x+57.,y+142.,"底片室里有三卷旧照片。参考右边的底片，在左边重现拍摄现场。所有项目对齐以后按快门，就能读到那天的摄影手记。三个圆章分别对应通过、88% 和 96%。",1042.,24,Fog,39.,3)
	var entries:=[
		["转动机位","拖动左图或按 WASD","左摇杆 / 十字键"],
		["调整倍率","滚轮或 Q E","LB  RB"],
		["小幅调整","按住 Shift","右摇杆 / 按住 LT"],
		["叠印底片","空格","X"],
		["切换布光 / 动作","L  /  X","按下左 / 右摇杆"],
		["提示 / 进一步提示","H  /  再按 H","Y  /  再按 Y"],
		["按快门 / 保存","Enter  /  P","A  /  X"],
		["回底片室 / 再按回展厅","Esc","B"]
	]
	for i in entries.size():
		var u:=y+272.+i*48.
		_box(x+58.,u-24.,1040.,1.,Rule)
		_t(x+59.,u,entries[i][0],21,Paper)
		_t(x+456.,u,entries[i][1],21,Fog)
		_t(x+793.,u,entries[i][2],21,Mist)
	_pill("back",mid-158.,y+669.,316.,62.,key("Enter","A")+"   返回",true,22,"",Brass)
