extends Control
## Coordinates are in the 1920 x 1080 safe region. Full fields span to all edges.
const PAPER=Color("edf2f1")
const WHITE=Color("ffffff")
const GRAY=Color("b0c1c9")
const DIM=Color("81979f")
const MUTED=Color("667b85")
const INK=Color("07111a")
const DEEP=Color("071019")
const COAL=Color("0e1c25")
const TINT=Color("142a35")
const AMBER=Color("ff934d")
const FLARE=Color("ff6636")
const RED=Color("ff664b")
const GREEN=Color("8fdbaa")
const PALETTE=[Color("77dde4"),Color("ffdf79"),Color("c5afff")]
const BOOK:=0
const MEDIUM:=1
const BOLD:=2
const MONO:=3
const NARROW:=4
const NUMBERS:=5
const SIZE=Vector2(1920,1080)
const C=Vector2(960,540)
const ARROWS=["◀","▶","▲","▼"]
static var face:Array[Font]=[]
static var underprint:GradientTexture2D
static var styles:Dictionary={}
var alpha:=1.
var accent:=Color("77dde4")
var origin:=Vector2.ZERO
var area:=Rect2(0,0,1920,1080)
var ui_scale:=1.
var box_size:=1.
var canvas_time:=.0
var solid_hud:=false
var reduced:=false
var pad:=false
var mouse:=Vector2(-999,-999)
var focal:=Vector2.ZERO

static func fonts() -> void:
	if not face.is_empty():return
	var cn:=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","PingFang SC","SimHei","DengXian","Arial"])
	var digits:=PackedStringArray(["Bahnschrift","DIN","Segoe UI","Arial"])
	var console:=PackedStringArray(["Consolas","Cascadia Mono","Courier New","Arial"])
	for info in [[cn,400,false],[cn,500,false],[cn,700,false],[console,400,false],[digits,400,false],[digits,600,false]]:
		var f:=SystemFont.new()
		f.font_names=info[0]
		f.font_weight=info[1]
		f.font_italic=info[2]
		f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
		f.hinting=TextServer.HINTING_LIGHT
		f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_AUTO
		if face.size()>=3:f.fallbacks=[face[0]]
		if face.size()==1 and f.get_font_weight()<500:
			var variation:=FontVariation.new()
			variation.base_font=f
			variation.variation_embolden=.17
			face.append(variation)
		else:face.append(f)

func _ready() -> void:
	fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(metrics)
	metrics()

func use_options(opt:Dictionary) -> void:
	accent=PALETTE[clampi(int(opt.get("color_mode",0)),0,2)]
	ui_scale=[.91,1.,1.13][int(opt.get("ui_scale",1))]
	box_size=[.85,1.,1.18,1.36][int(opt.get("caption_size",1))]
	solid_hud=opt.get("solid_hud",false)
	reduced=opt.get("reduce",false)
	queue_redraw()

func metrics() -> void:
	origin=(size-SIZE)*.5
	area=Rect2(-origin,size)

func start() -> void:
	metrics()
	draw_set_transform(origin)
	alpha=1.

func px(x:float,y:float) -> Vector2:
	return Vector2(x,y)

func col(c:Color) -> Color:return Color(c,c.a*alpha)

func rect(x:float,y:float,w:float,h:float,c:Color) -> void:
	if w>0. and h>0. and alpha>.001:draw_rect(Rect2(x,y,w,h),col(c))

func outline(x:float,y:float,w:float,h:float,c:Color,l:=1.4) -> void:
	draw_rect(Rect2(x,y,w,h),col(c),false,l,true)

func strip(x:float,y:float,tx:float,ty:float,c:Color,w:=1.5) -> void:
	draw_line(Vector2(x,y),Vector2(tx,ty),col(c),w,true)

func circle(x:float,y:float,r:float,c:Color,line:=-1.) -> void:
	if r<=0:return
	draw_circle(Vector2(x,y),r,col(c),line<0.,line,true)

func arc(x:float,y:float,r:float,a:float,b:float,c:Color,line:=1.8,n:=48) -> void:
	if absf(b-a)<.001:return
	draw_arc(Vector2(x,y),r,a,b,n,col(c),line,true)

func full(c:Color) -> void:
	draw_rect(area.grow(3.),col(c))

func polygon(points:PackedVector2Array,c:Color) -> void:
	draw_colored_polygon(points,col(c))

func angle(x:float,y:float,n:float,dir:int,c:Color,l:=2.3) -> void:
	strip(x-n*.36*dir,y-n*.67,x+n*.34*dir,y,c,l)
	strip(x+n*.34*dir,y,x-n*.36*dir,y+n*.67,c,l)

func corner(x:float,y:float,w:float,h:float,r:float,c:Color,l:=1.7) -> void:
	for u in 2:
		for v in 2:
			var j:=x+u*w
			var k:=y+v*h
			strip(j,k,j+r*(1-2*u),k,c,l)
			strip(j,k,j,k+r*(1-2*v),c,l)

func gradient(box:Rect2,c1:Color,c2:Color,horizontal:=true) -> void:
	var p:=box.position
	var q:=box.end
	var a:=col(c1)
	var b:=col(c2)
	var colours:=PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
	draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),colours)

func shade(p:Vector2,w:float,h:float,c:Color) -> void:
	if not underprint:
		underprint=GradientTexture2D.new()
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([.0,.37,.56,.83,1.])
		ramp.colors=PackedColorArray([WHITE,Color(WHITE,.86),Color(WHITE,.56),Color(WHITE,.105),Color(WHITE,.0)])
		underprint.gradient=ramp
		underprint.width=256
		underprint.height=128
		underprint.fill=GradientTexture2D.FILL_RADIAL
		underprint.fill_from=Vector2(.5,.5)
		underprint.fill_to=Vector2(1.,.5)
	draw_texture_rect(underprint,Rect2(p-Vector2(w,h),Vector2(w*2.,h*2.)),false,col(c))

func glow(p:Vector2,radius:float,c:Color,n:=9) -> void:
	for i in range(n,0,-1):
		circle(p.x,p.y,radius*i/n,Color(c,c.a*(1.-.68*float(i)/n)/n))

func tw(t:String,sz:int=26,f:int=BOOK) -> float:
	return face[f].get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x

## All text is placed by its optical centre line, not by font ascender.
func label(x:float,y:float,t:String,sz:int=26,c:Color=PAPER,f:int=BOOK,align:int=0,limit:float=-1.,border:=0) -> void:
	if t.is_empty() or alpha<.01:return
	var font:=face[f]
	var base:=Vector2(x,roundf(y+(font.get_ascent(sz)-font.get_descent(sz))*.5))
	if align!=0:
		var width:=tw(t,sz,f)
		base.x-=float(align)*.5*(width if limit<0. else minf(width,limit))
	base.x=roundf(base.x)
	if border>0:draw_string_outline(font,base,t,HORIZONTAL_ALIGNMENT_LEFT,limit,sz,border,col(Color(0.,.018,.03,.79)))
	draw_string(font,base,t,HORIZONTAL_ALIGNMENT_LEFT,limit,sz,col(c))

func tracked(x:float,y:float,t:String,sz:int,space:float,c:Color=PAPER,f:int=NARROW,align:int=0) -> float:
	var length:=float(t.length()-1)*space
	for letter in t:length+=tw(letter,sz,f)
	var at:=x-float(align)*length*.5
	for letter in t:
		label(at,y,letter,sz,c,f)
		at+=tw(letter,sz,f)+space
	return length

func wrap_lines(t:String,sz:int,w:float,f:int=BOOK) -> PackedStringArray:
	var lines:=PackedStringArray()
	var line:=""
	var width:=.0
	var token:=""
	for i in t.length():
		var ch:=t.substr(i,1)
		if ch=="\n":
			lines.append((line+token).strip_edges())
			width=.0
			line="";token=""
			continue
		token+=ch
		if i<t.length()-1 and t.unicode_at(i)<127 and t.unicode_at(i+1)<127 and ch!=" " and ch!="-" and t[i+1]!="\n" and token.length()<24:continue
		var length:=tw(token,sz,f)
		if width+length>w and not line.is_empty() and not ch in "，。、！？；：”’）》…)]":
			if line[-1] in "“‘《（(":
				token=line[-1]+token
				line=line.left(-1)
				length=tw(token,sz,f)
			lines.append(line.strip_edges())
			width=.0
			line=""
		line+=token
		width+=length
		token=""
	if not line.is_empty():lines.append(line.strip_edges())
	return lines

func body(x:float,y:float,t:String,w:float,sz:int=25,c:Color=GRAY,lead:float=38.,f:int=BOOK,align:int=0) -> float:
	for line in wrap_lines(t,sz,w,f):
		label(x,y,line,sz,c,f,align)
		y+=lead
	return y

func cap(x:float,y:float,key:String,style:Color=PAPER,sz:=21,back:=true) -> float:
	var h:=float(sz)+11.
	var w:=maxf(h,tw(key,sz,MEDIUM)+16.)
	var r:=Rect2(x,y-h*.5,w,h)
	if back:draw_rect(r,col(Color(.02,.06,.08,.72)))
	draw_rect(r,col(Color(style,.75)),false,1.55,true)
	label(r.get_center().x,y,key,sz,style,MEDIUM,1)
	return w

func key_hint(x:float,y:float,key:String,act:String,c:Color=GRAY,sz:=22) -> float:
	var w:=cap(x,y,key,PAPER,sz-2)+12.
	label(x+w,y,act,sz,c)
	return w+tw(act,sz)

func hatch(x:float,y:float,w:float,h:float,c:Color,step:=8.,l:=1.7) -> void:
	var i:=-h
	while i<w:
		strip(x+maxf(i,0.),y+minf(h,h+i),x+minf(i+h,w),y+maxf(0.,i+h-w),c,l)
		i+=step

func hexagon(x:float,y:float,r:float,c:Color,filled:=true,rotation:=.0,l:=2.) -> void:
	var pts:=PackedVector2Array()
	for i in 6:
		pts.append(Vector2(x,y)+Vector2.from_angle(rotation+i*TAU/6.)*r)
	if filled:polygon(pts,c)
	else:
		pts.append(pts[0])
		draw_polyline(pts,col(c),l,true)
