extends "canvas.gd"
## A camera tethered to the suit. Rendering is live, simulation is suspended.
const Field=preload("res://core/expedition.gd")
const Profile=preload("res://app/profile.gd")
var mission:Field
var file:Profile
var lens:Camera3D
var eye:Camera3D
var optics:CameraAttributesPractical
var anchor:=Transform3D.IDENTITY
var held:={}
var turn:=Vector2.ZERO
var angles:=Vector3.ZERO
var draw_helpers:=true
var thirds:=false
var exp_comp:=.0
var focus:=5.
var depth:=0
var locked:=false
var save_time:=0.
var capturing:=0
var ready_shot:=false
var note:=""
var assist_time:=3.
var zoom:=51.
var stick:=Vector2.ZERO
var pan:=Vector2.ZERO
var assist:=0
var previous_visibility:=true
var requests:=0
var sid:=0
var shot_file:=""
var trigger:=0.
signal leave()

func enter(level:Field,profile:Profile) -> void:
	file=profile
	mission=level
	eye=mission.player.camera
	anchor=eye.global_transform
	previous_visibility=mission.player.model.visible
	mission.player.model.visible=false
	optics=CameraAttributesPractical.new()
	lens=Camera3D.new()
	lens.attributes=optics
	lens.near=.042
	lens.far=eye.far
	mission.add_child(lens)
	lens.current=true
	visible=true
	capturing=0
	ready_shot=false
	save_time=.0
	clear_motion()
	thirds=false
	draw_helpers=true
	reset_frame()
	use_options(file.options)
	assist_time=6.
	assist=0
	queue_redraw()

func clear_motion() -> void:
	held.clear()
	stick=Vector2.ZERO
	pan=Vector2.ZERO
	turn=Vector2.ZERO

func reset_frame() -> void:
	clear_motion()
	exp_comp=.0
	zoom=eye.fov
	turn=Vector2.ZERO
	angles=anchor.basis.get_euler()
	angles.z=0.
	depth=0
	focus=4.
	locked=false
	lens.global_transform=anchor
	update_focus()

func exit() -> void:
	if mission and is_instance_valid(mission):
		mission.player.model.visible=previous_visibility
		eye.current=true
	if is_instance_valid(lens):lens.queue_free()
	lens=null
	mission=null
	eye=null
	optics=null
	clear_motion()
	visible=false
	save_time=0.
	ready_shot=false
	capturing=0

func receive(event:InputEvent) -> void:
	if capturing>0 or ready_shot:return
	if event is InputEventMouseMotion:
		turn+=event.screen_relative
		return
	if event is InputEventMouseButton:
		if not event.pressed:return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(99.,zoom+3.)
			MOUSE_BUTTON_WHEEL_UP:zoom=maxf(15.,zoom-3.)
			MOUSE_BUTTON_LEFT:expose()
			MOUSE_BUTTON_RIGHT:measure()
		return
	if event is InputEventJoypadMotion:
		var v:float=event.axis_value if absf(event.axis_value)>.205 else 0.
		match event.axis:
			JOY_AXIS_LEFT_X:stick.x=v
			JOY_AXIS_LEFT_Y:stick.y=-v
			JOY_AXIS_RIGHT_X:pan.x=v
			JOY_AXIS_RIGHT_Y:pan.y=v
			JOY_AXIS_TRIGGER_LEFT:held[KEY_CTRL]=v>.41
			JOY_AXIS_TRIGGER_RIGHT:held[KEY_SPACE]=v>.41
		return
	var code:=0
	if event is InputEventJoypadButton:
		pad=true
		code={JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_BACK:KEY_TAB,
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_X:KEY_F,JOY_BUTTON_Y:KEY_R,JOY_BUTTON_LEFT_STICK:KEY_G,JOY_BUTTON_RIGHT_STICK:KEY_H,
			JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}.get(event.button_index,0)
	elif event is InputEventKey:
		if event.echo:return
		pad=false
		code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	else:return
	if code==0:return
	held[code]=event.is_pressed()
	if not event.is_pressed():return
	match code:
		KEY_ESCAPE,KEY_F6:leave.emit()
		KEY_R:reset_frame()
		KEY_TAB:draw_helpers=not draw_helpers
		KEY_G:thirds=not thirds
		KEY_H:assist=1-assist
		KEY_ENTER,KEY_KP_ENTER:expose()
		KEY_F:
			depth=(depth+1)%4
			locked=false
			if depth!=0:measure()
			update_focus()

func expose() -> void:
	if capturing!=0 or ready_shot:return
	# No held direction survives the shutter frames that ignore release events.
	clear_motion()
	capturing=4
	save_time=0.
	ready_shot=false
	requests+=1
	queue_redraw()

func measure() -> void:
	var start:=lens.global_position
	var end:=start-lens.global_basis.z*190.
	var ray:=mission.arena.ray(start,end)
	var point:Vector3=ray.get("position",end)
	focus=clampf(start.distance_to(point),.21,190.)
	if depth==0:depth=1
	locked=true
	assist_time=2.9
	update_focus()

func update_focus() -> void:
	var enable:bool=depth>0
	optics.dof_blur_near_enabled=enable
	optics.dof_blur_far_enabled=enable
	optics.dof_blur_amount=[0.,.115,.268,.437][depth]
	optics.dof_blur_far_distance=focus*1.07
	optics.dof_blur_far_transition=maxf(.86,focus*.76)
	optics.dof_blur_near_distance=maxf(.13,focus*.906)
	optics.dof_blur_near_transition=maxf(.24,focus*.64)

func input_axis(a:int,b:int) -> float:return float(held.get(a,false))-float(held.get(b,false))

func advance(dt:float) -> void:
	canvas_time+=dt
	assist_time=maxf(0.,assist_time-dt)
	save_time=maxf(0.,save_time-dt)
	if capturing>0:
		capturing-=1
		if capturing==0:
			ready_shot=true
			RenderingServer.frame_post_draw.connect(_write,CONNECT_ONE_SHOT)
		queue_redraw()
		return
	if ready_shot:return
	var sensitivity:=zoom*.0000305
	var delta:=turn*sensitivity+pan*dt*zoom*.031
	turn=Vector2.ZERO
	angles.y=wrapf(angles.y-delta.x,-PI,PI)
	angles.x=clampf(angles.x-delta.y,-1.564,1.564)
	angles.z=wrapf(angles.z+input_axis(KEY_Q,KEY_E)*dt*.697,-PI,PI)
	zoom=clampf(zoom+input_axis(KEY_DOWN,KEY_UP)*dt*33.,15.,99.)
	var x:=input_axis(KEY_D,KEY_A)+stick.x
	var z:=input_axis(KEY_S,KEY_W)-stick.y
	var alt:=input_axis(KEY_SPACE,KEY_CTRL)
	var b:=Basis.from_euler(angles)
	var vector:Vector3=((b.x*x+b.z*z)+Vector3.UP*alt).limit_length(1.)
	var speed:=4.74 if held.get(KEY_SHIFT,false) else 1.852
	var p:=lens.global_position
	if vector.length_squared()>.001:
		var next:=anchor.origin+(p-anchor.origin+vector*speed*dt).limit_length(6.3)
		var dx:=next-p
		var hit:=mission.arena.ray(p,next+dx.normalized()*.146)
		if hit.is_empty():p=next
	lens.global_transform=Transform3D(b,p)
	lens.fov=zoom
	exp_comp=clampf(exp_comp+input_axis(KEY_RIGHT,KEY_LEFT)*dt*1.019,-3.,3.)
	optics.exposure_multiplier=pow(2.,exp_comp)
	if held.get(KEY_BRACKETLEFT,false) or held.get(KEY_BRACKETRIGHT,false):
		focus=clampf(focus*pow(2.,input_axis(KEY_BRACKETRIGHT,KEY_BRACKETLEFT)*dt),.175,160.)
		update_focus()
	queue_redraw()

func _write() -> void:
	if not visible or not is_inside_tree() or not ready_shot:return
	ready_shot=false
	var frame:=get_viewport().get_texture().get_image()
	if not frame:
		note="相机无法读取当前画面"
	else:
		var time:=Time.get_datetime_string_from_system(false).replace(":","")
		var path:=file.shots.path_join("SL_"+mission.data.id+"_"+time+".png")
		while FileAccess.file_exists(path):
			sid+=1
			path=file.shots.path_join("SL_"+mission.data.id+"_"+time+"_"+str(sid)+".png")
		var res:=frame.save_png(path)
		if res==OK:
			shot_file=path
			note="已保存至 Photos    /    %d × %d"%[frame.get_width(),frame.get_height()]
		else:note="保存失败，请检查 Photos 文件夹是否可写。"
	save_time=3.63

func _draw() -> void:
	if not visible or not mission or capturing>0 or ready_shot:return
	start()
	if save_time>0.:
		alpha=minf(1.,save_time*3.)
		var w:=tw(note,24,MEDIUM)+66.
		rect(960.-w/2.,157.,w,61.,Color("03111eea"))
		label(960.,187.,note,24,PAPER,MEDIUM,1)
		alpha=1.
	if not draw_helpers:return
	if thirds:
		for i in range(1,3):
			var x:=area.position.x+area.size.x*i/3.
			var y:=area.position.y+area.size.y*i/3.
			strip(x,area.position.y,x,area.end.y,Color(PAPER,.36))
			strip(area.position.x,y,area.end.x,y,Color(PAPER,.36))
	if assist_time>0. or depth!=0:corner(917.,510.,86.,60.,11.,Color(accent,.8),1.79)
	var deep:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var row:Array=[]
	if not pad:
		row=[["WASD","移动"],["空格 / Ctrl","升降"],["Q / E","旋转"],["滚轮","变焦"],["← →","曝光"],["F","景深"],["右键","对焦"],["G","构图"],["R","复位"]] if assist==0 else [["Shift","加速"],["[   ]","调焦距离"],["↑ ↓","变焦"],["Tab","隐藏界面"],["Enter","拍摄"],["Esc","返回"]]
	else:row=[["LS","移动"],["RT / LT","升降"],["LB / RB","旋转"],["↑ ↓","变焦"],["← →","曝光"],["X","对焦"],["Y","复位"],["按 LS","构图"]]
	var y:=1016.+minf(109.,origin.y*.65)
	gradient(Rect2(area.position.x,area.end.y-185.-origin.y*.5,size.x,185.+origin.y*.5),Color("02071100"),Color("020711eb"),false)
	gradient(Rect2(area.position.x,area.position.y,size.x,172.+origin.y*.5),Color("020711dc"),Color("02071100"),false)
	var x:=82.
	for r in row:x+=key_hint(x,y,r[0],r[1],PAPER,21)+28.
	if not pad:key_hint(1708.,y,"H","更多",PAPER,20)
	var top:=76.-minf(origin.y*.55,75.)
	label(83.,top,"摄影模式",29,PAPER,MEDIUM,0,-1.,4)
	tracked(272.,top,"FIELD  CAMERA",20,3.72,accent,NARROW)
	label(960.,top,"%02d°   /   %+.1f EV   /   %+.0f°"%[roundi(zoom),exp_comp,rad_to_deg(angles.z)],23,PAPER,MONO,1,-1.,3)
	var aperture:String="全景深" if depth==0 else ["","浅景深","中景深","微距"][depth]+"     %.2f m"%focus
	if not deep:aperture="兼容渲染"
	label(960.,top+39.,aperture,21,GRAY,MEDIUM,1,-1.,3)
	x=1386.
	for h in ([["B","返回"],["View","隐藏"],["A","拍摄"]] if pad else [["Esc","返回"],["Tab","隐藏"],["左键","拍摄"]]):
		x+=key_hint(x,top,h[0],h[1],PAPER,21)+29.
