extends Node

var music := AudioStreamPlayer.new()
var players: Array[AudioStreamPlayer] = []
var sounds := {}
var muted := false
var last := {}
var time := 0.0


func _ready() -> void:
	for id in ["break","clear","gust","leak","lose","merge","oops","place","poof","pop","sell","start","tap","win"]:
		sounds[id] = load("res://assets/%s.wav" % id)
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	add_child(music)
	var tune: AudioStreamWAV = load("res://assets/clouds.wav")
	tune.loop_end = roundi(tune.get_length() * tune.mix_rate)
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.stream = tune
	music.volume_db = -12
	if AudioServer.get_driver_name() != "Dummy":
		music.play()


func _process(delta: float) -> void:
	time += delta


func toggle() -> void:
	muted = not muted
	music.stream_paused = muted
	for player in players:
		player.stop()


func play(id: String) -> void:
	if muted or not sounds.has(id) or time - last.get(id,-1.0) < 0.085:
		return
	last[id] = time
	var player = players.pop_front()
	players.append(player)
	player.stream = sounds[id]
	player.volume_db = {"pop":-28,"poof":-20,"tap":-17}.get(id,-12)
	player.play()


func stop_all() -> void:
	muted = true
	for player in get_children():
		player.stop()
