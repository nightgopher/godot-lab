extends Node2D

var radius := 0.0
var age := 1.0
var sparks: Array[Vector2] = []


func shine(center: Vector2, reach: float):
	position = center
	radius = reach
	age = 0
	sparks.clear()
	set_process(true)


func spark(point: Vector2):
	sparks.append(point - position)


func _process(delta):
	age = minf(age + delta / 0.55, 1)
	queue_redraw()
	if age >= 1:
		set_process(false)


func _draw():
	if age >= 1:
		return
	var gold := Color(1, 0.87, 0.45, 1 - age)
	draw_circle(Vector2.ZERO, radius, Color(1, 0.79, 0.3, (1 - age) * 0.16))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 96, gold, 2, true)
	draw_arc(Vector2.ZERO, radius * (1 - pow(1 - age, 4)), 0, TAU, 96, gold, 4, true)
	for point in sparks:
		for i in range(7):
			var offset := Vector2.from_angle(TAU * i / 7) * age * 46
			draw_circle(point + offset, 4 - 3 * age, gold)
