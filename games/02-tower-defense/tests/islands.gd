extends SceneTree
## godot --headless --script tests/islands.gd
const Kitchen := preload("res://scripts/kitchen.gd")
const Unit := Kitchen.Unit
const Cloud := Kitchen.Cloud
const Phase := Kitchen.Phase
var cases := 0
var failed := 0


func check(ok: bool, message: String) -> void:
	cases += 1
	if not ok:
		failed += 1
		printerr("FAIL ",message)


func _initialize() -> void:
	var cell := Vector2i(1,0)
	var k := Kitchen.new(0)
	check(k.boost(cell)==1.3 and k.boost(Vector2i.ZERO)==1.0,"honey tiles")
	k.build(cell,Unit.BEE)
	k.start()
	for i in 181:
		k.step(1.0/60)
	var before := k.heat
	check(k.candy.size()==1 and k.collect(k.candy[0].p),"bee makes honey")
	check(k.heat==before+15 and not k.collect(Kitchen.center(cell)),"only collect once")
	k.drop(Vector2(900,250),15)
	k._weather(5.6)
	check(not k.collect(Vector2(900,250)),"expired")
	k = Kitchen.new(1)
	check(k.forecast(1)==0 and k.forecast(2)==0 and k.forecast(0)>0,"harbor entrances")
	k.spawn(0,Cloud.PUFF)
	k.spawn(2,Cloud.KING)
	for e in k.enemies:
		e.x = 730
	k._march(0.01)
	check(k.enemies[0].row==1 and k.enemies[1].row==2,"crossing and king immunity")
	k.start()
	k.gust(1)
	k.enemies[0].x = 730
	k._march(0.4)
	check(k.enemies[0].row==1,"cross only once")
	k = Kitchen.new(2)
	k.build(cell,Unit.CAT)
	k.start()
	k._weather(5.1)
	check(k.pop_syrup(cell) and not k.pop_syrup(cell),"pop bubble once")
	k._weather(6.6)
	k._weather(3.7)
	check(k.towers[cell].sleep>0,"missed bubble")
	k._weather(5.1)
	check(k.towers[cell].sleep<=0,"wake again")
	k = Kitchen.new(0)
	k.build(cell,Unit.CHICK)
	k.start()
	k.spawn(0,Cloud.HOP)
	k.enemies[0].x = Kitchen.center(cell).x+45
	k._march(0.01)
	check(not k.enemies[0].hopped,"pudding stops jump")
	k.sell(cell)
	k.build(Vector2i(0,0),Unit.CAT)
	k.enemies[0].x = 292.0
	k._march(0.01)
	check(k.enemies[0].hopped,"raccoon jumps")
	k = Kitchen.new(2)
	k.spawn(0,Cloud.SPLIT)
	k.enemies[0].hp = 0
	k._march(0.01)
	check(k.enemies.size()==2 and k.spawned==1,"split leaves schedule intact")
	k.spawn(1,Cloud.OWL)
	k.enemies[0].hp = 12
	k.enemies[2].heal = 0
	k._march(0.01)
	check(k.enemies[0].hp==42,"owl healing")
	k = Kitchen.new(0)
	k.start()
	k.spawn(1,Cloud.STONE)
	k.spawn(2,Cloud.STONE)
	k.spawn(3,Cloud.STONE)
	check(not k.build(Vector2i.ZERO,Unit.CORN) and k.heat==220,"empty burst")
	check(k.build(Vector2i(6,1),Unit.CORN),"edge burst")
	check(k.enemies[0].hp==30 and k.enemies[1].hp==30 and k.enemies[2].hp==260,"burst area")
	check(not k.build(Vector2i(6,1),Unit.CORN) and k.cooldown>0,"burst cooldown")
	k._chain(k.enemies[0],25)
	check(k.enemies[1].hp==12 and k.enemies[2].hp==242,"chain hit")
	k = Kitchen.new(2)
	k.build(cell,Unit.WHALE)
	k.start()
	k.spawn(0,Cloud.STONE)
	k.spawn(0,Cloud.STONE)
	k.enemies[0].x = 560
	k.enemies[1].x = 710
	k._shoot(0.01)
	for i in 60:
		k._fly(1.0/60)
	for e in k.enemies:
		check(e.max_hp-e.hp==29,"pierce each target once")
	for i in 3:
		complete(i)
	print("Island checks ",cases," failures ",failed)
	quit(1 if failed else 0)


func complete(stage: int) -> void:
	var k := Kitchen.new(stage)
	var deck = Kitchen.Routes.PARTY[stage]
	var plan := [[0,1,0],[0,2,0],[1,1,4],[1,2,4],[0,0,0],[0,3,0]]
	for y in [1,2,0,3]:
		plan.append([0,y,Unit.CAT])
	for col in [2,3,2,4]:
		for row in [2,1,0,3]:
			var type: int = [Unit.BEAR,Unit.WHALE,Unit.DEER][stage]
			if col == 3:
				type = Unit.BUNNY
			if col == 4:
				type = Unit.WHALE if stage==2 else Unit.CHICK
			plan.append([col,row,type])
	for wave in 5:
		while not plan.is_empty() and place(k,plan[0],deck):
			plan.pop_front()
		k.start()
		for frame in 3600:
			k.step(1.0/60)
			if k.phase != Phase.PLAY:
				break
			if frame%60==0:
				for honey in k.candy.duplicate():
					k.collect(honey.p)
				k.pop_syrup(k.syrup_cell)
				if not plan.is_empty() and place(k,plan[0],deck):
					plan.pop_front()
			for e in k.enemies:
				if e.x<526:
					k.gust(e.row)
		if k.phase == Phase.GIFT:
			k.choose(0)
		if k.phase in [Phase.WON,Phase.LOST]:
			break
	print("Map ",stage+1," hp ",k.lives," defeated ",k.defeated)
	check(k.phase==Phase.WON and k.lives==3,"recommended team, map %d" % stage)


func place(k: Kitchen, move: Array, deck: Array) -> bool:
	return move[2] in deck and k.build(Vector2i(move[0],move[1]),move[2])
