extends "res://world/plan.gd"
## Station construction shorthand. Room bounds below are inclusive; all fixtures
## remain explicit in the plans, so no seed can obstruct a required passage.
const SUPPLIES:={
	"trainer":Vector3(1.753,.309,.66),"cot":Vector3(2.036,.94,.974),"tea":Vector3(.356,.175,.271),"swingnote":Vector3(.153,.147,.012),
	"radio":Vector3(0.296,0.230,0.176),
	"headphones":Vector3(0.372,0.066,0.349),
	"duffel":Vector3(0.564,0.313,0.354),
	"stretcher":Vector3(2.110,1.071,0.790),
	"surgical":Vector3(1.592,2.226,0.578),
	"ivstand":Vector3(0.596,1.953,0.578),
	"screen":Vector3(2.034,1.892,0.531),
	"cart":Vector3(0.736,1.228,0.475),
	"oxygen":Vector3(0.271,0.864,0.212),
	"medkit":Vector3(0.452,0.382,0.167),
	"galley":Vector3(1.985,1.230,0.780),
	"coffee":Vector3(0.483,0.574,0.464),
	"table":Vector3(1.724,0.780,0.768),
	"stool":Vector3(0.352,0.503,0.352),
	"mug":Vector3(0.186,0.112,0.186),
	"tray":Vector3(0.400,0.062,0.274),
	"thermos":Vector3(0.137,0.323,0.098),
	"rescue":Vector3(0.751,1.573,0.432),
	"dummy":Vector3(1.757,0.285,0.656),
	"ballast":Vector3(0.149,0.050,0.095),
	"coathooks":Vector3(1.090,0.898,0.260),
	"coverall":Vector3(0.617,1.637,0.267),
	"bootrack":Vector3(1.106,0.488,0.410),
	"hardhat":Vector3(0.309,0.229,0.337),
	"rations":Vector3(0.565,0.503,0.496),
	"divertags":Vector3(0.705,0.488,0.099),
	"chart":Vector3(0.588,0.028,0.392),
	"openbag":Vector3(0.606,0.354,0.507),
	"scraps":Vector3(0.380,0.064,0.289),
	"vise":Vector3(0.383,0.189,0.238),
	"cablereel":Vector3(0.474,0.444,0.404),
	"webbing":Vector3(0.282,0.066,0.149),
	"snowpost":Vector3(0.233,2.078,0.211),
	"triangle":Vector3(0.759,0.761,0.600),
	"roadblock":Vector3(2.284,1.247,0.742),
	"flatwheel":Vector3(0.894,0.691,0.687),
	"powerdrum":Vector3(1.154,1.058,1.106)
}
const SMALL:=["trainer","tea","swingnote","radio","headphones","duffel","oxygen","medkit","dummy","ballast","coathooks","coverall","bootrack","hardhat","rations","divertags","chart","openbag","scraps","vise","cablereel","webbing","mug","tray","thermos","coffee","stool"]
const ROOMS:={"control":"CTRL","office":"OPS","warehouse":"HOLD","lab":"LAB","engine":"PWR","blackout":"AUX","cabins":"CAB","deck":"DECK","clinic":"MED","mess":"DIN"}
var lamps_made:={}
var label_count:=0

func bay(key:String,title0:String,style:String,x1:int,z1:int,x2:int,z2:int,opt:={}) -> void:
	if x1>x2 or z1>z2:
		fault("Inverted room "+key)
		return
	var number:=sections.size()+1
	var q:=opt.duplicate()
	if not q.has("tag"):q.tag=String(ROOMS.get(style,"ST")).left(1)+"-%02d"%number
	room(key,title0,style,x1,z1,x2-x1+1,z2-z1+1,q)

func snow(key:String,title0:String,x0:int,z0:int,x1:int,z1:int,settings:={})->void:
	var spec:={"windpack":true,"floor":"","has_barrier":false,"furnish":false}
	spec.merge(settings,true)
	bay(key,title0,"ice",x0,z0,x1,z1,spec)

func antenna(key:String,x:float,z:float,angle:float,wake:String,turn:float,fix:String,bearing:float,large:=false,scale0:=1.,up:=.0)->void:
	thing("radio_frame",x,z,angle,up,scale0,{"id":key,"wake":wake,"turn":turn,"track":fix,"duration":5.82,"goal":bearing-angle,"large":large,"collision":up<.5})

func turbine(x:float,z:float,a:=.0,speed:=.813,h:=-.361)->void:
	setpieces.append({"type":"windrotor","p":Vector3(x*4.,h,z*4.),"yaw":deg_to_rad(a),"speed":speed})

func drift(x:float,z:float,a:=.0,span:=1.,h:=.952,deep:=1.,y:=-.031)->void:
	setpieces.append({"type":"rocks","p":point_at(x,z,y),"model":"snow_crest","yaw":deg_to_rad(a),"size":Vector3(span,h,deep),"finish":"drift"})

func extend_bay(key:String,x1:int,z1:int,x2:int,z2:int,opt:={}) -> void:
	area(key,x1,z1,x2-x1+1,z2-z1+1,opt)

func passage(key:String,x:int,z:int,d:Vector2i,need0:="",opt:={}) -> void:
	var a:=Vector2i(x,z)
	if not cells.has(a) or not cells.has(a+d):
		fault("Door "+key+" not on seam")
		return
	var dest:Dictionary=cells[a+d]
	var q:=opt.duplicate(true)
	if not "label" in q:q.label=dest.title
	if need0 and not q.has("locked"):q.locked="需要接通前置设备"
	door(key,x,z,d,need0,q)

func view(x:int,z:int,d:Vector2i,n:int=1,style:="wall_window") -> void:
	for j in n:
		var c:=Vector2i(x,z)+Vector2i(absi(d.y),absi(d.x))*j
		if not cells.has(c):fault("Off-grid window "+str(c));continue
		var tile:Dictionary=cells[c]
		if not tile.has("walls"):tile.walls={}
		tile.walls[d]=style
		var other:=c+d
		if other in cells:
			if not cells[other].has("walls"):cells[other].walls={}
			cells[other].walls[-d]=style

func thing(asset:String,x:float,z:float,yaw:=.0,h:=.0,size:=1.,extra:={}) -> void:
	var p:=extra.duplicate()
	p.lift=h
	if asset in SUPPLIES:
		var dim:Vector3=SUPPLIES[asset]
		if not p.has("span"):p.span=dim
		if not p.has("collision"):p.collision=not asset in SMALL
		asset="equipment/prop_"+asset
	add_prop(asset,x,z,yaw,size,p)

func things(rows:Array) -> void:
	for a in rows:
		thing(a[0],a[1],a[2],a[3] if a.size()>3 else 0.,a[4] if a.size()>4 else 0.,a[5] if a.size()>5 else 1.,a[6] if a.size()>6 else {})

func mount(asset:String,x:float,z:float,d:Vector2i,elevation:=0.,setback:=.31,size:=1.) -> void:
	thing(asset,x+d.x*setback,z+d.y*setback,rad_to_deg(yaw_facing(-d)),elevation,size)

func bank(x:float,z:float,back:Vector2i,n:int,asset:="locker",spacing:=.26,variant:=-1) -> void:
	var step:=Vector2i(absi(back.y),absi(back.x))
	var a:=rad_to_deg(yaw_facing(-back))
	for j in n:
		var k:=Vector2(x,z)+Vector2(step)*j*spacing
		thing("wardrobe" if j==variant else asset,k.x,k.y,a)

func pillars(list:Array,tall:=8.,cross:=.71) -> void:
	for p in list:
		thing("pillar",p[0],p[1],0.,0.,1.,{"stretch":Vector3(cross/.6,tall/4.,cross/.6),"span":Vector3(cross,tall,cross)})

func _oriented(x:float,z:float,a:float,dx:float,dz:float) -> Vector2:
	return Vector2(x,z)+Vector2(dx,dz).rotated(-deg_to_rad(a))*.25

func park(key:String,x:float,z:float,facing:Vector2i,wake:="never",board:="",passenger:=false)->void:
	var right:=Vector2i(-facing.y,facing.x)
	var side:=right if passenger else -right
	var hand:=Vector2(x,z)+Vector2(side)*.2915-Vector2(facing)*.07875
	thing("k26",x,z,rad_to_deg(yaw_facing(-facing)),.0,1.,{"wake":wake,"id":key,"access":board,"right":passenger})
	if board!="":
		device(board,"board","登上 K-26",hand.x,hand.y,side,{"rig":key,"duration":1.329,"reach":2.723,"take_at":.883,"pose":"inspect"})

func granulator(id:String,x:float,z:float,facing:Vector2i,wake:="",brake:="",rpm:=32.76,hot:=true)->void:
	thing("mill_bed",x,z,rad_to_deg(yaw_facing(facing)),0.,1.,{"id":id,"wake":wake,"sleep":brake,"rpm":rpm,"hot":hot})
	fixture(x+facing.x*.51,z+facing.y*.51,"clean",1.923,4.756,8.415,{"cone":46.,"aim":Vector3(-facing.x*.28,-1.,-facing.y*.28),"shadow":false})

func carry_line(stages:Array,power:String)->void:
	var ids:=[]
	for i in stages.size():
		var row:Array=stages[i]
		var id:String=row[0]
		ids.append(id)
		var opt:={"duration":1.18,"pose":"inspect","take_at":.584,"reach":2.58,"reward":row[7]}
		if i==0:opt.focus=Vector3(-.654,1.319,.783)
		device(id,"reel" if i==0 else "guide",row[4],row[1],row[2],row[3],opt)
		task(id,row[5],row[6])
	encounters.reel={"points":ids,"power":power}

func camera_post(x:float,z:float,a:float,up:=.0)->void:
	# Backplate fastened to a 40 cm service stanchion. Maintain the camera's deck-height origin.
	var foot:=_oriented(x,z,a,0.,-.216)
	var top:=2.227+up
	thing("pillar",foot.x,foot.y,a,.0,1.,{"stretch":Vector3(.772,top/4.,.676),"span":Vector3(.463,top,.406)})
	thing("evidence_camera",x,z,a,up)

func desk(x:float,z:float,a:float,screen_name:String,mode:=0,chair:=true,tea:=true) -> void:
	thing("desk",x,z,a,0.,1.,{"label":screen_name,"channel":mode})
	if chair:
		var p:=_oriented(x,z,a,.037,.985)
		thing("seat",p.x,p.y,a+183.)
	if tea:
		var p:=_oriented(x,z,a,.76,-.081)
		thing("mug",p.x,p.y,a+15.,.812)

func service(x:float,z:float,a:float,what:String,mode:=0) -> void:
	thing("console",x,z,a,0.,1.,{"label":what,"channel":mode})

func plot(x:float,z:float,angle:float,words:String,mode:=0) -> void:
	thing("plotter",x,z,angle,0.,1.,{"channel":mode,"label":words})
	fixture(x,z,"warm" if mode==2 else "cyan",.94,1.636,4.6,{"shadow":false,"falloff":1.36})

func display_panel(x:int,z:int,d:Vector2i,words:String,mode:=0,base:=.81) -> void:
	var yaw_deg:=rad_to_deg(yaw_facing(-d))
	thing("operations_wall",x+d.x*.404,z+d.y*.404,yaw_deg,base,1.,{"label":words,"channel":mode,"collision":false})
	fixture(x+d.x*.224,z+d.y*.224,"warm" if mode==2 else "cyan",.68,base+1.18,4.16,{"shadow":false,"falloff":1.38})

func series(x:float,z:float,side:Vector2i,n:int,asset:="records_shelf",gap:=.591) -> void:
	bank(x,z,side,n,asset,gap)

func seats(x:float,z:float,side:Vector2i,n:=1) -> void:
	bank(x,z,side,n,"terminal_row",.608)

func patient(x:float,z:float,head:Vector2i,arrangement:=0) -> void:
	var a:=rad_to_deg(yaw_facing(-head))-90.
	var side:=-1. if arrangement%2 else 1.
	thing("cot",x,z,a)
	for prop0 in [["ivstand",-.821,.738*side,0.,-17.],["cart",-.63,-.938*side,0.,14.],["oxygen",-.143,-.869*side,0.,-8.],["tea",.58,.116,.841,0.],["stool",.351,.831*side,0.,5.]]:
		if prop0[0]=="cart" and arrangement%3==1:continue
		if prop0[0]=="tea" and arrangement%3!=0:continue
		if prop0[0]=="stool" and arrangement%3==2:continue
		if prop0[0]=="oxygen" and arrangement%3==0:continue
		var seat:=_oriented(x,z,a,prop0[1],prop0[2])
		thing(prop0[0],seat.x,seat.y,a+prop0[4],prop0[3])
	if arrangement%3==2:
		var h:=_oriented(x,z,a,-.992,1.014*side)
		thing("treatment_lamp",h.x,h.y,a+side*29.)
		fixture(x,z,"clean",.828,1.811,2.38,{"shadow":false,"falloff":1.62})

func air(x:float,z:float,a:=0.) -> void:
	thing("oxygen_manifold",x,z,a)
	var f:=_oriented(x,z,a,1.672,.363)
	thing("oxygen",f.x,f.y,a-13.)

func ward_row(x:float,z:float,d:Vector2i,n:int,variant:=0,privacy:=true,gap:=.985) -> void:
	var e:=Vector2(absi(d.y),absi(d.x))
	for j in n:
		var here:=Vector2(x,z)+e*gap*j
		patient(here.x,here.y,d,j+variant)
		if privacy and j<n-1:
			var wall:=here+e*gap*.5
			thing("screen",wall.x,wall.y,0. if d.x else 90.)

func meals(x:float,z:float,a:=0.,setting:=0) -> void:
	thing("table",x,z,a)
	for k in range(4):
		var p:=_oriented(x,z,a,(-.468 if k<2 else .468),(.694 if k%2==0 else -.694))
		if k!=setting%4:thing("stool",p.x,p.y,a+97.*k)
		var item:=_oriented(x,z,a,(-.42 if k<2 else .41),(.182 if k%2==0 else -.182))
		if k==setting%4:thing("tray",item.x,item.y,a+13.*k,.782)
		elif k==(setting+1)%4:thing("mug",item.x,item.y,a-27.,.782)
		elif k==(setting+2)%4:thing("thermos",item.x,item.y,a+12.,.782)

func hooks(x:float,z:float,side:Vector2i,i:=0) -> void:
	var a:=rad_to_deg(yaw_facing(-side))
	thing("coathooks",x,z,a,1.344)
	thing("coverall",x-side.x*.057,z-side.y*.057,a,.447)
	thing("bootrack",x-side.x*.033,z-side.y*.033,a)
	if i%2==0:
		var where:=_oriented(x,z,a,.184,.182)
		thing("hardhat",where.x,where.y,a-16.,.483)

func shower(x:float,z:float,a:float=0.) -> void:
	thing("emergency_shower",x,z,a)
	var drain:=_oriented(x,z,a,0.,1.088)
	if not encounters.has("hoses"):encounters.hoses=[]
	encounters.hoses.append(point_at(drain.x,drain.y))

func hoist(x:float,z:float,angle:=0.,height:=7.374,hook_m:=2.37,trigger:="",delta:=.0) -> void:
	thing("hoist_frame",x,z,angle,height,1.,{"collision":false,"wake":trigger,"length":hook_m,"drop":delta,"total":height-2.92,"duration":2.18})

func winch(x:float,z:float,a:float,trigger:="",angle:=0.,travel:=.0,length:=3.02,scale_m:=1.,tag:="") -> void:
	thing("winch_base",x,z,a,.0,scale_m,{"wake":trigger,"length":length,"drop":travel,"turn":angle,"id":tag})
	if absf(angle)<1.0:
		thing("pillar",x,z,a,.0,1.,{"span":Vector3(5.1,4.88,5.012)*scale_m,"stretch":Vector3(.41,.07,.41)})

func davit(x:float,z:float,a:float,trigger:="",turn:=0.,drop:=.0,lower:=.0,tag:="") -> void:
	thing("pool_davit",x,z,a,0.,1.,{"wake":trigger,"turn":turn,"drop":drop,"lower":lower,"id":tag,"duration":3.41})

func gas_bank(x:float,z:float,back:Vector2i,n:int,spacing:=.719) -> void:
	bank(x,z,back,n,"tank_industrial",spacing)
	for j in n:
		var k:=Vector2(x,z)+Vector2(absi(back.y),absi(back.x))*j*spacing
		if j%2==0:thing("barrel",k.x-back.x*.43,k.y-back.y*.43,13.)

func kit_box(key:String,x:float,z:float,dir:=S,quality:=0) -> void:
	var stock:=[22,4,2,1,0,1]
	if quality==1:stock=[34,7,3,1,1,2]
	elif quality==2:stock=[46,10,5,2,2,3]
	elif quality<0:stock=[14,1,0,0,0,1]
	device(key,"case","打开补给箱",x,z,dir,{"stock":stock})

func parts(key:String,x:float,z:float,count:=1,h:=0.) -> void:
	device(key,"part","取走电气元件",x,z,S,{"count":count,"lift":h})

func workshop(key:String,x:float,z:float,face:=S,gift:=1) -> void:
	device(key,"station","使用装配工位",x,z,face,{"repeat":true,"gift":gift,"plate":"装备改装"})
	fixture(x+face.x*.23,z+face.y*.23,"warm",1.56,2.64,4.1)
	var a:=Vector2(x,z)+Vector2(face.y,-face.x)*.382
	thing("cablereel",a.x,a.y,rad_to_deg(yaw_facing(face))+12.)

func readout(key:String,x:float,z:float,up:float,title0:String,writer:String,words:String,face:=S,opts:={}) -> void:
	var info:={"entry":key,"lift":up,"title":title0,"from":writer,"body":words}
	info.merge(opts,true)
	device(key,"record","阅读 · "+title0,x,z,face,info)

func memo(key:String,x:float,z:float,up:float,label:String,voice:String,face:=S) -> void:
	device(key,"log","播放录音",x,z,face,{"entry":key,"title":label,"lift":up,"line":voice})

func light_strip(x:float,z:float,n:int,delta:Vector2,tint:="work",height:=3.36,energy:=1.2,reach:=6.8) -> void:
	for j in n:
		var p:=Vector2(x,z)+delta*j
		fixture(p.x,p.y,tint,energy,height,reach)

func mark_sign(key:String,x:int,z:int,dir:Vector2i,english:="",width:=3.16,height:=2.28) -> void:
	signboard(key,x,z,dir,height,width,{"caption":english})

func mandate(key:String,kind:String,action:String,x:int,z:int,dir:Vector2i,label:String,instructions:String,details:={},mission:={}) -> void:
	on_wall(key,kind,action,x,z,dir,details)
	task(key,label,instructions,mission)

func mechanism(game:String,rank:int,seed_value:int,opt:={}) -> Dictionary:
	var q:={"puzzle":game,"data":{"level":rank,"seed":seed_value}}
	q.merge(opt,true)
	return q

func ping_at(key:String,x:float,z:float,h:float,label:String,instructions:String,radius:=7.,args:={}) -> void:
	markers[key]=point_at(x,z,h)
	var q:={"kind":"scan","radius":radius,"aim":true}
	q.merge(args,true)
	task(key,label,instructions,q)

func go_to(key:String,x:float,z:float,label:String,detail:String,radius:=2.55,args:={}) -> void:
	markers[key]=point_at(x,z)
	var q:={"kind":"approach","radius":radius}
	q.merge(args,true)
	task(key,label,detail,q)

func unit(role:String,x:float,z:float,dir:Vector2i,group:="",when:="",route:=[],attrs:={}) -> void:
	var patrol:=[]
	for v in route:patrol.append(Vector2(v[0],v[1]))
	var d:={"key":id+"_"+str(threats.size()+1),"group":group,"when":when,"route":patrol}
	d.merge(attrs,true)
	agent(role,x,z,dir,d)

func horizon(lot:String,x:float,z:float,y:=0.,angle:=0.) -> void:
	setpieces.append({"type":"platform","p":Vector3(x*4.,y,z*4.),"module":lot,"yaw":deg_to_rad(angle)})

func conduit(x:float,z:float,dir:Vector2i,n:int,cold:=false,h:=.0) -> void:
	# Elbows stand at the two ends. Straight runs use a 4 m centre spacing.
	var a:=rad_to_deg(yaw_facing(dir))
	var line:="artery_cold" if cold else "artery"
	for j in n:
		var k:=Vector2(x,z)+Vector2(dir)*j
		var end:=j==0 or j==n-1
		thing(("artery_ice" if cold else "artery_foot") if end else line,k.x,k.y,a+(180. if j==n-1 else .0),h,1.,
			{"offset":Vector3(.0,.0,.732)} if end else {})
		if end:
			var sl:Dictionary=cells.get(Vector2i(roundi(k.x),roundi(k.y)),{})
			var span:=float(sl.get("height",4.))-4.-h
			if not sl.get("open",false) and span>.13:
				thing("artery_chilled" if cold else "artery_riser",k.x,k.y,a,h+4.,1.,{"collision":false,"stretch":Vector3(1.,span*.25,1.)})

func cabling(x:float,z:float,dir:Vector2i,n:int,h:=3.854) -> void:
	var a:=rad_to_deg(yaw_facing(dir))
	for j in n:
		var k:=Vector2(x,z)+Vector2(dir)*j
		thing("trunk",k.x,k.y,a,h,1.,{"collision":false,"shadows":false})

func monitor_post(x:float,z:float,face:Vector2i,title0:String="",short_one:=false) -> void:
	var a:=rad_to_deg(yaw_facing(face))
	var m:=.638 if short_one else 1.
	thing("acoustic_post",x,z,a,.0,m)
	if not title0.is_empty():
		signs.append({"text":title0,"p":point_at(x,z,.598*m)+normal(face)*(.424*m),"size":m,"bracket":true,"face":face,"w":.71,"kind":"direction","caption":"PROBE","color":"white"})
	fixture(x+.088*m*face.x,z+.088*m*face.y,"cyan",.137 if short_one else .454,1.915*m,2.21 if short_one else 2.771,{"shadow":false})

func fret(x:float,z:float,axis:Vector2i,n:int,h:float,tall:=.46) -> void:
	for j in n:
		var v:=Vector2(x,z)+Vector2(axis)*j
		thing("beam",v.x,v.y,0. if axis.y==0 else 90.,h,1.,{"collision":false,"stretch":Vector3(1.,tall/.52,1.)})

func emit_steam(x:float,z:float,h:float,wind:Vector3,scale:=.86,alpha:=.126) -> void:
	setpieces.append({"type":"mist","p":point_at(x,z,h),"wind":wind,"size":scale,"alpha":alpha})

func risk(key:String,kind:String,a:Vector3,b:Vector3,harm:float,period:float,wake:String,stop:String,name0:String,tip:String,extra:={}) -> void:
	if not encounters.has("risks"):encounters.risks=[]
	var s:={"key":key,"kind":kind,"a":a,"b":b,"damage":harm,"period":period,"wake":wake,"sleep":stop,"label":name0,"hint":tip,"phase":0.,"radius":1.}
	s.merge(extra,true)
	encounters.risks.append(s)

func rail(key:String,x:int,z:int,d:Vector2i,n:int,live:="",brake:="",offset:=.0,period:=11.5) -> void:
	risk(key,"car",point_at(x,z),point_at(x+d.x*n,z+d.y*n),18.,period,live,brake,"检修车","检修轨道  ·  等车尾通过再穿越",{"phase":offset})

func steam(key:String,x:int,z:int,d:Vector2i,length:=5.91,stop:="",offset:=.0,live:="") -> void:
	var from:=point_at(x+d.x*.418,z+d.y*.418)
	risk(key,"vent",from,from-normal(d)*length,8.,5.214,live,stop,"高温蒸汽","泄压口  ·  等橙灯熄灭再通行",{"phase":offset,"radius":.881})

func leak(key:String,x:float,z:float,radius:=1.91,stop:="",offset:=.0,live:="") -> void:
	var at:=point_at(x,z)
	risk(key,"short",at,at+Vector3.BACK,9.,3.838,live,stop,"电弧","漏电  ·  注意放电间隔，也可以跳过电弧",{"phase":offset,"radius":radius})

func overwash(key:String,x:float,z:float,from:Vector2i,runout:=8.11,width:=5.68,period:=9.3,offset:=.0,sleep_flag:="")->void:
	var start:=point_at(x,z)
	var forward:=-normal(from)
	risk(key,"wash",start,start+forward*runout,7.5,period,"",sleep_flag,"海浪","警示灯亮起时蹲低，或者等浪过去再通行。",{"phase":offset,"radius":width*.5})
	var corner:=Vector2(x,z)+Vector2(from.y,-from.x)*width*.138-Vector2(from)*.069
	thing("surge_post",corner.x,corner.y,rad_to_deg(yaw_facing(-from)))

func plinth(x:float,z:float,windward:Vector2i,name0:="",tag:="",up:=2.945)->void:
	var face:=rad_to_deg(yaw_facing(-windward))
	thing("station_pedestal",x+windward.x*.421,z+windward.y*.421,face,0.,1.,{"collision":false})
	if name0!="":
		thing("pillar",x+windward.x*.472,z+windward.y*.472,0.,2.477,1.,{"collision":false,"stretch":Vector3(.23,.143,.23)})
		signs.append({"text":name0,"p":point_at(x+windward.x*.429,z+windward.y*.429,up),"face":-windward,"w":2.933,"kind":"direction","caption":tag,"color":"white"})
	fixture(x+windward.x*.187,z+windward.y*.187,"clean",1.481,2.262,4.181)

func portal(x:float,z:float,d:Vector2i)->void:
	thing("weather_rack",x,z,rad_to_deg(yaw_facing(d)),.0,1.,{"collision":false})
	for sign0 in [-1.,1.]:
		var point0:Vector2=Vector2(x,z)+Vector2(d.y,-d.x)*sign0*.477
		thing("pillar",point0.x,point0.y,0.,0.,1.,{"span":Vector3(.441,4.12,.441),"stretch":Vector3(.223,1.065,.223)})
	fixture(x,z,"sodium",2.137,3.5,7.432)

func heater(x:float,z:float,d:Vector2i,radius:=4.75,dead:=false)->void:
	var face:=rad_to_deg(yaw_facing(d))
	thing("iced_air" if dead else "hot_air",x,z,face)
	if dead:return
	if not encounters.has("shelter"):encounters.shelter=[]
	var at:=point_at(x,z,.657)+normal(d)*1.149
	encounters.shelter.append({"p":at,"radius":radius})
	fixture(x+d.x*.363,z+d.y*.363,"sodium",2.86,1.058,5.726,{"shadow":true,"falloff":1.333})
	fixture(x+d.x*.677,z+d.y*.677,"warm",.772,1.143,3.021,{"shadow":false})
	emit_steam(x-d.x*.146,z-d.y*.146,1.97,Vector3(3.19,2.084,.442),.341,.094)

func travel_piece(key:String,model_name:String,x:float,z:float,face:Vector2i,h:float,trigger:String,by:Vector3,duration:=2.114,turn:=0.,delay:=.0,sound:="",scale_m:=1.)->void:
	thing(model_name,x,z,rad_to_deg(yaw_facing(face)),h,scale_m,{"id":key,"collision":false,"mobile":true})
	if not encounters.has("motions"):encounters.motions=[]
	encounters.motions.append({"id":key,"trigger":trigger,"by":by,"seconds":duration,"turn":deg_to_rad(turn),"delay":delay,"sound":sound})

func frost_field(x:float,z:float,width:float,depth:float,n:int)->void:
	setpieces.append({"type":"field","p":Vector3(x*4.,float(encounters.get("sea_level",-4.)),z*4.),"width":width,"length":depth,"count":n})

func floe(model:String,x:float,z:float,y:float,spin:float,size:Vector3,finish:="shelf")->void:
	setpieces.append({"type":"rocks","p":Vector3(x*4.,y,z*4.),"model":model,"yaw":deg_to_rad(spin),"size":size,"finish":finish})

func overhead(a:Vector3,b:Vector3,slack:=1.55,r:=.039)->void:
	var p0:=point_at(a.x,a.z,a.y)
	var p1:=point_at(b.x,b.z,b.y)
	setpieces.append({"type":"line","a":p0,"b":p1,"slack":slack,"radius":r})

# Grid in XZ, absolute height above the installation datum. For deck-relative heights use overhead.
func hang(a:Vector3,b:Vector3,slack:=1.55,r:=.039)->void:
	var d:=Vector3(4.,1.,4.)
	setpieces.append({"type":"line","a":a*d,"b":b*d,"slack":slack,"radius":r})

func pole(x:float,z:float,h:=2.73,beam:="cold",lamp_height:=2.229,intensity:=1.7,fog:=6.8)->void:
	thing("pillar",x,z,0.,0.,1.,{"stretch":Vector3(.466,h*.25,.466),"span":Vector3(.279,h,.279)})
	thing("lamp" if beam in ["cold","clean","blue","cyan"] else "amber",x,z+.056,.0,lamp_height)
	fixture(x,z+.173,beam,intensity,lamp_height,fog)

func screenwall(x:float,z:float,d:Vector2i,n:int)->void:
	var across:=Vector2i(absi(d.y),absi(d.x))
	for j in n:
		var k:=Vector2(x,z)+Vector2(across)*j
		thing("storm_guard",k.x,k.y,rad_to_deg(yaw_facing(-d)),0.,1.,{"offset":Vector3(0.,0.,.012),"span":Vector3(4.,2.64,.79)})

func exchanger(id0:String,x:float,z:float,dir:Vector2i,switch0:String,rev:=3.45,scale0:=1.)->void:
	var angle:=rad_to_deg(yaw_facing(dir))
	thing("thermal_cage",x,z,angle,.0,scale0,{"id":id0,"wake":switch0,"rpm":rev,"duration":2.73})
	if not encounters.has("shelter"):encounters.shelter=[]
	for s in [-1.,1.]:
		var rad:=7.156*scale0
		var at:Vector3=point_at(x,z,.893)+normal(dir)*2.13*s*scale0
		encounters.shelter.append({"wake":switch0,"p":at,"radius":rad})
	fixture(x+.876*dir.x,z+.876*dir.y,"work",2.279,7.553*scale0,8.15*scale0,{"shadow":false})
	fixture(x-.684*dir.x,z-.684*dir.y,"cold",1.351,5.183*scale0,6.639*scale0,{"shadow":false})

func winter(zones:Array,delay:=21.,stop:="",heat:=false) -> void:
	risk("ice","chill",Vector3.ZERO,Vector3.ZERO,4.,delay,"",stop,"低温","体温过低  ·  回到室内或接近供热设备",{"zones":zones,"heat":heat})

func downhill(key:String,title0:String,x:int,z:int,up:Vector2i,low:=0.,n:=2) -> void:
	stair(key,title0,x,z,up,low,n)
	var u:=Vector2i(x,z)
	opening(x,z,-up)
	var top:=u+up*(n-1)
	opening(top.x,top.y,up)
	for j in n:
		var c:=u+j*up
		fixture(c.x,c.y,"warm",1.341,2.467,5.262)

func supply(key:String,x:float,z:float,face:Vector2i,label:String,detail:String,stock:=[35,8,4,1,1,1],extra:={}) -> void:
	var opts:={"stock":stock}
	opts.merge(extra,true)
	device(key,"case","领取作业装备",x,z,face,opts)
	task(key,label,detail)

func regain(name0:String,x:int,z:int,dir:Vector2i) -> void:
	thing("hose_hub",x+dir.x*.327,z+dir.y*.327,rad_to_deg(yaw_facing(-dir)))
	fixture(x+dir.x*.064,z+dir.y*.064,"red",.8,2.13,4.281)
	markers[name0]=point_at(x,z,1.151)


func survey(id0:String,label:String,instruction:String,radius:float,points:Array,options:={}) -> void:
	var samples:={}
	var sequence:=[]
	for j in points.size():
		var pt:Array=points[j]
		var key:=id0+"_"+str(j+1)
		sequence.append(key)
		markers[key]=point_at(pt[0],pt[1],pt[2])
		samples[key]={"label":pt[3],"value":pt[4],"db":pt[5],"line":pt[6] if pt.size()>6 else ""}
	var q:={"kind":"survey","target":sequence[0],"samples":samples,"targets":sequence,"radius":radius,"aim":true}
	q.merge(options,true)
	task(id0,label,instruction,q)

func group_task(id0:String,label:String,instruction:String,ids:Array,options:={}) -> void:
	var q:={"kind":"all","target":ids[0],"targets":ids}
	q.merge(options,true)
	task(id0,label,instruction,q)

func relay(x:float,z:float,side:Vector2i,count:=1)->void:
	for i in count:
		var p:=Vector2(x,z)+Vector2(absi(side.y),absi(side.x))*.393*i
		thing("gen_bus",p.x+side.x*.417,p.y+side.y*.417,rad_to_deg(yaw_facing(-side)),.0,1.,{"offset":Vector3(.0,.0,.251)})

func genset(x:float,z:float,d:Vector2i,lid:=11.17,starts:="",spin:=126.,fault:="")->void:
	var a:=rad_to_deg(yaw_facing(d))
	thing("gen_block",x,z,a,.0,1.,{"wake":starts,"sleep":fault,"rpm":spin})
	var n:=maxi(1,roundi((lid-3.158)/4.))
	var step:=(lid-3.158)/n
	for i in n:
		thing("gen_stack",x,z,a,3.158+i*step,1.,{"collision":false,"stretch":Vector3(1.,step/4.,1.)})


func winder(key:String,x:float,z:float,d:Vector2i,rank:int,title0:String,task0:String,details:String,options:={})->void:
	var hmi=preload("res://core/puzzle.gd")
	var info:=mechanism("index",rank,1818+rank,{"duration":1.12,"reach":2.673,"take_at":.596,"pose":"inspect"})
	info.data.rig=key+"_rig"
	thing("index_winder",x,z,rad_to_deg(yaw_facing(d)),.0,1.,{"id":info.data.rig,"wake":key,"offset_deg":hmi.drum_angles(info.data)})
	device(key,"drums",title0,x,z,d,info)
	fixture(x+.368*d.x,z+.368*d.y,"clean",1.006,2.664,4.594,{"shadow":false})
	task(key,task0,details,options)


func tank(x0:int,z0:int,x1:int,z1:int,below:=1.213,opts:={}) -> void:
	if x0>x1 or z0>z1:
		fault("Tank extents must be positive")
		return
	var center:=point_at(.5*(x0+x1),.5*(z0+z1))
	var details:={"type":"pool","mid":center,"below":below,"size":Vector2(4.*(x1-x0+1),4.*(z1-z0+1))}
	details.merge(opts,true)
	setpieces.append(details)
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			change(x,z,{"pit":true,"furnish":false})
			var directions:=[]
			if x==x0:directions.append(W)
			if x==x1:directions.append(E)
			if z==z0:directions.append(N)
			if z==z1:directions.append(S)
			for d:Vector2i in directions:
				opening(x,z,d,"water_edge")
				thing("foundry/pool_lining",x+d.x*.504,z+d.y*.504,rad_to_deg(yaw_facing(-d)),.0,1.,{"collision":false})
				if posmod(x+z,3)==0:
					thing("mooring_bitts",x+d.x*.693,z+d.y*.693,rad_to_deg(yaw_facing(-d)))
					fixture(x+d.x*.337,z+d.y*.337,"cyan",1.924,-1.982,6.127,{"shadow":false,"falloff":.843})
				elif posmod(x+z,3)==1:fixture(x+d.x*.551,z+d.y*.551,"work",.571,.204,3.521,{"shadow":false})
	for item in [[x0,z0],[x0,z1],[x1,z0],[x1,z1]]:
		fixture(item[0],item[1],"blue",2.681,-2.62,7.382,{"shadow":false,"falloff":1.122})

func proof_pool(x0:int,z0:int,x1:int,z1:int,below:float,k:String,x:float,z:float,height:float,signal0:String,t:=8.736,low:=1.58,high:=7.156)->void:
	var p0:=point_at(x,z)
	var spec0:={"entry":p0,"anchor":k,"seconds":t,"low":p0.y+low,"high":p0.y+high}
	tank(x0,z0,x1,z1,below,spec0)
	thing("hoist_frame",x,z-.195,.0,height,1.,{"id":k,"wake":signal0,"duration":t,"length":height-1.621-low,"total":height-2.713,"drop":low-high,"cage":true,"collision":false})
	if not encounters.has("motions"):encounters.motions=[]
	encounters.motions.append({"id":k,"trigger":signal0,"seconds":t,"delay":.0,"sound":"cage_lift","winch":true})

func finish():
	validate()
	return self
