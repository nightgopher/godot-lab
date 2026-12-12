extends Node2D
## 面包房的绘图工具。所有尺寸都以 1200 × 750 为基准。
const INK := Color("533746")
const COCOA := Color("7d4d40")
const PAPER := Color("fff7dc")
const GOLD := Color("ffca51")
const RED := Color("eb6250")
const TEAL := Color("207975")
const BLUE := Color("5bb8dd")
const SHADOW := Color("502f4430")
const WHITE := Color.WHITE
var font := SystemFont.new()
var bold := SystemFont.new()


func _init() -> void:
	font.font_names = PackedStringArray(["Hiragino Sans GB", "PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	bold.font_names = font.font_names
	bold.font_weight = 700


func label(s: String, x: float, y: float, size: int, color: Color = INK, heavy := true) -> void:
	var f := bold if heavy else font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(roundf(x - w / 2), roundf(y + (f.get_ascent(size) - f.get_descent(size)) / 2))
	if heavy and size >= 18:
		draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 1, Color(color, color.a * (0.65 if size >= 22 else 0.37)))
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func box(x: float, y: float, w: float, h: float, r: float, fill: Color, edge := Color.TRANSPARENT, thick := 2) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(roundi(minf(r, minf(w,h) / 2)))
	if edge.a:
		b.border_color = edge
		b.set_border_width_all(thick)
	draw_style_box(b, Rect2(x, y, w, h))


func dot(x: float, y: float, r: float, fill: Color, edge := Color.TRANSPARENT, thick := 2.5) -> void:
	draw_circle(Vector2(x,y),r,fill,true,-1,true)
	if edge.a:
		draw_circle(Vector2(x,y),r,edge,false,thick,true)


func oval(x: float, y: float, w: float, h: float, fill: Color, edge := Color.TRANSPARENT, thick := 2.5) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		pts.append(Vector2(x,y) + Vector2(w,h) * Vector2.from_angle(TAU*i/32))
	poly(pts,fill,edge,thick)


func poly(pts: PackedVector2Array, fill: Color, edge := Color.TRANSPARENT, thick := 2.5) -> void:
	draw_colored_polygon(pts, fill)
	if edge.a:
		pts.append(pts[0])
		draw_polyline(pts, edge, thick, true)


func line(x: float, y: float, x2: float, y2: float, c: Color, w := 3.0) -> void:
	draw_line(Vector2(x,y), Vector2(x2,y2), c, w, true)
	dot(x,y,w/2,c)
	dot(x2,y2,w/2,c)


func arc(x: float, y: float, r: float, a: float, b: float, c: Color, w := 2.0) -> void:
	draw_arc(Vector2(x,y),r,a,b,24,c,w,true)


func star(x: float, y: float, r: float, fill := GOLD, edge := INK, n := 5) -> void:
	var pts := PackedVector2Array()
	for i in n*2:
		pts.append(Vector2(x,y)+Vector2.from_angle(PI*i/n-PI/2)*r*(1 if i%2==0 else 0.53))
	poly(pts, fill, edge, 2.0)


func heart(x: float, y: float, s: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU*i/48
		pts.append(Vector2(x,y) + Vector2(16*pow(sin(a),3), -13*cos(a)+5*cos(2*a)+2*cos(3*a)+cos(4*a)) * s)
	poly(pts,c,INK,2.5)
	oval(x-s*7,y-s*6,s*3,s*2,Color("ffffffa0"))


func flame(x: float, y: float, r: float) -> void:
	var p := Vector2(x,y)
	var pts := PackedVector2Array()
	for off in [Vector2(-0.96,0.14),Vector2(-0.75,-0.64),Vector2(-0.53,-0.32),Vector2(0,-1.32),Vector2(0.44,-0.8),Vector2(0.53,-0.31),Vector2(0.77,-0.56),Vector2(0.96,0.14)]:
		pts.append(p+off*r)
	for i in 16:
		pts.append(p+Vector2(0,0.14*r)+Vector2.from_angle((i+1)*PI/17)*r*0.96)
	poly(pts,Color("ff8341"),COCOA,2.1)
	oval(x,y+r*0.47,r*0.5,r*0.55,GOLD)
	dot(x,y+r*0.67,r*0.27,PAPER)


func flower(x: float, y: float, s: float, c: Color) -> void:
	for i in 5:
		var p := Vector2(x,y) + Vector2.from_angle(i*TAU/5)*s
		dot(p.x,p.y,s*0.7,c)
	dot(x,y,s*0.75,GOLD)


const CREAM_NIGHT := Color("fff3a7")
const ICE_SEA := Color("75d5ef")


func mill(x: float, y: float, s: float, turn := 0.0) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	poly([Vector2(-32,26),Vector2(-18,-39),Vector2(18,-39),Vector2(32,26)],PAPER,COCOA,3)
	poly([Vector2(-27,-33),Vector2(0,-65),Vector2(27,-33)],RED,INK,3)
	box(-8,2,16,24,7,TEAL,INK)
	for i in 4:
		draw_set_transform(Vector2(x,y-31*s),turn+i*PI/2+0.52,Vector2.ONE*s)
		line(0,0,0,-52,COCOA,4)
		box(-10,-54,16,36,4,PAPER,COCOA,2)
		line(-6,-49,-6,-24,GOLD,3)
	draw_set_transform(Vector2.ZERO)
	dot(x,y-31*s,7*s,RED,COCOA)


func lighthouse(x: float, y: float, s: float) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	box(-19,-49,38,78,4,PAPER,INK,3)
	for i in 2:
		box(-18,-38+i*35,36,17,2,RED)
	box(-14,-73,28,22,3,GOLD,INK)
	box(-25,-55,50,8,3,TEAL,INK)
	poly([Vector2(-21,-73),Vector2(0,-90),Vector2(21,-73)],RED,INK)
	draw_set_transform(Vector2.ZERO)


func lantern(x: float, y: float, s: float) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	line(0,-44,0,38,COCOA,4)
	box(-10,-27,20,54,4,GOLD,INK)
	oval(0,0,20,23,RED,INK)
	oval(0,0,11,22,Color("ff9854"))
	star(0,0,10,PAPER,Color.TRANSPARENT,4)
	draw_set_transform(Vector2.ZERO)
