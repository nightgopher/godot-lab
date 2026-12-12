extends SceneTree
## 运行 godot --headless --script tests/defense.gd
const Kitchen := preload("res://scripts/kitchen.gd")
const Phase := Kitchen.Phase
var failures := 0
var cases := 0


func check(condition: bool, message: String) -> void:
	cases += 1
	if not condition:
		failures += 1
		printerr("FAIL ",message)


func _initialize() -> void:
	var k := Kitchen.new()
	var a := Vector2i(0,1)
	var b := Vector2i(0,2)
	for i in Kitchen.COLS:
		for j in Kitchen.ROWS:
			var cell := Vector2i(i,j)
			check(Kitchen.cell_at(Kitchen.center(cell)) == cell,"coordinate conversion")
	check(not Kitchen.valid(Kitchen.cell_at(Kitchen.ORIGIN-Vector2.ONE)),"top edge")
	check(not k.build(Vector2i(7,0),0),"right edge")
	check(k.forecast(1) == 3 and k.forecast(3) == 0,"first wave forecast")
	check(k.build(a,0) and k.heat == 120,"build")
	check(not k.build(a,1) and k.heat == 120,"different types")
	check(k.build(a,0) and k.towers[a].star,"upgrade")
	check(not k.build(a,0) and not k.build(b,2),"max level and energy limit")
	check(k.sell(a) and k.heat == 180,"full refund")
	k.build(a,0)
	k.start()
	check(k.sell(a) and k.heat == 150,"partial refund")
	k.step(0.01)
	check(not k.gust(3) and k.gust(1) and not k.gust(1),"gust and cooldown")
	for i in 2000:
		k.step(1.0/60)
	check(k.phase == Phase.LOST and k.lives == 0,"loss when all lanes are empty")
	k = Kitchen.new()
	k.wave = 4
	k.start()
	k.spawn(2,3)
	var king = k.enemies[0]
	king.hp = 601
	k.step(1.0/60)
	check(king.raging and king.speed > 42,"boss second phase")
	king.x = Kitchen.EXIT
	k.step(1.0/60)
	check(k.phase == Phase.LOST and k.lives == 0,"boss breach")
	k = Kitchen.new()
	k.build(a,1)
	k.start()
	for i in 120:
		k.step(1.0/60)
	check(k.enemies[0].slow > 0,"slow")
	k = Kitchen.new()
	k.build(a,2)
	k.start()
	k.spawn(1,0)
	k.spawn(2,0)
	for i in 101:
		k.step(1.0/60)
	check(k.enemies[1].hp < 100,"nearby row splash")
	k = Kitchen.new()
	k.wave = 2
	k.phase = Phase.GIFT
	k.lives = 1
	k.choose(1)
	check(k.heat == 300 and k.lives == 2 and k.phase == Phase.PREP,"honey")
	k.choose(1)
	check(k.heat == 300,"one gift only")
	k.perks = [2,4]
	k.start()
	k.step(0.02)
	k.gust(0)
	check(k.wind_left == 7 and k.enemies[0].freeze == 3,"wind synergy")
	k = Kitchen.new()
	k.perks = [5]
	k.build(a,0)
	k.build(Vector2i(2,1),3)
	k.start()
	check(k.towers[a].shield == 0 and k.towers[Vector2i(2,1)].shield == 180,"front shield")
	play_all()
	print("Checks ",cases," failures ",failures)
	quit(1 if failures else 0)


func play_all() -> void:
	var k := Kitchen.new()
	var placed := [
		[[0,1,0],[0,2,0],[0,1,0]],
		[[0,0,0],[0,3,0]],
		[[1,2,2],[0,3,0]],
		[[1,1,2]],
		[[2,2,1],[4,2,3]],
	]
	for wave in 5:
		for move in placed[wave]:
			check(k.build(Vector2i(move[0],move[1]),move[2]),"wave %d build" % (wave+1))
		k.start()
		var used := false
		var extra := false
		var upgraded := false
		var closest := 2000.0
		for i in 3600:
			k.step(1.0/60)
			if k.phase != Phase.PLAY:
				break
			if not used and k.elapsed >= 7.7:
				used = k.gust([1,2,0,3,2][wave])
			if wave >= 3 and not upgraded and k.heat >= 60:
				upgraded = k.build(Vector2i(0,0 if wave == 3 else 2),0)
			if not extra and k.elapsed >= 10 and k.heat >= 75 and wave >= 2:
				extra = k.build(Vector2i(2,[0,0,0,3,2][wave]),1)
			for e in k.enemies:
				closest = minf(e.x,closest)
		print("Wave ",wave+1," hearts ",k.lives," heat ",k.heat," defeated ",k.defeated," closest ",roundi(closest))
		if wave in [1,3]:
			check(k.phase == Phase.GIFT,"reward after wave %d" % (wave+1))
			k.choose(0)
		if wave < 4:
			check(k.phase == Phase.PREP and k.wave == wave+1,"next wave")
	check(k.phase == Phase.WON and k.defeated == 74 and k.lives == 3,"three-star clear")
