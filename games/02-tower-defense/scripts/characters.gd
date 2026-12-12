extends "res://scripts/paint.gd"
## 用局部坐标绘制角色。卡牌、棋盘和鼠标预览复用同一套造型。
const CREAM := Color("fff1c4")
const TOAST := Color("f4a44d")
const PINK := Color("ff9d95")
const ICE := Color("9fe7ff")
const BERRY := Color("f75574")
const PLUM := Color("7a4264")
const FLAVORS := [Color("ffb43d"), ICE, BERRY, GOLD, GOLD, Color("b378ee"), Color("54e3ff"), GOLD]


func face(w: float, y: float, blink: bool) -> void:
	for i in [-1,1]:
		oval(i*(w+5),y+5,5,2.8,PINK)
		if blink:
			line(i*w-2,y,i*w+2,y,INK,2.2)
		else:
			oval(i*w,y,2.8,4.1,INK)
			dot(i*w-0.6,y-1.6,1,WHITE)
	arc(-2.5,y+3,2.6,0,PI,INK,1.7)
	arc(2.5,y+3,2.6,0,PI,INK,1.7)


func buddy(type: int, pos: Vector2, s: float, t: float, hop := 0.0, starry := false) -> void:
	var lift := sin(hop * PI)*6
	var blink := fmod(t,4.6) > 4.43
	draw_set_transform(pos,0,Vector2.ONE*s)
	oval(0,31,33,7,Color("384a593d"))
	draw_set_transform(pos + Vector2(0,-lift*s), sin(t*2)*0.034,Vector2(s*(1-hop*0.09),s*(1+hop*0.09)))
	for i in [-1,1]:
		oval(i*12,27,8,5,TOAST,INK)
	var body: Color = [CREAM,WHITE,Color("b96b51"),GOLD,GOLD,Color("bc89ef"),Color("5097ed"),RED][type]
	oval(0,14,22,15,body,INK)
	oval(0,18,13,9,PAPER)
	for i in [-1,1]:
		oval(i*19,15,6,7,body,INK,2)
	match type:
		0:
			# 烤成猫耳形的吐司，带两道焦糖纹
			for i in [-1,1]:
				poly([Vector2(i*27,-10),Vector2(i*24,-36),Vector2(i*6,-24)],TOAST,INK,3)
				poly([Vector2(i*23,-17),Vector2(i*22,-31),Vector2(i*13,-23)],PINK)
			box(-30,-27,60,43,16,TOAST,INK,3)
			box(-25,-22,50,33,12,CREAM)
			for x in [-6,3]:
				line(x,-24,x+2,-19,TOAST,4)
			face(11,-7,blink)
			for i in [-1,1]:
				line(i*21,-4,i*31,-7,INK,1.8)
				line(i*22,0,i*31,2,INK,1.8)
			box(-13,13,26,7,3,RED,INK,2)
			dot(0,19,4,GOLD,INK,1.7)
		1:
			for i in [-1,1]:
				oval(i*12,-25,8,17,WHITE,INK,2.8)
				oval(i*12,-26,3.4,11,ICE)
			oval(0,-4,26,20,WHITE,INK,3)
			face(10,-5,blink)
			box(-18,11,36,9,4,BLUE,INK)
			box(6,16,9,12,3,ICE,INK)
			star(-16,-20,8,ICE,TEAL,4)
		2:
			for i in [-1,1]:
				dot(i*21,-19,10,body,INK)
				dot(i*21,-19,5,PINK)
			oval(0,-4,28,22,body,INK,3)
			oval(0,1,12,8,CREAM)
			face(12,-6,blink)
			oval(0,-1,3.6,2.4,INK)
			dot(0,-25,10,BERRY,INK)
			for i in [-1,1]:
				oval(i*5,-35,5,3,Color("75ba66"),INK,1.6)
				dot(i*4,-24,1.3,CREAM)
			star(0,20,7,BERRY,INK)
		3:
			for i in [-1,1]:
				oval(i*26,9,9,8,CREAM,INK)
			box(-29,-23,58,46,16,GOLD,INK,3)
			box(-28,-24,56,18,9,Color("c66a43"),INK,2)
			oval(0,-23,26,7,Color("ea8750"),INK)
			oval(-7,-24,10,2.3,CREAM)
			dot(6,-32,7,RED,INK)
			line(6,-37,9,-41,TEAL,2)
			face(12,2,blink)
			oval(0,7,6,3.6,Color("ff8536"),INK,1.7)
		4:
			for i in [-1,1]:
				oval(i*23,6+sin(t*16)*4,11,15,Color("d3f9ff"),INK)
				line(i*9,-21,i*16,-33,INK,3)
				dot(i*16,-33,4,COCOA,INK)
			oval(0,-5,26,23,GOLD,INK,3)
			oval(0,-3,21,16,CREAM,COCOA,1.5)
			face(10,-5,blink)
			for y in [16,23]:
				line(-12,y,12,y,INK,4)
			flower(18,-21,5,PAPER)
		5:
			for i in [-1,1]:
				line(i*11,-19,i*17,-39,INK,6)
				line(i*14,-29,i*24,-33,INK,6)
				line(i*11,-19,i*17,-39,GOLD,3)
				line(i*14,-29,i*24,-33,GOLD,3)
				oval(i*25,-16,9,6,body,INK)
			oval(0,-3,25,22,body,INK,3)
			oval(0,1,21,14,Color("fff0f8"))
			face(10,-4,blink)
			star(0,-17,9,GOLD,INK,4)
			dot(0,17,5,GOLD,INK)
		6:
			for i in [-1,1]:
				oval(i*28,7,10,6,body,INK)
				oval(i*7,-27,8,5,ICE,INK)
				dot(i*13,-35,3,ICE,TEAL,1.6)
			oval(0,-4,30,23,body,INK,3)
			oval(0,6,24,11,ICE)
			face(13,-4,blink)
			oval(-10,-19,7,3,Color("94e6ff"))
			box(-15,15,30,6,3,TEAL,INK)
		7:
			poly([Vector2(-24,-11),Vector2(24,-11),Vector2(17,28),Vector2(-17,28)],RED,INK,3)
			for x in [-10,0,10]:
				line(x,-9,x*0.74,24,PAPER,5)
			for i in 7:
				dot(cos(TAU*i/7)*21,-16+sin(TAU*i/7)*12,10,CREAM,INK)
			oval(0,-15,25,14,CREAM)
			face(10,-14,blink)
			star(0,13,10,GOLD,INK)
	if starry:
		star(26,-24,13,GOLD,INK)
		star(27,-26,5,PAPER,Color.TRANSPARENT,4)
	draw_set_transform(Vector2.ZERO)


func cloudling(type: int, pos: Vector2, t: float, cold: bool, flash: bool, size := 1.0) -> void:
	var s: float = [0.91,0.77,1.06,1.22,0.92,1.05,0.96,0.53][type] * size
	var body: Color = [Color("9685d7"),Color("ef80a0"),Color("597395"),Color("7754a9"),Color("c47b50"),Color("ffb1ba"),Color("569a89"),Color("ffb1ba")][type]
	if cold:
		body = body.lerp(ICE,0.66)
	if flash:
		body = Color("fff1ce")
	draw_set_transform(pos,0,Vector2.ONE*s)
	oval(0,28,28,6,Color("37466448"))
	var flap := sin(t*11)
	draw_set_transform(pos + Vector2(0,sin(t*5)*3*s), sin(t*4)*0.052,Vector2.ONE*s)
	for i in [-1,1]:
		var y := flap*7
		poly([Vector2(i*20,-5),Vector2(i*40,y-12),Vector2(i*36,y+3),Vector2(i*27,y+10),Vector2(i*17,9)],body,INK,2.5)
		line(i*29,y*0.6+2,i*35,y-2,PAPER,2)
	for i in [-1,1]:
		dot(i*12,16,8,PLUM,INK)
	oval(0,0,28,23,body,INK,3)
	dot(-12,-14,12,body,INK)
	dot(6,-18,12,body,INK)
	oval(0,-6,25,16,body)
	oval(-3,2,21,14,Color("453558"))
	for i in [-1,1]:
		oval(i*10-3,1,3.5,6,GOLD if type == 3 else PAPER)
		dot(i*10-3,0,1.2,WHITE)
		if type >= 2:
			line(i*4-3,-2,i*15-3,-8,INK,4)
	arc(-3,10,3,PI,TAU,Color("ef9da4"),2)
	match type:
		0:
			oval(6,-24,5,2,Color("c7b9ff"))
		1:
			box(-26,-19,53,9,4,RED,INK)
			poly([Vector2(21,-16),Vector2(44,-21+flap*3),Vector2(38,-11),Vector2(45,-6),Vector2(22,-10)],RED,INK)
			star(-9,-15,7,GOLD,INK,4)
		2:
			box(-28,-31,56,23,11,Color("7795b1"),INK,3)
			box(-31,-18,62,10,4,Color("bbd6dc"),INK,3)
			for i in [-1,1]:
				dot(i*21,-13,2.2,INK)
			box(-5,-31,10,23,3,Color("d8edf0"),INK)
		3:
			poly([Vector2(-20,-17),Vector2(-25,-37),Vector2(-10,-28),Vector2(0,-43),Vector2(10,-28),Vector2(24,-37),Vector2(20,-17)],GOLD,INK,3)
			box(-22,-22,44,8,4,Color("ffa448"),INK)
			dot(0,-25,5,BERRY,INK)
		4:
			for i in [-1,1]:
				poly([Vector2(i*25,-10),Vector2(i*22,-33),Vector2(i*6,-19)],body,INK)
			oval(-3,-3,24,12,CREAM,INK)
			for i in [-1,1]:
				oval(i*10-3,-3,10,8,INK)
				dot(i*10-5,-4,3,PAPER)
			oval(-3,3,4,3,INK)
			box(-22,12,43,8,4,RED,INK)
		5,7:
			for i in [-1,1]:
				oval(10*i,-21,12,10,body,INK)
				oval(i*24,0,9,11,body,INK)
			star(0,-21,9,PAPER,PLUM,4)
			arc(-3,5,4,0,PI,PINK)
		6:
			for i in [-1,1]:
				dot(i*12-2,-2,12,CREAM,INK)
				dot(i*12-4,-2,6,INK)
				dot(i*12-6,-4,2,WHITE)
			poly([Vector2(-9,3),Vector2(4,3),Vector2(-2,10)],GOLD,INK)
			box(-16,-31,32,17,6,PAPER,INK)
			line(-5,-23,5,-23,TEAL,4)
			line(0,-28,0,-18,TEAL,4)
	if cold:
		star(20,14,9,WHITE,BLUE,4)
	draw_set_transform(Vector2.ZERO)
