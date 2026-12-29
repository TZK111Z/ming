extends RefCounted
## Kestrel hydrojets. A pair of pumps can turn against each other at idle.
## Velocities are over ground. Resistance is evaluated relative to tidal flow.
const Chart=preload("res://travel/sea/chart.gd")
const Controls=preload("res://core/controls.gd")
const JETS:=16.6
const CRUISE:=11.6
const LIMIT:=2.5
const AIRLOCK:=1.67
const NORTH:=Vector2(0,1)
const BOWLS:=[Vector2(-5.04,2.21),Vector2(-2.74,2.43),Vector2(0.,2.48),Vector2(2.72,2.28),Vector2(4.95,1.72),Vector2(6.28,.77)]

var p:=Vector2.ZERO
var last_p:=p
var velocity:=p
var current:=p
var heading:=0.
var last_heading:=.0
var turn:=0.
var lever:=0.
var rudder:=0.
var surge:=0.
var rpm:=0.
var dp:=false
var released:=false
var contact:=0.
var hit:=0.
var last_struck:=""
var scrape:=.0
var tug:=Vector2.ZERO
var last_tug:=tug
var pull:=Vector2.ZERO
var strain:=0.
var guide_t:=3.
var guide_p:=Vector2.ZERO
var brake_heat:=0.

func forward() -> Vector2:
	return Vector2(sin(heading),cos(heading))

func starboard() -> Vector2:
	return Vector2(cos(heading),-sin(heading))

func reset(where:Vector2,azimuth:float) -> void:
	p=where
	last_p=p
	heading=azimuth
	last_heading=heading
	tug=p-forward()*14.35
	last_tug=tug
	guide_t=3.
	velocity=Vector2.ZERO
	pull=Vector2.ZERO
	lever=0.
	rudder=0.
	turn=0.
	surge=0.
	rpm=0.
	strain=0.
	hit=0.
	scrape=0.
	contact=0.
	dp=true

func moor_buoy(spot:Vector2) -> void:
	tug=spot
	last_tug=spot
	guide_t=.0
	guide_p=relative(spot)
	pull=velocity*.7
	strain=0.

func tick(dt:float,c:Controls.Command,route:Chart,tm:float,assist:bool,towing:bool) -> void:
	last_p=p
	last_heading=heading
	last_tug=tug
	contact=maxf(0.,contact-dt)
	scrape=maxf(0.,scrape-dt)
	hit=0.
	var axes:=c.axes
	# Digital diagonals are normalized by the shared controller. Recover
	# full simultaneous throttle and rudder when they come from two keys.
	if c.down(Controls.FORWARD) or c.down(Controls.BACK):axes.y=signf(axes.y)
	if c.down(Controls.LEFT) or c.down(Controls.RIGHT):axes.x=signf(axes.x)
	if not released:
		if axes.length()<.08:return
		released=true
	dp=c.down(Controls.JUMP)
	var demand:=clampf(axes.y,-1.,1.)
	var helm:=clampf(axes.x,-1.,1.)
	var top:=JETS if c.down(Controls.RUN) else CRUISE
	if towing:top*=.765 if top>CRUISE else .851
	# The reversing buckets override both engines while holding station.
	if dp:demand=0.
	lever=move_toward(lever,demand,dt*(5.45 if dp or lever*demand<0. else 2.7))
	rudder=move_toward(rudder,helm,dt*(4.8 if absf(helm)<.07 else 3.42))
	current=route.flow(p,tm)
	var surge_in:=velocity.dot(forward())
	var through_water:=velocity-current
	var feel:=clampf(absf(surge_in)*.112,0.,1.)
	var rate:=lerpf(.52,.59,feel)-.182*smoothstep(8.,17.,absf(surge_in))
	if towing:rate*=.93
	var desired_turn:=rate*rudder
	if assist and absf(helm)<.08 and surge_in>3.:
		var look:=p+velocity*1.35
		var band:=route.section(look.y)
		var lateral:=clampf((band.y+6.-look.x)*.105,0.,1.)-clampf((look.x-band.z+6.)*.105,0.,1.)
		desired_turn+=lateral*rate*clampf(cos(heading)*2.,-1.,1.)*.82
	turn=lerpf(turn,desired_turn,1.-exp(-dt*lerpf(6.8,4.85,feel)))
	heading=wrapf(heading+turn*dt,-PI,PI)
	var f:=forward()
	var r:=starboard()
	var axial:=f.dot(through_water)
	var side:=r.dot(through_water)
	if dp:
		velocity=velocity.move_toward(Vector2.ZERO,dt*(5.42 if not towing else 4.83))
		brake_heat=move_toward(brake_heat,clampf(absf(surge_in)*.16,0.,1.),dt*4.)
	else:
		brake_heat=move_toward(brake_heat,0.,dt*1.7)
		var target:=lever*(top if lever>0. else 5.18)
		var gain:=.285
		if target*axial<0.:gain=.61
		elif absf(target)>absf(axial):gain=.537
		elif absf(lever)>.2:gain=.41
		var thrust:=clampf((target-axial)*gain,-4.67,3.66)
		axial+=thrust*dt
		axial*=exp(-dt*.35*absf(turn*rudder))
		side*=exp(-dt*lerpf(1.92,3.9,feel))
		velocity=f*axial+r*side+current
	p+=velocity*dt
	if towing:_tow(dt,route,tm,f)
	else:strain=move_toward(strain,0.,dt*1.5)
	# Sequential contact resolution at five hull stations plus the stem.
	# Two iterations prevent a glancing hit from pushing the stern ashore.
	for j in 2:
		var corrections:=0
		for bowl:Vector2 in BOWLS:
			var pt:=p+f*bowl.x
			var rad:float=bowl.y
			var band:=route.section(pt.y)
			if pt.x-rad<band.y or pt.x+rad>band.z:
				var west:bool=pt.x<band.x
				var after:=route.section(pt.y+1.)
				var before:=route.section(pt.y-1.)
				var dx:=after.y-before.y if west else after.z-before.z
				var normal:=Vector2(2.,-dx).normalized()
				if not west:normal=-normal
				var depth:=band.y+rad-pt.x if west else pt.x+rad-band.z
				_bump(normal,depth*absf(normal.x),Vector2.ZERO,"quay")
				corrections+=1
			if pt.y-rad<Chart.ENTRY:
				_bump(NORTH,Chart.ENTRY+rad-pt.y,Vector2.ZERO,"quay")
				corrections+=1
			elif pt.y+rad>route.end+34.:
				_bump(-NORTH,pt.y+rad-route.end-34.,Vector2.ZERO,"quay")
				corrections+=1
			for floe:Chart.Floe in route.buckets.get(floori(pt.y/Chart.STRIP),[]):
				if absf(floe.anchor.y-pt.y)>floe.radius+9.:continue
				var sep:=pt-floe.at(tm)
				var reach:=floe.radius+rad
				if sep.length_squared()>=reach*reach:continue
				_bump(sep.normalized(),reach-sep.length(),floe.velocity(tm),"ice")
				corrections+=1
		if corrections==0:break
	surge=velocity.dot(f)
	var engine:=maxf(absf(lever)*(.99 if top>CRUISE else .76),absf(surge)/JETS)
	rpm=lerpf(rpm,clampf(maxf(engine,brake_heat*.85)+absf(rudder)*.16,0.,1.),1.-exp(-dt*4.6))

func _bump(n:Vector2,depth:float,obstacle:Vector2,kind:String) -> void:
	p+=n*(depth+.006)
	var impact:=maxf(0.,(obstacle-velocity).dot(n))
	if impact>hit and contact<=0.:
		last_struck=kind
		hit=impact
	if impact>.02:
		velocity+=n*impact*1.28
		velocity*=1.-minf(.29,impact*.026)
	scrape=.26

func relative(xy:Vector2) -> Vector2:
	var d:=xy-p
	return Vector2(d.dot(starboard()),-d.dot(forward()))

static func round_side(start:Vector2,goal:Vector2,u:float) -> Vector2:
	# Follow an ellipse outside the rubbing strake while working the line
	# along the deck, even if the catch was originally ahead of the bow.
	var axes:=Vector2(3.51,8.85)
	var a:=start/axes
	var b:=goal/axes
	var angle:=atan2(a.x,a.y)
	var target:=atan2(b.x,b.y)
	var direction:=lerp_angle(angle,target,u)
	var r:=lerpf(maxf(1.,a.length()),maxf(1.,b.length()),u)
	return Vector2(sin(direction),cos(direction))*r*axes

func _tow(dt:float,route:Chart,tm:float,f:Vector2) -> void:
	# The mooring is a separate, buoyant body. It is pulled at its own
	# point on the chart, with slack when running down on the mark.
	if guide_t<2.2:
		guide_t=minf(2.2,guide_t+dt)
		var phase:=smoothstep(.0,2.2,guide_t)
		var xy:=round_side(guide_p,Vector2(0.,11.23),phase)
		tug=p+starboard()*xy.x-f*xy.y
		pull=velocity*.88
		strain=sin(PI*phase)*.49
		return
	var bitt:=p-f*6.35
	var delta:=tug-bitt
	var line:=delta.normalized()
	var extension:=maxf(0.,delta.length()-7.85)
	var stretch:=maxf(0.,line.dot(pull-velocity))
	var drag:=route.flow(tug,tm)-pull
	var load0:=clampf(extension*14.7+stretch*3.9,0.,43.) if extension>0. else 0.
	pull+=(drag*.98-line*load0)*dt
	if not dp:velocity+=line*load0*.017*dt
	tug+=pull*dt
	var s:=route.section(tug.y)
	tug.x=clampf(tug.x,s.y+.91,s.z-.91)
	for ice:Chart.Floe in route.buckets.get(floori(tug.y/Chart.STRIP),[]):
		var gap:=tug-ice.at(tm)
		if gap.length_squared()<pow(ice.radius+.95,2.):
			tug=ice.at(tm)+gap.normalized()*(ice.radius+.95)
			pull=pull.slide(gap.normalized())
	if tug.distance_to(bitt)>10.15:
		tug=bitt+(tug-bitt).normalized()*10.15
		pull=pull.lerp(velocity,.5)
	var collar:=Vector2(3.36,8.28)
	var local:=relative(tug)/collar
	if local.length_squared()<1.:
		if local.length()<.02:local=Vector2(0.,1.)
		local=local.normalized()*collar
		tug=p+starboard()*local.x-f*local.y
		pull=pull.lerp(velocity,.08)
	strain=lerpf(strain,clampf(.035*load0,0.,1.),1.-exp(-dt*4.))

func pack() -> Dictionary:
	return {
		"p":[p.x,p.y],"v":[velocity.x,velocity.y],"flow":[current.x,current.y],
		"heading":heading,"rudder":rudder,"turn":turn,"lever":lever,"rpm":rpm,"surge":surge,
		"brake":dp,"heat":brake_heat,"released":released,"contact":contact,"scrape":scrape,
		"line":[tug.x,tug.y,pull.x,pull.y,strain,guide_t,guide_p.x,guide_p.y]
	}

func unpack(s:Dictionary) -> void:
	p=Vector2(s.p[0],s.p[1])
	velocity=Vector2(s.v[0],s.v[1])
	current=Vector2(s.flow[0],s.flow[1])
	heading=s.heading
	rudder=s.rudder
	turn=s.turn
	lever=s.lever
	rpm=s.rpm
	surge=s.surge
	dp=s.brake
	brake_heat=s.heat
	released=s.released
	contact=s.contact
	scrape=s.scrape
	tug=Vector2(s.line[0],s.line[1])
	pull=Vector2(s.line[2],s.line[3])
	strain=s.line[4]
	guide_t=s.line[5]
	guide_p=Vector2(s.line[6],s.line[7])
	last_p=p
	last_heading=heading
	last_tug=tug

