extends RefCounted
const Profile=preload("res://app/profile.gd")
var window:Window
var unattended:=false
var headless:=false
var forward:=false
var camera_cap:=false
var prior:={}
var last_mode:=-1
var last_resolution:=-1
var pointer_visible:=true
var active:=true
var applied_rate:=120
var tally:=0
var fixed_rate:=false

func setup(root:Window,isolated:=false) -> void:
	window=root
	headless=DisplayServer.get_name()=="headless"
	unattended=isolated or headless
	forward=RenderingServer.get_current_rendering_method()=="forward_plus"
	fixed_rate=unattended and ("--fixed-fps" in OS.get_cmdline_args() or "--disable-vsync" in OS.get_cmdline_args())
	if not unattended:
		window.title="沉默纬线      SILENT LATITUDE"
		window.min_size=Vector2i(912,513)
		window.wrap_controls=false
		window.unfocusable=false
	elif not headless:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)

func pointer(visible:bool) -> void:
	pointer_visible=visible
	if unattended:return
	var mode:=Input.MOUSE_MODE_VISIBLE if pointer_visible or not active else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode!=mode:Input.mouse_mode=mode

func focus(yes:bool) -> void:
	active=yes
	pointer(pointer_visible)
	if not unattended:Engine.max_fps=applied_rate if active else 23

func render_setup(options:Dictionary,key:="initial") -> void:
	if headless:return
	var first:=prior.is_empty()
	if first or key in ["initial","window","display","screen","all"]:
		geometry(options)
	if first or key in ["cap","vsync","initial","all"]:
		applied_rate=Profile.RATES[int(options.cap)]
		if not fixed_rate:
			Engine.max_fps=applied_rate
			if not unattended:DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if options.vsync else DisplayServer.VSYNC_DISABLED)
	if first or key in ["quality","taa","scale","initial","all"]:
		var scale_value:=float(options.scale)*.01
		var taa:bool=forward and options.taa
		if forward:
			window.scaling_3d_scale=scale_value
			window.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
			if scale_value<.972 and options.quality>0:
				window.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR
				window.fsr_sharpness=.61
			window.use_taa=taa
		window.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if taa else Viewport.SCREEN_SPACE_AA_FXAA
		window.mesh_lod_threshold=[2.36,1.54,1.,.684][options.quality]
		window.msaa_3d=Viewport.MSAA_DISABLED
		window.texture_mipmap_bias=-.19 if taa else -.04
		var index:=clampi(options.quality,0,3)
		window.positional_shadow_atlas_size=[1024,2048,4096,4096][index]
		if forward:
			RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096,4096][index],true)
			RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD,RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_HIGH][index])
			RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD,RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][index])
	prior=options.duplicate(true)
	tally+=1

func geometry(options:Dictionary) -> void:
	if unattended:return
	var display:int=options.display
	var res:int=options.window
	if last_mode==display and last_resolution==res:return
	if display!=0:
		if window.mode!=Window.MODE_FULLSCREEN:window.mode=Window.MODE_FULLSCREEN
	else:
		var was_windowed:=window.mode==Window.MODE_WINDOWED
		var screen:=window.current_screen
		var layout:=DisplayServer.screen_get_usable_rect(screen)
		var center:=window.position+window.size/2 if was_windowed and last_mode>=0 else layout.get_center()
		if not was_windowed:window.mode=Window.MODE_WINDOWED
		var target:=Vector2(Profile.RESOLUTIONS[res])
		var available:=Vector2(layout.size)-Vector2(42,82)
		var k:=minf(1.,minf(available.x/target.x,available.y/target.y))
		window.size=Vector2i((target*k).round())
		var origin:=center-window.size/2
		var p0:=layout.position+Vector2i(4,36)
		var p1:=layout.end-window.size-Vector2i(4,8)
		window.position=Vector2i(clampi(origin.x,p0.x,maxi(p0.x,p1.x)),clampi(origin.y,p0.y,maxi(p0.y,p1.y)))
	last_mode=display
	last_resolution=res
