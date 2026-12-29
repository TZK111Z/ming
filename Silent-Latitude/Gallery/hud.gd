extends Control
const Book=preload("res://catalog.gd")
const Paper=Color("f3f5f1")
const Fog=Color("c0d0d7")
const Soft=Color("8da7b4")
const Ice=Color("8bdee3")
const Orange=Color("ff8d4c")
const Flare=Color("ff6438")
const Deep=Color("07111a")
const Base=Color("0b1822")
const Tint=Color("172a36")
const Rule=Color("314550")
const Lattice=Color("263a48")
const House=Color("dae5e5")
const N=0
const B=1
const Code=2
const Digit=3
const Strong=4
var gui
var cursor:=Vector2(-1.,-1.)
var targets:={}
var anchors:={}
var rects:={}
var fonts:Array[Font]=[]
var layers:={}
var canvas:=Vector2.ZERO
var pane:=600.
var right:=.0
var foot:=0.
var font_cache:={}
var line_cache:={}
var hot:=""
var overflows:=[]
var clipped:=[]
var qa:=false
var suppress:=false
var _batch:={}
var _max_text:=0.
var footer_keys:={}
var scanline:=0.
var hand:=false

func start()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	qa=gui.qa
	var cn:=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","PingFang SC","DengXian","SimHei","Arial"])
	var numbers:=PackedStringArray(["Bahnschrift","DIN","Segoe UI","Arial"])
	var console:=PackedStringArray(["Consolas","Cascadia Mono","Courier New","Arial"])
	for set0 in [[cn,400],[cn,700],[console,400],[numbers,400],[numbers,700]]:
		var f:=SystemFont.new()
		f.font_names=set0[0]
		f.font_weight=set0[1]
		f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
		f.hinting=TextServer.HINTING_LIGHT
		f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_AUTO
		if not fonts.is_empty():f.fallbacks=[fonts[N]]
		fonts.append(f)
	layers["side"]=_fade(Color(Deep,.0),Color(Deep,.968),true)
	layers["top"]=_fade(Color(Deep,.91),Color(Deep,.0),false)
	layers["bottom"]=_fade(Color(Deep,.0),Color(Deep,.982),false)
	layers["left"]=_fade(Color(Deep,.397),Color(Deep,.0),true)
	layers["thumb"]=_fade(Color(Deep,.0),Color(Deep,.983),false)
	layers["dim"]=_fade(Color(Base,.99),Color(Base,.26),true)
	layers["pop"]=_fade(Color("162d39"),Base,true)
	layers["depth"]=_fade(Color("112230"),Color("09121c"),false)

func _fade(a:Color,b:Color,h:bool)->GradientTexture2D:
	var texture:=GradientTexture2D.new()
	var grad:=Gradient.new()
	grad.set_color(0,a)
	grad.set_color(1,b)
	texture.gradient=grad
	texture.width=512 if h else 2
	texture.height=2 if h else 512
	texture.fill_from=Vector2.ZERO
	texture.fill_to=Vector2.RIGHT if h else Vector2.DOWN
	return texture

func pane_width(size0:Vector2)->float:
	return clampf(size0.x*.317,602.,740.)

func at_point(at:Vector2)->String:
	if gui and gui.clean:return ""
	for target:String in targets:
		if (targets[target] as Rect2).has_point(at):return target
	return ""

func in_scene(p:Vector2)->bool:
	return p.x<right and p.y>87. and p.y<foot

func _hot(id:String,box:Rect2)->bool:
	if suppress:return false
	targets[id]=box
	if qa:
		if box.position.x<-.1 or box.position.y<-.1 or box.end.x>canvas.x+.1 or box.end.y>canvas.y+.1:
			overflows.append([id,box,canvas,"target"])
	if not box.has_point(cursor) or gui.keymode!="mouse":return false
	if hot=="":hot=id
	return true

func _w(s:String,px:int,style:int=N)->float:
	var cachekey:=str(style)+"|"+str(px)+"|"+s
	if font_cache.has(cachekey):return font_cache[cachekey]
	var w:=fonts[style].get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x
	if font_cache.size()<5000:font_cache[cachekey]=w
	return w

func _t(x:float,y:float,s:String,px:int=22,c:=Paper,f:=N,align:=0,max_width:=.0)->float:
	var font:=fonts[f]
	var measure:=_w(s,px,f)
	var old:=px
	if max_width>0.:
		while measure>max_width+.35 and px>=15:
			px-=1
			measure=_w(s,px,f)
		if qa and measure>max_width+.35:clipped.append([s,measure,max_width])
	var u:=x-measure*float(align)*.5
	var h:=font.get_ascent(px)-font.get_descent(px)
	if qa and (u<-.1 or u+measure>canvas.x+.1 or y<px*.46 or y+px*.46>canvas.y):
		overflows.append([s,u,y,measure,old,canvas])
	draw_string(font,Vector2(roundf(u),roundf(y+h*.5)),s,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,c)
	return measure

func _box(x:float,y:float,w:float,h:float,c:Color,stroke:=-1.)->void:
	if w<=.01 or h<=.01:return
	draw_rect(Rect2(Vector2(x,y),Vector2(w,h)),c,stroke<=.0,stroke)

func _line(a:Vector2,b:Vector2,c:Color,w:=1.)->void:draw_line(a,b,c,w,true)

func _rect_tex(key:String,x:float,y:float,w:float,h:float,alpha:=1.)->void:
	draw_texture_rect(layers[key],Rect2(x,y,w,h),false,Color(Color.WHITE,alpha))

func _wrap(s:String,span:float,px:int,f:int=N)->PackedStringArray:
	var k:=s+str(span)+"|"+str(px)+"."+str(f)
	if line_cache.has(k):return line_cache[k]
	var lines:=PackedStringArray()
	var part:=""
	for i in s.length():
		var g:=s.substr(i,1)
		if g=="\n":lines.append(part);part="";continue
		var tail:=0.
		if i+1<s.length() and "，。！？；：、）》」】”.…".contains(s.substr(i+1,1)):tail=px
		if part!="" and _w(part+g,px,f)+tail>span:
			lines.append(part)
			part=""
		part+=g
	if part!="":lines.append(part)
	if line_cache.size()<320:line_cache[k]=lines
	return lines

func _paragraph(x:float,y:float,s:String,span:float,px:int,c:Color,lead:float,max_lines:=3,f:=N)->float:
	var lines:=_wrap(s,span,px,f)
	while lines.size()>max_lines and px>16:
		px-=1
		lines=_wrap(s,span,px,f)
	if qa and lines.size()>max_lines:clipped.append([s,span,lines.size(),max_lines])
	for row:String in lines:
		_t(x,y,row,px,c,f,0,span)
		y+=lead
	return y

func _icon(kind:String,x:float,y:float,k:float,c:Color=Paper,w:=2.)->void:
	var p:=Vector2(x,y)
	match kind:
		"play","backward","forward":
			var v:=-1. if kind=="backward" else 1.
			var z:=p+Vector2(v*(1. if kind=="play" else -1.),.0)
			draw_colored_polygon(PackedVector2Array([z+Vector2(-k*v*.684,-k*.838),z+Vector2(k*v*.797,0),z+Vector2(-k*v*.684,k*.838)]),c)
			if kind!="play":_box(x+k*v-.86,y-k*.879,2.,1.758*k,c)
		"pause":
			for i in [-1,1]:_box(x+k*.376*i-k*.169,y-k*.775,k*.338,k*1.55,c)
		"prev","next":
			var v:=-1. if kind=="prev" else 1.
			draw_polyline(PackedVector2Array([p+Vector2(-v*.416,-.812)*k,p+Vector2(v*.417,0.)*k,p+Vector2(-v*.416,.812)*k]),c,w,true)
		"cross","plus":
			var axis:=Vector2(.707,.707) if kind=="cross" else Vector2.RIGHT
			_line(p-axis*k,p+axis*k,c,w)
			axis=axis.orthogonal()
			_line(p-axis*k,p+axis*k,c,w)
		"frame","clean":
			for i in [-1,1]:
				for j in [-1,1]:
					var o:=p+Vector2(i*k,j*k*.816)
					_line(o,o+Vector2(-i*k*.49,0.),c,w)
					_line(o,o+Vector2(0.,-j*k*.48),c,w)
			if kind=="frame":draw_circle(p,.37*k,c,false,w,true)
		"sound","mute":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-.86,-.32)*k,p+Vector2(-.47,-.32)*k,p+Vector2(.03,-.822)*k,p+Vector2(.03,.822)*k,p+Vector2(-.47,.32)*k,p+Vector2(-.86,.32)*k]),c)
			if kind=="mute":_icon("cross",x+k*.72,y,k*.38,c,w)
			else:
				for r in [.553,.953]:draw_arc(p,k*r,-.758,.758,17,c,w,true)
		"wave":
			var sizes:=[.211,.443,.268,.86,.52,.219,.668,.463,.224]
			for i in sizes.size():_box(x+(i-4)*k*.266-1.,y-k*sizes[i],2.,2.*k*sizes[i],c)
		"turn":
			draw_arc(p,k*.766,.094,5.218,39,c,w,true)
			var q:=p+Vector2(.356,-.662)*k
			_line(q-Vector2(.347,.41)*k,q,c,w)
			_line(q-Vector2(.499,-.114)*k,q,c,w)
		"record":
			draw_circle(p,k*.838,c,false,w,true)
			draw_circle(p,k*.339,c,true,-1.,true)
		"more":
			for i in 3:_box(x-k*.82,y+(i-1)*k*.54,1.64*k,w,c)
		"question":
			draw_circle(p,k*.922,c,false,w,true)
			_t(x,y+.47,"?",int(k*1.417),c,Strong,1)
		"stop":_box(x-.649*k,y-.649*k,1.298*k,1.298*k,c)
		"sun":
			draw_circle(p,k*.505,c,false,w,true)
			for i in 8:
				var d:=Vector2.from_angle(TAU*i/8.)
				_line(p+d*k*.696,p+d*k,c,w)

func _pill(id:String,x:float,y:float,w:float,h:float,label:String,active:=false,px:=21,ic:="",tone:=Orange)->void:
	var hover:=_hot(id,Rect2(x,y,w,h))
	var fill:=Color("355366") if hover else Tint
	if active:fill=Color(tone,.153)
	var line:=tone if active else (Fog if hover else Rule)
	_box(x,y,w,h,fill)
	_box(x+.5,y+.5,w-1.,h-1.,line,1.)
	var c:=tone if active else (Paper if hover else Fog)
	if ic=="":
		_t(x+w*.5,y+h*.5,label,px,c,B if active else N,1,w-9.)
	else:
		var start:=x+w*.5
		if label!="":start-=(_w(label,px,N)+17.)*.5
		_icon(ic,start,y+h*.5,13.,c)
		if label!="":_t(start+19.,y+h*.5,label,px,c,N,0,w-35.)

func _plain(id:String,x:float,y:float,w:float,label:String,ic:String="",selected:=false,px:=20)->void:
	var hover:=_hot(id,Rect2(x,y-23.,w,46.))
	var c:=Orange if selected else (Paper if hover else Fog)
	if hover:_box(x,y-23.,w,46.,Color(Tint,.824))
	if ic!="":_icon(ic,x+22.,y,13.,c)
	if label!="":_t(x+(42. if ic!="" else 9.),y,label,px,c,N,0,w-(46. if ic!="" else 15.))

func _key(x:float,y:float,s:String,c:=Fog)->float:
	var w:=maxf(27.,_w(s,18,Code)+13.)
	_box(x,y-13.,w,26.,Color(c,.6),1.)
	_t(x+w*.5,y+.5,s,18,c,Code,1)
	return w

func _logo(x:float,y:float)->void:
	var p:=Vector2(x,y)
	for rad in [26.,16.]:
		var c:=Paper if rad>18. else Ice
		draw_arc(p,rad,.322,PI-.322,43,c,2.3,true)
		draw_arc(p,rad,PI+.322,TAU-.322,43,c,2.3,true)
	var pp:=PackedVector2Array()
	for v in [Vector2(-34,0),Vector2(-9,0),Vector2(-5,8),Vector2(4,-13),Vector2(9,0),Vector2(34,0)]:pp.append(v+p)
	draw_polyline(pp,Flare,3.3,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-32),p+Vector2(4,-32),p+Vector2(0,-21)]),Flare)
	_t(x+54.,y-11.,"长明站展厅",28,Paper,B)
	_t(x+55.,y+19.,"F I E L D   A R C H I V E",14,Soft,Code)

func _draw()->void:
	if not gui or not gui.piece or fonts.is_empty():return
	canvas=get_viewport_rect().size
	pane=pane_width(canvas)
	right=canvas.x-pane
	foot=canvas.y-188.
	targets.clear()
	hot=""
	if gui.clean:
		if gui.notice_time>0.:_toast()
		return
	suppress=gui.popup!=""
	_rect_tex("side",right-214.,.0,214.,canvas.y)
	_box(right,0.,pane,canvas.y,Color(Deep,.968))
	_rect_tex("left",.0,.0,163.,canvas.y)
	_rect_tex("top",.0,.0,canvas.x,142.)
	_rect_tex("bottom",.0,foot-94.,right,140.)
	_box(.0,foot+46.,right,144.,Color(Deep,.982))
	_box(right,108.,1.,canvas.y-196.,Color(Rule,.847))
	_header()
	_keyboard_bar()
	_scope()
	_carousel()
	_sidebar()
	if gui.deck.voice!="" and not suppress:_subtitle()
	if gui.notice_time>0. and not suppress:_toast()
	if suppress:
		suppress=false
		_overlay()
	if not qa and (hot!="")!=hand:
		hand=hot!=""
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)

func _header()->void:
	_logo(79.,53.)
	var step:=minf(157.,(canvas.x-1298.)/5.)
	var begin:=311.
	for g in 5:
		var x:=begin+step*float(g)
		var selected:bool=g==gui.info.group
		var hover:=_hot("group/"+str(g),Rect2(x,14.,step,77.))
		if hover:_box(x+4.,19.,step-8.,66.,Color(Paper,.047))
		var c:=Paper if selected or hover else Fog
		if selected:
			_box(x+12.,86.,step-24.,3.,Orange)
			_box(x+step*.5-6.,89.,12.,2.,Flare)
		_t(x+step*.5-11.,51.,Book.TABS[g],24,c,B if selected else N,1)
		_t(x+step*.5+30.,48.,"%02d"%(Book.FIRST[g+1]-Book.FIRST[g]),16,Orange if selected else Soft,Code,1)
	_line(Vector2(46.,90.),Vector2(canvas.x-49.,90.),Color(Fog,.238))
	var end:=canvas.x-41.
	_pill("proof",end-909.,27.,158.,46.,("L3" if gui.keymode=="pad" else "T")+"   复拍",true,20,"",Ice)
	_pill("night",end-735.,27.,226.,46.,("R3" if gui.keymode=="pad" else "N")+"   第七把椅子",true,20)
	_plain("audio",end-482.,50.,127.,"试听室","wave",gui.popup=="audio",21)
	_plain("help",end-337.,50.,112.,"操作","question",false,21)
	_plain("full",end-210.,50.,112.,"全屏","clean",false,21)
	_plain("exit",end-88.,50.,88.,"退出","cross",false,21)

func _keyboard_bar()->void:
	_box(.0,canvas.y-59.,canvas.x,59.,Color("07111a"))
	_box(46.,canvas.y-59.,canvas.x-96.,1.,Lattice)
	var x:=50.
	var pad:bool=gui.keymode=="pad"
	var prompts:=[["拖动","旋转"],["右键","平移"],["滚轮","缩放"],["Space","暂停动作"],["C","纯净画面"],["P","拍照"],["B","试听室"]]
	if pad:prompts=[["LS","旋转"],["RS","平移"],["LT RT","缩放"],["A","暂停动作"],["X","听摘录"],["Y","灯光"],["Start","试听室"]]
	for t:Array in prompts:
		var u:=_t(x,canvas.y-30.,t[0],18,Paper,Code if String(t[0]).unicode_at(0)<128 else B)
		x+=u+11.
		x+=_t(x,canvas.y-30.,t[1],18,Soft)+31.
	_t(canvas.x-52.,canvas.y-30.,"沉默纬线    /    S I L E N T    L A T I T U D E",16,Soft,Code,2)

func _scope()->void:
	var x:=51.
	var y:=132.
	var tag:="SL    /    %02d    —    %02d"%[gui.index+1,Book.ITEMS.size()]
	_box(x,y-9.,4.,18.,Orange)
	_t(x+16.,y,tag,19,Fog,Code)
	var lamp:String=gui.studio.KEYS[gui.studio.rig_index][0]
	_t(x,163.,lamp+"    ·    "+("高画质" if gui.studio.high else "性能优先"),18,Color(Fog,.748))
	var aspect:=canvas.x/canvas.y
	var units:float=gui.height*1.093*maxf(1.,canvas.y/(right*.851))
	var raw:=units*.192
	var decade:=pow(10.,floorf(log(maxf(.00001,raw))/log(10.)))
	var fit:=raw/decade
	var ref:=decade*(5. if fit>=4.52 else (2. if fit>=1.86 else 1.))
	if fit>7.61:ref=10.*decade
	var px:=canvas.y*ref/units
	var base:=canvas.y*.48+px*.5
	var label:=("%.0f mm"%(ref*1000.)) if ref<.099 else "%.2f m"%ref
	if ref>=.99:label="%.0f m"%ref
	_box(54.,base-px,1.,px,Color(Fog,.442))
	for i in 11:
		var w:=17. if i%5==0 else 7.
		_box(54.,base-px*i*.1,w,1.,Color(Fog,.74 if i%5==0 else .4))
	_t(51.,base+22.,label,17,Fog,Code)
	var cal:float=wrapf(rad_to_deg(gui.yaw)-float(gui.info.cams[0][4]),-180.,180.)
	var yaw_text:="%+04.0f°  /  %+03.0f°"%[cal,rad_to_deg(gui.pitch)]
	_t(51.,foot-48.,yaw_text,17,Soft,Code)
	_plain("rotate",right-337.,130.,105.,"环绕","turn",gui.auto_turn)
	_plain("reset",right-225.,130.,105.,"复位","frame")
	_plain("photo",right-116.,130.,103.,"拍照","record")
	if gui.piece.small_label!="":
		_t(right-46.,foot-48.,gui.piece.small_label,20,Paper,Code,2)

func _carousel()->void:
	var g:int=gui.info.group
	var n:int=Book.FIRST[g+1]-Book.FIRST[g]
	var w:=minf(168.,floorf((right-213.)/n))
	var h:=103.
	var x:=(right-w*n)*.5
	var y:=canvas.y-174.
	for i in n:
		var k:int=Book.FIRST[g]+i
		var card:Dictionary=Book.ITEMS[k]
		var l:=x+w*i+4.
		var full:=w-8.
		var box:=Rect2(l,y,full,h)
		var hover:=_hot("card/"+str(k),box)
		var active:bool=k==gui.index
		var t:Texture2D=gui.thumb_paths.get(card.id)
		var mod:=1. if active else (.942 if hover else .728)
		if t:
			var sz:=t.get_size()
			var wide:=sz.x*h/full
			var start:=maxf((sz.y-wide)*.5,0.)
			if wide>sz.y:
				var crop:=sz.y*full/h
				draw_texture_rect_region(t,box,Rect2((sz.x-crop)*.5,0.,crop,sz.y),Color(mod,mod,mod))
			else:draw_texture_rect_region(t,box,Rect2(0.,start,sz.x,wide),Color(mod,mod,mod))
		else:_box(l,y,full,h,Tint)
		_rect_tex("thumb",l,y+37.,full,h-37.)
		_box(l+.5,y+.5,full-1.,h-1.,Orange if active else (Paper if hover else Rule),2. if active else 1.)
		if active:
			_box(l,y+h-3.,full,3.,Orange)
			_box(l,y,6.,14.,Orange)
		_t(l+full*.5,y+81.,card.title,18,Paper if hover or active else Fog,B if active else N,1,full-9.)
	var left:=x-72.
	var end:=x+w*n+15.
	for j in 2:
		var l:=left if j==0 else end
		var hover:=_hot("previous" if j==0 else "next",Rect2(l,y,57.,h))
		if hover:_box(l,y,57.,h,Color(Paper,.07))
		_icon("prev" if j==0 else "next",l+28.5,y+37.,16.,Orange if hover else Paper,2.7)
		var names:=["LB","RB"] if gui.keymode=="pad" else ["Q","E"]
		_t(l+28.5,y+75.,names[j],18,Orange if hover else Fog,Code,1)

func _sidebar()->void:
	var card:Dictionary=gui.info
	var deck=gui.deck
	var x:=right+41.
	var w:=pane-92.
	var end:=x+w
	var extra:=canvas.y-1080.
	var y:=131.+minf(37.,extra*.085)
	var m:=clampf(w/519.,1.,1.079)
	var body_y:=y+139.+minf(extra*.057,24.)
	_t(x,y,card.code,23,Orange,Strong)
	_box(x+_w(card.code,23,Strong)+17.,y-8.,1.,16.,Rule)
	_t(x+_w(card.code,23,Strong)+35.,y,card.en,19,Soft,Code)
	var size0:=int(52*m)
	_t(x-1.,y+53.,card.title,size0,Paper,B,0,w-2.)
	_t(x+1.,y+101.,card.role,int(21*m),Ice)
	var low:=_paragraph(x,body_y,card.a,w,int(21*m),House,30.,3)
	low=_paragraph(x,low+9.,card.b,w,int(21*m),Fog,30.,3)
	var bar:=maxf(low+18.,438.+minf(86.,extra*.207))
	var spoken:Dictionary=Book.RADIO[card.clip]
	var current:bool=deck.voice==card.clip
	var hover:=_hot("audition",Rect2(x,bar-20.,w-116.,44.))
	if hover:_box(x-3.,bar-22.,w-113.,44.,Tint)
	draw_circle(Vector2(x+18.,bar),15.,Orange if current or hover else Ice,false,1.5,true)
	_icon("stop" if current else "play",x+18.,bar,8.5,Orange if current or hover else Ice)
	_t(x+48.,bar,("停止" if current else "听摘录")+"   ·   "+spoken.speaker,20,Orange if current else Paper,N,0,w-246.)
	_t(end-131.,bar,"%04.1f s"%spoken.time,18,Soft,Code,2)
	_plain("radio",end-108.,bar,108.,"录音带","wave",false,18)
	_box(x,bar+32.,w,1.,Rule)
	var lab:=bar+64.+minf(44.,extra*.088)
	var step:=(w-16.)/3.
	_t(x,lab,"动作",21,Paper,B)
	_t(x+72.,lab,"%.1f  /  %.1f s"%[gui.piece.phase*gui.piece.period,gui.piece.period],18,Soft,Code)
	_pill("rate",end-181.,lab-18.,76.,36.,str(gui.RATE[gui.rate])+"×",false,18)
	_pill("pause",end-97.,lab-18.,97.,36.,"播放" if gui.suspended else "暂停",gui.suspended,18,"play" if gui.suspended else "pause")
	var row:=lab+32.
	for i in 3:
		_pill("beat/"+str(i),x+(step+8.)*i,row,step,43.,card.actions[i],gui.piece.beat==i,20)
	var c:=row+95.
	_hoverbar("seek",x,c,w,float(gui.piece.phase),Orange)
	var view_y:=c+45.+minf(47.,extra*.133)
	_t(x,view_y,"镜头",21,Paper,B)
	var v:=(w-83.)/3.
	for i in 3:
		_pill("view/"+str(i),x+67.+(v+8.)*i,view_y-22.,v,44.,card.views[i],gui.camera_slot==i,20,"",Ice)
	var light_y:=view_y+63.+minf(49.,extra*.097)
	_t(x,light_y,"灯光",21,Paper,B)
	var sw:=(w-67.)*.25
	for i in 4:
		var t:=x+67.+i*sw
		var selected:bool=gui.studio.rig_index==i
		var over:=_hot("lamp/"+str(i),Rect2(t,light_y-22.,sw,44.))
		var a:Color=[Color("bceaf3"),Color("ffb071"),Color("5082db"),Color("e6dfdb")][i]
		if over:_box(t,light_y-22.,sw,44.,Tint)
		draw_circle(Vector2(t+17.,light_y),7.,a,true,-1.,true)
		if selected:draw_circle(Vector2(t+17.,light_y),11.,a,false,1.6,true)
		_t(t+37.,light_y,gui.studio.KEYS[i][0],19,a if selected else Fog,B if selected else N)
	var top:=maxf(light_y+39.,canvas.y-319.)
	if qa and top>canvas.y-258.:clipped.append(["sidebar",top,canvas])
	_deck_brief(x,top,w)

func _hoverbar(id:String,x:float,y:float,w:float,value:float,c:Color)->void:
	var h:=_hot(id,Rect2(x,y-13.,w,26.))
	var dx:=w*clampf(value,.0,1.)
	var thickness:=4. if h or gui.held==id else 2.
	_box(x,y-thickness*.5,w,thickness,Rule)
	_box(x,y-thickness*.5,dx,thickness,c)
	draw_circle(Vector2(x+dx,y),6. if h or gui.held==id else 4.,c,true,-1.,true)

func _waveform(x:float,y:float,w:float,h:float,n:int)->void:
	var deck=gui.deck
	var a:Array=deck.bins()
	var value:float=deck.elapsed/deck.duration
	var hover:=_hot("album_seek",Rect2(x,y-h*.5-5.,w,h+10.))
	var d:=w/float(n)
	for i in n:
		var lo:=floori(float(i)*a.size()/n)
		var hi:=floori(float(i+1)*a.size()/n)
		var rms:=.0
		for index in range(lo,hi):rms=maxf(rms,float(a[index]))
		var v:=maxf(.06,rms/255.)*h
		var ink:=Orange if float(i)/n<=value else (Color("66828e") if hover else Color("44606f"))
		_box(x+i*d,y-v*.5,d*.61,v,ink)
	if hover:
		var pos:=clampf((cursor.x-x)/w,.0,1.)
		_box(cursor.x,y-h*.5-2.,1.,h+4.,Paper)
		_box(cursor.x-40.,y-h*.5-37.,80.,27.,Deep)
		_t(cursor.x,y-h*.5-24.,deck.timecode(pos*deck.duration),18,Paper,Code,1)
	_box(x+w*value-1.,y-h*.5-3.,2.,h+6.,Orange)

func _deck_brief(x:float,y:float,w:float)->void:
	var deck=gui.deck
	var track:Array=Book.ALBUM[deck.song]
	var end:=x+w
	var base:=canvas.y-88.
	var shape:=minf(1.,(base-y)/216.)
	_box(x,y,w,1.,Rule)
	var heading:=y+4.+shape*29.
	var hover:=_hot("browse",Rect2(x,heading-17.,w,40.))
	_t(x,heading,"游戏原声",21,Paper,B)
	_t(x+108.,heading,"0%d    /    04"%(deck.song+1),17,Soft,Code)
	_t(end-29.,heading,"全部",18,Orange if hover else Fog,N,2)
	_icon("next",end-9.,heading,10.,Orange if hover else Fog)
	_t(x,heading+shape*47.,track[1],26,Ice,B)
	_t(x+_w(track[1],26,B)+17.,heading+shape*47.+2.,track[2],18,Soft,Code)
	_t(end,heading+shape*47.,deck.timecode(deck.elapsed)+"  /  "+deck.timecode(deck.duration),18,Fog,Code,2)
	_waveform(x,heading+shape*101.,w,38.*shape,96)
	_controls(x,heading+shape*161.,w)

func _controls(x:float,y:float,w:float)->void:
	var deck=gui.deck
	var end:=x+w
	for i in 3:
		var tx:=x+22.+55.*i
		var id:String=["previous_song","music_play","next_song"][i]
		var hover:=_hot(id,Rect2(tx-22.,y-23.,44.,46.))
		var c:=Orange if hover else Paper
		if i==1:
			draw_circle(Vector2(tx,y),21.,c,false,1.52,true)
			_icon("play" if deck.paused else "pause",tx,y,10.,c)
		else:_icon("backward" if i==0 else "forward",tx,y,10.,c)
	_pill("loop",x+167.,y-18.,112.,36.,["列表循环","单曲循环","播完停止"][deck.order],deck.order!=0,17)
	var vol:=x+w*.645
	var muted:bool=not deck.enabled or deck.volume<=.001
	_plain("volume_mute",vol-28.,y,44.,"","mute" if muted else "sound",muted)
	_hoverbar("volume",vol+27.,y,end-vol-27.,.0 if muted else deck.volume,Ice)

func _toast()->void:
	var alpha:=clampf(gui.notice_time*4.,.0,1.)
	var center:=right*.5 if not gui.clean else canvas.x*.5
	var w:=minf(right-150.,_w(gui.notice,20,N)+54.)
	_box(center-w*.5,104.,w,46.,Color(Base,.906*alpha))
	_box(center-w*.5,104.,3.,46.,Color(Orange,alpha))
	_t(center,127.,gui.notice,20,Color(Paper,alpha),N,1,w-24.)

func _subtitle()->void:
	var text:Dictionary=Book.RADIO[gui.deck.voice]
	var label:String=text.speaker+"    |    "
	var string:String=text.text
	var width0:=minf(right-94.,_w(string,22,N)+_w(label,22,B)+58.)
	var x:=(right-width0)*.5
	var y:=foot-39.
	_box(x,y-28.,width0,56.,Color(Deep,.923))
	var width1:=_t(x+23.,y,label,22,Ice,B)
	_t(x+23.+width1,y,string,22,Paper,N,0,width0-46.-width1)

func _overlay()->void:
	var key:String=gui.popup
	_box(.0,.0,canvas.x,canvas.y,Color(Deep,.794))
	var span:=Vector2(1450.,860.)
	if key=="exit":span=Vector2(732.,327.)
	if key=="help":span=Vector2(1352.,868.)
	var x:=(canvas.x-span.x)*.5
	var y:=(canvas.y-span.y)*.5
	var w:=span.x
	var h:=span.y
	for k in 8:
		var pad:=4.+k*5.
		_box(x-pad,y-pad+9.,w+pad*2.,h+pad*2.,Color(Color.BLACK,.061))
	_rect_tex("depth",x,y,w,h)
	_box(x,y,w,h,Color(Rule,.911),1.)
	_box(x,y,102.,4.,Orange)
	if key=="exit":
		_t(x+53.,y+57.,"S I L E N T    L A T I T U D E",17,Orange,Code)
		_t(x+53.,y+115.,"离开展厅？",41,Paper,B)
		_t(x+53.,y+172.,"保存的照片会留在「展厅照片」文件夹。",22,Fog)
		for j in 2:
			_pill("back" if j==0 else "quit",x+53.+j*317.,y+222.,302.,59.,"继续参观" if j==0 else "退出展厅",gui.modal_choice==j,23)
		return
	_plain("back",x+w-151.,y+52.,114.,"返回","cross",false,22)
	_box(x+48.,y+99.,w-96.,1.,Rule)
	if key=="help":_help(x,y,w,h)
	elif key=="audio":_room(x,y,w,h)

func _help(x:float,y:float,w:float,h:float)->void:
	_t(x+50.,y+54.,"操作",35,Paper,B)
	_t(x+163.,y+59.,"CONTROLS   /   OFFLINE ARCHIVE",18,Ice,Code)
	var table0:=[
		["上一件 / 下一件","Q E","LB  RB"],
		["切换分组","Tab  /  Shift + Tab",""],
		["旋转","左键拖动  /  WASD","左摇杆"],
		["平移","右键拖动","右摇杆"],
		["缩放","滚轮  /  PgUp PgDn","LT  RT"],
		["镜头","1  2  3","方向键  ←  →"],
		["循环动作","X  /  Shift + X","方向键  ↑  ↓"],
		["暂停 / 播放动作","空格","A"],
		["动作速度","U",""],
		["向前 / 向后单步","句号  /  逗号",""],
		["自动环绕","R","—"],
		["复位","Home  /  双击","—"]
	]
	var table1:=[
		["灯光","L","Y"],
		["纯净画面","C","视图键"],
		["保存照片","P",""],
		["全屏","F  /  F11",""],
		["切换画质","G",""],
		["试听对应片段","V","X"],
		["试听室","B","菜单键"],
		["上一曲 / 下一曲","[    ]",""],
		["暂停 / 播放配乐","M",""],
		["调节音量","−    +",""],
		["操作说明","H  /  F1",""],
		["返回 / 退出","Esc","B"]
	]
	for g in 2:
		var left:=x+51.+g*650.
		_t(left,y+149.,"相机与动作" if g==0 else "显示与声音",24,Ice,B)
		_t(left+222.,y+149.,"键鼠",19,Soft,N)
		_t(left+451.,y+149.,"手柄",19,Soft,N)
		var rows:=table0 if g==0 else table1
		for i in rows.size():
			var u:=y+196.+i*42.
			var r:Array=rows[i]
			_box(left,u+20.,594.,1.,Color(Rule,.61))
			_t(left,u,r[0],20,Paper)
			_t(left+222.,u,r[1],19,Fog,N,0,208.)
			_t(left+451.,u,"—" if r[2].is_empty() else r[2],19,Soft if r[2].is_empty() else Fog,N,0,156.)
	_t(x+51.,y+h-133.,"P 保存无界面的 PNG 到程序旁的「展厅照片」。按 B 可单独播放原声、对白并查看字幕。",21,Fog)
	_t(x+51.,y+h-86.,"T / 按下左摇杆    复拍挑战          N / 按下右摇杆    短篇《第七把椅子》",20,Soft)
	_pill("quality",x+w-273.,y+h-114.,216.,54.,"画质   ·   "+("高" if gui.studio.high else "性能"),true,20,"",Ice)

func _room(x:float,y:float,w:float,h:float)->void:
	_t(x+50.,y+54.,"试听室",35,Paper,B)
	_t(x+205.,y+59.,"LISTENING ROOM",18,Soft,Code)
	for i in 2:
		var l:=x+461.+i*240.
		var active:bool=gui.music_tab==i
		var hover:=_hot("music/"+str(i),Rect2(l,y+11.,238.,86.))
		_t(l+119.,y+54.,["游戏原声    04","电台与录音    76"][i],23,Orange if active else (Paper if hover else Fog),B if active else N,1)
		if active:_box(l+26.,y+96.,186.,3.,Orange)
	_box(x+49.,y+h-73.,w-98.,1.,Rule)
	var is_pad:bool=gui.keymode=="pad"
	var hints:="Tab  切换栏目      ↑↓  选择      Enter  播放      空格  暂停      ← →  "+("快退 / 快进" if gui.music_tab==0 else "换带")+"      Esc  返回"
	if is_pad:hints="Y  切换栏目        ↑↓  选择        A  播放        X  暂停        LB RB  切换        B  返回"
	_t(x+52.,y+h-39.,hints,19,Soft)
	_t(x+w-52.,y+h-39.,"OPENAI SOUND    /    SILENT LATITUDE",16,Soft,Code,2)
	if gui.music_tab==0:_album(x+49.,y+128.,w-98.)
	else:_tapes(x+49.,y+123.,w-98.)

func _album(x:float,y:float,w:float)->void:
	var deck=gui.deck
	var left:=535.
	var u:=x+left+73.
	var span:=w-left-73.
	var track:Array=Book.ALBUM[deck.song]
	var times:=["01:23","01:54","01:28","01:43"]
	var titles:=["海面  /  船艏上方的纬度线","冰原  /  风雪里的车灯","冰盖  /  裂隙间的一点光","海沟  /  测深锤落下之后"]
	_t(x,y+36.,"原声选集",29,Paper,B)
	_t(x+left-4.,y+41.,"04    /    06:28",18,Soft,Code,2)
	_box(x,y+82.,left,1.,Rule)
	for i in 4:
		var top:=y+91.+i*110.
		var hover:=_hot("song/"+str(i),Rect2(x,top,left,104.))
		var active:bool=i==deck.song
		var selected:bool=i==gui.a_index and gui.keymode!="mouse"
		if active or hover:_box(x,top,left,104.,Color(Tint,.97 if active else .643))
		if selected:_box(x+.5,top+.5,left-1.,103.,Ice,1.)
		if active:_box(x,top,4.,104.,Orange)
		if active and not deck.paused:_icon("wave",x+44.,top+52.,14.5,Orange)
		else:_t(x+44.,top+52.,"%02d"%(i+1),22,Orange if active else Soft,Code,1)
		_t(x+92.,top+35.,Book.ALBUM[i][1],24,Paper if active or hover else Fog,B)
		_t(x+92.,top+71.,Book.ALBUM[i][2],17,Soft,Code)
		_t(x+left-26.,top+53.,times[i],19,Fog,Code,2)
	_t(x,y+579.,"原声与英语配音均为合成音频。",19,Soft)
	_t(x,y+613.,"播放对白时，配乐音量会自动降低。",19,Soft)
	_box(x+left+35.,y+15.,1.,605.,Rule)
	_t(u,y+37.,"SIDE    /    0"+str(deck.song+1),20,Orange,Code)
	_t(u,y+108.,track[1],55,Paper,B)
	_t(u,y+168.,track[2],24,Soft,Strong)
	_t(u,y+222.,titles[deck.song],22,Ice)
	var bars:float=151.
	var top2:=y+340.
	for i in 13:_box(u+span*i/12.,top2-bars*.5-8.,1.,bars+16.,Color(Rule,.539))
	_waveform(u,top2,span,bars,174)
	_t(u,top2+116.,deck.timecode(deck.elapsed),22,Paper,Code)
	_t(u+span,top2+116.,deck.timecode(deck.duration),22,Fog,Code,2)
	_controls(u,top2+188.,span)
	if deck.voice!="":
		_t(u,y+608.,"录音播放中   ·   "+Book.RADIO[deck.voice].speaker,19,Ice)
		_pill("voice_stop",u+span-137.,y+586.,137.,43.,"停止录音",false,18)
	else:
		_t(u,y+608.,"点击波形跳转，左右方向键每次调整 5 秒。",18,Soft)

func _tapes(x:float,y:float,w:float)->void:
	var deck=gui.deck
	var side:=348.
	var dx:=x+side+49.
	var span:=w-side-49.
	var title:String=Book.SETS[deck.bank]
	for j in Book.SETS.size():
		var key:String=Book.SETS.keys()[j]
		var top:=y+j*48.4
		var active:bool=key==deck.bank
		var hover:=_hot("tape/"+str(j),Rect2(x,top,side,46.))
		if active or hover:_box(x,top,side,46.,Tint)
		if active:_box(x,top,3.,46.,Orange)
		_t(x+20.,top+23.,"%02d"%(j+1),17,Orange if active else Soft,Code)
		_t(x+72.,top+23.,Book.SETS[key],20,Paper if active or hover else Fog,B if active else N)
		_t(x+side-18.,top+23.,str(deck.tape_map[key].size()),17,Soft,Code,2)
	_box(x+side+22.,y,1.,630.,Rule)
	_t(dx,y+20.,title,29,Paper,B)
	_t(dx+span,y+22.,"英语合成配音    /    含剧情线索",18,Soft,N,2)
	_t(dx,y+62.,"第 %02d 卷    ·    %d 段"%[deck.page+1,deck.clips.size()],18,Soft)
	var top2:=y+91.
	var each:=minf(82.,435./deck.clips.size())
	for j in deck.clips.size():
		var key:String=deck.clips[j]
		var text:Dictionary=Book.RADIO[key]
		var position0:float=top2+each*j
		var center:=position0+each*.5
		var active:bool=deck.voice==key
		var highlight:bool=gui.a_index==j and gui.keymode!="mouse"
		var hover:=_hot("clip/"+str(j),Rect2(dx,position0,span,each-1.))
		if hover or active:_box(dx,position0,span,each-1.,Tint)
		if highlight:_box(dx+.5,position0+.5,span-1.,each-2.,Ice,1.)
		if active:
			_box(dx,position0,3.,each-1.,Orange)
			_icon("play" if deck.hold else "wave",dx+30.,center,11.,Orange)
		else:_t(dx+30.,center,"%02d"%(j+1),17,Soft,Code,1)
		_t(dx+60.,center,text.speaker,18,Ice if active else Fog,N,0,117.)
		var rows:=_wrap(text.text,span-266.,20)
		_paragraph(dx+184.,center-12.*minf(1.,float(rows.size()-1)),text.text,span-266.,20,Paper if active else Fog,25.,2)
		_t(dx+span-16.,center,"%0.1f s"%text.time,17,Soft,Code,2)
		_box(dx,position0+each-1.,span,1.,Lattice)
	_box(dx,y+550.,span,1.,Rule)
	var up:=y+572.
	var playing:bool=deck.voice!="" and not deck.hold
	_pill("voice_play",dx,up,155.,51.,"暂停" if playing else "播放",playing,21,"pause" if playing else "play")
	_pill("voice_stop",dx+164.,up,128.,51.,"停止",false,20,"stop")
	_pill("voice_chain",dx+301.,up,163.,51.,"连续播放",deck.automatic,19,"",Ice)
	var vol:=dx+span-255.
	_plain("volume_mute",vol-25.,up+25.,46.,"","sound" if deck.enabled else "mute",not deck.enabled)
	_hoverbar("volume",vol+32.,up+25.,223.,deck.volume if deck.enabled else .0,Ice)
