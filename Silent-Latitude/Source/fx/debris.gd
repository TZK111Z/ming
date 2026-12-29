extends Node3D
## Small rigid pieces are cosmetic and never change gameplay. Collision rays are
## sampled in physics against the same deck as the player.
const Store=preload("res://world/store.gd")
const Arena=preload("res://core/combat.gd")
const Hands=preload("res://assets/equipment/hands.gd")
const ITEMS:=["foundry/scrap","foundry/scrap_ring","foundry/motor_grille","foundry/eject"]
const ORDNANCE:={"lob":"foundry/lobbed_cell","harpoon":"foundry/ram_point","shell":"foundry/impact_rod","decoy":"equipment/prop_lure"}
var lib:Store
var arena:Arena
var bins:Dictionary={}
var scraps:Array[Dictionary]=[]
var projectiles:Dictionary={}
var capacity:=64
var actual:=0
var quality:=2
var dice:=RandomNumberGenerator.new()
var serial:=0

func setup(store:Store,combat:Arena,q:int) -> void:
	lib=store
	arena=combat
	dice.seed=31418
	quality=q
	capacity=[14,32,60,86][clampi(quality,0,3)]
	for key in ITEMS:
		if lib.can_make(key):lib.geometry(key)
	for key in ORDNANCE.values():lib.geometry(key)

func _obtain(key:String) -> Node3D:
	if key in bins and bins[key].size():
		var n:Node3D=bins[key].pop_back()
		n.visible=true
		return n
	var model:=lib.dynamic(key,self)
	if key=="equipment/prop_lure":Hands.finish_prop(model)
	for m in model.get_children():
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return model

func _retire(key:String,node:Node3D) -> void:
	if not key in bins:bins[key]=[]
	node.visible=false
	bins[key].append(node)

func _recycle(i:int) -> void:
	var data:Dictionary=scraps[i]
	_retire(data.key,data.m)
	scraps.remove_at(i)

func _v() -> Vector3:
	return Vector3(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),dice.randf_range(-1.,1.)).normalized()

func bit(p:Vector3,velocity:Vector3,index:int,scale_factor:float,life:float) -> void:
	if scraps.size()>=capacity:_recycle(0)
	var key:String=ITEMS[index]
	var node:=_obtain(key)
	var axis:=_v()
	var base:=Basis(axis,dice.randf_range(.0,TAU))
	node.transform=Transform3D(base.scaled_local(Vector3.ONE*scale_factor),p)
	var rad:float=[.017,.019,.024,.009][index]*scale_factor
	scraps.append({"key":key,"m":node,"p":p,"prev":p,"v":velocity,
		"t":.0,"spin":_v(),"rate":dice.randf_range(8.,29.),"start":base,"basis":base,"old":base,
		"radius":rad,"bounces":0,"active":true,"life":life,"size":scale_factor,"index":index})
	serial+=1

func break_apart(p:Vector3,big:int) -> void:
	var n:=clampi(2+quality*2+big*2,2,16)
	for i in n:
		var force:=_v()
		force.y=absf(force.y)*1.03+.151
		force.x*=1.234
		var index:=dice.randi_range(0,2)
		var s:=dice.randf_range(.61,1.63)*(1.+big*.24)
		bit(p+force*(.116+.216*big),force*dice.randf_range(1.96,6.19),index,s,dice.randf_range(3.,9.71))

func eject(p:Vector3,orientation:Basis,index:int) -> void:
	if index==2 or quality==0:return
	var launch:=orientation*Vector3(dice.randf_range(1.78,2.37),dice.randf_range(1.29,2.38),dice.randf_range(.8,1.61))
	bit(p,launch,3,.777 if index==0 else 1.49,dice.randf_range(3.27,5.03))

func step(dt:float) -> void:
	for i in range(scraps.size()-1,-1,-1):
		var f:Dictionary=scraps[i]
		f.t+=dt
		if f.t>f.life:
			_recycle(i)
			continue
		if not f.active:continue
		var vel:Vector3=f.v
		var p:Vector3=f.p
		f.prev=p
		f.old=f.basis
		vel.y-=13.67*dt
		var dest:=p+vel*dt
		var ray:=arena.ray(p,dest+vel.normalized()*f.radius)
		if not ray.is_empty():
			if ray.get("inside",false):
				_recycle(i)
				continue
			var normal:Vector3=ray.normal
			dest=ray.position+normal*(f.radius+.002)
			vel=vel.bounce(normal)*.428+vel.slide(normal)*.173
			f.bounces+=1
			f.rate*=-.493
			if (normal.y>.71 and vel.length_squared()<.48) or f.bounces>8:
				f.active=false
				var align:=Basis()
				if normal.length_squared()>.92:
					if f.index==3:
						align=Basis(Vector3.UP,float(i)*1.616)
					else:
						var tangent:=Vector3.FORWARD if absf(normal.z)<.948 else Vector3.UP
						align=Basis.looking_at(normal,tangent)*Basis(Vector3.BACK,float(i)*.62626)
				f.basis=align
				f.old=align
				f.prev=dest
				vel=Vector3.ZERO
		if f.active:
			var next_basis:Basis=Basis(f.spin,float(f.rate)*dt)*f.basis
			f.basis=next_basis.orthonormalized()
		f.p=dest
		f.v=vel

func show_projectile(id:int,p:Vector3,v:Vector3,mode:String,life:float) -> void:
	var node:Node3D
	if not projectiles.has(id):
		var key:String=ORDNANCE.get(mode,ORDNANCE.shell)
		node=_obtain(key)
		projectiles[id]={"m":node,"key":key,"frame":actual}
	else:
		var item:Dictionary=projectiles[id]
		node=item.m
		item.frame=actual
	var b:=Basis.IDENTITY
	var dir:=v.normalized()
	if mode=="decoy":
		b=Basis(Vector3.UP,minf(1.4,life)*8.)*Basis(Vector3.RIGHT,PI*.5)
	elif dir.length_squared()>.01:
		b=Basis.looking_at(dir,Vector3.RIGHT if absf(dir.y)>.97 else Vector3.UP)
		b=b*Basis(Vector3.BACK,life*14.)
	node.transform=Transform3D(b,p)

func show_at(alpha:float) -> void:
	actual+=1
	for item in arena.rounds:
		show_projectile(item.id,item.old.lerp(item.p,alpha),item.v,item.mode,item.age)
	for decoy in arena.lures:
		show_projectile(decoy.id,decoy.p,decoy.v,"decoy",decoy.age)
	for id in projectiles:
		var entry:Dictionary=projectiles[id]
		if entry.frame!=actual:_retire(entry.key,entry.m)
	for id in projectiles.keys():
		if projectiles[id].frame!=actual:projectiles.erase(id)
	for f in scraps:
		var p:Vector3=f.prev.lerp(f.p,alpha)
		var rotation_basis:Basis=f.old.slerp(f.basis,alpha)
		var size:float=f.size*smoothstep(.0,.42,f.life-f.t)
		f.m.transform=Transform3D(rotation_basis.scaled_local(Vector3.ONE*size),p)
