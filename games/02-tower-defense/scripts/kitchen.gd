extends RefCounted
## 只处理规则和坐标。界面、音效和测试都通过同一组操作来驱动棋盘。
const Routes := preload("res://scripts/routes.gd")
signal bolt(a: Vector2, b: Vector2)
signal effect(kind: String, point: Vector2, label: String)
enum Phase { PREP, PLAY, GIFT, WON, LOST }
enum Unit { CAT, BUNNY, BEAR, CHICK, BEE, DEER, WHALE, CORN }
enum Cloud { PUFF, SWIFT, STONE, KING, HOP, SPLIT, OWL, MINI }
const ORIGIN := Vector2(186, 160)
const TILE := Vector2(124, 102)
const COLS := 7
const ROWS := 4
const EXIT := 162.0
const ENTRY := 1114.0
const UNITS := [
	{name="吐司猫", role="连发", cost=60, hp=105, damage=18, delay=0.88},
	{name="雪糕兔", role="减速", cost=75, hp=105, damage=14, delay=1.05},
	{name="莓果熊", role="溅射", cost=105, hp=135, damage=38, delay=1.8},
	{name="布丁鸡", role="拦路", cost=40, hp=440, damage=0, delay=1.0},
	{name="蜜糖蜂", role="产能", cost=50, hp=85, damage=0, delay=7.0},
	{name="星糖鹿", role="连锁", cost=115, hp=110, damage=32, delay=1.6},
	{name="汽水鲸", role="贯穿", cost=95, hp=130, damage=29, delay=1.64},
	{name="爆米花", role="爆破", cost=45, hp=0, damage=230, delay=9.0},
]
const CLOUDS := [
	{hp=100, speed=57, bite=25, radius=26},
	{hp=76, speed=108, bite=21, radius=21},
	{hp=260, speed=40, bite=41, radius=32},
	{hp=2100, speed=42, bite=73, radius=43},
	{hp=140, speed=81, bite=26, radius=25},
	{hp=172, speed=51, bite=24, radius=30},
	{hp=187, speed=43, bite=30, radius=25},
	{hp=42, speed=92, bite=13, radius=15},
]
const GIFTS := [
	["双份黄油", "所有伙伴的攻击速度提高 25%"],
	["蜂蜜流心", "立即获得 120 热力，修复 1 颗心"],
	["薄荷旋风", "风力翻倍，冷却缩短到 7 秒"],
	["浓缩果酱", "所有攻击额外造成 8 点伤害"],
	["云朵糖霜", "击退敌人时，整行再冰冻 3 秒"],
	["加厚布丁", "每波开场，最前方的伙伴获得 180 护盾"],
]
# 每组数字依次是从开波算起的秒数、行号（从 0 开始）、敌人种类。
const WAVES := [
	[  # 第 1 波
		[0, 1, 0], [1, 2, 0], [4, 1, 0], [6, 2, 1], [9, 1, 0],
		[10, 2, 0],
	],
	[  # 第 2 波
		[0, 0, 1], [1, 3, 0], [2, 1, 0], [3, 2, 1], [5, 0, 0],
		[6, 3, 1], [8, 2, 2], [10, 1, 0], [12, 0, 1], [13, 3, 0],
	],
	[  # 第 3 波
		[0, 0, 2], [0, 3, 2], [2, 1, 1], [2, 2, 1], [4, 0, 1],
		[4, 3, 1], [6, 2, 2], [7, 1, 2], [8, 2, 0], [9, 1, 0],
		[11, 3, 0], [11, 0, 0], [13, 3, 1], [13, 0, 1],
	],
	[  # 第 4 波
		[0, 1, 2], [0, 2, 2], [1, 0, 1], [1, 3, 1], [2, 1, 1],
		[2, 2, 1], [3, 0, 2], [3, 3, 2], [5, 1, 2], [5, 2, 2],
		[7, 1, 1], [7, 2, 1], [8, 0, 1], [8, 3, 1], [10, 0, 2],
		[10, 3, 2], [12, 1, 1], [12, 2, 1], [14, 0, 1], [14, 3, 1],
	],
	[  # 第 5 波
		[0, 0, 2], [0, 3, 2], [1, 2, 3], [2, 1, 2], [3, 3, 1],
		[3, 0, 1], [4, 1, 1], [5, 2, 0], [6, 3, 2], [6, 0, 2],
		[7, 1, 2], [8, 2, 2], [9, 1, 1], [9, 1, 1], [10, 0, 0],
		[10, 3, 0], [11, 2, 1], [12, 0, 2], [12, 3, 2], [13, 1, 2],
		[15, 2, 2], [15, 1, 1], [16, 3, 1], [16, 0, 1],
	],
]

var phase := Phase.PREP
var heat := 180
var lives := 3
var wave := 0
var elapsed := 0.0
var spawned := 0
var defeated := 0
var income_timer := 0.0
var wind_left := 0.0
var perks: Array[int] = []
var towers := {}
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []


var stage: int
var waves: Array
var candy: Array[Dictionary] = []
var cooldown := 0.0
var oven_timer := 4.0
var syrup_timer := 5.0
var syrup_cell := Vector2i(-1,-1)
var syrup_left := 0.0
var seq := 0


func _init(map := -1) -> void:
	stage = map
	waves = Routes.schedule(WAVES,stage)
	if stage >= 0:
		heat = [220,250,270][stage]


func boost(cell: Vector2i) -> float:
	return 1.3 if stage == 0 and cell in Routes.HONEY else 1.0


func drop(p: Vector2, value: int) -> void:
	candy.append({p=p, value=value, left=5.5})


func collect(p: Vector2) -> bool:
	if phase != Phase.PLAY:
		return false
	var caught := false
	for item in candy.duplicate():
		if p.distance_to(item.p) <= 39:
			caught = true
			heat += item.value
			effect.emit("collect",item.p,"+%d" % item.value)
			candy.erase(item)
	return caught


func pop_syrup(cell: Vector2i) -> bool:
	if phase != Phase.PLAY or syrup_left <= 0 or syrup_cell != cell:
		return false
	syrup_left = 0
	heat += 10
	effect.emit("collect",center(cell),"+10")
	return true


func _weather(dt: float) -> void:
	cooldown = maxf(0,cooldown-dt)
	oven_timer -= dt
	if oven_timer <= 0:
		oven_timer += 6.0
		drop(center(Vector2i(2+(seq*3+wave)%5,(seq+wave*2)%4)),15)
		seq += 1
	for item in candy.duplicate():
		item.left -= dt
		if item.left <= 0:
			candy.erase(item)
	for t in towers.values():
		t.sleep = maxf(0,t.sleep-dt)
	if stage != 2:
		return
	syrup_timer -= dt
	if syrup_left > 0:
		syrup_left -= dt
		if syrup_left <= 0 and syrup_cell in towers:
			towers[syrup_cell].sleep = 5.0
			effect.emit("break",center(syrup_cell),"睡着了")
	if syrup_timer <= 0 and not towers.is_empty():
		syrup_timer = 6.5
		syrup_cell = towers.keys()[(spawned+wave+seq)%towers.size()]
		syrup_left = 3.6


static func center(cell: Vector2i) -> Vector2:
	return ORIGIN + TILE * (Vector2(cell) + Vector2(0.5, 0.5))


static func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - ORIGIN) / TILE).floor())


static func valid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS


func active() -> bool:
	return phase in [Phase.PREP, Phase.PLAY]


func forecast(row: int) -> int:
	var count := 0
	for i in range(spawned, waves[wave].size()):
		if waves[wave][i][1] == row:
			count += 1
	return count


func build_error(c: Vector2i, unit: int) -> String:
	if not active() or not valid(c) or unit < 0 or unit >= UNITS.size():
		return "请选择草地格子"
	if unit == Unit.CORN:
		if phase != Phase.PLAY:
			return "开战后，点击敌群引爆爆米花"
		if cooldown > 0:
			return "爆米花还在烘烤"
		if heat < UNITS[unit].cost:
			return "热力不足"
		for e in enemies:
			if e.hp > 0 and absf(e.x-center(c).x) <= TILE.x*1.5 and absi(e.row-c.y) <= 1:
				return ""
		return "九宫格里没有敌人"
	if c in towers:
		if towers[c].type != unit:
			return "放上相同伙伴才能升星"
		if towers[c].star:
			return "已经升到满星啦"
	else:
		for e in enemies:
			if e.row == c.y and absf(e.x - center(c).x) < 42 + e.radius:
				return "乌云占着这块地"
	if heat < UNITS[unit].cost:
		return "热力不足，开战后会自动恢复"
	return ""


func build(c: Vector2i, unit: int) -> bool:
	if build_error(c, unit) != "":
		return false
	var data = UNITS[unit]
	heat -= data.cost
	if unit == Unit.CORN:
		for e in enemies:
			if absf(e.x-center(c).x) <= TILE.x*1.5 and absi(e.row-c.y) <= 1:
				e.hp -= data.damage
				e.flash = 0.17
		cooldown = data.delay
		effect.emit("boom",center(c),"")
		return true
	var star := towers.has(c)
	var hp: int = data.hp * (2 if star else 1)
	var shield: int = towers[c].shield if star else 0
	towers[c] = {type=unit, hp=hp, max_hp=hp, star=star, shield=shield,
			wait=3.0 if unit == Unit.BEE else 0.0, sleep=0.0, bounce=0.34, flash=0.0}
	effect.emit("merge" if star else "place", center(c), "升星！" if star else "")
	return true


func refund(c: Vector2i) -> int:
	if c not in towers:
		return 0
	var price: int = UNITS[towers[c].type].cost * (2 if towers[c].star else 1)
	return price if phase == Phase.PREP else floori(price * 0.5)


func sell(c: Vector2i) -> bool:
	if not active() or not towers.has(c):
		return false
	var value := refund(c)
	heat += value
	towers.erase(c)
	effect.emit("sell", center(c), "+%d" % value)
	return true


func start() -> void:
	if phase != Phase.PREP:
		return
	phase = Phase.PLAY
	if 5 in perks:
		for row in ROWS:
			for col in range(COLS - 1, -1, -1):
				var c := Vector2i(col, row)
				if c in towers:
					towers[c].shield = 180
					break
	effect.emit("start", Vector2(600, 150), "")


func choose(index: int) -> void:
	if phase != Phase.GIFT or index < 0 or index > 2:
		return
	var perk := index + (3 if wave == 4 else 0)
	perks.append(perk)
	if perk == 1:
		heat += 120
		lives = mini(lives + 1, 3)
	phase = Phase.PREP
	effect.emit("merge", Vector2(600, 390), GIFTS[perk][0])


func gust(row: int) -> bool:
	if phase != Phase.PLAY or wind_left > 0:
		return false
	var used := false
	for e in enemies:
		if e.row != row or e.hp <= 0:
			continue
		var power := 2.0 if 2 in perks else 1.0
		e.x = minf(ENTRY, e.x + (90 if e.type == Cloud.KING else 195) * power)
		e.freeze = 3.0 if 4 in perks else 0.4
		e.hp -= 40 * power
		e.flash = 0.16
		used = true
	if used:
		wind_left = 7.0 if 2 in perks else 11.0
		effect.emit("gust", center(Vector2i(0, row)), "")
	return used


func spawn(row: int, type: int) -> void:
	var d = CLOUDS[type]
	var hp: int = d.hp
	if type != Cloud.KING:
		hp = roundi(hp * [1.0,1.05,1.25,1.65,1.80][wave])
	if stage >= 0:
		var scale: float = [1.0,1.07,1.08][stage] + wave * [0.035,0.078,0.122][stage]
		hp = roundi(hp * scale)
	enemies.append({type=type, row=row, x=ENTRY, hp=hp, max_hp=hp,
			id=spawned, hopped=false, switched=false, jump=0.0, heal=2.7, offset=0.0,
			speed=d.speed, radius=d.radius, bite=d.bite, wait=0.35,
			slow=0.0, freeze=0.0, flash=0.0, raging=false, anim=spawned * 2.3})
	spawned += 1


func step(delta: float) -> void:
	for tower in towers.values():
		tower.bounce = maxf(0, tower.bounce - delta)
		tower.flash = maxf(0, tower.flash - delta)
	if phase != Phase.PLAY:
		return
	wind_left = maxf(0, wind_left - delta)
	if stage >= 0:
		_weather(delta)
	income_timer += delta
	if income_timer >= 2.5:
		income_timer -= 2.5
		heat += 10
	elapsed += delta
	var schedule: Array = waves[wave]
	while spawned < schedule.size() and elapsed >= schedule[spawned][0]:
		spawn(schedule[spawned][1], schedule[spawned][2])
	_shoot(delta)
	_fly(delta)
	_march(delta)
	if phase == Phase.PLAY and spawned == schedule.size() and enemies.is_empty():
		_clear_wave()


func _shoot(delta: float) -> void:
	for cell in towers:
		var t = towers[cell]
		if t.type == Unit.CHICK or t.sleep > 0:
			continue
		t.wait -= delta
		if t.wait > 0:
			continue
		var p := center(cell)
		if t.type == Unit.BEE:
			t.wait = UNITS[t.type].delay / boost(cell)
			t.bounce = 0.24
			drop(p+Vector2(29,-23),30 if t.star else 15)
			continue
		var nearest := INF
		for e in enemies:
			if e.row == cell.y and e.x > p.x and e.hp > 0:
				nearest = minf(nearest, e.x)
		if nearest == INF:
			continue
		var d = UNITS[t.type]
		var damage: int = d.damage * (2 if t.star else 1) + (8 if 3 in perks else 0)
		t.wait = d.delay / boost(cell) / (1.25 if 0 in perks else 1.0)
		t.bounce = 0.16
		shots.append({type=t.type, row=cell.y, x=p.x + 25, damage=damage, touched=[]})
		effect.emit("pop", p, "")


func _fly(delta: float) -> void:
	for s in shots.duplicate():
		var hit := {}
		var old_x: float = s.x
		s.x += 560 * delta
		for e in enemies:
			if e.row != s.row or e.hp <= 0 or old_x > e.x + e.radius or e.id in s.touched:
				continue
			if s.x + e.radius >= e.x and (hit.is_empty() or e.x < hit.x):
				hit = e
		if hit.is_empty():
			if s.x > ENTRY + 50:
				shots.erase(s)
			continue
		for e in enemies:
			if not is_same(e, hit) and (s.type != Unit.BEAR or absf(e.x - hit.x) > 106 or abs(e.row - hit.row) > 1):
				continue
			e.hp -= s.damage
			e.flash = 0.11
			if s.type == Unit.BUNNY:
				e.slow = 2.1
		if s.type == Unit.WHALE:
			s.touched.append(hit.id)
			continue
		if s.type == Unit.DEER:
			_chain(hit,s.damage)
		if s.type == Unit.BEAR:
			effect.emit("splash", Vector2(hit.x, center(Vector2i(0, hit.row)).y), "")
		shots.erase(s)


func _chain(hit: Dictionary, damage: int) -> void:
	var visited := [hit.id]
	for i in 3:
		var next := {}
		var distance := 219.0
		var a := Vector2(hit.x,center(Vector2i(0,hit.row)).y)
		for e in enemies:
			var d := a.distance_to(Vector2(e.x,center(Vector2i(0,e.row)).y))
			if e.hp > 0 and e.id not in visited and d < distance:
				next = e
				distance = d
		if next.is_empty():
			return
		visited.append(next.id)
		next.hp -= roundi(damage*0.72)
		next.flash = 0.12
		bolt.emit(a,Vector2(next.x,center(Vector2i(0,next.row)).y))
		hit = next


func _split(parent: Dictionary) -> void:
	for i in 2:
		var baby := parent.duplicate()
		baby.id = 1000+parent.id*2+i
		baby.type = Cloud.MINI
		baby.x = minf(ENTRY,parent.x+i*44)
		for key in CLOUDS[Cloud.MINI]:
			baby[key] = CLOUDS[Cloud.MINI][key]
		baby.max_hp = baby.hp
		enemies.append(baby)


func _march(delta: float) -> void:
	for e in enemies.duplicate():
		var pos := Vector2(e.x, center(Vector2i(0, e.row)).y)
		if e.hp <= 0:
			if e.type == Cloud.SPLIT:
				_split(e)
			defeated += 1
			heat += 5
			effect.emit("poof", pos, "+5")
			enemies.erase(e)
			continue
		if e.type == Cloud.KING and not e.raging and e.hp * 2 <= e.max_hp:
			e.raging = true
			e.speed = 84
			effect.emit("rush",pos,"乌云王加速！")
			if stage == 1:
				# 潮汐护送，同行附近的伙伴被水花短暂困住。
				for cell in towers:
					if absi(cell.y-e.row) <= 1 and cell.x >= 2:
						towers[cell].sleep = 3.0
			elif stage == 2:
				syrup_timer = maxf(0,syrup_left + 0.1)
				e.hp += 220
				effect.emit("heal",pos,"")
		e.flash = maxf(0, e.flash - delta)
		e.freeze = maxf(0, e.freeze - delta)
		e.slow = maxf(0, e.slow - delta)
		if e.freeze > 0:
			continue
		e.offset = move_toward(e.offset,0.0,delta*430)
		e.jump = maxf(0,e.jump-delta)
		if stage == 1 and e.type != Cloud.KING and not e.switched and e.x <= center(Vector2i(4,0)).x:
			e.switched = true
			e.offset = (e.row - (e.row ^ 1)) * TILE.y
			e.row = e.row ^ 1
		if e.type == Cloud.OWL:
			e.heal -= delta
			if e.heal <= 0:
				e.heal = 3.7
				for ally in enemies:
					if ally.hp > 0 and ally.hp < ally.max_hp and absf(ally.x-e.x) < 190 and absi(ally.row-e.row) <= 1:
						ally.hp = mini(ally.max_hp,ally.hp+42)
						effect.emit("heal",Vector2(ally.x,center(Vector2i(0,ally.row)).y),"")
		e.anim += delta * (0.55 if e.slow > 0 else 1.0)
		var block := Vector2i(-1, e.row)
		for cell in towers:
			if cell.y == e.row and cell.x > block.x:
				var gap: float = e.x - center(cell).x
				if gap >= 0 and gap <= 29 + e.radius:
					block = cell
		if block.x >= 0:
			if e.type == Cloud.HOP and not e.hopped and towers[block].type != Unit.CHICK:
				e.hopped = true
				e.jump = 0.35
				e.x -= 109
				effect.emit("leap",pos,"跳！")
				continue
			e.wait -= delta
			if e.wait <= 0:
				e.wait = 0.83
				var tower = towers[block]
				var absorbed := mini(tower.shield, e.bite)
				tower.shield -= absorbed
				tower.hp -= e.bite - absorbed
				tower.flash = 0.2
				if tower.hp <= 0:
					towers.erase(block)
					effect.emit("break", center(block), "被吃掉啦")
		else:
			var speed_factor := 1.0
			if e.slow > 0:
				speed_factor = 0.78 if e.type == Cloud.KING else 0.46
			e.x -= e.speed * delta * speed_factor
		if e.x < EXIT:
			lives = 0 if e.type == Cloud.KING else lives - 1
			enemies.erase(e)
			effect.emit("leak", pos, "漏过一只！")
			if lives <= 0:
				phase = Phase.LOST
				effect.emit("lose", Vector2.ZERO, "")
				return


func _clear_wave() -> void:
	shots.clear()
	for item in candy:
		heat += item.value
	candy.clear()
	syrup_left = 0
	syrup_timer = 5.0
	cooldown = 0
	oven_timer = 4.0
	if wave == waves.size() - 1:
		phase = Phase.WON
		effect.emit("win", Vector2.ZERO, "")
		return
	wave += 1
	phase = Phase.GIFT if wave in [2, 4] else Phase.PREP
	elapsed = 0
	spawned = 0
	wind_left = 0
	heat += 45
	for t in towers.values():
		t.hp = t.max_hp
		t.wait = 3.0 if t.type == Unit.BEE else 0.0
		t.sleep = 0.0
		t.shield = 0
	effect.emit("clear", Vector2(600, 315), "过关！  热力 +45")
