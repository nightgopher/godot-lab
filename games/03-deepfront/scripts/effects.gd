extends Node3D
const Forge := preload("res://scripts/forge.gd")
const UP := Vector3.UP
var lib := {}
var active: Array[Dictionary] = []
var random := RandomNumberGenerator.new()


func _mesh(id: String,color: String) -> MeshInstance3D:
	var key := id+color
	if not lib.has(key):
		var b := Forge.new()
		match id:
			"circle": b.ring(UP*0.01,0.91,0.09,color,40)
			"dash": b.ring(UP*0.01,0.964,0.036,color,60,Vector3.ZERO,3)
			"ball": b.ball(Vector3.ZERO,Vector3.ONE,color,Vector3.ZERO,6,4)
			_: b.box(Vector3.ZERO,Vector3.ONE,color)
		lib[key] = b.mesh()
	var n := MeshInstance3D.new()
	n.mesh = lib[key]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func body(p: Vector3,color: String,r: float) -> MeshInstance3D:
	var n := _mesh("ball",color)
	n.position = p
	n.scale = Vector3.ONE*r
	return n


func circle(p: Vector3,r: float,color: String,dash:=false) -> MeshInstance3D:
	var n := _mesh("dash" if dash else "circle",color)
	n.position = p+UP*0.22
	n.scale = Vector3.ONE*r
	return n


func beam(a: Vector3,b: Vector3,color: String,w:=0.04,life:=0.105) -> void:
	if a.distance_squared_to(b)<0.001: return
	var n := _mesh("bar",color)
	n.position = (a+b)*0.5
	n.look_at(b,Vector3.RIGHT if absf((b-a).normalized().y)>0.96 else UP)
	n.scale = Vector3(w,w,a.distance_to(b))
	_track(n,life,"beam")


func pulse(p: Vector3,r: float,color: String,life:=0.51) -> void:
	_track(circle(p,r,color),life,"ring")


func burst(p: Vector3,color: String,num:=9,energy:=5.0) -> void:
	for i in num:
		if active.size()>260: break
		var size := random.randf_range(0.058,0.216)
		var n := _mesh("chip",color)
		n.position = p
		n.scale = Vector3(size,size*0.65,size*1.8)
		var v := Vector3(random.randf_range(-1,1),random.randf_range(0.18,1.36),random.randf_range(-1,1))*energy
		_track(n,random.randf_range(0.27,0.64),"chip",v)


func _track(n: Node3D,life: float,mode: String,v:=Vector3.ZERO) -> void:
	active.append({node=n,duration=life,left=life,mode=mode,size=n.scale,vel=v})


func tick(dt: float) -> void:
	for i in range(active.size()-1,-1,-1):
		var item := active[i]
		item.left -= dt
		var n: Node3D = item.node
		if item.left<=0:
			n.queue_free()
			active.remove_at(i)
			continue
		var t: float = item.left/item.duration
		match item.mode:
			"chip":
				n.position += item.vel*dt
				item.vel.y -= 19*dt
				n.rotation += Vector3(4,-3,5)*dt
				n.scale = item.size*t
			"ring":
				n.scale = item.size*(1.0-0.95*t*t)
			"beam":
				n.scale = Vector3(t*item.size.x,t*item.size.y,item.size.z)
