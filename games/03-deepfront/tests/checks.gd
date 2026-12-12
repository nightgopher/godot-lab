extends SceneTree
## Run from the project directory with godot --headless --script tests/checks.gd.
## The save and reload check uses a separate temporary file.
var g
var count:=0
var failures:=0


func _initialize():
	change_scene_to_file("res://scenes/main.tscn")
	run.call_deferred()


func check(ok: bool,label: String) -> void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)


func key(k: int) -> void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)


func mouse(down: bool) -> void:
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=down
	root.push_input(ev,true)


func advance(seconds: float) -> void:
	for i in roundi(30*seconds): g.tick(1.0/30)


func run() -> void:
	if not current_scene: await scene_changed
	g=current_scene
	g.automation=true
	g.sound.spoken=false
	g.score_path="user://test_%d.cfg" % Time.get_ticks_usec()
	g.account={"credits":36,"levels":[0,0,0,0],"wins":[0,0,0],"sorties":0}
	g.deck=[0,1,2,4]
	g.selected=0
	check(g.state==g.State.DOCK,"station")
	key(KEY_M)
	check(g.sound.muted,"mute")
	key(KEY_F1)
	check(g.overlay=="help","help")
	key(KEY_ESCAPE)
	g.interact("risk")
	check(not g.escort and not g.hard,"normal difficulty")
	g.interact("risk")
	check(g.hard,"hard difficulty")
	g.interact("risk")
	check(g.escort and not g.hard,"escort difficulty")
	g.interact("tool_2")
	g.interact("upgrade_0")
	check(g.account.levels[0]==1 and g.account.credits==24,"upgrade")
	g.interact("upgrade_0")
	check(g.account.levels[0]==1,"no overdraft")
	g.interact("support_0")
	key(KEY_ENTER)
	check(g.state==g.State.DOCK and g.deck.size()==3,"incomplete support loadout")
	g.interact("support_5")
	g.save_account()
	g.deck=[]
	g.account.credits=0
	g.load_account()
	check(g.account.credits==24 and g.deck==[1,2,4,5] and g.selected==2,"progress reload")
	g.persist=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.score_path))
	g.deck=[0,1,2,3]
	key(KEY_ENTER)
	check(g.state==g.State.LANDING,"launch")
	key(KEY_SPACE)
	advance(0.1)
	check(g.state==g.State.RUN and g.max_hp==140,"landing and upgrade")
	key(KEY_TAB)
	var t: float=g.elapsed
	advance(1)
	check(g.overlay=="map" and g.elapsed==t,"map pauses simulation")
	g.interact("pin_1")
	check(g.objective().id==1,"pin mission")
	g.pinned=-1
	key(KEY_ESCAPE)
	check(g.overlay=="pause","escape")
	key(KEY_ESCAPE)
	var p: Vector3=g.pos
	g.tick(0.1,Vector3.RIGHT,true)
	check(g.pos.x>p.x and g.stamina<100,"sprint")
	key(KEY_SPACE)
	check(g.dive>0 and g.invulnerable>0,"dive")
	g.damage(60,g.pos)
	check(g.hp==140,"invulnerable during dive")
	advance(0.95)
	for i in 3:
		key(KEY_1+i)
		check(g.chosen==i and g.pilot.emitters[i].visible,"switch gear")
		mouse(true)
		g.tick(0.033)
		mouse(false)
		check(g.cells[i]<g.C.CAP[i],"firing")
		advance(0.77)
	key(KEY_R)
	advance(2.22)
	check(g.cells[2]==8 and g.charges==9,"energy restored")
	for i in 4:
		key(KEY_Q)
		key(KEY_1+i)
		check(g.cooldown[i]>0 and g.overlay=="","order %d" % i)
	g.call_support(3)
	check(g.orders.size()==4,"cooldown")
	advance(1.6)
	check(g.charges==10 and g.orders.size()>=2,"supply")
	for id in [4,5,6,7,8]:
		for o in g.land.points:
			if o.id!=id: continue
			g.pos=o.pos+Vector3.RIGHT*2
			for j in 62: g._sites(1.0/30,true)
			check(o.done,"side mission "+o.title)
			break
	check(g.rescued and g.radar and g.nests==1,"field bonuses")
	var old: int=g.lives
	g.invulnerable=0
	g.damage(1000,g.pos)
	check(g.dead and g.lives==old-1,"reinforcement")
	advance(3.3)
	check(not g.dead and g.hp>0,"respawn")
	g.lives=0
	g.invulnerable=0
	g.damage(1000,g.pos)
	check(g.state==g.State.RESULT and not g.success,"defeat")
	key(KEY_ENTER)
	check(g.state==g.State.DOCK,"return")
	g.deck=[4,5,6,7]
	g.planet=1
	g.deploy(450207)
	var a: Vector3=g.land.points[0].pos
	advance(3.65)
	for i in 4: g.call_support(i)
	advance(1.7)
	check(g.mech.visible and g.orders.size()==4,"second set of supports")
	g.invulnerable=0
	g.damage(100,g.pos)
	check(g.hp==g.max_hp,"barrier")
	for o in g.land.points:
		if o.id==0: g.finish_site(o)
	check(g.tasks==1 and g.relays==3,"three relays count once")
	g.deploy(450207)
	check(a==g.land.points[0].pos,"repeat seed")
	g.planet=2
	g.deploy(692513)
	check(a!=g.land.points[0].pos and g.land.points[1].title=="科研基地","new map")
	advance(3.63)
	var site=g.land.points[1]
	g.pos=site.pos+Vector3.RIGHT*2
	for j in 70: g._sites(1.0/30,true)
	check(site.active and not site.done,"research uplink")
	g.pos+=Vector3.RIGHT*20
	var left=site.delay
	g._sites(2,false)
	check(site.delay==left,"range gate")
	g.pos=site.pos
	for j in 500: g._sites(1.0/30,false)
	check(site.done,"research restored")
	for bug in g.swarm.bugs: bug.rig.root.queue_free()
	g.swarm.bugs.clear()
	for i in 8:
		var e=g.swarm.spawn(i,g.pos+Vector3.FORWARD*9)
		check(not e.is_empty() and e.rig.legs.size()==2,"species %d" % i)
	g.finish_site(g.land.points[0])
	g.swarm.hurt(g.swarm.queen,9000)
	check(g.tasks==3 and g.objective().id==3,"queen and extraction")
	g.pos=g.land.lift+Vector3.BACK*4.9
	for j in 33: g._sites(1.0/30,true)
	check(g.extract==90.0,"90 second countdown")
	for j in 816: g.extraction(0.1)
	g.pos=g.land.lift
	g.movement(1.0/30,Vector3.ZERO,false)
	g.yaw=PI
	g.pitch=0
	g.camera_follow(1.0/30)
	check(g.pos.distance_to(g.land.lift)>5 and g.pos.distance_to(g.land.lift)<5.7,"landing keeps player in boarding ring")
	check(Vector2(g.camera.position.x-g.land.lift.x,g.camera.position.z-g.land.lift.z).length()>5,"camera clearance near shuttle")
	for j in 85: g.extraction(0.1)
	check(g.extract==0 and g.ship and g.hatch.position.y>1,"ship and open door")
	for j in 32: g._sites(1.0/30,true)
	check(g.state==g.State.LEAVING,"boarding")
	advance(4.32)
	check(g.success and g.account.wins[2]==1 and g.reward>=15,"victory and credits")
	key(KEY_R)
	check(g.state==g.State.LANDING and g.kills==0 and g.tasks==0,"rematch")
	print("Deepfront checks: ",count,", failures: ",failures)
	current_scene.queue_free()
	await create_timer(0.54).timeout
	quit(1 if failures else 0)
