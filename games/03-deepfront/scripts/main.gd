extends "res://scripts/battle.gd"
## 场景入口。station 页与战斗内弹层统一在这里切换输入模式。
const Hud := preload("res://scripts/hud.gd")
var hud := Hud.new()
var panel := 0
var overlay := ""
var pointer := Vector2(-1,-1)
var sensitivity := 1.0
var automation := false
var previous_mode := -1


func _ready() -> void:
	add_child(camera)
	camera.current=true
	add_child(sound)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(hud)
	hud.g=self
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	load_account()
	dock()
	_mouse()


func _mouse() -> void:
	var capture := state==State.RUN and overlay=="" and not automation
	var mode := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if previous_mode!=mode:
		Input.mouse_mode=mode
		previous_mode=mode
		pointer=Vector2(-1,-1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		var tree := get_tree()
		if not tree.auto_accept_quit: return
		tree.auto_accept_quit = false
		tree.paused = true
		sound.stop_all()
		# 让音频线程完成最后一次混音，再释放场景。
		await tree.create_timer(0.12, true, false, true).timeout
		tree.quit()
		return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state==State.RUN and not automation:
		set_overlay("pause")


func set_overlay(name_id: String) -> void:
	overlay=name_id
	aiming=false
	firing=false
	_mouse()
	hud.queue_redraw()


func back_dock() -> void:
	overlay=""
	panel=0
	dock()
	_mouse()


func input_dir() -> Vector3:
	var d := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	return d.normalized().rotated(UP,yaw)


func interact(id: String) -> void:
	if id=="": return
	sound.play("map",-15)
	var n := int(id.get_slice("_",1))
	match id.get_slice("_",0):
		"music": sound.set_mute()
		"voice":
			sound.spoken=not sound.spoken
			if sound.spoken: sound.speak("语音系统上线。")
		"sense": sensitivity=[0.65,1.0,1.45,1.95][n]
		"deploy":
			if state in [State.DOCK,State.RESULT]:
				set_overlay("")
				deploy()
		"dock": back_dock()
		"resume": set_overlay("")
		"cancel": set_overlay("pause")
		"abort": set_overlay("confirm")
		"giveup":
			set_overlay("")
			finish(false)
		"help": set_overlay("help")
		"panel": panel=n
		"planet": planet=n
		"tool":
			selected=n
			choose_tool(selected)
		"risk":
			if escort: escort=false
			elif not hard: hard=true
			else:
				hard=false
				escort=true
		"upgrade": upgrade(n)
		"support":
			if n in deck: deck.erase(n)
			elif deck.size()<4: deck.append(n)
			else: note("四个位置已满，先点一项已选支援换下")
		"use":
			call_support(n)
			set_overlay("")
		"pin":
			pinned=n
			set_overlay("")
	_mouse()
	hud.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if state==State.RUN and overlay=="" and not dead:
			var rate := 0.0029*sensitivity*(0.63 if aiming else 1.0)
			yaw-=event.relative.x*rate
			pitch=clampf(pitch-event.relative.y*rate,-1.12,0.88)
		else:
			pointer=event.position
		return
	if event is InputEventMouseButton:
		if state==State.RUN and overlay=="":
			if event.button_index==MOUSE_BUTTON_LEFT: firing=event.pressed
			if event.button_index==MOUSE_BUTTON_RIGHT: aiming=event.pressed
			if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
				choose_tool((chosen+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else 2))%3)
		elif event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			pointer=event.position
			interact(hud.pick(pointer))
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and overlay!="":
			set_overlay("")
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k: int=event.physical_keycode if event.physical_keycode else event.keycode
	if k==KEY_M: interact("music"); return
	if k==KEY_ESCAPE:
		if overlay=="confirm": set_overlay("pause")
		elif overlay!="": set_overlay("")
		elif state==State.RUN: set_overlay("pause")
		elif state==State.RESULT: back_dock()
		elif state==State.DOCK: panel=0
		return
	if overlay=="help":
		if k==KEY_F1: set_overlay("")
		return
	if k==KEY_F1:
		set_overlay("help")
		return
	if state==State.DOCK:
		if k in [KEY_ENTER,KEY_SPACE]: interact("deploy")
		elif k>=KEY_1 and k<=KEY_3: planet=k-KEY_1
	elif state==State.LANDING:
		if k in [KEY_ENTER,KEY_SPACE]: transition=0.0
	elif state==State.RESULT:
		if k==KEY_R: interact("deploy")
		elif k==KEY_ENTER: back_dock()
	elif state==State.RUN:
		if overlay in ["pause","confirm"]: return
		if k==KEY_TAB:
			set_overlay("" if overlay=="map" else "map")
		elif k==KEY_Q and not dead:
			set_overlay("" if overlay=="support" else "support")
		elif overlay=="support" and k>=KEY_1 and k<=KEY_4:
			interact("use_%d" % (k-KEY_1))
		elif overlay=="" and not dead:
			if k==KEY_SPACE: start_dive(input_dir())
			elif k==KEY_R: charge()
			elif k>=KEY_1 and k<=KEY_3: choose_tool(k-KEY_1)


func _physics_process(dt: float) -> void:
	if automation: return
	tick(dt,input_dir() if state==State.RUN else ZERO,Input.is_physical_key_pressed(KEY_SHIFT),Input.is_physical_key_pressed(KEY_E))


func tick(dt: float,wish:=ZERO,sprint:=false,using:=false) -> void:
	if overlay!="": return
	clock+=dt
	hint_left=maxf(0,hint_left-dt)
	match state:
		State.DOCK:
			models.animate(pilot,clock*3.2,0,-0.18,0,0)
			pilot.root.rotation.y=3.38+sin(clock*0.44)*0.19
		State.LANDING: landing(dt)
		State.RUN: simulate(dt,wish,sprint,using)
		State.LEAVING: departing(dt)
	if state!=State.RUN and overlay=="support": overlay=""
	_mouse()


func _process(_dt: float) -> void:
	hud.queue_redraw()
