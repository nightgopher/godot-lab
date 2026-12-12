extends Node2D

const SPIRIT = preload("res://scenes/spirit.tscn")
const ROUND_TIME := 45.0
var seconds := ROUND_TIME
var hearts := 3
var score := 0
var level := 1
var xp := 0
var goal := 5
var radius := 126.0
var grace := 0.0

@onready var player = $Player
@onready var hud = $HUD


func _ready():
	$SpawnTimer.timeout.connect(spawn_spirit)
	$LightTimer.timeout.connect(flash)
	hud.upgraded.connect(upgrade)
	for i in range(6):
		var angle := TAU * i / 6.0
		add_spirit(player.position + Vector2(cos(angle) * 345, sin(angle) * 201))
	hud.show_title()


func add_spirit(at: Vector2):
	var spirit = SPIRIT.instantiate()
	spirit.position = at
	spirit.speed = randf_range(60, 85) + (ROUND_TIME - seconds) * 1.35
	$Spirits.add_child(spirit)


func spawn_spirit():
	# 随机选一条边，从画面外进场。越接近天亮，间隔越短。
	var point := Vector2(randf_range(0, 960), randf_range(80, 540))
	if randf() < 0.5:
		point.x = [-22, 982].pick_random()
	else:
		point.y = [-22, 562].pick_random()
	add_spirit(point)
	$SpawnTimer.wait_time = 0.32 + 0.4 * seconds / ROUND_TIME


func _physics_process(delta):
	seconds = maxf(0, seconds - delta)
	grace = maxf(0, grace - delta)
	if seconds <= 0:
		refresh_stats()
		hud.finish(true, score)
		return

	for spirit in $Spirits.get_children():
		if spirit.is_queued_for_deletion():
			continue
		spirit.position = spirit.position.move_toward(player.position, spirit.speed * delta)
		if grace <= 0 and spirit.position.distance_to(player.position) < 30:
			spirit.queue_free()
			hearts -= 1
			grace = 1.2
			player.blink()
			if hearts == 0:
				refresh_stats()
				hud.finish(false, score)
				return

	player.reach = radius
	player.charge = 1.0 - $LightTimer.time_left / $LightTimer.wait_time
	refresh_stats()


func refresh_stats():
	hud.update_stats(hearts, seconds, score, level, xp, goal)


func flash():
	$Pulse.shine(player.position, radius)
	for spirit in $Spirits.get_children():
		if not spirit.is_queued_for_deletion() and player.position.distance_to(spirit.position) <= radius:
			$Pulse.spark(spirit.position)
			spirit.queue_free()
			score += 1
			xp += 1
	if xp >= goal:
		xp -= goal
		level += 1
		goal += 4
		refresh_stats()
		hud.choose(level)


func upgrade(index: int):
	match index:
		0:
			radius += 18
		1:
			$LightTimer.wait_time *= 0.85
			$LightTimer.start()
		2:
			hearts += 1
