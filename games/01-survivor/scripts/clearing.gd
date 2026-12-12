extends Node2D

# 固定种子，重开时仍然是同一片林间空地。
var rng := RandomNumberGenerator.new()


func _draw():
	rng.seed = 47
	draw_rect(Rect2(0, 0, 960, 540), Color("102333"))
	for i in range(15):
		draw_set_transform(Vector2(480, 285), 0, Vector2(1.7, 1))
		draw_circle(Vector2.ZERO, 405 - i * 23, Color(0.12, 0.45, 0.39, 0.07))
	draw_set_transform(Vector2.ZERO)
	for i in range(600):
		var point := Vector2(rng.randf_range(0, 960), rng.randf_range(60, 540))
		if i % 5 == 0:
			for x in [-1, 0, 1]:
				draw_line(point, point + Vector2(x * 4, rng.randf_range(-9, -3)), Color("377668"), 2, true)
		else:
			draw_circle(point, rng.randf_range(0.6, 2.4), Color("337063"))
	# 画面边缘的树丛、蘑菇和萤火。
	for i in range(200):
		var point := Vector2(rng.randf_range(0, 960), rng.randf_range(0, 540))
		match i % 4:
			0: point.x = rng.randf_range(-20, 6)
			1: point.x = rng.randf_range(954, 980)
			2: point.y = rng.randf_range(4, 46)
			3: point.y = rng.randf_range(538, 569)
		var r := rng.randf_range(19, 46)
		draw_circle(point, r + 3, Color("112e36"))
		draw_circle(point, r, Color("1d544f") if i < 90 else Color("153f43"))
		draw_arc(point, r - 2, 3.6, 5.3, 15, Color("27665c"), 3, true)
	for point in [Vector2(40, 150), Vector2(165, 498), Vector2(904, 382), Vector2(810, 82), Vector2(70, 431)]:
		for offset in [Vector2.ZERO, Vector2(14, 9)]:
			var p: Vector2 = point + offset
			draw_line(p, p + Vector2(0, 8), Color("e8caa5"), 4, true)
			draw_arc(p, 5, PI, TAU, 12, Color("ee8566"), 6, true)
			draw_circle(p + Vector2(-2, -5), 1.5, Color("fff1cc"))
	for i in range(40):
		var p := Vector2(rng.randf_range(15, 945), rng.randf_range(60, 530))
		draw_circle(p, 9, Color(1, 0.92, 0.32, 0.04))
		draw_circle(p, 5, Color(1, 0.92, 0.32, 0.08))
		draw_circle(p, 1.5, Color("f9e699"))
