extends "res://scripts/paint.gd"
const Kitchen := preload("res://scripts/kitchen.gd")


var stage := -1


func cloud(x: float, y: float, s: float, c: Color) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	oval(0,0,115,20,c)
	dot(-56,-12,34,c)
	dot(-4,-22,52,c)
	dot(52,-11,33,c)
	draw_set_transform(Vector2.ZERO)


func balloon(x: float, y: float, s: float) -> void:
	draw_set_transform(Vector2(x,y),-0.15,Vector2.ONE*s)
	for i in [-1,1]:
		line(i*18,18,i*7,44,COCOA,1.6)
	box(-10,40,20,13,4,Color("cc7b43"),COCOA)
	oval(0,-5,32,35,Color("fa7658"),COCOA)
	oval(0,-4,21,34,PAPER)
	oval(0,-4,9,34,Color("ff9c70"))
	box(-10,25,20,7,3,GOLD,COCOA)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for y in 120:
		draw_rect(Rect2(0,y*5,1200,5), Color("65c6ec").lerp(Color("fff5d3"),y/120.0))
	cloud(40,181,1.2,Color("fffbef"))
	cloud(285,135,0.62,Color("e3f8ff"))
	cloud(930,147,1.3,Color("fffcec"))
	cloud(1180,205,0.88,Color("effcff"))
	cloud(50,400,2.5,Color("effbfc"))
	cloud(1140,369,1.6,Color("fffefa"))
	balloon(1131,126,0.66)
	for p in [Vector2(106,107),Vector2(136,114),Vector2(160,88),Vector2(845,107),Vector2(874,95)]:
		arc(p.x-6,p.y,7,-2.5,-0.42,Color("559bb8"),2.3)
		arc(p.x+6,p.y,7,-2.72,-0.64,Color("559bb8"),2.3)
	for x in range(-50,1360,100):
		dot(x,565 + sin(x)*38,110,Color("b9e8ec"))
		dot(x+30,638 + cos(x)*33,120,Color("f9fcf1"))
	if stage == 1:
		for i in 10:
			arc(i*118+58,140,36,0,PI,WHITE,2)
		lighthouse(106,128,0.73)
	elif stage == 2:
		for i in 60:
			draw_rect(Rect2(0,i*10,1200,10),Color("383966").lerp(Color("c37dbf"),i/60.0))
		for i in 45:
			star(fmod(13+i*237.4,1200),fmod(i*45.7,147),2+i%4,CREAM_NIGHT,Color.TRANSPARENT,4)
		dot(1140,112,28,CREAM_NIGHT)
		dot(1151,103,23,Color("554774"))
		for i in 3:
			lantern(36+i*55,106+i%2*15,0.63)
	elif stage == 0:
		mill(113,137,0.62)
	# 悬浮岛的面包边、嫩草和棋盘格
	box(22,194,1151,420,65,Color("995339"),INK,4)
	box(17,178,1162,421,61,Color("dc8c4b"),INK,4)
	for i in 28:
		oval(78+i*38,587+sin(i)*4,7,4,Color("eeab62"))
	var base: Color = [Color("b1db6b"),Color("74d4da"),Color("a48bdd")][maxi(stage,0)]
	box(11,159,1175,426,55,base.darkened(0.45),INK,4)
	box(11,148,1175,428,53,base.darkened(0.18),INK,4)
	box(16,153,1165,415,50,base,base.lightened(0.4),4)
	box(179,153,882,422,21,base.darkened(0.39),INK,2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for row in Kitchen.ROWS:
		for col in Kitchen.COLS:
			var c := Kitchen.center(Vector2i(col,row))
			var green := Color("bce785") if (row+col)%2 == 0 else Color("a8dc79")
			if stage == 1:
				green = Color("fae2aa") if (row+col)%2 == 0 else Color("f1ca92")
				if col == 4:
					green = Color("5fc9e0")
			if stage == 2:
				green = Color("928bc9") if (row+col)%2 == 0 else Color("7c78b3")
			if stage == 0 and Vector2i(col,row) in Kitchen.Routes.HONEY:
				green = Color("ffd36a")
			box(c.x-62,c.y-51,124,102,11,green,green.darkened(0.24),2)
			box(c.x-59,c.y-48,118,95,9,green,Color("e7ffab70"),2)
			if stage == 0 and Vector2i(col,row) in Kitchen.Routes.HONEY:
				for i in 3:
					star(c.x-40+i*14,c.y-32,6,PAPER,COCOA,4)
			if stage == 1 and col == 4:
				for j in 3:
					var dir := 1 if row%2==0 else -1
					var v := c.y+dir*(j-1)*19
					line(c.x-15,v-6*dir,c.x,v+4*dir,WHITE,5)
					line(c.x+15,v-6*dir,c.x,v+4*dir,WHITE,5)
				continue
			if stage == 2:
				star(c.x-42,c.y-32,4,Color("d4bfea"),Color.TRANSPARENT,4)
				for j in 5:
					dot(c.x+rng.randf_range(-45,45),c.y+rng.randf_range(-40,40),1.5,Color("dcd1ff77"))
				continue
			if stage == 1:
				for j in 3:
					line(c.x-56,c.y-23+j*25,c.x+56,c.y-23+j*25,Color("c287513b"),2)
				continue
			for i in 4:
				var px := c.x + rng.randf_range(-49,49)
				var py := c.y + rng.randf_range(-38,38)
				oval(px,py,3.5,1.9,Color("82bc6350"))
				if i == 1:
					line(px-3,py-3,px-5,py-7,Color("7cc264"),2.4)
					line(px,py-3,px+2,py-8,Color("7cc264"),2.4)
				if i == 0 and rng.randf()<0.5:
					flower(px,py,2.6,Color("fffad3"))
	for i in 70:
		var x := rng.randf_range(36,164) if i<35 else rng.randf_range(1079,1155)
		var y := rng.randf_range(183,547)
		if stage in [1,2]:
			dot(x,y,2+i%5,Color("ffffff2d"),Color("ffffff60"),1.4)
		elif i%4==0:
			flower(x,y,4,WHITE if i%8==0 else Color("ffb28c"))
		else:
			line(x,y,x-4,y-6,Color("82b955"))
			line(x+2,y,x+4,y-7,Color("82b955"))
	for i in 4:
		var y := 211 + i*102
		oval(1116,y+6,46,26,Color("68955365"))
		oval(1116,y+1,43,25,Color("fff0b1"),Color("cc9c53"),3)
		for j in 2:
			var x := 1101 + j*14
			line(x,y,x+8,y-8,Color("d59c57"),4)
			line(x,y,x+8,y+8,Color("d59c57"),4)
	shop()
	if stage == 2:
		for side in [32,155]:
			lantern(side,330,0.65)
	if stage == 1:
		for pos in [210,520]:
			dot(98,pos,17,RED,INK)
			dot(98,pos,8,ICE_SEA,INK)
			for i in 4:
				arc(98,pos,12,i*PI/2-0.24,i*PI/2+0.24,PAPER,7)
	for i in 15:
		cloud(i*96,658+sin(i*7)*12,0.64,Color("e0eff1"))
	for i in 14:
		cloud(i*101,690+cos(i*4)*15,0.95,Color("fffbeb"))
	draw_rect(Rect2(0,696,1200,54), Color("fffbeb"))


func shop() -> void:
	oval(97,396,78,146,Color("3b6f564c"))
	box(47,180,32,75,6,Color("ce7650"),INK,3)
	box(42,172,42,18,5,Color("f29a64"),INK,3)
	box(34,268,119,237,14,Color("d28c55"),INK,4)
	box(34,268,119,221,14,Color("ffe2a4"),INK,4)
	for y in [330,355,380,405,430,455]:
		line(40,y,147,y,Color("f4c687"),2)
	box(56,369,76,122,33,Color("ad5c42"),INK,4)
	box(63,378,62,112,27,Color("69c6be"),INK,3)
	box(63,419,62,69,4,Color("51a19e"),INK,3)
	box(70,388,48,42,17,Color("563f51"),INK)
	line(94,389,94,428,GOLD)
	line(71,409,116,409,GOLD)
	dot(112,449,5,GOLD,COCOA)
	box(44,483,100,17,7,Color("ecad69"),INK,3)
	box(37,496,114,16,7,Color("ffcf88"),INK,3)
	for side in [-1,1]:
		var x: int = 94+side*57
		box(x-11,460,22,22,5,Color("f08451"),INK)
		dot(x,452,15,Color("5aac6c"),INK)
		flower(x-2,447,5,Color("ffd899"))
	poly([Vector2(15,291),Vector2(66,213),Vector2(119,213),Vector2(172,291)],RED,INK,4)
	for i in 4:
		var x := 57 - i*11
		box(x,215+i*18,187-2*x,24,11,Color("e7694e"),COCOA,3)
		line(x+12,220+i*18,172-x,220+i*18,Color("ff9860"),3)
	box(16,284,156,37,10,Color("ac5c43"),INK,4)
	for i in 7:
		var x := 17+i*22
		box(x,282,23,33,10,PAPER if i%2 else RED,INK,2)
		line(x+5,289,x+17,289,Color("ffffff60"))
	box(46,318,96,41,10,Color("f8bd6c"),INK,3)
	label("面包房",94,338,21)
	# 屋顶的牛角包招牌
	oval(93,247,39,26,PAPER,INK,3)
	for i in 5:
		var x := 93+(i-2)*11
		oval(x,242+pow(i-2,2)*2.2,10,14-abs(i-2)*2,Color("f2a145"),COCOA,2)
		oval(x-2,235+pow(i-2,2)*3,4,2,Color("ffe8a7"))
