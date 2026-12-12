extends Control
const C := preload("res://scripts/catalog.gd")
const GOLD := Color("ffc356")
const FIRE := Color("fc8143")
const BLUE := Color("5be5e3")
const GREEN := Color("b3f989")
const RED := Color("ff7870")
const FG := Color("f1f7fb")
const SOFT := Color("b1c6d6")
const BG := Color("081727f5")
const LAYER := Color("071321dd")
const LINE := Color("385168")
const DARK := Color("0b1a2a")
const CLEAR := Color.TRANSPARENT
const MID := Vector2(640,400)
var g
var font := SystemFont.new()
var bold := SystemFont.new()
var areas := {}


func _ready() -> void:
	font.font_names=PackedStringArray(["Hiragino Sans GB","PingFang SC","Microsoft YaHei","Noto Sans CJK SC","sans-serif"])
	bold.font_names=font.font_names
	bold.font_weight=700


func pick(v: Vector2) -> String:
	for key in areas:
		if areas[key].has_point(v): return key
	return ""


func text(s: String,x: float,y: float,size:=18,color:=FG,align:=0,weight:=false,edge:=false) -> void:
	var f:=bold if weight else font
	var w:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var origin:=Vector2(roundf(x-w*0.5*align),roundf(y+(f.get_ascent(size)-f.get_descent(size))*0.5))
	if edge: draw_string_outline(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("081021d8"))
	if weight: draw_string_outline(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,1,Color(color,0.56))
	draw_string(f,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)


func box(x: float,y: float,w: float,h: float,col: Color,stroke:=CLEAR) -> void:
	draw_rect(Rect2(x,y,w,h),col)
	if stroke.a>0: draw_rect(Rect2(x,y,w,h),stroke,false,1.0)


func mark(p: Vector2,r: float,col: Color,full:=true) -> void:
	var a := PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0),p+Vector2(0,-r)])
	if full: draw_colored_polygon(a,col)
	else: draw_polyline(a,col,2,true)


func dot(p: Vector2,r: float,col: Color) -> void:
	draw_circle(p,r,col,true,-1,true)


func circle(p: Vector2,r: float,col: Color,width:=1.0) -> void:
	draw_arc(p,r,0,TAU,64,col,width,true)


func line(x: float,y: float,x2: float,y2: float,col:=LINE,w:=1.0) -> void:
	draw_line(Vector2(x,y),Vector2(x2,y2),col,w,true)


func button(id: String,s: String,x: float,y: float,w: float,h: float,on:=false,solid:=false,sz:=17) -> void:
	var r:=Rect2(x,y,w,h)
	areas[id]=r
	var over:=r.has_point(g.pointer)
	var accent:=GOLD if solid else BLUE
	var fill:=Color("192d41") if not on else Color("143e4c")
	if over: fill=fill.lightened(0.10)
	if solid: fill=GOLD.lightened(0.16) if over else GOLD
	box(x,y,w,h,fill,accent if on or over or solid else LINE)
	if on and not solid: box(x,y,4,h,accent)
	text(s,x+w/2,y+h/2,sz,DARK if solid else BLUE if on else FG,1,solid or on)


func bar(x: float,y: float,w: float,h: float,percent: float,col: Color) -> void:
	box(x,y,w,h,Color("243b4f"))
	box(x,y,w*clampf(percent,0,1),h,col)


func timer(t: float) -> String:
	var n:=ceili(maxf(0,t))
	return "%02d:%02d" % [floori(n/60.0),n%60]


func _draw() -> void:
	if not g: return
	areas.clear()
	match g.state:
		g.State.DOCK: _dock()
		g.State.LANDING:
			box(0,0,1280,74,DARK)
			box(0,675,1280,125,DARK)
			text("着陆序列   /   "+C.PLANETS[g.planet],53,721,26,FG,0,true)
			text("任务编号   "+str(g.mission_seed),54,762,16,BLUE)
			text("空格   跳过",1225,736,18,SOFT,2)
			bar(0,674,1280,4,1.0-g.transition/3.5,GOLD)
		g.State.RUN: _combat()
		g.State.LEAVING:
			box(0,0,1280,74,DARK)
			box(0,700,1280,100,DARK)
			text("人员已登船    /    正在脱离引力场",640,748,24,BLUE,1,true)
		g.State.RESULT: _result()
	if g.overlay!="":
		areas.clear()
		box(0,0,1280,800,Color("020b18b8"))
		match g.overlay:
			"help": _help()
			"map": _map()
			"pause","confirm": _pause()
			"support": _support()
	if g.hint_left>0 and g.overlay=="":
		var y:=638 if g.state==g.State.RUN else 100
		var x:=640 if g.state==g.State.RUN else 305
		var w:=maxf(300,font.get_string_size(g.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+46)
		box(x-w/2,y-20,w,40,LAYER)
		box(x-w/2,y-20,4,40,GOLD)
		text(g.hint,x,y,19,GOLD,1,true)


func _dock() -> void:
	# 轨道甲板左侧保留完整角色和星球景深。
	box(0,0,1280,57,Color("071320f5"))
	for j in 3:
		var x:=35+j*11
		draw_colored_polygon([Vector2(x,38),Vector2(x+9,18),Vector2(x+16,18),Vector2(x+7,38)],GOLD)
	text("DEEPFRONT",91,28,20,FG,0,true)
	text("远征舰   /   晨星号",260,28,16,SOFT)
	text("V 0.7.0    ·    单人远征",626,28,16,SOFT)
	mark(Vector2(899,28),9,BLUE)
	text("%d  晶片" % g.account.credits,918,28,17,BLUE,0,true)
	button("music","静音中" if g.sound.muted else "声音开",1038,11,91,35)
	button("help","操作  F1",1140,11,106,35)
	box(32,631,539,133,Color("071621e3"))
	box(32,631,6,133,GOLD)
	text("深空远征",58,680,56,FG,0,true)
	text("虫潮",302,681,48,GOLD,0,true)
	text("第 07 远征队    /    已出勤 %d 次    ·    撤离 %d 次" % [g.account.sorties,g.account.wins[0]+g.account.wins[1]+g.account.wins[2]],60,736,17,SOFT)
	box(601,86,645,680,BG,LINE)
	box(601,86,645,3,BLUE)
	for i in 3:
		button("panel_%d" % i,["远征任务","轨道支援","晶片研究"][i],624+i*202,109,193,46,g.panel==i,false,19)
	match g.panel:
		0: _mission()
		1: _loadout()
		2: _research()
	line(626,664,1220,664)
	text("当前目的地",626,692,15,SOFT)
	text(C.PLANETS[g.planet],626,724,21,FG,0,true)
	button("deploy","开始远征    ENTER   ›" if g.deck.size()==4 else "请选择四项支援",892,686,328,57,false,g.deck.size()==4,21)


func _mission() -> void:
	text("01   选择星球",626,187,19,FG,0,true)
	button("risk","危境  ×1.5" if g.hard else "新手护航  ⇄" if g.escort else "标准难度  ⇄",1060,170,157,36,g.hard)
	for i in 3:
		var x:=626+i*201
		var p:=Vector2(x+96,268)
		button("planet_%d" % i,"",x,220,191,150,g.planet==i)
		var tint:=Color(C.THEMES[i])
		for j in 12:
			dot(Vector2(x+19+(j*79)%152,231+(j*31)%64),1.1,Color("7996b5"))
		dot(p,34,tint.darkened(0.38))
		dot(p+Vector2(-4,-4),30,tint)
		for j in range(3):
			draw_arc(p+Vector2(j*4-12,3),17+4*j,-1.24,0.8,15,tint.lightened(0.19),2,true)
		if i!=1:
			draw_set_transform(p,-0.28,Vector2(1,0.18))
			draw_arc(Vector2.ZERO,50,-0.76,3.87,38,tint.lightened(0.4),4,true)
			draw_set_transform(Vector2.ZERO)
		text(C.PLANETS[i],x+96,320,18,FG,1,true)
		text(C.WEATHER[i]+"   ·   "+str(g.account.wins[i])+" 胜",x+96,348,15,SOFT,1)
	text("02   回收失联勘探队的数据",626,403,19,FG,0,true)
	text("辅助瞄准 · 脱战回血" if g.escort else "强化虫群 · 一次重部署" if g.hard else "两次重部署",1217,403,15,BLUE,2)
	text(["接通中继塔    ›    取回数据    ›    清除虫后    ›    登船撤离","连接三座中继塔    ›    取回数据    ›    清除虫后    ›    撤离","接通中继塔    ›    重启科研基地    ›    清除虫后    ›    撤离"][g.planet],627,440,18,GOLD)
	text("03   初始装备",626,488,19,FG,0,true)
	for i in 3:
		var x:=626+201*i
		button("tool_%d" % i,C.EQUIP[i],x,514,191,45,g.selected==i)
		text(C.DESCRIPTION[i],x+96,579,15,SOFT,1)
	var selected:=PackedStringArray()
	for id in g.deck: selected.append(C.SUPPORT[id])
	text("支援    "+"  /  ".join(selected),627,628,16,BLUE)


func _loadout() -> void:
	text("带走四个轨道舱     %d / 4" % g.deck.size(),626,191,21,FG,0,true)
	text("选中后再点一次可卸下",1217,191,16,SOFT,2)
	for i in 8:
		var x:=626+i%2*302
		var y:=223+floori(i/2.0)*101
		var slot: int=g.deck.find(i)
		button("support_%d"%i,"",x,y,289,87,slot>=0)
		text(str(slot+1) if slot>=0 else "＋",x+24,y+26,19,BLUE if slot>=0 else SOFT,1,true)
		text(C.SUPPORT[i],x+48,y+26,19,FG,0,true)
		text(str(C.COOLDOWN[i])+" s",x+270,y+26,16,GOLD,2)
		text(C.HINT[i],x+18,y+60,16,SOFT)
	text("任务中按 Q 暂停选取，再按 1 – 4 呼叫。",627,638,16,BLUE)


func _research() -> void:
	text("永久升级",626,194,23,FG,0,true)
	text("可用晶片   %d" % g.account.credits,1217,194,18,BLUE,2)
	for i in 4:
		var y:=224+i*95
		var level: int=g.account.levels[i]
		box(626,y,592,83,Color("15283b"))
		text(C.RESEARCH[i],646,y+25,19,FG,0,true)
		text(C.PERKS[i],646,y+56,16,SOFT)
		for j in 3: box(901+j*29,y+35,22,11,BLUE if j<level else LINE)
		var cost:=12+level*14
		button("upgrade_%d" % i,"已满级" if level==3 else "升级    %d" % cost,1016,y+17,185,49,false,level<3 and g.account.credits>=cost)
	text("采集样本、回收货舱或完成任务可得晶片。撤离失败保留 35%。",627,632,16,SOFT)


func _combat() -> void:
	var state: Dictionary = g.objective()
	var boss: Dictionary = g.swarm.queen
	var active:=not boss.is_empty()
	var focus: Vector3=state.pos
	if state.id==2 and active: focus=boss.p
	var distance: int=roundi(g.pos.distance_to(focus))
	if g.damage_flash>0:
		var danger:=Color(1,0.19,0.1,g.damage_flash*0.44)
		for i in 4:
			draw_rect(Rect2(i*10,i*10,1280-i*20,800-i*20),danger,false,19)
		var v: Vector3=g.hurt_dir.rotated(Vector3.UP,-g.yaw)
		var a:=atan2(v.z,v.x)
		draw_arc(MID,71,a-0.32,a+0.32,16,RED,5,true)
	for e in g.swarm.bugs:
		var pos: Vector3=e.rig.root.position+Vector3.UP*(e.size*1.41)
		if e.hp<=0 or g.camera.is_position_behind(pos): continue
		var v: Vector2=g.camera.unproject_position(pos)
		var d: float=e.p.distance_to(g.pos)
		if d>47 or v.y<80 or v.y>668: continue
		if e.action=="tunnel":
			var above: Vector3=e.p+Vector3.UP*0.5
			v=g.camera.unproject_position(above)
			text("地穴",v.x,v.y,15,RED,1,true,true)
		elif e.notice>0 or e.elite or e.freeze>0 or (e.k==5 and d<18):
			if e.k==7: continue
			var col:=BLUE if e.freeze>0 else GOLD if e.elite else RED
			text(("精英 " if e.elite else "")+C.SPECIES[e.k],v.x,v.y-14,14,col,1,true,true)
			bar(v.x-28,v.y,56,4,e.hp/e.max_hp,col)
	for o in g.land.points:
		if o.done or is_same(o,state) or o.id==3: continue
		var d: float=g.pos.distance_to(o.pos)
		if d<19 and not g.camera.is_position_behind(o.pos):
			var pt: Vector2=g.camera.unproject_position(o.pos+Vector3.UP*2.1)
			if pt.y>106 and pt.y<590 and pt.x>53 and pt.x<1220:
				text(o.title,pt.x,pt.y,16,FG,1,true,true)
	_marker(focus,state.title,distance)
	box(26,25,307,142,LAYER)
	box(26,25,4,142,GOLD)
	text("主任务    %d / 3" % g.tasks,46,49,18,GOLD,0,true)
	text(timer(g.elapsed),310,49,17,SOFT,2)
	for i in 3:
		var o: Dictionary=g.land.points[i]
		if i==0 and g.planet==1 and g.relays<3:
			for tower in g.land.points:
				if tower.id==0 and not tower.done:
					o=tower
					break
		var y:=83+i*31
		mark(Vector2(53,y),6,GREEN if o.done else GOLD if o.active else SOFT,o.done or o.active)
		var s: String=["接通中继塔","回收数据舱","清除虫后"][i]
		if i==0 and g.planet==1: s="中继网络   %d / 3" % g.relays
		if i==1 and g.planet==2: s="重启科研基地"
		if o.active and o.id in [0,1]: s="保护信号   %d 秒" % ceili(o.delay)
		text(s,71,y,16,GREEN if o.done else FG)
		text("完成" if o.done else str(roundi(o.pos.distance_to(g.pos)))+" m",312,y,15,GREEN if o.done else SOFT,2)
	for o in g.land.points:
		if o.id in [0,1] and o.active and o.pos.distance_to(g.pos)>18:
			text("返回"+o.title+" 18 米内继续连接",26,191,17,GOLD,0,true,true)
			break
	if active:
		box(424,28,432,57,LAYER)
		text("虫后   /   阶段 %d" % boss.phase,441,47,18,FG,0,true)
		text("%d%%" % ceili(boss.hp/boss.max_hp*100),840,47,16,RED,2)
		bar(442,65,396,7,boss.hp/boss.max_hp,RED)
	elif g.extract>=0:
		box(438,25,404,63,LAYER)
		text("运输机进场   "+timer(g.extract) if g.extract>0 else "舱门已开启   /   按住 E 登船",640,51,21,GOLD,1,true)
		bar(454,75,372,4,1.0-g.extract/90.0,BLUE)
	else:
		box(464,22,352,45,LAYER)
		for i in range(-4,5): line(640+i*38,24,640+i*38,30,SOFT,1)
		var deg:=wrapi(roundi(-rad_to_deg(g.yaw)),0,360)
		text("%03d°   %s" % [deg,["北","东北","东","东南","南","西南","西","西北"][roundi(deg/45.0)%8]],640,46,18,FG,1,true)
	_radar()
	_reticle()
	box(24,682,305,94,LAYER)
	text("生命  %d" % ceili(g.hp),43,703,18,FG,0,true)
	text("重部署 × %d" % g.lives,311,703,16,GOLD,2)
	bar(44,723,266,11,g.hp/g.max_hp,RED if g.hp<40 else GREEN)
	bar(44,742,266,5,g.stamina/g.max_stamina,BLUE)
	text("体力",44,762,13,SOFT)
	text("晶片  %d    /    清除  %d" % [g.samples,g.kills],310,762,14,SOFT,2)
	box(957,682,298,94,LAYER)
	text("%d   %s" % [g.chosen+1,C.EQUIP[g.chosen]],977,705,17,FG,0,true)
	text("R  充能",1235,705,15,SOFT,2)
	text("%02d" % g.cells[g.chosen],977,744,32,GOLD if g.cells[g.chosen]<=4 else FG,0,true)
	text("/ %02d" % C.CAP[g.chosen],1031,750,18,SOFT)
	text("能量芯 × %d" % g.charges if g.charges else "慢速再生",1236,750,17,BLUE,2)
	for i in 4:
		var x:=365+i*140
		var cd: float=g.cooldown[i]
		box(x,704,132,69,LAYER)
		box(x,704,132,3,BLUE if cd<=0 else LINE)
		text(C.SUPPORT[g.deck[i]],x+66,726,16,FG,1,true)
		text("%d s" % ceili(cd) if cd>0 else "就绪",x+66,753,15,SOFT if cd>0 else BLUE,1)
	text("Q  轨道支援    ·    Tab  地图    ·    Esc  暂停",641,684,16,FG,1,true,true)
	if g.dead:
		box(0,338,1280,124,LAYER)
		text("正在重新部署   %d" % ceili(g.revive),640,396,30,GOLD,1,true)
	elif not g.closest.is_empty():
		var o: Dictionary=g.closest
		var verb: String=["接通","重启" if g.planet==2 else "回收","唤醒虫后","登机" if g.extract==0 else "呼叫运输机","修复","救援","搜索","采集","净化"][o.id]
		box(467,531,346,57,LAYER)
		var prompt: String=verb if o.id in [2,3] else verb+"    "+o.title
		text("按住 E    "+prompt,640,555,19,FG,1,true)
		bar(475,578,330,5,o.progress,GOLD)
	elif g.elapsed<14 and not g.firing and not g.aiming:
		text("WASD 移动   ·   Shift 冲刺   ·   空格飞扑   ·   鼠标左键攻击   ·   F1 帮助",640,587,17,FG,1,true,true)
	if g.pos.length()>115: text("已到达探索边界",640,158,19,GOLD,1,true,true)
	var row:=0
	for a in g.orders:
		if a.life<1: continue
		box(28,226+row*32,170,29,LAYER)
		text(C.SUPPORT[a.kind]+"   %ds" % ceili(a.life),40,241+row*32,16,BLUE)
		row+=1


func _marker(p: Vector3,name_id: String,distance: int) -> void:
	if distance<5: return
	var behind: bool=g.camera.is_position_behind(p)
	var pos: Vector2=g.camera.unproject_position(p+Vector3.UP*3.7)
	if behind or pos.x<97 or pos.x>1183 or pos.y<111 or pos.y>590:
		var rel: Vector3=(p-g.pos).rotated(Vector3.UP,-g.yaw)
		var x:=1185 if rel.x>0 else 95
		pos=Vector2(x,394)
		if not behind and absf(rel.x)<-rel.z*0.6: pos=Vector2(640,140 if pos.y<111 else 541)
		else: text("▶" if x>640 else "◀",x+(50 if x>640 else -50),pos.y,21,GOLD,1,true,true)
	mark(pos,13,DARK)
	mark(pos,11,GOLD,false)
	dot(pos,3,GOLD)
	text(name_id+"  %dm" % distance,pos.x,pos.y-28,16,GOLD,1,true,true)


func _reticle() -> void:
	var spread: float=6.0+g.shot_timer*12.0+(0 if g.aiming else 4)
	for i in 4:
		var d:=Vector2.from_angle(i*PI/2)
		draw_line(MID+d*spread,MID+d*(spread+8),DARK,4,true)
		draw_line(MID+d*spread,MID+d*(spread+8),FG,2,true)
		if g.hit>0:
			var u:=d.rotated(PI/4)
			draw_line(MID+u*9,MID+u*17,GOLD if g.critical else FG,3,true)
	dot(MID,3,DARK)
	dot(MID,1.8,FG)
	if g.recharge>0:
		draw_arc(MID,28,-PI/2,-PI/2+TAU*(1.0-g.recharge/(C.CHARGE[g.chosen]*(1 if g.charges>0 else 2.3))),38,BLUE,3,true)
		text("充能",640,447,16,BLUE,1,true,true)


func _radar() -> void:
	var c:=Vector2(1163,113)
	dot(c,86,LAYER)
	for r in [43,81]: circle(c,r,LINE)
	line(1082,113,1244,113)
	line(1163,32,1163,194)
	var scale_factor:=1.38 if g.radar else 2.25
	for e in g.swarm.bugs:
		var u: Vector3=(e.p-g.pos).rotated(Vector3.UP,-g.yaw)
		var p:=Vector2(u.x,u.z)*scale_factor
		if p.length()<78: dot(c+p,4 if e.elite or e.k==7 else 2.65,RED)
	var goal: Dictionary=g.objective()
	var v: Vector3=(goal.pos-g.pos).rotated(Vector3.UP,-g.yaw)
	mark(c+(Vector2(v.x,v.z)*scale_factor).limit_length(75),6,GOLD)
	draw_colored_polygon([c+Vector2(0,-8),c+Vector2(-6,6),c,c+Vector2(6,6)],BLUE)
	text(C.WEATHER[g.planet] if g.land.storm>0.45 else C.PLANETS[g.planet],1163,219,16,FG,1,true,true)


func _map() -> void:
	box(71,54,1138,692,BG,LINE)
	var mid:=Vector2(432,401)
	var scale_factor:=2.52
	for i in range(-5,6):
		line(132,401+i*60,732,401+i*60)
		line(432+i*60,101,432+i*60,701)
	circle(mid,298,SOFT)
	text("N",432,83,17,FG,1,true)
	for rock in g.land.blocks:
		dot(mid+Vector2(rock.p.x,rock.p.z)*scale_factor,rock.r*scale_factor,Color("485b6a"))
	for e in g.swarm.bugs:
		if g.radar or e.p.distance_to(g.pos)<38:
			dot(mid+Vector2(e.p.x,e.p.z)*scale_factor,6 if e.k==7 else 3,RED)
	for i in g.land.points.size():
		var o: Dictionary=g.land.points[i]
		var p:=mid+Vector2(o.pos.x,o.pos.z)*scale_factor
		if o.id==7 and not g.radar and g.pos.distance_to(o.pos)>27: continue
		var col:=GREEN if o.done else GOLD if o.id<3 else BLUE
		if o.done and o.id>3: continue
		mark(p,9,col)
		if o.id!=7: text(o.title,p.x,p.y-20,15,col,1,true,true)
		if is_same(g.objective(),o): circle(p,16,GOLD,2)
		if not o.done and (o.id!=3 or g.tasks==3): areas["pin_%d" % i]=Rect2(p-Vector2(16,16),Vector2(32,32))
	var hero:=mid+Vector2(g.pos.x,g.pos.z)*scale_factor
	var dir:=Vector2.UP.rotated(-g.yaw)
	draw_colored_polygon([hero+dir*14,hero+dir.rotated(2.5)*10,hero+dir.rotated(-2.5)*10],FG)
	line(785,97,785,700)
	text("区域地图",824,125,30,FG,0,true)
	text(C.PLANETS[g.planet]+"    /    "+str(g.mission_seed),824,173,18,BLUE)
	text("点击菱形，设为导航点",824,220,18,GOLD)
	var notes:=["金色   主任务 · 绿色   已完成","青色   支线、样本与撤离坪","红点   周围的虫群","修复雷达后可查看全部目标","救援侦察机可获得跟随支援","净化虫巢可以减缓增援","撤离前务必清除虫后"]
	for i in notes.size(): text(notes[i],824,277+i*41,17,SOFT)
	button("pin_-1","自动导航",824,587,330,46)
	button("resume","返回战场   TAB",824,649,330,48,false,true)


func _support() -> void:
	box(250,152,780,482,BG,LINE)
	text("轨道支援",288,202,31,FG,0,true)
	text("时间已暂停   /   Q 返回",991,204,17,BLUE,2)
	text("定点支援投向准星，无目标时落在前方地面。",289,254,17,SOFT)
	for i in 4:
		var x:=289+(i%2)*357
		var y:=299+floori(i/2.0)*127
		var kind: int=g.deck[i]
		var cd: float=g.cooldown[i]
		button("use_%d"%i,"",x,y,340,108,cd<=0)
		text("%d   %s"%[i+1,C.SUPPORT[kind]],x+17,y+30,21,FG,0,true)
		text("%d s"%ceili(cd) if cd>0 else "就绪",x+318,y+30,16,GOLD if cd else GREEN,2)
		text(C.HINT[kind],x+17,y+74,17,SOFT)
	button("resume","取消   Q",495,558,290,49)


func _pause() -> void:
	box(375,132,530,537,BG,LINE)
	if g.overlay=="confirm":
		text("确认结束本次远征？",640,252,27,FG,1,true)
		text("按撤离失败结算，保留 35% 晶片。",640,331,18,SOFT,1)
		button("cancel","继续任务",427,410,426,57,false,true)
		button("giveup","结束并结算",427,494,426,57)
		return
	text("已暂停",640,196,30,FG,1,true)
	button("resume","继续远征   ESC",427,255,426,52,false,true)
	button("music","声音关" if g.sound.muted else "声音开",427,328,202,48)
	button("voice","播报关" if not g.sound.spoken else "播报开",651,328,202,48)
	text("镜头灵敏度",427,411,17,SOFT)
	for i in 4:
		var n: float=[0.65,1.0,1.45,1.95][i]
		button("sense_%d"%i,str(n),427+i*108,438,100,41,g.sensitivity==n)
	button("help","查看操作   F1",427,505,426,48)
	button("abort","结束远征",427,575,426,48)


func _help() -> void:
	box(241,91,798,618,BG,LINE)
	text("操作手册",287,150,30,FG,0,true)
	var rows:=["WASD     /     Shift","鼠标移动     /     右键","鼠标左键     /     R","1   2   3     /     滚轮","空格","按住 E","Q    再按 1 – 4","Tab","Esc    /    M"]
	var labels:=["移动    /    按住冲刺","环顾    /    聚焦","持续攻击    /    充能","切换能量装备","向移动方向飞扑，短暂免伤","采集、操作终端、登船","呼叫轨道支援","地图与标记导航","暂停或关闭面板    /    静音"]
	for i in rows.size():
		var y:=213+i*43
		line(289,y+21,991,y+21)
		text(rows[i],296,y,18,GOLD)
		text(labels[i],592,y,18,FG)
	button("resume","知道了    ESC",454,614,372,53,false,true)


func _result() -> void:
	box(0,0,1280,800,Color("030d1dab"))
	box(304,107,672,586,BG,LINE)
	var color:=BLUE if g.success else RED
	box(304,107,672,6,color)
	text("成功撤离" if g.success else "远征中断",640,193,43,color,1,true)
	text(C.PLANETS[g.planet]+"     /     "+timer(g.elapsed),640,249,19,SOFT,1)
	for i in 4:
		var y:=308+i*53
		text(["主任务","清除虫群","净化虫巢","获得晶片"][i],363,y,20,FG)
		text([str(g.tasks)+" / 3",str(g.kills),str(g.nests),"+ "+str(g.reward)][i],917,y,22,GOLD if i==3 else FG,2,true)
		line(361,y+26,917,y+26)
	text("晶片已结算，可在空间站进行永久升级。",640,539,17,SOFT,1)
	button("deploy","再次出发   R",359,591,247,57)
	button("dock","返回空间站   ENTER",625,591,293,57,false,true)
