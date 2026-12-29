extends MultiMeshInstance3D
## Low-allocation catenary or moving lead. One mesh shared by all segments.
var thickness:=.021
var sections:=16
var flex:=.37
var tint:=Color("b9a37a")
var ready_line:=false
var slack:=.5
var last0:=Vector3.INF
var last1:=Vector3.INF
var rope_mat:StandardMaterial3D
var total_length:=0.

func prepare(col:Color,rad:=.025,segments:=22,shadow:=true) -> void:
	thickness=rad
	sections=segments
	tint=col
	rope_mat=StandardMaterial3D.new()
	rope_mat.albedo_color=col
	rope_mat.metallic=.108
	rope_mat.roughness=.692
	var link:=CylinderMesh.new()
	link.height=1.
	link.radial_segments=8
	link.rings=0
	link.top_radius=.978
	link.bottom_radius=1.
	link.material=rope_mat
	link.cap_top=false
	link.cap_bottom=false
	var bundle:=MultiMesh.new()
	bundle.transform_format=MultiMesh.TRANSFORM_3D
	bundle.mesh=link
	bundle.instance_count=segments
	multimesh=bundle
	ready_line=true
	if not shadow:cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func endpoints(a:Vector3,b:Vector3,drop:float,wind:=Vector3.ZERO) -> void:
	if not ready_line:prepare(tint,thickness,sections)
	var delta:=b-a
	var mag:=delta.length()
	visible=mag>.001
	if not visible:return
	if a==last0 and b==last1 and drop==slack and wind==Vector3.ZERO:return
	last0=a
	last1=b
	slack=drop
	position=a
	var last:=Vector3.ZERO
	total_length=0.
	for i in sections:
		var u:=(i+1.)/float(sections)
		var slackness:=u*(1.-u)*4.
		var d:=delta*u+(wind*(.58+.42*u)-Vector3.UP*drop)*slackness
		var step:=d-last
		var unit:=step.normalized()
		var w:=Vector3.UP if absf(unit.y)<.97 else Vector3.RIGHT
		var side:=unit.cross(w).normalized()
		var basis3:=Basis(side,unit,side.cross(unit))
		var l:=step.length()
		var size:=Vector3(thickness,l+thickness*.23,thickness)
		multimesh.set_instance_transform(i,Transform3D(basis3.scaled_local(size),last.lerp(d,.5)))
		last=d
		total_length+=l
