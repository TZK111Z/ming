extends Node
## The mix follows the listener rather than a particular level. Each bank has
## a hard voice count. No game event or subtitle ever depends on an audio driver.
const Tracks=preload("res://story/tracks.gd")
const KEYS:=["master","score","voice","foley","wind","hull","controls"]
const LABEL:=["SL Master","SL Music","SL Dialogue","SL Effects","SL Environment","SL Space","SL Interface"]
const FIELD:="res://assets/audio/field/"
const SILENCE:=-78.
var emitters:Array[AudioStreamPlayer3D]=[]
var dry:Array[AudioStreamPlayer]=[]
var vox:AudioStreamPlayer
var ghost:AudioStreamPlayer
var cache:Dictionary={}
var beds:Dictionary={}
var music:Array[AudioStreamPlayer]=[]
var gains:=[0.,0.]
var music_deck:=1
var needle:=""
var gap:=0.
var cue_clock:=0.
var transport_running:=false
var effect:AudioEffectReverb
var filter:AudioEffectLowPassFilter
var comp:AudioEffectCompressor
var freqs:=[]
var opts:Dictionary
var source:Dictionary={}
var pending:Array[String]=[]
var now:=""
var user_repeat:=false
var elapsed:=0.
var remain:=0.
var held:=false
var browsing:=false
var archive:=""
var rewind:=0.
var preview:Dictionary={}
var refresh:=0.
var duck:=0.
var running_mix:=0.
var shelter:=0.
var flood:=0.
var ui_lock:=0.
var boost:=0.
var flinch:=0.
var step_id:=0
var take:=0
var serial:=0
var button:=0
var rng:=RandomNumberGenerator.new()
var delayed:Array=[]
var counter:={}
var lastboot:=-1
var timer:=0.
signal began(key:String, data:Dictionary)

## Motor audio follows actual throttle and resistance with mass-dependent
## drivetrain lag. Navigation keeps the VO channel clear for the local crew.
var traction:=""
var bearing:=0.
var torque:=0.
var strain:=0.
var speed_pitch:=0.
var active_mix:=.0
var sustain:=.0
var heel:=0.
var clocking:=.0
var crank:=false

func stage_motor(kind:String,new_trip:bool)->void:
	traction=kind
	crank=new_trip and kind=="driving"
	active_mix=.0
	heel=0.
	clocking=.0
	bearing=.0
	torque=.0
	speed_pitch=.0
	strain=.0
	sustain=.0
	for key in ["clutch","piston","chassis"]:
		if not beds.has(key):
			var layer:=_node(4 if kind=="ocean" else 3)
			layer.stream=_stream(key,true)
			beds[key]=layer
		var channel:AudioStreamPlayer=beds[key]
		channel.bus=LABEL[4 if kind=="ocean" else 3]
		channel.volume_db=SILENCE
		channel.play()

func end_motor()->void:
	traction=""
	for key in ["clutch","piston","chassis"]:
		if beds.has(key):beds[key].stop()

func motor(dt:float,s:Dictionary,rolling:float,pilot:bool)->void:
	if traction.is_empty():return
	var open_sea:=traction=="sea"
	var deep:=traction=="ocean"
	if pilot:
		active_mix=move_toward(active_mix,1.,dt*1.26)
		if crank:
			play("ignition",-6.4,.939)
			crank=false
		var drive:float=s.get("drive",0.)
		sustain=move_toward(sustain,drive,dt*2.7)
		velocity_grip(dt,rolling,open_sea,deep)
		torque=lerpf(torque,sustain,1.-exp(-dt*(3.8 if open_sea else 6.1)))
		bearing=lerpf(bearing,float(s.get("rush",0.)),1.-exp(-dt*3.2))
		strain=lerpf(strain,float(s.get("strain",0.)),1.-exp(-dt*4.78))
		if speed_pitch>.08:
			clocking+=dt*(.1+.82*speed_pitch)
			if clocking>=heel:
				heel=clocking+rng.randf_range(1.3,4.4)
				if open_sea and bearing>.5:play("spray",-22.+9.*bearing,_pitch(.92))
				elif deep and strain>.33:play("creak",-20.+9.*strain,_pitch(.47))
				elif not open_sea and not deep:play("hinge",-27.+12.*strain,_pitch(.68))
	else:active_mix=move_toward(active_mix,0.,dt*3.32)
	var idle:AudioStreamPlayer=beds.clutch
	var burn:AudioStreamPlayer=beds.piston
	var rub:AudioStreamPlayer=beds.chassis
	var base:float=linear_to_db(maxf(.0001,active_mix))-.7*running_mix-5.5*duck
	var load0:=clampf(.66*torque+.35*speed_pitch+.19*strain,.0,1.)
	if open_sea:
		idle.volume_db=maxf(SILENCE,base-11.-8.*torque)
		burn.volume_db=maxf(SILENCE,base-24.+16.5*sqrt(load0))
		rub.volume_db=maxf(SILENCE,base-26.+12.*bearing)
		idle.pitch_scale=.755+.138*load0
		burn.pitch_scale=.75+.633*load0
		rub.pitch_scale=.752+.331*bearing
	elif deep:
		idle.volume_db=maxf(SILENCE,base-19.-6.*torque)
		burn.volume_db=maxf(SILENCE,base-28.+17.*sqrt(load0))
		rub.volume_db=maxf(SILENCE,base-21.+9.*strain+4.*bearing)
		idle.pitch_scale=.807+.165*torque
		burn.pitch_scale=1.124+.953*load0
		rub.pitch_scale=.59+.37*strain+.34*torque
	else:
		var gear:=clampf(speed_pitch*3.746,.0,4.)
		var shift:float=gear-floorf(gear)
		var rev:float=smoothstep(.0,.23,gear)*(smoothstep(0.,.74,shift)-smoothstep(.845,1.,shift))
		var engine:=.55*load0+.265*rev+.185*speed_pitch
		idle.volume_db=maxf(SILENCE,base-6.1-8.8*speed_pitch)
		burn.volume_db=maxf(SILENCE,base-24.+18.4*sqrt(load0))
		rub.volume_db=maxf(SILENCE,base-23.+8.6*speed_pitch+7.*strain)
		idle.pitch_scale=.822+.29*engine
		burn.pitch_scale=lerpf(burn.pitch_scale,.887+.718*engine,1.-exp(-dt*10.65))
		rub.pitch_scale=.592+.521*speed_pitch+.123*strain

func velocity_grip(dt:float,rolling:float,open_sea:bool,deep:bool)->void:
	var top:=2.88 if deep else 17.6 if open_sea else 18.9
	speed_pitch=lerpf(speed_pitch,clampf(absf(rolling)/top,.0,1.),1.-exp(-dt*7.6))

func mechanism(which:String)->void:
	match which:
		"wet_sling":
			play("spray",-6.14,.813)
			_trail(.621,"surge",-10.11,.762)
			_trail(1.817,"creak",-14.7,.913)
		"k26_impact","sea_crush","h42_clash":
			if not _interval("crash",.33):return
			play("bolt",-5.,_pitch(.57))
			play("boot_5",-4.,_pitch(.595))
			_trail(.097,"jangle",-9.,_pitch(.777))
		"k26_view","k26_switch","h42_lamp","sea_lamp":
			play("hinge",-13.7,_pitch(1.3))
			play("relay",-6.,_pitch(1.1))
		"cage_lift":
			play("link_low",-6.1,.812)
			_trail(.344,"gate_on",-7.3,.672)
			_trail(1.531,"creak",-11.2,.716)
			_trail(2.997,"surge",-13.4,.784)
			_trail(4.642,"spray",-15.71,.937)
			_trail(5.497,"creak",-9.984,.719)
			_trail(6.472,"relay",-12.,.848)
			_trail(7.913,"gate_off",-7.94,.626)
			_trail(8.711,"bolt",-12.62,.718)
		"sea_hoist","k26_winch","h42_retrieve":
			play("gate_on",-8.,.734)
			_trail(.67,"plate",-12.,.734)
			_trail(1.47,"gate_off",-10.,.8)
		"k26_latch","h42_arm","h42_grab","sea_shackle":
			play("link_low",-9.8,_pitch(.88))
			_trail(.155,"throw",-9.6,_pitch(1.22))
		"k26_shunt","k26_gate","sea_bitts","h42_mech":
			play("gate_on",-10.2,_pitch(.79))
			_trail(.473,"link",-13.42,_pitch(.94))
			_trail(1.162,"bolt",-11.1,_pitch(.623))
		"sea_radar","k26_locator","h42_ping":
			if not _interval("sonar",.47):return
			play("tap_6",-13.,.868)
			_trail(.19,"tap_6",-17.,1.32)
			_trail(.58,"tap_6",-24.,1.37)
		"h42_tone","h42_notch":
			if _interval("dial",.113):play("clicker",-14.,_pitch(2.2 if which=="h42_tone" else 1.5))
		"sea_watch","h42_find","h42_echo":
			play("tap_2",-11.,1.5)
			_trail(.131,"tap_2",-15.,1.816)
		"h42_knock":play("tap_0",-5.,.919)
		"h42_release","h42_snap","h42_lock","h42_dock":
			play("plate",-9.5,_pitch(.66))
			_trail(.19,"throw",-8.8,.895)
		"h42_trim","h42_sel","h42_locked":play("clicker",-10.,_pitch(1.3))
		"h42_shear":
			play("gate_off",-6.,1.6)
			_trail(.176,"jangle",-9.,.81)
		"sea_reset","k26_recover","h42_abort":play("throw",-9.,.711)
		"h42_tension","h42_interlock","sea_rub":
			if _interval("strain",.97):
				play("creak",-8.,_pitch(.51))
				_trail(.205,"gate_off",-13.9,.647)
		"k26_marker","h42_done":play("tap_8",-16.,1.524)
		"k26_wiper":
			if _interval("wipe",1.):play("surge",-25.,_pitch(2.02))

func hazard(kind:String,at:Vector3)->void:
	match kind:
		"warning":
			play("tap_6",-4.,1.127,at)
			_trail(.24,"tap_6",-5.,1.402,at)
		"wave":
			play("surge",-2.1,.937,at)
			_trail(.38,"spray",-.56,.926,at)
			_trail(.52,"boot_11",-6.,.416,at)
			_trail(.624,"gale",-8.7,1.664,at)
		"rail":
			play("throw",-7.,.74,at)
			play("gate_on",-5.,.702,at)
			_trail(.357,"bolt",-9.,.575,at)
		"steam":
			if _interval("steam",.6):
				play("gale",-4.15,1.793,at)
				_trail(.064,"spray",-4.5,1.27,at)
		"short":
			if _interval("spark",.24):
				play("link",-10.9,_pitch(1.891),at)
				play("gale",-10.3,_pitch(3.33),at)
				_trail(.059,"relay",-4.5,2.491,at)

func _bus(key:String) -> int:
	return AudioServer.get_bus_index(LABEL[KEYS.find(key)])

func _node(index:int) -> AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.bus=LABEL[index]
	add_child(p)
	return p

func setup(o:Dictionary) -> void:
	rng.seed=6719
	for i in KEYS.size():
		var ix:=_bus(KEYS[i])
		if ix==-1:
			AudioServer.add_bus()
			ix=AudioServer.bus_count-1
			AudioServer.set_bus_name(ix,LABEL[i])
		while AudioServer.get_bus_effect_count(ix)>0:AudioServer.remove_bus_effect(ix,0)
		var parent:StringName=&"Master"
		if i>0:parent=LABEL[3] if i in [5,6] else LABEL[0]
		AudioServer.set_bus_send(ix,parent)
	comp=AudioEffectCompressor.new()
	comp.threshold=-20.
	comp.ratio=3.63
	comp.attack_us=620.
	comp.release_ms=230.
	comp.gain=3.6
	AudioServer.add_bus_effect(_bus("master"),comp)
	var peak:=AudioEffectHardLimiter.new()
	peak.ceiling_db=-1.1
	peak.release=.088
	AudioServer.add_bus_effect(_bus("master"),peak)
	effect=AudioEffectReverb.new()
	effect.room_size=.33
	effect.spread=.87
	effect.damping=.66
	effect.dry=1.
	effect.wet=.09
	effect.predelay_msec=22.
	AudioServer.add_bus_effect(_bus("hull"),effect)
	filter=AudioEffectLowPassFilter.new()
	filter.cutoff_hz=16500.
	filter.resonance=.49
	AudioServer.add_bus_effect(_bus("wind"),filter)
	vox=_node(2)
	ghost=_node(2)
	for i in 2:
		var deck:=_node(1)
		deck.volume_db=SILENCE
		music.append(deck)
	for i in 16:dry.append(_node(5))
	for i in 24:
		var p:=AudioStreamPlayer3D.new()
		p.bus=LABEL[5]
		p.unit_size=3.5
		p.max_distance=38.
		p.max_db=-2.
		p.panning_strength=1.59
		p.attenuation_filter_cutoff_hz=6000.
		p.attenuation_filter_db=-12.
		add_child(p)
		emitters.append(p)
	for k in ["whiteout","waterline"]:
		var bed:=_node(4)
		bed.stream=_stream(k,true)
		bed.volume_db=SILENCE
		beds[k]=bed
		bed.play()
	for i in 12:_stream("boot_"+str(i))
	for i in 11:_stream("tap_"+str(i))
	_stream("gate_on")
	_stream("gate_off")
	configure(o)

func configure(o:Dictionary) -> void:
	opts=o
	for i in 5:
		var a:=float(o.get(KEYS[i],90))*.01
		AudioServer.set_bus_mute(_bus(KEYS[i]),a<=.001)
		AudioServer.set_bus_volume_db(_bus(KEYS[i]),linear_to_db(maxf(.0001,a)))
	AudioServer.set_bus_effect_enabled(_bus("master"),0,o.get("tight",false))

func _stream(key:String,cycle:=false) -> AudioStream:
	if cache.has(key):return cache[key]
	var path:String=Tracks.ITEMS.get(key,{}).get("path",FIELD+key+".wav")
	if not ResourceLoader.exists(path):
		push_warning("No such cue: "+key)
		return null
	var sample:AudioStream=load(path)
	if sample is AudioStreamOggVorbis:sample.loop=cycle
	cache[key]=sample
	return sample

static func sequence(key:String) -> Array[String]:
	var ids:Array[String]=[]
	for entry in key.split(",",false):
		if Tracks.ITEMS.get(entry,{}).has("text"):
			ids.append(entry)
			continue
		for i in range(1,80):
			var id:=entry+"_"+str(i)
			if Tracks.ITEMS.has(id):ids.append(id)
	return ids

func speak(key:String,interrupt:=false) -> void:
	if interrupt:quiet()
	if key.is_empty():return
	var order:=sequence(key)
	if order.is_empty():push_warning("Line is absent: "+key)
	for cue in order:pending.append(cue)
	if remain<=.0 and not held:_next()

func _next() -> void:
	user_repeat=false
	if pending.is_empty():
		now=""
		source={}
		remain=0.
		return
	now=pending.pop_front()
	source=Tracks.ITEMS[now]
	vox.stream=_stream(now)
	vox.volume_db=.3 if source.channel=="local" else .72
	vox.play()
	elapsed=0.
	remain=float(source.seconds)+.15
	began.emit(now,source)

func repeat_latest(last:String) -> void:
	if now!="" and not source.is_empty():
		vox.play(0.)
		user_repeat=true
		elapsed=0.
		remain=float(source.seconds)+.15
	elif last!="":
		speak(last)
		user_repeat=now==last

func speak_timed(key:String) -> void:
	# A player-triggered repeat may span a cut. At the first timed line,
	# let the shot take priority without discarding unheard event cues.
	if not user_repeat:
		speak(key)
		return
	var order:=sequence(key)
	if order.is_empty():return
	order.reverse()
	for cue in order:pending.push_front(cue)
	vox.stop()
	user_repeat=false
	now=""
	source={}
	remain=0.
	if not held:_next()

func transfer_cue(key:String,offset:float) -> void:
	quiet()
	if key=="" or not Tracks.ITEMS.has(key):return
	var cue:Dictionary=Tracks.ITEMS[key]
	if offset>=float(cue.seconds):return
	now=key
	source=cue
	vox.stream=_stream(key)
	vox.volume_db=.367
	vox.play(maxf(.0,offset))
	elapsed=offset
	remain=float(cue.seconds)+.048-offset
	began.emit(now,source)

func quiet() -> void:
	user_repeat=false
	vox.stop()
	remain=0.
	source={}
	pending.clear()
	now=""

func pause_lines(on:bool) -> void:
	if on==held:return
	held=on
	for slot in local_motors:
		if slot.key:slot.player.stream_paused=on
	if vox.playing or vox.stream_paused:vox.stream_paused=on
	for p in dry:
		if p.bus==LABEL[5] and (p.playing or p.stream_paused):p.stream_paused=on
	for p in emitters:
		if p.playing or p.stream_paused:p.stream_paused=on

func replay(key:String) -> void:
	ghost.stop()
	archive=key
	preview={}
	rewind=0.
	if not Tracks.ITEMS.get(key,{}).has("text"):
		archive=""
		return
	preview=Tracks.ITEMS[key]
	rewind=float(preview.seconds)
	ghost.stream=_stream(key)
	ghost.play()

func score(id:String,instant:=false) -> void:
	if id==needle and not instant:return
	needle=id
	gap=0.
	cue_clock=0.
	transport_running=false
	if instant:
		for i in 2:
			gains[i]=0.
			music[i].stop()
	if not Tracks.ITEMS.has(id):return
	music_deck=1-music_deck
	gains[music_deck]=0.
	var p:=music[music_deck]
	p.stop()
	p.stream=_stream(id)
	p.volume_db=SILENCE
	p.play()
	transport_running=true

func _levels(dt:float,where:String,airborne:bool,below:bool,busy:bool) -> void:
	var dialogue:=rewind>0. or (not held and remain>.01)
	var soft:float=1. if dialogue else 0.
	duck=move_toward(duck,soft,dt*(7.5 if dialogue else .75))
	running_mix=lerpf(running_mix,1. if busy else 0.,1.-exp(-dt*1.4))
	shelter=lerpf(shelter,0. if airborne else 1.,1.-exp(-dt*2.23))
	flood=lerpf(flood,1. if below else 0.,1.-exp(-dt*1.86))
	var shade:=2. if where in ["menu","puzzle","tablet","photo"] else 0.
	var level:float=-1. if where in ["title","film","credits"] else -5.
	if transport_running:
		cue_clock+=dt
		if cue_clock>=float(Tracks.ITEMS[needle].seconds):
			transport_running=false
			gap=2.5 if where in ["title","credits"] else rng.randf_range(12.,39.)
	elif not needle.is_empty():
		gap-=dt
		if gap<=0. and Tracks.ITEMS.has(needle):
			cue_clock=0.
			music[music_deck].play()
			transport_running=true
	for i in 2:
		var active:bool=i==music_deck and transport_running
		gains[i]=move_toward(gains[i],1. if active else 0.,dt*(.72 if active else .49))
		var gain:float=gains[i]
		if gain<=0. and music[i].playing:music[i].stop()
		music[i].volume_db=maxf(SILENCE,linear_to_db(maxf(gain,.0001))+level-7.3*duck-shade+1.26*running_mix)
	refresh-=dt
	if refresh>.0:return
	refresh=.038
	var outside:=where=="title"
	var cold:float=-8. if outside else -5.1
	if where=="film":cold=-6.5
	cold-=10.8*shelter+8.*flood
	var water:float=-3.7-11.*shelter+13.2*flood-(5. if outside else 0.)
	beds.whiteout.volume_db=cold-4.9*duck-1.5*shade
	beds.waterline.volume_db=water-5.2*duck-1.5*shade-(16.5 if traction=="driving" else 0.)
	beds.whiteout.pitch_scale=1.0-.22*shelter+.125*running_mix
	beds.waterline.pitch_scale=.98-.29*shelter-.23*flood
	filter.cutoff_hz=lerpf(lerpf(16400.,1440.,shelter),480.,flood)
	effect.room_size=.56-.28*shelter+.31*flood
	effect.wet=.025+.127*shelter+.107*flood
	AudioServer.set_bus_volume_db(_bus("hull"),-duck*3.95-shade)

func tick(dt:float,where:String,airborne:=false,below:=false,busy:=false) -> void:
	timer+=dt
	ui_lock-=dt
	if rewind>0.:
		rewind-=dt
		if rewind<=0.:replay("")
	if not held:
		elapsed+=dt
		remain=maxf(0.,remain-dt)
		if remain<=0. and (not now.is_empty() or not pending.is_empty()):_next()
		for i in range(delayed.size()-1,-1,-1):
			var call:Array=delayed[i]
			call[0]-=dt
			if call[0]<=0.:
				play(call[1],call[2],call[3],call[4])
				delayed.remove_at(i)
	_levels(dt,where,airborne,below,busy)


const RUNNING:={
	"mill_bed":["clutch",1.242,-12.7,1.912,25.],
	"gen_block":["piston",.792,-12.4,1.53,26.],
	"pump_skid":["chassis",.714,-15.2,1.14,16.],
	"turbine_body":["clutch",.538,-16.8,2.17,22.],
	"wall_evap":["chassis",1.336,-22.7,2.67,12.],
	"wall_hvac":["chassis",.967,-23.,2.78,11.],
	"abyss_drill":["piston",.519,-8.7,6.91,49.],
	"winch_base":["clutch",.621,-14.8,1.83,16.]
}
var local_motors:Array[Dictionary]=[]
var motor_search:=0.

func industrial(dt:float,equipment,head:Vector3)->void:
	if held or not equipment:return
	motor_search-=dt
	if motor_search<=0.:
		motor_search=.19
		var near:=[]
		var current:={}
		for slot in local_motors:
			slot.heard=false
			if slot.key:current[slot.key]=slot
		for unit in equipment.units:
			if unit.key not in RUNNING or unit.rate<.032:continue
			var profile:Array=RUNNING[unit.key]
			var origin:Vector3=unit.root.global_position+Vector3.UP*float(profile[3])
			var value:=head.distance_to(origin)/float(profile[4])
			if value>=1.:continue
			var key:int=unit.root.get_instance_id()
			if key in current:value*=.8
			near.append([value,key,unit,profile,origin])
		near.sort_custom(func(a,b):return a[0]<b[0])
		for j in mini(4,near.size()):
			var item:Array=near[j]
			if item[1] in current:
				current[item[1]].heard=true
				continue
			var slot:Dictionary={}
			for available in local_motors:
				if available.key==0:
					slot=available
					break
			if slot.is_empty() and local_motors.size()<6:
				var source3:=AudioStreamPlayer3D.new()
				source3.bus=LABEL[5]
				source3.unit_size=4.052
				source3.max_db=-9.981
				source3.attenuation_filter_db=-13.171
				source3.attenuation_filter_cutoff_hz=3200.
				source3.panning_strength=1.225
				add_child(source3)
				slot={"player":source3}
				local_motors.append(slot)
			if slot.is_empty():continue
			slot.key=item[1]
			slot.unit=item[2]
			slot.heard=true
			var profile:Array=item[3]
			slot.pitch=float(profile[1])*(1.+.046*sin(float(item[4].x)*1.482))
			slot.gain=profile[2]
			slot.mix=0.
			var src:AudioStreamPlayer3D=slot.player
			src.global_position=item[4]
			src.stream=_stream(profile[0],true)
			src.max_distance=profile[4]
			src.volume_db=SILENCE
			src.stream_paused=false
			if src.stream:src.play(fposmod(absf(src.global_position.x+src.global_position.z*1.592),src.stream.get_length()))
	for slot in local_motors:
		if slot.key==0:continue
		var src:AudioStreamPlayer3D=slot.player
		var live:float=slot.unit.get("rate",.0)
		slot.mix=move_toward(slot.mix,live if slot.heard else .0,dt*1.72)
		if slot.mix<=.0 and not slot.heard:
			src.stop()
			slot.key=0
			slot.unit={}
		else:
			src.pitch_scale=slot.pitch*(.569+.431*live)
			src.volume_db=float(slot.gain)+linear_to_db(maxf(.0001,slot.mix))-4.37*duck

func clear_world() -> void:
	end_motor()
	motor_search=.0
	for local0 in local_motors:
		local0.player.stream_paused=false
		local0.player.stop()
		local0.key=0
		local0.unit={}
		local0.heard=false
	delayed.clear()
	for p in emitters:p.stop()
	for p in dry:
		if p.bus==LABEL[5]:p.stop()
	quiet()
	replay("")
	pause_lines(false)
	counter.clear()

func play(key:String,db:float=-8.,pitch:float=1.,point:=Vector3.INF,ui:=false) -> void:
	var stream:=_stream(key)
	if not stream:return
	if point==Vector3.INF:
		take=(take+1)%dry.size()
		var p:=dry[take]
		p.stop()
		p.bus=LABEL[6 if ui else 5]
		p.stream=stream
		p.pitch_scale=clampf(pitch,.1,4.)
		p.volume_db=db
		p.stream_paused=false
		p.play()
	else:
		serial=(serial+1)%emitters.size()
		var p:=emitters[serial]
		p.stop()
		p.global_position=point
		p.stream=stream
		p.pitch_scale=clampf(pitch,.1,4.)
		p.volume_db=db
		p.stream_paused=false
		p.play()

func _trail(after:float,key:String,db:float,pitch:float=1.,point:=Vector3.INF) -> void:
	delayed.append([after,key,db,pitch,point])

func _interval(id:String,seconds:float) -> bool:
	if counter.get(id,0.)>timer:return false
	counter[id]=timer+seconds
	return true

func _pick(prefix:String,n:int) -> String:return prefix+str(rng.randi_range(0,n-1))
func _pitch(v:float) -> float:return v*rng.randf_range(.94,1.068)
func knock(n:int=0,db:float=-5.,point:=Vector3.INF) -> void:play("tap_"+str(n%11),db,1.,point)

func interface_sound(which:String) -> void:
	if which=="focus" and ui_lock>0.:return
	ui_lock=.049
	var group:Array={
		"focus":[9,-21.,2.4],"accept":[2,-14.,1.61],"engage":[1,-14.,.95],
		"prompt":[8,-14.,1.22],"back":[9,-16.,1.13],"deny":[6,-12.,.53],
		"linked":[7,-13.,1.84],"turn":[3,-18.,2.15],"reverse":[4,-20.,1.85],
		"reset":[2,-13.,.81]
	}.get(which,[5,-16.,1.15])
	play("tap_"+str(group[0]),group[1],group[2],Vector3.INF,true)

func observe(events:Array) -> void:
	for e in events:
		match e[0]:
			"sound":mechanism(e[1])
			"hazard":hazard(e[1],e[2])
			"foot":
				var brisk:bool=float(e[2])>5.
				var k:=rng.randi_range(9,11) if brisk else rng.randi_range(0,8)
				if k==lastboot:k=(k+1)%9
				lastboot=k
				var level:float=-11.-float(e[3])*9.-clampf((3.-float(e[2]))*2.,0.,8.)
				play("boot_"+str(k),level,_pitch(1.03-.1*shelter+.07*float(e[1])))
			"jump":play("boot_11",-14.,_pitch(.859))
			"land":
				var heavy:=clampf(float(e[1]),2.,13.)
				play("boot_3",-14.+heavy*.74,_pitch(1.12-heavy*.038))
				_trail(.054,"boot_7",-16.+heavy*.44,_pitch(.82))
			"light":play("tap_4",-14.,2.23 if e[1] else 1.5)
			"act":
				match e[1]:
					"reload":
						play("link_low",-11.,_pitch(1.32))
						_trail(float(e[2])*.484,"tap_1",-11.,1.1)
						_trail(float(e[2])*.688,"throw",-14.,1.584)
					"throw","heal","equip":play("boot_10",-16.,_pitch(1.32))
			"press":play("tap_10",-12.,1.52,e[2])
			"done":
				play("hinge",-10.1,_pitch(1.12),e[3])
				if e[2]=="valve":play("gate_off",-14.,.67,e[3])
				if e[2]=="synchronizer":
					play("gate_on",-5.6,.627,e[3])
					_trail(.43,"gate_off",-8.2,.94,e[3])
					_trail(.84,"hinge",-11.41,.51,e[3])
			"heal","healed","pickup","confirm":play("tap_5",-12.,1.81)
			"dry","alarm","deny":play("tap_1",-10.,.67)
			"hatch":
				play("gate_on" if int(e[2])>0 else "gate_off",-6.92,_pitch(.87),e[1])
			"pulse":
				play("tap_7",-7.1,.73)
				for i in 3:_trail(.36+.377*i,"tap_7",-15.-i*5.,.723-.006*i)
			"ping":play("tap_6",-14.,1.61)
			"melee":play("boot_9",-10.,_pitch(1.26))
			"charge":play("gate_on",-13.,_pitch(.48))
			"discharge":
				var i:int=e[1]
				play(_pick("boot_",9),-3.76,_pitch([.795,.52,.31][i]))
				play(_pick("tap_",9),-6.6,_pitch([1.49,.99,.633][i]))
				if _interval("action",.168):play("gate_on",-10.,_pitch([2.65,1.72,1.26][i]))
				_trail(.047,"boot_11",-9.5,_pitch([1.547,.832,.629][i]))
				_trail(.163,"tap_4",-16.,_pitch(2.45),e[2]+Vector3(.67,-.58,.16))
			"steel","blocked","hit","object_hit":
				if not _interval("metal",.042):continue
				var contact:Vector3=e[1] if e[0]=="steel" else (e[3] if e[0]=="object_hit" else e[2])
				var exact:bool=e[0]=="hit" and e[3]
				play(_pick("tap_",11),-2. if exact else -6.2,_pitch(1.77 if exact else 1.25),contact)
				if exact:play("tap_0",-14.6,_pitch(2.2))
			"machine":
				match e[2]:
					"notice","heard":play("tap_9",-9.,1.33,e[4])
					"wind":
						play("gate_on",-11.,_pitch(1.2),e[4])
						_trail(.12,"tap_10",-5.,1.68,e[4])
					"fire":play("boot_5",-4.,_pitch(.85),e[4])
					"stunned","escalate":play("gate_off",-4.,_pitch(.593),e[4])
			"damage":
				play("boot_6",-4.,_pitch(.68))
				play(_pick("tap_",9),-8.,_pitch(.61))
			"down":
				play("gate_off",-5.,_pitch(.735),e[3])
				play("jangle",-7.,_pitch(.64),e[3])
				_trail(.19,"boot_1",-5.,.42,e[3])
				for i in 3:_trail(.32+i*.114,_pick("tap_",11),-9.-i*3.,_pitch(1.236),e[3])
			"slam","quake","blast":
				play("boot_2",-1.,_pitch(.33),e[1])
				play("gate_off",-5.,_pitch(.45),e[1])
				_trail(.212,"boot_5",-8.,.266,e[1])
			"lure_hit","lure_ping","resonance":
				var p:Vector3=e[2] if e[0]=="resonance" else e[1]
				play("tap_1",-5.,1.02,p)
				_trail(.182,"tap_0",-10.1,1.31,p)
			"fatal":play("boot_4",-4.,.374)


func silence_all() -> void:
	clear_world()
	needle=""
	transport_running=false
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stream_paused=false
			child.stop()
			child.stream=null
	cache.clear()

func _exit_tree() -> void:
	for i in range(KEYS.size()-1,-1,-1):
		var ix:=_bus(KEYS[i])
		if ix>0:AudioServer.remove_bus(ix)
