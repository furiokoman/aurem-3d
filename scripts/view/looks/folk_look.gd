class_name FolkLook
extends FoeLook
## Wer im Dorf lebt (VillageData.PEOPLE, look siehe villager.gd), dazu die
## Strohpuppen aus dem Prolog und Mira, die Eule.

var what := "man"
var _blink := 0.0


func setup(n: Node2D) -> void:
	foe = n
	if n is Enemy:
		what = "puppet"
		_puppet(n)
		return
	var l: Dictionary = n.def.look if "def" in n else {"kind": "owl"}
	if l.get("kind", "") == "owl":
		what = "owl"
		_owl(not "def" in n)
		return
	var k := float(l.get("size", 1.0))
	build(1.72 * k, 1.0 if k < 1.15 else 1.25)
	jo("skirt", "hips")
	jo("glow", "torso", Vector3(0, 0.1, 0))
	if fresh("folk/" + String(n.def.id)):
		_dress(l, 1.0 if k < 1.15 else 1.25, k < 0.75)
	wear()
	var style_: String = l.get("style", "short")
	var hair: Color = FoeLook.lift(l.get("hair", Color(0.3, 0.2, 0.15)), 0.2)
	if style_ == "tail":
		_ribbon(Vector3(0, 0.80, 0.14), hair, 6, 0.09, 0.09)
	elif style_ == "long":
		_ribbon(Vector3(0, 0.72, 0.13), hair, 8, 0.10, 0.24)


func _dress(l: Dictionary, b: float, child: bool) -> void:
	var coat := FoeLook.lift(l.coat, 0.36)
	var skin: Color = l.get("skin", Color(0.93, 0.77, 0.65))
	var hair := FoeLook.lift(l.get("hair", Color(0.3, 0.2, 0.15)), 0.2)
	var style_: String = l.get("style", "short")
	var sash: Color = l.get("sash", coat.darkened(0.45))
	torso(coat, b, sash)
	limbs(coat, coat.lightened(0.05), coat.darkened(0.5), WOOD.darkened(0.45), b)
	gown(coat, coat.darkened(0.25), 0.40 if child else (0.72 if style_ in ["bun", "braid", "long"] else 0.50), 0.27, b)
	for s: String in ["r", "l"]:
		hand(s, skin, 0.05 * b)
		p("fore_" + s, Kit.loft([[Vector3(0, -0.22, 0), 0.085 * b, 0.085 * b], [Vector3(0, -0.17, 0), 0.082 * b, 0.082 * b]], 12), coat.darkened(0.3))
	p("torso", Kit.loft([[Vector3(0, 0.44, 0), 0.13 * b, 0.12], [Vector3(0, 0.52, -0.005), 0.085, 0.085]], 12), coat.darkened(0.2))
	if l.get("apron", false):
		p("torso", box(0.22 * b, 0.30, 0.02), Color(0.86, 0.78, 0.64), Vector3(0, 0.22, -0.158 * b), Vector3(-5, 0, 0))
		p("skirt", Kit.loft([[Vector3(0, -0.40, -0.09), 0.17, 0.16], [Vector3(0, 0.03, -0.035), 0.12, 0.11]], 12), Color(0.86, 0.78, 0.64))
		for s: float in [-1.0, 1.0]:
			bar("torso", Vector3(s * 0.09, 0.36, -0.15 * b), Vector3(s * 0.07, 0.50, -0.02), 0.012, Color(0.7, 0.6, 0.48))
	skull(skin, 1.18 if child else 1.0)
	var big := 1.18 if child else 1.0
	for s: float in [-1.0, 1.0]:
		eye(Vector3(s * 0.041, 0.187, -0.1045) * big, s, skin, Color(0.24, 0.30, 0.30) if hash(l) % 2 else Color(0.30, 0.19, 0.10), hair.darkened(0.25), 1.22 * big)
	if style_ != "bald":
		tress(hair, big)
	match style_:
		"bun":
			p("head", ball(0.085), hair, Vector3(0, 0.36, 0.08))
			bar("head", Vector3(-0.12, 0.38, 0.08), Vector3(0.12, 0.35, 0.08), 0.01, Color(0.8, 0.6, 0.3))
		"braid":
			for i in 5:
				p("torso", ball(0.052 - i * 0.004), hair, Vector3(-0.11, 0.50 - i * 0.085, -0.10 - i * 0.012))
			p("torso", ball(0.024), sash.lightened(0.3), Vector3(-0.11, 0.06, -0.155))
		"long":
			for s: float in [-1.0, 1.0]:
				p("head", Kit.loft([[Vector3(0, -0.34, 0.0), 0.012, 0.01], [Vector3(0, -0.1, 0), 0.04, 0.03], [Vector3(0, 0.24, 0), 0.045, 0.045]], 8), hair, Vector3(s * 0.125, 0, -0.03))
	if l.get("beard", false):
		p("head", Kit.loft([[Vector3(0, -0.16, 0.0), 0.01, 0.01], [Vector3(0, -0.04, 0), 0.075, 0.05], [Vector3(0, 0.07, 0.01), 0.10, 0.07], [Vector3(0, 0.12, 0.03), 0.10, 0.06]], 10), hair, Vector3(0, 0, -0.08))
	match String(l.get("hat", "")):
		"captain":
			p("head", Kit.loft([[Vector3(0, 0.25, 0), 0.27, 0.14], [Vector3(0, 0.40, 0), 0.17, 0.10], [Vector3(0, 0.47, 0), 0.03, 0.03]], 12), coat.darkened(0.4))
			p("head", Kit.loft([[Vector3(0, 0.24, 0), 0.28, 0.15], [Vector3(0, 0.265, 0), 0.277, 0.148]], 12), Color(0.95, 0.78, 0.36))
		"cone":
			p("head", Kit.loft([[Vector3(0, 0.22, 0), 0.34, 0.34], [Vector3(0, 0.24, 0), 0.33, 0.33], [Vector3(0, 0.44, 0), 0, 0]], 16), Color(0.82, 0.69, 0.44))
	# Was sie in der Hand halten
	match String(l.get("item", "")):
		"stick":
			bar("weapon", Vector3(0, -0.72, 0), Vector3(0, 0.30, 0), 0.02, WOOD)
			p("weapon", ball(0.04), WOOD.darkened(0.2), Vector3(0, 0.31, 0))
		"wood":
			bar("weapon", Vector3(0, -0.12, 0), Vector3(0, 0.75, 0), 0.028, Color(0.70, 0.52, 0.33))
			bar("weapon", Vector3(-0.09, 0.06, 0), Vector3(0.09, 0.06, 0), 0.02, WOOD)
		"bottle":
			p("weapon", ball(0.085), Color(0.45, 1.0, 0.6), Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, 0.7)
			bar("weapon", Vector3(0, 0.1, 0), Vector3(0, 0.19, 0), 0.025, Color(0.85, 0.95, 0.9))
		"wrench":
			bar("weapon", Vector3(0, -0.1, 0), Vector3(0, 0.28, 0), 0.02, IRON.lightened(0.2))
			p("weapon", ball(0.06), IRON.lightened(0.2), Vector3(0, 0.31, 0), Vector3.ZERO, Vector3(1, 1, 0.5))
		"hammer":
			bar("weapon", Vector3(0, -0.14, 0), Vector3(0, 0.34, 0), 0.022, WOOD)
			p("weapon", box(0.11, 0.12, 0.26), IRON.lightened(0.1), Vector3(0, 0.36, 0))
		"scroll":
			p("weapon", Kit.loft([[Vector3(0, -0.13, 0), 0.045, 0.045], [Vector3(0, 0.13, 0), 0.045, 0.045]], 10), Color(0.95, 0.90, 0.76), Vector3(0, 0.02, 0), Vector3(0, 0, 80))


func look(delta: float) -> void:
	_t += delta
	match what:
		"man":
			_live(delta)
		"puppet":
			_stand_straw(delta)
		"owl":
			_fly(delta)


func _live(delta: float) -> void:
	var n = foe
	stand(n, delta, 7.0)
	if n.watching:
		var to: Vector2 = Vector2(View.player.global_position.x - n.global_position.x, View.player.depth - n.depth)
		yaw = lerp_angle(yaw, atan2(-to.x, -to.y), 1.0 - exp(-6.0 * delta))
		rotation.y = yaw
	var b := sin(_t * 1.8)
	var l: Dictionary = n.def.look
	var item: String = l.get("item", "")
	var q := {"torso": Vector3(-2 + b, 0, 0), "head": Vector3(2 + sin(_t * 0.7) * 3.0, sin(_t * 0.43) * 12.0, 0), "arm_l": Vector3(8, 0, -10 - b), "fore_l": Vector3(16, 0, 0),
		"arm_r": Vector3(24 if item != "" else 8, 0, 12 + b), "fore_r": Vector3(62 if item != "" else 16, 0, 0), "leg_l": Vector3(3, 0, -4), "leg_r": Vector3(-3, 0, 4), "blade": Vector3(0.1, 1, -0.35)}
	if item == "stick":
		q.arm_r = Vector3(38, 0, 12)
		q.fore_r = Vector3(48, 0, 0)
		q.blade = Vector3(0.05, 1, -0.1)
	if l.get("bent", false):
		q.torso = Vector3(-24 + b, 0, 0)
		q.head = Vector3(20, 0, 0)
	if n._step > 0.05:
		phase += delta * 9.0
		var r := Rig.run_pose(phase, 0.45)
		for k: String in ["leg_r", "leg_l", "shin_r", "shin_l", "hips", "hips_at", "arm_l"]:
			q[k] = r[k]
	elif item == "hammer":
		var k := pow(maxf(0.0, sin(_t * 2.4)), 3.0)
		q.arm_r = Vector3(60 + k * 70.0, 0, 8)
		q.fore_r = Vector3(50, 0, 0)
	elif item == "wood":
		q.arm_r = Vector3(70 + sin(_t * 3.4) * 45.0, sin(_t * 1.7) * 40.0, 0)
		q.fore_r = Vector3(20, 0, 0)
		q.blade = Vector3(0, 0.7, -0.7)
	blend(q, 9.0, delta)
	if l.has("glow"):
		aura(l.glow, 0.45, Vector3(0.75, 1.15, 0.75))


# --- Strohpuppe -------------------------------------------------------------

func _puppet(e) -> void:
	jo("root")
	jo("wheel_a", "root", Vector3(0, 0.16, -0.24))
	jo("wheel_b", "root", Vector3(0, 0.16, 0.24))
	var kind: String = e.kind
	if fresh("puppet/" + kind):
		var wood := Color(0.55, 0.38, 0.24)
		var straw := Color(0.93, 0.79, 0.44)
		var rope := Color(0.55, 0.33, 0.22)
		bar("root", Vector3(0, 0, 0), Vector3(0, 1.4, 0), 0.055, wood)
		bar("root", Vector3(-0.66, 1.30, 0), Vector3(0.66, 1.30, 0), 0.045, wood)
		p("root", Kit.loft([[Vector3(0, 0.52, 0), 0.38, 0.30], [Vector3(0, 0.62, 0), 0.36, 0.29], [Vector3(0, 0.95, 0), 0.33, 0.26], [Vector3(0, 1.42, 0), 0.40, 0.30], [Vector3(0, 1.48, 0), 0.2, 0.16]], 14), straw)
		for i in 14:
			var a := TAU * i / 14.0
			p("root", spike(0.20, 0.04), straw.darkened(0.12 * (i % 2)), Vector3(cos(a) * 0.33, 0.56, sin(a) * 0.26), Vector3(180 - 14 * sin(a), 0, 14 * cos(a)))
			p("root", spike(0.13, 0.035), straw, Vector3(0.56 + 0.12 * (i % 2) if i < 7 else -0.56 - 0.12 * (i % 2), 1.30, 0), Vector3(i * 51, 0, 0))
		for y: float in [0.80, 1.20]:
			p("root", Kit.loft([[Vector3(0, y, 0), 0.375, 0.30], [Vector3(0, y + 0.05, 0), 0.375, 0.30]], 14), rope)
		p("root", ball(0.26), straw, Vector3(0, 1.70, 0))
		p("root", Kit.loft([[Vector3(0, 1.48, 0), 0.17, 0.16], [Vector3(0, 1.53, 0), 0.17, 0.16]], 12), rope)
		for q: Array in [[0.17, 0.012, Color(0.80, 0.17, 0.15)], [0.13, 0.018, straw], [0.055, 0.03, Color(0.80, 0.17, 0.15)]]:
			for z: float in [-1.0, 1.0]:
				p("root", Kit.loft([[Vector3.ZERO, q[0], q[0]], [Vector3(0, q[1], 0), q[0], q[0]]], 16), q[2], Vector3(0, 1.70, z * 0.235), Vector3(90 * z, 0, 0))
		if kind == "heavy":
			for y: float in [0.66, 1.03]:
				p("root", Kit.loft([[Vector3(0, y, 0), 0.40, 0.32], [Vector3(0, y + 0.10, 0), 0.40, 0.32]], 14), Color(0.42, 0.43, 0.48))
		if kind == "wheels":
			p("root", box(0.5, 0.08, 0.7), wood.darkened(0.2), Vector3(0, 0.26, 0))
			for w: String in ["wheel_a", "wheel_b"]:
				for s: float in [-1.0, 1.0]:
					p(w, Kit.loft([[Vector3.ZERO, 0.16, 0.16], [Vector3(0, 0.05, 0), 0.16, 0.16]], 12), wood.darkened(0.3), Vector3(s * 0.28, 0, 0), Vector3(0, 0, 90))
					bar(w, Vector3(s * 0.31, -0.12, 0), Vector3(s * 0.31, 0.12, 0), 0.02, straw)
		else:
			p("root", box(0.6, 0.07, 0.6), wood.darkened(0.25), Vector3(0, 0.03, 0))
	wear()


func _stand_straw(delta: float) -> void:
	var e = foe
	stand(e, delta, 8.0)
	var k: float = e.data.size.y / 96.0
	var fat: float = e.data.size.x / 44.0
	scale = Vector3(fat, k, fat)
	var fall: float = e._fall * e._fall
	j.root.rotation = Vector3(deg_to_rad(clampf(e._wobble, -35.0, 35.0)) * e.facing * -1.0 + 1.45 * fall, 0, 0)
	j.root.position.y = 0.4 * fall
	var roll: float = e.global_position.x * 0.12
	j.wheel_a.rotation.x = roll
	j.wheel_b.rotation.x = roll
	if e._flash > 0.0 and not Settings.reduce_flashes:
		flash = maxf(flash, e._flash * 9.0)
	tick_flash(delta)


# --- Mira -------------------------------------------------------------------

func _owl(flying: bool) -> void:
	jo("root")
	jo("body", "root", Vector3(0, 1.15 if not flying else 0.0, 0))
	jo("head", "body", Vector3(0, 0.34, -0.02))
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		jo("wing_" + q[0], "body", Vector3(q[1] * 0.26, 0.16, 0.02))
		jo("tip_" + q[0], "wing_" + q[0], Vector3(q[1] * 0.75, 0, 0))
	if fresh("owl/%s" % flying):
		var body := Color(0.60, 0.48, 0.40)
		var light := Color(0.94, 0.86, 0.74)
		var dark := Color(0.38, 0.29, 0.26)
		p("body", Kit.loft([[Vector3(0, -0.46, 0.05), 0.10, 0.10], [Vector3(0, -0.34, 0.02), 0.26, 0.24], [Vector3(0, -0.05, 0), 0.34, 0.31], [Vector3(0, 0.22, 0), 0.28, 0.26], [Vector3(0, 0.36, 0), 0.12, 0.12]], 16), body)
		p("body", ball(0.27), light, Vector3(0, -0.06, -0.10), Vector3.ZERO, Vector3(0.95, 1.25, 0.85))
		for i in 4:
			for q in 3 + i % 2:
				p("body", ball(0.026), dark, Vector3((q - (2 + i % 2) * 0.5) * 0.11, 0.12 - i * 0.12, -0.325 + absf(q - 1.0) * 0.02 + absf(i - 1.5) * 0.012), Vector3.ZERO, Vector3(1, 1.6, 0.5))
		for i in 5:
			p("body", Kit.loft([[Vector3(0, -0.42, 0), 0.05, 0.012], [Vector3(0, 0, 0), 0.05, 0.02]], 6), dark if i % 2 == 0 else body, Vector3((i - 2) * 0.07, -0.30, 0.20), Vector3(-38, 0, (i - 2) * 7))
		for s: float in [-1.0, 1.0]:
			for i in 3:
				p("body", spike(0.13, 0.026), Color(0.9, 0.7, 0.33), Vector3(s * 0.11 + (i - 1) * 0.045, -0.46, -0.05), Vector3(-100 if not flying else -160, (i - 1) * 16, 0))
		p("head", ball(0.27), body, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.08, 0.95, 1.0))
		for s: float in [-1.0, 1.0]:
			p("head", ball(0.15), light, Vector3(s * 0.115, 0.13, -0.17), Vector3(0, -s * 20, 0), Vector3(1, 1, 0.45))
			p("head", ball(0.092), Color(1.0, 0.74, 0.2), Vector3(s * 0.115, 0.135, -0.215), Vector3.ZERO, Vector3(1, 1, 0.5), 0.5)
			p("head", ball(0.052), Color(0.08, 0.06, 0.1), Vector3(s * 0.112, 0.135, -0.25), Vector3.ZERO, Vector3(1, 1, 0.5))
			p("head", spike(0.26, 0.075), dark, Vector3(s * 0.17, 0.28, -0.03), Vector3(-10, 0, -s * 26))
		p("head", spike(0.13, 0.045), Color(0.9, 0.7, 0.33), Vector3(0, 0.07, -0.25), Vector3(-150, 0, 0))
		if not flying:
			bar("root", Vector3.ZERO, Vector3(0, 0.62, 0), 0.10, WOOD.darkened(0.2))
			bar("root", Vector3(-0.42, 0.62, 0), Vector3(0.42, 0.62, 0), 0.065, WOOD)
		for q: Array in [["r", 1.0], ["l", -1.0]]:
			var s: float = q[1]
			p("wing_" + q[0], BeastLook.skin(Vector3(-s * 0.05, 0.05, -0.10), Vector3(s * 0.75, 0.05, -0.16), Vector3(s * 0.75, 0, 0.34)), body)
			p("wing_" + q[0], BeastLook.skin(Vector3(-s * 0.05, 0.05, -0.10), Vector3(s * 0.75, 0, 0.34), Vector3(-s * 0.05, 0, 0.36)), body)
			p("tip_" + q[0], BeastLook.skin(Vector3(0, 0.05, -0.16), Vector3(s * 0.8, 0.03, 0.06), Vector3(0, 0, 0.34)), body.darkened(0.1))
			for i in 6:
				p("tip_" + q[0], Kit.loft([[Vector3(0, -0.40, 0), 0.02, 0.008], [Vector3(0, -0.1, 0), 0.06, 0.012], [Vector3(0, 0, 0), 0.04, 0.012]], 6), dark if i % 2 == 0 else body, Vector3(s * i * 0.15, 0.01, 0.20 - i * 0.03), Vector3(90, s * (i * 9), 0))
				p("wing_" + q[0], Kit.loft([[Vector3(0, -0.32, 0), 0.02, 0.008], [Vector3(0, -0.1, 0), 0.06, 0.012], [Vector3(0, 0, 0), 0.05, 0.012]], 6), dark if i % 2 == 1 else body, Vector3(s * i * 0.14, 0.0, 0.28), Vector3(90, 0, 0))
	wear()
	what = "owl"


func _fly(delta: float) -> void:
	var n = foe
	var flying: bool = not "def" in n
	if flying:
		position = Vector3(n.global_position.x, -n.global_position.y, n.depth) * Sketch.S
		yaw = atan2(-n._dir, 0.0)
		rotation.y = yaw
		scale = Vector3.ONE * 1.5
	else:
		stand(n, delta, 3.0)
	var beat := sin(_t * 15.0)
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		if flying:
			j["wing_" + q[0]].rotation = Vector3(0, 0, q[1] * (0.15 + beat * 0.7))
			j["tip_" + q[0]].rotation = Vector3(0, 0, q[1] * (sin(_t * 15.0 - 0.8) * 0.6))
		else:
			# Angelegt
			j["wing_" + q[0]].rotation = Vector3(0, -q[1] * 0.55, -q[1] * 1.5)
			j["wing_" + q[0]].scale = Vector3(0.62, 0.8, 0.8)
			j["tip_" + q[0]].visible = false
	j.head.rotation = Vector3(0.1 * sin(_t * 0.8), (0.9 * sin(_t * 0.5)) if not flying else 0.0, 0.12 * sin(_t * 0.6))


## Kopfhaar aus Strähnen, die vom Scheitel herabfallen.
func tress(c: Color, big: float) -> void:
	stuff = Surfaces.WOOD
	p("head", Kit.loft([
		[Vector3(0, 0.075, 0.085), 0.070, 0.042], [Vector3(0, 0.14, 0.075), 0.104, 0.066], [Vector3(0, 0.20, 0.050), 0.120, 0.092],
		[Vector3(0, 0.245, 0.024), 0.121, 0.116], [Vector3(0, 0.285, 0.008), 0.108, 0.122], [Vector3(0, 0.325, 0.010), 0.066, 0.080], [Vector3(0, 0.338, 0.012), 0.015, 0.02]], 14), c.darkened(0.2), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * big)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var n := 120 if WorldLook.fine else 36
	for i in n:
		var y := lerpf(1.0, -0.45, (i + 0.5) / n)
		var a := i * 2.39996
		var r := sqrt(1.0 - y * y)
		var d := Vector3(sin(a) * r, y, cos(a) * r)
		if (d.z < -0.30 and d.y < 0.55) or (d.z < 0.10 and d.y < 0.05):
			continue
		var way := Vector3(d.x * 1.1 + (0.5 if d.x > -0.1 else -0.5) * maxf(d.y, 0.0), -0.75 + 0.35 * d.y, d.z * 0.9 + 0.1).normalized()
		way = (way + Vector3(dice.randf_range(-0.12, 0.12), dice.randf_range(-0.1, 0.1), dice.randf_range(-0.12, 0.12))).normalized()
		var side := way.cross(-d).normalized()
		var b := Basis(side, way, side.cross(way).normalized())
		if b.z.dot(-d) > 0.0:
			b = Basis(-side, way, (-side).cross(way).normalized())
		var long := dice.randf_range(0.10, 0.15)
		p("head", prim("lock%d" % (i % 5), Kit.lock.bind(1.0, 0.15 + 0.02 * (i % 5), 0.75 + 0.16 * (i % 5))), c.lightened(dice.randf_range(0.0, 0.1)) if i % 2 else c.darkened(dice.randf_range(0.0, 0.16)), Vector3(d.x * 0.116, 0.195 + d.y * 0.138, 0.012 + d.z * 0.122) * big, b.get_euler() * (180.0 / PI), Vector3(0.7, 1.0, 0.45) * long * big)
	stuff = -1
