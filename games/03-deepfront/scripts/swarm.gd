extends RefCounted
## 虫群使用开阔地直线追击，被岩石挡住时再向导航网格查询路径。
const C := preload("res://scripts/catalog.gd")
const UP := Vector3.UP
const ZERO := Vector3.ZERO
var g
var bugs: Array[Dictionary] = []
var queen := {}
var serial := 0
var wave_in := 10.0
var cry_in := 26.0
var alert := 0.0
var waves := 0
var brood_ready := 0.0
var acid: Array[Dictionary] = []
var buckets := {}


func _init(owner) -> void:
	g = owner


func seed_patrols() -> void:
	for i in 3:
		spawn(i%2,g.pos+Vector3(-4+i*4,0,-17-i*2),false)
	for o in g.land.points:
		if not o.id in [0,1,2,6,8]: continue
		for j in (5 if o.id==2 else 3):
			var k: int = [0,1,2,3,4,5,6][(j+o.id*2+g.planet)%7]
			spawn(k,around(o.pos,6,12),true)


func around(p: Vector3,lo: float,hi: float) -> Vector3:
	var candidate := p
	for i in 14:
		candidate = p+Vector3.FORWARD.rotated(UP,g.rng.randf()*TAU)*g.rng.randf_range(lo,hi)
		candidate.y=0
		if candidate.length()<114 and g.land.room(candidate,1.8): break
	return g.land.slide(candidate,1.1)


func spawn(k: int,p: Vector3,patrol:=false,elite:=false) -> Dictionary:
	if bugs.size()>=(36 if g.escort else 59) and k!=7: return {}
	serial+=1
	var scale_factor: float = C.SIZE[k]*(1.29 if elite else 1.0)
	var rig: Dictionary = g.models.insect(g.scene,k,scale_factor)
	var hp: float = C.HP[k]*(1.8 if elite else 1.0)*(1+0.13*g.planet)*(1.26 if g.hard else 1.0)
	var pos: Vector3 = g.land.slide(p,0.6)
	var e := {rig=rig,k=k,id=serial,p=pos,home=pos,patrol=patrol,hp=hp,max_hp=hp,size=scale_factor,elite=elite,
		t=g.rng.randf()*TAU,cd=g.rng.randf_range(0.75,2.2),bite=0.42,special=0.0,action="",dir=ZERO,
		y=0.0,path=[],nav=g.rng.randf()*0.3,target=pos,freeze=0.0,flash=0.0,phase=1,notice=0.0}
	rig.root.position = pos
	if elite:
		var crown = g.fx.circle(pos,0.74,"+ffc03c",true)
		crown.reparent(rig.root,false)
		crown.position = UP*1.31
	bugs.append(e)
	if k==7: queen=e
	return e


func wave(count: int,from: Vector3=ZERO) -> void:
	waves+=1
	var pool := [0,0,0,1,1,2,3,4,6]
	if g.elapsed>48 or g.tasks>0: pool.append(5)
	var base: Vector3 = around(g.pos,25,38) if from==ZERO else from
	for i in count:
		if i%5==4 and from==ZERO: base = around(g.pos,26,39)
		var p := around(base,1,6)
		if p.distance_to(g.pos)<9: p = around(g.pos,21,31)
		var elite: bool = i==0 and (waves%4==0 or g.extract>0 and g.extract<36)
		var k: int = 2 if elite else pool[g.rng.randi_range(0,pool.size()-1)]
		spawn(k,p,false,elite)
	g.fx.pulse(base,4.2,"+ff9c46")
	if count>=7:
		g.sound.play("call",-15,0.84)
		g.note("虫潮接近   ·   注意雷达上的红点",1.8)


func hurt(e: Dictionary, damage: float) -> void:
	if e.is_empty() or e.hp<=0 or e.action=="tunnel": return
	e.hp-=damage
	e.patrol=false
	e.flash=0.14
	e.notice=2.3
	alert=minf(1.0,alert+0.021)
	if e.hp<=0:
		var big: bool = e.elite or e.k==7
		g.kills+=1
		g.samples+= (4 if big else 1 if g.kills%7==0 else 0)
		g.fx.burst(e.rig.root.position+UP*0.51*e.size,"+c7e864" if e.k!=7 else "+ff82c7",22 if big else 7,6)
		g.sound.play("queen" if big else "thump",-10 if big else -16,g.rng.randf_range(0.85,1.26))
		if e.k==7:
			queen={}
			g.finish_site(g.land.points[2])
		elif e.elite:
			g.note("精英已清除   +4 晶片",1.85)


func distance_damage(p: Vector3,r: float,damage: float,freeze:=0.0) -> void:
	for e in bugs:
		if e.p.distance_squared_to(p)<r*r:
			hurt(e,damage)
			e.freeze=maxf(e.freeze,freeze*(0.28 if e.k==7 else 1))


func hazard(p: Vector3,r: float,delay: float,duration: float,damage: float) -> void:
	var target: Vector3 = g.land.floor_at(p)
	var circle = g.fx.circle(target,r,"+ff6443",true)
	acid.append({p=target,r=r,delay=delay,duration=duration,hit=0.0,damage=damage,ring=circle,fill=null})


func hazards(dt: float) -> void:
	for i in range(acid.size()-1,-1,-1):
		var a := acid[i]
		a.ring.rotation.y+=dt*1.5
		a.delay-=dt
		if a.delay>0: continue
		if not a.fill:
			a.fill=g.fx.body(a.p+UP*0.083,"+b2de3e",1)
			a.fill.scale=Vector3(a.r,0.23,a.r)
			g.fx.burst(a.p,"+cff955",9,4)
			g.sound.play("thump",-15)
		a.hit-=dt
		if a.hit<=0 and g.pos.distance_to(a.p)<a.r+0.22:
			g.damage(a.damage,a.p)
			a.hit=0.74
		a.duration-=dt
		if a.duration<=0:
			a.ring.queue_free()
			a.fill.queue_free()
			acid.remove_at(i)


func update(dt: float) -> void:
	hazards(dt)
	alert=move_toward(alert,0,dt*0.019)
	cry_in-=dt
	brood_ready-=dt
	wave_in-=dt
	if wave_in<=0:
		var n: int = g.nests
		var count: int = 3+g.tasks+int(alert*2)+mini(3,int(g.elapsed/95))+(2 if g.hard else 0)
		if g.escort: count=maxi(2,roundi(count*0.56))
		if g.extract>=0:
			wave(count+(2 if g.escort else 4))
			wave_in=(10 if g.extract<28 else 13) if g.escort else (7 if g.extract<28 else 10)
		else:
			wave(maxi(2,count-n))
			wave_in=clampf(21.0-alert*7.0+2*n-g.tasks*1.45,10,26)
	buckets.clear()
	for e in bugs:
		if e.hp<=0: continue
		var c := Vector2i(floori(e.p.x/3),floori(e.p.z/3))
		if not buckets.has(c): buckets[c]=[]
		buckets[c].append(e)
	for i in range(bugs.size()-1,-1,-1):
		var e := bugs[i]
		if e.hp<=0:
			e.rig.root.queue_free()
			bugs.remove_at(i)
		else:
			_move(e,dt)


func _separate(e: Dictionary) -> Vector3:
	var push := ZERO
	var c := Vector2i(floori(e.p.x/3),floori(e.p.z/3))
	for x in range(c.x-1,c.x+2):
		for z in range(c.y-1,c.y+2):
			var cell := Vector2i(x,z)
			if not buckets.has(cell): continue
			for other in buckets[cell]:
				if e.id==other.id or absf(other.y-e.y)>1.45: continue
				var d: Vector3 = e.p-other.p
				var space: float = 0.65*(e.size+other.size)
				if d.length_squared()<space*space:
					push+=d.normalized()*(space-d.length())*4
	return push.limit_length(4.0)


func _move(e: Dictionary,dt: float) -> void:
	var k: int = e.k
	var root: Node3D = e.rig.root
	var d: Vector3 = g.pos-e.p
	d.y=0
	var dist := d.length()
	var dir := d.normalized()
	var speed: float = C.SPEED[k]*(1.15 if e.elite else 1.0)*(1.12 if g.hard else 1.0)
	var reach: float = e.size*0.96+0.63
	var air := k==4
	e.flash = maxf(0,e.flash-dt)
	e.notice = maxf(0,e.notice-dt)
	e.freeze = maxf(0,e.freeze-dt)
	e.rig.body.scale = Vector3.ONE*(1.0+e.flash*0.57)
	if e.freeze>0: return
	e.t+=dt
	e.cd-=dt
	e.bite-=dt
	e.nav-=dt
	e.special-=dt
	if e.patrol and (dist<22 or (g.shot_timer>0 and dist<33) or g.extract>=0):
		e.patrol=false
		g.sound.play("chirp",-18)
	if e.patrol:
		e.target=e.home+Vector3(cos(e.t*0.48),0,sin(e.t*0.48))*2.55
		dir=(e.target-e.p).normalized()
		speed=1.3
	elif e.action!="":
		dir=e.dir
		match e.action:
			"tell":
				speed=0
				if e.special<=0:
					e.action="dash"
					e.special=0.77
					g.sound.play("leap",-14,0.7)
			"dash": speed=16
			"jump":
				speed=13
				e.y=maxf(0,2.1*sin(e.special*PI/0.66))
			"tunnel":
				dir=d.normalized()
				speed=8.3
				e.y=-1.41
				if dist<2.2 or e.special<=0:
					e.special=0
					hazard(e.p,2.62,0.8,0.4,15)
			"summon": speed=0
		if e.special<=0:
			e.action=""
			e.y=0
	elif not g.dead:
		if cry_in<=0 and dist<16 and k==0 and g.extract<0:
			cry_in=36
			alert=1.0
			wave_in=minf(3,wave_in)
			g.sound.play("call",-11)
			g.note("侦察工虫发出了召集信号",2.4)
		if e.cd<=0:
			_ability(e,dir,dist)
		if dist<reach*0.86 or (k in [3,4] and dist<10) or (k==5 and dist<14):
			speed=0
	if not e.patrol and e.action=="" and not air and dist>2:
		if e.nav<=0:
			e.nav=0.45+fmod(e.id*0.139,0.53)
			e.path=[]
			if g.land.clip_distance(e.p+UP*0.5,dir,dist,0.54*e.size)<dist-0.25:
				e.path=g.land.path(e.p,g.pos)
		while not e.path.is_empty() and e.path[0].distance_to(e.p)<1.3:
			e.path.pop_front()
		if not e.path.is_empty():
			dir=(e.path[0]-e.p).normalized()
			dir.y=0
	if air:
		e.y = 2.5+sin(e.t*2.1)*0.48
		if dist<10: speed=2.21; dir=dir.rotated(UP,PI/2)
	if dist<reach and e.bite<=0 and not e.patrol and not air and e.action not in ["tell","tunnel","summon"]:
		e.bite=1.05
		g.damage(C.HIT[k]*(1.3 if e.elite else 1.0),e.p)
		e.rig.body.rotation.x=-0.32
	var vel := dir*speed
	if dist<30 and e.action=="": vel+=_separate(e)
	if air or e.action=="tunnel":
		e.p=g.land.floor_at(e.p+vel*dt)
	else:
		e.p=g.land.slide(e.p+vel*dt,minf(1.08,e.size*0.49))
	if not air and e.action not in ["tunnel","dash","jump"] and dist<reach*0.82:
		var offset: Vector3 = e.p-g.pos
		offset.y=0
		e.p=g.land.slide(g.pos+offset.normalized()*reach*0.82,minf(1.08,e.size*0.49))
	root.position=e.p+UP*e.y
	if dir.length_squared()>0.01:
		root.rotation.y=lerp_angle(root.rotation.y,atan2(-dir.x,-dir.z),minf(dt*9,1))
	var f := sin(e.t*(13 if speed>2 else 4))
	e.rig.body.position.y=0.038*f
	e.rig.body.rotation.x=lerpf(e.rig.body.rotation.x,0.0,dt*9.0)
	for j in 2:
		var limb: Node3D = e.rig.legs[j]
		var q := f*(1 if j else -1)
		limb.position=Vector3(0,maxf(0,q)*0.135,q*0.145)
		if air: limb.rotation.z=sin(e.t*27)*0.43*(1 if j else -1)


func _ability(e: Dictionary,dir: Vector3,dist: float) -> void:
	e.dir=dir
	e.cd=0.37
	match e.k:
		1:
			if dist>4 and dist<10:
				e.action="jump"
				e.special=0.66
				e.cd=4.0
				g.sound.play("leap",-19)
		2:
			if dist<16 and dist>4:
				e.action="tell"
				e.special=0.94
				e.cd=6
				g.fx.beam(e.p+UP*0.51,e.p+UP*0.51+dir*13,"+ff6346",0.13,0.96)
		3,4:
			if dist<19:
				var target: Vector3 = g.land.floor_at(g.pos+g.velocity*0.36)
				g.fx.beam(e.p+UP*(e.y+0.66),target+UP*0.29,"+b2e958",0.079,0.36)
				hazard(target,2.59 if e.k==3 else 1.91,1.07,3.1 if e.k==3 else 0.23,C.HIT[e.k])
				e.cd=4.4 if e.k==3 else 3.7
		5:
			if dist<32 and brood_ready<=0:
				brood_ready=6.8 if g.escort else 2.1
				e.action="summon"
				e.special=0.78
				e.cd=9.2
				for i in 2: spawn(0,around(e.p,1,3))
				g.fx.pulse(e.p,2.8,"+ef61cc")
		6:
			if dist<24 and dist>5:
				e.action="tunnel"
				e.special=2.24
				e.cd=8
				g.fx.burst(e.p,"d1965b")
		7:
			var stage := 3 if e.hp<e.max_hp*0.32 else 2 if e.hp<e.max_hp*0.67 else 1
			if stage>e.phase:
				e.phase=stage
				g.note("虫后狂怒   /   第 %d 阶段" % stage,2.7)
				g.sound.play("queen")
				wave(3+stage,e.p)
			if dist<50:
				for i in range(stage*2):
					var pos: Vector3 = g.pos if i==0 else around(g.pos,2,8)
					hazard(pos,3.25,1.46,0.7,22)
				e.cd=6.1-stage*0.8
				if stage==3 and dist>6:
					e.action="tell"
					e.special=1.1
					g.fx.beam(e.p+UP*0.5,e.p+UP*0.5+dir*13,"+ff5b40",0.21,1.13)
