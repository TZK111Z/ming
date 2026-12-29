extends "canvas.gd"
## Machine-level notices and the two-line cinema caption track.
const Mix=preload("res://app/mixer.gd")
const Controls=preload("res://core/controls.gd")
var source:Mix
var keys:Controls
var cfg:Dictionary
var state:=""
var iris:=1.
var loading:=""
var load_no:=""
var wipe:=.0
var saved_for:=.0
var notice_for:=.0
var status_line:=""
var important:=false
var changed:=""
var tips:=.0
var skipping:=.0
var cinematic:=false
var station_trace:=""
var trace_phase:=.0
var film_black:=.0
var title:=""
var below:=""
var heading:=""
var stamp:=0.
var layout:Dictionary={}
var saving_live:=true
var blackout:Color=Color("02060a")
var film_scale:=1.
var line_hint:=""
var slow_mode:=false
var chapter_splash:=false

func setup(sound:Mix,input:Controls,options:Dictionary) -> void:
	source=sound
	keys=input
	use_options(options)

func use_options(opt:Dictionary) -> void:
	super(opt)
	cfg=opt
	layout.clear()

func mark(text:String,urgent:=false,display:=3.25) -> void:
	status_line=text
	important=urgent
	notice_for=display

func saved(description:String) -> void:
	saved_for=1.85
	changed=description

func reset_movie() -> void:
	station_trace=""
	film_black=0.
	cinematic=false
	title=""
	below=""
	heading=""
	stamp=0.
	skipping=0.
	tips=0.
	line_hint=""
	iris=0.

func tick(dt:float,mode:String) -> void:
	canvas_time+=dt
	state=mode
	notice_for=maxf(0.,notice_for-dt)
	saved_for=maxf(0.,saved_for-dt)
	tips=maxf(0.,tips-dt)
	metrics()
	queue_redraw()

func _draw() -> void:
	start()
	if cinematic and state=="film":
		var h:=minf(size.y,size.x/2.29)
		var edge:=maxf(0.,.5*(size.y-h))
		rect(area.position.x-1.,area.position.y-1.,size.x+2.,edge+1.,Color.BLACK)
		rect(area.position.x-1.,area.end.y-edge,size.x+2.,edge+1.,Color.BLACK)
		if film_black>.001:full(Color(Color.BLACK,film_black))
		if stamp>.001:
			if station_trace=="air":air_panel()
			elif station_trace=="archive":recorder()
			else:film_label()
		if line_hint!="":
			var w:=minf(1314.,tw(line_hint,25,MEDIUM)+41.)
			rect(960.-w*.5,805.,w,44.,Color("020d16cc"))
			label(960.,827.,line_hint,25,PAPER,MEDIUM,1,1280.,3)
		if tips>0. or skipping>0.:
			alpha=clampf(maxf(skipping*4.,tips*3.),0.,1.)
			var left:=1570.+minf(origin.x*.5,236.)
			var y:=1012.+minf(origin.y*.55,117.)
			key_hint(left,y,keys.hint(Controls.SKIP),"长按跳过",PAPER,23)
			if skipping>0.:
				rect(left,y+31.,214.,3.7,Color(PAPER,.23))
				rect(left,y+31.,214.*skipping,3.7,accent)
			alpha=1.
	if not cfg.is_empty() and cfg.caption and source:
		if state in ["field","film","driving","ocean","sea","cinematic","radio"] and not source.held and not source.source.is_empty():
			subtitles(source.source,source.remain,source.elapsed)
		elif state=="preview" and not source.preview.is_empty():
			subtitles(source.preview,source.rewind,float(source.preview.seconds)-source.rewind)
	if saved_for>0. and saving_live and state in ["field","driving","ocean","sea","menu"]:
		draw_saved()
	if iris>.001:
		full(Color(blackout,clampf(iris,0.,1.)))
		if not loading.is_empty() and iris>.74:
			alpha=smoothstep(.74,1.,iris)
			draw_dial()
			alpha=1.
	if notice_for>0. and iris<.35:
		draw_message()

func draw_message() -> void:
	alpha=clampf(notice_for*3.76,.0,1.)
	var tone:=AMBER if important else accent
	var lines:=wrap_lines(status_line,25,1040.,MEDIUM)
	var w:=0.
	for line in lines:w=maxf(w,tw(line,25,MEDIUM))
	w+=96.
	var hh:=lines.size()*37.+21.
	var y:=277. if state in ["field","driving","ocean","sea"] else 919.
	rect(960.-w*.5,y-hh*.5,w,hh,Color("05121df4"))
	rect(960.-w*.5,y-hh*.5,3.,hh,tone)
	circle(990.-w*.5,y,10.,tone,1.7)
	label(990.-w*.5,y,"!" if important else "i",17,tone,NUMBERS,1)
	for i in lines.size():label(975.,y-hh*.5+29.+i*37.,lines[i],25,PAPER,MEDIUM,1)
	alpha=1.

func draw_saved() -> void:
	alpha=clampf(minf((1.85-saved_for)*9.,saved_for*2.7),0.,1.)
	var y:=1011.+minf(104.,origin.y*.69)
	var w:=tw(changed,19,MEDIUM)
	var x:=915.-w*.5
	shade(px(960.,y),228.,54.,Color("04141ce8"))
	var a:=0. if reduced else canvas_time*3.8
	circle(x+15.,y,10.,Color(PAPER,.36),1.4)
	arc(x+15.,y,10.,a,a+3.81,accent,2.44)
	strip(x+10.,y,x+14.,y+4.,WHITE,2.)
	strip(x+14.,y+4.,x+20.,y-4.,WHITE,2.)
	label(x+41.,y,changed,19,PAPER,MEDIUM,0,-1.,4)
	alpha=1.

func draw_dial() -> void:
	var x:=1759.+minf(207.,origin.x*.45)
	var y:=936.+minf(121.,origin.y*.49)
	var a:=0. if reduced else canvas_time*1.99
	for i in 36:
		var b:=TAU*i/36.
		var v:=Vector2.from_angle(b)
		var l:=v*(33. if i%3==0 else 37.)
		strip(x+l.x,y+l.y,x+v.x*40.,y+v.y*40.,Color(PAPER,.68 if i%3==0 else .26),1.4)
	arc(x,y,24.,a,a+1.78,accent,2.44)
	arc(x,y,24.,a+2.342,a+5.991,Color(PAPER,.39),1.76)
	circle(x,y,3.,accent)
	label(x-70.,y-14.,loading,25,PAPER,MEDIUM,2)
	tracked(x-70.,y+21.,load_no if load_no!="" else "BEACON     /     77° 08' N",17,2.,MUTED,MONO,2)

func film_label() -> void:
	alpha=clampf(stamp,0.,1.)
	if chapter_splash:
		tracked(960.,459.,heading,22,6.2,accent,NARROW,1)
		tracked(960.,532.,title,63,9.,PAPER,MEDIUM,1)
		tracked(960.,617.,below,25,4.5,GRAY,MONO,1)
	else:
		var x:=149.-minf(61.,origin.x*.19)
		shade(px(x+19.,697.),520.,222.,Color("04111dc1"))
		tracked(x,638.,heading,19,3.4,accent,NARROW)
		strip(x,664.,x+55.,664.,accent,2.5)
		label(x,714.,title,46,PAPER,MEDIUM,0,-1.,4)
		label(x,771.,below,24,PAPER,BOOK,0,-1.,4)
	alpha=1.

func subtitles(info:Dictionary,left:float,elapsed:float) -> void:
	if left<=0.:return
	var film:=state=="film"
	var lane:=1226. if film else (904. if ui_scale>1. else 987.)
	var text:String=info.text
	var size_id:=roundi(30.*box_size)
	var type_id:=roundi(23.*box_size)
	var who:String=info.get("speaker","")
	var style:Color={"song":PAPER,"ada":accent,"leah":Color("ffc38b"),"holt":Color("f0d4ab"),"system":Color("c2d4ef"),"station":Color("c2d4ef")}.get(info.get("role",""),accent)
	var ref:=text+"|"+str(size_id)+"|"+str(lane)
	if not layout.has(ref):
		var rows:=wrap_lines(text,size_id,lane,MEDIUM)
		var w:=.0
		for row in rows:w=maxf(w,tw(row,size_id,MEDIUM))
		# Avoid a single orphaned word on its own line.
		if rows.size()==2 and tw(rows[-1],size_id,MEDIUM)<w*.35:
			var total:float=tw(text,size_id,MEDIUM)
			var trial:=wrap_lines(text,size_id,total*.58,MEDIUM)
			if trial.size()<=2:
				rows=trial
				w=maxf(tw(rows[0],size_id,MEDIUM),tw(rows[-1],size_id,MEDIUM))
		layout[ref]={"rows":rows,"w":w}
	var lines:PackedStringArray=layout[ref].rows
	var width:float=layout[ref].w+46.*box_size
	var line_h:=size_id*1.438
	var bottom:float=969. if not film else 1020.
	if state=="preview":bottom=968.
	bottom+=minf(57.,origin.y*.42)
	var height:=line_h*lines.size()+21.*box_size
	var top:=bottom-height
	alpha=clampf(minf((elapsed+.028)*12.6,left*9.),0.,1.)
	if cfg.caption_box:
		rect(960.-width*.5,top,width,height,Color("01070bc1"))
	if who!="":
		var y:=top-17.*box_size
		var w:=tw(who,type_id,MEDIUM)
		var dx:=26.*box_size
		if cfg.caption_box:rect(960.-w*.5-dx,y-17.*box_size,w+dx*2.,34.*box_size,Color("01070bd9"))
		if info.get("channel","") in ["radio","pa","tape"]:
			var t:=960.-w*.5-dx+7.*box_size
			for i in 3:
				var ry:float=[4.3,8.4,5.8][i]*box_size
				strip(t+i*4.*box_size,y-ry,t+i*4.*box_size,y+ry,style,1.78*box_size)
		label(960.,y,who,type_id,style,MEDIUM,1,-1.,3)
	for i in lines.size():
		label(960.,top+10.*box_size+line_h*(.5+i),lines[i],size_id,WHITE,MEDIUM,1,-1.,4)
	alpha=1.

func air_panel()->void:
	alpha=clampf(stamp,.0,1.)
	var t:=trace_phase
	var edge:=Color("69918f")
	var green:=Color("9afbd7")
	var amber:=Color("fac482")
	var ink:=Color("b5d5d7")
	var lifted:=clampi(floori((t-.989)/1.061)+1,0,6)
	rect(384.,224.,1152.,632.,Color("06141bf2"))
	outline(384.,224.,1152.,632.,Color("587b8099"),1.7)
	strip(384.,224.,696.,224.,green,4.)
	tracked(449.,285.,"B–06   /   SUPPLY",22,3.21,green,NARROW)
	label(728.,285.,"呼吸面罩流量",30,PAPER,MEDIUM)
	label(1476.,285.,("%02d   /   06"%lifted) if lifted<6 else "06   /   06",39,green if lifted==6 else amber,NUMBERS,2)
	strip(448.,323.,1472.,323.,Color("3e595b"),1.81)
	for j in 22:
		strip(584.+34.*j,343.,584.+34.*j,763.,Color("41686e67"),1.2)
	for j in 6:
		var y:=380.+67.*j
		var on:=j<lifted
		var color0:=green if on else edge
		var n:=t-.99-j*1.061
		var beats:float=[14.2,18.1,13.8,16.6,12.3,15.1][j]
		circle(451.,y,5.337,color0)
		label(482.,y,"%02d"%(j+1),27,color0,NUMBERS)
		strip(584.,y,1298.,y,Color("2e4a50"),1.)
		label(1469.,y,"在线" if on else "未接通",23,color0,MEDIUM,2)
		var ry:=y
		for k in 152:
			var x:=584.+k*4.687
			var h:=fposmod((t+j*1.62+(k-151)*.0924)*beats/60.,1.)
			var d:=smoothstep(.0,.136,h)*(1.-smoothstep(.153,.465,h))
			var w:=smoothstep(.418,.504,h)*(1.-smoothstep(.611,.994,h))
			var ty:=y+(11.6*w-20.7*d+1.493*sin(h*TAU*6.))*smoothstep(.0,.621,n-k*.0032)
			if k>0:strip(x-4.687,ry,x,ty,color0,2.36)
			ry=ty
	strip(448.,766.,1472.,766.,Color("3e595b"),1.81)
	label(449.,810.,"演练服务器已断开",22,ink,MEDIUM)
	tracked(1124.,810.,"LIVE   FEED",19,3.271,green,NARROW)
	circle(1321.,810.,5.7,green)
	label(1349.,810.,"实时馈送",22,green,MEDIUM)
	alpha=1.

func recorder()->void:
	alpha=clampf(stamp,.0,1.)
	var t:=trace_phase
	var n:=clampi(floori((t-3.4+.00001)/1.2)+1,0,6)
	var frame:=floori(fposmod(t,1.)*24.)
	var code:="03:54:%02d.%02d"%[floori(t)+12,frame]
	var panel:=Color("06191ed9")
	var light:=Color("cbe5e6")
	var green:=Color("96ecd0")
	var orange:=Color("ffc486")
	var red:=Color("ff7860")
	var x:=61.
	var y:=164.
	rect(x,y-22.,330.,44.,panel)
	strip(x+110.,y-12.,x+110.,y+12.,Color("abcdd597"))
	circle(x+20.,y,5.,red if fposmod(t,1.38)<.94 else Color("9e544b"))
	label(x+40.,y,"A–04",23,light,NUMBERS,0,66.)
	label(x+130.,y,code,23,PAPER,NUMBERS,0,196.)
	var edge:=1859.
	rect(edge-297.,y-22.,297.,44.,panel)
	label(edge-278.,y,"RFID",22,light,NUMBERS)
	for j in 6:
		var passed:=j<n
		var flash:=passed and t-(3.4+1.2*j)<.178
		var base:=edge-201.+18.*j
		rect(base,y-7.,11.,14.,Color("517271"))
		if passed:rect(base,y-(11. if flash else 7.),11.,22. if flash else 14.,PAPER if flash else green)
	label(edge-16.,y,"%02d"%n,26,green if n==6 else light,NUMBERS,2)
	if t>=17.546:
		var h:=smoothstep(17.546,17.637,t)
		var yy:=y+49.
		var mark:="03   /   准许放行" if t<19.563 else "03   /   前往艇架"
		rect(edge-235.,yy-22.,235.,44.,panel)
		rect(edge-235.,yy-22.,4.,44.,Color(orange,h))
		label(edge-16.,yy,mark,22,Color(orange,h),MEDIUM,2)
	alpha=1.
