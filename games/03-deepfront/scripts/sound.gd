extends Node
const CLIPS := ["ray","arc","ion","thump","blast","hit","step","leap","chirp","call","queen","lift","alarm","ready","map","clear","pick","dive","over","charge"]
var clips := {}
var players: Array[AudioStreamPlayer] = []
var layers: Array[AudioStreamPlayer] = []
var stamp := {}
var clock := 0.0
var muted := false
var spoken := true
var intensity := 0.0
var announcer := ""


func _ready() -> void:
	for id in CLIPS:
		clips[id] = load("res://assets/%s.wav" % id)
	for i in 18:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for id in ["orbit","pulse"]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		layers.append(p)
		var clip: AudioStreamWAV = load("res://assets/%s.wav" % id)
		clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		p.stream = clip
		p.volume_db = -19 if id=="orbit" else -60
		if AudioServer.get_driver_name() != "Dummy":
			p.play()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("zh")
		if not voices.is_empty(): announcer = voices[0]


func set_mute() -> void:
	muted = not muted
	for p in layers: p.stream_paused = muted
	for p in players: p.stop()
	if not announcer.is_empty() and muted: DisplayServer.tts_stop()


func speak(line: String) -> void:
	if not muted and spoken and not announcer.is_empty():
		DisplayServer.tts_speak(line,announcer,48,0.97,1.1,0,true)


func _process(dt: float) -> void:
	clock += dt
	layers[1].volume_db = lerpf(layers[1].volume_db,linear_to_db(maxf(intensity*0.168,0.001)),minf(dt*2.5,1))


func play(id: String,level:=-10.0,pitch:=1.0) -> void:
	if muted or clock-stamp.get(id,-10.0)<0.065: return
	stamp[id] = clock
	var p = players.pop_front()
	players.append(p)
	p.stream = clips[id]
	p.volume_db = level
	p.pitch_scale = pitch
	p.play()


func stop_all() -> void:
	muted = true
	for player in get_children():
		player.stop()
	if not announcer.is_empty(): DisplayServer.tts_stop()
