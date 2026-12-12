extends Node2D

var speed := 70.0
var phase := randf() * TAU


func _process(delta):
	phase += delta * 5
	queue_redraw()


func _draw():
	draw_set_transform(Vector2(0, 16), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 15, Color("102032"))
	draw_set_transform(Vector2(0, sin(phase) * 3))
	var violet := Color("9569db")
	for s in [-1, 1]:
		draw_colored_polygon([Vector2(s * 5, -11), Vector2(s * 16, -20), Vector2(s * 14, 1)], violet)
		draw_circle(Vector2(s * 14, 5 + 3 * cos(phase)), 5, Color("714aba"))
	draw_circle(Vector2.ZERO, 16, violet)
	draw_arc(Vector2.ZERO, 15, 3.9, 5.4, 16, Color("d8afff"), 2.5, true)
	draw_circle(Vector2(0, 2), 12, Color("39265b"))
	for x in [-5, 5]:
		draw_line(Vector2(x, 0), Vector2(x, 5), Color("ffcd82"), 3.5, true)
