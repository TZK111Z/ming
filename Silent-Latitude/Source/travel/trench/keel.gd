extends RefCounted
## Swept H42 hull proxy shared by interactive play and deterministic QA.
## Three overlapping sections cover the skids, pressure hull and bumper.
const Chart=preload("res://travel/trench/chart.gd")
const U=Vector3.UP
const F=Vector3.BACK
const PROXIES:=[Vector3(-.301,.472,.571),Vector3(.327,.46,.587),Vector3(.823,.392,.359)]
const EDGE:=2.1
var chart:Chart
var hull:=Vector3.ZERO
var velocity:=Vector3.ZERO
var thrust:=Vector3.ZERO
var helm:=.0
var yaw:=.0
var pitch:=-.177
var water:=Vector3.ZERO
var impact:=.0
var danger:=.0
var wake:=.0
var strain:=.0
var pull:=.0
var hazard:=""
var floor_m:=.0
var surface_m:=.0
var deploy_limit:=.0
var lead_point:=Vector3.ZERO
var tongue:=.0
var lead_extension:=.0
var last_normal:=Vector3.ZERO
var tether_remaining:=.0
var brake:=.0
var before:=Vector3.ZERO
var before_yaw:=.0
var before_pitch:=.0

func reset(base:Vector3,direction:float,look:float=-.177)->void:
	hull=base
	yaw=direction
	pitch=look
	velocity=Vector3.ZERO
	helm=.0
	thrust=Vector3.ZERO
	impact=.0
	danger=.0
	wake=.0
	pull=.0
	strain=.0
	hazard=""
	brake=.0
	read_elevation()
	snapshot()

func read_elevation()->void:
	floor_m=hull.y-chart.bed(hull.x,hull.z)
	surface_m=chart.surface(hull.x,hull.z,true)-hull.y
	lead_extension=hull.distance_to(lead_point) if deploy_limit>.001 else .0
	tether_remaining=maxf(.0,deploy_limit-lead_extension)

func snapshot()->void:
	before=hull
	before_yaw=yaw
	before_pitch=pitch

func yaw_basis()->Basis:
	return Basis(U,yaw)

func pose(alpha:float)->Transform3D:
	return Transform3D(Basis(U,lerp_angle(before_yaw,yaw,alpha)),before.lerp(hull,alpha))

func heading_error(point:Vector3)->float:
	var delta:=point-hull
	return wrapf(atan2(delta.x,delta.z)-yaw,-PI,PI)

func sample(dt:float,stamp:float,difficulty:int)->void:
	snapshot()
	tongue=maxf(.0,tongue-dt)
	brake=maxf(.0,brake-dt)
	water=chart.drift(hull,stamp)*[.65,1.,1.18][difficulty]
	impact=.0
	danger=.0
	hazard=""
	strain=.0
	pull=.0
	last_normal=Vector3.ZERO
	wake=move_toward(wake,.0,dt*.35)

func steer(dt:float,raw:Vector3,look:Vector2,boost:bool,fine:bool,carrying:bool,level:int,stamp:float)->void:
	var rotation:=look*float(.61 if fine else 1.)
	yaw=wrapf(yaw-rotation.x,-PI,PI)
	pitch=clampf(pitch+rotation.y,-1.19,1.02)
	helm=lerpf(helm,clampf(-rotation.x/dt,-1.,1.),1.-exp(-11.*dt))
	var gain:=1.-exp(-6.26*dt)
	thrust=thrust.lerp(raw,gain)
	var forward:=2.13 if boost else 1.78
	var cmd:=raw*Vector3(1.294 if boost else 1.141,1.27 if boost else 1.04,forward if raw.z>=.0 else 1.341)
	cmd=cmd.limit_length(forward)
	if carrying:cmd*=.961
	if fine:cmd*=.582
	var drive:float=clampf(raw.length(),.0,1.)
	var drift:float=lerpf(.11 if level<5 else .0,1.,drive)
	var target:=yaw_basis()*cmd+water*drift
	var response:=6.28 if raw.is_zero_approx() else 3.85
	if brake>.0:response=7.9
	velocity=velocity.lerp(target,1.-exp(-dt*response))
	velocity=velocity.limit_length(2.38)
	var tentative:=hull+velocity*dt
	if deploy_limit>.001:
		var arm:=tentative-lead_point
		var dist:=arm.length()
		strain=smoothstep(deploy_limit-7.5,deploy_limit-.3,dist)
		if dist>deploy_limit:
			var normal:=arm/dist
			pull=maxf(.0,velocity.dot(normal))
			velocity-=normal*(pull+.241)
			tentative=lead_point+normal*(deploy_limit-.015)
			hazard="电缆已拉直"
			danger=.61
	hull=tentative
	var f:=yaw_basis().z
	_collide(f,level)
	_live(stamp,level)
	read_elevation()
	if floor_m<1.52 and thrust.length_squared()>.437:
		wake=maxf(wake,clampf((1.52-floor_m)*.674*velocity.length()*.638,.0,1.))

func _wall(normal:Vector3,into:float,scale:float)->void:
	if into<=.0:return
	hull+=normal*minf(.151,into+.00034)
	var speed:float=-velocity.dot(normal)
	if speed<=.0:return
	velocity+=normal*speed*1.036
	if speed*scale>impact:
		impact=speed*scale
		last_normal=normal

static func _nearest(delta:Vector3,half_size:Vector3)->Vector3:
	return delta-delta.clamp(-half_size,half_size)

func _push(center:Vector3,radius:float,kind:int,o:Array)->void:
	var p:Vector3=o[1]
	var extent:Vector3=o[2]
	var basis:Basis=o[3]
	var d:Vector3=basis.transposed()*(center-p)
	var k:float=o[5]
	match kind:
		Chart.ELLIPSOID:
			var extended:=extent+Vector3.ONE*radius
			var gap:=d/extended
			if gap.length_squared()>=1.:return
			var n:=gap/extended
			if n.length_squared()>.0000001:_wall(basis*n.normalized(),(1.-gap.length())*minf(extended.x,minf(extended.y,extended.z)),k)
		Chart.BOX:
			var separation:=_nearest(d,extent)
			if separation.length_squared()>=radius*radius:return
			var n:=separation.normalized()
			if n.is_zero_approx():n=Vector3.FORWARD
			_wall(basis*n,radius-separation.length(),k)
		Chart.TUBE:
			var horizontal:=Vector3(d.x,.0,d.z)
			var axis:=horizontal.normalized()
			var fitted:=axis*minf(horizontal.length(),extent.x)+U*clampf(d.y,-extent.y,extent.y)
			var rest:=d-fitted
			if rest.length_squared()<radius*radius:
				_wall(basis*(rest.normalized() if rest.length_squared()>.00001 else axis),radius-rest.length(),k)
		Chart.HOLE:
			# Annular steel. A hull aligned with the opening passes through
			# even below the nominal floor level at a broken hull seam.
			var plane:=Vector3(d.x,d.y,.0)
			var radial:=plane.length()
			if radial<extent.y-radius or radial>extent.x+radius:return
			var rim:=plane.normalized()*clampf(radial,extent.y,extent.x)+F*clampf(d.z,-extent.z,extent.z)
			var off:=d-rim
			if off.length_squared()>=radius*radius:return
			if off.length_squared()>.0000001:_wall(basis*off.normalized(),radius-off.length(),k)
			else:_wall(-F if d.z<.0 else F,radius,k)

func _limit(p:Vector3)->void:
	var low:=chart.bed(p.x,p.z)
	if p.y<low+.083:
		var n:=chart.floor_normal(p.x,p.z)
		if n.y<.242:n=U
		_wall(n,(low+.083-p.y)*n.y,.71)
	var roof:=chart.surface(p.x,p.z,true)
	if p.y>roof-1.136:
		_wall(-U,p.y+1.136-roof,.785 if chart.ceiling_ice else .0)
		if not chart.ceiling_ice:hazard="已达工作深度上限"

func _collide(f:Vector3,level:int)->void:
	var xmin:=float(Chart.X_MIN)+EDGE
	var zmin:=float(Chart.Z_MIN)+EDGE
	var zmax:=float(chart.z_end)-EDGE
	if hull.x<xmin or hull.x>-xmin or hull.z<zmin or hull.z>zmax:
		var limited:=Vector3(clampf(hull.x,xmin,-xmin),hull.y,clampf(hull.z,zmin,zmax))
		_wall(hull.direction_to(limited),limited.distance_to(hull),.0)
		hazard="已到脐缆边界"
		danger=.47
	for offset:float in [-.557,.736]:_limit(hull+f*offset)
	var group:Array=chart.bins.get(floori(hull.z*.125),[])
	for o:Array in group:
		if o[4]>=0 and level>int(o[4]):continue
		var p:Vector3=o[1]
		var delta:=hull-p
		var r:Vector3=o[2]
		var span:=r.x+r.z+1.42
		if absf(delta.x)>span or absf(delta.z)>span or absf(delta.y)>maxf(r.x,r.y)+2.:continue
		for item:Vector3 in PROXIES:_push(hull+U*item.y+f*item.x,item.z,o[0],o)

func _live(stamp:float,level:int)->void:
	var h:=hull+Chart.EYE
	for item:Array in chart.vents:
		var origin:Vector3=item[0]
		if h.y<origin.y-.35 or h.y>origin.y+8.:continue
		var shaft:Vector3=origin+U*(h.y-origin.y)+Vector3(.132,.0,.05)*(h.y-origin.y)
		var dist:=h.distance_squared_to(shaft)
		if dist>3.14*3.14:continue
		var plume:float=1.-smoothstep(.26,3.14*3.14,dist)
		if plume>danger:
			danger=plume
			hazard="热液喷流"
			if plume>.71:wake=maxf(wake,.77)
	for item:Array in chart.drills:
		var axis:Vector3=item[0]
		var nearest:=axis+U*clampf(h.y-axis.y,-8.5,.39)
		var n:=nearest.direction_to(h)
		var radius:=h.distance_to(nearest)
		if radius>5.2:continue
		var running:bool=item[2]<0 or level<=int(item[2])
		if running and radius<4.58:
			danger=maxf(danger,1.-smoothstep(1.94,4.58,radius))
			hazard="旋转钻具"
		if radius<2.09:
			_wall(n,2.09-radius,1.26)
			if running:
				impact=maxf(impact,3.991)
				velocity+=n*.47
	for item:Array in chart.overhead:
		var anchor:=Chart.hook_location(item,stamp,level)
		if absf(anchor.z-h.z)>3.9:continue
		var target:=anchor+U*clampf(h.y-anchor.y,-1.07,14.)
		var normal:=target.direction_to(h)
		var d:=h.distance_to(target)
		var outer:=1.19 if h.y<anchor.y+.35 else .77
		if d<2.7:
			hazard="摆动吊钩"
			danger=maxf(danger,1.-smoothstep(outer,2.7,d))
		if d<outer:
			_wall(normal,outer-d,1.112)
			if outer>1.:
				impact=maxf(impact,2.834)
				velocity+=normal*.272


