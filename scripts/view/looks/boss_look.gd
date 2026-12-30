class_name BossLook
extends FoeLook
## Die 25 Bosse. Wer auf Beinen steht, ist ein Kleid auf dem Gerüst von
## FoeLook (dress_...); Maske, Thron, Sonne, Krake und so weiter haben eigene
## Knochen (bones_, make_, act_). Wechselt ein Balken Körper, Form oder Größe,
## wird die Figur neu gebaut.

const THROW := ["volley", "shuriken", "fan", "fireball", "snare", "cannon", "embers", "anchor"]
const CUT := ["dash", "triple_dash", "blink", "iaido", "cleave", "crescent", "pincer", "counter"]
const POUND := ["slam", "quake", "meteor", "eruption", "toll", "smite"]
const MASTERS := [Color(0.9, 0.2, 0.35), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.4, 0.9, 0.5)]
const BONE := Color(0.95, 0.94, 0.9)
const VOID := Color(0.55, 0.3, 0.95)
const OWN := ["mask", "throne", "blades", "flood", "sun", "kraken", "moth", "namenlos"]

var shape := ""
var armed := true
var lit := 1.0
var _sig := ""
var _goo := []
var _swing := 0.0


func setup(e: Node2D) -> void:
	foe = e
	_sig = _look_now()
	shape = e.kind
	if shape == "nihil" and e.form == "lihin":
		shape = "lihin"
	_goo = []
	var sz: Vector2 = e.data.size
	var key := "boss/%s/%s/%s" % [shape, e.def.id, _sig]
	if shape in OWN:
		stance = "beast"
		jo("root")
		call("bones_" + shape, sz * Sketch.S)
		if fresh(key):
			call("make_" + shape, sz * Sketch.S)
		wear()
		call("after_" + shape, sz * Sketch.S) if has_method("after_" + shape) else null
	else:
		var l: Dictionary = e.def.get("look", {})
		var bulk: float = {"vael": 1.05, "korrag": 1.5, "sarukh": 1.0, "ren": 0.85, "nihil": 1.0, "lihin": 1.0, "shadow": 0.6, "rubble": 1.35}.get(shape, l.get("bulk", 1.0))
		stance = "wide" if bulk > 1.3 else "still"
		build(sz.y * Sketch.S * 0.98, bulk)
		low = jo("low", "weapon", Vector3(0, 0.1, 0))
		tip = jo("tip", "weapon", Vector3(0, 0.9, 0))
		for q: Array in [["skirt", "hips", Vector3.ZERO], ["orbit", "torso", Vector3(0, 0.25, 0)], ["off", "hand_l", Vector3.ZERO], ["disc", "torso", Vector3(0, 0.68, 0.2)],
				["ball", "weapon", Vector3.ZERO], ["core", "torso", Vector3(0, 0.25, -0.14)]]:
			jo(q[0], q[1], q[2])
		for i in 3:
			jo("bit%d" % i, "weapon", Vector3(0, 0.62 + i * 0.27, 0))
		if fresh(key):
			call("dress_" + shape)
		wear()
		trail = SlashTrailFx.new()
		trail.color = l.get("trim", AURA.get(shape, VOID)).lerp(Color.WHITE, 0.25)
		add_child(trail)
		_after_boss(l)
	mat.set_shader_parameter("glow", 1.0)


const AURA := {"vael": Color(0.6, 0.3, 1.0), "korrag": Color(0.4, 0.8, 1.0), "sarukh": Color(1.0, 0.7, 0.3), "ren": Color(0.5, 0.9, 0.5),
	"nihil": Color(0.5, 0.25, 0.95), "lihin": Color(1.0, 0.9, 0.6), "namenlos": Color(0.6, 0.4, 1.0), "shadow": Color(0.6, 0.3, 0.95), "rubble": Color(0.6, 0.4, 1.0)}


func _look_now() -> String:
	var b = foe
	var stage: int = b.bar_i if b.kind in ["mask", "throne", "blades", "rubble", "nihil"] or "plates" in b.def.get("look", {}).get("extras", []) else mini(b.bar_i, 1) if b.kind == "sarukh" else 0
	return "%s,%s,%d,%d,%s" % [b.kind, b.form, int(b.data.size.y), stage, not is_nan(b._stone_x)]


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	j.clear()
	pose.clear()
	_aura = null
	human = false
	setup(foe)
	Smoke.puff(View, position + Vector3.UP * float(foe.data.size.y) * Sketch.S * 0.5)


func _after_boss(l: Dictionary) -> void:
	var extras: Array = l.get("extras", [])
	match shape:
		"vael":
			_ribbon(Vector3(-0.1, 0.40, 0.16), Color(0.45, 0.24, 0.62), 8, 0.13, 0.30)
			_ribbon(Vector3(0.12, 0.40, 0.16), Color(0.24, 0.27, 0.34), 7, 0.13, 0.28)
		"korrag":
			_ribbon(Vector3(0, 0.42, 0.22), Color(0.07, 0.33, 0.36).darkened(0.15), 8, 0.14, 0.75)
		"ren":
			_ribbon(Vector3(-0.1, 0.72, 0.18), Color(0.8, 0.22, 0.2), 8, 0.11, 0.05)
			_ribbon(Vector3(0.1, 0.72, 0.18), Color(0.8, 0.22, 0.2), 7, 0.11, 0.05)
		"nihil", "lihin":
			_ribbon(Vector3(0, 0.42, 0.18), Color(0.16, 0.08, 0.28), 10, 0.15, 0.8)
	if "scarf" in extras:
		_ribbon(Vector3(-0.05, 0.48, 0.12), l.trim, 8, 0.12, 0.13)
		_ribbon(Vector3(0.05, 0.48, 0.12), l.trim, 7, 0.12, 0.12)
	if "sash" in extras:
		_ribbon(Vector3(0.12, 0.02, 0.14), l.trim, 6, 0.10, 0.10)
	if "stone" == String(l.get("weapon", "")) and not is_nan(foe._stone_x):
		pass
	if shape == "shadow" or shape == "rubble":
		tip.position.y = 0.75 * u
	armed = foe.form != "fists"


# ---------------------------------------------------------------------------
# Akt I
# ---------------------------------------------------------------------------

func dress_vael() -> void:
	var coat := Color(0.30, 0.34, 0.44)
	var lining := Color(0.50, 0.27, 0.70)
	var steel := Color(0.74, 0.78, 0.87)
	torso(coat, 1.08, steel.darkened(0.35))
	p("torso", box(0.09, 0.52, 0.03), lining, Vector3(-0.03, 0.24, -0.155), Vector3(-6, 0, 28))
	limbs(coat.lightened(0.05), coat.darkened(0.2), coat.darkened(0.4), DARK)
	rags(lining, coat.darkened(0.12), 10, 0.62, 1.1)
	hood(coat, 0.26)
	skull(Color(0.82, 0.7, 0.62).darkened(0.2), 0.98)
	p("head", Kit.loft([[Vector3(0, 0, -0.10), 0.03, 0.03], [Vector3(0, 0.08, -0.095), 0.07, 0.06], [Vector3(0, 0.17, -0.09), 0.09, 0.075], [Vector3(0, 0.27, -0.07), 0.04, 0.03]], 12), Color(0.9, 0.9, 0.95), Vector3(0.05, 0.02, -0.01))
	p("head", box(0.09, 0.016, 0.02), lining.lightened(0.25), Vector3(0.055, 0.19, -0.178), Vector3(0, -12, 4), Vector3.ONE, 1.0)
	p("head", ball(0.02), Color(0.7, 0.4, 1.0), Vector3(-0.05, 0.19, -0.13), Vector3.ZERO, Vector3.ONE, 1.0)
	# Schulterplatte auf der Schwertseite
	for i in 3:
		p("arm_r", Kit.loft([[Vector3(0, -0.02, 0), 0.15 - i * 0.012, 0.14], [Vector3(0, 0.05, 0), 0.10, 0.10]], 10), steel.darkened(0.2 + i * 0.06), Vector3(0.03, 0.05 - i * 0.07, 0), Vector3(0, 0, 16))
	hand("l", Color(0.82, 0.7, 0.62))
	hand("r", Color(0.82, 0.7, 0.62))
	# Gebrochene Klinge, die Stücke schweben davor
	bar("weapon", Vector3(0, -0.16, 0), Vector3(0, 0.07, 0), 0.022, DARK)
	p("weapon", box(0.05, 0.03, 0.24), lining, Vector3(0, 0.08, 0))
	p("weapon", Kit.loft([[Vector3(0, 0.09, 0), 0.014, 0.05], [Vector3(0, 0.38, 0), 0.013, 0.05], [Vector3(0, 0.50, 0.04), 0.0, 0.0]], 4), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.15)
	for i in 3:
		p("bit%d" % i, Kit.loft([[Vector3(0, -0.12, 0.02), 0.0, 0.0], [Vector3(0, -0.02, 0), 0.013, 0.05 - i * 0.008], [Vector3(0, 0.12, -0.01), 0.0, 0.0]], 4), steel, Vector3.ZERO, Vector3(0, 0, i * 9.0 - 9.0), Vector3.ONE, 0.2)
		p("bit%d" % i, box(0.03, 0.2, 0.006), VOID.lightened(0.2), Vector3.ZERO, Vector3(0, 0, i * 9.0 - 9.0), Vector3.ONE, 1.0)


func dress_korrag() -> void:
	var coat := Color(0.09, 0.42, 0.46)
	var dark := Color(0.12, 0.22, 0.27)
	var skin := Color(0.68, 0.50, 0.41)
	var brass := Color(0.86, 0.63, 0.30)
	var kelp := Color(0.28, 0.55, 0.33)
	torso(dark, 1.5, brass.darkened(0.25))
	p("torso", Kit.loft([[Vector3(0, -0.02, 0.03), 0.27, 0.20], [Vector3(0, 0.25, 0.03), 0.33, 0.235], [Vector3(0, 0.45, 0.02), 0.31, 0.21], [Vector3(0, 0.54, 0.01), 0.15, 0.13]], 16), coat)
	p("torso", box(0.16, 0.5, 0.05), dark.lightened(0.05), Vector3(0, 0.22, -0.20), Vector3(-6, 0, 0))
	for i in 4:
		bar("torso", Vector3(-0.09, 0.08 + i * 0.1, -0.235), Vector3(0.09, 0.12 + i * 0.1, -0.235), 0.013, brass)
	limbs(coat, coat.darkened(0.12), dark, brass.darkened(0.5), 1.45)
	for s: String in ["r", "l"]:
		p("fore_" + s, Kit.loft([[Vector3(0, -0.18, 0), 0.135, 0.135], [Vector3(0, -0.04, 0), 0.115, 0.115]], 12), brass.darkened(0.1))
		p("shin_" + s, Kit.loft([[Vector3(0, -0.08, 0), 0.14, 0.14], [Vector3(0, 0.0, 0), 0.15, 0.15]], 12), brass.darkened(0.35))
		hand(s, skin, 0.10)
		for i in 5:
			var a := i * 1.3
			p("arm_" + s, ball(0.05 - i * 0.004), brass.lightened(0.2), Vector3(sin(a) * 0.07, 0.10 - i * 0.012, cos(a) * 0.07))
	for i in 9:
		var a := TAU * (i + 0.5) / 9.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.4:
			continue
		p("skirt", Kit.loft([[Vector3(0, -0.62, 0.12), 0.05, 0.02], [Vector3(0, -0.3, 0.08), 0.12, 0.02], [Vector3(0, 0.02, 0), 0.10, 0.03]], 8), coat.darkened(0.18), Vector3(sin(a) * 0.22, 0, cos(a) * 0.17), Vector3(0, rad_to_deg(a), 0))
	# Messingkragen, Tangbart, Zweispitz
	p("torso", Kit.loft([[Vector3(0, 0.46, 0), 0.20, 0.18], [Vector3(0, 0.60, 0), 0.23, 0.21]], 14), brass)
	skull(skin, 1.15)
	for i in 7:
		var x := (i - 3) * 0.045
		p("head", Kit.loft([[Vector3(0, -0.22 + absf(x) * 0.9, 0.02), 0.008, 0.008], [Vector3(0, -0.06, -0.01), 0.034, 0.03], [Vector3(0, 0.09, 0), 0.03, 0.03]], 7), kelp if i % 2 == 0 else kelp.darkened(0.2), Vector3(x, 0, -0.15 + absf(x) * 0.35))
	p("head", Kit.loft([[Vector3(0, 0.24, 0), 0.36, 0.13], [Vector3(0, 0.29, 0), 0.34, 0.12], [Vector3(0, 0.40, 0), 0.20, 0.09], [Vector3(0, 0.52, 0), 0.03, 0.03]], 14), dark)
	p("head", Kit.loft([[Vector3(0, 0.235, 0), 0.375, 0.14], [Vector3(0, 0.265, 0), 0.37, 0.138]], 14), brass)
	p("head", ball(0.045), Color(0.5, 0.95, 1.0), Vector3(0, 0.37, -0.11), Vector3.ZERO, Vector3.ONE, 0.9)
	eyes(Color(0.6, 1.0, 0.95), 0.19, -0.152, 0.055, 0.025, 14)
	if foe.form != "fists":
		_anchor(brass)
	else:
		p("weapon", ball(0.13), skin)
		p("off", ball(0.13), skin)


func _anchor(brass: Color) -> void:
	var iron := Color(0.42, 0.46, 0.52)
	bar("ball", Vector3(0, 0.0, 0), Vector3(0, 0.95, 0), 0.045, iron)
	bar("ball", Vector3(0, 0.18, -0.22), Vector3(0, 0.18, 0.22), 0.035, brass)
	var last := Vector3(0, 0.95 - 0.40 * cos(-1.25), 0.40 * sin(-1.25))
	for i in range(1, 9):
		var a := -1.25 + 2.5 * i / 8.0
		var at := Vector3(0, 0.50 + 0.42 * cos(a) , 0.42 * sin(a))
		if i > 1:
			bar("ball", last, at, 0.045, iron)
		last = at
	for s: float in [-1.0, 1.0]:
		p("ball", spike(0.22, 0.085), iron.lightened(0.1), Vector3(0, 0.62, s * 0.40), Vector3(180 + s * 28, 0, 0))
	p("ball", Kit.loft([[Vector3(0, -0.02, 0), 0.10, 0.03], [Vector3(0, 0.02, 0), 0.10, 0.03]], 10), brass, Vector3(0, -0.02, 0))


func dress_sarukh() -> void:
	var robe := Color(0.86, 0.52, 0.21)
	var cloth := Color(0.96, 0.90, 0.76)
	var skin := Color(0.56, 0.37, 0.26)
	var gold := Color(1.0, 0.80, 0.32)
	var awake: bool = foe.bar_i >= 1
	torso(robe, 1.0, gold)
	p("torso", Kit.loft([[Vector3(0, 0.16, -0.02), 0.03, 0.135], [Vector3(0, 0.48, -0.01), 0.12, 0.145]], 10), skin)
	p("torso", box(0.075, 0.60, 0.02), cloth, Vector3(0.02, 0.24, -0.158), Vector3(-4, 0, -34))
	limbs(skin, skin, robe.darkened(0.2), skin)
	gown(robe, gold.darkened(0.15), 0.72, 0.31)
	p("skirt", box(0.11, 0.52, 0.02), cloth, Vector3(0.03, -0.28, -0.21), Vector3(12, 0, 0))
	for s: String in ["r", "l"]:
		p("arm_" + s, Kit.loft([[Vector3(0, -0.28, 0.02), 0.13, 0.15], [Vector3(0, 0.05, 0), 0.10, 0.10]], 12), robe.lightened(0.06))
		p("fore_" + s, Kit.loft([[Vector3(0, -0.21, 0), 0.075, 0.075], [Vector3(0, -0.15, 0), 0.075, 0.075]], 10), gold)
		hand(s, skin)
	for i in 11:
		var a := PI * 0.5 + (i - 5) * 0.32
		p("torso", ball(0.042), gold if i % 2 == 0 else Color(0.2, 0.65, 0.67), Vector3(cos(a) * 0.20, 0.46 - sin(a) * 0.05, -sin(a) * 0.155), Vector3.ZERO, Vector3.ONE, 0.15)
	skull(skin, 1.02)
	p("head", Kit.loft([[Vector3(0, -0.24, 0.0), 0.0, 0.0], [Vector3(0, -0.04, -0.01), 0.042, 0.035], [Vector3(0, 0.07, 0), 0.06, 0.04]], 9), cloth, Vector3(0, 0, -0.105))
	for s: float in [-1.0, 1.0]:
		p("head", box(0.055, 0.014, 0.02), cloth, Vector3(s * 0.052, 0.215, -0.127), Vector3(0, -s * 16, s * 10))
	p("head", ball(0.022), gold, Vector3(0, 0.245, -0.125), Vector3.ZERO, Vector3.ONE, 0.7)
	if awake:
		eyes(Color(1.0, 0.92, 0.55), 0.185, -0.128, 0.05, 0.022, 0)
	else:
		eyes_shut(0.185, -0.13)
	sun_ring("disc", 0.36, awake)


func eyes_shut(y: float, z: float) -> void:
	for s: float in [-1.0, 1.0]:
		p("head", box(0.05, 0.012, 0.014), DARK, Vector3(s * 0.05, y, z), Vector3(0, -s * 16, 0))


func sun_ring(node: String, r: float, awake: bool) -> void:
	var gold := Color(1.0, 0.82, 0.36) if awake else Color(0.62, 0.48, 0.26)
	var g := 1.0 if awake else 0.0
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		bar(node, Vector3(sin(a), cos(a), 0) * r, Vector3(sin(b), cos(b), 0) * r, 0.026, gold, g)
		bar(node, Vector3(sin(a), cos(a), 0) * r * 0.78, Vector3(sin(b), cos(b), 0) * r * 0.78, 0.01, gold, g)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(sin(a), cos(a), 0)
		bar(node, d * r, d * r * (1.6 if awake and i % 2 == 0 else 1.32), 0.045, gold, g, 0.0)


func dress_ren() -> void:
	var leaf := Color(0.24, 0.42, 0.27)
	var bark := Color(0.36, 0.26, 0.20)
	var straw := Color(0.80, 0.67, 0.40)
	var skin := Color(0.7, 0.56, 0.46)
	torso(bark, 0.85, bark.darkened(0.4))
	limbs(bark.lightened(0.05), bark, bark.darkened(0.2), bark.darkened(0.4), 0.85)
	# Mantel aus drei Reihen Blättern
	for row in 3:
		for i in 11:
			var a := TAU * (i + row * 0.5) / 11.0
			var r := 0.14 + row * 0.055
			p("torso", Kit.loft([[Vector3(0, -0.26, 0.09), 0.0, 0.0], [Vector3(0, -0.12, 0.06), 0.068, 0.013], [Vector3(0, 0.03, 0), 0.045, 0.012]], 7),
				leaf.lightened(0.10 * (2 - row) * 0.5 + (0.08 if i % 2 == 0 else 0.0)), Vector3(sin(a) * r, 0.46 - row * 0.15, cos(a) * r * 0.8), Vector3(0, rad_to_deg(a), 0))
	p("head", Kit.limb(0.06, 0.05, 0.05), skin.darkened(0.4), Vector3(0, 0.04, 0))
	p("head", ball(0.125), skin.darkened(0.6), Vector3(0, 0.15, 0))
	eyes(Color(1.0, 0.75, 0.25), 0.155, -0.118, 0.042, 0.021, 14)
	p("head", Kit.loft([[Vector3(0, 0.20, 0), 0.36, 0.36], [Vector3(0, 0.22, 0), 0.345, 0.345], [Vector3(0, 0.40, 0), 0.10, 0.10], [Vector3(0, 0.45, 0), 0, 0]], 18), straw)
	p("head", Kit.loft([[Vector3(0, 0.193, 0), 0.366, 0.366], [Vector3(0, 0.212, 0), 0.366, 0.366]], 18), straw.darkened(0.4))
	for i in 9:
		var a := TAU * i / 9.0
		bar("head", Vector3(0, 0.45, 0), Vector3(sin(a) * 0.35, 0.217, cos(a) * 0.35), 0.006, straw.darkened(0.25))
	hand("l", skin)
	hand("r", skin)
	bar("weapon", Vector3(0, -0.1, 0), Vector3(0, 0.06, 0), 0.02, DARK)
	p("weapon", Kit.loft([[Vector3(0, 0.05, 0), 0.010, 0.04], [Vector3(0, 0.22, -0.02), 0.010, 0.045], [Vector3(0, 0.36, -0.08), 0.007, 0.03], [Vector3(0, 0.46, -0.17), 0.0, 0.0]], 4), Color(0.85, 0.9, 0.87), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.2)


func dress_nihil() -> void:
	_emperor(0)


func dress_lihin() -> void:
	_emperor(1)


func _emperor(who: int) -> void:
	var robe := Color(0.20, 0.13, 0.34)
	var trim := Color(0.62, 0.42, 1.0)
	var bar_i: int = foe.bar_i
	torso(robe, 1.05, trim.darkened(0.3))
	# Robe ohne Beine, ausgefranst
	p("skirt", Kit.loft([[Vector3(0, -0.66, 0.10), 0.34, 0.30], [Vector3(0, -0.30, 0.03), 0.24, 0.20], [Vector3(0, 0.04, 0), 0.155, 0.125]], 16), robe)
	for i in 12:
		var a := TAU * i / 12.0
		p("skirt", spike(0.34 + 0.12 * absf(sin(i * 2.1)), 0.11), robe.darkened(0.15) if i % 2 == 0 else robe, Vector3(sin(a) * 0.25, -0.62, 0.10 + cos(a) * 0.22), Vector3(168, 0, sin(a) * 14))
		if i % 2 == 0:
			bar("skirt", Vector3(sin(a) * 0.17, 0.0, cos(a) * 0.14), Vector3(sin(a) * 0.35, -0.68, 0.10 + cos(a) * 0.31), 0.011, trim, 0.8)
	for s: String in ["r", "l"]:
		p("arm_" + s, ball(0.10), robe)
		p("arm_" + s, Kit.limb(0.29, 0.08, 0.07), robe)
		p("fore_" + s, Kit.loft([[Vector3(0, -0.26, 0.03), 0.12, 0.15], [Vector3(0, 0.0, 0), 0.07, 0.07]], 12), robe.lightened(0.05))
		p("arm_" + s, spike(0.26, 0.08), trim.darkened(0.2), Vector3(0, 0.06, 0), Vector3(0, 0, -36 if s == "r" else 36))
		p("hand_" + s, ball(0.055), Color(0.5, 0.25, 0.95), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.8)
		for i in 4:
			p("hand_" + s, spike(0.13, 0.018), Color(0.5, 0.25, 0.95), Vector3((i - 1.5) * 0.026, -0.04, 0), Vector3(180, 0, 0), Vector3.ONE, 0.6)
	p("core", ball(0.075), Color(1.0, 0.9, 0.55) if who == 1 else Color(0.45, 0.12, 0.9), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.0)
	if who == 0:
		p("core", ball(0.045), Color(0.0, 0.0, 0.02), Vector3(0, 0, -0.045))
	var open := who == 1 and bar_i >= 2
	if open:
		# Die halbe Maske ist fort: ein Gesicht, helles Haar.
		skull(Color(0.93, 0.78, 0.66), 1.0)
		p("head", ball(0.02), Color(0.3, 0.6, 0.75), Vector3(0.05, 0.17, -0.125), Vector3.ZERO, Vector3.ONE, 0.6)
		for i in 6:
			p("head", Kit.loft([[Vector3(0, -0.42 + i * 0.03, 0.10), 0.0, 0.0], [Vector3(0, -0.1, 0.05), 0.035, 0.02], [Vector3(0, 0.26, 0), 0.05, 0.03]], 7), Color(0.95, 0.93, 0.88), Vector3(0.12 - i * 0.02, 0.02, 0.0 + i * 0.025))
		p("head", Kit.loft([[Vector3(0, 0.0, -0.11), 0.03, 0.03], [Vector3(0, 0.08, -0.10), 0.06, 0.06], [Vector3(0, 0.18, -0.085), 0.075, 0.085], [Vector3(0, 0.29, -0.06), 0.03, 0.03]], 12), BONE, Vector3(-0.062, 0, 0))
		p("head", ball(0.034), DARK, Vector3(-0.055, 0.165, -0.166), Vector3.ZERO, Vector3(1.1, 1, 0.4))
	else:
		p("head", Kit.limb(0.06, 0.055, 0.055), robe, Vector3(0, 0.04, 0))
		p("head", ball(0.14), robe, Vector3(0, 0.16, 0.02))
		face(BONE)
		p("head", ball(0.13), BONE, Vector3(0, 0.155, -0.045))
		for s: float in [-1.0, 1.0]:
			p("head", ball(0.034), Color(0.0, 0.0, 0.02), Vector3(s * 0.05, 0.17, -0.165), Vector3.ZERO, Vector3(1.1, 1.0, 0.45))
			if who == 1:
				p("head", ball(0.013), Color(0.95, 0.3, 0.4), Vector3(s * 0.05, 0.17, -0.18), Vector3.ZERO, Vector3.ONE, 1.0)
	p("head", box(0.010, 0.10, 0.012), Color(0.35, 0.12, 0.6), Vector3(-0.052, 0.09, -0.168), Vector3(6, 0, 4))
	var cracks := bar_i if who == 1 else 0
	if cracks >= 1 and not open:
		for q: Array in [[Vector3(0.01, 0.29, -0.13), Vector3(-0.015, 0.21, -0.176)], [Vector3(-0.015, 0.21, -0.176), Vector3(0.025, 0.13, -0.178)], [Vector3(0.025, 0.13, -0.178), Vector3(0.0, 0.03, -0.155)]]:
			bar("head", q[0], q[1], 0.007, Color(0.2, 0.05, 0.35))
	for i in 7:
		var a := (i - 3) * 0.62
		p("head", spike(0.32 if i == 3 else (0.24 if i % 2 == 1 else 0.17), 0.035), trim, Vector3(sin(a) * 0.125, 0.25, -cos(a) * 0.125 + 0.01), Vector3(-14 * cos(a), 0, -12 * sin(a)), Vector3.ONE, 0.35)
	p("head", Kit.loft([[Vector3(0, 0.235, 0.01), 0.14, 0.14], [Vector3(0, 0.275, 0.01), 0.14, 0.14]], 14), trim.darkened(0.25))
	for i in 4 if who == 1 else 2:
		var a := i * TAU / (4.0 if who == 1 else 2.0)
		p("orbit", Kit.loft([[Vector3(0, -0.10, 0), 0.05, 0.015], [Vector3(0, 0.0, 0), 0.10, 0.02], [Vector3(0, 0.08, 0), 0.085, 0.015]], 6), BONE, Vector3(cos(a) * 0.72, 0, sin(a) * 0.72), Vector3(0, -rad_to_deg(a) + 90, 12))
		p("orbit", ball(0.02), DARK, Vector3(cos(a) * 0.74, 0, sin(a) * 0.74))


func dress_shadow() -> void:
	var dark := Color(0.07, 0.03, 0.14)
	var rim := Color(0.58, 0.30, 0.95)
	torso(dark, 0.7)
	p("skirt", Kit.loft([[Vector3(0, -0.88, 0), 0.40, 0.40], [Vector3(0, -0.80, 0), 0.24, 0.22], [Vector3(0, -0.40, 0), 0.11, 0.10], [Vector3(0, 0.05, 0), 0.12, 0.09]], 14), dark)
	for i in 7:
		var a := TAU * i / 7.0
		bar("skirt", Vector3(sin(a) * 0.12, -0.35, cos(a) * 0.11), Vector3(sin(a) * 0.36, -0.86, cos(a) * 0.36), 0.012, rim, 0.8, 0.003)
	for s: String in ["r", "l"]:
		p("arm_" + s, Kit.limb(0.29, 0.05, 0.035), dark)
		p("fore_" + s, Kit.limb(0.28, 0.035, 0.03), dark)
	p("head", Kit.limb(0.08, 0.035, 0.03), dark, Vector3(0, 0.05, 0))
	p("head", Kit.loft([[Vector3(0, 0.02, -0.02), 0.03, 0.04], [Vector3(0, 0.14, 0), 0.10, 0.11], [Vector3(0, 0.27, 0.03), 0.06, 0.08], [Vector3(0, 0.42, 0.14), 0, 0]], 12), dark)
	eyes(Color(1, 1, 1), 0.15, -0.105, 0.045, 0.026, 18)
	for node: String in ["weapon", "off"]:
		var k := 1.0 if node == "weapon" else 0.6
		var rot := Vector3.ZERO if node == "weapon" else Vector3(-110, 0, 0)
		p(node, Kit.loft([[Vector3(0, -0.03, 0), 0.03, 0.035], [Vector3(0, 0.3 * k, 0), 0.016, 0.07], [Vector3(0, 0.85 * k, 0.05), 0.0, 0.0]], 5), rim, Vector3.ZERO, rot, Vector3.ONE, 0.45)


# ---------------------------------------------------------------------------
# Das gemeinsame Gerüst (BossData "look")
# ---------------------------------------------------------------------------

func dress_rig() -> void:
	var l: Dictionary = foe.def.look
	var extras: Array = l.get("extras", [])
	var b: float = l.bulk
	var dark_one: bool = l.head == "blank"
	var body := Color(l.body) if dark_one else FoeLook.lift(l.body)
	var trim: Color = l.trim
	var skin: Color = l.skin if dark_one else FoeLook.lift(l.skin)
	var hair := FoeLook.lift(l.get("hair", DARK), 0.16)
	var glass := 0.22 if "glass" in extras else 0.0
	var id: String = foe.def.id
	torso(body, b, trim.darkened(0.15))
	limbs(body, body.lightened(0.06), body.darkened(0.25), body.darkened(0.4), b)
	for s: String in ["r", "l"]:
		hand(s, skin, 0.055 * lerpf(1.0, b, 0.8))
	match id:
		"gm_vael", "gm_korrag", "gm_sarukh", "gm_ren", "spiegel":
			# Ordensrock mit Kragen und Schärpe
			gown(body, trim, 0.52, 0.25, lerpf(1.0, b, 0.7))
			p("torso", Kit.loft([[Vector3(0, 0.44, 0), 0.15 * b, 0.13], [Vector3(0, 0.55, -0.005), 0.095, 0.095]], 14), trim)
			p("torso", box(0.035, 0.46, 0.02), trim, Vector3(0, 0.22, -0.155 * lerpf(1.0, b, 0.75)), Vector3(-5, 0, 0))
			for s: String in ["r", "l"]:
				p("fore_" + s, Kit.loft([[Vector3(0, -0.27, 0.0), 0.095 * lerpf(1.0, b, 0.6), 0.10 * lerpf(1.0, b, 0.6)], [Vector3(0, -0.02, 0), 0.07 * b, 0.07 * b]], 12), body)
				p("fore_" + s, Kit.loft([[Vector3(0, -0.275, 0.0), 0.10 * lerpf(1.0, b, 0.6), 0.105 * lerpf(1.0, b, 0.6)], [Vector3(0, -0.24, 0), 0.10 * lerpf(1.0, b, 0.6), 0.105 * lerpf(1.0, b, 0.6)]], 12), trim)
	if "sash" in extras:
		p("torso", Kit.loft([[Vector3(0, -0.02, 0), 0.172, 0.142], [Vector3(0, 0.08, 0), 0.172, 0.142]], 14), trim, Vector3.ZERO, Vector3.ZERO, Vector3(b, 1, lerpf(1.0, b, 0.75)))
		bar("torso", Vector3(-0.17 * b, 0.46, -0.06), Vector3(0.14 * b, 0.04, -0.13 * lerpf(1.0, b, 0.75)), 0.035, trim)
	if "drip" in extras:
		# Ertrunkener: Tang, Seepocken, Ketten
		rags(body.darkened(0.2), Color(0.22, 0.42, 0.30), 11, 0.42, b)
		for i in 6:
			p("torso", Kit.loft([[Vector3(0, -0.34, 0.05), 0, 0], [Vector3(0, 0, 0), 0.035, 0.02]], 6), Color(0.22, 0.45, 0.30), Vector3((i - 2.5) * 0.11, 0.42, -0.13))
		shoulders(trim.darkened(0.2), 0.16)
	if "plates" in extras:
		var left: int = foe.bars.size() - 1 - foe.bar_i
		for i in left:
			var at: Vector3 = [Vector3(-0.17, 0.33, -0.27), Vector3(0.17, 0.33, -0.27), Vector3(-0.15, 0.06, -0.26), Vector3(0.15, 0.06, -0.26)][i]
			p("torso", box(0.29, 0.24, 0.07), trim.darkened(0.42), at, Vector3(0, -signf(at.x) * 12, 0))
			for k in 3:
				p("torso", box(0.20, 0.022, 0.02), trim, at + Vector3(0, 0.06 - k * 0.055, -0.04), Vector3(0, -signf(at.x) * 12, 0), Vector3.ONE, 0.7)
		for s: String in ["r", "l"]:
			p("arm_" + s, box(0.26, 0.26, 0.26), body.darkened(0.1), Vector3(0, 0.02, 0))
			p("fore_" + s, box(0.22, 0.24, 0.22), body, Vector3(0, -0.15, 0))
			p("hand_" + s, box(0.26, 0.24, 0.26), body.darkened(0.15), Vector3(0, -0.03, 0))
			p("leg_" + s, box(0.22, 0.34, 0.24), body.darkened(0.2), Vector3(0, -0.2, 0))
			p("shin_" + s, box(0.24, 0.36, 0.28), body.darkened(0.1), Vector3(0, -0.24, 0))
		p("core", ball(0.11 if left == 0 else 0.05), Color(1.0, 0.9, 0.5), Vector3(0, 0, -0.14), Vector3.ZERO, Vector3.ONE, 1.0)
	if "glass" in extras:
		for q: Array in [[Vector3(-0.15, 0.42, -0.12), Vector3(0.06, 0.04, -0.15)], [Vector3(0.03, 0.44, -0.14), Vector3(0.14, 0.12, -0.13)]]:
			bar("torso", q[0], q[1], 0.008, Color.WHITE, 1.0)
	if "fire" in extras:
		for i in 9:
			var a := TAU * i / 9.0
			p("skirt", spike(0.34, 0.09), Color(1.0, 0.42 + 0.05 * (i % 4), 0.1), Vector3(sin(a) * 0.17, -0.04, cos(a) * 0.14), Vector3(180 + 12 * cos(a), 0, 14 * sin(a)), Vector3.ONE, 0.55)
		for i in 4:
			bar("torso", Vector3(-0.13 + i * 0.07, 0.40, -0.135), Vector3(-0.10 + i * 0.06, 0.16, -0.135), 0.010, trim, 1.0)
	if "wisps" in extras:
		for i in 5:
			var a := TAU * i / 5.0
			p("orbit", ball(0.035), trim, Vector3(cos(a) * 0.55, sin(a * 1.3) * 0.35, sin(a) * 0.55), Vector3.ZERO, Vector3.ONE, 1.0)
		rags(body, trim.darkened(0.6), 9, 0.5, 0.9)
	# Kopf
	match String(l.head):
		"helmet":
			p("head", ball(0.21), trim.darkened(0.15), Vector3(0, 0.14, 0))
			p("head", Kit.loft([[Vector3(0, 0, 0), 0.24, 0.22], [Vector3(0, 0.06, 0), 0.20, 0.19]], 14), trim)
			p("head", Kit.loft([[Vector3.ZERO, 0.125, 0.125], [Vector3(0, 0.05, 0), 0.12, 0.12]], 14), trim.lightened(0.1), Vector3(0, 0.15, -0.17), Vector3(-90, 0, 0))
			p("head", Kit.loft([[Vector3.ZERO, 0.095, 0.095], [Vector3(0, 0.06, 0), 0.09, 0.09]], 14), Color(0.05, 0.12, 0.14), Vector3(0, 0.15, -0.17), Vector3(-90, 0, 0))
			eyes(Color(0.7, 1.0, 0.95), 0.155, -0.232, 0.035, 0.022, 0)
			for s: float in [-1.0, 1.0]:
				p("head", ball(0.06), trim.darkened(0.3), Vector3(s * 0.20, 0.15, -0.02))
		"block":
			p("head", box(0.30, 0.26, 0.28), body.lightened(0.12), Vector3(0, 0.12, -0.04))
			p("head", box(0.34, 0.06, 0.32), trim.darkened(0.2), Vector3(0, 0.27, -0.04))
			p("head", box(0.21, 0.035, 0.02), Color(1.0, 0.8, 0.3), Vector3(0, 0.15, -0.185), Vector3.ZERO, Vector3.ONE, 1.0)
		"blank":
			skull(body, 1.05)
			p("head", Kit.loft([[Vector3(0, 0.05, 0), 0.155, 0.02], [Vector3(0, 0.16, 0), 0.175, 0.02], [Vector3(0, 0.29, 0), 0.13, 0.02], [Vector3(0, 0.36, 0), 0.0, 0.0]], 16), trim, Vector3(0, -0.01, 0.06), Vector3.ZERO, Vector3.ONE, 0.6)
			p("head", ball(0.03), Color.WHITE, Vector3(0, 0.17, -0.13), Vector3.ZERO, Vector3.ONE, 1.0)
		"flame":
			skull(skin, 1.0)
			for i in 9:
				var a := TAU * i / 9.0
				p("head", spike(0.34 if i % 2 == 0 else 0.24, 0.07), trim if i % 2 == 0 else Color(1.0, 0.78, 0.25), Vector3(sin(a) * 0.075, 0.23, cos(a) * 0.075), Vector3(16 * cos(a), 0, -16 * sin(a)), Vector3.ONE, 0.9)
			eyes(Color(0.35, 0.05, 0.0), 0.165, -0.13, 0.05, 0.026, 20)
		_:
			skull(skin, 1.08 if b > 1.4 else 1.0)
			var z := -0.128 * (1.08 if b > 1.4 else 1.0)
			for s: float in [-1.0, 1.0]:
				p("head", ball(0.018), Color(0.12, 0.10, 0.12) if glass == 0.0 else Color.WHITE, Vector3(s * 0.048, 0.17, z), Vector3.ZERO, Vector3(1.2, 1, 0.5), 1.0 if glass > 0.0 else 0.0)
				p("head", box(0.055, 0.014, 0.016), hair, Vector3(s * 0.05, 0.215, z), Vector3(0, -s * 16, s * 8))
			if String(l.head) == "hair":
				p("head", Kit.loft([[Vector3(0, 0.12, 0.03), 0.135, 0.135], [Vector3(0, 0.24, 0.02), 0.145, 0.145], [Vector3(0, 0.33, 0.02), 0.09, 0.09], [Vector3(0, 0.36, 0.02), 0, 0]], 14), hair)
				for i in 5:
					p("head", spike(0.15, 0.045), hair, Vector3((i - 2) * 0.05, 0.27, -0.10), Vector3(-108, (i - 2) * 14, 0))
				# Zopf
				p("head", Kit.loft([[Vector3(0, -0.5, 0.10), 0, 0], [Vector3(0, -0.2, 0.06), 0.045, 0.04], [Vector3(0, 0, 0), 0.04, 0.04]], 8), hair, Vector3(0, 0.26, 0.15))
				p("head", ball(0.045), trim, Vector3(0, 0.26, 0.16))
			if "mustache" in extras:
				for s: float in [-1.0, 1.0]:
					p("head", Kit.loft([[Vector3(0, -0.15, 0), 0, 0], [Vector3(0, -0.04, 0), 0.03, 0.022], [Vector3(0, 0.02, 0), 0.026, 0.02]], 7), Color(0.92, 0.92, 0.94), Vector3(s * 0.025, 0.09, -0.14), Vector3(0, 0, s * 42))
			if String(l.head) == "sun":
				sun_ring("disc", 0.34, true)
	if foe.form == "super":
		sun_ring("disc", 0.42, true)
	_arm(String(l.get("weapon", "none")), trim, skin, b)


func _arm(weapon: String, trim: Color, skin: Color, b: float) -> void:
	if foe.form == "fists":
		weapon = "fists"
	match weapon:
		"katana":
			bar("weapon", Vector3(0, -0.2, 0), Vector3(0, 0.08, 0), 0.02, trim.darkened(0.55))
			p("weapon", Kit.loft([[Vector3(0, 0.08, 0), 0.055, 0.07], [Vector3(0, 0.10, 0), 0.055, 0.07]], 12), trim)
			p("weapon", Kit.loft([[Vector3(0, 0.10, 0), 0.010, 0.03], [Vector3(0, 0.6, 0.02), 0.010, 0.03], [Vector3(0, 1.0, 0.06), 0.006, 0.024], [Vector3(0, 1.08, 0.075), 0, 0]], 4), Color(0.9, 0.93, 0.98), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.3)
			p("weapon", box(0.006, 0.86, 0.008), trim, Vector3(0, 0.55, -0.012), Vector3(2.5, 0, 0), Vector3.ONE, 0.9)
		"kunai":
			for node: String in ["weapon", "off"]:
				var rot := Vector3.ZERO if node == "weapon" else Vector3(-90, 0, 0)
				p(node, Kit.loft([[Vector3(0, -0.12, 0), 0.03, 0.012], [Vector3(0, -0.10, 0), 0.03, 0.012]], 8), IRON, Vector3.ZERO, rot)
				p(node, Kit.loft([[Vector3(0, 0.03, 0), 0.012, 0.012], [Vector3(0, 0.09, 0), 0.012, 0.05], [Vector3(0, 0.30, 0), 0, 0]], 4), Color(0.8, 0.84, 0.92), Vector3.ZERO, rot, Vector3.ONE, 0.2)
		"claws":
			for node: String in ["weapon", "off"]:
				var rot := Vector3.ZERO if node == "weapon" else Vector3(-120, 0, 0)
				for i in 4:
					p(node, spike(0.42, 0.024), trim, Vector3((i - 1.5) * 0.035, 0, 0), rot + Vector3(0, 0, -(i - 1.5) * 7), Vector3.ONE, 0.7)
		"bell":
			for i in 6:
				p("ball", Kit.loft([[Vector3(0, 0, 0), 0.022, 0.012], [Vector3(0, 0.07, 0), 0.022, 0.012]], 8), IRON, Vector3(0, 0.02 + i * 0.065, 0), Vector3(0, 90 * (i % 2), 0))
			p("ball", Kit.loft([[Vector3(0, 0.40, 0), 0.03, 0.03], [Vector3(0, 0.44, 0), 0.12, 0.12], [Vector3(0, 0.62, 0), 0.155, 0.155], [Vector3(0, 0.76, 0), 0.24, 0.24], [Vector3(0, 0.80, 0), 0.25, 0.25]], 16), trim.lightened(0.05))
			p("ball", Kit.loft([[Vector3(0, 0.66, 0), 0.185, 0.185], [Vector3(0, 0.69, 0), 0.20, 0.20]], 16), trim.lightened(0.25))
			p("ball", ball(0.06), trim.darkened(0.4), Vector3(0, 0.84, 0))
		"stone":
			if is_nan(foe._stone_x):
				stone("torso", Vector3(-0.30, 0.52, 0.08), 0.8)
		"fists":
			for node: String in ["weapon", "off"]:
				p(node, ball(0.075 * lerpf(1.0, b, 0.9)), skin)


func stone(node: String, at: Vector3, k: float) -> void:
	p(node, Kit.loft([[Vector3(0, 0, 0), 0.30, 0.27], [Vector3(0.02, 0.22, 0), 0.32, 0.28], [Vector3(-0.02, 0.46, 0), 0.22, 0.2], [Vector3(0, 0.52, 0), 0.10, 0.10]], 7), Color(0.44, 0.46, 0.54), at, Vector3(0, 20, 0), Vector3.ONE * k)
	for s: float in [0.0, 180.0]:
		p(node, ball(0.10), Color(1.0, 0.45, 0.45), at + Vector3(0, 0.25 * k, 0) + Vector3(0, 0, -0.22 * k).rotated(Vector3.UP, deg_to_rad(s)), Vector3.ZERO, Vector3(k, k, 0.6 * k), 1.0)


func dress_rubble() -> void:
	var rock := Color(0.42, 0.39, 0.52)
	var vc := VOID.lightened(0.05)
	var gone: int = foe.bar_i
	var put := func(joint: String, at: Vector3, size: Vector3, c: Color, turn := 0.0) -> void:
		p(joint, box(1, 1, 1), c, at, Vector3(turn * 0.4, turn, turn * 0.3), size)
		p(joint, box(1, 1, 1), c.lightened(0.16), at + Vector3(0, size.y * 0.5, 0), Vector3(turn * 0.4, turn, turn * 0.3), size * Vector3(1.05, 0.12, 1.05))
	put.call("torso", Vector3(0, 0.30, 0), Vector3(0.62, 0.42, 0.40), rock, 4.0)
	put.call("torso", Vector3(0, 0.0, 0), Vector3(0.36, 0.18, 0.28), rock.darkened(0.15), 14.0)
	for s: String in ["r", "l"]:
		var g := 1.0 if s == "r" else -1.0
		if gone < 2:
			put.call("arm_" + s, Vector3(g * 0.05, -0.05, 0), Vector3(0.24, 0.26, 0.26), rock.lightened(0.05), 9.0 * g)
			put.call("fore_" + s, Vector3(0, -0.16, 0), Vector3(0.21, 0.27, 0.22), rock, -7.0 * g)
			put.call("hand_" + s, Vector3(0, -0.06, 0), Vector3(0.25, 0.20, 0.25), rock.darkened(0.1), 12.0)
		bar("arm_" + s, Vector3.ZERO, Vector3(0, -0.29, 0), 0.05, vc, 1.0)
		bar("fore_" + s, Vector3.ZERO, Vector3(0, -0.30, 0), 0.045, vc, 1.0)
		if gone >= 2:
			for i in 3:
				p("hand_" + s, spike(0.22, 0.03), vc, Vector3((i - 1) * 0.04, -0.03, 0), Vector3(180, 0, 0), Vector3.ONE, 1.0)
		put.call("leg_" + s, Vector3(0, -0.20, 0), Vector3(0.22, 0.30, 0.24), rock.darkened(0.1), 6.0 * g)
		put.call("shin_" + s, Vector3(0, -0.24, -0.02), Vector3(0.24, 0.32, 0.30), rock, -5.0 * g)
		bar("leg_" + s, Vector3(0, 0.05, 0), Vector3(0, -0.45, 0), 0.045, vc, 1.0)
	put.call("head", Vector3(0, 0.15, -0.02), Vector3(0.27, 0.26, 0.27), rock.lightened(0.08), 3.0)
	bar("head", Vector3(0, -0.06, 0), Vector3(0, 0.1, 0), 0.05, vc, 1.0)
	eyes(vc.lightened(0.45), 0.165, -0.165, 0.06, 0.032, 16)
	p("core", ball(0.10), vc, Vector3(0, 0.03, -0.09), Vector3.ZERO, Vector3.ONE, 1.0)
	p("core", ball(0.045), Color(0, 0, 0.02), Vector3(0, 0.03, -0.18))
	if gone < 1:
		for i in 5:
			p("head", spike(0.26 if i == 2 else 0.19, 0.04), vc, Vector3((i - 2) * 0.062, 0.29, -0.09), Vector3.ZERO, Vector3.ONE, 0.6)
		# Lehne des Throns, die noch an ihm hängt
		put.call("torso", Vector3(0, 0.42, 0.42), Vector3(0.80, 1.15, 0.14), rock.darkened(0.2), 1.0)
		put.call("hips", Vector3(0, -0.12, 0.22), Vector3(0.80, 0.14, 0.55), rock.darkened(0.12), 0.0)
	for i in 6:
		var a := i * 1.05
		put.call("orbit", Vector3(cos(a) * 0.72, sin(i * 2.3) * 0.32, sin(a) * 0.72), Vector3.ONE * (0.07 + 0.02 * (i % 3)), rock, 30.0 * i)


# ---------------------------------------------------------------------------
# Körper ohne Menschengestalt (Maße in Metern)
# ---------------------------------------------------------------------------

func bones_mask(s: Vector2) -> void:
	jo("body", "root", Vector3(0, s.y * 0.5, 0))
	jo("bits", "body")
	jo("hand_r", "body")
	jo("hand_l", "body")
	jo("blade", "hand_r")


func make_mask(s: Vector2) -> void:
	var rx := s.x * 0.5
	var ry := s.y * 0.5
	var bar_i: int = foe.bar_i
	var one_eye: bool = bar_i >= 2 and foe.def.id != "kaisermaske"
	# Gewölbte Schale: Ringe von der Stirn zum Kinn
	var rings := []
	for i in 11:
		var k := i / 10.0
		var y := lerpf(-1.08, 0.92, k)
		var w := sqrt(maxf(0.0, 1.0 - pow(absf(y) / 1.1, 2.4)))
		if bar_i >= 1 and i in [7, 8]:
			w *= 0.90
		if bar_i >= 2 and i in [2, 3]:
			w *= 0.84
		rings.append([Vector3(0, y * ry, 0.04 * absf(y)), maxf(rx * w, 0.004), maxf(rx * 0.42 * w, 0.004)])
	p("body", Kit.loft(rings, 20), BONE)
	p("body", ball(rx * 0.7), Color(0.06, 0.02, 0.12), Vector3(0, 0, rx * 0.22), Vector3.ZERO, Vector3(1.1, 1.15, 0.4))
	for g: float in [-1.0, 1.0]:
		p("body", ball(rx * 0.22), Color(0, 0, 0.02), Vector3(g * rx * 0.38, ry * 0.12, -rx * 0.33), Vector3(0, -g * 22, -g * 14), Vector3(1.15, 0.85, 0.45))
		if g > 0.0 or not one_eye:
			p("body", ball(rx * 0.08), Color(1.0, 0.18, 0.32), Vector3(g * rx * 0.38, ry * 0.12, -rx * 0.43), Vector3.ZERO, Vector3.ONE, 1.0)
		p("body", box(rx * 0.42, rx * 0.06, rx * 0.06), Color(0.55, 0.45, 0.7), Vector3(g * rx * 0.40, ry * 0.34, -rx * 0.34), Vector3(0, -g * 22, g * 16))
	p("body", box(rx * 0.6, rx * 0.04, 0.03), Color(0.25, 0.22, 0.28), Vector3(0, -ry * 0.46, -rx * 0.36))
	p("body", spike(ry * 0.4, rx * 0.09), BONE.darkened(0.06), Vector3(0, -ry * 0.12, -rx * 0.40), Vector3(-6, 0, 0))
	var crack := Color(0.75, 0.45, 1.0)
	var zed := func(x: float, y: float) -> Vector3:
		return Vector3(x * rx, y * ry, -rx * 0.42 * sqrt(maxf(0.05, 1.0 - x * x * 0.8 - pow(absf(y) / 1.1, 2.4) * 0.9)) - 0.01)
	var lines := [[0.0, 0.88, -0.1, 0.35], [-0.1, 0.35, 0.12, 0.0], [0.12, 0.0, -0.05, -0.5], [-0.05, -0.5, 0.1, -0.95]]
	if bar_i >= 1:
		lines.append_array([[-0.1, 0.35, -0.6, 0.55], [0.12, 0.0, 0.7, -0.3]])
	if bar_i >= 2:
		lines.append_array([[-0.6, 0.55, -0.8, 0.2], [-0.05, -0.5, -0.5, -0.65]])
	for q: Array in lines:
		bar("body", zed.call(q[0], q[1]), zed.call(q[2], q[3]), 0.022, crack, 0.9)
	for i in 7:
		var a := (i - 3) * 0.42
		p("bits", Kit.loft([[Vector3(0, -0.10, 0), 0.05, 0.03], [Vector3(0, 0.0, 0), 0.075, 0.03], [Vector3(0, 0.30 if i % 2 == 0 else 0.2, 0), 0, 0]], 5), BONE, Vector3(sin(a) * rx * 1.22, cos(a) * ry * 1.16, 0.05), Vector3(0, 0, -rad_to_deg(a)))
	for h: String in ["hand_r", "hand_l"]:
		p(h, ball(0.14), Color(0.62, 0.42, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.75)
		for i in 4:
			p(h, spike(0.24, 0.04), Color(0.62, 0.42, 1.0), Vector3((i - 1.5) * 0.07, 0, -0.08), Vector3(-100, (1.5 - i) * 10, 0), Vector3.ONE, 0.75)
	p("blade", Kit.loft([[Vector3(0, -0.2, 0), 0.03, 0.03], [Vector3(0, 0.1, 0), 0.02, 0.11], [Vector3(0, 1.2, 0), 0.015, 0.07], [Vector3(0, 1.6, 0), 0, 0]], 4), Color(0.88, 0.82, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.9)


func act_mask(delta: float, v: Vector3) -> void:
	var s: Vector2 = foe.data.size * Sketch.S
	var b: Node3D = j.body
	var hot: bool = foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK]
	b.position.y = s.y * 0.5 + sin(_t * 2.4) * 0.1
	b.rotation.x = lerp_angle(b.rotation.x, clampf(v.z * 0.03, -0.5, 0.4) + (0.12 if hot else 0.0), 1.0 - exp(-7.0 * delta))
	b.rotation.z = sin(_t * 1.7) * 0.06
	j.bits.position.y = sin(_t * 3.0) * 0.06
	_swing = lerpf(_swing, _wind_k() * -1.0 if foe.ai == foe.AI.WINDUP else (1.0 if foe.ai == foe.AI.ATTACK else 0.0), 1.0 - exp(-14.0 * delta))
	var reach := (0.85 if hot else 0.68) * s.x
	j.hand_r.position = Vector3(reach, -s.y * 0.2 + sin(_t * 3.0) * 0.12 + maxf(0.0, -_swing) * 0.7, -0.2 - maxf(0.0, _swing) * 0.9)
	j.hand_l.position = Vector3(-reach, -s.y * 0.2 + cos(_t * 3.0) * 0.12, -0.2 - (0.4 if hot else 0.0))
	j.blade.rotation = Vector3(-0.6 - _swing * 1.1, 0, -0.3)


func _wind_k() -> float:
	return clampf(foe._t / maxf(foe._windup_time(), 0.01), 0.0, 1.0) if foe.ai == foe.AI.WINDUP else 0.0


func bones_throne(s: Vector2) -> void:
	jo("body", "root")
	for i in 4:
		var at: Vector3 = [Vector3(-0.42, 0.86, 0.02), Vector3(0.42, 0.86, 0.02), Vector3(-0.52, 0.40, -0.18), Vector3(0.52, 0.40, -0.18)][i]
		jo("m%d" % i, "body", Vector3(at.x * s.x, at.y * s.y, at.z * s.x))


func make_throne(s: Vector2) -> void:
	var rock := Color(0.17, 0.12, 0.26)
	var trim := Color(0.60, 0.42, 0.98)
	var w := s.x
	var h := s.y
	p("body", Kit.loft([[Vector3(0, 0.30 * h, 0), 0.34 * w, 0.10 * w], [Vector3(0, 0.62 * h, 0), 0.38 * w, 0.10 * w], [Vector3(0, 0.98 * h, 0.05), 0.44 * w, 0.08 * w], [Vector3(0, 1.0 * h, 0.05), 0.30 * w, 0.06 * w]], 6), rock, Vector3(0, 0, 0.24 * w), Vector3(4, 0, 0))
	p("body", box(0.86 * w, 0.14 * h, 0.66 * w), rock.lightened(0.07), Vector3(0, 0.30 * h, -0.02 * w))
	p("body", Kit.loft([[Vector3(0, 0.02 * h, 0), 0.14 * w, 0.14 * w], [Vector3(0, 0.23 * h, 0), 0.40 * w, 0.32 * w]], 7), rock.darkened(0.2))
	for g: float in [-1.0, 1.0]:
		p("body", box(0.13 * w, 0.16 * h, 0.60 * w), rock.lightened(0.12), Vector3(g * 0.40 * w, 0.42 * h, -0.02 * w))
		p("body", box(0.15 * w, 0.03 * h, 0.62 * w), trim.darkened(0.2), Vector3(g * 0.40 * w, 0.51 * h, -0.02 * w))
		bar("body", Vector3(g * 0.36 * w, 0.32 * h, 0.14 * w), Vector3(g * 0.42 * w, 0.98 * h, 0.13 * w), 0.05, trim, 0.6)
	for i in 7:
		p("body", spike(0.24 * h if i == 3 else (0.17 if i % 2 == 1 else 0.11) * h, 0.12), trim, Vector3((i - 3) * 0.125 * w, 0.97 * h, 0.25 * w), Vector3(4, 0, -(i - 3) * 5), Vector3.ONE, 0.25)
	for i in 7:
		var a := TAU * i / 7.0
		p("body", spike((0.12 + 0.06 * (i % 3)) * h, 0.11), VOID, Vector3(sin(a) * 0.2 * w, 0.10 * h, cos(a) * 0.18 * w), Vector3(180, 0, 0), Vector3.ONE, 0.6)
	# Jemand sitzt da und sieht zu.
	var pale := Color(0.42, 0.38, 0.62)
	p("body", Kit.loft([[Vector3(0, 0.36 * h, -0.05), 0.40, 0.36], [Vector3(0, 0.50 * h, 0.05), 0.30, 0.22], [Vector3(0, 0.62 * h, 0.10), 0.34, 0.2], [Vector3(0, 0.67 * h, 0.10), 0.12, 0.12]], 14), pale.darkened(0.35))
	p("body", ball(0.2), pale, Vector3(0, 0.725 * h, 0.06))
	for g: float in [-1.0, 1.0]:
		p("body", ball(0.032), Color(0.9, 0.85, 1.0), Vector3(g * 0.07, 0.73 * h, -0.12), Vector3.ZERO, Vector3.ONE, 1.0)
	for i in range(foe.bar_i, 4):
		var awake: bool = i == foe.bar_i
		var m := BONE if awake else Color(0.55, 0.54, 0.62)
		var r := 0.42 if awake else 0.31
		p("m%d" % i, Kit.loft([[Vector3(0, -1.1 * r, 0), 0.1 * r, 0.05], [Vector3(0, -0.5 * r, 0), 0.65 * r, 0.12], [Vector3(0, 0.2 * r, 0), 0.9 * r, 0.16], [Vector3(0, 0.8 * r, 0), 0.6 * r, 0.12], [Vector3(0, r, 0), 0.1 * r, 0.05]], 14), m)
		for g: float in [-1.0, 1.0]:
			if awake:
				p("m%d" % i, ball(0.075), MASTERS[i], Vector3(g * 0.15, 0.06, -0.15), Vector3(0, 0, g * 18), Vector3(1.3, 0.7, 0.6), 1.0)
				p("m%d" % i, spike(0.35, 0.06), MASTERS[i], Vector3(g * 0.25, 0.3, 0), Vector3(0, 0, -g * 30), Vector3.ONE, 0.5)
			else:
				p("m%d" % i, box(0.12, 0.02, 0.03), DARK, Vector3(g * 0.11, 0.05, -0.145))


func act_throne(_delta: float, _v: Vector3) -> void:
	j.body.position.y = 0.12 + sin(_t * 2.0) * 0.1
	var hot: bool = foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK]
	for i in 4:
		var m: Node3D = j["m%d" % i]
		m.rotation = Vector3(sin(_t * 1.3 + i) * 0.08, sin(_t * 0.9 + i * 2.0) * 0.16, 0)
		m.scale = Vector3.ONE * (1.0 + (0.12 * sin(_t * 18.0) + 0.2 if hot else 0.05 * sin(_t * 3.0))) if i == foe.bar_i else Vector3.ONE


func bones_blades(s: Vector2) -> void:
	jo("body", "root", Vector3(0, s.y * 0.55, 0))
	jo("spin", "body")
	jo("spin2", "body")
	for i in 4:
		jo("l%d" % i, "root", Vector3((-1.0 if i % 2 == 0 else 1.0) * s.x * 0.12, s.y * 0.5, (-1.0 if i < 2 else 1.0) * s.x * 0.12))


func make_blades(s: Vector2) -> void:
	var steel := Color(0.80, 0.83, 0.92)
	var n: int = [14, 10, 7][clampi(foe.bar_i, 0, 2)]
	for i in n:
		# Gleichmäßig auf eine Kugel verteilt
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.4
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.85, sin(a) * sqrt(1.0 - y * y)).normalized()
		var l := s.y * (0.50 + 0.12 * sin(i * 2.1))
		var node := "spin" if i % 2 == 0 else "spin2"
		bar(node, d * 0.2, d * 0.45, 0.035, DARK)
		var b := Basis(Quaternion(Vector3.UP, d))
		p(node, box(0.26, 0.05, 0.05), VOID.darkened(0.2), d * 0.46, b.get_euler() * (180.0 / PI))
		p(node, Kit.loft([[Vector3(0, 0.46, 0), 0.09, 0.02], [Vector3(0, l * 0.8, 0), 0.075, 0.018], [Vector3(0, l, 0), 0, 0]], 4), steel if i % 3 != 0 else steel.darkened(0.25), Vector3.ZERO, b.get_euler() * (180.0 / PI), Vector3.ONE, 0.22)
	p("body", ball(0.40), Color(0.09, 0.04, 0.18))
	for i in 10:
		var a := TAU * i / 10.0
		var c := TAU * (i + 1) / 10.0
		bar("body", Vector3(cos(a), sin(a), 0) * 0.42, Vector3(cos(c), sin(c), 0) * 0.42, 0.02, VOID, 1.0)
	p("body", ball(0.12), Color.WHITE, Vector3(0, 0.04, -0.34), Vector3.ZERO, Vector3(1.4, 0.8, 0.6), 1.0)
	for i in 4:
		p("l%d" % i, Kit.loft([[Vector3(0, -s.y * 0.5, 0), 0, 0], [Vector3(0, -s.y * 0.3, 0), 0.08, 0.02], [Vector3(0, 0, 0), 0.07, 0.02]], 4), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.15)


func act_blades(delta: float, v: Vector3) -> void:
	var hot: bool = foe.ai == foe.AI.ATTACK
	_swing = lerpf(_swing, 14.0 if hot else (1.0 if foe.ai == foe.AI.WINDUP else 2.2) + foe.bar_i, 1.0 - exp(-6.0 * delta))
	_spin += delta * _swing
	j.spin.rotation = Vector3(_spin * 0.7, _spin, 0)
	j.spin2.rotation = Vector3(-_spin * 0.4, -_spin * 0.8, _spin * 0.5)
	var sp := Vector2(v.x, v.z).length()
	for i in 4:
		var g := -1.0 if i % 2 == 0 else 1.0
		var step := sin(_t * 11.0 + i * PI * 0.5) if sp > 0.6 else 0.0
		j["l%d" % i].rotation = Vector3((0.35 if i < 2 else -0.35) + step * 0.4, 0, g * 0.5)
		j["l%d" % i].position.y = foe.data.size.y * Sketch.S * 0.5 + maxf(0.0, step) * 0.2


func bones_flood(_s: Vector2) -> void:
	for i in 5:
		jo("w%d" % i, "root")
	jo("eyes", "root")
	jo("arm_r", "root")
	jo("arm_l", "root")


func make_flood(s: Vector2) -> void:
	var water := Color(0.16, 0.14, 0.40)
	var foam := Color(0.62, 0.52, 1.0)
	var r := s.x * 0.5
	# Fünf Ringe, jeder wogt für sich
	for i in 5:
		var k := i / 5.0
		var k2 := (i + 1.35) / 5.0
		var w := func(q: float) -> float: return r * (1.25 - 0.80 * pow(clampf(q, 0.0, 1.0), 0.8))
		p("w%d" % i, Kit.loft([[Vector3(0, k * s.y * 0.86, 0), w.call(k), w.call(k)], [Vector3(0, k2 * s.y * 0.86, 0), w.call(k2), w.call(k2)]], 16), water.lightened(0.03 * i))
		for q in 7:
			# Schaumspuren, die in die Höhe laufen
			var a := q * TAU / 7.0 + i * 0.5
			var c := a + 0.35
			bar("w%d" % i, Vector3(sin(a) * w.call(k), k * s.y * 0.86, cos(a) * w.call(k)), Vector3(sin(c) * w.call(k2), k2 * s.y * 0.86, cos(c) * w.call(k2)), 0.03, foam, 0.6, 0.012)
	# Der Kamm, der nach vorn überschlägt
	p("w4", Kit.loft([[Vector3(0, 0, 0), r * 0.75, r * 0.5], [Vector3(0, 0.35, -0.12), r * 0.65, r * 0.4], [Vector3(0, 0.6, -0.5), r * 0.4, r * 0.2], [Vector3(0, 0.52, -0.95), 0.02, 0.02]], 14), water.lightened(0.1), Vector3(0, s.y * 0.82, 0))
	for i in 9:
		p("w4", ball(0.09 + 0.03 * (i % 3)), foam, Vector3((i - 4) * r * 0.13, s.y * 0.82 + 0.55 - absf(i - 4) * 0.03, -0.55 - 0.3 * cos((i - 4) * 0.35)), Vector3.ZERO, Vector3.ONE, 0.6)
	for i in 9:
		var a := (i - 4) * 0.33
		var y := s.y * (0.34 + 0.22 * absf(sin(i * 1.9)))
		var rr := r * (1.25 - 0.80 * pow(y / (s.y * 0.86), 0.8)) * 1.0
		var c := 0.11 + (0.05 if i % 3 == 0 else 0.0)
		p("eyes", ball(c), Color.WHITE, Vector3(sin(a) * rr, y, -cos(a) * rr), Vector3.ZERO, Vector3.ONE, 1.0)
		p("eyes", ball(c * 0.5), Color(0, 0, 0.02), Vector3(sin(a) * (rr + c * 0.75), y, -cos(a) * (rr + c * 0.75)))
	for h: String in ["arm_r", "arm_l"]:
		p(h, Kit.loft([[Vector3.ZERO, 0.34, 0.34], [Vector3(0, 0.8, -0.1), 0.24, 0.24], [Vector3(0, 1.4, -0.5), 0.17, 0.17], [Vector3(0, 1.6, -1.0), 0.02, 0.02]], 10), water.lightened(0.08))


func act_flood(delta: float, _v: Vector3) -> void:
	for i in 5:
		var n: Node3D = j["w%d" % i]
		n.position = Vector3(sin(_t * 2.1 + i * 0.9) * 0.05 * i, 0, cos(_t * 1.7 + i * 0.8) * 0.05 * i)
		n.scale = Vector3(1.0 + 0.04 * sin(_t * 3.0 + i), 1.0 + 0.03 * sin(_t * 2.4 + i * 0.5), 1.0 + 0.04 * cos(_t * 3.0 + i))
	j.eyes.position.y = sin(_t * 2.0) * 0.07
	var hot: bool = foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK]
	_swing = lerpf(_swing, 1.0 if hot else 0.02, 1.0 - exp(-8.0 * delta))
	for q: Array in [["arm_r", 1.0], ["arm_l", -1.0]]:
		var a: Node3D = j[q[0]]
		a.position = Vector3(q[1] * foe.data.size.x * Sketch.S * 0.36, foe.data.size.y * Sketch.S * 0.42, 0)
		a.rotation = Vector3(sin(_t * 7.0 + q[1]) * 0.25, 0, -q[1] * (0.9 + sin(_t * 5.0) * 0.15))
		a.scale = Vector3.ONE * maxf(0.02, _swing)


func bones_sun(s: Vector2) -> void:
	jo("body", "root", Vector3(0, s.y * 0.5, 0))
	jo("rays", "body")
	jo("ring", "body")
	jo("ring2", "body")


func make_sun(s: Vector2) -> void:
	var r := s.x * 0.42
	var core: bool = foe.form == "core"
	var ray := Color(1.0, 0.75, 0.3) if not core else Color(0.7, 0.5, 1.0)
	p("body", ball(r), Color(0.03, 0.01, 0.06))
	for i in 26:
		var y := 1.0 - 2.0 * (i + 0.5) / 26.0
		var a := i * 2.4
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		bar("rays", d * r * 0.95, d * r * (1.75 if i % 3 == 0 else 1.4), r * 0.15, ray, 1.0, 0.0)
	for q: Array in [["ring", 1.30, ray], ["ring2", 1.55, ray.lerp(Color(0.6, 0.3, 0.9), 0.5)]]:
		for i in 28:
			if i % 7 == 6:
				continue
			var a := TAU * i / 28.0
			var b := TAU * (i + 1) / 28.0
			bar(q[0], Vector3(cos(a), 0, sin(a)) * r * q[1], Vector3(cos(b), 0, sin(b)) * r * q[1], 0.045, q[2], 1.0)
	if core:
		for i in 5:
			p("body", spike(r * 0.7, r * 0.14), VOID.lightened(0.15), Vector3((i - 2) * r * 0.27, r * 0.88 - absf(i - 2) * r * 0.1, 0), Vector3(0, 0, -(i - 2) * 9), Vector3.ONE, 0.8)
		p("body", ball(r * 0.34), Color(0.92, 0.88, 1.0), Vector3(0, 0, -r * 0.82), Vector3.ZERO, Vector3(1.2, 0.8, 0.6), 1.0)
		p("body", ball(r * 0.15), Color(0, 0, 0.02), Vector3(0, 0, -r * 1.0))
	else:
		p("body", ball(r * 0.4), ray, Vector3(0, r * 0.05, -r * 0.74), Vector3.ZERO, Vector3(1.6, 0.28, 0.7), 1.0)


func act_sun(delta: float, _v: Vector3) -> void:
	var hot: float = _wind_k() if foe.ai == foe.AI.WINDUP else (1.0 if foe.ai == foe.AI.ATTACK else 0.0)
	_spin += delta * (0.6 + hot * 2.0)
	j.body.position.y = foe.data.size.y * Sketch.S * 0.5 + sin(_t * 1.5) * 0.08
	j.rays.rotation = Vector3(_spin * 0.6, _spin, 0)
	j.rays.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 5.0) + 0.25 * hot)
	j.ring.rotation = Vector3(0.5 + sin(_t * 0.7) * 0.2, _spin * 1.5, 0.3)
	j.ring2.rotation = Vector3(-0.7, -_spin * 1.2, sin(_t * 0.5) * 0.4)


func bones_kraken(s: Vector2) -> void:
	jo("body", "root", Vector3(0, s.y * 0.30, 0))
	jo("lid", "body")
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var last := jo("t%d_0" % i, "root", Vector3(sin(a) * s.x * 0.30, s.y * 0.20, cos(a) * s.x * 0.30))
		last.rotation.y = a
		for k in range(1, 6):
			jo("t%d_%d" % [i, k], "t%d_%d" % [i, k - 1], Vector3(0, 0, s.x * 0.17))


func make_kraken(s: Vector2) -> void:
	var skin := Color(0.23, 0.34, 0.50)
	var belly := Color(0.60, 0.70, 0.82)
	var r := s.x * 0.36
	p("body", Kit.loft([[Vector3(0, -s.y * 0.24, 0), r * 0.75, r * 0.7], [Vector3(0, 0.0, -0.05), r * 0.82, r * 0.78], [Vector3(0, s.y * 0.22, 0.05), r * 1.05, r], [Vector3(0, s.y * 0.44, 0.15), r * 0.95, r * 0.95],
		[Vector3(0, s.y * 0.60, 0.30), r * 0.6, r * 0.62], [Vector3(0, s.y * 0.68, 0.40), 0.05, 0.05]], 20), skin)
	for g: float in [-1.0, 1.0]:
		p("body", ball(0.34), skin.lightened(0.1), Vector3(g * r * 0.68, 0.18, -r * 0.55))
		p("body", ball(0.29), Color(1.0, 0.85, 0.4), Vector3(g * r * 0.70, 0.18, -r * 0.68), Vector3.ZERO, Vector3.ONE, 1.0)
		p("body", box(0.36, 0.09, 0.08), Color(0, 0, 0.02), Vector3(g * r * 0.71, 0.18, -r * 0.68 - 0.26))
		p("body", Kit.loft([[Vector3.ZERO, 0.4, 0.05], [Vector3(0, 0.7, 0), 0.05, 0.03]], 8), skin.darkened(0.1), Vector3(g * r * 0.8, s.y * 0.36, 0.3), Vector3(10, 0, -g * 60))
	for i in 9:
		p("body", ball(0.13 + 0.03 * (i % 3)), belly.lerp(skin, 0.4), Vector3(sin(i * 2.2) * r * 0.7, s.y * (0.26 + 0.035 * i), 0.1 - r * (0.78 - 0.05 * i)), Vector3.ZERO, Vector3(1, 1, 0.5))
	for i in 8:
		for k in 6:
			var a := 0.30 - 0.045 * k
			var node := "t%d_%d" % [i, k]
			p(node, ball(a), skin)
			if k < 5:
				bar(node, Vector3.ZERO, Vector3(0, 0, s.x * 0.17), a, skin, 0.0, a - 0.045)
			for q in 2:
				p(node, ball(a * 0.42), belly, Vector3(0, -a * 0.75, s.x * 0.17 * (0.2 + q * 0.45)), Vector3.ZERO, Vector3(1, 0.5, 1))


func act_kraken(delta: float, _v: Vector3) -> void:
	var hot := foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK] as bool
	_swing = lerpf(_swing, 1.0 if hot else 0.0, 1.0 - exp(-5.0 * delta))
	j.body.position.y = foe.data.size.y * Sketch.S * 0.30 + sin(_t * 1.6) * 0.12
	j.body.rotation = Vector3(-0.06 - _swing * 0.12, 0, sin(_t * 1.1) * 0.04)
	for i in 8:
		var up := _swing * (1.0 if i % 2 == 0 else 0.35)
		for k in 6:
			var n: Node3D = j["t%d_%d" % [i, k]]
			var wave := sin(_t * (2.6 + up * 3.0) + i * 1.3 - k * 0.8)
			var bend := [-0.55, 0.75, 0.25, -0.15, -0.3, -0.3][k] as float
			var raise := [-0.9, -0.3, -0.1, 0.35, 0.5, 0.5][k] as float
			n.rotation.x = lerpf(bend, raise, up) + wave * 0.12
			if k > 0:
				n.rotation.y = sin(_t * 1.9 + i * 2.0 - k * 0.7) * 0.22


func bones_moth(s: Vector2) -> void:
	jo("body", "root", Vector3(0, s.y * 0.5, 0))
	jo("belly", "body", Vector3(0, -0.05, 0.25))
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		jo("up_" + q[0], "body", Vector3(q[1] * 0.16, 0.2, 0.05))
		jo("dn_" + q[0], "body", Vector3(q[1] * 0.16, 0.05, 0.15))


func make_moth(s: Vector2) -> void:
	var wing := Color(0.36, 0.29, 0.42)
	var dust := Color(0.86, 0.74, 0.56)
	p("body", Kit.loft([[Vector3(0, -0.15, 0), 0.16, 0.16], [Vector3(0, 0.2, 0), 0.26, 0.26], [Vector3(0, 0.45, 0), 0.20, 0.2], [Vector3(0, 0.52, 0), 0.05, 0.05]], 12), dust.darkened(0.15), Vector3(0, 0.05, 0), Vector3(-30, 0, 0))
	p("body", ball(0.22), wing.lightened(0.15), Vector3(0, 0.52, -0.30))
	for g: float in [-1.0, 1.0]:
		p("body", ball(0.11), Color(1.0, 0.3, 0.2), Vector3(g * 0.13, 0.56, -0.42), Vector3.ZERO, Vector3(0.8, 1.1, 0.8), 1.0)
		bar("body", Vector3(g * 0.07, 0.7, -0.32), Vector3(g * 0.30, 1.05, -0.45), 0.018, dust)
		bar("body", Vector3(g * 0.30, 1.05, -0.45), Vector3(g * 0.55, 1.02, -0.62), 0.016, dust, 0.0, 0.002)
		for i in 5:
			var at := Vector3(g * 0.07, 0.7, -0.32).lerp(Vector3(g * 0.30, 1.05, -0.45), 0.2 + i * 0.2)
			bar("body", at, at + Vector3(g * 0.10, 0.02, -0.12), 0.007, dust)
		for i in 3:
			bar("body", Vector3(g * 0.12, 0.1 + i * 0.1, -0.1), Vector3(g * 0.34, -0.2 + i * 0.05, -0.30), 0.018, wing.darkened(0.3), 0.0, 0.006)
	p("belly", Kit.loft([[Vector3(0, -0.75, 0), 0.02, 0.02], [Vector3(0, -0.45, 0), 0.17, 0.17], [Vector3(0, 0, 0), 0.20, 0.2]], 12), Color(1.0, 0.86, 0.5), Vector3.ZERO, Vector3(-30, 0, 0), Vector3.ONE, 0.9)
	for i in 4:
		p("belly", Kit.loft([[Vector3(0, 0, 0), 0.19 - i * 0.025, 0.19 - i * 0.025], [Vector3(0, 0.05, 0), 0.20 - i * 0.025, 0.2 - i * 0.025]], 12), wing.darkened(0.2), Vector3(0, -0.12 - i * 0.12, 0.07 + i * 0.07), Vector3(-30, 0, 0))
	var fl := func(joint: String, pts: Array, c: Color) -> void:
		for i in range(1, pts.size() - 1):
			p(joint, BeastLook.skin(pts[0], pts[i], pts[i + 1]), c)
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		var g: float = q[1]
		var w := s.x * 0.5
		fl.call("up_" + q[0], [Vector3.ZERO, Vector3(g * w * 0.8, w * 0.5, -0.15), Vector3(g * w * 1.75, w * 0.55, 0.05), Vector3(g * w * 1.65, w * 0.15, 0.1), Vector3(g * w * 1.2, -w * 0.12, 0.12), Vector3(g * 0.1, -0.15, 0.05)], wing)
		fl.call("dn_" + q[0], [Vector3.ZERO, Vector3(g * w * 1.15, -w * 0.05, 0.1), Vector3(g * w * 1.2, -w * 0.5, 0.15), Vector3(g * w * 0.75, -w * 0.95, 0.15), Vector3(g * w * 0.4, -w * 0.6, 0.1)], wing.darkened(0.18))
		bar("up_" + q[0], Vector3.ZERO, Vector3(g * w * 0.8, w * 0.5, -0.16), 0.035, dust)
		bar("up_" + q[0], Vector3(g * w * 0.8, w * 0.5, -0.16), Vector3(g * w * 1.75, w * 0.55, 0.04), 0.03, dust, 0.0, 0.008)
		bar("up_" + q[0], Vector3.ZERO, Vector3(g * w * 1.6, w * 0.18, 0.08), 0.016, dust)
		bar("dn_" + q[0], Vector3.ZERO, Vector3(g * w * 0.8, -w * 0.85, 0.14), 0.016, dust)
		for e: Array in [["up_", Vector3(g * w * 1.05, w * 0.28, 0.0), 0.30], ["dn_", Vector3(g * w * 0.8, -w * 0.42, 0.11), 0.22]]:
			for o: Array in [[1.0, dust, 0.0], [0.68, Color(1.0, 0.75, 0.25), 0.8], [0.38, Color(0, 0, 0.02), 0.0]]:
				p(e[0] + q[0], ball(e[2] * o[0]), o[1], e[1], Vector3.ZERO, Vector3(1, 1, 0.12 + (1.0 - o[0]) * 0.28), o[2])


func act_moth(delta: float, v: Vector3) -> void:
	var dive: bool = foe.ai == foe.AI.ATTACK and foe._attack == "dive"
	phase += delta * (4.0 if foe.stunned > 0.0 else (22.0 if not dive else 8.0))
	var fl := sin(phase) * 0.6
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		j["up_" + q[0]].rotation = Vector3(0, -q[1] * (fl * 0.9 + (0.7 if dive else 0.1)), q[1] * fl * 0.45)
		j["dn_" + q[0]].rotation = Vector3(0, -q[1] * (sin(phase - 0.5) * 0.5 + (0.6 if dive else 0.1)), q[1] * sin(phase - 0.5) * 0.25)
	var b: Node3D = j.body
	b.position.y = foe.data.size.y * Sketch.S * 0.5 - sin(phase) * 0.05
	b.rotation.x = lerp_angle(b.rotation.x, clampf(v.z * 0.05, -1.0, 0.5), 1.0 - exp(-7.0 * delta))
	b.rotation.z = lerp_angle(b.rotation.z, clampf(-v.x * 0.06, -0.5, 0.5), 1.0 - exp(-7.0 * delta))
	var full: float = clampf(foe.hp / maxf(foe.max_hp, 1.0), 0.0, 1.0)
	j.belly.scale = Vector3.ONE * (0.8 + 0.45 * full + (0.1 * sin(_t * 12.0) if foe._attack == "drink" and foe.ai == foe.AI.ATTACK else 0.0))


func bones_namenlos(_s: Vector2) -> void:
	for i in 9:
		jo("b%d" % i, "root")
	jo("ring", "root")
	jo("orbit", "root")
	for i in 4:
		jo("a%d" % i, "root")
		jo("e%d" % i, "a%d" % i, Vector3(0, -0.55, 0))
		jo("h%d" % i, "e%d" % i, Vector3(0, -0.6, 0))


func make_namenlos(s: Vector2) -> void:
	var dark := Color(0.03, 0.01, 0.07)
	var rim := Color(0.86, 0.72, 1.0)
	var h := s.y * 1.1
	for i in 9:
		var k := i / 9.0
		var k2 := (i + 1) / 9.0
		var w := func(q: float) -> float: return sin(q * PI) * 0.85 + 0.06
		p("b%d" % i, Kit.loft([[Vector3(0, k * h, 0), w.call(k), w.call(k) * 0.55], [Vector3(0, (k2 + 0.03) * h, 0), w.call(k2), w.call(k2) * 0.55]], 12), dark)
		for q in 5:
			var a := i * 1.1 + q * TAU / 5.0
			p("b%d" % i, spike(0.30 + 0.14 * absf(sin(i * 3.1 + q)), 0.05), rim if q % 2 == 0 else VOID, Vector3(cos(a) * w.call(k2) * 0.95, k2 * h, sin(a) * w.call(k2) * 0.52), Vector3(10 * sin(a), 0, -34 * cos(a)), Vector3.ONE, 0.85)
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		bar("ring", Vector3(cos(a), sin(a), 0) * 0.36, Vector3(cos(b), sin(b), 0) * 0.36, 0.035, rim, 1.0)
	p("ring", ball(0.34), Color(0, 0, 0), Vector3(0, 0, 0.05), Vector3.ZERO, Vector3(1, 1, 0.3))
	for i in 6:
		p("ring", ball(0.018), Color.WHITE, Vector3(cos(i * 2.4) * 0.17, sin(i * 1.9) * 0.18, -0.08), Vector3.ZERO, Vector3.ONE, 1.0)
	for i in 4:
		p("a%d" % i, Kit.limb(0.55, 0.13, 0.08), dark)
		p("e%d" % i, Kit.limb(0.6, 0.08, 0.05), dark)
		bar("a%d" % i, Vector3(0.0, 0, -0.10), Vector3(0, -0.55, -0.07), 0.012, rim, 1.0)
		bar("e%d" % i, Vector3(0.0, 0, -0.07), Vector3(0, -0.6, -0.04), 0.012, rim, 1.0)
		for f in 4:
			p("h%d" % i, spike(0.26, 0.03), dark, Vector3((f - 1.5) * 0.05, 0, 0), Vector3(180, 0, (f - 1.5) * 10))
		var c: Color = MASTERS[i]
		match i:
			0:
				p("h0", Kit.loft([[Vector3(0, 0.15, 0), 0.03, 0.03], [Vector3(0, -0.2, 0), 0.02, 0.08], [Vector3(0, -1.2, 0), 0.0, 0.0]], 4), c, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.9)
			1:
				bar("h1", Vector3(0, 0, 0), Vector3(0, -0.6, 0), 0.045, c, 0.8)
				for k in 8:
					var a := -1.3 + 2.6 * k / 8.0
					var b := -1.3 + 2.6 * (k + 1) / 8.0
					bar("h1", Vector3(sin(a) * 0.3, -0.35 - cos(a) * 0.3, 0), Vector3(sin(b) * 0.3, -0.35 - cos(b) * 0.3, 0), 0.045, c, 0.8)
			2:
				p("h2", ball(0.24), c, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, 1.0)
			3:
				for k in 4:
					p("h3", spike(0.42, 0.08), c, Vector3(0, -0.2, 0), Vector3(0, 0, k * 90 + 20), Vector3(1, 1, 0.3), 0.9)
		var a2 := i * TAU / 4.0
		p("orbit", Kit.loft([[Vector3(0, -0.22, 0), 0.03, 0.02], [Vector3(0, 0.0, 0), 0.17, 0.05], [Vector3(0, 0.15, 0), 0.15, 0.04]], 6), BONE, Vector3(cos(a2) * 1.6, 0, sin(a2) * 1.6), Vector3(0, 90 - rad_to_deg(a2), 15 * i))
		p("orbit", ball(0.045), Color(0, 0, 0.02), Vector3(cos(a2) * 1.65, 0, sin(a2) * 1.65))


func act_namenlos(delta: float, v: Vector3) -> void:
	var hot: bool = foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK]
	var lifted := 0.25 + sin(_t * 2.0) * 0.12
	for i in 9:
		var n: Node3D = j["b%d" % i]
		n.position = Vector3(sin(_t * 5.0 + i * 1.7) * 0.05, lifted, cos(_t * 4.3 + i * 2.3) * 0.05 + v.z * 0.004 * (8 - i))
		n.rotation.y = _t * (0.5 if i % 2 == 0 else -0.4)
	j.ring.position = Vector3(0, foe.data.size.y * Sketch.S * 0.92 + lifted, -0.42)
	j.orbit.position.y = foe.data.size.y * Sketch.S * 0.6 + lifted
	j.orbit.rotation = Vector3(0.25, _t * 1.1, 0.12)
	_swing = lerpf(_swing, 1.0 if hot else 0.0, 1.0 - exp(-9.0 * delta))
	for i in 4:
		var g := -1.0 if i % 2 == 0 else 1.0
		var up := 1.0 if i < 2 else 0.0
		var a: Node3D = j["a%d" % i]
		a.position = Vector3(g * 0.55, (2.65 if i < 2 else 1.95) * foe.data.size.y * Sketch.S / 3.4 + lifted, -0.1)
		a.rotation = Vector3(lerpf(0.3, 1.25, _swing) + sin(_t * 3.0 + i * 1.6) * 0.15, 0, g * (lerpf(1.7 if up > 0.0 else 0.9, 0.7, _swing)))
		j["e%d" % i].rotation = Vector3(0.7 + sin(_t * 2.3 + i) * 0.2, 0, g * 0.3)


# ---------------------------------------------------------------------------
# Bewegung
# ---------------------------------------------------------------------------

func _own(delta: float, v: Vector3) -> bool:
	if _sig != _look_now():
		_rebuild()
	var b = foe
	var a = b.AI
	var sunk: bool = "submerge" in b.mods and b.ai in [a.IDLE, a.CHASE] and b.stunned <= 0.0 and b._shift_t <= 0.0
	visible = not sunk and not (shape == "ren" and b.ai == a.WINDUP and b._attack == "blink" and int(_t * 30.0) % 2 == 0 and not Settings.reduce_flashes)
	_auras(b)
	lit = 3.0 if b.ai == a.ATTACK else 1.0 + 2.0 * _wind_k()
	if b._shift_t > 0.0:
		position += Vector3(sin(_t * 70.0), 0, cos(_t * 61.0)) * 0.04
	if shape in OWN:
		var root: Node3D = j.root
		if b.ai == a.DEAD:
			root.rotation.z = lerpf(root.rotation.z, 0.5, 1.0 - exp(-4.0 * delta))
			return true
		var weak: bool = b.stunned > 0.0
		root.rotation.z = lerpf(root.rotation.z, sin(_t * 6.0) * 0.12 if weak else 0.0, 1.0 - exp(-10.0 * delta))
		root.rotation.x = lerpf(root.rotation.x, -0.22 if weak else 0.0, 1.0 - exp(-10.0 * delta))
		call("act_" + shape, delta, v)
		return true
	if b.has_method("start_fight") and not b.fighting:
		if b.ai == a.ATTACK:
			b._attack = "cleave"
	style = "claw" if shape in ["korrag", "nihil", "lihin"] else "slash"
	var atk: String = b._attack
	if atk in THROW:
		style = "throw"
	elif atk in POUND:
		style = "smash"
	elif atk == "rush":
		style = "bash"
	elif atk == "dive":
		style = "rush"
	elif not atk in CUT:
		style = "cast"
	if b._fly or shape in ["nihil", "lihin"]:
		stance = "float"
	if b._shift_t > 0.0 and b.ai != a.DEAD:
		blend({"torso": Vector3(16, 0, 0), "head": Vector3(26, 0, 0), "arm_r": Vector3(34, 0, 58), "arm_l": Vector3(34, 0, -58), "fore_r": Vector3(40, 0, 0), "fore_l": Vector3(40, 0, 0),
			"hips_at": Vector3(0, -0.10, 0), "leg_l": Vector3(22, 0, -12), "shin_l": Vector3(-30, 0, 0), "leg_r": Vector3(-10, 0, 12), "shin_r": Vector3(-24, 0, 0)}, 14.0, delta)
		return true
	if shape == "shadow" and b.ai == a.WINDUP:
		scale.y *= clampf(b._t / 0.25, 0.2, 1.0)
	return false


func _auras(b) -> void:
	var c: Color = AURA.get(shape, VOID)
	var k := 0.0
	var extras: Array = b.def.get("look", {}).get("extras", [])
	if AURA.has(shape) and shape != "rubble":
		k = 0.25 + 0.14 * mini(b.bar_i, 3) + (0.35 if b.ai == b.AI.WINDUP else 0.0)
		if b.bar_i == b.bars.size() - 1 and b.bars.size() > 1 and shape != "lihin":
			c = Color(0.45, 0.12, 0.85)
			k += 0.35
		elif b.bar_i >= 1 and shape not in ["lihin", "shadow"]:
			c = Color(1.0, 0.85, 0.3) if shape == "sarukh" else Color(0.95, 0.15, 0.35)
	elif "aura" in extras or b.form == "super":
		c = Color(1.0, 0.85, 0.3) if b.form != "super" else Color(0.6, 0.95, 1.0)
		k = 0.7
	elif "fire" in extras:
		c = Color(1.0, 0.5, 0.12)
		k = 0.8
	elif "wisps" in extras:
		c = extras_trim()
		k = 0.4
	if b._falter_t > 0.0:
		c = Color(1.0, 0.92, 0.6)
		k = 1.2
	if b.ai == b.AI.DEAD or not visible:
		k = 0.0
	var s: Vector2 = b.data.size * Sketch.S
	aura(c, k, Vector3(s.x * 0.55 + 0.35, s.y * 0.72, s.x * 0.55 + 0.35))


func extras_trim() -> Color:
	return foe.def.look.trim


## Dauer eines Hiebs und wie oft er kommt.
func _strike(delta: float, v: Vector3) -> void:
	var b = foe
	var atk: String = b._attack
	if atk == "counter":
		blend({"arm_r": Vector3(78, 40, 0), "fore_r": Vector3(62, 0, 0), "arm_l": Vector3(70, -30, 0), "fore_l": Vector3(70, 0, 0), "torso": Vector3(-6, 20, 0), "head": Vector3(4, -16, 0),
			"hips_at": Vector3(0, -0.14, 0), "leg_l": Vector3(36, 0, -8), "shin_l": Vector3(-46, 0, 0), "leg_r": Vector3(-20, 0, 8), "shin_r": Vector3(-28, 0, 0), "blade": Vector3(-0.6, 0.75, -0.3)}, 22.0, delta)
		return
	if style in ["cast", "rush"]:
		var q := _move(1.0)
		if atk in ["barrage", "nova", "seekers"]:
			q.arm_r.x += sin(_t * 34.0) * 16.0
			q.arm_l.x -= sin(_t * 34.0) * 16.0
		if atk in ["vortex", "drink", "nova", "skyfall", "summon", "pillars"]:
			q.arm_r = Vector3(150, 0, 34)
			q.arm_l = Vector3(150, 0, -34)
			q.head = Vector3(22, 0, 0)
		blend(q, 18.0, delta)
		return
	var every: float = {"triple_dash": 0.42, "cleave": 0.46, "volley": 0.16, "fan": 0.4, "shuriken": 0.5, "toll": 0.8, "embers": 0.3, "rush": 0.34}.get(atk, 99.0)
	var active := 0.28 if style == "smash" else 0.17
	if atk == "slam" and b._airborne:
		blend(_move(0.0), 14.0, delta)
		_k = 0.0
		return
	var t: float = fmod(b._t, every)
	var k := 1.0 - pow(1.0 - clampf(t / minf(active, every * 0.6), 0.0, 1.0), 2.0)
	if k < _k - 0.3:
		_k = 0.0
		take(_move(0.0))
	if _k < 1.0 and style in ["slash", "smash", "claw", "bash"]:
		if _k == 0.0:
			trail.cut()
		for i in range(1, 6):
			take(_move(lerpf(_k, k, i / 5.0)))
			trail.add(low.global_position, tip.global_position, delta * (1.0 - i / 5.0))
		_k = k if k < 0.995 else 1.0
	else:
		_k = maxf(k, _k)
		blend(_move(clampf(k, 0.0, 1.0)), 20.0, delta)


func _extras(delta: float, v: Vector3) -> void:
	mat.set_shader_parameter("glow", lit)
	set_fade(0.9 if foe.decoy else 1.0)
	if shape in OWN:
		return
	j.skirt.rotation_degrees.x = lerpf(j.skirt.rotation_degrees.x, clampf(-v.z * 3.0, -16, 26), 1.0 - exp(-7.0 * delta))
	_spin += delta * (4.5 if foe.ai in [foe.AI.WINDUP, foe.AI.ATTACK] else 1.6)
	j.orbit.rotation.y = _spin
	j.disc.rotation.z = _spin * 0.35
	j.core.scale = Vector3.ONE * (1.0 + 0.16 * sin(_t * 6.0))
	if shape == "vael":
		for i in 3:
			var out := 1.0 + (0.25 if foe.ai == foe.AI.ATTACK else 0.0)
			j["bit%d" % i].position = Vector3(sin(_t * 4.0 + i * 1.5) * 0.03, (0.62 + i * 0.27) * out, cos(_t * 3.3 + i) * 0.03) * u
	elif shape == "korrag":
		j.ball.visible = foe._attack != "anchor" or foe.ai != foe.AI.ATTACK
	elif shape == "rig" and String(foe.def.look.weapon) == "bell":
		# Die Glocke hängt an der Kette, egal wie die Hand steht.
		var hang := Basis(Vector3.RIGHT, PI + (0.9 * sin(_t * 9.0) if foe.ai == foe.AI.ATTACK else 0.25 * sin(_t * 3.0)))
		j.ball.global_basis = (Basis(Vector3.UP, yaw) * hang).scaled(scale)
		j.ball.visible = foe.form != "fists"
