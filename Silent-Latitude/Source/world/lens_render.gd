extends Node3D
## A visible trace stays locked to the solved geometrical path. Only the width of
## the haze faces the camera. Lens bodies and actuators are Blender assemblies.
const G=preload("ef4.gd")
const BEAM=preload("res://fx/lens_light.gdshader")
const ICE:=Color("46ecff")
const LIVE:=Color("62f3b7")
const RED:=Color("ff8947")
const PALE:=Color("d9f8f7")
var faces:Array[Node3D]=[]
var lamps:Array[OmniLight3D]=[]
var hits:Array[MeshInstance3D]=[]
var markers:Array[Label3D]=[]
var lines:Array=[]
var lit:Array[bool]=[]
var glow:Array[StandardMaterial3D]=[]
var low:=false
var reduced:=false
var strength:=1.
var angle:=.0

func build(run,block:Dictionary)->void:
	var graph:G=block.graph
	var ball:=SphereMesh.new()
	ball.height=.093
	ball.radius=.0465
	ball.radial_segments=10
	ball.rings=5
	var quad:=QuadMesh.new()
	quad.size=Vector2(.34,1.)
	for i in graph.points.size():
		var ptr:Dictionary=graph.points[i]
		var p:Vector3=ptr.p
		var face:Node3D
		if ptr.kind=="rotor":
			face=run.depot.dynamic("foundry/optic_blade",self)
			face.position=p-Vector3.UP*G.DECK
			var tag:=Label3D.new()
			tag.font=run.station.digits
			tag.font_size=64
			tag.outline_size=9
			tag.outline_modulate=Color("041214")
			tag.modulate=PALE
			tag.text=ptr.number
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.fixed_size=false
			tag.pixel_size=.0048
			tag.position=p+Vector3.UP*.711
			add_child(tag)
			markers.append(tag)
		faces.append(face)
		var lamp:=OmniLight3D.new()
		lamp.position=p+Vector3.UP*.29
		if ptr.kind!="rotor":lamp.position+=G.SIDES[ptr.dir]*1.147
		lamp.omni_range=3.47
		lamp.omni_attenuation=1.122
		lamp.shadow_enabled=false
		lamp.light_specular=.62
		lamp.light_energy=.0
		lamp.visible=false
		add_child(lamp)
		lamps.append(lamp)
		lit.append(false)
		var bead:=MeshInstance3D.new()
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled=true
		material.emission_energy_multiplier=3.
		material.albedo_color=ICE
		material.emission=ICE
		bead.material_override=material
		bead.mesh=ball
		bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bead.position=p
		if ptr.kind!="rotor":bead.position+=G.SIDES[ptr.dir]*(.781 if i==0 else .452)
		glow.append(material)
		add_child(bead)
		hits.append(bead)
	# A second passage across a blade is possible before it returns to source.
	for i in 2*graph.n+3:
		var segment:=MeshInstance3D.new()
		var mat:=ShaderMaterial.new()
		mat.shader=BEAM
		segment.mesh=quad
		segment.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		segment.material_override=mat
		segment.visible=false
		add_child(segment)
		lines.append([segment,mat])

func pose(run,b:Dictionary,on:bool,complete:bool,alpha:float,progress:float)->void:
	var graph:G=b.graph
	var q:Dictionary=b.q
	var p:Vector3=run.player.camera.global_position
	var seconds:float=run.sector_seconds
	low=run.station.detail<2
	reduced=run.player.reduced or run.player.quiet_flash
	var scale0:=.67 if reduced else 1.
	var tint:Color=LIVE if complete else ICE
	var spotlight:float=.43 if complete else 1.
	lit.fill(false)
	lit[0]=on
	for i in graph.n:
		var index:=i+1
		var d:=float(q.blades[i])
		if q.index==index:d-=1.-progress
		faces[index].rotation.y=-d*PI*.25
		markers[i].visible=false
	var offset:=.0
	var n:=0
	if on:
		for row in b.spans:
			if n>=lines.size():break
			var gap:Vector3=row.b-row.a
			var h:=gap.length()
			if h<.004:continue
			var y:=gap/h
			var z:Vector3=(p-row.a).slide(y)
			if z.length_squared()<.001:z=Vector3.UP
			z=z.normalized()
			var x:=y.cross(z).normalized()
			var pair:Array=lines[n]
			var node:MeshInstance3D=pair[0]
			node.transform=Transform3D(Basis(x,y*h,z),(row.a+row.b)*.5)
			var mat:ShaderMaterial=pair[1]
			mat.set_shader_parameter("extent",h)
			mat.set_shader_parameter("prefix",offset)
			mat.set_shader_parameter("flow",seconds*(.49 if reduced else 1.331))
			mat.set_shader_parameter("beam",tint if not b.trail.loop else RED)
			mat.set_shader_parameter("gain",spotlight*scale0)
			node.visible=true
			offset+=h
			if row.to>0:lit[row.to]=true
			n+=1
	for i in range(n,lines.size()):lines[i][0].visible=false
	for j in graph.points.size():
		var ptr:Dictionary=graph.points[j]
		var p0:Vector3=ptr.p
		var distance:=p.distance_to(p0)
		var hit:bool=lit[j]
		var color0:=tint if hit else Color("43758a")
		if j>graph.n:
			if int(q.links)&(1<<(j-graph.n-1)):
				hit=true
				color0=LIVE
			elif not hit:color0=RED
		elif j>0:
			var tag:=markers[j-1]
			tag.visible=on and not complete and (distance<5.8 or run.marked_for>.0 and distance<34.)
			if tag.visible:
				tag.modulate=Color("ffcb83") if b.remind==j and run.marked_for>.0 else PALE
				tag.pixel_size=clampf(distance*.00051,.0024,.0068)
		var mark:=hits[j]
		mark.visible=hit and on
		if mark.visible:
			glow[j].emission=color0
			glow[j].albedo_color=color0
		var lamp:=lamps[j]
		lamp.visible=on and distance<=(13. if low else 27.)
		if lamp.visible:
			lamp.light_color=color0
			lamp.light_energy=(1.062 if hit else .214)*spotlight*scale0
