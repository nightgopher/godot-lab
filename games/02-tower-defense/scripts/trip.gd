extends "res://scripts/characters.gd"
## 选岛、组队和星级记录。牌组顺序也是实战快捷键的顺序。
const Kitchen := preload("res://scripts/kitchen.gd")
const Routes := Kitchen.Routes
const START_TRIP := Rect2(767,633,337,73)
const CLASSIC := Rect2(96,640,163,54)
const RECOMMEND := Rect2(276,640,164,54)
const RETURN := Rect2(491,515,218,45)
const COLORS := [Color("ffdb90"),Color("c8edff"),Color("ffc2d1"),Color("ffec9e"),
		Color("ffe18a"),Color("dbbdff"),Color("b3ebf4"),Color("ffb59e")]
var score_path := "user://bakery_stars.cfg"
var picking := true
var island := 0
var deck: Array = Routes.PARTY[0].duplicate()
var best := [0,0,0]
var hover_text := ""
var save_scores := true


func load_stars() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(score_path) == OK:
		for i in 3:
			best[i] = clampi(int(cfg.get_value("stars",str(i),0)),0,3)


func award(stage: int, stars: int) -> void:
	if stage < 0 or stars <= best[stage]:
		return
	best[stage] = stars
	if save_scores:
		var cfg := ConfigFile.new()
		for i in 3:
			cfg.set_value("stars",str(i),best[i])
		if cfg.save(score_path) != OK:
			push_warning("星级记录保存失败")


func route_rect(i: int) -> Rect2:
	return Rect2(62+366*i,102,344,196)


func snack(i: int) -> Rect2:
	return Rect2(56+137*i,381,128,175)


func postcard(i: int, over: bool, t: float) -> void:
	var r := route_rect(i)
	var x := r.get_center().x
	var y := r.position.y-(6 if over else 0)
	var sky: Color = [Color("82d8ea"),Color("ffa87d"),Color("4e497f")][i]
	var land: Color = [Color("9dd568"),Color("4ab8d2"),Color("9184c9")][i]
	box(x-172,y+7,344,196,22,INK)
	box(x-172,y,344,196,22,GOLD if island==i else PAPER,INK,3)
	box(x-165,y+7,330,115,18,sky)
	dot(x+85,y+45,24,CREAM_NIGHT)
	if i == 2:
		dot(x+94,y+39,21,sky)
		for j in 15:
			star(x-126+fmod(123*j,266),y+23+fmod(41*j,57),3+j%3,PAPER,Color.TRANSPARENT,4)
	else:
		for k in [-94,64]:
			oval(x+k,y+60,44,8,PAPER)
			dot(x+k-16,y+52,15,PAPER)
			dot(x+k,y+48,18,PAPER)
	box(x-165,y+86,330,37,12,land)
	for j in 7:
		var px := x-134+j*44
		if i==0:
			dot(px,y+90,19,land)
			flower(px,y+105,4,PAPER)
		elif i==1:
			arc(px,y+85,17,0,PI,ICE,3)
		else:
			box(px-12,y+66+j%3*7,30,37,5,Color("665484"))
			box(px-17,y+65+j%3*7,40,9,4,PLUM)
			for m in 3:
				box(px-6+m*8,y+78+j%3*7,4,8,1,GOLD)
	match i:
		0: mill(x-53,y+85,0.85,t*0.31)
		1: lighthouse(x-60,y+81,0.79)
		2:
			lantern(x-61,y+45+sin(t)*3,0.77)
			lantern(x-17,y+39+cos(t)*3,0.47)
	buddy([4,6,5][i],Vector2(x+26,y+75),1.20,t+i)
	cloudling(4+i,Vector2(x+114,y+84),t+i,false,false,0.83)
	box(x-156,y+15,48,30,12,INK)
	label("0%d" % (i+1),x-132,y+30,19,PAPER)
	label(Routes.NAMES[i],x-62,y+144,24)
	for j in 3:
		star(x+61+j*31,y+144,14,GOLD if best[i]>j else Color("ede0cc"),COCOA)
	label(Routes.NOTES[i],x,y+174,17,INK,false)
	if island==i:
		poly([Vector2(x-14,y+206),Vector2(x+14,y+206),Vector2(x,y+219)],INK)


func travel_screen(t: float, mouse: Vector2, muted: bool) -> void:
	draw_rect(Rect2(0,0,1200,750),Color("92dcef"))
	for i in 8:
		var x := 105+i*150+sin(t*0.25+i)*20
		dot(x,247,102,Color("fff9e9"))
		dot(x+60,229,69,Color("fff9e9"))
	box(0,229,1200,521,0,Color("fff9e9"))
	box(0,322,1200,289,0,Color("fbe5c4"))
	buddy(0,Vector2(99,52),1.15,t)
	label("云朵面包房",272,48,39)
	box(408,28,161,42,19,TEAL)
	label("海岛巡游季",488,49,21,PAPER)
	star(908,47,19,GOLD,INK)
	label("%d / 9" % (best[0]+best[1]+best[2]),967,46,23)
	pill(Rect2(1035,22,112,46),"静音" if muted else "音乐开",PAPER,mouse)
	for i in 3:
		postcard(i,route_rect(i).has_point(mouse),t)
	label("出发阵容",118,349,24)
	box(197,333,84,33,17,INK)
	label("%d / 6" % deck.size(),239,349,19,GOLD)
	var note := "点击已选卡退回，再挑一张换上"
	for i in 8:
		var r := snack(i)
		var over := r.has_point(mouse)
		var x := r.get_center().x
		var y := r.position.y-(6 if over else 0)
		var n := deck.find(i)
		var u = Kitchen.UNITS[i]
		box(x-64,y+5,128,175,16,INK)
		box(x-64,y,128,175,16,COLORS[i] if n>=0 else Color("f6f1df"),INK,3)
		if n>=0:
			box(x-58,y+6,116,163,12,Color.TRANSPARENT,WHITE,3)
		dot(x-45,y+19,15,TEAL if n>=0 else Color("e5d5bb"),INK,1.8)
		label(str(n+1) if n>=0 else "+",x-45,y+19,17,PAPER if n>=0 else INK)
		buddy(i,Vector2(x,y+63),1.13,t+i)
		label(u.name,x,y+116,20)
		label(u.role,x-29,y+147,16,COCOA)
		flame(x+5,y+147,8)
		label(str(u.cost),x+32,y+147,16)
		if over:
			note = u.name+"   ·   "+Routes.CARDS[i]
	label(note,601,347,20,COCOA)
	label("可直接用推荐阵容开局",1014,347,17,COCOA,false)
	label(hover_text if hover_text else "数字是出战快捷键顺序    ·    鼠标扫过金色蜂蜜收热力    ·    每座岛守五波",600,585,18,INK)
	pill(CLASSIC,"经典模式",PAPER,mouse)
	pill(RECOMMEND,"推荐阵容",Color("b4ebd5"),mouse)
	label("已选  "+Routes.NAMES[island],607,668,22)
	pill(START_TRIP,"出发！    ▶" if deck.size()==6 else "还需选 %d 张" % (6-deck.size()),RED if deck.size()==6 else Color("c9bcae"),mouse,28)


func pill(r: Rect2, text: String, color: Color, mouse: Vector2, size := 19) -> void:
	box(r.position.x,r.position.y+5,r.size.x,r.size.y,19,INK)
	box(r.position.x,r.position.y,r.size.x,r.size.y,19,color.lightened(0.12) if r.has_point(mouse) else color,INK,3)
	label(text,r.get_center().x,r.get_center().y,size,WHITE if color == RED else INK)
