extends RefCounted
const Forge := preload("res://scripts/forge.gd")
const DARK := "1c2938"
const GRAY := "43546a"
const SHELL := "e7e2d2"
const ORANGE := "fa5920"
const LIME := "+b5ff67"
const CYAN := "+52f6ec"
const ZERO := Vector3.ZERO
const UP := Vector3.UP
var cache := {}


func group(parent: Node3D, p:=ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n


func piece(parent: Node3D, id: String, create: Callable, p:=ZERO) -> MeshInstance3D:
	if not cache.has(id):
		var b := Forge.new()
		create.call(b)
		cache[id] = b.mesh()
	var part := MeshInstance3D.new()
	part.mesh = cache[id]
	parent.add_child(part)
	part.position = p
	return part


func pilot(parent: Node3D) -> Dictionary:
	var root := group(parent)
	var rig := group(root,Vector3(0,0.95,0))
	var chest := group(rig)
	piece(chest,"suit",_suit)
	var head := piece(chest,"helmet",_helmet,Vector3(0,0.79,-0.045))
	var legs := []
	var arms := []
	var feet := []
	for i in [-1,1]:
		var leg := piece(rig,"leg",_leg,Vector3(i*0.176,0.0,0))
		legs.append(leg)
		feet.append(piece(leg,"boot",_boot,Vector3(0,-0.43,0)))
		arms.append(piece(chest,"arm"+str(i),_arm.bind(i),Vector3(i*0.36,0.48,0)))
	var hand := group(chest,Vector3(0.31,0.33,-0.55))
	var emitters := []
	for i in 3:
		emitters.append(piece(hand,"emitter"+str(i),_emitter.bind(i)))
		emitters[i].visible = i==0
	return {root=root,rig=rig,chest=chest,head=head,legs=legs,feet=feet,arms=arms,hand=hand,emitters=emitters}


func _suit(b) -> void:
	b.ball(Vector3(0,0.25,0),Vector3(0.34,0.44,0.235),DARK)
	b.pipe(Vector3(0,0.08,0),Vector3(0,0.51,0),0.234,GRAY,0.344)
	b.box(Vector3(0,0.41,-0.075),Vector3(0.56,0.31,0.36),SHELL)
	b.box(Vector3(0,0.43,-0.26),Vector3(0.125,0.28,0.028),ORANGE)
	b.box(Vector3(0,0.47,-0.286),Vector3(0.22,0.064,0.024),DARK)
	b.box(Vector3(0,0.47,-0.302),Vector3(0.16,0.024,0.014),CYAN)
	b.pipe(Vector3(0,0.55,0),Vector3(0,0.68,0),0.264,ORANGE,0.28,10)
	b.box(Vector3(0,0.03,0),Vector3(0.61,0.12,0.42),DARK)
	for i in [-1,1]:
		b.box(Vector3(i*0.29,-0.012,0.015),Vector3(0.126,0.2,0.25),GRAY)
		b.box(Vector3(i*0.29,0.033,-0.119),Vector3(0.1,0.037,0.012),"efac36")
		b.pipe(Vector3(i*0.22,0.09,0.263),Vector3(i*0.22,0.51,0.263),0.094,DARK)
		b.pipe(Vector3(i*0.22,0.33,0.263),Vector3(i*0.22,0.5,0.263),0.096,ORANGE)
	b.box(Vector3(0,0.36,0.264),Vector3(0.37,0.61,0.27),DARK)
	b.box(Vector3(0,0.42,0.393),Vector3(0.28,0.41,0.07),GRAY)
	for i in 4:
		b.box(Vector3(0,0.53-i*0.068,0.434),Vector3(0.198,0.034,0.025),CYAN if i<3 else DARK)
	b.box(Vector3(0,0.139,0.405),Vector3(0.26,0.083,0.055),ORANGE)
	b.pipe(Vector3(-0.167,0.5,0.27),Vector3(-0.198,0.98,0.28),0.016,DARK)
	b.ball(Vector3(-0.198,0.98,0.28),Vector3(0.029,0.033,0.029),"+ff8951")
	b.box(Vector3(-0.23,0.18,0.32),Vector3(0.122,0.81,0.04),ORANGE,Vector3(-0.24,0,-0.18))


func _helmet(b) -> void:
	b.ball(Vector3(0,0.016,0),Vector3(0.258,0.266,0.262),SHELL,ZERO,12,7)
	b.ball(Vector3(0,0.009,-0.085),Vector3(0.26,0.199,0.246),DARK,ZERO,12,7)
	b.ball(Vector3(0,0.025,-0.118),Vector3(0.246,0.15,0.229),"10465e",ZERO,12,6)
	b.box(Vector3(0,0.071,-0.339),Vector3(0.21,0.026,0.016),CYAN)
	b.box(Vector3(0.132,0.063,-0.306),Vector3(0.036,0.026,0.016),CYAN,Vector3(0,-0.45,0))
	b.box(Vector3(0,0.224,-0.048),Vector3(0.086,0.078,0.21),ORANGE)
	b.box(Vector3(0,-0.016,0.242),Vector3(0.102,0.251,0.036),ORANGE)
	for i in [-1,1]:
		b.pipe(Vector3(i*0.22,0,0),Vector3(i*0.275,0,0),0.117,DARK)
		b.pipe(Vector3(i*0.276,0,0),Vector3(i*0.287,0,0),0.08,ORANGE)
		b.box(Vector3(i*0.129,-0.077,0.206),Vector3(0.069,0.042,0.049),CYAN)


func _leg(b) -> void:
	b.pipe(ZERO,Vector3(0,-0.42,0),0.148,DARK,0.119)
	b.box(Vector3(0,-0.224,-0.05),Vector3(0.263,0.268,0.19),GRAY)
	b.box(Vector3(0,-0.22,0.12),Vector3(0.204,0.064,0.047),ORANGE)
	b.ball(Vector3(0,-0.426,-0.062),Vector3(0.125,0.132,0.123),SHELL)


func _boot(b) -> void:
	b.pipe(ZERO,Vector3(0,-0.42,0),0.125,GRAY,0.093)
	b.box(Vector3(0,-0.175,-0.052),Vector3(0.212,0.198,0.168),SHELL)
	b.box(Vector3(0,-0.447,-0.065),Vector3(0.238,0.15,0.391),DARK)
	b.box(Vector3(0,-0.325,0),Vector3(0.222,0.042,0.23),ORANGE)


func _arm(b,i: int) -> void:
	var elbow := Vector3(i*0.084,-0.249,-0.11)
	var end := Vector3(-0.05 if i>0 else 0.455,-0.182,-0.535)
	b.pipe(ZERO,elbow,0.102,DARK,0.119)
	b.ball(ZERO,Vector3(0.174,0.163,0.174),ORANGE if i>0 else SHELL)
	b.box(Vector3(0,0.03,0.15),Vector3(0.14,0.048,0.055),SHELL if i>0 else ORANGE)
	b.pipe(elbow,end,0.125,SHELL,0.078)
	b.ball(end,Vector3(0.093,0.096,0.125),DARK)


func _emitter(b,i: int) -> void:
	var color: String = [CYAN,"+ffc257","+ca84ff"][i]
	b.box(Vector3(0,0,0),Vector3(0.226,0.207,0.36),DARK)
	b.box(Vector3(0,0.07,-0.07),Vector3(0.25,0.16,0.382),ORANGE)
	b.pipe(Vector3(0,0.064,-0.21),Vector3(0,0.064,-0.54),0.1,color,0.045)
	for j in range(3+i):
		var dir := Vector3(cos(j*TAU/(3+i)),sin(j*TAU/(3+i)),0)
		b.pipe(Vector3(0,0.06,-0.18)+dir*0.097,Vector3(0,0.06,-0.5)+dir*(0.086+i*0.04),0.058,GRAY,0.029,5)
		b.ball(Vector3(0,0.06,-0.51)+dir*(0.086+i*0.04),Vector3(0.03,0.03,0.035),color)


func animate(p: Dictionary,t: float,pace: float,tilt: float,dive: float,kick: float) -> void:
	var stride := sin(t)*pace
	p.rig.position.y = 0.95+absf(stride)*0.058 - dive*0.49 + sin(t*0.5)*0.008
	p.rig.rotation.x = -dive*1.47
	p.chest.rotation.x = tilt*(1-dive)-pace*0.09+kick*0.12
	p.head.rotation.y = stride*0.045
	p.hand.position.z = -0.55 + kick*0.09
	for i in 2:
		var q := stride*(1 if i else -1)
		p.legs[i].rotation.x = q*0.73+0.12
		p.feet[i].rotation.x = -0.23-maxf(0,-q)*0.89
		p.arms[i].rotation.x = kick*0.11+q*0.036


func insect(parent: Node3D,kind: int,scale_factor: float) -> Dictionary:
	var root := group(parent)
	root.scale = Vector3.ONE*scale_factor
	var body := piece(root,"bug"+str(kind),_bug.bind(kind))
	var legs := []
	for i in 2:
		legs.append(piece(root,"limbs%d-%d" % [kind,i],_limbs.bind(kind,i)))
	return {root=root,body=body,legs=legs}


func _bug(b,k: int) -> void:
	var skin: String = ["b2cf39","e76a33","526d86","64ba7c","e1b650","aa5d93","aa573e","653670"][k]
	var gem: String = [LIME,"+ffae37","+ff8e31",LIME,"+fffca3","+ff67d0","+ff5356","+ff4dac"][k]
	b.ball(Vector3(0,0.46,0.33),Vector3(0.42,0.39,0.57),"332439",Vector3(0.18,0,0),8,5)
	b.ball(Vector3(0,0.605,0.33),Vector3(0.415,0.321,0.54),skin,Vector3(0.25,0,0),8,4)
	b.ball(Vector3(0,0.485,-0.18),Vector3(0.364,0.303,0.39),"352341",ZERO,8,4)
	b.ball(Vector3(0,0.57,-0.39),Vector3(0.326,0.27,0.287),skin,ZERO,8,4)
	b.ball(Vector3(0,0.413,-0.53),Vector3(0.275,0.19,0.213),"20182f",ZERO,7,4)
	for i in [-1,1]:
		b.ball(Vector3(i*0.15,0.51,-0.67),Vector3(0.095,0.061,0.087),gem,Vector3(0,0,i*0.26),6,3)
		b.pipe(Vector3(i*0.18,0.31,-0.56),Vector3(i*0.29,0.38,-0.85),0.083,"e0c398",0.05,5)
		b.pipe(Vector3(i*0.29,0.38,-0.85),Vector3(i*0.13,0.49,-0.94),0.051,"f3e7ad",0,5)
		for h in 3:
			b.ball(Vector3(i*0.364,0.55,0.1+h*0.164),Vector3(0.066,0.08,0.065),gem,ZERO,5,3)
		if k in [2,6,7]:
			for j in 3:
				var p := Vector3(i*0.27,0.64,j*0.28-0.18)
				b.ball(p,Vector3(0.26,0.29,0.32),skin,Vector3(-0.38,0,0),7,4)
				b.pipe(p,Vector3(i*0.61,1.0,0.19)+p,0.128,"34233b",0,5)
		if k in [1,4,7]:
			b.pipe(Vector3(i*0.14,0.71,-0.37),Vector3(i*0.42,1.07,-0.54),0.053,DARK,0.018,5)
			b.ball(Vector3(i*0.42,1.07,-0.54),Vector3.ONE*0.057,gem,ZERO,5,3)
	if k in [3,5]:
		b.ball(Vector3(0,0.71,0.43),Vector3(0.51,0.55,0.52),skin)
		for j in 6:
			b.ball(Vector3(cos(j)*0.365,0.98,sin(j)*0.365+0.43),Vector3.ONE*0.159,gem,ZERO,6,4)
	if k in [2,6,7]:
		b.pipe(Vector3(0,0.66,-0.55),Vector3(0,1.09,-0.94),0.16,"eed5b3",0,6)
		b.ball(Vector3(0,0.92,0.15),Vector3(0.16,0.126,0.31),gem,ZERO,7,4)
	if k==7:
		for j in range(-2,3):
			b.pipe(Vector3(j*0.12,0.72,0.41),Vector3(j*0.4,1.54-abs(j)*0.14,0.8),0.12,gem,0.02,6)


func _limbs(b,k: int,g: int) -> void:
	if k==4:
		var side := 1 if g else -1
		b.ball(Vector3(side*0.67,0.72,0.16),Vector3(0.68,0.046,0.321),"ffdda3",Vector3(-0.27,0.15*side,0),7,3)
	for j in 3:
		var i := 1 if (j+g)%2==0 else -1
		var knee := Vector3(i*(0.715 if j==1 else 0.59),0.7 if k!=1 or j<2 else 1.06,(j-1)*0.49)
		var foot := Vector3(i*0.868,0.01,(j-1)*0.84)
		b.pipe(Vector3(i*0.154,0.436,(j-1)*0.29),knee,0.084,"392238",0.067,5)
		b.pipe(knee,foot,0.096,"301d39",0.017,5)
		b.pipe(knee,knee.lerp(foot,0.24),0.104,"b4683b",0.088,5)


func shuttle(parent: Node3D) -> Node3D:
	return piece(parent,"shuttle",_craft)


func _craft(b) -> void:
	b.box(Vector3(0,1.38,0.31),Vector3(2.97,2.16,5.07),DARK)
	b.ball(Vector3(0,1.56,-1.39),Vector3(1.82,1.295,2.85),SHELL,ZERO,10,6)
	b.ball(Vector3(0,1.96,-2.68),Vector3(1.432,0.89,1.426),"17435a",ZERO,10,5)
	b.box(Vector3(0,0.36,2.92),Vector3(2.85,0.29,2.55),GRAY,Vector3(0.15,0,0))
	b.box(Vector3(0,1.44,2.87),Vector3(1.99,1.782,0.065),"0d2430")
	for i in [-1,1]:
		b.box(Vector3(i*1.11,1.45,2.88),Vector3(0.1,1.85,0.09),CYAN)
		b.box(Vector3(i*1.68,1.81,0.1),Vector3(0.7,1.3,4.9),ORANGE)
		b.box(Vector3(i*2.91,1.51,0.03),Vector3(3.62,0.49,2.38),GRAY,Vector3(0,-i*0.31,0))
		b.box(Vector3(i*3.44,1.81,0.41),Vector3(1.89,0.167,1.52),SHELL,Vector3(0,-i*0.31,0))
		b.box(Vector3(i*1.53,2.55,2.1),Vector3(0.36,2.31,1.32),ORANGE,Vector3(0.51,0,-i*0.19))
		for z in [-1,1]:
			var p:=Vector3(i*3.82,0,z*1.54+0.45)
			b.pipe(p+UP*0.79,p+UP*2.5,0.81,DARK,0.732,10)
			b.pipe(p+UP*1.42,p+UP*2.24,0.849,ORANGE,0.838,10)
			b.pipe(p+UP*0.735,p+UP*0.891,0.66,CYAN)
			b.pipe(p+UP*2.26,p+UP*2.58,0.6,GRAY)
			b.pipe(Vector3(i*1.28,0.1,z*1.87),Vector3(i*1.24,1.2,z*1.87),0.164,DARK)
			b.box(Vector3(i*1.28,0.118,z*1.87),Vector3(0.53,0.229,0.86),GRAY)


func prop(parent: Node3D,id: String,p: Vector3) -> Node3D:
	return piece(parent,id,_device.bind(id),p)


func _device(b,kind: String) -> void:
	match kind:
		"lift":
			b.pipe(Vector3(0,-0.75,0),UP*0.16,6.55,GRAY,6.54,12)
			b.pipe(UP*0.15,UP*0.176,6.08,DARK,6.08,12)
			b.ring(UP*0.19,5.76,0.095,CYAN,60,ZERO,5)
			b.ring(UP*0.192,3.67,0.16,"e4d8ab",60,ZERO,6)
			for i in 8:
				var d := Vector3(cos(i*PI/4),0,sin(i*PI/4))
				b.pipe(d*6.26,d*6.26+UP*0.7,0.136,ORANGE)
				b.pipe(d*6.26+UP*0.69,d*6.26+UP*0.813,0.116,CYAN)
		"sample":
			b.pipe(ZERO,UP*0.6,0.29,DARK)
			b.pipe(UP*0.19,UP*0.56,0.31,"+afff6a")
			b.ring(UP*0.067,0.53,0.045,LIME,14)
		"hive":
			for i in 11:
				var d := Vector3(cos(i*TAU/11),0,sin(i*TAU/11))
				b.pipe(d*1.29-UP*0.43,d*1.82+UP*(0.89+0.84*sin(i*3)),0.58,"5f315e",0.03,5)
				b.ball(d*1.15+UP*0.56,Vector3(0.44,0.635,0.44),"b9457c",ZERO,7,4)
				b.ball(d*1.24+UP*0.98,Vector3(0.251,0.34,0.251),"+ff8552",ZERO,6,4)
			b.ball(UP*0.4,Vector3(1.23,0.5,1.23),"462c53")
		"relay","radar":
			b.pipe(-UP*0.75,UP*0.38,1.33,DARK,1.15)
			b.pipe(UP*0.32,UP*5.82,0.48,GRAY,0.241)
			for j in 4:
				b.pipe(UP*(1.92+j*0.84),UP*(2.23+j*0.84),0.48-j*0.05,ORANGE)
			for i in [-1,1]:
				b.pipe(Vector3(i*1.2,0,0),UP*2.5,0.13,SHELL)
				b.box(Vector3(i*0.71,4.856,0),Vector3(0.32,1.27,0.41),SHELL)
			b.pipe(UP*5.82,Vector3(0,6.9,-0.82),0.18,SHELL,1.78,12)
			b.pipe(UP*5.83,Vector3(0,7.56,-1.34),0.07,DARK)
			b.ball(Vector3(0,7.59,-1.34),Vector3(0.13,0.14,0.13),CYAN)
			b.box(Vector3(0,1.13,0.56),Vector3(0.853,1.321,0.38),ORANGE)
			b.box(Vector3(0,1.4,0.763),Vector3(0.669,0.376,0.065),CYAN)
		"drone","guard","medic":
			b.ball(ZERO,Vector3(0.54,0.313,0.48),SHELL)
			b.box(Vector3(0,0.016,-0.38),Vector3(0.51,0.23,0.21),DARK)
			b.box(Vector3(0,0.014,-0.51),Vector3(0.313,0.096,0.06),LIME if kind=="medic" else CYAN)
			for i in [-1,1]:
				var a := Vector3(i*0.59,-0.03,0)
				b.pipe(a-UP*0.13,a+UP*0.21,0.233,ORANGE)
				b.pipe(a-UP*0.19,a-UP*0.121,0.158,CYAN)
		"pod":
			b.pipe(ZERO,UP*1.73,0.81,DARK,0.62,8)
			b.pipe(UP*1.392,UP*1.85,0.8,ORANGE,0.49)
			for i in 4:
				var q := Vector3(cos(i*PI/2),0,sin(i*PI/2))
				b.pipe(q*1.05,q*0.65+UP*1.53,0.14,SHELL)
				b.pipe(q*1.0+UP*0.19,q*0.88+UP*0.79,0.16,CYAN)
		"skiff":
			b.box(UP*0.74,Vector3(2.51,1.512,3.21),ORANGE,Vector3(0.27,0,0.087))
			b.box(Vector3(0,1.31,-0.91),Vector3(2.546,0.6,0.664),DARK,Vector3(0.22,0,0.09))
			b.box(Vector3(0,0.42,0.44),Vector3(6.8,0.28,1.481),GRAY,Vector3(0,0.45,-0.13))
		"mech":
			for i in [-1,1]:
				b.box(Vector3(i*0.67,1.49,0),Vector3(0.68,0.62,0.97),ORANGE)
				b.box(Vector3(i*0.67,1.43,-0.517),Vector3(0.36,0.262,0.126),CYAN)
				b.box(Vector3(i*0.254,0.58,0),Vector3(0.386,1.105,0.574),GRAY)
			b.box(Vector3(0,1.13,0.384),Vector3(1.28,1.026,0.68),DARK)
		_:
			b.box(Vector3(0,0.457,0),Vector3(1.583,0.944,1.293),GRAY)
			b.box(Vector3(0,0.94,0),Vector3(1.63,0.133,1.33),ORANGE)
			for i in [-1,1]:
				b.box(Vector3(i*0.45,0.503,0),Vector3(0.11,1.08,1.387),DARK)
			b.box(Vector3(0,0.613,0.67),Vector3(0.5,0.131,0.125),CYAN)


func hangar(parent: Node3D) -> void:
	var b := Forge.new()
	b.box(Vector3(0,-0.31,0),Vector3(22,0.49,9),DARK)
	b.pipe(Vector3(-1.51,-0.19,0),Vector3(-1.51,0.012,0),1.428,GRAY,1.42,36)
	for i in [1.14,1.34,1.89]:
		b.ring(Vector3(-1.51,0.025,0),i,0.033,CYAN if i<1.3 else ORANGE,100,ZERO,10)
	for i in range(-5,6):
		var x := i*1.8
		b.box(Vector3(x,-0.076,0),Vector3(0.02,0.078,8),"7591a1")
		b.box(Vector3(x,0.165,-3.45),Vector3(1.79,0.47,0.362),GRAY)
		b.box(Vector3(x,0.353,-3.251),Vector3(1.39,0.042,0.029),CYAN)
		if i%3==0:
			b.box(Vector3(x,2.34,-3.46),Vector3(0.365,5.822,0.5),DARK,Vector3(0,0,0.25))
			b.box(Vector3(x,2.34,-3.194),Vector3(0.033,5.822,0.04),"+6795ab",Vector3(0,0,0.25))
			b.box(Vector3(x,4.41,-3.24),Vector3(2.487,0.21,0.144),"+f9edd5")
	b.box(Vector3(0,4.61,-3.36),Vector3(22,0.42,1.29),GRAY)
	for i in 4:
		b.box(Vector3(-4+i*0.54,-0.012,2),Vector3(0.182,0.042,0.83),ORANGE,Vector3(0,-0.52,0))
	b.mount(parent)
	var ship := shuttle(parent)
	ship.position = Vector3(-6.4,0.97,-14.56)
	ship.rotation.y = 0.82
	ship.scale = Vector3.ONE*0.53


func laboratory(parent: Node3D,p: Vector3) -> void:
	var b:=Forge.new()
	for i in [-1,1]:
		var side:=Vector3(i*4.8,0,-5.6)
		b.box(side+UP*1.21,Vector3(4.8,3.51,4.2),GRAY)
		b.box(side+UP*2.03,Vector3(4.92,0.73,4.3),SHELL)
		b.box(side+UP*3.03,Vector3(5.12,0.38,4.63),ORANGE)
		for j in 4:
			b.box(side+Vector3(-1.5+j,1.94,2.173),Vector3(0.68,0.49,0.04),"163653")
		b.pipe(side+UP*3,side+UP*5.46,0.117,DARK)
		b.ball(side+UP*5.46,Vector3.ONE*0.18,CYAN)
	b.box(Vector3(0,3.15,-3.8),Vector3(5.6,0.43,1.19),DARK)
	b.box(Vector3(0,3.16,-3.18),Vector3(4.8,0.19,0.045),CYAN)
	b.mount(parent,p)


func camp(parent: Node3D,p: Vector3) -> void:
	var b:=Forge.new()
	for i in 3:
		var q:=Vector3(i*0.98-1.25,0,4.86+i*0.49)
		b.box(q,Vector3(0.94,1.48,0.76),GRAY,Vector3(0.12,0.1,0))
		b.box(q+UP*0.52,Vector3(0.96,0.22,0.79),ORANGE)
	for j in 2:
		var sign_offset:=Vector3(4.5,0,-2.5+j*6.1)
		b.pipe(sign_offset-UP*2,sign_offset+UP*3.55,0.074,DARK)
		b.box(sign_offset+UP*3.11+Vector3(0.68,0,0),Vector3(1.4,0.85,0.064),ORANGE)
		b.box(sign_offset+UP*3.11+Vector3(0.4,0,0),Vector3(0.16,0.85,0.086),SHELL)
	b.mount(parent,p)
