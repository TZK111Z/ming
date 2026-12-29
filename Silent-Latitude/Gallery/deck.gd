extends Node
## An independent player. The original streams are never modified or re-encoded here.
const Book=preload("res://catalog.gd")
const Wave=preload("res://waves.gd")
var record:AudioStreamPlayer
var reader:AudioStreamPlayer
var song:=0
var paused:=true
var elapsed:=.0
var duration:=1.
var voice:=""
var bank:=""
var last_clip:=""
var clips:=[]
var cue:=0
var automatic:=false
var hold:=false
var silence:=.0
var hang:=.0
var volume:=.62
var enabled:=true
var alone:=false
var order:=0
var album:={}
var tape_map:={}
var archive:={}
var takes:={}
var _fade:=.0
var _offset:=.0
var valid:=false
var page:=0
var sequence:=0

func _ready()->void:
	for track:Array in Book.ALBUM:
		album[track[0]]=load("res://assets/audio/score/score_"+track[0]+".ogg")
	for k:String in Book.SETS:
		tape_map[k]=[]
		for code:String in Book.RADIO:
			if code.begins_with(k+"_"):
				tape_map[k].append(code)
				archive[code]=k
				takes[code]=load("res://assets/audio/voice/"+code+".ogg")
	record=AudioStreamPlayer.new()
	reader=AudioStreamPlayer.new()
	add_child(record)
	add_child(reader)
	record.finished.connect(_advance)
	reader.finished.connect(_next_cue)
	record.volume_db=-67.
	reader.volume_db=-7.
	valid=true
	select(0,false)
	set_bank(0)

func select(number:int,play:=true)->void:
	song=posmod(number,Book.ALBUM.size())
	record.stop()
	record.stream_paused=false
	record.stream=album[Book.ALBUM[song][0]]
	duration=record.stream.get_length()
	elapsed=.0
	_offset=.0
	paused=not play
	if play:
		_fade=0.
		record.play()

func _advance()->void:
	if order==2:
		paused=true
		elapsed=0.
		_offset=0.
		return
	select(song if order==1 else song+1)

func play_pause()->void:
	if not paused:
		record.stream_paused=true
		paused=true
		_offset=elapsed
	else:
		if record.stream_paused and record.playing:
			record.stream_paused=false
			record.seek(_offset)
		else:
			record.stream_paused=false
			record.play(_offset)
		paused=false

func jump(f:float)->void:
	elapsed=clampf(f,.0,.9992)*duration
	_offset=elapsed
	if not paused:record.seek(elapsed)

func mark_volume(v:float)->void:
	volume=clampf(v,.0,1.)
	enabled=volume>.001

func bins()->Array:
	return Wave.BINS[Book.ALBUM[song][0]]

func set_bank(i:int)->void:
	page=posmod(i,Book.SETS.size())
	bank=Book.SETS.keys()[page]
	clips=tape_map[bank]
	cue=0

func play_clip(code:String,chain:=false)->void:
	if not takes.has(code):return
	reader.stop()
	reader.stream_paused=false
	voice=code
	last_clip=code
	automatic=chain
	silence=.0
	hang=.0
	var key:String=archive[code]
	if key!=bank:set_bank(Book.SETS.keys().find(key))
	cue=clips.find(code)
	reader.stream=takes[voice]
	hold=false
	sequence+=1
	reader.volume_db=linear_to_db(volume*.824) if enabled else -80.
	reader.play()

func audition(code:String)->void:
	if voice==code:stop_voice()
	else:play_clip(code)

func voice_pause()->void:
	if voice.is_empty():
		play_clip(clips[cue],true)
		return
	hold=not hold
	reader.stream_paused=hold

func stop_voice()->void:
	reader.stop()
	reader.stream_paused=false
	voice=""
	hold=false
	hang=0.
	silence=0.
	automatic=false

func _next_cue()->void:
	if voice=="":return
	if automatic and archive.get(voice)==bank and cue+1<clips.size():
		silence=.34
	else:
		hang=.44
		automatic=false

func _process(delta:float)->void:
	if not valid:return
	if not paused and record.playing:
		elapsed=clampf(record.get_playback_position()+AudioServer.get_time_since_last_mix(),.0,duration)
	if not hold:
		if silence>.0:
			silence=maxf(.0,silence-delta)
			if silence<=.0 and cue+1<clips.size():play_clip(clips[cue+1],true)
		if hang>.0:
			hang=maxf(.0,hang-delta)
			if hang<=.0:stop_voice()
	var target:=.28 if not voice.is_empty() and not hold else 1.
	_fade=lerpf(_fade,target,1.-exp(-delta*(9.4 if target<.5 else 4.19)))
	record.volume_db=linear_to_db(maxf(.0001,volume*.704*_fade)) if enabled else -80.
	reader.volume_db=linear_to_db(maxf(.0001,volume*.824)) if enabled else -80.

func timecode(seconds:float)->String:
	return "%02d:%02d"%[floori(seconds/60.),floori(fposmod(seconds,60.))]


## The mixer retires playback objects asynchronously. Frame deltas can include
## work performed before stop(), so use monotonic elapsed time and weak refs.
func drain()->bool:
	var retiring:Array[WeakRef]=[]
	for ch:AudioStreamPlayer in [record,reader]:
		if ch.has_stream_playback():
			var watcher:WeakRef=weakref(ch.get_stream_playback())
			retiring.append(watcher)
	var begin:=Time.get_ticks_msec()
	release()
	var tree:=get_tree()
	while true:
		await tree.process_frame
		var elapsed:=Time.get_ticks_msec()-begin
		var playing:=false
		for old:WeakRef in retiring:
			if old.get_ref()!=null:
				playing=true
				break
		# Covers the previous clip in case a player was stopped just before quit.
		if elapsed>=226 and not playing:return true
		if elapsed>=1750:return not playing
	return false

func release()->void:
	valid=false
	for stream:AudioStreamPlayer in [record,reader]:
		stream.volume_db=-80.
		stream.stream_paused=false
		stream.stop()
		stream.stream=null
	voice=""
	automatic=false
	hold=false
