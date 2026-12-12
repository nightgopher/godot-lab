extends RefCounted
## 将低多边形几何体合批。每个可动部件只需一个网格，发光面与受光面分开。
const UP := Vector3.UP
const ZERO := Vector3.ZERO
var points := [PackedVector3Array(),PackedVector3Array()]
var normals := [PackedVector3Array(),PackedVector3Array()]
var colors := [PackedColorArray(),PackedColorArray()]
var ink := Color.WHITE
var layer := 0
var palette := {}


func paint(code: String) -> void:
	layer = 1 if code.begins_with("+") else 0
	if not palette.has(code):
		palette[code] = Color(code.trim_prefix("+"))
	ink = palette[code]


func face(a: Vector3,b: Vector3,c: Vector3,outward: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.dot(outward)<0:
		n = -n
		var temp := b
		b = c
		c = temp
	points[layer].append(a)
	points[layer].append(b)
	points[layer].append(c)
	for i in 3:
		normals[layer].append(n)
		colors[layer].append(ink)


func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,away: Vector3) -> void:
	face(a,b,c,away)
	face(c,d,a,away)


func box(p: Vector3, size: Vector3, code: String, rot:=ZERO) -> void:
	paint(code)
	var axes := Basis.from_euler(rot)
	var x := axes.x*size.x*0.5
	var y := axes.y*size.y*0.5
	var z := axes.z*size.z*0.5
	for i in [-1,1]:
		var a: Vector3 = x*i
		var b: Vector3 = y*i
		var c: Vector3 = z*i
		quad(p+a-y-z,p+a-y+z,p+a+y+z,p+a+y-z,a)
		quad(p+b-x-z,p+b-x+z,p+b+x+z,p+b+x-z,b)
		quad(p+c-x-y,p+c-x+y,p+c+x+y,p+c+x-y,c)


func pipe(a: Vector3,b: Vector3,r: float,code: String,tip:=-1.0,sides:=8) -> void:
	if tip<0: tip=r
	var axis := (b-a).normalized()
	var x := axis.cross(UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var prior := x
	paint(code)
	for i in range(1,sides+1):
		var angle := TAU*i/sides
		var u := x*cos(angle)+y*sin(angle)
		face(a,a+u*r,a+prior*r,-axis)
		face(a+prior*r,a+u*r,b+prior*tip,u+prior)
		if tip>0.0:
			face(a+u*r,b+u*tip,b+prior*tip,u+prior)
			face(b,b+u*tip,b+prior*tip,axis)
		prior = u


func ball(p: Vector3,size: Vector3,code: String,rot:=ZERO,sides:=9,rings:=5) -> void:
	var axes := Basis.from_euler(rot).scaled_local(size)
	var prev := PackedVector3Array()
	paint(code)
	for j in rings+1:
		var elev := PI*(float(j)/rings-0.5)
		var next := PackedVector3Array()
		for i in sides:
			var angle := TAU*i/sides
			var v := Vector3(cos(angle)*cos(elev),sin(elev),sin(angle)*cos(elev))
			next.append(p+axes*v)
		if j>0:
			for i in sides:
				var k := (i+1)%sides
				var outward := next[i]+prev[k]-2*p
				if j>1: face(prev[i],prev[k],next[i],outward)
				if j<rings: face(next[i],prev[k],next[k],outward)
		prev = next


func ring(p: Vector3,r: float,width: float,code: String,segments:=40,rot:=ZERO,gaps:=0) -> void:
	var axes := Basis.from_euler(rot)
	paint(code)
	for i in segments:
		if gaps and i%gaps==0: continue
		var u := axes*Vector3(cos(i*TAU/segments),0,sin(i*TAU/segments))
		var v := axes*Vector3(cos((i+1)*TAU/segments),0,sin((i+1)*TAU/segments))
		quad(p+u*r,p+u*(r+width),p+v*(r+width),p+v*r,axes.y)


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for index in 2:
		if points[index].is_empty(): continue
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points[index]
		data[Mesh.ARRAY_NORMAL] = normals[index]
		data[Mesh.ARRAY_COLOR] = colors[index]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.83
		if index==1:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(m.get_surface_count()-1,mat)
	return m


func mount(parent: Node3D, at:=ZERO, shadows:=true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh()
	parent.add_child(n)
	n.position = at
	if not shadows:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
