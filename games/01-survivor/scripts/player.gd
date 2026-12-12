extends Node2D

var reach := 126.0
var charge := 0.0
var clock := 0.0
var walking := false
var facing := 1.0


func _physics_process(delta):
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	direction.y += int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	position += direction.limit_length() * 225.0 * delta
	position = position.clamp(Vector2(36, 96), Vector2(924, 508))
	walking = direction.length_squared() > 0
	if direction.x != 0:
		facing = signf(direction.x)
	clock += delta
	queue_redraw()


func blink():
	var tween := create_tween().set_loops(6)
	tween.tween_property(self, "modulate:a", 0.35, 0.1)
	tween.tween_property(self, "modulate:a", 1.0, 0.1)


func _draw():
	for i in range(48):
		draw_circle(Vector2.from_angle(TAU * i / 48) * reach, 1.4, Color(1, 0.90, 0.55, 0.3 + charge * 0.4))
	for i in range(8):
		draw_circle(Vector2.ZERO, 85 - 8 * i, Color(1, 0.83, 0.3, 0.024))
	draw_arc(Vector2.ZERO, 35, -PI / 2, TAU * charge - PI / 2, 60, Color("ffe083"), 2.5, true)
	var bounce := sin(clock * 4) * 1.4
	if walking:
		bounce -= absf(sin(clock * 12)) * 5
	draw_set_transform(Vector2(0, 20), 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 22, Color("092429"))
	draw_set_transform(Vector2(0, bounce), 0, Vector2(facing, 1))
	var cream := Color("fff5d8")
	for side in [-1, 1]:
		draw_circle(Vector2(side * 8, 16), 5, cream)
		var tip := Vector2(side * 11, -29 + side * sin(clock * 6) * 2)
		draw_line(Vector2(side * 7, -10), tip, cream, 9, true)
		draw_circle(tip, 4.5, cream)
		draw_line(Vector2(side * 8, -14), tip, Color("ffad97"), 3, true)
	draw_circle(Vector2(0, 8), 12, cream)
	draw_colored_polygon([Vector2(-5, 4), Vector2(-27, 9), Vector2(-21, 12), Vector2(-25, 16), Vector2(-6, 11)], Color("e86748"))
	draw_line(Vector2(-12, 6), Vector2(11, 6), Color("ff8557"), 6, true)
	draw_circle(Vector2(0, -6), 16, cream)
	for x in [-5, 8]:
		draw_circle(Vector2(x, -6), 2, Color("312643"))
		draw_circle(Vector2(x * 1.5, -2), 2.5, Color("ffb092"))
	draw_circle(Vector2(2, -3), 1.4, Color("a46a5b"))
	draw_line(Vector2(10, 8), Vector2(21, 3), Color("91523c"), 3, true)
	for i in range(5):
		draw_circle(Vector2(21, 10), 24 - 3 * i, Color(1, 0.68, 0.15, 0.09))
	draw_circle(Vector2(21, 10), 7, Color("ffb62e"))
	draw_circle(Vector2(21, 10), 5, Color("ffffbb"))
