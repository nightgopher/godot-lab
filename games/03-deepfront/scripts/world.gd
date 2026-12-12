extends RefCounted
## 以 XZ 平面记录导航，以同一个函数计算角色、落点与地表高度。
const Forge := preload("res://scripts/forge.gd")
const Models := preload("res://scripts/models.gd")
const UP := Vector3.UP
const FWD := Vector3.FORWARD
const ZERO := Vector3.ZERO
const RADIUS := 118.0
const PALETTES := [
	["be643b","dd8953","df9252","f0af6d","995147","653b46","ffce74","ff7052","bc72fb"],
	["517685","77afbc","96ced1","bededf","435576","30455f","a7f5f8","569fff","ffd1ac"],
	["475458","6f8770","8d9d72","aabc76","464565","373655","9be6af","ce6dc5","ffcf61"]
]
const SKY := [
	["215180","ffd49d","e7a28e","ffe6ca"],
	["233165","d4edfe","69bed2","e1f5ff"],
	["2a214b","fac2c8","dda1eb","ffe2cd"],
	["050f24","274866","87d7e3","fff4e9"]
]
var parent: Node3D
var models: Models
var rng := RandomNumberGenerator.new()
var planet := -1
var points: Array[Dictionary] = []
var blocks: Array[Dictionary] = []
var grid := AStarGrid2D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var lift := ZERO
var spawn := ZERO
var phase := 0.0
var colors: Array
var structures: Array[Dictionary] = []
var air := 0.0
var storm := 0.0
var clouds: MultiMeshInstance3D
var drops: Array[Vector3] = []
var stations := ["中继塔","数据舱","孵化核心","撤离坪","雷达站","侦察机","失事货舱","异星样本","虫巢"]


func _init(root: Node3D,art: Models,index: int,world_seed: int,backdrop: WorldEnvironment) -> void:
	parent = root
	models = art
	planet = index
	rng.seed = world_seed
	phase = rng.randf_range(0,TAU)
	_lighting(backdrop)
	if index < 0:
		models.hangar(root)
		return
	colors = PALETTES[index]
	_layout()
	_landscape()
	_navigation()
	_weather()


func _lighting(backdrop: WorldEnvironment) -> void:
	var idx := planet if planet>=0 else 3
	var swatch: Array = SKY[idx]
	if backdrop.environment:
		env=backdrop.environment
	else:
		env.sky=Sky.new()
		var material:=ShaderMaterial.new()
		material.shader=preload("res://shaders/sky.gdshader")
		env.sky.sky_material=material
		env.sky.radiance_size=Sky.RADIANCE_SIZE_64
		backdrop.environment=env
	var mat: ShaderMaterial = env.sky.sky_material
	mat.set_shader_parameter("zenith",Color(swatch[0]))
	mat.set_shader_parameter("horizon",Color(swatch[1]))
	mat.set_shader_parameter("planet",Color(swatch[2]))
	mat.set_shader_parameter("direction",Vector3(0.39,0.295,-1) if planet>=0 else Vector3(-0.29,0.223,-1))
	mat.set_shader_parameter("stars",0.24 if idx<2 else 0.92)
	mat.set_shader_parameter("radius",0.177 if planet>=0 else 0.257)
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b1d5f2" if idx!=2 else "dfccff")
	env.ambient_light_energy = 0.43
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_white = 5.1
	env.fog_enabled = planet>=0
	env.fog_light_color = Color(swatch[1])
	env.fog_light_energy = 0.81
	env.fog_sky_affect = 0.08
	env.fog_density = 0.0033
	parent.add_child(sun)
	sun.rotation_degrees = Vector3(-42,-33,0) if planet>=0 else Vector3(-41,44,0)
	sun.light_color = Color(swatch[3])
	sun.light_energy = 0.755
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80
	sun.shadow_bias = 0.05
	if planet<0:
		var edge := OmniLight3D.new()
		edge.light_color = Color("38c9ff")
		edge.light_energy = 1.2
		edge.omni_range = 5
		parent.add_child(edge)
		edge.position = Vector3(-3,1,-1)


func height(p: Vector3) -> float:
	if planet<0: return 0
	var wave := sin(p.x*0.083+phase)*1.24+cos(p.z*0.117-phase)*0.91+sin((p.z+p.x)*0.146)*0.49
	var offset := p-lift
	var d := sqrt(offset.x*offset.x+offset.z*offset.z)
	return wave*smoothstep(8,17,d)


func floor_at(p: Vector3) -> Vector3:
	return Vector3(p.x,height(p),p.z)


func _layout() -> void:
	spawn = Vector3(0,0,76)
	var turn := rng.randf_range(-0.31,0.31)
	lift = Vector3(71,0,52).rotated(UP,turn)
	spawn = floor_at(spawn)
	# 随机偏移三个互不重叠的任务区，出生点朝向第一座中继塔。
	var main := [Vector3(-15,0,25),Vector3(-64,0,-32),Vector3(36,0,-62)]
	for i in 3:
		var p: Vector3 = main[i].rotated(UP,turn)+Vector3(rng.randf_range(-14,14),0,rng.randf_range(-10,10))
		_site(i,p)
	_site(3,lift)
	if planet==1:
		_site(0,Vector3(55,0,-7).rotated(UP,turn))
		_site(0,Vector3(-86,0,31).rotated(UP,turn))
	if planet==2:
		points[1].title="科研基地"
		models.laboratory(parent,points[1].pos)
		for i in [-1,1]:
			var lab_pos: Vector3=points[1].pos+Vector3(i*4.8,0,-5.6)
			blocks.append({p=lab_pos,r=2.92,h=3.1})
	_site(7,Vector3(4,0,68))
	_site(5,Vector3(-6,0,62))
	for id in [4,6,8,8,8,7,7,7,7,7,7,7,7]:
		for attempt in 90:
			var p := FWD.rotated(UP,rng.randf()*TAU)*rng.randf_range(20,105)
			if clear(p,14.0):
				_site(id,p)
				break


func _site(id: int,p: Vector3) -> void:
	var kind: String = ["relay","cache","hive","lift","radar","drone","skiff","sample","hive"][id]
	var pos := floor_at(p)
	var obj := models.prop(parent,kind,pos)
	if id == 5: obj.position.y+=0.66
	if id == 6: obj.rotation.y = rng.randf()*TAU
	if id in [0,1,2,4,6,8]:
		var body_radius: float=[1.03,0.85,1.48,0.0,1.03,0.0,1.61,0.0,1.48][id]
		structures.append({p=pos,r=body_radius,h=6.0 if id in [0,4] else 1.7,node=obj})
	if id==6:
		models.camp(parent,pos)
	var focus := Vector3(0,1.1,0)
	var point := {id=id,title=stations[id],pos=pos,node=obj,done=false,active=false,progress=0.0,
		delay=0.0,ring=null,focus=focus}
	if id!=7:
		var b := Forge.new()
		var radius := 3.8 if id!=3 else 5.5
		b.ring(UP*0.28,radius,0.1,"+ffcc54" if id<3 else "+69deda",48,ZERO,3)
		point.ring = b.mount(parent,pos,false)
	points.append(point)


func clear(p: Vector3,margin: float) -> bool:
	if p.distance_to(spawn)<margin+3: return false
	if planet==2 and points.size()>1 and p.distance_to(points[1].pos)<margin+9: return false
	for o in points:
		if o.pos.distance_to(p)<margin+(9 if o.id==3 else 3): return false
	return true


func corner(x: int,z: int) -> Vector3:
	return floor_at(Vector3(x+0.61*sin(x*12.3+z*6.9),0,z+0.58*cos(z*10.9-x*8.8)))


func soil_color(v: float) -> String:
	var value:=clampf(v*2.44+1.18,0,2.999)
	var i:=floori(value)
	return Color(colors[i]).lerp(Color(colors[i+1]),value-i).darkened(0.13).to_html(false)


func _landscape() -> void:
	var b := Forge.new()
	var soil := FastNoiseLite.new()
	soil.seed = rng.randi_range(0,100000)
	soil.frequency = 0.046
	for x in range(-150,150,3):
		for z in range(-150,150,3):
			var a := corner(x,z)
			var c := corner(x+3,z+3)
			var v := soil.get_noise_2d(x,z)+rng.randf_range(-0.088,0.088)
			b.paint(soil_color(v))
			b.face(a,floor_at(corner(x+3,z)),c,UP)
			b.paint(soil_color(v+0.073*sin(x*7.2-z*3.8)))
			b.face(a,c,corner(x,z+3),UP)
	b.mount(parent,ZERO,false)
	b = Forge.new()
	for i in 89:
		var a := TAU*i/89.0
		var p := FWD.rotated(UP,a)*rng.randf_range(138,161)
		var h := rng.randf_range(10,39)+sin(a*7)*5
		var r := rng.randf_range(12,24)
		if planet==0:
			b.pipe(p-UP*4,p+UP*h,r,colors[4],r*0.67,7)
			b.pipe(p+UP*(h-1.7),p+UP*(h+0.32),r*0.81,colors[0],r*0.77,7)
		else:
			b.pipe(p-UP*6,p+Vector3(r*0.55,h,0),r,colors[4],0.1,6)
			b.pipe(p+Vector3(r*0.37,h*0.64,0),p+Vector3(r*0.55,h,0),r*0.39,colors[3],0.1,6)
	for i in 250:
		var a := TAU*i/250.0
		var p := floor_at(FWD.rotated(UP,a)*rng.randf_range(125,129))
		b.ball(p,Vector3(5,4+rng.randf()*4,5),colors[5],ZERO,6,4)
	b.mount(parent,ZERO,false)
	b = Forge.new()
	for j in 98:
		var p := floor_at(FWD.rotated(UP,rng.randf()*TAU)*sqrt(rng.randf())*112)
		var r := rng.randf_range(1.2,4.1)
		if not clear(p,r+3.2) or not room(p,r+5.5): continue
		var h := r*rng.randf_range(0.83,1.57)
		blocks.append({p=p,r=r,h=h})
		var tilt:=Vector3(sin(j*6.9),0,cos(j*11.3))*r*0.25
		b.pipe(p-UP*1.08,p+UP*(0.76*h)+tilt,r*1.25,colors[5],r*0.83,6)
		b.pipe(p+UP*(0.61*h)+tilt,p+UP*h+tilt*1.8,r*0.94,colors[4],r*0.61,6)
		if planet==0:
			b.ball(p+UP*h+tilt*1.8,Vector3(r*0.88,r*0.25,r*0.68),colors[0],tilt*0.3,7,4)
		elif planet==1:
			b.pipe(p+UP*(h-0.37)+tilt,p+UP*h*1.35+tilt*1.8,r*0.91,colors[2],r*0.29,7)
		else:
			b.pipe(p+UP*h,p+UP*(h+2.7)+tilt,0.35,"452753",0.22,6)
			b.ball(p+UP*(h+2.6)+tilt,Vector3(2.65,0.84,2.65),"9b447d",tilt*0.27,8,4)
			b.ball(p+UP*(h+2.39)+tilt,Vector3(2.51,0.29,2.51),"+e887ca",tilt*0.27,8,4)
		for i in 3:
			var skirt:=p+Vector3(r*0.91,0,0).rotated(UP,j+i*1.9)
			b.ball(skirt,Vector3(0.43*r,0.35*r,0.42*r),colors[4],tilt*0.31,6,4)
		for i in 3:
			var a := Vector3(r*0.56,0,0).rotated(UP,i*TAU/3.0)
			b.pipe(p+a+UP*0.82*h,p+a*1.45+UP*(h+rng.randf_range(0.23,1.45)),0.35,colors[8],0,5)
	b.mount(parent)
	b = Forge.new()
	for j in 1070:
		var p := floor_at(Vector3(rng.randf_range(-122,122),0,rng.randf_range(-122,122)))
		if p.distance_to(lift)<7: continue
		var r := rng.randf_range(0.09,0.49)
		if j%5:
			b.ball(p,Vector3(r,r*0.58,r*0.85),colors[4 if j%3 else 0],ZERO,5,3)
		else:
			for i in 4:
				var a := FWD.rotated(UP,i*1.65+j)*r
				b.pipe(p-UP*0.15,p+a*1.6+UP*r*rng.randf_range(1.5,3.65),r*0.43,colors[6+i%3],0,4)
	b.mount(parent,ZERO,false)
	# 撤离通道边缘的信标也标出可探索边界。
	b = Forge.new()
	for i in 80:
		var p := floor_at(FWD.rotated(UP,i*TAU/80)*RADIUS)
		b.pipe(p-UP*0.36,p+UP*1.73,0.082,"293948")
		b.pipe(p+UP*1.59,p+UP*1.9,0.124,"+ff8330")
	b.mount(parent,ZERO,false)


func room(p: Vector3,r: float) -> bool:
	for o in blocks:
		var d := p-Vector3(o.p)
		if d.x*d.x+d.z*d.z<(o.r+r)*(o.r+r): return false
	return true


func walkable(p: Vector3) -> Vector3:
	p=slide(p,0.46)
	for o in structures:
		if not o.node.visible: continue
		var delta := Vector3(p.x-o.p.x,0,p.z-o.p.z)
		if delta.length()<o.r+0.35:
			p=o.p+(delta.normalized() if delta.length()>0.001 else FWD)*(o.r+0.35)
	return floor_at(p)


func slide(p: Vector3,r: float) -> Vector3:
	p.y = 0
	p = p.limit_length(RADIUS)
	for o in blocks:
		if absf(o.p.x-p.x)>r+o.r or absf(o.p.z-p.z)>r+o.r: continue
		var d := Vector3(p.x-o.p.x,0,p.z-o.p.z)
		if d.length_squared()<(o.r+r)*(o.r+r):
			p+=d.normalized()*(o.r+r-d.length())
	return floor_at(p)


func _navigation() -> void:
	grid.region = Rect2i(-40,-40,81,81)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for o in blocks:
		var k := cell(o.p)
		for x in range(k.x-2,k.x+3):
			for z in range(k.y-2,k.y+3):
				if Vector3(x*3,o.p.y,z*3).distance_to(o.p)<o.r+1.55 and grid.is_in_bounds(x,z):
					grid.set_point_solid(Vector2i(x,z))
	for x in range(-40,41):
		for z in range(-40,41):
			if x*x+z*z>1580: grid.set_point_solid(Vector2i(x,z))


func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/3),roundi(p.z/3))


func near_cell(p: Vector3) -> Vector2i:
	var start := cell(p)
	if not grid.is_point_solid(start): return start
	var best := start
	var r := INF
	for x in range(start.x-3,start.x+4):
		for y in range(start.y-3,start.y+4):
			var c := Vector2i(x,y)
			if not grid.is_in_boundsv(c) or grid.is_point_solid(c): continue
			var d := Vector2(x*3-p.x,y*3-p.z).length()
			if d<r:
				r = d
				best = c
	return best


func path(a: Vector3,b: Vector3) -> Array:
	var cells := grid.get_id_path(near_cell(a),near_cell(b),true)
	var route := []
	for i in range(1,cells.size()):
		route.append(floor_at(Vector3(cells[i].x*3,0,cells[i].y*3)))
	return route


func clip_distance(origin: Vector3,dir: Vector3,limit: float,width:=0.0,camera_only:=false) -> float:
	# 射线与圆柱的交点。镜头、瞄准和追击都以同一批岩石为边界。
	var a := dir.x*dir.x+dir.z*dir.z
	if a<0.0001: return limit
	var solids := structures if camera_only else blocks
	for o in solids:
		if camera_only and not o.node.visible: continue
		var x: float = o.p.x-origin.x
		var z: float = o.p.z-origin.z
		var t := (x*dir.x+z*dir.z)/a
		if t<0 or t>limit+o.r+width: continue
		var r: float = o.r+width
		var diff := r*r-pow(x-t*dir.x,2)-pow(z-t*dir.z,2)
		if diff<0: continue
		t = maxf(0.0,t-sqrt(diff/a))
		if t<limit and origin.y+dir.y*t<o.p.y+o.h+0.23:
			limit = t
	return limit


func _weather() -> void:
	var b := Forge.new()
	b.box(ZERO,[Vector3(0.23,0.014,0.016),Vector3(0.044,0.059,0.04),Vector3(0.046,0.052,0.038)][planet],["efba81","+eaffff","+c1f483"][planet])
	clouds = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.mesh()
	mm.instance_count = 300
	clouds.multimesh = mm
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(clouds)
	for i in mm.instance_count:
		drops.append(Vector3(rng.randf_range(-18,18),rng.randf_range(-2,12),rng.randf_range(-18,18)))


func weather(dt: float,p: Vector3,time: float) -> void:
	storm = smoothstep(0.42,0.96,sin(time*0.078+phase))
	env.fog_density = 0.0033 + storm * [0.014,0.011,0.009][planet]
	sun.light_energy = 0.755-storm*0.25
	air += dt
	if air < 0.033: return
	clouds.position = p
	var mm := clouds.multimesh
	mm.visible_instance_count = int(60+storm*240)
	for i in mm.visible_instance_count:
		var d := drops[i]
		d.x = wrapf(d.x+air*(3.1+storm*12.0 if planet==0 else 0.9),-18,18)
		d.y = wrapf(d.y+air*[-0.5,-2.36,0.54][planet],-2,12)
		d.z = wrapf(d.z+air*sin(i*2.0+time),-18,18)
		drops[i] = d
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,d))
	air = 0
