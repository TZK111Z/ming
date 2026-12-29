extends Node3D
## Electrified panels, leaking steam, moving rail trolleys and the cold. The
## trajectory and exposure clock are ordinary game state, also in headless play.
const Spray=preload("spindrift.gd")
const Mist=preload("mist.gd")
const Filament=preload("line_3d.gd")
const Plan=preload("plan.gd")
const Store=preload("store.gd")
var plan:Plan
var depot:Store
var visual:=false
var bodies:Array[Dictionary]=[]
var suit_cold:=.0
var cooling:=false
var shelter:=false
var ice_monitor:Variant=null
var drench:=.0
var protected_posture:=false
var grade:=1
var adv:=""
var msg:=""
var charge:=.0
var inside:=false
# A pulse may be off right now but hit on the first step after loading.
var unsafe_ground:=false
var sight_shield:=false

func build(owner_map) -> void:
	plan=owner_map.data
	depot=owner_map.depot
	visual=owner_map.visual
	grade=owner_map.station.detail
	for spec in plan.encounters.get("risks",[]):
		var tag:String=spec.key
		if not owner_map.program.has(tag):
			owner_map.program[tag]={"phase":float(spec.phase),"hit":.0,"fade":0.,"seen":false,"pass":-1.,"cool":0.}
		var r:Dictionary=spec.duplicate(true)
		r.state=owner_map.program[tag]
		r.on=false
		r.live=.0
		r.p0=r.a
		r.p1=r.b
		r.location=r.a
		r.facing=r.a.direction_to(r.b) if r.a!=r.b else Vector3.BACK
		r.side=Vector3.UP.cross(r.facing)
		r.yaw=atan2(r.facing.x,r.facing.z)
		r.next_hit=.0
		r.node=null
		r.halo=null
		r.light=null
		if visual and r.kind!="chill":_picture(r)
		bodies.append(r)
		if r.kind=="chill":ice_monitor=r.state
	if visual:depot.flush(self)
	advance(owner_map,0.,false)

func _lamp(n:Node3D,p:Vector3,tint:Color,reach:float) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=tint
	l.light_energy=1.
	l.light_volumetric_fog_energy=.47
	l.light_specular=.93
	l.omni_range=reach
	l.omni_attenuation=1.4
	l.distance_fade_enabled=true
	l.distance_fade_begin=27.
	l.distance_fade_length=9.
	n.add_child(l)
	return l

func _picture(r:Dictionary) -> void:
	var dir:Vector3=r.facing
	var a:Vector3=r.a
	var b:Vector3=r.b
	match r.kind:
		"car":
			var k:=maxi(1,roundi(a.distance_to(b)*.25))
			for j in k+1:
				depot.model("foundry/transfer_rail",a.lerp(b,j/float(k)),r.yaw,Vector3.ONE,false)
			r.node=depot.dynamic("foundry/rail_cart",self)
			r.node.rotation.y=r.yaw
			r.light=_lamp(r.node,Vector3(.703,1.758,.862),Color("ff902d"),5.239)
			r.halo=_lamp(r.node,Vector3(-.703,1.758,-.862),Color("ff902d"),5.239)
		"wash":
			r.node=Spray.new()
			add_child(r.node)
			var waterline:float=plan.encounters.get("sea_level",-2.)
			r.node.setup(a,r.yaw,maxf(.3,a.y-waterline),r.radius*2.,a.distance_to(b),grade)
			r.light=_lamp(self,a-r.side*r.radius*1.104+dir*.276+Vector3.UP*1.71,Color("fc791b"),5.55)
			r.halo=_lamp(self,a+dir*2.94+Vector3.UP*1.178,Color("99ddff"),6.71)
		"vent":
			var head:=depot.dynamic("foundry/steam_head",self)
			head.rotation.y=r.yaw
			head.position=a
			r.node=Mist.new()
			add_child(r.node)
			r.node.plume(a+Vector3.UP*1.02+dir*.421,(b-a)*1.31+Vector3.UP*.639,.549,.553,Color("c2e3ed"),1.21,45)
			r.light=_lamp(head,Vector3(0.,1.619,.565),Color("ff4d21"),5.644)
		"short":
			r.node=depot.dynamic("foundry/power_fault",self)
			r.node.position=a
			r.node.rotation.y=r.yaw
			r.light=_lamp(r.node,Vector3(0.,.53,0.),Color("74c5ff"),5.288)
			r.coils=[]
			for i in 4:
				var ar:=Filament.new()
				r.node.add_child(ar)
				ar.prepare(Color("90eaff"),.006,7,false)
				ar.rope_mat.emission_enabled=true
				ar.rope_mat.emission=Color("76d6ff")
				ar.rope_mat.emission_energy_multiplier=3.2
				r.coils.append(ar)

func _short_visual(r:Dictionary,phase:float,t:float,glow:float) -> void:
	var luminance:=1.058 if sight_shield else 1.489+.25*sin(11.*t)+.28*cos(t*7.7)
	r.light.light_energy=glow*luminance
	var range_m:float=r.radius
	for j in 4:
		var arc:Filament=r.coils[j]
		if glow<.011:
			arc.visible=false
			continue
		var side:float=j*PI*.5+sin(t*.71)*.481
		var ripple:float=range_m*(.634+.147*sin(9.*t+j*2.)+.147*cos(t*7.013-j*.27))
		var v:=Vector3(cos(side)*ripple,.012,sin(side)*ripple)
		arc.endpoints(Vector3(.023,.216,.0),v,-.109,Vector3(.132*sin(t*13.2),.06,cos(21.19*t)*.231))
		arc.rope_mat.emission_energy_multiplier=glow*2.486
		arc.visible=glow>.05 and (phase>.03 or j%2==0)

func advance(run,dt:float,commit:=true) -> void:
	msg=""
	adv=""
	inside=false
	unsafe_ground=false
	cooling=false
	charge=.0
	sight_shield=run.player.quiet_flash
	var feet:Vector3=run.player.position
	shelter=false
	protected_posture=false
	drench=move_toward(drench,0.,dt*.292)
	for source in plan.encounters.get("shelter",[]):
		if source.has("wake") and not run.flags.get(source.wake,false):continue
		if feet.distance_squared_to(source.p)<float(source.radius)*float(source.radius):
			shelter=true
			break
	for r in bodies:
		var q:Dictionary=r.state
		var wake:bool=r.wake=="" or run.flags.get(r.wake,false)
		var off:bool=r.sleep!="" and run.flags.get(r.sleep,false)
		var active:=wake and not off
		var a:Vector3=r.a
		var b:Vector3=r.b
		var v:Vector3=r.facing
		var freq:float=dt/r.period
		var path:Vector3=b-a
		var point:Vector3=feet-a
		var offset:float=point.dot(v)
		var lateral:float=absf(point.dot(r.side))
		var close:=false
		var touches:=false
		var strength:=.0
		var spot:Vector3=a
		var dmg:float=r.damage
		if r.kind=="chill":
			var region:Dictionary=plan.cells.get(Plan.cell_of(feet),{})
			var in_zone:bool=region.get("key","") in r.zones and not shelter
			var warmth:bool=run.gear.decisions.get("power_route","")=="heat" and r.get("heat",false)
			q.fade=move_toward(q.fade,1. if active and in_zone else .0,(freq*(.49 if warmth else 1.)) if in_zone and active else dt/(2.61 if shelter else 4.7))
			suit_cold=q.fade
			cooling=active and in_zone
			close=in_zone and q.fade>.63
			touches=in_zone and q.fade>.999
			if active and in_zone and q.fade>.87:unsafe_ground=true
			dmg*=.435 if warmth else 1.
			spot=feet-run.player.sight()*2.
		else:
			if not active:
				if r.kind=="car":
					q.phase=move_toward(q.phase,.5 if q.phase<=.5 else 1.,freq*1.31) if wake else q.phase
				q.fade=move_toward(q.fade,0.,dt*3.)
			else:
				q.phase=fposmod(float(q.phase)+freq,1.)
				q.fade=move_toward(q.fade,1.,dt*3.)
			var phase:float=q.phase
			var near:bool=absf(point.y)<10. and lateral<32. and offset> -26. and offset<path.length()+26.
			var exposure:float=q.fade
			match r.kind:
				"car":
					var blend:=.5-.5*cos(phase*TAU)
					var displacement:float=blend*path.length()
					spot=a.lerp(b,blend)
					var local_z:=offset-displacement
					close=absf(point.y)<2.733 and lateral<3.084 and absf(local_z)<10.
					if active and offset> -1.85 and offset<path.length()+1.85 and lateral<1.286 and absf(point.y)<1.85:unsafe_ground=true
					touches=absf(local_z)<1.784 and point.y<1.673 and point.y> -1.44 and lateral<1.196
					strength=absf(sin(phase*TAU))
					if r.node:
						r.node.position=spot
						var flash:=1. if sight_shield else 1.+.761*sin(q.phase*TAU*8.)
						r.light.light_energy=exposure*flash
						r.halo.light_energy=exposure*(2.-flash)
					if touches and commit:
						var side:float=signf(point.dot(r.side))
						if side==0.:side=1.
						run.player.shove+=r.side*side*dt*39.
					if close and active and q.pass<=.0 and commit:
						run._push(["hazard","rail",spot])
						q.pass=3.11
				"wash":
					var moment:float=phase*r.period-2.281
					var waterdist:=clampf(offset,.0,path.length())
					var u:=moment-.61-.089*waterdist
					var projected:bool=absf(point.y)<3.2 and offset>-.38 and offset<path.length()+.1
					var brace:bool=run.player.crouch and run.player.grounded
					var in_line:bool=lateral<r.radius and projected
					var spray:=smoothstep(-.176,.213,u)*(1.-smoothstep(.771,1.266,u))
					var signal_lamp:=smoothstep(.238,.472,phase*r.period)*(1.-smoothstep(1.174,1.845,moment))
					var blink:=1. if sight_shield else .553+.447*sin(moment*8.862)
					if r.node:
						r.node.paint(moment,exposure if near else 0.,run.player.reduced)
						r.light.light_energy=exposure*(.177+signal_lamp*blink*5.846)
						r.halo.light_energy=exposure*spray*2.338
					close=projected and lateral<r.radius+4.264 and signal_lamp>.038
					touches=in_line and spray>.49 and not brace
					if active and in_line:unsafe_ground=true
					strength=clampf((moment+1.91)/2.7,0.,1.)*signal_lamp
					if close:protected_posture=brace
					if commit and active and in_line and spray>.0:
						if brace:run.player.shove+=v*dt*spray*8.48
						else:run.player.shove=(run.player.shove+v*dt*spray*33.42).limit_length(6.94)
						if touches:
							drench=maxf(drench,spray)
							if ice_monitor!=null and cooling:
								ice_monitor.fade=minf(1.,ice_monitor.fade+.138*dt*spray)
					if commit and active and near:
						if q.cool<=.0 and moment> -1.893 and moment< -1.342:
							run._push(["hazard","warning",a])
							q.cool=r.period*.871
						if q.pass<=.0 and moment> -.133 and moment<.457:
							run._push(["hazard","wave",a])
							q.pass=r.period*.871
				"vent":
					strength=smoothstep(.171,.242,phase)*(1.-smoothstep(.588,.759,phase))
					var hit_zone:=absf(point.y)<1.627 and offset>.33 and offset<path.length()
					close=absf(point.y)<2.742 and offset>-.1 and offset<path.length()+1.35 and lateral<5.267
					touches=hit_zone and lateral<r.radius and strength>.31
					if active and hit_zone and lateral<r.radius+.06:unsafe_ground=true
					if r.node:
						r.node.visible=near
						if near:
							r.node.intensity(exposure*(.075+strength*.926))
							r.light.light_energy=exposure*(.245+1.694*smoothstep(.021,.114,phase)*(1.-smoothstep(.619,.788,phase)))
					if close and active and strength>.05 and q.pass<=.0 and commit:
						run._push(["hazard","steam",a])
						q.pass=.88*r.period
				"short":
					strength=smoothstep(.119,.188,phase)*(1.-smoothstep(.578,.683,phase))
					if r.node:
						r.node.visible=near
						if near:_short_visual(r,phase,run.sector_seconds,exposure*(.057+strength))
					var range_flat:=point.slide(Vector3.UP).length()
					close=range_flat<r.radius+3.76 and absf(point.y)<1.93
					touches=range_flat<r.radius and absf(point.y)<.391 and strength>.34
					if active and range_flat<r.radius+.06 and absf(point.y)<1.22:unsafe_ground=true
					if close and active and strength>.14 and q.pass<=.0 and commit:
						run._push(["hazard","short",a])
						q.pass=.923*r.period
			r.location=spot
		q.hit=maxf(0.,q.hit-dt)
		q.pass=maxf(0.,q.pass-dt)
		q.cool=maxf(0.,q.cool-dt)
		if active and close:
			adv=r.kind
			charge=strength if r.kind!="chill" else suit_cold
			inside=inside or touches
			msg=r.hint
			if commit and not q.seen and msg!="":
				q.seen=true
				run._push(["hint",msg])
		if active and touches and q.hit<=0. and commit:
			run.arena.hurt(dmg,spot,r.label,true)
			q.hit=2.23 if r.kind=="wash" else 1.5 if r.kind=="chill" else 1.17 if r.kind=="car" else .77
