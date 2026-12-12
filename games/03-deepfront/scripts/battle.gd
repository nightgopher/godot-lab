extends Node3D
## 一次登陆的逻辑。位置与镜头在物理帧更新，界面只读这些状态。
const C := preload("res://scripts/catalog.gd")
const World := preload("res://scripts/world.gd")
const Swarm := preload("res://scripts/swarm.gd")
const Models := preload("res://scripts/models.gd")
const FX := preload("res://scripts/effects.gd")
const UP := Vector3.UP
const ZERO := Vector3.ZERO
const FWD := Vector3.FORWARD
enum State { DOCK, LANDING, RUN, LEAVING, RESULT }
var state := State.DOCK
var models := Models.new()
var sound := preload("res://scripts/sound.gd").new()
var camera := Camera3D.new()
var backdrop := WorldEnvironment.new()
var scene: Node3D
var land: World
var fx: FX
var pilot := {}
var swarm: Swarm
var rng := RandomNumberGenerator.new()
var account := {"credits":0,"levels":[0,0,0,0],"wins":[0,0,0],"sorties":0}
var planet := 0
var hard := false
var escort := true
var relays := 0
var recovery := 0.0
var deck: Array = C.LOAD.duplicate()
var selected := 0
var clock := 0.0
var elapsed := 0.0
var transition := 0.0
var pos := ZERO
var velocity := ZERO
var yaw := 0.0
var pitch := -0.12
var walk := 0.0
var dive := 0.0
var dash_dir := ZERO
var max_hp := 120.0
var hp := 120.0
var stamina := 100.0
var max_stamina := 100.0
var lives := 2
var damage_flash := 0.0
var hurt_dir := ZERO
var invulnerable := 0.0
var dead := false
var revive := 0.0
var shake := 0.0
var hit := 0.0
var critical := false
var aiming := false
var firing := false
var shot_timer := 0.0
var recharge := 0.0
var cells: Array = []
var charges := 8
var chosen := 0
var cooldown := [0.0,0.0,0.0,0.0]
var orders: Array[Dictionary] = []
var drone: Node3D
var mech: Node3D
var kills := 0
var tasks := 0
var nests := 0
var samples := 0
var reward := 0
var radar := false
var rescued := false
var closest := {}
var target := {}
var pinned := -1
var extract := -1.0
var ship_facing:=0.0
var ship: Node3D
var hatch: Node3D
var lander: Node3D
var success := false
var hint := ""
var hint_left := 0.0
var help_time := 0.0
var mission_seed := 0
var score_path := "user://deepfront_07.cfg"
var persist := true


func load_account() -> void:
	if not persist: return
	var cfg := ConfigFile.new()
	if cfg.load(score_path)!=OK: return
	for k in ["credits","sorties"]:
		account[k] = maxi(0,int(cfg.get_value("pilot",k,0)))
	for k in ["wins","levels"]:
		var a = cfg.get_value("pilot",k,[])
		if a is Array and a.size()==account[k].size():
			for i in a.size():
				account[k][i] = clampi(int(a[i]),0,3 if k=="levels" else 99999)
	var keys = cfg.get_value("pilot","deck",[])
	if keys is Array and keys.size()==4:
		var valid := []
		for id in keys:
			if id is int and id>=0 and id<8 and id not in valid:
				valid.append(id)
		if valid.size()==4: deck=valid
	selected = clampi(int(cfg.get_value("pilot","emitter",0)),0,2)


func save_account() -> void:
	if not persist: return
	var cfg := ConfigFile.new()
	for k in account: cfg.set_value("pilot",k,account[k])
	if deck.size()==4: cfg.set_value("pilot","deck",deck)
	cfg.set_value("pilot","emitter",selected)
	if cfg.save(score_path)!=OK: note("无法保存，请检查本地存储空间",4)


func upgrade(i: int) -> void:
	var level: int = account.levels[i]
	var cost := 12+level*14
	if level>=3 or account.credits<cost:
		sound.play("alarm",-14)
		note("已满级" if level==3 else "晶片不足，完成任务或采集样本可获得晶片")
		return
	account.credits-=cost
	account.levels[i]+=1
	save_account()
	sound.play("clear")
	note(C.RESEARCH[i]+"  升级完成")


func note(text: String,duration:=2.5,voice:=false) -> void:
	hint=text
	hint_left=duration
	if voice: sound.speak(text)


func build_world(index: int,number: int) -> void:
	if scene:
		remove_child(scene)
		scene.queue_free()
	scene=Node3D.new()
	add_child(scene)
	if not backdrop.is_inside_tree(): add_child(backdrop)
	land=World.new(scene,models,index,number,backdrop)
	pilot=models.pilot(scene)
	fx=FX.new()
	scene.add_child(fx)
	swarm=Swarm.new(self)
	orders.clear()
	target={}
	closest={}
	drone=null
	ship=null
	hatch=null
	lander=null
	mech=null
	hint_left=0
	clock=0
	shake=0
	damage_flash=0
	hit=0
	camera.fov=62.0


func dock() -> void:
	state=State.DOCK
	build_world(-1,0)
	pilot.root.position=Vector3(-1.51,0,0)
	pilot.root.rotation.y=3.35
	choose_tool(selected)
	camera.position=Vector3(0,1.28,3.68)
	camera.rotation=Vector3(-0.057,0,0)
	sound.intensity=0


func deploy(number:=0) -> void:
	if deck.size()!=4:
		note("请在支援舱选择四项支援")
		return
	save_account()
	mission_seed=number if number else randi_range(100000,999999)
	rng.seed=mission_seed
	build_world(planet,mission_seed)
	state=State.LANDING
	pos=land.spawn
	velocity=ZERO
	yaw=0
	pitch=-0.12
	stamina=100+20*account.levels[2]
	max_stamina=stamina
	max_hp=120+20*account.levels[0]
	hp=max_hp
	cells=C.CAP.duplicate()
	charges=10
	lives=1 if hard else 3 if escort else 2
	relays=0
	recovery=0.0
	dead=false
	revive=0
	dive=0
	walk=0
	aiming=false
	firing=false
	shot_timer=0
	recharge=0
	invulnerable=2.8
	choose_tool(selected)
	cooldown=[0.0,0.0,0.0,0.0]
	mech=models.prop(pilot.root,"mech",ZERO)
	mech.visible=false
	extract=-1
	tasks=0
	kills=0
	samples=0
	nests=0
	reward=0
	success=false
	radar=false
	rescued=false
	help_time=0
	pinned=-1
	transition=3.5
	elapsed=0
	pilot.root.position=pos
	pilot.root.visible=false
	lander=models.prop(scene,"pod",pos+UP*49)
	lander.scale=Vector3.ONE*1.48
	swarm.seed_patrols()
	sound.play("lift",-7,0.89)
	sound.speak(["准备着陆。接通中继，回收数据，清除虫后。","霜原着陆。接通三座中继塔。","准备着陆。前往科研基地回收数据。"][planet])
	landing(0)


func landing(dt: float) -> void:
	transition-=dt
	var t := clampf(transition/3.5,0,1)
	lander.position=pos+UP*pow(maxf(0,(t-0.25)/0.75),2)*49
	if t>0.25: fx.beam(lander.position+UP*2,lander.position+UP*5,"+ffb345",0.29,0.077)
	camera.position=pos+Vector3(0.83+10*t,2.2+28*t,3.1+13*t)
	camera.look_at(lander.position*0.67+pos*0.33+UP*1.52)
	if t<0.25 and not pilot.root.visible:
		pilot.root.visible=true
		lander.hide()
		sound.play("blast",-9)
		fx.pulse(pos,5,"+ff9451")
		fx.burst(pos+UP*0.47,"e0bf9b",32,10)
	fx.tick(dt)
	if transition<=0:
		state=State.RUN
		lander.queue_free()
		lander=null
		note("跟随金色标记，靠近目标按住 E",4)
		camera_follow(0.1)


func choose_tool(id: int) -> void:
	chosen=id
	recharge=0
	for i in 3: pilot.emitters[i].visible=i==id


func charge() -> void:
	if dead or recharge>0 or cells[chosen]>=C.CAP[chosen]: return
	recharge=C.CHARGE[chosen]*(1 if charges>0 else 2.3)
	sound.play("charge",-12)


func start_dive(direction: Vector3) -> void:
	if dead or dive>0 or stamina<26: return
	dash_dir=direction if direction.length()>0.1 else FWD.rotated(UP,yaw)
	dive=0.68
	invulnerable=maxf(invulnerable,0.61)
	stamina-=26
	sound.play("dive",-7)


func movement(dt: float,wish: Vector3,sprint: bool) -> void:
	var fast := sprint and not aiming and stamina>1.0 and wish.length()>0.1 and not firing
	var speed := 9.8 if fast else 4.3 if aiming else 6.35
	if dive>0:
		dive=maxf(0,dive-dt)
		velocity=dash_dir*lerpf(3,16,smoothstep(0.0,0.33,dive))
	else:
		stamina=clampf(stamina+(-10.5 if fast else 16.0)*dt,0,max_stamina)
		velocity=velocity.move_toward(wish*speed,dt*47)
	var old:=pos
	pos=land.walkable(pos+velocity*dt)
	if ship and extract<10.0:
		# 最后四秒垂直降落，提前逐步腾出停机位，避免舱体穿过角色。
		var clearance := 5.2 * smoothstep(0.0, 1.35, 10.0-extract)
		var gap: Vector3 = pos-land.lift
		gap.y=0
		if gap.length()<clearance:
			pos=land.floor_at(land.lift+(gap.normalized() if gap.length()>0.01 else Vector3.BACK)*clearance)
	var step:=old.distance_to(pos)
	if dive<=0:
		var prior := walk
		walk += step*1.53+dt*0.92
		if step>0.01 and int(walk/PI)>int(prior/PI): sound.play("step",-16,rng.randf_range(0.89,1.16))
	pilot.root.position=pos+UP*0.15*sin(PI*dive/0.68)
	pilot.root.rotation.y=yaw
	pilot.root.visible=true
	var lean := smoothstep(0,0.21,dive)*smoothstep(0,0.14,0.68-dive)
	models.animate(pilot,walk,minf(1.0,velocity.length()/7),pitch*0.7,lean,clampf(shot_timer*7,0,1))
	if recharge>0: pilot.hand.rotation.x=-0.67*sin(PI*minf(1,recharge/C.CHARGE[chosen]))
	else: pilot.hand.rotation.x=0


func camera_follow(dt: float) -> void:
	camera.rotation=Vector3(pitch,yaw,0)
	var dir := -camera.basis.z
	var side := camera.basis.x
	var focus := pos+UP*(1.64-0.44*sin(dive*PI/0.68))
	var orbit := -dir*(1.65 if aiming else 3.18)+UP*(0.10 if aiming else 0.23)+side*(0.69 if aiming else 0.88)
	var safe := land.clip_distance(focus,orbit.normalized(),orbit.length(),0.24)
	safe=land.clip_distance(focus,orbit.normalized(),safe,0.09,true)
	var eye := focus+orbit.normalized()*maxf(0.10,safe-0.13)
	pilot.root.visible=safe>1.08 and not dead
	eye.y=maxf(eye.y,land.height(eye)+0.36)
	if ship and extract<8.65:
		# 环绕撤离坪时把镜头留在玩家这一侧，避开运输机两翼。
		var h:=Vector2(eye.x-land.lift.x,eye.z-land.lift.z)
		if h.length()<5.08 and eye.y<land.lift.y+4.7:
			eye=focus+orbit.normalized()*0.15
			pilot.root.hide()
	camera.position=eye+Vector3(sin(elapsed*131),cos(elapsed*93),0)*shake
	camera.fov=lerpf(camera.fov,45.0 if aiming else 67.0 if velocity.length()>8 else 62.0,minf(1,dt*13))


func look_point(range_limit: float) -> Vector3:
	var ray := -camera.basis.z
	var length := land.clip_distance(camera.position,ray,range_limit)
	for i in range(2,int(length)+1):
		var p := camera.position+ray*i
		if p.y<land.height(p): return land.floor_at(p)
	return camera.position+ray*length


func aim_line() -> Array:
	var dir := -camera.basis.z
	var origin := camera.position
	var limit := look_point(100).distance_to(origin)
	var hits := []
	for e in swarm.bugs:
		if e.hp<=0 or e.action=="tunnel": continue
		var center: Vector3 = e.rig.root.position+UP*0.51*e.size
		var offset := center-origin
		var t := offset.dot(dir)
		if t<0.0 or t>limit+e.size: continue
		var miss := (offset-dir*t).length()
		var assist := minf(1.87 if escort else 0.9,t*(0.067 if escort else 0.017 if aiming else 0.029))
		if miss<e.size*0.79+assist or (pos.distance_to(e.p)<2.5 and miss<(3.2 if escort else 2.1) and offset.dot(dir)>1.6):
			hits.append({bug=e,dist=t,p=center,miss=miss})
	hits.sort_custom(func(a,b): return a.dist<b.dist)
	return hits


func fire() -> void:
	if recharge>0 or shot_timer>0 or dive>0.28: return
	if cells[chosen]<=0:
		charge()
		return
	cells[chosen]-=1
	shot_timer=C.INTERVAL[chosen]
	shake=0.029 if chosen==0 else 0.055
	var hits := aim_line()
	var power: float = C.POWER[chosen]*(1+0.10*account.levels[3])*(1.65 if mech.visible else 1.0)
	var color: String = C.TINT[chosen]
	var start: Vector3 = pilot.hand.global_position-camera.basis.z*0.4
	var end := look_point(90)
	sound.play(["ray","arc","ion"][chosen],-13 if chosen==0 else -10,rng.randf_range(0.92,1.04))
	if hits.size()>0:
		var first: Dictionary=hits[0]
		end=first.p
		critical=first.miss<0.35*first.bug.size
		swarm.hurt(first.bug,power*(1.4 if critical else 1.0))
		hit=0.15
		if chosen==1:
			var touched: Array=[first.bug.id]
			var last:=end
			for j in 3:
				var close: Dictionary = nearest_bug(last,6.3,touched)
				if close.is_empty(): break
				touched.append(close.id)
				var pt: Vector3 = close.rig.root.position+UP*0.54*close.size
				fx.beam(last,pt,color,0.077,0.2)
				swarm.hurt(close,power*0.86)
				last=pt
		elif chosen==2:
			for j in range(1,mini(hits.size(),6)):
				swarm.hurt(hits[j].bug,power)
				end=hits[j].p
	fx.beam(start,end,color,0.048 if chosen!=2 else 0.135,0.116 if chosen!=2 else 0.22)
	if end.distance_to(pos)<68: fx.burst(end,color,4,2.5)
	if cells[chosen]==0: charge()


func nearest_bug(center: Vector3,r: float,exclude:=[]) -> Dictionary:
	var best: Dictionary={}
	for e in swarm.bugs:
		if e.hp<=0 or e.id in exclude or e.action=="tunnel": continue
		var d: float=center.distance_to(e.p)
		if d<r:
			best=e
			r=d
	return best


func damage(value: float,from: Vector3) -> void:
	if dead or invulnerable>0 or state!=State.RUN: return
	for a in orders:
		if a.kind==7 and a.wait<=0 and pos.distance_to(a.p)<a.radius: return
	recovery=5.0
	hp=maxf(0,hp-value*(0.64 if escort else 1.0)*(0.37 if mech.visible else 1.0))
	damage_flash=0.44
	hurt_dir=(from-pos).normalized()
	invulnerable=0.55
	shake=0.092
	sound.play("hit",-9)
	if hp<=0:
		pilot.root.hide()
		fx.burst(pos+UP,"+ff8942",21,7)
		dead=true
		firing=false
		if lives<=0:
			finish(false)
		else:
			lives-=1
			revive=3.0
			sound.play("alarm")
			note("信标已锁定   ·   正在重新部署",3.0,true)


func respawn() -> void:
	dead=false
	revive=0
	dive=0
	hp=max_hp
	stamina=max_stamina
	charges=maxi(charges,5)
	cells=C.CAP.duplicate()
	recharge=0
	velocity=ZERO
	pos=swarm.around(pos,8,13)
	invulnerable=5.0
	fx.beam(pos,pos+UP*55,"+6aefff",0.64,0.6)
	fx.pulse(pos,6,"+53f6ff")
	swarm.distance_damage(pos,5,140)
	sound.play("blast")


func call_support(slot: int) -> void:
	if dead or state!=State.RUN or slot<0 or slot>=4: return
	if cooldown[slot]>0:
		note("轨道舱冷却中，剩余 %d 秒" % ceili(cooldown[slot]))
		return
	var kind: int = deck[slot]
	var p := pos
	if kind in [2,3,4,5]:
		p=land.floor_at(look_point(34))
		var hits:=aim_line()
		if not hits.is_empty() and hits[0].p.distance_to(pos)<39:
			p=land.floor_at(hits[0].p)
		p=land.slide(p,0.7)
	var wait: float = [1.2,0.65,1.44,1.05,1.3,0.99,0.73,0.58][kind]
	var time: float = [0.15,22,0.25,12,32,13,25,18][kind]
	var r: float = [3,2,10,11,2,10,2,7][kind]
	var ring := fx.circle(p,r,"+ffb34a" if kind==2 else "+60e6ff",true)
	var visual: Node3D
	if kind in [0,1,4]:
		visual=models.prop(scene,["pod","medic","","","guard"][kind],p+UP*34)
	orders.append({kind=kind,p=p,wait=wait,life=time,radius=r,ring=ring,obj=visual,tick=0.0})
	cooldown[slot]=C.COOLDOWN[kind]*(1.0-0.08*account.levels[1])
	fx.beam(p,p+UP*80,"+90eeff",0.26,wait)
	sound.play("ready",-9)
	note(C.SUPPORT[kind]+"   /   已收到部署请求",1.5)


func _assist(node: Node3D,p: Vector3,amount: float) -> void:
	var e := nearest_bug(p,25.0)
	if e.is_empty(): return
	var center: Vector3 = e.rig.root.position+UP*e.size*0.51
	var dir := center-node.position
	if land.clip_distance(node.position,dir.normalized(),dir.length())<dir.length()-0.12: return
	if dir.length()>0.12 and absf(dir.normalized().y)<0.995: node.look_at(center)
	fx.beam(node.position,center,"+7ff6f0",0.061,0.14)
	swarm.hurt(e,amount)
	sound.play("ray",-20,1.41)


func _orders(dt: float) -> void:
	if rescued:
		drone.position=pos+Vector3(-1.64,1.94+sin(elapsed*3.0)*0.2,0.66).rotated(UP,yaw)
		drone.visible=drone.position.distance_to(camera.position)>2.4
		help_time-=dt
		if help_time<=0:
			_assist(drone,pos,18)
			help_time=0.74
	for i in 4: cooldown[i]=maxf(0,cooldown[i]-dt)
	for i in range(orders.size()-1,-1,-1):
		var a := orders[i]
		a.ring.rotation.y+=dt*1.93
		if a.wait>0:
			a.wait-=dt
			if a.obj: a.obj.position=a.p+UP*maxf(0,a.wait)*26
			if a.wait>0: continue
			if a.kind==0:
				hp=max_hp
				cells=C.CAP.duplicate()
				charges=10
				recharge=0
				note("补给已送达   ·   生命与能量回满")
			elif a.kind==2:
				fx.beam(a.p,a.p+UP*70,"+ffdf88",2.61,0.46)
				fx.burst(a.p+UP*0.46,"+ffac41",52,15)
				swarm.distance_damage(a.p,a.radius,560)
				shake=0.19
			elif a.kind==6:
				mech.visible=true
				invulnerable=2
			fx.pulse(a.p,a.radius,"+ffae72" if a.kind==2 else "+7adfff")
			sound.play("blast" if a.kind in [0,2,4] else "leap",-10)
		a.life-=dt
		a.tick-=dt
		match a.kind:
			1:
				a.obj.position=pos+Vector3(1.64,1.83+sin(elapsed*4)*0.19,0.82).rotated(UP,yaw)
				a.ring.position=pos+UP*0.22
				if not dead: hp=minf(max_hp,hp+8*dt)
			3:
				for e in swarm.bugs:
					if e.p.distance_to(a.p)<a.radius and e.k!=7:
						e.p=land.slide(e.p.move_toward(a.p,dt*8.2),0.55)
				if a.tick<=0:
					swarm.distance_damage(a.p,a.radius,16)
					fx.pulse(a.p,a.radius,"+e690ff")
					a.tick=0.72
			4:
				a.obj.position=a.p+UP*(1.86+sin(elapsed*4)*0.16)
				if a.tick<=0:
					_assist(a.obj,a.p,36)
					a.tick=0.3
			5:
				if a.tick<=0:
					swarm.distance_damage(a.p,a.radius,9,1.55)
					fx.pulse(a.p,a.radius,"+7ed1ff",1.06)
					a.tick=0.85
			6:
				a.ring.position=pos+UP*0.15
			7:
				if a.tick<=0:
					for j in 3:
						fx.pulse(a.p+UP*j*0.45,a.radius,"+7eeede",0.85)
					a.tick=1.32
		if a.obj:
			var rel: Vector3=a.obj.position-camera.position
			a.obj.visible=rel.length()>4.3 or rel.normalized().dot(-camera.basis.z)<0.87
		if a.life<=0:
			if a.kind==6: mech.visible=false
			a.ring.queue_free()
			if a.obj: a.obj.queue_free()
			orders.remove_at(i)


func objective() -> Dictionary:
	if extract>=0 or tasks==3: return land.points[3]
	if pinned>=0 and pinned<land.points.size() and not land.points[pinned].done:
		return land.points[pinned]
	for o in land.points:
		if o.id==0 and not o.done: return o
	for i in [1,2]:
		if not land.points[i].done: return land.points[i]
	return land.points[3]


func _sites(dt: float,using: bool) -> void:
	closest={}
	var distance:=INF
	for o in land.points:
		if o.done: continue
		var d: float=o.pos.distance_to(pos)
		if o.ring: o.ring.rotation.y=elapsed*0.16
		if o.id==7:
			o.node.position.y=o.pos.y+0.15+0.1*sin(elapsed*3)
			o.node.rotation.y=elapsed*1.6
		if o.id==8 and d<27:
			o.delay-=dt
			if o.delay<=0:
				o.delay=25.0
				swarm.wave(3,o.pos)
		if o.id==3 and (tasks<3 or extract>0): continue
		if o.active:
			if o.id in [0,1] and d<18:
				o.delay=maxf(0,o.delay-dt)
				if o.delay<=0: finish_site(o)
			continue
		var radius: float = [4.6,4.6,4.8,5.7,4.5,4.0,5,2.7,4.8][o.id]
		if d<radius and d<distance:
			closest=o
			distance=d
	for o in land.points:
		if not is_same(closest,o) or not using:
			o.progress=maxf(0,o.progress-dt*2)
	if closest.is_empty() or not using or dead: return
	var spec: float=[1.5,2.0,1.37,1.0,1.5,1.2,1.31,0.36,1.75][closest.id]
	closest.progress+=dt/spec
	if closest.progress<1: return
	closest.progress=0
	match closest.id:
		0:
			closest.active=true
			closest.delay=8 if planet==1 else 14
			swarm.wave(7)
			note("中继连接中，留在 18 米内保护信号",3,true)
		1:
			if planet==2:
				closest.active=true
				closest.delay=16
				swarm.wave(9)
				note("科研基地重启中，在 18 米内守住数据舱",4,true)
			else: finish_site(closest)
		2:
			closest.active=true
			var p:=swarm.around(closest.pos,6,10)
			swarm.spawn(7,p)
			sound.play("queen",-7)
			fx.burst(p+UP,"+fca8bd",28,11)
			note("虫后出现   /   避开橙色酸液圈",3,true)
		3:
			if extract==0: board()
			else: summon_ship()
		_:
			finish_site(closest)
	closest={}


func finish_site(o: Dictionary) -> void:
	if o.done: return
	o.done=true
	o.active=false
	if o.ring: o.ring.hide()
	if o.id in [2,7,8]: o.node.hide()
	fx.pulse(o.pos,4.1,"+66f1ee")
	sound.play("clear",-12)
	match o.id:
		0,1,2:
			if o.id==0:
				relays+=1
				if planet==1 and relays<3:
					samples+=3
					note("中继网络   %d / 3   ·   前往下一座塔" % relays)
					return
			tasks+=1
			samples+=6
			if tasks==3:
				pinned=-1
				note("主任务完成，前往撤离坪呼叫运输机",4,true)
			else:
				note(o.title+"   /   已完成   "+str(tasks)+" / 3",3)
		4:
			radar=true
			samples+=5
			note("雷达上线，地图已显示全部采集点和敌人")
		5:
			rescued=true
			drone=o.node
			samples+=3
			note("侦察机接入，将跟随你支援战斗")
		6:
			samples+=9
			hp=max_hp
			charges=10
			note("货舱回收   +9 晶片   /   补给已装载")
		7:
			samples+=3
			note("异星样本   +3 晶片",1.48)
		8:
			fx.burst(o.pos+UP,"+ffad55",26,8)
			swarm.distance_damage(o.pos,8,180)
			nests+=1
			samples+=4
			note("虫巢已净化   /   巡逻压力下降")


func summon_ship() -> void:
	extract=90.0
	swarm.wave_in=3
	note("运输机已出发，守住撤离区",3,true)
	sound.play("alarm",-11)


func extraction(dt: float) -> void:
	if extract<0: return
	var before:=extract
	extract=maxf(0,extract-dt)
	for mark in [70,50,30]:
		if before>mark and extract<=mark:
			swarm.wave((4 if escort else 6)+int((70-mark)/10))
			if mark==30:
				swarm.spawn(2,swarm.around(pos,22,25),false,true)
				note("运输机将在三十秒后到达",3,true)
	if before>15 and extract<=15:
		ship=models.shuttle(scene)
		ship_facing=atan2(pos.x-land.lift.x,pos.z-land.lift.z)
		hatch=Node3D.new()
		ship.add_child(hatch)
		var b:=preload("res://scripts/forge.gd").new()
		b.box(Vector3(0,1.5,2.92),Vector3(2.0,1.71,0.099),"43546a")
		b.mount(hatch)
		sound.play("lift",-6)
		note("运输机接近，请返回撤离坪",3,true)
	if ship:
		var t:=clampf((extract-5)/10.0,0,1)
		var approach:=smoothstep(0.4,1.0,t)
		ship.position=land.lift+Vector3(11*approach,0.2+32*t*t,-35*approach)
		hatch.position.y=clampf((5-extract)*0.4,0,1)*1.8
		ship.rotation.y=lerp_angle(0.0,ship_facing,1.0-smoothstep(0.12,0.87,t))
		if before>5 and extract<=5:
			fx.burst(land.lift+UP*0.6,"efa55a",32,13)
			sound.play("blast",-8)
	if before>0 and extract<=0:
		note("舱门已开启，进入光圈按住 E 登船",4,true)


func board() -> void:
	state=State.LEAVING
	transition=4.1
	pilot.root.hide()
	hint_left=0
	ship.visible=true
	sound.play("lift",-6,0.83)
	sound.speak("人员已登船。正在返回空间站。")


func departing(dt: float) -> void:
	transition-=dt
	var t:=clampf(1-transition/4.1,0,1)
	hatch.position.y=maxf(0,1.8-7*t)
	ship.position=land.lift+Vector3(-6*t*t,0.2+23*t*t,-41*t*t*t)
	ship.rotation.y=lerp_angle(ship.rotation.y,0.0,dt*1.8)
	camera.position=land.lift+Vector3(12-6*t,4+8*t,11)
	camera.look_at(ship.position+UP)
	for i in [-1,1]:
		var p:=ship.position+Vector3(i*3.8,0.7,0.4).rotated(UP,ship.rotation.y)
		fx.beam(p,p-UP*(1.2+6*t),"+92eefe",0.55,0.11)
	fx.tick(dt)
	if transition<=0: finish(true)


func finish(win: bool) -> void:
	if state==State.RESULT: return
	state=State.RESULT
	success=win
	firing=false
	hint_left=0
	reward=(samples+15+planet*5) if win else floori(samples*0.35)
	if hard: reward=roundi(reward*1.5)
	account.credits+=reward
	account.sorties+=1
	if win: account.wins[planet]+=1
	save_account()
	sound.intensity=0
	sound.play("clear" if win else "over",-6)


func simulate(dt: float,wish: Vector3,sprint: bool,using: bool) -> void:
	elapsed+=dt
	invulnerable=maxf(0,invulnerable-dt)
	damage_flash=maxf(0,damage_flash-dt)
	shake=move_toward(shake,0,dt*0.58)
	shot_timer=maxf(0,shot_timer-dt)
	hit=maxf(0,hit-dt)
	fx.tick(dt)
	land.weather(dt,pos,elapsed)
	if not dead:
		recovery-=dt
		if escort and recovery<0: hp=minf(max_hp,hp+4.5*dt)
		movement(dt,wish,sprint)
		camera_follow(dt)
		if recharge>0:
			recharge-=dt
			if recharge<=0:
				cells[chosen]=C.CAP[chosen]
				charges=maxi(0,charges-1)
				sound.play("ready",-14)
		if firing: fire()
		_sites(dt,using)
		if state!=State.RUN: return
	else:
		revive-=dt
		camera.position=camera.position.lerp(pos+Vector3(0,10.8,7.9),minf(dt*2,1.0))
		camera.look_at(pos+UP)
		if revive<=0: respawn()
	_orders(dt)
	extraction(dt)
	swarm.update(dt)
	var threat := 0.0
	for e in swarm.bugs:
		if e.p.distance_squared_to(pos)<520: threat+=0.119
	sound.intensity=clampf(threat+0.25*swarm.alert+(0.58 if extract>=0 or not swarm.queen.is_empty() else 0.0),0.08,1)
