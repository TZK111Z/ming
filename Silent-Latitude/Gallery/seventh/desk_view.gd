extends "res://hud.gd"
const Batch=preload("logbook.gd")
const Samples=preload("trace.gd")
const Wheat=Color("f3e4c4")
const Rust=Color("db7650")
const Warm=Color("ffb667")
const Olivine=Color("abdfb6")
const Coat=Color("0c2029")
const Mist=Color("afc5ca")
var dial_width:=842.
var mid:=.0
var center:=.0
var top_edge:=.0
var pad_on:=false
var journal
var k:=0
var t:=.0

func start()->void:
	super.start()
	layers["night"]=_fade(Color(Deep,.956),Color(Deep,.0),true)
	layers["card"]=_fade(Color("182e39"),Color("0b1d28"),false)
	layers["fog"]=_fade(Color(Deep,.03),Color(Deep,.933),false)

func keys(keyboard:String,button:String)->String:return button if pad_on else keyboard

func _draw()->void:
	if not gui or not gui.active or fonts.is_empty():return
	canvas=get_viewport_rect().size
	mid=canvas.x*.5
	center=canvas.y*.5
	top_edge=center-540.
	foot=canvas.y-100.
	journal=gui.paper
	k=journal.current
	t=gui.total_clock
	pad_on=gui.keymode=="pad"
	targets.clear()
	hot=""
	suppress=gui.popup!=""
	if gui.cut>.0:_box(.0,.0,canvas.x,canvas.y,Color(Deep,clampf(gui.cut/.27,.0,1.)*.934))
	match gui.state:
		"welcome":_arrival()
		"cinema":_screening()
		"matrix":_tuning()
		"letter":_page()
		"board":_case()
		"transfer":_transfer()
		"choice":_decision()
		"ending":_departure()
		"library":_photo()
	if gui.state not in ["cinema","transfer","library"]:_cap()
	if not suppress and gui.linger>.0:_message()
	if suppress:
		suppress=false
		_question()
	if not qa and (hot!="")!=hand:
		hand=hot!=""
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)

func _cap()->void:
	_box(.0,.0,canvas.x,99.,Color(Deep,.761))
	_rect_tex("top",.0,.0,canvas.x,141.,.641)
	_seven(77.,54.,23.,Wheat)
	_t(122.,42.,"第七把椅子",25,Wheat,B)
	_t(123.,70.,"N I G H T  W A T C H",15,Soft,Code)
	_line(Vector2(301.,34.),Vector2(301.,74.),Rule)
	var here={"welcome":"北岸收报台    /    07 号席","matrix":"监听室    /    声纹校对","letter":"北岸邮袋    /    补记落款","board":"返站清点    /    六枚铜环","ending":"北岸收报台    /    交班","choice":"北岸邮袋    /    最后一张"}
	_t(338.,55.,here[gui.state],22,Mist,N)
	var end:=canvas.x-47.
	_pill("home",end-182.,28.,182.,49.,keys("Esc","B")+"   "+("回展厅" if gui.state in ["welcome","ending"] else ("回邮袋" if gui.state=="letter" else "离开座位")),false,20)
	if gui.state=="matrix":
		_pill("board",end-347.,28.,146.,49.,keys("Tab","Start")+"  邮袋",false,20)
	else:_pill("full",end-325.,28.,125.,49.,"全屏",false,20)
	_plain("mute",end-518.,53.,150.,"声音   "+(str(roundi(gui.deck.volume*100.))+"%" if gui.deck.enabled else "关"),"wave",false,19)
	_plain("motion",end-692.,53.,160.,"镜头微动   "+("关" if gui.room.reduced else "开"),"",false,19)
	_plain("quality",end-829.,53.,114.,"高画质" if gui.room.high else "性能优先","",false,19)
	_line(Vector2(48.,99.),Vector2(end,99.),Color(Mist,.202))

func _seven(x:float,y:float,r:float,c:Color)->void:
	var p:=Vector2(x,y)
	draw_arc(p,r,.19,TAU-.91,60,c,1.92,true)
	draw_arc(p,r+5.,PI*.92,PI*1.54,29,Color(c,.74),1.34,true)
	for i in 7:
		var a:=float(i)*.208-.412
		_line(p+Vector2(cos(a),sin(a))*(r+2.),p+Vector2(cos(a),sin(a))*(r+(10. if i==2 else 6.)),Warm,1.62)
	_t(x-1.,y+.7,"07",int(r*.89),c,Strong,1)

func _stamp(x:float,y:float,s:String,accent:=Warm)->void:
	_box(x,y-10.,4.,20.,accent)
	_t(x+19.,y,s,19,accent,Code)

func _arrival()->void:
	_rect_tex("night",0.,0.,minf(canvas.x,1543.),canvas.y)
	_rect_tex("bottom",0.,canvas.y-341.,canvas.x,341.)
	var x:=maxf(119.,mid-1030.)
	var y:=top_edge+256.
	_stamp(x,y,"S I L E N T    L A T I T U D E     /     N°  07")
	_t(x-4.,y+104.,"第七把椅子",91,Wheat,B)
	_t(x,y+195.,"THE   SEVENTH   CHAIR",26,Mist,Code)
	_box(x,y+242.,668.,1.,Color(Mist,.42))
	if journal.started:
		_t(x,y+303.,"交班簿又翻到了你的这页。" if journal.complete else "磁带停在上一次听到的地方。",30,Wheat,N)
		_t(x,y+365.,"收录  %02d / 06       落款  %02d / 06       核对  %02d / 06"%[journal.count(),journal.addressed(),journal.arrived()],24,Ice)
		_t(x,y+416.,"已经写好的回信会收进画册。" if journal.complete else "换班之前，看看六个人还落下了什么。",23,Fog)
	else:
		_paragraph(x,y+307.,"六张被海水泡掉落款的画，一卷听不清的磁带。\n今晚你值夜班，在井口替他们看着家。",724.,31,Wheat,54.,3)
		_t(x,y+439.,"校对录音    /    找到寄信人    /    写一张回信",22,Mist)
	var title:="接过耳机"
	if journal.started:title="回到交班时" if journal.complete else "继续值班"
	_pill("go",x,y+527.,329.,74.,keys("E","A")+"     "+title,true,26,"",Warm)
	if journal.started:_pill("resetall",x+351.,y+527.,260.,74.,keys("R","RB")+"     重新值班",false,23)
	_t(x,canvas.y-72.,"独立短篇     /     进度自动保存到展厅目录",20,Mist)
	_t(canvas.x-67.,canvas.y-72.,"07    /    77° 08’ N       15° 21’ E",20,Wheat,Code,2)

func _cutbars(amt:float=87.)->void:
	_box(.0,.0,canvas.x,amt,Color("03070a"))
	_box(.0,canvas.y-amt,canvas.x,amt,Color("03070a"))
	_rect_tex("bottom",.0,canvas.y-amt-201.,canvas.x,201.,.687)

func _screening()->void:
	_cutbars()
	var titles={"start":"第七把椅子","address":"窗外的景色","finish":"交班"}
	_t(62.,43.,titles[gui.shot_type],23,Wheat,B)
	_t(267.,43.,"%02d    /    %02d"%[gui.shot_index+1,gui.reel.size()],19,Soft,Code)
	if gui.spoken!="":
		_t(canvas.x-69.,43.,Book.RADIO[gui.spoken].from+"    /    "+Book.RADIO[gui.spoken].speaker,21,Ice,N,2)
	var lines:=_wrap(gui.caption,minf(canvas.x*.75,1381.),32,N)
	var y:=canvas.y-148.-(lines.size()-1)*50.
	for line:String in lines:
		var measure:=_w(line,32)
		_box(mid-measure*.5-25.,y-24.,measure+50.,49.,Color(Color.BLACK,.62))
		_t(mid,y,line,32,Paper,N,1)
		y+=50.
	if gui.freeze:
		_box(mid-101.,center-39.,202.,78.,Color(Deep,.893))
		_t(mid,center,"播放已暂停",27,Wheat,B,1)
	_plain("pause",57.,canvas.y-44.,174.,keys("Space","X")+"   "+("继续" if gui.freeze else "暂停"),"",false,19)
	_plain("go",canvas.x-208.,canvas.y-44.,174.,keys("E","A")+"   跳过本段","",false,19)
	var w:float=(canvas.x-651.)/gui.reel.size()
	for j in gui.reel.size():
		var x:float=327.+j*w
		var f:float=1. if j<gui.shot_index else (.0 if j>gui.shot_index else gui.shot_time/gui.shot_length)
		_box(x,canvas.y-45.,w-8.,2.,Rule)
		_box(x,canvas.y-45.,(w-8.)*clampf(f,0.,1.),2.,Warm)

func _ticks(x:float,y:float,w:float)->void:
	for i in 6:
		var r:=w/6.
		var a:=x+r*i
		var col:=Olivine if journal.checked[i] else (Wheat if journal.found[i] else Soft)
		_box(a,y,r-9.,4.,Warm if k==i else Color(col,.5))
		_t(a,y+26.,"%02d"%(i+1),19,col,Code)
		if journal.found[i]:
			_t(a+r-12.,y+26.,"收" if journal.assigned[i]<0 else ("已核" if journal.checked[i] else "署"),16,col,N,2)
		else:_t(a+r-12.,y+26.,"•" if i==k else "–",18,Warm if i==k else Soft,Code,2)

func _tuning()->void:
	var w:=clampf(canvas.x*.471,902.,1080.)
	var x:=canvas.x-w-56.
	var y:=top_edge+136.
	var inner:=w-90.
	var a:=x+45.
	var live:bool=journal.aligned()
	var tone:=Olivine if live else Warm
	_rect_tex("bottom",.0,canvas.y-421.,x+93.,421.)
	_rect_tex("side",x-126.,.0,236.,canvas.y)
	_box(x,.0,canvas.x-x,canvas.y,Color(Deep,.754))
	_box(x,y,w,837.,Color(Deep,.935))
	_box(x+.5,y+.5,w-1.,836.,Color(Mist,.281),1.)
	_box(x,y,5.,52.,tone)
	_stamp(a,y+45.,"TA-63    /    CHANNEL   %02d"%[k+1],tone)
	var reading:String=gui.deck.timecode(Batch.TIMECODE[k])
	_t(x+w-45.,y+45.,"TC   "+reading+"   /   02:00",20,Mist,Code,2)
	_t(a-2.,y+113.,("可以收录了" if live else ["移动磁带","辨认方向","寻找峰谷","调整带速","翻面和变速","最后一段"][k]),41,Wheat,B)
	_t(x+w-48.,y+113.,"%3d %%"%journal.percentage(),48,tone,Strong,2)
	_box(a,y+162.,inner,1.,Rule)
	_box(a,y+161.,inner*journal.alignment,3.,tone)
	_waves(a,y+203.,inner,tone)
	var width:=(inner-39.)/4.
	var button:=keys("Q","X")+"   翻面"
	_pill("left",a,y+486.,width,59.,keys("A","←")+"   左移",gui.holding=="left",22,"",Warm)
	_pill("right",a+width+13.,y+486.,width,59.,keys("D","→")+"   右移",gui.holding=="right",22,"",Warm)
	if k>0:_pill("turn",a+2.*(width+13.),y+486.,width,59.,button, false,22)
	else:_t(a+2.5*width+26.,y+514.,"单面带",21,Soft,N,1)
	if k>2:_pill("speed",a+3.*(width+13.),y+486.,width,59.,keys("R","RB")+"   变速",false,22)
	else:_t(a+3.5*width+39.,y+514.,"恒速",21,Soft,N,1)
	_box(a,y+581.,inner,93.,Color(Tint,.57))
	_box(a,y+581.,3.,93.,tone)
	var detail:="按住 A 或 D，也可以直接拖动下排波形。把下排的高峰移到上排相同的位置。"
	if pad_on:detail="用十字键的左右方向移带。把下排的高峰移到上排相同的位置。"
	if k>0:detail="对照两排高低，看看磁带是不是放反了。需要时翻面，再移动磁带。"
	if k>2:detail="带速越快，波形越短。先匹配整段的宽度，再查看方向，最后左右移动。"
	if live:detail="两路声音已经重合。把这一段收进邮袋，翻看附在带盒里的画。"
	if gui.hint_time>.0:detail=gui.hint_text
	var lines:=_wrap(detail,inner-41.,22)
	_paragraph(a+21.,y+(613. if lines.size()>1 else 627.),detail,inner-41.,22,Wheat if gui.hint_time>.0 or live else Fog,32.,2)
	_pill("undo",a,y+719.,173.,65.,keys("Z","Back")+"   复位",false,21)
	_pill("hint",a+188.,y+719.,195.,65.,keys("H","Y")+"   "+("进一步" if gui.hint_stage==1 else "提示"),false,21)
	_pill("go",a+414.,y+719.,inner-414.,65.,keys("E","A")+"     确认收录",live,24,"",Olivine)
	var at:=maxf(64.,minf(113.,x*.099))
	_stamp(at,canvas.y-274.,"C A R R I E R    /    0 7",Wheat)
	_t(at-3.,canvas.y-201.,"第  %02d  段"%(k+1),43,Paper,B)
	_ticks(at,canvas.y-132.,minf(x-2.*at,610.))
	_t(x+w-5.,canvas.y-51.,"收录   %d / 6      ·      落款   %d / 6      ·      核对   %d / 6"%[journal.count(),journal.addressed(),journal.arrived()],19,Mist,N,2)

func _waves(x:float,y:float,w:float,tone:Color)->void:
	dial_width=w
	var h:=236.
	var over:=_hot("wave",Rect2(x,y,w,h))
	_box(x,y,w,h,Color("081a22"))
	var dx:=w/float(Batch.WIDTH)
	for i in range(0,Batch.WIDTH,4):_box(x+i*dx,y,1.,h,Color(Rule,.521))
	for i in 9:_box(x,y+i*(h/8.),w,1.,Color(Rule,.395))
	var d:float=clampf(journal.alignment,.0,1.)
	_box(x+floorf(w*.5),y,1.,h,Color(tone,.42))
	for n in 2:
		var pos:=y+76.+119.*n
		var c:=Ice if n==0 else tone
		var arr:Array=journal.original if n==0 else journal.visual
		_box(x,pos,w,1.,Color(c,.379))
		for i in Batch.WIDTH:
			var a:=float(arr[i])
			if a<=.0:continue
			var level:=maxf(1.7,minf(39.,a*40.))
			var strength:=.85+sin(t*3.+i*.124)*.125 if d>.999 else .902
			_box(x+i*dx+1.,pos-level,dx-2.,level*2.,Color(c,strength))
		var p:=pos-55.
		_t(x+11.,p,"参照声纹" if n==0 else "磁带声纹",18,c,B)
		if n==0:
			_t(x+w-14.,p,"幅度   /   LOW  –  HIGH",17,Soft,Code,2)
		else:
			_t(x+w-14.,p,("反面" if journal.reversals[k] else "正面")+"     "+Batch.SPEEDS[journal.rates[k]]+" cm/s",19,c,N,2)
	_box(x,y,w,h,Color(tone if over or gui.drag else Rule,1.),1.)

func _print_card(id:int,r:Rect2,border:=.0)->void:
	if border>.0:
		draw_rect(Rect2(r.position+Vector2(5.,8.),r.size).grow(border),Color(Color.BLACK,.49))
		draw_rect(r.grow(border),Wheat)
	draw_texture_rect(gui.pictures[id],r,false)

func _page()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.764))
	_rect_tex("night",0.,.0,mid,canvas.y,.6)
	var y:=top_edge+132.
	var at:=maxf(74.,mid-921.)
	var left:=minf(802.,mid-155.)
	var x:=mid-11.
	var w:=minf(canvas.x-x-62.,1034.)
	var a:=x+47.
	var inner:=w-94.
	var read:bool=journal.checked[k]
	var row:Dictionary=Book.RADIO[Samples.CUES[k]]
	var talking:bool=gui.deck.voice!=""
	_stamp(at,y+37.,"NORTH   SHORE   POST     /     Nº %02d"%(k+1))
	_t(at-2.,y+109.,Batch.CARDS[k],47,Wheat,B)
	var r:=Rect2(at+6.,y+184.,left-12.,(left-12.)*.6)
	_print_card(k,r,6.)
	_pill("card",at,y+678.,187.,54.,keys("P","R3")+"   保存画片",false,20)
	_pill("listen",at+204.,y+678.,183.,54.,keys("V","LB")+"   "+("停止" if talking else "听录音"),talking,20,"",Ice)
	_t(at+left,y+705.,row.speaker+"   /   "+row.from,20,Mist,N,2,left-407.)
	_box(at,y+758.,left,106.,Color(Deep,.797))
	_box(at,y+758.,4.,106.,Ice if talking else Rule)
	_paragraph(at+20.,y+(794. if _w(row.text,24)>left-43. else 811.),row.text,left-43.,24,Ice if talking else Wheat,37.,2)
	if talking and gui.deck.reader.playing:
		var done:float=clampf(gui.deck.reader.get_playback_position()/maxf(.1,row.time),.0,1.)
		_box(at,y+863.,left*done,2.,Ice)
	_rect_tex("card",x,y,w,868.,.969)
	_box(x+.5,y+.5,w-1.,867.,Color(Mist,.337),1.)
	_t(a,y+47.,"背面的铅笔字",26,Wheat,B)
	_t(a+inner,y+47.,"07    /    PENCIL   NOTES",17,Soft,Code,2)
	_box(a,y+84.,inner,1.,Rule)
	_paragraph(a,y+128.,Batch.LETTERS[k],inner,28,Paper,42.,5)
	_box(a,y+333.,inner,1.,Rule)
	_t(a,y+369.,"档案附注",20,Warm,B)
	var notes:String=gui.hint_text if gui.hint_time>.0 else Batch.NOTE[k]
	_paragraph(a,y+414.,notes,inner,22,Fog,33.,2)
	_t(a,y+510.,"落款已核对" if read else "谁寄出了这张画？",24,Wheat,B)
	if not read:_t(a+inner,y+510.,keys("1 – 6  或  方向键","十字键")+"    选择寄信人",19,Mist,N,2)
	var wid:=(inner-15.)*.5
	for j in 6:
		var top:=y+548.+float(j>>1)*65.
		var u:=a+(wid+15.)*(j%2)
		var n:int=journal.assigned.find(j)
		var taken:bool=n>=0 and n!=k
		var lock:bool=taken and journal.checked[n]
		var active:bool=gui.target_owner==j
		var over:bool=false if read else _hot("owner/"+str(j),Rect2(u,top,wid,54.))
		var c:=Olivine if active and read else (Warm if active else (Paper if over else (Soft if lock or read else Fog)))
		_box(u,top,wid,54.,Color(c,.147 if active or over else .052))
		_box(u+.5,top+.5,wid-1.,53.,c if active or over else Rule,1.)
		_t(u+18.,top+27.,Batch.NUMBERS[j],19,c,Code)
		_t(u+64.,top+27.,Batch.NAMES[j],21,c,B if active else N)
		_t(u+wid-19.,top+27.,Batch.DUTY[j]+("  ✓" if lock else ("  ◆" if taken else "")),19,c,N,2)
	if read:
		_pill("go",a,y+777.,inner,56.,keys("E","A")+"    返回邮袋",true,22,"",Olivine)
	else:
		var next:int=journal.assigned.find(gui.target_owner)
		var other:=next>=0 and next!=k
		var action:="调换落款" if other else "写上名字"
		if other and journal.checked[next]:action="姓名已核对"
		_pill("hint",a,y+777.,183.,56.,keys("H","Y")+"   线索",false,20)
		_pill("go",a+196.,y+777.,inner-196.,56.,keys("E","A")+"    "+action+"    /    "+Batch.NAMES[gui.target_owner],true,22,"",Warm)
	_t(at,canvas.y-37.,keys("1–6  选人      E  确认      Tab  邮袋","十字键  选人      A  确认      Start  邮袋"),18,Soft)
	_t(x+w,canvas.y-37.,"◆   已占用的落款可以调换        ✓   已核对的姓名固定",18,Mist,N,2)

func _case()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.787))
	var x:=maxf(98.,mid-974.)
	var w:=canvas.x-2.*x
	var y:=top_edge+165.
	var r:=(w-44.)/3.
	_t(x-2.,y,"夜班邮袋",48,Wheat,B)
	_t(x+263.,y+7.,"收录   %02d / 06        落款   %02d / 06        核对   %02d / 06"%[journal.count(),journal.addressed(),journal.arrived()],23,Fog,N)
	_t(x+w,y+7.,keys("1 – 6   直接打开","十字键   移动")+"      "+keys("E","A")+"   查看",20,Mist,N,2)
	for i in 6:
		var u:=x+(r+22.)*(i%3)
		var v:=y+69.+floori(i/3.)*318.
		var on:bool=i==gui.editor
		var known:bool=journal.found[i]
		var set_to:int=journal.assigned[i]
		var arrived:bool=journal.checked[i]
		var hover:=_hot("mail/"+str(i),Rect2(u,v,r,297.))
		var c:=Warm if on or hover else (Olivine if arrived else Fog)
		_box(u,v,r,297.,Color(Deep,.949))
		if known:
			var a:Rect2=Rect2(u+1.,v+1.,r-2.,197.)
			var h:=1500.*197./(r-2.)
			draw_texture_rect_region(gui.pictures[i],a,Rect2(.0,(900.-h)*.466,1500.,h))
			_rect_tex("bottom",u+1.,v+96.,r-2.,102.,.373)
		else:
			_rect_tex("card",u+1.,v+1.,r-2.,196.)
			var s:Array=Samples.SAMPLES[i]
			var dx:=(r-89.)/float(s.size())
			for j in s.size():
				var a:=.712*float(s[j])+.57
				_box(u+44.+dx*j,v+109.-a,dx-2.,a*2.,Color(Soft,.626))
		_box(u+17.,v+15.,133.,38.,Color(Deep,.908))
		_t(u+28.,v+34.,"%02d"%(i+1),19,c,Code)
		var tag:="已核对" if arrived else ("待复核" if journal.tries>0 and set_to>=0 else ("已落款" if set_to>=0 else ("待落款" if known else "待收录")))
		_t(u+68.,v+34.,tag,18,Olivine if arrived else (Warm if set_to<0 or journal.tries>0 else Mist),B)
		_box(u+.5,v+.5,r-1.,296.,c if hover or on else Rule,2. if on else 1.)
		_t(u+25.,v+246.,Batch.CARDS[i] if known else "录音带    /    %02d"%(i+1),26,c,B,0,r*.48)
		_t(u+r-23.,v+247.,Batch.NAMES[set_to] if set_to>=0 else ("未署名" if known else gui.deck.timecode(Batch.TIMECODE[i])),21,Olivine if arrived else Mist,N,2,r*.39)
	var line:="六段全部补好落款，再让清点柜核对。"
	if journal.addressed()==6:line="六张卡都写好了。请核对寄信人。"
	if journal.tries>0:line="已核对的姓名会保留。继续调换剩余落款。"
	if gui.hint_time>.0:line=gui.hint_text
	_paragraph(x,y+747.,line,w-855.,23,Wheat,32.,2)
	_pill("hint",x+w-774.,y+722.,150.,62.,keys("H","Y")+"   提示")
	_pill("go",x+w-609.,y+722.,217.,62.,keys("E","A")+"   查看选中项")
	_pill("verify",x+w-377.,y+722.,377.,62.,keys("F","X")+"   "+("核对六张卡" if journal.addressed()==6 else "继续未完成的卡"),true,23,"",Warm)
	_t(mid,canvas.y-58.,"返  站  清  点      /      R E T U R N    R E G I S T E R",17,Soft,Code,1)

func _transfer()->void:
	_cutbars(83.)
	_t(67.,43.,"铜环回收",22,Wheat,B)
	_t(canvas.x-67.,43.,"RETURN   REGISTER    /    06",18,Mist,Code,2)
	_t(67.,canvas.y-42.,keys("E","A")+"   快进",19,Soft)
	var seen:=0
	for i in 6:
		if gui.tag_cleared[i]>.7:seen+=1
	var s:="已核对   %02d   /   06   枚铜环"%seen
	_t(mid,canvas.y-42.,s,25,Wheat,B,1)

func _decision()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.79))
	var y:=top_edge+191.
	var width:=minf(774.,mid-102.)
	var gap:=53.
	_t(mid,y,"从你的厨房窗户，能看见什么？",44,Wheat,B,1)
	_t(mid,y+76.,"选一张画，寄给下一位坐在这里的人。",24,Fog,N,1)
	for j in 2:
		var x:=mid+gap*.5+(width+gap)*(j-1)
		var at:=y+155.
		var on:bool=gui.answer==j
		var over:=_hot("choose/"+str(j),Rect2(x-9.,at-9.,width+18.,width*.6+107.))
		var accent:=Warm if on else (Paper if over else Mist)
		_box(x-11.,at-11.,width+22.,width*.6+112.,Color(Deep,.945))
		_box(x-12.,at-12.,width+24.,width*.6+114.,accent if on or over else Rule,2.)
		_print_card(6+j,Rect2(x,at,width,width*.6))
		if not on:_box(x,at,width,width*.6,Color(Deep,.28))
		_t(x+22.,at+width*.6+47.,"%02d"%(j+1),23,accent,Code)
		_t(x+94.,at+width*.6+46.,Batch.CARDS[6+j],30,accent,B)
		_t(x+width-26.,at+width*.6+46.,"已寄过" if journal.unlocked&(1<<j) else "未寄出",21,Mist,N,2)
	_t(mid-253.,y+810.,keys("A / D","← / →")+"    选择画片",22,Mist,N,2)
	_pill("go",mid-199.,y+773.,398.,70.,keys("E","A")+"      寄出回信",true,26,"",Warm)

func _departure()->void:
	_rect_tex("night",0.,0.,1486.,canvas.y)
	_rect_tex("bottom",0.,canvas.y-319.,canvas.x,319.)
	var x:=maxf(104.,mid-945.)
	var y:=top_edge+231.
	_stamp(x,y,"07   /   E N D   O F   W A T C H")
	_t(x-3.,y+91.,"交班了。",69,Wheat,B)
	_paragraph(x,y+213.,Batch.FAREWELL[gui.answer][2],772.,30,Paper,53.,3)
	_t(x,y+363.,"已核对六枚铜环     /     回信 · "+Batch.CARDS[gui.answer],24,Ice)
	_box(x,y+418.,684.,1.,Color(Mist,.43))
	_t(x,y+474.,"操作时长    "+gui.deck.timecode(journal.elapsed)+"      调带    %d      核对    %d"%( [journal.turns,journal.tries] ),21,Mist)
	_pill("go",x,y+559.,327.,68.,keys("E","A")+"    翻看画册",true,24,"",Warm)
	_pill("answer",x+343.,y+559.,319.,68.,keys("Q","X")+"    再写一封",false,23)
	_pill("replay",x,y+647.,327.,60.,keys("V","LB")+"    重听交班录音",false,21)
	_pill("resetall",x+343.,y+647.,319.,60.,keys("R","RB")+"    重新值班",false,21)
	_t(x,canvas.y-60.,"回信已归档。画册里可保存每一幅画。",21,Fog)
	_t(canvas.x-74.,canvas.y-60.,"NORTH   RELAY    /    FIELD   ARCHIVE",18,Soft,Code,2)

func _photo()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.882))
	var j:int=gui.gallery_page
	var w:=minf(1500.,minf(canvas.x-274.,(canvas.y-303.)/.6))
	var h:=w*.6
	var x:=mid-w*.5
	var y:=center-h*.5-14.
	_stamp(x,y-66.,"WINDOWS     /     %02d"%(j+1))
	_t(x+w,y-66.,Batch.CARDS[j],33,Wheat,B,2)
	_print_card(j,Rect2(x,y,w,h),6.)
	_pill("left",x-115.,center-39.,76.,78.,"←",false,28)
	_pill("right",x+w+39.,center-39.,76.,78.,"→",false,28)
	_pill("home",x,y+h+57.,213.,60.,keys("Esc","B")+"   返回交班",false,22)
	_pill("card",x+w-298.,y+h+57.,298.,60.,keys("P","A")+"    保存原画",true,22,"",Warm)
	for n in 8:
		var left:=mid+(n-4)*53.
		var found:bool=journal.found[n] if n<6 else journal.unlocked&(1<<(n-6))!=0
		var a:=_hot("album/"+str(n),Rect2(left,y+h+54.,50.,64.)) if found else false
		_t(left+25.,y+h+85.,"%02d"%(n+1) if found else "--",20,Warm if n==j else (Paper if found or a else Soft),Code,1)
		_box(left+9.,y+h+112.,32.,2.,Warm if n==j or a else Rule)
	
func _message()->void:
	var w:=minf(canvas.x-85.,maxf(340.,_w(gui.toast,21,B)+86.))
	var y:=145. if gui.state in ["matrix","letter"] else 121.
	_box(mid-w*.5,y-26.,w,55.,Color(Deep,.993))
	_box(mid-w*.5,y-26.,w,2.,Warm)
	_t(mid,y+2.,gui.toast,21,Wheat,B,1,w-28.)

func _question()->void:
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.778))
	var x:=mid-379.
	var y:=center-187.
	var r:bool=gui.popup=="reset"
	_rect_tex("card",x,y,758.,374.)
	_box(x+.5,y+.5,757.,373.,Rule,1.)
	_box(x,y,75.,3.,Warm)
	_t(x+53.,y+68.,"重新开始这次值班？" if r else "离开第七把椅子？",35,Wheat,B)
	var note:="六张画和录音要从头整理。已经寄过的回信仍会保留在画册里。" if r else "短篇进度会自动保存。回到展厅后，随时可以戴上耳机继续。"
	if not r and not journal.valid_save:note="进度写入失败。离开后这次值班的改动将丢失。"
	_paragraph(x+53.,y+148.,note,652.,24,Fog,40.,3)
	_pill("no",x+53.,y+264.,315.,61.,"取消",gui.side==0,23,"",Warm)
	_pill("yes",x+387.,y+264.,315.,61.,"重新开始" if r else "回展厅",gui.side==1,23,"",Warm)
