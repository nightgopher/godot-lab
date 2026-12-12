extends "res://scripts/trip.gd"
const Phase := Kitchen.Phase
const WIND := 8
const SELL := 9
const GO := Rect2(900,88,200,51)
const MUTE := Rect2(959,18,62,52)
const FAST := Rect2(1031,18,72,52)
const PAUSE := Rect2(1113,18,64,52)
const AGAIN := Rect2(480,438,240,60)
const BACK := Rect2(480,365,240,56)
const THEMES := [Color("ffdb90"), Color("c8edff"), Color("ffc2d1"), Color("ffec9e"), Color("b0eddd"), Color("f7d9b4")]
var sound := preload("res://scripts/sound.gd").new()
var game := Kitchen.new()
var chosen := 0
var hovering := Vector2(-100,-100)
var clock := 0.0
var speed := 1
var paused := false
var memo := ""
var memo_time := 0.0
var effects: Array[Dictionary] = []


var actions: Array = []
var caught_at := Vector2(-100,-100)
var caught_until := -1.0
var menu_sound := Rect2(1035,22,112,46)


func _ready() -> void:
	add_child(sound)
	load_stars()
	$Island.hide()
	queue_redraw()


func begin(stage: int) -> void:
	game = Kitchen.new(stage)
	game.effect.connect(_effect)
	game.bolt.connect(_bolt)
	actions = ([0,1,2,3] if stage < 0 else deck.duplicate()) + [WIND,SELL]
	chosen = actions[0]
	caught_until = -1.0
	picking = false
	paused = false
	$Island.stage = stage
	$Island.show()
	$Island.queue_redraw()
	speed = 1
	effects.clear()
	memo_time = 0
	sound.play("tap")
	queue_redraw()


func restart() -> void:
	begin(game.stage)


func home() -> void:
	picking = true
	paused = false
	hover_text = ""
	$Island.hide()
	sound.play("tap")
	queue_redraw()


func _bolt(a: Vector2,b: Vector2) -> void:
	effects.append({kind="bolt",p=a,target=b,text="",age=0.0,duration=0.24})


func pick_input(key: int, mouse: bool) -> void:
	if key == KEY_M or (mouse and menu_sound.has_point(hovering)):
		sound.toggle()
		return
	hover_text = ""
	for i in 3:
		if key == KEY_1+i or (mouse and route_rect(i).has_point(hovering)):
			island = i
			deck = Routes.PARTY[island].duplicate()
			sound.play("tap")
			return
	if key in [KEY_SPACE,KEY_ENTER] or (mouse and START_TRIP.has_point(hovering)):
		if deck.size() == 6:
			begin(island)
		else:
			hover_text = "先选满 6 张伙伴卡，也可以点击推荐阵容"
			sound.play("oops")
		return
	if not mouse:
		return
	if CLASSIC.has_point(hovering):
		begin(-1)
		return
	if RECOMMEND.has_point(hovering):
		deck = Routes.PARTY[island].duplicate()
		sound.play("merge")
		return
	for i in 8:
		if snack(i).has_point(hovering):
			if i in deck:
				deck.erase(i)
			elif deck.size() < 6:
				deck.append(i)
			else:
				hover_text = "卡槽已满，先点击一张带数字的卡片退回"
				sound.play("oops")
				return
			sound.play("tap")
			return


func _effect(kind: String, point: Vector2, text: String) -> void:
	if kind == "win":
		award(game.stage,game.lives)
	sound.play({"boom":"gust","collect":"poof","leap":"tap"}.get(kind,kind))
	if kind in ["pop","start","lose","win"]:
		return
	var duration: float = {"gust":0.55,"splash":0.33,"place":0.36,"clear":1.4}.get(kind,0.82)
	effects.append({kind=kind, p=point, text=text, age=0.0, duration=duration})
	if kind == "clear":
		chosen = actions[0]
		memo_time = 0


func hint(text: String) -> void:
	memo_time = 1.85
	memo = text
	sound.play("oops")


func _process(delta: float) -> void:
	if paused:
		return
	clock += delta
	if picking:
		queue_redraw()
		return
	memo_time -= delta
	for fx in effects.duplicate():
		fx.age += delta
		if fx.age >= fx.duration:
			effects.erase(fx)
	# 2 倍速仍然保持每一步不超过 1/60 秒，避免投射物穿过敌人。
	var left := minf(delta,0.1) * speed
	while left > 0.0:
		var dt := minf(left,1.0/60.0)
		game.step(dt)
		left -= dt
	queue_redraw()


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
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not picking and game.phase == Phase.PLAY:
		paused = true
		queue_redraw()


func card(i: int) -> Rect2:
	var w := 1044.0/actions.size()
	return Rect2(144+i*w,612,w-8,96)


func recipe(i: int) -> Rect2:
	return Rect2(196 + 275*i,288,258,218)


func select(i: int) -> void:
	if i == WIND and (game.phase != Phase.PLAY or game.wind_left>0):
		hint("开战后可吹退一整行乌云" if game.phase == Phase.PREP else "旋风还在冷却")
		return
	chosen = i
	memo_time = 0
	sound.play("tap")


func launch() -> void:
	if game.phase != Phase.PREP:
		return
	if game.towers.is_empty() and game.wave==0:
		hint("先在草地上放一名伙伴吧")
		return
	if chosen == SELL:
		chosen = actions[0]
	memo_time = 0
	game.start()


func use_cell(c: Vector2i) -> void:
	if chosen == WIND:
		if game.gust(c.y):
			chosen = actions[0]
		else:
			hint("选一行有乌云的草地")
	elif chosen == SELL:
		if not game.sell(c):
			hint("点一个已放置的伙伴来撤回")
		else:
			chosen = actions[0]
	else:
		var msg := game.build_error(c,chosen)
		if msg.is_empty():
			game.build(c,chosen)
			if chosen == Kitchen.Unit.CORN:
				chosen = actions[0]
			memo_time = 0
		else:
			hint(msg)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		hovering = ev.position
		if not paused and not picking and game.collect(hovering):
			# 鼠标扫到蜂蜜后紧接的点击，不应在原地误放同一张卡。
			caught_at = hovering
			caught_until = clock + 0.24
		queue_redraw()
		return
	var key := 0
	var mouse := false
	if ev is InputEventKey and ev.pressed and not ev.echo:
		key = ev.keycode
	elif ev is InputEventMouseButton and ev.pressed:
		hovering = ev.position
		if ev.button_index == MOUSE_BUTTON_RIGHT and not picking and game.active() and not paused:
			select(actions[0])
			return
		mouse = ev.button_index == MOUSE_BUTTON_LEFT
		if not mouse:
			return
	else:
		return
	queue_redraw()
	if picking:
		pick_input(key,mouse)
		return
	if (paused or game.phase in [Phase.WON,Phase.LOST]) and (key==KEY_H or (mouse and RETURN.has_point(hovering))):
		home()
		return
	if key == KEY_M or (mouse and MUTE.has_point(hovering)):
		sound.toggle()
		return
	if game.phase in [Phase.WON,Phase.LOST]:
		if key in [KEY_R,KEY_ENTER] or (mouse and AGAIN.has_point(hovering)):
			restart()
		return
	if game.phase == Phase.GIFT:
		for i in 3:
			if key == KEY_1+i or (mouse and recipe(i).has_point(hovering)):
				game.choose(i)
				break
		return
	if key == KEY_ESCAPE or (mouse and PAUSE.has_point(hovering)):
		paused = not paused
		return
	if paused:
		if key == KEY_SPACE or (mouse and BACK.has_point(hovering)):
			paused = false
		elif key == KEY_R or (mouse and AGAIN.has_point(hovering)):
			restart()
		return
	if key == KEY_SPACE or (mouse and GO.has_point(hovering)):
		launch()
	elif key == KEY_F or (mouse and FAST.has_point(hovering)):
		speed = 3-speed
	elif key >= KEY_1 and key < KEY_1 + actions.size():
		select(actions[key-KEY_1])
	elif mouse:
		for i in actions.size():
			if card(i).has_point(hovering):
				select(actions[i])
				return
		var cell := Kitchen.cell_at(hovering)
		if game.pop_syrup(cell) or game.collect(hovering):
			return
		if clock<caught_until and hovering.distance_to(caught_at)<40 and chosen<Kitchen.Unit.CORN:
			caught_until = -1.0
			return
		if Kitchen.valid(cell):
			use_cell(cell)


func button(rect: Rect2, text: String, color: Color, size := 21, fg := PAPER) -> void:
	var p := rect.position
	var w := rect.size.x
	var h := rect.size.y
	var over := rect.has_point(hovering)
	box(p.x,p.y+4,w,h,16,INK)
	box(p.x,p.y,w,h,16,color.lightened(0.12) if over else color,INK,3)
	line(p.x+13,p.y+5,p.x+w-13,p.y+5,Color("ffffff43"),2)
	label(text,rect.get_center().x,rect.get_center().y,size,fg)


func _draw() -> void:
	if picking:
		travel_screen(clock,hovering,sound.muted)
		return
	# 烟囱与远景的动效
	for i in 4:
		var a := fmod(clock*0.36+i*0.25,1.0)
		dot(61-sin(a*4)*13,167-a*86,6+a*13,Color(1,1,1,0.74*(1-a)))
	_board()
	_hud()
	_hand()
	_particles()
	if paused or not game.active():
		_modal()


func _board() -> void:
	var cell := Kitchen.cell_at(hovering)
	var over := game.active() and not paused and Kitchen.valid(cell)
	if over:
		var p := Kitchen.center(cell)
		if chosen == Kitchen.Unit.CORN:
			for dx in range(-1,2):
				for dy in range(-1,2):
					var target := cell+Vector2i(dx,dy)
					if Kitchen.valid(target):
						var v := Kitchen.center(target)
						box(v.x-61,v.y-50,122,100,13,Color("ff6c4b65"),RED,3)
			buddy(chosen,p,0.78,clock)
		elif chosen == WIND:
			box(184,p.y-51,972,102,14,Color("61fff05f"),TEAL,3)
			for i in 7:
				var x := 241+i*124+sin(clock*6)*8
				line(x,p.y-10,x+10,p.y,WHITE,4)
				line(x,p.y+10,x+10,p.y,WHITE,4)
		else:
			var ok := cell in game.towers if chosen == SELL else game.build_error(cell,chosen) == ""
			box(p.x-61,p.y-50,122,100,12,Color("ffffff5e") if ok else Color("e94d413d"),WHITE if ok else RED,4)
			if ok and chosen < WIND and cell not in game.towers:
				buddy(chosen,p,0.79,clock)
				label("放置",p.x,p.y+36,14,TEAL)
	for row in Kitchen.ROWS:
		var y := Kitchen.center(Vector2i(0,row)).y
		var count := game.forecast(row)
		if game.phase == Phase.PREP and count:
			var kind := 0
			for event in game.waves[game.wave]:
				if event[1] == row:
					kind = 3 if kind == 3 or event[2] == 3 else maxi(kind,event[2])
			cloudling(kind,Vector2(1115,y-9),clock+row,false,false,0.8)
			box(1091,y+12,48,25,11,INK)
			label("× %d" % count,1115,y+24,16,PAPER)
		elif game.phase == Phase.PLAY and count:
			label(str(count),1138,y,18,COCOA)
		if game.phase == Phase.PREP and game.wave == 0 and row in [1,2] and not game.towers.has(Vector2i(0,row)) and (not over or cell != Vector2i(0,row)):
			var x := Kitchen.center(Vector2i(0,row)).x
			arc(x,y,31+sin(clock*5)*2,-PI,PI,Color("fff6bf"),4)
			line(x-10,y,x+10,y,WHITE,5)
			line(x,y-10,x,y+10,WHITE,5)
	for c in game.towers:
		var t = game.towers[c]
		var p := Kitchen.center(c)
		if t.shield > 0:
			dot(p.x,p.y,42,Color("acfaff66"),WHITE,2.5)
		buddy(t.type,p+Vector2(sin(t.flash*60)*t.flash*14,0),1,clock+0.85*c.x+1.34*c.y,minf(t.bounce/0.22,1),t.star)
		if t.type == Kitchen.Unit.BEE:
			meter(p.x,p.y-41,52,1.0-t.wait*game.boost(c)/7.0,GOLD)
		if t.sleep > 0:
			dot(p.x,p.y,41,Color("47305499"))
			label("Z z z",p.x,p.y,19,WHITE)
		if t.hp<t.max_hp:
			meter(p.x,p.y+40,54,float(t.hp)/t.max_hp,Color("67d8a3"))
		if over and c == cell and chosen == SELL:
			box(p.x-33,p.y-16,66,32,10,INK)
			label("+%d" % game.refund(c),p.x,p.y,19,GOLD)
	for e in game.enemies:
		var y := Kitchen.center(Vector2i(0,e.row)).y
		y += e.offset - sin(PI*e.jump/0.35)*34
		var tx: float = e.x + e.jump/0.35*109
		if e.raging:
			for i in 3:
				var dx := sin(clock*19+i*8)*7
				line(e.x+29,y-15+i*13,e.x+60+dx,y-15+i*13,RED,4)
		cloudling(e.type,Vector2(tx,y),e.anim,e.slow>0 or e.freeze>0,e.flash>0)
		if e.hp < e.max_hp or e.type == 3:
			meter(tx,y+40,73 if e.type==3 else 44,float(e.hp)/e.max_hp,RED)
	for s in game.shots:
		var y := Kitchen.center(Vector2i(0,s.row)).y
		var color: Color = FLAVORS[s.type]
		line(s.x-21,y,s.x,y,Color(color,0.5),6)
		if s.type == Kitchen.Unit.WHALE:
			dot(s.x,y,13,Color("78ecffbb"),TEAL,2)
			arc(s.x,y,9,3.5,4.9,WHITE,3)
		elif s.type == Kitchen.Unit.DEER:
			star(s.x,y,11,GOLD,PLUM)
		elif s.type == 1:
			star(s.x,y,11,ICE,TEAL,4)
		else:
			dot(s.x,y,10 if s.type == 2 else 7,color,COCOA,2)
			dot(s.x-2,y-2,2.5,PAPER)

	for item in game.candy:
		var p: Vector2 = item.p
		var r := 19.0+sin(clock*6.0)*1.8
		dot(p.x,p.y,r+6,Color("ffeb7a70"))
		dot(p.x,p.y,r,GOLD,COCOA,2.5)
		arc(p.x,p.y,r-3,-PI/2,-PI/2+TAU*item.left/5.5,WHITE,3)
		flame(p.x,p.y,10)
	if game.syrup_left>0:
		var p := Kitchen.center(game.syrup_cell)
		dot(p.x,p.y,43,Color("783073aa"),BERRY,3)
		arc(p.x,p.y,39,-PI/2,-PI/2+TAU*game.syrup_left/3.6,WHITE,4)
		label("点破！",p.x,p.y,19,PAPER)


func meter(x: float, y: float, w: float, part: float, color: Color) -> void:
	box(x-w/2,y-4,w,9,4,INK)
	if part > 0:
		box(x-w/2+2,y-2,(w-4)*part,5,2,color)


func tips() -> String:
	if memo_time > 0:
		return memo
	if chosen == WIND:
		return "点击任意一路，吹退整行乌云并造成伤害"
	if chosen == SELL:
		return "点伙伴撤回，备战全额返还热力" if game.phase == Phase.PREP else "点伙伴撤回，战斗中返还一半热力"
	if game.syrup_left>0:
		return "快点破紫色泡泡！伙伴会被催眠 5 秒"
	if chosen == Kitchen.Unit.CORN:
		return "开战后点击敌群，爆米花炸开 3 × 3 格"
	if game.stage == 1 and game.wave == 0 and game.phase == Phase.PREP:
		return "两侧敌人会流入中间两行，先在 ＋ 放攻击伙伴"
	if game.stage >= 0 and game.wave < 4:
		if game.phase == Phase.PREP and game.wave == 0:
			if game.towers.is_empty():
				return "两处 ＋ 各放一名攻击伙伴，蜜糖蜂在后排产能" if 4 in actions else "点击两处 ＋ 放攻击伙伴，守住中间两路"
			return Routes.NOTES[game.stage]+"，空格开始"
		if not game.candy.is_empty() and game.wave == 0:
			return "鼠标滑过金色蜂蜜收热力，战斗中也能布阵"
		return [
			["蜂巢格加速 30%，同种叠放能升星","浣熊能跳过一名伙伴，布丁鸡能拦住它","棉花团会分裂！试试溅射或爆米花","旋风把乌云聚在一起，再用爆米花"],
			["水道上下换行，乌云王除外","水道上方两行互换，下方两行互换","先处理会回血的猫头鹰","汽水鲸能一次打穿一整排"],
			["点破紫色泡泡能额外获得 10 热力","浣熊能跳过前排，注意后方","猫头鹰会给附近敌人回血","棉花团分裂时用星糖鹿连锁"]
		][game.stage][game.wave]
	if game.phase == Phase.PREP:
		if game.wave == 0:
			if game.towers.is_empty():
				return "点击两个 ＋ 各放一只吐司猫，再开始第 1 波"
			for row in [1,2]:
				var covered := false
				for c in game.towers:
					if c.y == row and game.towers[c].type != 3:
						covered = true
				if not covered:
					return "乌云从右边来，记得在第 %d 行放攻击伙伴" % (row+1)
		if game.wave == 4:
			if game.stage == 1:
				return "乌云王走第 3 行，半血后水花会困住前排"
			if game.stage == 2:
				return "乌云王走第 3 行，半血后回血并加速"
			return "第 3 行有乌云王！让它进店就会失败"
		return ["守好中间两路！同种伙伴叠放可以升星","粉色乌云跑得快，记得守住最外面两路","铁盔乌云很耐打，用雪糕兔给它减速","乌云扎堆来了，莓果熊能溅射相邻两路"][game.wave]
	if game.wave == 4:
		return "乌云王半血后加速！可以用旋风推退它"
	return ["同种叠放升星，旋风可以救急","粉色乌云跑得快，用布丁鸡挡住它","试试雪糕兔减速，再让吐司猫连发","莓果熊能同时打到邻近两路的乌云"][game.wave]


func _hud() -> void:
	box(20,16,301,57,23,INK)
	box(20,11,301,59,23,PAPER,INK,3)
	buddy(0,Vector2(57,42),0.73,clock)
	label("云朵面包房" if game.stage<0 else Routes.NAMES[game.stage],191,40,31)
	box(342,17,396,55,25,INK)
	box(342,13,396,55,25,PAPER,INK,3)
	label("波次",392,40,19)
	line(462,41,687,41,Color("d4ba92"),6)
	for i in 5:
		var x := 461+i*57
		var done := i < game.wave or game.phase == Phase.WON
		var current := game.wave == i and not done
		dot(x,41,21 if current else 17,TEAL if done else (GOLD if current else Color("e9dcc5")),INK if done or current else Color("cfb899"),2.5)
		label(str(i+1),x,40,21 if current else 17,PAPER if done else INK)
	box(759,17,181,55,25,INK)
	box(759,13,181,55,25,PAPER,INK,3)
	for i in 3:
		heart(801+48*i,39,1.02,RED if i<game.lives else Color("ded1ba"))
	button(MUTE,"",PAPER)
	dot(982,49,6,INK)
	line(987,48,987,32,INK,4)
	line(987,32,999,30,INK,4)
	line(999,30,999,45,INK,4)
	dot(994,46,6,INK)
	if sound.muted:
		line(975,28,1006,57,RED,4)
	button(FAST,"%d×" % speed,GOLD if speed == 2 else PAPER,21,INK)
	button(PAUSE,"",PAPER)
	for x in [1135,1148]:
		box(x,32,7,23,3,INK)
	var prep := game.phase == Phase.PREP
	box(185,91,125,45,19,TEAL if prep else INK)
	label("备战中" if prep else "剩余 %d" % (game.waves[game.wave].size()-game.spawned+game.enemies.size()),247,113,20,PAPER)
	box(321,91,561,45,19,Color("fffbebed"),Color("8f665543"))
	label(tips(),601,113,19,RED.darkened(0.24) if memo_time>0 else INK)
	if prep:
		button(GO,"开始第 %d 波  ▶" % (game.wave+1),RED,22,WHITE)
	else:
		for e in game.enemies:
			if e.type == Kitchen.Cloud.KING:
				box(904,89,190,53,17,INK)
				label("乌云王   %d%%" % ceili(100.0*e.hp/e.max_hp),999,106,18,PAPER)
				meter(999,128,161,float(e.hp)/e.max_hp,RED if e.raging else GOLD)
				return
		box(903,91,183,45,18,PAPER)
		label("已驱散  %d" % game.defeated,994,113,20)


func _hand() -> void:
	box(14,617,121,96,18,INK)
	box(14,612,121,96,18,Color("fff0b8"),INK,3)
	flame(75,637,14)
	label(str(game.heat),75,678,29)
	for i in actions.size():
		var id: int = actions[i]
		var r := card(i)
		var on := chosen==id
		var x := r.position.x
		var w := r.size.x
		var y := r.position.y-(8 if on else 3 if r.has_point(hovering) else 0)
		var cd := game.cooldown if id == Kitchen.Unit.CORN else game.wind_left if id == WIND else 0.0
		var locked: bool = (id<WIND and game.heat < Kitchen.UNITS[id].cost) or cd>0
		var color: Color = COLORS[id] if id<WIND else Color("abe9dd") if id==WIND else Color("f6d6ac")
		box(x,y+5,w,96,16,INK)
		box(x,y,w,96,16,Color("e8dfd4") if locked else color,INK,3)
		if on:
			box(x+4,y+4,w-8,88,14,Color.TRANSPARENT,WHITE,3)
			poly([Vector2(x+w/2-10,y-3),Vector2(x+w/2,y-12),Vector2(x+w/2+10,y-3)],INK)
		box(x+3,y+3,20,21,7,INK)
		label(str(i+1),x+13,y+13,14,PAPER)
		x += w*0.5
		if id<WIND:
			var u = Kitchen.UNITS[id]
			buddy(id,Vector2(x-23,y+43),0.74,clock+i)
			label(u.role,x+30,y+26,16)
			box(x+3,y+40,51,23,11,PAPER)
			label(str(u.cost),x+28,y+51,17,Color("a34439") if locked else INK)
			label(u.name,x,y+78,17)
		elif id==WIND:
			for j in 3:
				var px := x+12+([0,12,-5][j] as int)
				line(x-24-j*4,y+27+j*10,px,y+27+j*10,TEAL,4)
				arc(px,y+22+j*10,5,-PI/2,PI/2,TEAL,4)
			label("旋风推退",x,y+76,17)
		else:
			arc(x,y+35,14,-PI*0.83,PI*0.8,COCOA,5)
			poly([Vector2(x-20,y+33),Vector2(x-16,y+17),Vector2(x-4,y+31)],COCOA)
			label("撤回",x,y+76,17)
		if cd > 0:
			box(x-42,y+20,84,40,12,Color("3f2e43ed"))
			label("%d 秒" % ceili(cd),x,y+39,19,WHITE)
	label("同种叠放升星    ·    空格开波    ·    F 倍速    ·    Esc 暂停或选岛    ·    M 静音",600,731,16,COCOA,false)


func _particles() -> void:
	for fx in effects:
		var t: float = fx.age/fx.duration
		var p: Vector2 = fx.p
		var fade := 1-t*t
		if fx.kind == "bolt":
			var last := p
			for j in range(1,7):
				var v := p.lerp(fx.target,j/6.0)
				if j<6:
					v.y += 9 if j%2 else -9
				draw_line(last,v,Color(PLUM,fade),7,true)
				draw_line(last,v,Color(CREAM_NIGHT,fade),4,true)
				last = v
			continue
		if fx.kind == "boom":
			box(p.x-184,p.y-151,368,302,35,Color(1,0.6,0.1,fade*0.26),Color(RED,fade),4)
			for j in 16:
				var q := p+Vector2.from_angle(j*TAU/16)*(58+t*111)
				flower(q.x,q.y,7*fade,Color(PAPER,fade))
			continue
		if fx.kind == "heal":
			var v := p.y-42*t
			line(p.x-9,v,p.x+9,v,Color(TEAL,fade),6)
			line(p.x,v-9,p.x,v+9,Color(TEAL,fade),6)
			continue
		if fx.kind == "gust":
			for j in 5:
				var x := 100+t*1100+60*sin(j*6.7)
				var y := p.y+(j-2)*16
				line(x,y,x+95,y,Color(1,1,1,fade),5)
				arc(x+95,y-9,9,-PI/2,PI/2,Color(1,1,1,fade),4)
			continue
		if fx.kind == "splash":
			dot(p.x,p.y,104*t,Color(BERRY,0.21*fade),Color(BERRY,fade),3)
			continue
		for j in 7:
			var point := p+Vector2.from_angle(TAU*j/7+0.4)*(10+45*t)
			if fx.kind in ["poof","break"]:
				dot(point.x,point.y,9*fade,Color(WHITE,0.85*fade))
			else:
				star(point.x,point.y,8*fade,Color(GOLD,fade),Color(PAPER,fade),4)
		if fx.text != "":
			var w: int = 26+fx.text.length()*18
			box(p.x-w/2,p.y-29-38*t,w,30,14,Color(INK,fade))
			label(fx.text,p.x,p.y-14-38*t,17,Color(PAPER,fade))


func _modal() -> void:
	draw_rect(Rect2(0,0,1200,750),Color("2c263c91"))
	if game.phase == Phase.GIFT:
		box(160,176,880,394,31,INK)
		box(160,169,880,394,31,PAPER,INK,4)
		label("出炉啦！挑一份新配方",600,216,33)
		label("本局持续生效    ·    点击选择或按数字键",600,255,18,COCOA)
		for i in 3:
			var r := recipe(i)
			var id := i+(3 if game.wave == 4 else 0)
			var p := r.get_center()
			if r.has_point(hovering):
				p.y -= 7
			box(p.x-129,p.y-104,258,218,22,INK)
			box(p.x-129,p.y-109,258,218,22,THEMES[id],INK,3)
			dot(p.x-99,p.y-78,16,INK)
			label(str(i+1),p.x-99,p.y-78,18,PAPER)
			buddy([0,3,1,2,1,3][id],p-Vector2(0,52),1.14,clock,0.0,true)
			label(Kitchen.GIFTS[id][0],p.x,p.y+8,24)
			var text: String = Kitchen.GIFTS[id][1]
			var cut := text.find("，")+1
			if cut > 0:
				label(text.left(cut-1),p.x,p.y+46,17,COCOA)
				label(text.substr(cut),p.x,p.y+72,17,COCOA)
			else:
				label(text,p.x,p.y+55,17,COCOA)
		return
	var won := game.phase == Phase.WON
	box(305,202,590,389,32,INK)
	box(305,194,590,389,32,PAPER,INK,4)
	button(RETURN,"返回选岛   H",PAPER,18,INK)
	if paused:
		label("面包房休息中",600,258,34)
		label("守住 5 波乌云，保护左边的面包房",600,313,20,COCOA)
		button(BACK,"继续游戏",TEAL)
		button(AGAIN,"重新开始",Color("ffd799"),20,INK)
		return
	if won:
		for i in 3:
			star(534+i*66,252+abs(i-1)*11,30,GOLD if i<game.lives else Color("dbceb6"),INK)
	else:
		cloudling(3,Vector2(600,266),clock,false,false,1.1)
	label("面包房守住啦！" if won else "乌云溜进店里了",600,333,35)
	label("守住 %d 波    ·    驱散 %d 只乌云    ·    剩余 %d 颗心" % [5 if won else game.wave,game.defeated,game.lives],600,389,20,COCOA)
	button(AGAIN,"再来一局   R",TEAL)
