extends CanvasLayer

signal upgraded(index: int)

enum Screen { TITLE, PLAYING, PAUSE, LEVEL, RESULT }
var screen := Screen.TITLE
var bar := ColorRect.new()
var stats := Label.new()
var time := Label.new()
var count := Label.new()
var shade := ColorRect.new()
var menu := VBoxContainer.new()
var font := SystemFont.new()
const GOLD := Color("ffdd86")
const WHITE := Color("fff7e2")


func _ready():
	font.font_names = PackedStringArray(["Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	bar.hide()
	bar.color = Color("0a1e2bf5")
	bar.size = Vector2(960, 56)
	add_child(bar)
	for label in [stats, time, count]:
		bar.add_child(label)
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 19)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size = Vector2(330, 56)
		label.modulate = WHITE
	stats.position.x = 24
	time.position.x = 315
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time.modulate = GOLD
	count.position.x = 606
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("06132399")
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var background := StyleBoxFlat.new()
	background.bg_color = Color("112e38fa")
	background.border_color = Color("40726b")
	background.set_border_width_all(2)
	background.set_corner_radius_all(26)
	background.content_margin_left = 36
	background.content_margin_right = 36
	background.content_margin_top = 24
	background.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", background)
	center.add_child(panel)
	panel.add_child(menu)
	menu.add_theme_constant_override("separation", 15)


func update_stats(hp, seconds, score, level, xp, goal):
	stats.text = "生命  %d     Lv.%d    经验  %d / %d" % [hp, level, xp, goal]
	time.text = "天亮还有  %02d 秒" % ceili(seconds)
	count.text = "驱散  %02d      Esc  暂停" % score


func heading(next: Screen, title: String, note: String):
	screen = next
	get_tree().paused = true
	shade.show()
	for item in menu.get_children():
		menu.remove_child(item)
		item.queue_free()
	for line in [title, note]:
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 48 if line == title else 19)
		label.modulate = GOLD if line == title else WHITE
		menu.add_child(label)


func button(text: String, action: Callable):
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 49)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = GOLD if state == "normal" else WHITE
		style.set_corner_radius_all(14)
		b.add_theme_stylebox_override(state, style)
		b.add_theme_color_override("font_" + ("color" if state == "normal" else state + "_color"), Color("122b34"))
	b.pressed.connect(action)
	menu.add_child(b)


func show_title():
	heading(Screen.TITLE, "萤火守夜", "用 WASD 或方向键移动，灯光会自动驱散夜灵。\n避开它们，守住 45 秒，等到天亮。")
	button("开始守夜    Space", resume)


func resume():
	screen = Screen.PLAYING
	bar.show()
	shade.hide()
	get_tree().paused = false


func choose(level: int):
	heading(Screen.LEVEL, "升到 Lv.%d" % level, "选一项强化，继续守夜")
	button("1    灯光半径  +18", select.bind(0))
	button("2    亮灯间隔  −15%", select.bind(1))
	button("3    生命  +1", select.bind(2))


func select(index: int):
	upgraded.emit(index)
	resume()


func finish(won: bool, score: int):
	heading(Screen.RESULT, "天亮了！" if won else "灯熄了", "本次驱散了 %d 只夜灵" % score)
	button("再来一局    R", restart)


func restart():
	get_tree().paused = false
	get_tree().reload_current_scene()


func _unhandled_key_input(event: InputEvent):
	if not event.pressed or event.echo:
		return
	match screen:
		Screen.TITLE:
			if event.keycode in [KEY_SPACE, KEY_ENTER]:
				resume()
		Screen.PLAYING:
			if event.keycode == KEY_ESCAPE:
				heading(Screen.PAUSE, "守夜暂停", "休息一下，灯还亮着。")
				button("继续    Esc", resume)
		Screen.PAUSE:
			if event.keycode == KEY_ESCAPE:
				resume()
		Screen.LEVEL:
			if event.keycode in [KEY_1, KEY_2, KEY_3]:
				select(event.keycode - KEY_1)
		Screen.RESULT:
			if event.keycode == KEY_R:
				restart()
