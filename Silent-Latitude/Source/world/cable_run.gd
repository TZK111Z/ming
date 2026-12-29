extends Node3D
## Armoured cable. The motor keeps the secured spans taut and pays out only
## the free part of the line. Render rate never controls payout or station state.
const UNIT:=.407
const CAPACITY:=140.
const STEP:=.361
const FLOOR:=.064
const OUTLET:=Vector3(.777,1.531,0)
const ROLLER:=Vector3(0.,1.322,0.)
const MAX_PIECES:=731
const RUBBER:= """
shader_type spatial;
render_mode cull_back;
uniform bool live = false;
varying float s;
varying float angle;
void vertex(){
	s = INSTANCE_CUSTOM.x + (1.0 - UV.y) * INSTANCE_CUSTOM.y;
	angle = UV.x;
}
void fragment(){
	float twill = cos(6.283185*(angle*7.0 + s*5.1));
	float tracer = smoothstep(0.85,0.99,cos(6.283185*(angle*2.0 + s*0.528)));
	float bands = step(0.918,fract(s*.534));
	vec3 jacket = vec3(.088,.093,.096) * (.937 + .051*twill);
	float inside = max(tracer,bands);
	ALBEDO=mix(jacket,vec3(.932,.352,.057),inside);
	METALLIC=.176;
	ROUGHNESS=.653-.118*inside;
	if(live){
		float wave = smoothstep(.692,.955,cos(6.283185*(s*.103-TIME*1.4)));
		EMISSION = vec3(.094,.741,.588)*bands*(.68+1.54*wave);
	}
}
"""
var carry:=false
var control:Dictionary
var count:=0
var meters:=.0
var length_fixed:=.0
var anchor:=Vector3.ZERO
var last_body:=Vector3(1.0e6,0,0)
var guides:=PackedVector3Array()
var outlets:=PackedVector3Array()
var strung:=PackedVector3Array()
var bends:=PackedVector3Array()
var rendered:=PackedVector3Array()
var time_left:=.0
var mesh:MultiMesh
var rubber:ShaderMaterial
var holder:MultiMeshInstance3D
var tally:=0
var on:=false
var dirty:=true
var last_count:=-1
var angle:=.0
var visual:=false
var blocked:=false
var stalled:=false
var draw_p:=Vector3(1e6,1e6,1e6)
var hem:=Vector3.ZERO

func install(m)->void:
	control=m.data.encounters.reel
	visual=m.visual
	for i in control.points.size():
		var a=m.devices[control.points[i]]
		guides.append(a.transform*(OUTLET if i==0 else ROLLER))
		outlets.append(a.transform.basis.x.normalized())
	if visual:
		var section:=CylinderMesh.new()
		section.top_radius=.027
		section.bottom_radius=.027
		section.height=1.
		section.radial_segments=12
		section.rings=0
		rubber=ShaderMaterial.new()
		rubber.shader=Shader.new()
		rubber.shader.code=RUBBER
		section.material=rubber
		mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_custom_data=true
		mesh.instance_count=MAX_PIECES
		mesh.visible_instance_count=0
		mesh.mesh=section
		holder=MultiMeshInstance3D.new()
		holder.multimesh=mesh
		add_child(holder)
	tick(m,0.)
	angle=-meters/UNIT
	if visual:draw_wire(m,.0)

func _bend(line:PackedVector3Array,b:Vector3,secure:bool)->float:
	# A slack span settles onto the snow. Keep the two endpoints anchored.
	if line.is_empty():line.append(b);return .0
	var a:Vector3=line[-1]
	var shift:=b-a
	var flat:=Vector2(shift.x,shift.z).length()
	var total:=.0
	var sag:=minf(.886,flat*flat*.001122) if secure else minf(8.391,.318*flat)
	var pieces:=maxi(1,ceili(sqrt(flat*flat+pow(absf(shift.y)+4.*sag,2.))/STEP))
	for i in range(1,pieces+1):
		var u:=float(i)/pieces
		var q:=a.lerp(b,u)
		q.y=maxf(FLOOR,q.y-sag*4.*u*(1.-u))
		total+=line[-1].distance_to(q)
		line.append(q)
	return total

func _secure(m)->void:
	strung.clear()
	bends.clear()
	length_fixed=0.
	if count<=0:return
	var wheel=m.devices[control.points[0]]
	strung.append(wheel.transform*Vector3(0.,1.537,.0))
	for j in count:
		if j:
			var u:=guides[j]-outlets[j]*.37
			length_fixed+=_bend(strung,u,true)
		length_fixed+=_bend(strung,guides[j],true)
		length_fixed+=_bend(strung,guides[j]+outlets[j]*(.797 if j==0 else .377),true)
	if count==guides.size() and control.has("terminal"):
		length_fixed+=_bend(strung,control.terminal,true)
	anchor=strung[-1]

func _clear(m,a:Vector3,b:Vector3)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/.207))
	for i in range(1,n):
		var p:=a.lerp(b,float(i)/n)
		var c:Vector2i=Vector2i(roundi(p.x*.25),roundi(p.z*.25))
		if not m.data.cells.has(c) or not m.data.cells[c].get("windpack",false):return false
		if not m.network.valid_spot(p,.119):return false
	return true

func _route(m,a:Vector3,b:Vector3)->void:
	bends.clear()
	blocked=false
	if _clear(m,a,b):return
	# Find a route around the corner; remove every unnecessary bend under tension.
	var route:PackedVector3Array=m.network.route(a,b,false)
	var prev:=a
	var k:=0
	while k<route.size():
		if _clear(m,prev,b):return
		var next:=-1
		for j in range(route.size()-1,k-1,-1):
			if _clear(m,prev,route[j]):
				next=j
				break
		if next==-1 or bends.size()>18:break
		var bend:=route[next]+Vector3.UP*FLOOR
		bends.append(bend)
		prev=bend
		k=next+1
	if not _clear(m,prev,b):blocked=true

func tick(m,dt:float)->void:
	count=0
	for tag in control.points:
		if not m.flags.get(tag,false):break
		count+=1
	carry=count>0 and count<guides.size()
	var powered:bool=m.flags.get(control.power,false)
	if on!=powered or dt==.0:
		on=powered
		if rubber:rubber.set_shader_parameter("live",on)
	if count!=last_count:
		last_count=count
		_secure(m)
		meters=length_fixed
		rendered=strung.duplicate()
		blocked=false
		stalled=false
		hem=anchor
		dirty=true
		time_left=.0
		last_body=Vector3(1.0e6,0,0)
	if not carry:return
	var f:=Basis(Vector3.UP,m.player.yaw)
	var here:Vector3=m.player.position
	if absf(here.y)<.065:here.y=.012
	var belt:=here+Vector3.UP*(.62 if m.player.crouch else .956)+f*Vector3(-.206,0.,.15)
	time_left-=dt
	if dt==.0 or (time_left<=0. and last_body.distance_squared_to(here)>.072):
		_route(m,anchor,belt)
		time_left=.136
		last_body=here
		dirty=true
	rendered=strung.duplicate()
	var target:=length_fixed
	for via in bends:
		target+=_bend(rendered,via,false)
		if target>=CAPACITY:break
	if not blocked and target<CAPACITY:target+=_bend(rendered,belt,false)
	var held:=blocked or target>CAPACITY
	if held and not stalled and dt>.0:
		m._push(["hint","已到线盘限位  ·  返回导轮一侧可继续放线"])
	if stalled and not held and dt>.0:m._push(["hint","卷盘恢复放线"])
	stalled=held
	if target>CAPACITY:
		var over:=target-CAPACITY
		while rendered.size()>strung.size():
			var j:=rendered.size()-1
			var interval:=rendered[j].distance_to(rendered[j-1])
			if interval>over:
				rendered[j]=rendered[j].move_toward(rendered[j-1],over)
				break
			over-=interval
			rendered.resize(j)
		target=CAPACITY
	hem=rendered[-1]
	meters=target
func draw_wire(m,dt:float)->void:
	if not mesh:return
	var wheel=m.devices[control.points[0]].moving
	if not wheel:return
	if count==0:
		mesh.visible_instance_count=0
		wheel.rotation.z=.0
		return
	var target:float=-meters/UNIT
	angle=move_toward(angle,target,maxf(29.,absf(angle-target)*9.)*dt) if dt>.0 else target
	wheel.rotation.z=angle
	if not dirty and (not carry or hem.distance_squared_to(draw_p)<.000034):return
	draw_p=hem
	dirty=false
	var take:=0
	var length:=.0
	for i in range(1,rendered.size()):
		var a:=rendered[i-1]
		var b:=rendered[i]
		var d:=b-a
		var l:=d.length()
		if l<.0001:continue
		var up:=d/l
		var right:=Vector3.UP.cross(up)
		if right.length_squared()<.002:right=Vector3.BACK.cross(up)
		right=right.normalized()
		var frame:=Basis(right,up*(l+.0032),right.cross(up))
		mesh.set_instance_transform(take,Transform3D(frame,(a+b)*.5))
		mesh.set_instance_custom_data(take,Color(length,l,0.,0.))
		length+=l
		take+=1
		if take>=MAX_PIECES:break
	mesh.visible_instance_count=take
	tally=take
