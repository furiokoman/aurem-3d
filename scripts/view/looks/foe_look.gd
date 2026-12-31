class_name FoeLook
extends Rig
## Die Gegner auf zwei Beinen. Jeder Typ ist ein Kleid aus Teilen (dress_...)
## und eine Art zu kämpfen (STYLE). Maße für eine Figur von 1,75 m, die Größe
## kommt aus EnemyData. Tiere, Geister und Dinge: beast_look.gd, Bosse:
## boss_look.gd.

const SlashTrailFx := preload("res://scripts/view/vfx/slash_trail.gd")

## Ausholen und Zuschlagen je Kampfart. Fehlende Gelenke bleiben in Ruhe.
const MOVES := {
	"claw": [
		{"arm_r": Vector3(150, -75, 0), "fore_r": Vector3(55, 0, 0), "torso": Vector3(4, -52, 0), "head": Vector3(4, 46, 0),
			"arm_l": Vector3(55, 20, -10), "fore_l": Vector3(40, 0, 0), "hips_at": Vector3(0, -0.16, 0.06),
			"leg_l": Vector3(38, 0, -8), "shin_l": Vector3(-52, 0, 0), "leg_r": Vector3(-6, -20, 12), "shin_r": Vector3(-34, 0, 0)},
		{"arm_r": Vector3(52, 48, 0), "fore_r": Vector3(8, 0, 0), "torso": Vector3(-36, 40, 0), "head": Vector3(24, -30, 0),
			"arm_l": Vector3(-40, 0, -35), "fore_l": Vector3(20, 0, 0), "hips_at": Vector3(0, -0.20, -0.05),
			"leg_l": Vector3(58, 0, -6), "shin_l": Vector3(-56, 0, 0), "leg_r": Vector3(-38, 0, 8), "shin_r": Vector3(-18, 0, 0)}],
	"slash": [
		{"arm_r": Vector3(118, -120, 0), "fore_r": Vector3(38, 0, 0), "torso": Vector3(-4, -46, 0), "head": Vector3(3, 36, 0), "arm_l": Vector3(45, 30, -10),
			"hips_at": Vector3(0, -0.12, 0), "leg_l": Vector3(40, 0, -4), "shin_l": Vector3(-46, 0, 0), "leg_r": Vector3(-24, 0, 6), "shin_r": Vector3(-22, 0, 0)},
		{"arm_r": Vector3(62, 72, 0), "fore_r": Vector3(6, 0, 0), "torso": Vector3(-18, 46, 0), "head": Vector3(10, -36, 0), "arm_l": Vector3(-35, 0, -32),
			"hips_at": Vector3(0, -0.15, 0), "leg_l": Vector3(50, 0, -4), "shin_l": Vector3(-46, 0, 0), "leg_r": Vector3(-38, 0, 6), "shin_r": Vector3(-14, 0, 0)}],
	"thrust": [
		{"arm_r": Vector3(-38, -10, 14), "fore_r": Vector3(104, 0, 0), "torso": Vector3(-6, -58, 0), "head": Vector3(4, 54, 0), "arm_l": Vector3(74, 34, 0), "fore_l": Vector3(18, 0, 0),
			"hips_at": Vector3(0, -0.16, 0.08), "leg_l": Vector3(44, 0, -4), "shin_l": Vector3(-40, 0, 0), "leg_r": Vector3(-20, -20, 8), "shin_r": Vector3(-40, 0, 0), "blade": Vector3(0.5, 0.0, -0.85)},
		{"arm_r": Vector3(84, 26, 0), "fore_r": Vector3(4, 0, 0), "torso": Vector3(-26, 40, 0), "head": Vector3(18, -34, 0), "arm_l": Vector3(-46, 0, -20), "fore_l": Vector3(20, 0, 0),
			"hips_at": Vector3(0, -0.24, -0.1), "leg_l": Vector3(68, 0, -4), "shin_l": Vector3(-58, 0, 0), "leg_r": Vector3(-48, 0, 6), "shin_r": Vector3(-10, 0, 0), "blade": Vector3(-0.55, -0.02, -0.84)}],
	"smash": [
		{"arm_r": Vector3(196, -8, 0), "fore_r": Vector3(44, 0, 0), "arm_l": Vector3(190, 14, 0), "fore_l": Vector3(46, 0, 0), "torso": Vector3(22, -8, 0), "head": Vector3(-14, 0, 0),
			"hips_at": Vector3(0, -0.04, 0.05), "leg_l": Vector3(20, 0, -8), "shin_l": Vector3(-22, 0, 0), "leg_r": Vector3(-12, 0, 8), "shin_r": Vector3(-20, 0, 0)},
		{"arm_r": Vector3(40, 12, 0), "fore_r": Vector3(6, 0, 0), "arm_l": Vector3(44, -16, 0), "fore_l": Vector3(10, 0, 0), "torso": Vector3(-52, 4, 0), "head": Vector3(34, 0, 0),
			"hips_at": Vector3(0, -0.24, 0), "leg_l": Vector3(66, 0, -8), "shin_l": Vector3(-72, 0, 0), "leg_r": Vector3(-26, 0, 8), "shin_r": Vector3(-40, 0, 0)}],
	"throw": [
		{"arm_r": Vector3(168, -44, 0), "fore_r": Vector3(74, 0, 0), "torso": Vector3(12, -40, 0), "head": Vector3(-2, 36, 0), "arm_l": Vector3(70, 10, 0), "fore_l": Vector3(12, 0, 0),
			"leg_l": Vector3(30, 0, -4), "shin_l": Vector3(-14, 0, 0), "leg_r": Vector3(-16, 0, 6), "shin_r": Vector3(-30, 0, 0), "hips_at": Vector3(0, -0.07, 0.04)},
		{"arm_r": Vector3(56, 34, 0), "fore_r": Vector3(8, 0, 0), "torso": Vector3(-24, 32, 0), "head": Vector3(16, -26, 0), "arm_l": Vector3(-30, 0, -24), "fore_l": Vector3(30, 0, 0),
			"leg_l": Vector3(46, 0, -4), "shin_l": Vector3(-40, 0, 0), "leg_r": Vector3(-32, 0, 6), "shin_r": Vector3(-12, 0, 0), "hips_at": Vector3(0, -0.12, -0.04)}],
	"cast": [
		{"arm_r": Vector3(150, 10, 26), "fore_r": Vector3(24, 0, 0), "arm_l": Vector3(150, -10, -26), "fore_l": Vector3(24, 0, 0), "torso": Vector3(12, 0, 0), "head": Vector3(-14, 0, 0), "blade": Vector3(0, 1, -0.1)},
		{"arm_r": Vector3(86, 14, 0), "fore_r": Vector3(6, 0, 0), "arm_l": Vector3(86, -14, 0), "fore_l": Vector3(6, 0, 0), "torso": Vector3(-18, 0, 0), "head": Vector3(12, 0, 0),
			"leg_l": Vector3(24, 0, 0), "shin_l": Vector3(-24, 0, 0), "leg_r": Vector3(-20, 0, 0), "blade": Vector3(0, 0.8, -0.6)}],
	"bash": [
		{"arm_l": Vector3(38, 30, -14), "fore_l": Vector3(96, 0, 0), "torso": Vector3(-6, 34, 0), "head": Vector3(4, -30, 0), "arm_r": Vector3(-20, 0, 24), "fore_r": Vector3(40, 0, 0),
			"hips_at": Vector3(0, -0.14, 0.08), "leg_l": Vector3(36, 0, -6), "shin_l": Vector3(-50, 0, 0), "leg_r": Vector3(-14, 0, 8), "shin_r": Vector3(-40, 0, 0)},
		{"arm_l": Vector3(88, -4, 0), "fore_l": Vector3(16, 0, 0), "torso": Vector3(-26, -30, 0), "head": Vector3(18, 26, 0), "arm_r": Vector3(-40, 0, 30), "fore_r": Vector3(30, 0, 0),
			"hips_at": Vector3(0, -0.20, -0.06), "leg_l": Vector3(-30, 0, -6), "shin_l": Vector3(-20, 0, 0), "leg_r": Vector3(62, 0, 8), "shin_r": Vector3(-60, 0, 0)}],
	"rush": [
		{"torso": Vector3(-34, 0, 0), "head": Vector3(-14, 0, 0), "arm_r": Vector3(-34, 0, 30), "arm_l": Vector3(-34, 0, -30), "fore_r": Vector3(50, 0, 0), "fore_l": Vector3(50, 0, 0),
			"hips_at": Vector3(0, -0.22, 0.05), "leg_l": Vector3(60, 0, -8), "shin_l": Vector3(-72, 0, 0), "leg_r": Vector3(-14, 0, 8), "shin_r": Vector3(-56, 0, 0)},
		{"torso": Vector3(-58, 0, 0), "head": Vector3(-6, 0, 0), "arm_r": Vector3(-50, 0, 26), "arm_l": Vector3(-50, 0, -26), "fore_r": Vector3(40, 0, 0), "fore_l": Vector3(40, 0, 0), "hips_at": Vector3(0, -0.14, 0)}],
	"spin": [
		{"arm_r": Vector3(20, -40, 70), "arm_l": Vector3(20, 40, -70), "torso": Vector3(0, -40, 0)},
		{"arm_r": Vector3(0, 0, 90), "arm_l": Vector3(0, 0, -90)}],
	"pole": [
		{"arm_r": Vector3(120, -100, 0), "fore_r": Vector3(30, 0, 0), "torso": Vector3(8, -50, 0), "head": Vector3(0, 40, 0), "arm_l": Vector3(90, 30, 0), "fore_l": Vector3(40, 0, 0), "blade": Vector3(0.5, 0.75, 0.6)},
		{"arm_r": Vector3(70, 60, 0), "fore_r": Vector3(8, 0, 0), "torso": Vector3(-20, 44, 0), "head": Vector3(10, -36, 0), "arm_l": Vector3(40, 0, -20), "fore_l": Vector3(20, 0, 0), "blade": Vector3(-0.35, 0.05, -0.95),
			"leg_l": Vector3(44, 0, 0), "shin_l": Vector3(-40, 0, 0), "leg_r": Vector3(-34, 0, 0)}],
}

## Typ: [Kampfart, Breite, Haltung, Grundpose der Arme]
const STYLE := {
	"grunt": ["claw", 1.0, "stoop"], "archer": ["throw", 0.9, "still"], "brute": ["smash", 1.45, "wide"], "shield": ["bash", 1.2, "guard"],
	"bomber": ["throw", 1.15, "still"], "assassin": ["slash", 0.8, "stoop"], "shaman": ["cast", 0.95, "staff"], "charger": ["rush", 1.55, "wide"],
	"lancer": ["thrust", 1.0, "spear"], "duelist": ["thrust", 1.0, "blade_up"], "banner": ["pole", 1.0, "staff"], "hooker": ["throw", 1.1, "stoop"],
	"student": ["throw", 0.85, "still"], "warlock": ["cast", 0.95, "float"], "spinner": ["spin", 1.0, "doll"], "juggernaut": ["smash", 1.7, "wide"],
	"ghost": ["slash", 0.95, "float"], "glitch": ["thrust", 0.95, "still"], "thief": ["thrust", 0.85, "stoop"], "knight": ["slash", 1.45, "guard"],
	"golem": ["smash", 1.7, "wide"],
}

const WOOD := Color(0.45, 0.31, 0.19)
const IRON := Color(0.42, 0.44, 0.50)
const DARK := Color(0.10, 0.08, 0.12)

var foe
var style := "claw"
var stance := "still"
var phase := randf() * TAU
var trail: SlashTrail
var low: Node3D
var tip: Node3D
var _t := randf() * 9.0
var _k := 0.0
var _gone := false
var _legless := false
var _spin := 0.0
var _hp_seen := INF


static func lift(c: Color, least := 0.30) -> Color:
	var v := maxf(c.v * 1.12, least)
	return Color.from_hsv(c.h, c.s * 0.95, minf(v, 1.0))


func setup(e: Node2D) -> void:
	foe = e
	var key: String = e.type_key
	var st: Array = STYLE.get(key, ["claw", 1.0, "stoop"])
	style = st[0]
	stance = st[2]
	build(float(e.data.size.y) * Sketch.S * 1.03, st[1])
	var pal: Dictionary = e._palette()
	var body := lift(pal.body)
	var accent: Color = pal.accent
	var mask: Color = pal.mask
	low = jo("low", "weapon", Vector3(0, 0.1, 0))
	tip = jo("tip", "weapon", Vector3(0, 0.6, 0))
	jo("skirt", "hips")
	jo("cape", "torso", Vector3(0, 0.42, 0.12))
	jo("orbit", "torso", Vector3(0, 0.1, 0))
	jo("off", "hand_l")
	jo("sack", "torso", Vector3(0, 0.25, 0.26))
	jo("ball", "weapon")
	var k := "%s/%s" % [key, "".join([pal.body, pal.accent, pal.mask].map(func(c: Color) -> String: return c.to_html(false)))]
	if fresh(k):
		call("dress_" + (key if has_method("dress_" + key) else "grunt"), body, accent, mask)
	wear()
	_after(key, body, accent, mask)
	trail = SlashTrailFx.new()
	trail.color = accent.lerp(Color.WHITE, 0.2)
	add_child(trail)


func _after(key: String, body: Color, accent: Color, _mask: Color) -> void:
	match key:
		"archer":
			_ribbon(Vector3(-0.08, 0.42, 0.12), accent, 7, 0.11, 0.13)
		"thief":
			_ribbon(Vector3(0.05, 0.44, 0.1), accent.darkened(0.35), 7, 0.11, 0.12)
			j.sack.visible = false
		"duelist":
			_ribbon(Vector3(-0.1, 0.42, 0.14), accent.darkened(0.45), 7, 0.13, 0.42)
			tip.position.y = 1.15 * u
		"banner":
			var r: Ribbon = Ribbon.new()
			r.setup(jo("flag", "weapon", Vector3(0, 1.55, 0)), _cloth(body.lightened(0.15)), 8, 0.16 * u, 0.85 * u)
			add_child(r)
			tip.position.y = 1.7 * u
		"student":
			_ribbon(Vector3(0, 0.62, 0.16), body.darkened(0.4), 5, 0.12, 0.10)
		"knight":
			_ribbon(Vector3(0, 0.44, 0.18), accent.darkened(0.55), 9, 0.15, 0.62)
			tip.position.y = 1.35 * u
		"lancer":
			tip.position.y = 1.2 * u
			low.position.y = 0.7 * u
		"juggernaut":
			tip.position.y = 1.0 * u
		"warlock", "ghost", "shaman":
			_legless = key != "shaman"


func _cloth(c: Color) -> ShaderMaterial:
	var m := Kit.toon(c, 0.05, 0.0)
	m.set_shader_parameter("shade", View.place.figure_shade())
	return m


func _ribbon(at: Vector3, c: Color, n: int, seg: float, w: float) -> void:
	var r: Ribbon = Ribbon.new()
	r.setup(jo("rib%d" % j.size(), "torso", at), _cloth(c), n, seg * u, w * u)
	add_child(r)


# ---------------------------------------------------------------------------
# Kleiderkammer
# ---------------------------------------------------------------------------

func torso(c: Color, b := 1.0, belt := Color.TRANSPARENT) -> void:
	var size := Vector3(b, 1, lerpf(1.0, b, 0.75))
	p("torso", Kit.folds([
		[Vector3(0, -0.05, 0), 0.145, 0.115], [Vector3(0, 0.05, 0), 0.146, 0.117], [Vector3(0, 0.14, 0), 0.160, 0.127],
		[Vector3(0, 0.26, 0.004), 0.196, 0.142], [Vector3(0, 0.34, 0.01), 0.214, 0.150], [Vector3(0, 0.41, 0.016), 0.207, 0.143],
		[Vector3(0, 0.47, 0.018), 0.165, 0.120], [Vector3(0, 0.52, 0.006), 0.105, 0.092], [Vector3(0, 0.56, 0), 0.078, 0.078]], 5, 0.045), c, Vector3.ZERO, Vector3.ZERO, size)
	# Naht, Saum und Kragen
	p("torso", Kit.loft([[Vector3(0, 0.505, 0.008), 0.128, 0.108], [Vector3(0, 0.53, 0.006), 0.112, 0.098], [Vector3(0, 0.565, 0), 0.090, 0.088]], 14), c.darkened(0.22), Vector3.ZERO, Vector3.ZERO, size)
	bar("torso", Vector3(0.012, 0.06, -0.121 * size.z), Vector3(0.018, 0.36, -0.149 * size.z), 0.006, c.darkened(0.35))
	if belt.a > 0.0:
		p("torso", Kit.loft([[Vector3(0, -0.004, 0), 0.160, 0.130], [Vector3(0, 0.0, 0), 0.166, 0.136], [Vector3(0, 0.055, 0), 0.168, 0.138], [Vector3(0, 0.060, 0), 0.162, 0.132]], 14), belt, Vector3.ZERO, Vector3.ZERO, size)
		p("torso", box(0.060, 0.062, 0.016), IRON.lightened(0.25), Vector3(0, 0.028, -0.137 * size.z))
		p("torso", box(0.036, 0.036, 0.018), belt.darkened(0.5), Vector3(0, 0.028, -0.139 * size.z))
		for s: float in [-1.0, 1.0]:
			p("torso", Kit.loft([[Vector3(0, -0.05, 0), 0.036, 0.020], [Vector3(0, 0.02, 0), 0.040, 0.025], [Vector3(0, 0.036, 0), 0.032, 0.018]], 8), belt.darkened(0.2), Vector3(s * 0.135 * b, 0.0, -0.075 * size.z), Vector3(0, -s * 48, 0))


func limbs(arm: Color, fore: Color, leg: Color, boot: Color, b := 1.0) -> void:
	for s: String in ["r", "l"]:
		p("arm_" + s, ball(0.092), arm, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * b)
		p("arm_" + s, Kit.sleeve(0.29, 0.078 * b, 0.060 * b), arm)
		p("fore_" + s, Kit.sleeve(0.25, 0.062 * b, 0.050 * b, 4), fore)
		# Armschiene mit Riemen
		p("fore_" + s, Kit.loft([[Vector3(0, -0.245, 0), 0.054, 0.054], [Vector3(0, -0.235, 0), 0.060, 0.060], [Vector3(0, -0.12, 0), 0.068, 0.068], [Vector3(0, -0.11, 0), 0.062, 0.062]], 10), fore.darkened(0.30), Vector3.ZERO, Vector3.ZERO, Vector3(b, 1, b))
		for y: float in [-0.215, -0.145]:
			p("fore_" + s, Kit.loft([[Vector3(0, y - 0.009, 0), 0.068, 0.068], [Vector3(0, y + 0.009, 0), 0.070, 0.070]], 10), WOOD.darkened(0.45), Vector3.ZERO, Vector3.ZERO, Vector3(b, 1, b))
		p("leg_" + s, Kit.sleeve(0.43, 0.098 * b, 0.070 * b, 5, 0.045), leg)
		p("shin_" + s, Kit.sleeve(0.40, 0.072 * b, 0.056 * b, 4, 0.04), boot)
		var wide := Vector3(b, 1, lerpf(1.0, b, 0.6))
		p("shin_" + s, Kit.loft([
			[Vector3(0, -0.468, -0.055), 0.058, 0.124], [Vector3(0, -0.450, -0.055), 0.062, 0.128], [Vector3(0, -0.425, -0.05), 0.060, 0.115],
			[Vector3(0, -0.395, -0.022), 0.055, 0.078], [Vector3(0, -0.35, 0), 0.056, 0.060]], 12), boot, Vector3.ZERO, Vector3.ZERO, wide)
		p("shin_" + s, Kit.loft([[Vector3(0, -0.480, -0.055), 0.062, 0.131], [Vector3(0, -0.464, -0.055), 0.063, 0.132]], 12), boot.darkened(0.5), Vector3.ZERO, Vector3.ZERO, wide)
		p("shin_" + s, Kit.loft([[Vector3(0, -0.13, 0), 0.080, 0.080], [Vector3(0, -0.06, 0), 0.088, 0.088], [Vector3(0, -0.045, 0), 0.086, 0.086]], 12), boot.lightened(0.10), Vector3.ZERO, Vector3.ZERO, Vector3(b, 1, b))
		for y: float in [-0.20, -0.29]:
			p("shin_" + s, Kit.loft([[Vector3(0, y - 0.010, 0), 0.073, 0.073], [Vector3(0, y + 0.010, 0), 0.075, 0.075]], 10), WOOD.darkened(0.5), Vector3.ZERO, Vector3.ZERO, Vector3(b, 1, b))
		p("shin_" + s, ball(0.055), boot.lightened(0.16), Vector3(0, 0.0, -0.045 * b), Vector3.ZERO, Vector3(0.95, 1.15, 0.6) * b)


func hand(s: String, c: Color, r := 0.055) -> void:
	if r > 0.085:
		p("hand_" + s, ball(r * 0.8), c)
	grip("hand_" + s, c, 1.0 if s == "r" else -1.0, r / 0.047)


## Fetzen rund um die Hüfte.
func rags(c: Color, d: Color, n := 9, length := 0.45, b := 1.0) -> void:
	p("skirt", Kit.folds([[Vector3(0, -length * 0.62, 0.02), 0.205 * b, 0.180 * b], [Vector3(0, -length * 0.3, 0.01), 0.175 * b, 0.150 * b], [Vector3(0, 0.03, 0), 0.142 * b, 0.114 * b]], 8, 0.09), d)
	for i in n * 2:
		var a := TAU * i / (n * 2)
		var l := (length + 0.17 * sin(i * 2.7)) * (1.0 if i % 2 == 0 else 0.72)
		var at := Vector3(sin(a) * 0.135 * b, 0.02, cos(a) * 0.110 * b)
		var twist := sin(i * 5.1) * 0.02
		p("skirt", Kit.loft([
			[Vector3(twist * 2.0, -l, 0.115), 0.004, 0.003], [Vector3(twist * 1.6, -l * 0.86, 0.105), 0.026, 0.006], [Vector3(twist, -l * 0.55, 0.085), 0.050, 0.009],
			[Vector3(0, -l * 0.25, 0.045), 0.048, 0.012], [Vector3(0, 0, 0), 0.040, 0.014]], 8), (c if i % 2 == 0 else d).darkened(0.08 * absf(sin(i * 1.9))), at, Vector3(0, rad_to_deg(a), sin(i * 3.3) * 5.0), Vector3(b, 1, 1))


func gown(c: Color, hem: Color, length: float, wide := 0.30, b := 1.0) -> void:
	p("skirt", Kit.folds([
		[Vector3(0, -length, 0.02), wide * b, wide * 0.88 * b], [Vector3(0, -length * 0.45, 0), wide * 0.72 * b, wide * 0.62 * b],
		[Vector3(0, 0.03, 0), 0.15 * b, 0.12 * b]], 9, 0.085), c)
	p("skirt", Kit.folds([[Vector3(0, -length - 0.006, 0.02), wide * 1.012 * b, wide * 0.892 * b], [Vector3(0, -length + 0.030, 0.02), wide * 1.0 * b, wide * 0.88 * b]], 9, 0.085), hem)
	p("skirt", Kit.folds([[Vector3(0, -length + 0.050, 0.02), wide * 0.995 * b, wide * 0.875 * b], [Vector3(0, -length + 0.062, 0.02), wide * 0.990 * b, wide * 0.870 * b]], 9, 0.085), hem)


## Ein Menschenkopf. r = 1 ist etwas größer als in Wirklichkeit.
func skull(c: Color, r := 1.0) -> void:
	stuff = Surfaces.LAMP
	p("head", Kit.limb(0.06, 0.055, 0.055), c, Vector3(0, 0.04, 0))
	p("head", prim("skull", Kit.head), c, Vector3(0, -0.028, 0) * r, Vector3.ZERO, Vector3.ONE * r * 1.22)
	for s: float in [-1.0, 1.0]:
		p("head", ball(0.026), c, Vector3(s * 0.111, 0.170, 0.008) * r, Vector3(0, s * 22, s * 8), Vector3(0.30, 1.15, 0.68) * r * 1.2)
	var lip := c.lerp(Color(0.86, 0.36, 0.22), 0.4)
	p("head", ball(0.020), lip, Vector3(0, 0.1095, -0.1203) * r, Vector3(8, 0, 0), Vector3(1.0, 0.18, 0.36) * r * 1.22)
	p("head", ball(0.018), lip.lightened(0.05), Vector3(0, 0.0965, -0.1190) * r, Vector3(-8, 0, 0), Vector3(1.0, 0.24, 0.40) * r * 1.22)
	stuff = -1


func hood(c: Color, back := 0.14) -> void:
	p("head", Kit.folds([
		[Vector3(0, -0.02, 0.03), 0.125, 0.115], [Vector3(0, 0.05, 0.033), 0.140, 0.138], [Vector3(0, 0.12, 0.035), 0.163, 0.165],
		[Vector3(0, 0.25, 0.04), 0.154, 0.160], [Vector3(0, 0.34, 0.07), 0.082, 0.092], [Vector3(0, 0.39, back * 0.8), 0.036, 0.040], [Vector3(0, 0.42, back), 0.004, 0.004]], 7, 0.045), c)
	# Rand der Kapuze und Stoff, der auf den Schultern liegt
	for k in 12:
		var a := lerpf(-2.25, 2.25, k / 12.0)
		var e := lerpf(-2.25, 2.25, (k + 1) / 12.0)
		bar("head", Vector3(sin(a) * 0.135, 0.165 + cos(a) * 0.145, -0.118 + 0.02 * absf(a)), Vector3(sin(e) * 0.135, 0.165 + cos(e) * 0.145, -0.118 + 0.02 * absf(e)), 0.015, c.lightened(0.06))
	p("torso", Kit.folds([[Vector3(0, 0.385, 0.012), 0.236, 0.182], [Vector3(0, 0.46, 0.014), 0.195, 0.158], [Vector3(0, 0.55, 0.01), 0.115, 0.115]], 7, 0.06), c.darkened(0.08))


## Glatte Maske vor dem Gesicht, mit Brauenwulst, Nase und Rissen.
func face(c: Color) -> void:
	p("head", Kit.loft([
		[Vector3(0, -0.015, -0.115), 0.035, 0.03], [Vector3(0, 0.02, -0.110), 0.066, 0.048], [Vector3(0, 0.06, -0.104), 0.090, 0.062], [Vector3(0, 0.11, -0.098), 0.112, 0.072],
		[Vector3(0, 0.15, -0.095), 0.120, 0.074], [Vector3(0, 0.185, -0.092), 0.120, 0.078], [Vector3(0, 0.205, -0.090), 0.117, 0.082], [Vector3(0, 0.24, -0.085), 0.108, 0.075], [Vector3(0, 0.29, -0.07), 0.04, 0.03]], 18), c)
	p("head", Kit.loft([[Vector3(0, 0, -0.006), 0.017, 0.012], [Vector3(0, 0.02, 0), 0.014, 0.012], [Vector3(0, 0.09, 0.006), 0.008, 0.008]], 8), c.lightened(0.06), Vector3(0, 0.095, -0.166))
	for s: float in [-1.0, 1.0]:
		bar("head", Vector3(s * 0.014, 0.190, -0.170), Vector3(s * 0.088, 0.212, -0.142), 0.010, c.darkened(0.16), 0.0, 0.005)
		bar("head", Vector3(s * 0.060, 0.115, -0.156), Vector3(s * 0.036, 0.045, -0.158), 0.005, c.darkened(0.28), 0.0, 0.002)
	var at := Vector3(0.045, 0.262, -0.142)
	for d: Vector3 in [Vector3(-0.012, -0.024, -0.012), Vector3(0.014, -0.022, 0.001), Vector3(-0.008, -0.030, -0.001)]:
		bar("head", at, at + d, 0.0025, DARK, 0.0, 0.0015)
		at += d


func eyes(c: Color, y := 0.165, z := -0.168, wide := 0.05, r := 0.032, slant := 24.0) -> void:
	for s: float in [-1.0, 1.0]:
		p("head", ball(r * 1.28), DARK.darkened(0.4), Vector3(s * wide, y, z + 0.006), Vector3(0, -s * 20, s * slant), Vector3(1.28, 0.52, 0.40))
		p("head", ball(r), c, Vector3(s * wide, y, z), Vector3(0, -s * 20, s * slant), Vector3(1.15, 0.32, 0.45), 1.0)


func horns(c: Color, length := 0.2, out := 34.0, at := Vector3(0.085, 0.25, -0.06), r := 0.03) -> void:
	for s: float in [-1.0, 1.0]:
		var rings := []
		for i in 13:
			var k := i / 12.0
			var w := r * 1.15 * (1.0 - pow(k, 1.6)) * (1.0 + 0.09 * (i % 2)) + 0.0008
			rings.append([Vector3(0, length * 1.1 * k, -length * 0.42 * k * k), w, w])
		p("head", Kit.loft(rings, 10), c, Vector3(at.x * s, at.y, at.z), Vector3(-6, 0, -s * out))


func shoulders(c: Color, r := 0.12, sy := 0.75) -> void:
	for s: String in ["r", "l"]:
		var way := 1.0 if s == "r" else -1.0
		for i in 3:
			var q := r * (1.0 - 0.07 * i)
			var at := Vector3(way * r * 0.08, 0.03 - i * r * 0.34, 0)
			var tilt := Vector3(0, 0, way * (12 - i * 9))
			p("arm_" + s, Kit.loft([[Vector3(0, -r * 0.20, 0), q, q], [Vector3(0, r * 0.12, 0), q * 0.94, q * 0.94], [Vector3(0, r * 0.52 * sy / 0.75, 0), q * 0.68, q * 0.68], [Vector3(0, r * 0.74 * sy / 0.75, 0), q * 0.2, q * 0.2]], 14), c.darkened(0.06 * i), at, tilt)
			p("arm_" + s, Kit.loft([[Vector3(0, -r * 0.235, 0), q * 1.02, q * 1.02], [Vector3(0, -r * 0.16, 0), q * 1.02, q * 1.02]], 14), c.lightened(0.22), at, tilt)
			for e: float in [-0.7, 0.0, 0.7]:
				p("arm_" + s, ball(0.008), IRON.lightened(0.3), at + Vector3(way * cos(e) * q * 0.98, 0.0, sin(e) * q * 0.98))


func helmet(c: Color, crest: Color, visor := true) -> void:
	p("head", Kit.loft([[Vector3(0, 0.01, 0), 0.125, 0.130], [Vector3(0, 0.03, 0), 0.119, 0.124], [Vector3(0, 0.14, 0), 0.15, 0.155], [Vector3(0, 0.21, 0), 0.149, 0.154], [Vector3(0, 0.26, 0), 0.135, 0.14], [Vector3(0, 0.31, 0), 0.098, 0.104], [Vector3(0, 0.34, 0), 0.05, 0.05], [Vector3(0, 0.350, 0), 0.01, 0.01]], 18), c)
	p("head", Kit.loft([[Vector3(0, 0.198, 0), 0.155, 0.160], [Vector3(0, 0.203, 0), 0.161, 0.166], [Vector3(0, 0.230, 0), 0.160, 0.165], [Vector3(0, 0.236, 0), 0.152, 0.157]], 18), crest)
	# Grat über den Scheitel, Wangenklappen, Nieten
	for k in 9:
		var a := lerpf(-1.05, 1.25, k / 9.0)
		var e := lerpf(-1.05, 1.25, (k + 1) / 9.0)
		bar("head", Vector3(0, 0.185 + cos(a) * 0.168, sin(a) * 0.158), Vector3(0, 0.185 + cos(e) * 0.168, sin(e) * 0.158), 0.011, crest)
	for i in 14:
		var a := TAU * i / 14.0
		p("head", ball(0.0065), c.lightened(0.35), Vector3(sin(a) * 0.162, 0.217, cos(a) * 0.167))
	for s: float in [-1.0, 1.0]:
		p("head", Kit.loft([[Vector3(0, -0.10, -0.01), 0.010, 0.018], [Vector3(0, -0.05, 0), 0.012, 0.042], [Vector3(0, 0.03, 0.005), 0.012, 0.048]], 8), c.darkened(0.12), Vector3(s * 0.140, 0.12, -0.06), Vector3(0, s * 24, 0))
	if visor:
		p("head", box(0.2, 0.026, 0.02), DARK.darkened(0.5), Vector3(0, 0.165, -0.147))
		for i in 6:
			p("head", box(0.008, 0.045, 0.012), DARK.darkened(0.4), Vector3((i - 2.5) * 0.022, 0.085, -0.134 + absf(i - 2.5) * 0.004), Vector3(-10, 0, 0))


## Schwert mit Hohlkehle, Knauf, gewickeltem Griff und Parierstange.
func sword(length: float, w: float, steel: Color, hilt: Color, glow := 0.12, node := "weapon") -> void:
	bar(node, Vector3(0, -0.15, 0), Vector3(0, 0.07, 0), 0.018, WOOD.darkened(0.4))
	for i in 7:
		p(node, Kit.loft([[Vector3(0, -0.012, 0), 0.0195, 0.0195], [Vector3(0, 0, 0), 0.0220, 0.0220], [Vector3(0, 0.012, 0), 0.0195, 0.0195]], 8), WOOD.darkened(0.55), Vector3(0, -0.125 + i * 0.028, 0), Vector3(9, 0, 0))
	p(node, ball(0.030), hilt, Vector3(0, -0.165, 0))
	p(node, Kit.loft([[Vector3(0, 0.07, 0), 0.026, 0.085], [Vector3(0, 0.082, 0), 0.031, 0.112], [Vector3(0, 0.100, 0), 0.028, 0.120], [Vector3(0, 0.108, 0), 0.020, 0.100]], 12), hilt)
	p(node, Kit.loft([[Vector3(0, 0.10, 0), 0.012, w], [Vector3(0, length * 0.35, 0), 0.0115, w * 0.94], [Vector3(0, length * 0.82, 0), 0.010, w * 0.90], [Vector3(0, length * 0.93, 0), 0.007, w * 0.55], [Vector3(0, length, 0), 0.0, 0.0]], 4), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, glow)
	p(node, Kit.loft([[Vector3(0, 0.11, 0), 0.0135, w * 0.20], [Vector3(0, length * 0.66, 0), 0.0125, w * 0.16], [Vector3(0, length * 0.72, 0), 0.006, w * 0.02]], 6), steel.darkened(0.45), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, glow * 0.5)


# ---------------------------------------------------------------------------
# Die Typen
# ---------------------------------------------------------------------------

func dress_grunt(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.5)
	var rope := Color(0.62, 0.48, 0.30)
	torso(body, 1.08, rope)
	rags(body, dark)
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		p("torso", spike(0.20, 0.055), dark, Vector3(sin(a) * 0.15, 0.45, cos(a) * 0.11), Vector3(48, rad_to_deg(a), 0))
	hood(dark)
	face(mask)
	eyes(accent)
	horns(mask)
	for i in 5:
		p("head", box(0.008, 0.035, 0.012), dark, Vector3((i - 2) * 0.019, 0.055, -0.166))
	p("head", box(0.018, 0.09, 0.012), accent, Vector3(0, 0.235, -0.158), Vector3(12, 0, 0), Vector3.ONE, 1.0)
	limbs(body, dark, dark, dark)
	for i in 3:
		for s: String in ["r", "l"]:
			p("fore_" + s, Kit.loft([[Vector3(0, -0.05, 0), 0.072, 0.072], [Vector3(0, -0.02, 0), 0.072, 0.072]]), rope, Vector3(0, -0.07 * i, 0))
	p("weapon", ball(0.10), dark)
	for i in 4:
		var x := (i - 1.5) * 0.055
		p("weapon", Kit.loft([
			[Vector3(x, 0.02, 0), 0.026, 0.026], [Vector3(x * 1.7, 0.22, 0.05), 0.024, 0.024],
			[Vector3(x * 1.9, 0.46, -0.02), 0.0, 0.0]], 7), accent, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.35)
	hand("l", dark)


func dress_archer(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.45)
	torso(dark, 0.95, accent.darkened(0.4))
	limbs(dark, dark, dark, DARK)
	# Umhang um Schultern und Rücken
	p("torso", Kit.loft([[Vector3(0, -0.42, 0.08), 0.31, 0.25], [Vector3(0, 0.0, 0.06), 0.25, 0.20], [Vector3(0, 0.40, 0.02), 0.235, 0.16], [Vector3(0, 0.52, 0), 0.10, 0.10]], 16), body)
	p("torso", box(0.16, 0.8, 0.05), dark, Vector3(0, 0.05, -0.19), Vector3(-8, 0, 0))
	hood(body, 0.24)
	p("head", ball(0.115), DARK, Vector3(0, 0.15, -0.055))
	p("head", box(0.17, 0.022, 0.02), mask, Vector3(0, 0.17, -0.165), Vector3.ZERO, Vector3.ONE, 0.5)
	eyes(accent, 0.17, -0.172, 0.045, 0.022, 0.0)
	# Köcher mit Wurfpfeilen
	bar("torso", Vector3(-0.14, 0.1, 0.24), Vector3(0.12, 0.5, 0.24), 0.05, WOOD)
	for i in 3:
		bar("torso", Vector3(0.10 + i * 0.02, 0.48, 0.22 + i * 0.03), Vector3(0.17 + i * 0.03, 0.62, 0.22 + i * 0.03), 0.012, accent, 0.4)
	hand("r", mask)
	hand("l", mask)
	p("ball", Kit.loft([[Vector3(0, -0.12, 0), 0.02, 0.02], [Vector3(0, 0.08, 0), 0.045, 0.02], [Vector3(0, 0.30, 0), 0, 0]], 6), accent, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.8)


func dress_brute(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.4)
	torso(body, 1.75, accent)
	limbs(body, body.darkened(0.15), dark, DARK, 1.5)
	gown(body.darkened(0.12), accent, 0.42, 0.27, 1.25)
	p("torso", box(0.05, 0.42, 0.04), accent, Vector3(0, 0.26, -0.225))
	p("torso", Kit.loft([[Vector3(0, 0.44, 0), 0.24, 0.18], [Vector3(0, 0.54, 0.01), 0.16, 0.14]], 14), accent)
	skull(mask, 1.12)
	p("head", box(0.30, 0.09, 0.30), accent, Vector3(0, 0.30, 0))
	p("head", box(0.32, 0.03, 0.12), dark, Vector3(0, 0.265, -0.17))
	eyes(DARK, 0.18, -0.142, 0.05, 0.02, 10)
	p("head", box(0.16, 0.03, 0.03), WOOD.darkened(0.3), Vector3(0, 0.10, -0.135))
	shoulders(accent.darkened(0.25), 0.17)
	p("weapon", ball(0.19), mask, Vector3(0, 0.05, 0))
	p("weapon", Kit.loft([[Vector3(0, -0.12, 0), 0.13, 0.13], [Vector3(0, -0.03, 0), 0.15, 0.15]], 12), IRON)
	p("hand_l", ball(0.12), mask)


func dress_shield(body: Color, accent: Color, _mask: Color) -> void:
	var steel := body.lightened(0.15)
	torso(steel, 1.3, accent)
	limbs(body, steel, body.darkened(0.3), body.darkened(0.45), 1.15)
	shoulders(accent.darkened(0.1), 0.135)
	for i in 5:
		var a := PI * (0.5 * i / 4.0 * 2.0) + PI * 0.5
		p("skirt", box(0.13, 0.26, 0.03), body, Vector3(sin(a - PI) * 0.17, -0.12, cos(a - PI) * -0.13 - 0.02), Vector3(-14, rad_to_deg(a - PI), 0))
	helmet(body.lightened(0.25), accent)
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.02, 0.16], [Vector3(0, 0.14, 0.05), 0.012, 0.13]], 8), Color(0.72, 0.18, 0.16), Vector3(0, 0.30, 0.03))
	hand("r", body)
	# Turmschild am linken Arm
	p("off", Kit.loft([[Vector3(0, -0.72, 0), 0.20, 0.03], [Vector3(0, -0.62, 0), 0.27, 0.035], [Vector3(0, 0.62, 0), 0.27, 0.035], [Vector3(0, 0.74, 0), 0.17, 0.03]], 12), accent.darkened(0.2), Vector3(0, 0, -0.10))
	p("off", Kit.loft([[Vector3(0, -0.62, 0), 0.15, 0.03], [Vector3(0, -0.55, 0), 0.215, 0.05], [Vector3(0, 0.55, 0), 0.215, 0.05], [Vector3(0, 0.64, 0), 0.13, 0.03]], 12), body.lightened(0.15), Vector3(0, 0, -0.115))
	p("off", ball(0.09), accent, Vector3(0, 0, -0.17), Vector3.ZERO, Vector3(1, 1, 0.6))
	sword(0.62, 0.03, Color(0.8, 0.84, 0.92), accent)


func dress_bomber(body: Color, accent: Color, mask: Color) -> void:
	var pants := Color(0.24, 0.26, 0.38)
	torso(Color(0.9, 0.9, 0.95), 1.0)
	p("torso", ball(0.245), Color(0.92, 0.92, 0.96), Vector3(0, 0.16, -0.05), Vector3.ZERO, Vector3(1.05, 0.95, 1.0))
	for i in 4:
		var y := 0.02 + i * 0.095
		var r := 0.255 * sqrt(maxf(0.1, 1.0 - pow((y - 0.16) / 0.25, 2.0)))
		p("torso", Kit.loft([[Vector3(0, 0, 0), r * 1.05, r], [Vector3(0, 0.038, 0), r * 1.05, r]], 16), Color(0.22, 0.36, 0.68), Vector3(0, y - 0.02, -0.05))
	limbs(body.lightened(0.1), mask, pants, body.darkened(0.3), 1.05)
	skull(mask, 1.05)
	p("head", Kit.loft([[Vector3(0, 0.20, 0), 0.145, 0.148], [Vector3(0, 0.29, 0), 0.12, 0.125], [Vector3(0, 0.33, 0), 0.03, 0.03]], 14), accent)
	p("head", spike(0.16, 0.05), accent, Vector3(0.10, 0.24, 0.10), Vector3(120, 30, 0))
	p("head", ball(0.036), DARK, Vector3(-0.052, 0.165, -0.12), Vector3.ZERO, Vector3(1, 1, 0.4))
	p("head", ball(0.018), DARK, Vector3(0.052, 0.165, -0.128))
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.02, 0.02], [Vector3(0, 0.06, 0), 0.085, 0.05], [Vector3(0, 0.09, 0), 0.06, 0.03]], 10), WOOD.darkened(0.3), Vector3(0, 0.03, -0.09))
	hand("r", mask, 0.065)
	hand("l", mask, 0.065)
	p("ball", ball(0.15), Color(0.13, 0.13, 0.17), Vector3(0, 0.15, 0))
	bar("ball", Vector3(0, 0.28, 0), Vector3(0.03, 0.38, 0), 0.02, WOOD)
	p("ball", ball(0.045), Color(1.0, 0.7, 0.2), Vector3(0.035, 0.41, 0), Vector3.ZERO, Vector3.ONE, 1.0)


func dress_assassin(body: Color, accent: Color, mask: Color) -> void:
	var suit := body.lightened(0.05)
	torso(suit, 0.85, accent.darkened(0.3))
	limbs(suit, accent.darkened(0.55), suit, DARK, 0.82)
	p("torso", Kit.loft([[Vector3(0, 0.18, 0), 0.165, 0.128], [Vector3(0, 0.40, 0), 0.19, 0.135]], 14), accent.darkened(0.35))
	hood(suit.darkened(0.3), 0.10)
	face(mask)
	eyes(DARK, 0.17, -0.166, 0.05, 0.028, 26)
	# Tiermaske: Ohren, Schnauze, rote Zeichnung
	for s: float in [-1.0, 1.0]:
		p("head", spike(0.13, 0.045), mask, Vector3(s * 0.09, 0.27, -0.06), Vector3(-10, 0, -s * 14))
		p("head", box(0.06, 0.014, 0.012), Color(0.85, 0.12, 0.16), Vector3(s * 0.072, 0.105, -0.165), Vector3(0, -s * 25, s * 20))
	p("head", spike(0.09, 0.035), mask, Vector3(0, 0.09, -0.15), Vector3(-90, 0, 0))
	hand("l", suit)
	hand("r", suit)
	sword(0.55, 0.022, Color(0.85, 0.88, 0.95), DARK, 0.2)


func dress_shaman(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.0, accent.darkened(0.35))
	limbs(body, body.lightened(0.08), body.darkened(0.3), DARK)
	gown(body, accent.darkened(0.35), 0.84, 0.36)
	p("torso", box(0.03, 0.46, 0.03), accent.darkened(0.3), Vector3(0, 0.24, -0.145))
	for s: String in ["r", "l"]:
		p("fore_" + s, Kit.loft([[Vector3(0, -0.27, 0), 0.12, 0.13], [Vector3(0, -0.02, 0), 0.065, 0.065]], 12), body.lightened(0.08))
	face(mask)
	p("head", ball(0.14), body.darkened(0.3), Vector3(0, 0.16, 0.02))
	eyes(accent, 0.16)
	# Hoher Hut
	p("head", Kit.loft([[Vector3(0, 0.22, 0), 0.24, 0.24], [Vector3(0, 0.25, 0), 0.23, 0.23], [Vector3(0, 0.27, 0), 0.15, 0.15], [Vector3(0, 0.52, 0.04), 0.075, 0.075], [Vector3(0, 0.78, 0.14), 0, 0]], 16), body.darkened(0.15))
	p("head", Kit.loft([[Vector3(0, 0.275, 0), 0.155, 0.155], [Vector3(0, 0.31, 0), 0.142, 0.142]], 16), accent.darkened(0.2))
	bar("weapon", Vector3(0, -0.9, 0), Vector3(0, 0.62, 0), 0.022, WOOD)
	for a in 3:
		bar("weapon", Vector3(0, 0.58, 0), Vector3(sin(a * TAU / 3.0) * 0.10, 0.72, cos(a * TAU / 3.0) * 0.10), 0.014, WOOD)
	p("ball", ball(0.085), accent, Vector3(0, 0.76, 0), Vector3.ZERO, Vector3.ONE, 0.95)
	hand("r", mask)
	hand("l", mask)


func dress_charger(body: Color, accent: Color, _mask: Color) -> void:
	var fur := body.lightened(0.08)
	torso(body, 1.95, DARK)
	p("torso", ball(0.24), body.darkened(0.12), Vector3(0, 0.44, 0.12), Vector3.ZERO, Vector3(1.4, 0.9, 1.0))
	limbs(body, fur, body.darkened(0.3), DARK, 1.65)
	rags(body.darkened(0.4), DARK, 7, 0.26, 1.7)
	# Stierkopf, sitzt tief zwischen den Schultern
	p("head", ball(0.18), fur, Vector3(0, 0.12, -0.12), Vector3.ZERO, Vector3(1.0, 1.0, 1.1))
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.125, 0.11], [Vector3(0, 0.18, 0), 0.10, 0.085], [Vector3(0, 0.22, 0), 0.05, 0.05]], 12), body.lightened(0.32), Vector3(0, 0.08, -0.22), Vector3(-100, 0, 0))
	for s: float in [-1.0, 1.0]:
		p("head", ball(0.018), DARK, Vector3(s * 0.045, 0.08, -0.43))
		p("head", ball(0.03), Color(1.0, 0.25, 0.12), Vector3(s * 0.085, 0.19, -0.27), Vector3.ZERO, Vector3(1, 0.7, 0.6), 1.0)
		bar("head", Vector3(s * 0.13, 0.22, -0.10), Vector3(s * 0.34, 0.26, -0.14), 0.055, accent, 0.0, 0.042)
		bar("head", Vector3(s * 0.34, 0.26, -0.14), Vector3(s * 0.42, 0.52, -0.30), 0.042, accent, 0.0, 0.002)
		p("head", spike(0.14, 0.04), body, Vector3(s * 0.16, 0.14, -0.05), Vector3(0, 0, -s * 100))
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.03, 0.008], [Vector3(0, 0.03, 0), 0.03, 0.008]], 8), accent, Vector3(0, 0.005, -0.42))
	hand("r", fur, 0.11)
	hand("l", fur, 0.11)


func dress_lancer(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.05, accent.darkened(0.3))
	limbs(body, accent.darkened(0.45), body.darkened(0.25), DARK)
	rags(body, body.darkened(0.3), 8, 0.34)
	p("arm_l", ball(0.15, 0.8), accent.darkened(0.3), Vector3(0, 0.03, 0))
	p("arm_r", ball(0.12, 0.8), accent.darkened(0.3), Vector3(0, 0.03, 0))
	face(mask)
	helmet(accent.darkened(0.25), accent, false)
	eyes(Color(1.0, 0.35, 0.3), 0.15, -0.172)
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.018, 0.13], [Vector3(0, 0.13, 0.08), 0.01, 0.12]], 8), Color(0.88, 0.25, 0.25), Vector3(0, 0.31, 0.05))
	bar("weapon", Vector3(0, -0.95, 0), Vector3(0, 0.95, 0), 0.020, WOOD)
	p("weapon", Kit.loft([[Vector3(0, 0, 0), 0.02, 0.02], [Vector3(0, 0.07, 0), 0.016, 0.075], [Vector3(0, 0.34, 0), 0, 0]], 4), accent, Vector3(0, 0.93, 0), Vector3.ZERO, Vector3.ONE, 0.25)
	hand("r", body)
	hand("l", body)


func dress_duelist(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.05, accent)
	limbs(body, accent.darkened(0.35), body.darkened(0.3), DARK, 0.95)
	gown(body, accent, 0.40, 0.25)
	p("torso", box(0.03, 0.44, 0.03), accent, Vector3(0, 0.26, -0.15))
	shoulders(accent, 0.115)
	helmet(mask, accent)
	eyes(accent, 0.165, -0.155, 0.045, 0.016, 0)
	for i in 4:
		p("head", spike(0.30 - i * 0.03, 0.05), Color(0.88, 0.15, 0.2), Vector3(0, 0.32 - i * 0.035, 0.03 + i * 0.05), Vector3(50 + i * 22, 0, 0))
	hand("r", mask)
	hand("l", mask)
	bar("weapon", Vector3(0, -0.12, 0), Vector3(0, 0.05, 0), 0.018, DARK)
	p("weapon", Kit.loft([[Vector3(0, 0, 0), 0.03, 0.03], [Vector3(0, 0.04, 0), 0.10, 0.10], [Vector3(0, 0.06, 0), 0.09, 0.09]], 12), accent, Vector3(0, 0.04, 0))
	p("weapon", Kit.loft([[Vector3(0, 0.08, 0), 0.012, 0.016], [Vector3(0, 0.95, 0), 0.008, 0.012], [Vector3(0, 1.15, 0), 0, 0]], 6), Color(0.92, 0.95, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.25)


func dress_banner(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.1, accent)
	limbs(body, body.darkened(0.2), body.darkened(0.3), DARK)
	gown(body, accent, 0.5, 0.27)
	shoulders(accent.darkened(0.15), 0.12)
	skull(mask)
	p("head", Kit.loft([[Vector3(0, 0.20, 0), 0.20, 0.20], [Vector3(0, 0.23, 0), 0.19, 0.19], [Vector3(0, 0.33, 0), 0.12, 0.12], [Vector3(0, 0.36, 0), 0.02, 0.02]], 14), body.lightened(0.12))
	eyes(accent, 0.16, -0.125, 0.05, 0.02, 0)
	hand("r", mask)
	hand("l", mask)
	bar("weapon", Vector3(0, -1.0, 0), Vector3(0, 2.05, 0), 0.026, Color(0.5, 0.36, 0.22))
	bar("weapon", Vector3(0, 1.98, 0.05), Vector3(0, 1.12, 0.05), 0.012, accent)
	p("weapon", ball(0.06), accent, Vector3(0, 2.07, 0))
	p("weapon", spike(0.18, 0.04), accent, Vector3(0, 2.10, 0))


func dress_hooker(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.2, WOOD)
	limbs(body, body.lightened(0.1), body.darkened(0.35), DARK, 1.15)
	gown(body, body.darkened(0.3), 0.46, 0.27, 1.1)
	for i in 9:
		var k := i / 8.0
		p("torso", Kit.loft([[Vector3(0, -0.012, 0), 0.035, 0.02], [Vector3(0, 0.012, 0), 0.035, 0.02]], 8), accent, Vector3(lerpf(-0.2, 0.2, k), lerpf(0.44, 0.04, k), -0.165 - 0.03 * sin(k * PI)), Vector3(90, 0, 45))
	skull(mask, 1.02)
	# Südwester
	p("head", Kit.loft([[Vector3(0, 0.17, 0.10), 0.21, 0.26], [Vector3(0, 0.21, 0.05), 0.19, 0.21], [Vector3(0, 0.30, 0.01), 0.14, 0.14], [Vector3(0, 0.35, 0), 0.03, 0.03]], 16), body.lightened(0.25))
	eyes(Color(1.0, 0.6, 0.3), 0.16, -0.125, 0.05, 0.02, 0)
	hand("r", mask, 0.07)
	hand("l", mask, 0.07)
	for i in 7:
		p("ball", Kit.loft([[Vector3(0, -0.03, 0), 0.02, 0.012], [Vector3(0, 0.03, 0), 0.02, 0.012]], 6), accent.darkened(0.15), Vector3(0, 0.05 + i * 0.075, 0), Vector3(0, 90 * (i % 2), 0))
	for i in 7:
		var a := -PI * 0.5 + i * 0.62
		var b := a + 0.62
		bar("ball", Vector3(cos(a) * 0.10, 0.72 + sin(a) * 0.10, 0), Vector3(cos(b) * 0.10, 0.72 + sin(b) * 0.10, 0), 0.026, accent, 0.15, 0.026 if i < 6 else 0.003)


func dress_student(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 0.9, accent.darkened(0.3))
	limbs(body, accent.darkened(0.4), body.darkened(0.2), DARK, 0.85)
	bar("torso", Vector3(-0.17, 0.42, -0.10), Vector3(0.12, 0.04, -0.125), 0.02, accent.darkened(0.25))
	skull(mask, 0.98)
	hood(body.darkened(0.4), 0.30)
	p("head", ball(0.118), mask, Vector3(0, 0.145, -0.045))
	p("head", Kit.loft([[Vector3(0, 0.205, -0.03), 0.142, 0.135], [Vector3(0, 0.245, -0.03), 0.142, 0.135]], 14), accent)
	p("head", box(0.09, 0.035, 0.015), IRON.lightened(0.3), Vector3(0, 0.225, -0.165))
	eyes(DARK, 0.155, -0.155, 0.045, 0.018, 0)
	hand("r", mask)
	hand("l", mask)
	for i in 3:
		p("ball", Kit.loft([[Vector3(0, 0, 0), 0.008, 0.008], [Vector3(0, 0.09, 0), 0.006, 0.028], [Vector3(0, 0.27, 0), 0, 0]], 4), Color(0.85, 0.9, 0.95), Vector3.ZERO, Vector3((i - 1) * 30.0, 0, 0), Vector3.ONE, 0.2)


func dress_warlock(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.0, accent.darkened(0.3))
	for i in 11:
		var a := TAU * i / 11.0
		p("skirt", Kit.loft([[Vector3(0, -0.78 - 0.12 * (i % 3), 0.13), 0.012, 0.012], [Vector3(0, -0.42, 0.14), 0.09, 0.03], [Vector3(0, 0.03, 0), 0.055, 0.03]], 8), body.darkened(0.2) if i % 2 else body, Vector3(sin(a) * 0.12, 0, cos(a) * 0.10), Vector3(0, rad_to_deg(a), 0))
	for s: String in ["r", "l"]:
		p("arm_" + s, Kit.limb(0.29, 0.085, 0.075), body)
		p("fore_" + s, Kit.loft([[Vector3(0, -0.30, 0.03), 0.13, 0.17], [Vector3(0, -0.02, 0), 0.07, 0.07]], 12), body.lightened(0.08))
		p("hand_" + s, ball(0.05), mask)
	hood(body.darkened(0.1), 0.18)
	p("head", Kit.loft([[Vector3(0, 0.30, 0.05), 0.09, 0.09], [Vector3(0, 0.62, 0.12), 0, 0]], 10), body.darkened(0.1))
	p("head", ball(0.13), Color(0.03, 0.01, 0.06), Vector3(0, 0.15, -0.055))
	eyes(accent, 0.165, -0.175, 0.045, 0.026, 18)
	for i in 3:
		var a := i * TAU / 3.0
		p("orbit", Kit.loft([[Vector3(0, -0.15, 0), 0, 0], [Vector3(0, 0, 0), 0.075, 0.075], [Vector3(0, 0.15, 0), 0, 0]], 5), accent, Vector3(cos(a) * 0.72, 0.05, sin(a) * 0.72), Vector3.ZERO, Vector3.ONE, 0.6)


func dress_spinner(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.3)
	torso(body, 1.1, dark)
	for y: float in [0.16, 0.34]:
		p("torso", Kit.loft([[Vector3(0, 0, 0), 0.235, 0.18], [Vector3(0, 0.03, 0), 0.24, 0.182]], 14), dark, Vector3(0, y, 0))
	bar("hips", Vector3(0, 0, 0), Vector3(0, -0.84, 0), 0.075, dark)
	p("hips", Kit.loft([[Vector3(0, -0.90, 0), 0.30, 0.30], [Vector3(0, -0.83, 0), 0.28, 0.28]], 16), body.darkened(0.45))
	skull(mask, 1.02)
	p("head", box(0.26, 0.03, 0.02), dark, Vector3(0, 0.235, -0.125))
	p("head", box(0.13, 0.03, 0.02), Color(0.82, 0.12, 0.12), Vector3(0, 0.15, -0.13), Vector3.ZERO, Vector3.ONE, 0.6)
	for s: String in ["r", "l"]:
		p("arm_" + s, ball(0.09), dark)
		p("arm_" + s, Kit.limb(0.29, 0.05, 0.045), dark)
		p("fore_" + s, Kit.loft([[Vector3(0, -0.92, 0), 0, 0], [Vector3(0, -0.6, 0), 0.012, 0.075], [Vector3(0, -0.06, 0), 0.014, 0.085], [Vector3(0, 0, 0), 0.03, 0.03]], 4), accent, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.15)
	# Zweites Armpaar, fest am Rumpf
	for s: float in [-1.0, 1.0]:
		bar("orbit", Vector3(0, 0.08, 0), Vector3(0, 0.08, s * 0.36), 0.045, dark)
		p("orbit", Kit.loft([[Vector3(0, 0, 0), 0.014, 0.085], [Vector3(0, 0.5, 0), 0.012, 0.075], [Vector3(0, 0.86, 0), 0, 0]], 4), accent, Vector3(0, 0.08, s * 0.34), Vector3(s * 90, 0, 0), Vector3.ONE, 0.15)


func dress_juggernaut(body: Color, accent: Color, mask: Color) -> void:
	var rope := Color(0.7, 0.6, 0.4)
	torso(body, 1.95, rope)
	p("torso", Kit.loft([[Vector3(0, 0.0, -0.05), 0.13, 0.17], [Vector3(0, 0.36, -0.05), 0.16, 0.20], [Vector3(0, 0.47, -0.02), 0.10, 0.15]], 12), mask.darkened(0.12), Vector3(0, 0, -0.01))
	limbs(mask.darkened(0.05), mask.darkened(0.12), body.darkened(0.3), DARK, 1.8)
	bar("torso", Vector3(-0.36, 0.44, -0.16), Vector3(0.28, 0.04, -0.24), 0.035, rope)
	shoulders(body, 0.20)
	skull(mask, 1.12)
	p("head", Kit.loft([[Vector3(0, 0.0, 0), 0.03, 0.03], [Vector3(0, 0.09, 0), 0.13, 0.07], [Vector3(0, 0.15, 0), 0.12, 0.05]], 12), Color(0.35, 0.3, 0.28), Vector3(0, -0.02, -0.10))
	p("head", Kit.loft([[Vector3(0, 0.23, 0), 0.155, 0.16], [Vector3(0, 0.29, 0), 0.15, 0.155], [Vector3(0, 0.36, 0), 0.05, 0.05]], 14), body.lightened(0.25))
	eyes(accent, 0.18, -0.14, 0.055, 0.024, 14)
	hand("r", mask, 0.13)
	hand("l", mask, 0.13)
	anchor("weapon", accent)


func anchor(node: String, c: Color, k := 1.0) -> void:
	bar(node, Vector3(0, -0.28, 0) * k, Vector3(0, 1.05, 0) * k, 0.045 * k, c)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		bar(node, Vector3(0, -0.38 + sin(a) * 0.09, cos(a) * 0.09) * k, Vector3(0, -0.38 + sin(b) * 0.09, cos(b) * 0.09) * k, 0.024 * k, c)
	bar(node, Vector3(0, 0.05, -0.2) * k, Vector3(0, 0.05, 0.2) * k, 0.032 * k, c)
	for s: float in [-1.0, 1.0]:
		bar(node, Vector3(0, 1.04, 0) * k, Vector3(0, 0.92, s * 0.26) * k, 0.045 * k, c)
		bar(node, Vector3(0, 0.92, s * 0.26) * k, Vector3(0, 0.70, s * 0.42) * k, 0.045 * k, c, 0.0, 0.03 * k)
		p(node, spike(0.24 * k, 0.09 * k), c, Vector3(0, 0.66, s * 0.38) * k, Vector3(s * 28, 0, 0), Vector3(0.45, 1, 1))


func dress_ghost(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 1.0, accent.darkened(0.2))
	gown(body, accent.darkened(0.2), 0.62, 0.24)
	for s: String in ["r", "l"]:
		p("arm_" + s, Kit.limb(0.29, 0.08, 0.06), body)
		p("fore_" + s, Kit.limb(0.27, 0.062, 0.05), accent.darkened(0.35))
		p("hand_" + s, ball(0.05), mask)
	shoulders(accent.darkened(0.15), 0.11)
	bar("torso", Vector3(-0.17, 0.42, -0.12), Vector3(0.14, 0.05, -0.14), 0.02, accent)
	hood(body.darkened(0.2), 0.1)
	face(mask)
	eyes(accent)
	for q: Array in [[Vector3(-0.01, 0.29, -0.15), Vector3(0.02, 0.22, -0.178)], [Vector3(0.02, 0.22, -0.178), Vector3(-0.03, 0.12, -0.182)], [Vector3(-0.03, 0.12, -0.182), Vector3(0.0, 0.02, -0.16)]]:
		bar("head", q[0], q[1], 0.007, DARK)
	sword(1.0, 0.032, accent, body, 0.5)


func dress_glitch(body: Color, accent: Color, mask: Color) -> void:
	var pink := Color(1.0, 0.2, 0.5)
	for q: Array in [["hips", 0.30, 0.10, 0.20, 0.0], ["torso", 0.34, 0.13, 0.22, 0.10], ["torso", 0.40, 0.13, 0.24, 0.25], ["torso", 0.44, 0.13, 0.24, 0.40], ["head", 0.24, 0.10, 0.22, 0.08], ["head", 0.26, 0.12, 0.24, 0.21]]:
		var x := sin(q[4] * 40.0) * 0.03
		p(q[0], box(q[1], q[2], q[3]), mask if q[0] == "head" else body, Vector3(x, q[4], 0))
		p(q[0], box(0.03, q[2], q[3] * 0.9), accent, Vector3(x - q[1] * 0.5 - 0.02, q[4], 0), Vector3.ZERO, Vector3.ONE, 0.7)
		p(q[0], box(0.03, q[2], q[3] * 0.9), pink, Vector3(x + q[1] * 0.5 + 0.02, q[4], 0), Vector3.ZERO, Vector3.ONE, 0.7)
	p("head", box(0.05, 0.05, 0.03), accent, Vector3(0.05, 0.20, -0.13), Vector3.ZERO, Vector3.ONE, 1.0)
	p("head", box(0.05, 0.05, 0.03), accent, Vector3(-0.05, 0.20, -0.13), Vector3.ZERO, Vector3.ONE, 1.0)
	for s: String in ["r", "l"]:
		for i in 2:
			p("arm_" + s, box(0.11, 0.12, 0.12), body.lightened(0.1), Vector3(0.015 * (i * 2 - 1), -0.05 - i * 0.145, 0))
			p("fore_" + s, box(0.10, 0.11, 0.11), body.lightened(0.05), Vector3(-0.015 * (i * 2 - 1), -0.05 - i * 0.14, 0))
			p("leg_" + s, box(0.14, 0.18, 0.15), body, Vector3(0.012 * (i * 2 - 1), -0.10 - i * 0.21, 0))
			p("shin_" + s, box(0.12, 0.18, 0.14), body.darkened(0.15), Vector3(-0.012 * (i * 2 - 1), -0.10 - i * 0.21, 0))
	for i in 3:
		p("weapon", box(0.09 - i * 0.015, 0.12, 0.09 - i * 0.015), accent if i == 2 else body.lightened(0.15), Vector3(0.02 * (i % 2), 0.06 + i * 0.16, 0), Vector3.ZERO, Vector3.ONE, 0.8 if i == 2 else 0.1)


func dress_thief(body: Color, accent: Color, mask: Color) -> void:
	torso(body, 0.88, WOOD)
	limbs(body, body.darkened(0.15), body.darkened(0.3), DARK, 0.85)
	hood(body.lightened(0.1), 0.22)
	p("head", ball(0.115), mask, Vector3(0, 0.14, -0.055))
	p("head", Kit.loft([[Vector3(0, 0.03, -0.05), 0.115, 0.125], [Vector3(0, 0.10, -0.05), 0.128, 0.132]], 14), accent.darkened(0.35))
	eyes(DARK, 0.16, -0.158, 0.042, 0.018, 0)
	hand("r", mask)
	hand("l", mask)
	sword(0.42, 0.022, Color(0.85, 0.9, 0.95), WOOD, 0.15)
	p("sack", ball(0.24, 1.1), Color(0.52, 0.40, 0.24))
	p("sack", ball(0.10), accent, Vector3(0, 0.02, 0.19), Vector3.ZERO, Vector3.ONE, 0.9)
	bar("sack", Vector3(0, 0.22, 0), Vector3(0.12, 0.30, -0.18), 0.02, WOOD)


func dress_knight(body: Color, accent: Color, mask: Color) -> void:
	var plate := body.lightened(0.10)
	var edge := mask.darkened(0.25)
	torso(plate, 1.55, edge)
	p("torso", Kit.loft([[Vector3(0, 0.18, -0.02), 0.26, 0.20], [Vector3(0, 0.40, -0.02), 0.33, 0.22], [Vector3(0, 0.47, 0), 0.22, 0.17]], 12), body.lightened(0.18))
	limbs(plate, edge.darkened(0.2), plate, body, 1.4)
	for s: String in ["r", "l"]:
		p("shin_" + s, ball(0.10), edge, Vector3(0, 0.0, -0.05))
		p("arm_" + s, ball(0.21, 0.8), edge, Vector3(0, 0.05, 0))
		p("arm_" + s, spike(0.30, 0.06), mask.darkened(0.1), Vector3(0.05 if s == "r" else -0.05, 0.12, 0), Vector3(0, 0, -30 if s == "r" else 30))
	for q: Array in [[Vector3(-0.08, 0.44, -0.225), Vector3(0.03, 0.32, -0.245)], [Vector3(0.03, 0.32, -0.245), Vector3(-0.05, 0.20, -0.235)], [Vector3(-0.05, 0.20, -0.235), Vector3(0.04, 0.04, -0.20)]]:
		bar("torso", q[0], q[1], 0.014, accent, 1.0)
	for i in 6:
		var a := TAU * i / 6.0
		p("skirt", box(0.18, 0.30, 0.03), plate, Vector3(sin(a) * 0.23, -0.12, cos(a) * 0.19), Vector3(-12, rad_to_deg(a), 0))
	p("head", Kit.loft([[Vector3(0, 0.0, 0), 0.115, 0.12], [Vector3(0, 0.13, 0), 0.155, 0.16], [Vector3(0, 0.30, 0), 0.14, 0.15], [Vector3(0, 0.37, 0.02), 0.04, 0.05]], 8), edge)
	p("head", box(0.22, 0.04, 0.03), Color(0.02, 0, 0.05), Vector3(0, 0.175, -0.145))
	eyes(accent, 0.176, -0.162, 0.05, 0.02, 0)
	horns(mask.darkened(0.1), 0.36, 40, Vector3(0.11, 0.24, 0.0), 0.045)
	hand("r", edge, 0.09)
	hand("l", edge, 0.09)
	bar("weapon", Vector3(0, -0.25, 0), Vector3(0, 0.08, 0), 0.028, DARK)
	bar("weapon", Vector3(0, 0.09, -0.2), Vector3(0, 0.09, 0.2), 0.035, edge)
	p("weapon", Kit.loft([[Vector3(0, 0.1, 0), 0.02, 0.09], [Vector3(0, 1.15, 0), 0.016, 0.065], [Vector3(0, 1.42, 0), 0, 0]], 4), body.lightened(0.25))
	p("weapon", box(0.045, 1.0, 0.025), accent, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, 0.9)
	p("off", Kit.loft([[Vector3(0, -0.72, 0), 0.02, 0.02], [Vector3(0, -0.46, 0), 0.25, 0.04], [Vector3(0, 0.50, 0), 0.28, 0.045], [Vector3(0, 0.56, 0), 0.24, 0.03]], 10), edge.darkened(0.25), Vector3(0, 0, -0.14))
	p("off", box(0.03, 1.0, 0.03), accent, Vector3(0, -0.02, -0.19), Vector3.ZERO, Vector3.ONE, 0.8)
	p("off", ball(0.07), accent, Vector3(0, 0.08, -0.19), Vector3.ZERO, Vector3.ONE, 0.8)


func dress_golem(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.2)
	var rock := func(joint: String, at: Vector3, size: Vector3, c: Color, turn: float) -> void:
		p(joint, Kit.loft([[Vector3(0, -0.5, 0), 0.34, 0.34], [Vector3(0.03, -0.2, 0), 0.52, 0.48], [Vector3(-0.02, 0.2, 0.02), 0.50, 0.52], [Vector3(0, 0.5, 0), 0.30, 0.32]], 7), c, at, Vector3(0, turn, turn * 0.15), size)
	rock.call("torso", Vector3(0, 0.30, 0), Vector3(0.92, 0.50, 0.66), body, 12)
	rock.call("torso", Vector3(0.02, 0.0, 0), Vector3(0.62, 0.34, 0.50), dark, 40)
	rock.call("torso", Vector3(-0.22, 0.50, 0.08), Vector3(0.42, 0.26, 0.42), body.lightened(0.08), 70)
	rock.call("torso", Vector3(0.24, 0.48, 0.08), Vector3(0.40, 0.24, 0.40), dark, 100)
	for q: Array in [[Vector3(-0.2, 0.42, -0.32), Vector3(-0.06, 0.28, -0.35)], [Vector3(-0.06, 0.28, -0.35), Vector3(-0.14, 0.12, -0.31)], [Vector3(0.2, 0.44, -0.31), Vector3(0.1, 0.30, -0.35)], [Vector3(0.1, 0.30, -0.35), Vector3(0.2, 0.16, -0.30)]]:
		bar("torso", q[0], q[1], 0.018, accent, 1.0)
	for s: String in ["r", "l"]:
		rock.call("arm_" + s, Vector3(0, -0.10, 0), Vector3(0.32, 0.38, 0.32), body, 20)
		rock.call("fore_" + s, Vector3(0, -0.15, 0), Vector3(0.28, 0.36, 0.28), dark, 50)
		rock.call("hand_" + s, Vector3(0, 0, 0), Vector3(0.40, 0.38, 0.40), body.lightened(0.05), 80)
		rock.call("leg_" + s, Vector3(0, -0.20, 0), Vector3(0.34, 0.46, 0.36), dark, 30)
		rock.call("shin_" + s, Vector3(0, -0.26, 0), Vector3(0.36, 0.48, 0.42), body, 10)
	p("head", ball(0.13), mask, Vector3(0, 0.12, -0.14))
	eyes(accent, 0.13, -0.255, 0.045, 0.026, 12)
	p("head", ball(0.15), dark, Vector3(0, 0.15, -0.06))


# ---------------------------------------------------------------------------
# Bewegung
# ---------------------------------------------------------------------------

func rest() -> Dictionary:
	var b := sin(_t * 2.6)
	var out := {"hips_at": Vector3(0, -0.05 + b * 0.010, 0), "torso": Vector3(-6 + b * 1.5, -10, 0), "head": Vector3(4, 10, 0), "hips": Vector3(0, -8, 0),
		"arm_r": Vector3(12, 0, 16 + b * 2.0), "fore_r": Vector3(32, 0, 0), "arm_l": Vector3(10, 0, -14 - b * 2.0), "fore_l": Vector3(30, 0, 0),
		"leg_l": Vector3(18, 6, -6), "shin_l": Vector3(-24, 0, 0), "leg_r": Vector3(-8, -10, 7), "shin_r": Vector3(-18, 0, 0), "blade": Vector3(0.2, -0.6, -0.75)}
	match stance:
		"stoop":
			out.torso = Vector3(-24 + b * 1.5, -8, 0)
			out.head = Vector3(22, 8, 0)
			out.arm_r = Vector3(26, 0, 22 + b * 3.0)
			out.fore_r = Vector3(42, 0, 0)
			out.leg_l = Vector3(28, 0, -8)
			out.shin_l = Vector3(-38, 0, 0)
			out.hips_at = Vector3(0, -0.08 + b * 0.012, 0)
		"wide":
			out.arm_r = Vector3(16, 0, 32 + b * 2.0)
			out.arm_l = Vector3(16, 0, -32 - b * 2.0)
			out.fore_r = Vector3(48, 0, 0)
			out.fore_l = Vector3(48, 0, 0)
			out.leg_l = Vector3(14, 0, -12)
			out.leg_r = Vector3(-4, 0, 12)
			out.blade = Vector3(0.4, 0.75, 0.5) if style == "smash" else out.blade
		"guard":
			out.arm_l = Vector3(56, 12, 0)
			out.fore_l = Vector3(42, 0, 0)
			out.torso = Vector3(-8, 14, 0)
			out.head = Vector3(4, -14, 0)
			out.arm_r = Vector3(-14, 0, 30)
			out.blade = Vector3(0.45, 0.5, -0.5)
		"staff":
			out.arm_r = Vector3(58, 10, 8)
			out.fore_r = Vector3(44, 0, 0)
			out.blade = Vector3(0.02, 1, -0.08)
		"spear":
			out.arm_r = Vector3(18, 0, 22)
			out.fore_r = Vector3(64, 0, 0)
			out.arm_l = Vector3(48, 26, 0)
			out.fore_l = Vector3(48, 0, 0)
			out.blade = Vector3(-0.1, 0.12, -1)
		"blade_up":
			out.arm_r = Vector3(48, 10, 6)
			out.fore_r = Vector3(76, 0, 0)
			out.arm_l = Vector3(-22, 0, -22)
			out.blade = Vector3(0.05, 0.95, -0.3)
		"doll":
			out.arm_r = Vector3(16 + b * 6.0, 0, 28)
			out.arm_l = Vector3(16 - b * 6.0, 0, -28)
			out.hips_at = Vector3(0, b * 0.02, 0)
		"float":
			out.hips_at = Vector3(0, 0.10 + b * 0.05, 0)
			out.arm_r = Vector3(28, 0, 26 + b * 4.0)
			out.arm_l = Vector3(28, 0, -26 - b * 4.0)
	return out


func _move(k: float) -> Dictionary:
	var m: Array = MOVES[style]
	var base := rest() if style in ["cast", "pole", "spin"] else {}
	var out := {}
	for n: String in pose:
		var a: Vector3 = m[0].get(n, base.get(n, Vector3.ZERO))
		out[n] = a.lerp(m[1].get(n, a), k)
	if not m[0].has("blade"):
		out.blade = arm_line(out, 0.35 * (1.0 - k))
	return out


func _run(v: Vector3, delta: float) -> Dictionary:
	var speed := Vector2(v.x, v.z).length()
	var dir := -1.0 if v.z > speed * 0.4 else 1.0
	phase += delta * (3.4 + speed * 1.5 / maxf(u, 0.6)) * dir
	var out := Rig.run_pose(phase, clampf(speed / 3.6, 0.3, 0.95))
	var base := rest()
	out.hips.y += rad_to_deg(atan2(-v.x * dir, -v.z * dir)) * 0.6
	out.torso.x = out.torso.x * dir + base.torso.x * 0.7
	out.head.x = -out.torso.x * 0.7
	for n: String in ["arm_r", "fore_r", "blade"]:
		out[n] = base[n]
	out.arm_r.x -= sin(phase) * 18.0
	if stance == "guard":
		out.arm_l = base.arm_l
		out.fore_l = base.fore_l
	if stance == "doll":
		out = base
		out.hips_at = Vector3(0, absf(sin(phase)) * 0.10, 0)
		out.torso = Vector3(-10, 0, sin(phase) * 7.0)
	elif stance == "float":
		base.torso = Vector3(-22 * dir, 0, 0)
		base.head = Vector3(14 * dir, 0, 0)
		out = base
	return out


func look(delta: float) -> void:
	var e = foe
	var a = e.AI
	_t += delta
	var v := pace(e)
	stand(e, delta, 26.0 if e.ai == a.ATTACK else 12.0)
	var big := 1.15 if e.elite else 1.0
	var spawn: float = clampf(e._spawn_t / e.SPAWN_TIME, 0.0, 1.0)
	scale = Vector3.ONE * big * maxf(0.05, 1.0 - pow(1.0 - spawn, 3.0))
	var glow := 1.0
	if e._flash > 0.0 and not Settings.reduce_flashes:
		flash = maxf(flash, e._flash * 9.0)
	var dead: bool = e.ai == a.DEAD
	if _own(delta, v):
		pass
	elif dead:
		glow = 0.0
		blend({"hips": Vector3(84, 0, 0), "hips_at": Vector3(0, -0.68, 0), "torso": Vector3(10, 0, 0), "head": Vector3(10, 26, 0), "arm_r": Vector3(30, 0, 75),
			"arm_l": Vector3(20, 0, -70), "leg_r": Vector3(10, 0, 12), "leg_l": Vector3(24, 0, -10), "shin_l": Vector3(-30, 0, 0), "blade": Vector3(0.8, 0.3, 0.3)}, 10.0, delta)
	elif e.stunned > 0.0 or e.guard_broken > 0.0 and e.ai != a.ATTACK:
		glow = 0.25
		blend({"torso": Vector3(-30, sin(_t * 6.0) * 10.0, sin(_t * 7.0) * 8.0), "head": Vector3(-24, 0, sin(_t * 7.0 + 1.0) * 14.0),
			"arm_r": Vector3(26, 0, 8), "arm_l": Vector3(26, 0, -8), "hips_at": Vector3(0, -0.24, 0), "leg_l": Vector3(52, 0, -10),
			"shin_l": Vector3(-74, 0, 0), "leg_r": Vector3(-4, 0, 10), "shin_r": Vector3(-58, 0, 0), "blade": Vector3(0.1, -1, -0.2)}, 12.0, delta)
	elif e.ai == a.HURT:
		blend({"torso": Vector3(26, 22, 0), "head": Vector3(24, 10, 0), "arm_r": Vector3(40, 0, 60), "arm_l": Vector3(50, 0, -60),
			"fore_r": Vector3(30, 0, 0), "fore_l": Vector3(30, 0, 0), "leg_l": Vector3(30, 0, -8), "shin_l": Vector3(-34, 0, 0),
			"leg_r": Vector3(-14, 0, 8), "shin_r": Vector3(-28, 0, 0), "hips_at": Vector3(0, -0.08, 0)}, 30.0, delta)
	elif e.ai == a.WINDUP:
		var k: float = clampf(e._t / maxf(float(e.data.get("windup", 0.5)), 0.01), 0.0, 1.0)
		glow = 1.0 + 2.5 * k
		var q := _move(0.0)
		q.torso += Vector3(0, sin(_t * 55.0) * 1.6 * k, 0)
		blend(q, 11.0, delta)
		_k = 0.0
	elif e.ai == a.ATTACK:
		glow = 3.0
		_strike(delta, v)
	elif e.ai == a.RECOVER:
		blend(_move(1.0) if e._t < 0.28 and style not in ["rush", "spin"] else rest(), 10.0, delta)
	elif not e._floor() and not e.hovering and stance != "float":
		var up := clampf(v.y / 9.0, -1.0, 1.0)
		var q := rest()
		q.leg_l = Vector3(48 + up * 14.0, 0, -3)
		q.shin_l = Vector3(-70, 0, 0)
		q.leg_r = Vector3(-8, 0, 3)
		q.shin_r = Vector3(-38, 0, 0)
		blend(q, 13.0, delta)
	elif Vector2(v.x, v.z).length() > 0.4:
		blend(_run(v, delta), 16.0, delta)
	else:
		blend(rest(), 9.0, delta)
	_extras(delta, v)
	mat.set_shader_parameter("glow", glow)
	if e.elite:
		aura(Color(1.0, 0.75, 0.25), 0.8 if not dead else 0.0, Vector3(float(e.data.size.x) * 0.019 + 0.3, float(e.data.size.y) * 0.0145, float(e.data.size.x) * 0.019 + 0.3))
	tick_flash(delta)
	if dead:
		if e._death_t > 0.25 and not _gone:
			_gone = true
			Smoke.puff(View, position + Vector3.UP * 0.5 * u)
		var left: float = clampf(1.0 - (e._death_t - 0.15) / 0.4, 0.02, 1.0)
		scale = Vector3.ONE * big * left


## Eigene Bewegung statt der Posen (Tiere, Dinge). true = erledigt.
func _own(_delta: float, _v: Vector3) -> bool:
	return false


func _strike(delta: float, v: Vector3) -> void:
	var e = foe
	var active := maxf(float(e.data.get("active", 0.15)), 0.05)
	match style:
		"rush":
			phase += delta * 17.0
			var q := Rig.run_pose(phase, 1.0)
			for n: String in ["torso", "head", "arm_r", "arm_l", "fore_r", "fore_l"]:
				q[n] = MOVES.rush[1][n]
			blend(q, 18.0, delta)
			return
		"spin":
			_spin += delta * 1500.0
			var q := _move(1.0)
			q.hips = Vector3(0, fmod(_spin, 360.0), 0)
			take(q)
			trail.add(j.arm_r.global_position, j.fore_r.global_transform * Vector3(0, -0.9 * u, 0))
			return
		"cast", "throw":
			blend(_move(1.0), 22.0, delta)
			return
	var k := 1.0 - pow(1.0 - clampf(e._t / active, 0.0, 1.0), 2.0)
	if _k < 1.0:
		if _k == 0.0:
			trail.cut()
		for i in range(1, 6):
			take(_move(lerpf(_k, k, i / 5.0)))
			trail.add(low.global_position, tip.global_position, delta * (1.0 - i / 5.0))
		_k = k
		trail.bite(0.3 * u, Basis(Vector3.UP, yaw) * Vector3(0, 0.5, -2.2))
	else:
		blend(_move(1.0), 18.0, delta)


func _extras(delta: float, v: Vector3) -> void:
	var e = foe
	var a = e.AI
	var speed := Vector2(v.x, v.z).length()
	j.skirt.rotation_degrees.x = lerpf(j.skirt.rotation_degrees.x, clampf(-v.z * 3.0, -18, 24), 1.0 - exp(-9.0 * delta))
	match String(e.type_key):
		"archer", "student", "bomber":
			j.ball.visible = e.ai == a.WINDUP or (e.type_key == "bomber" and e.ai != a.RECOVER)
		"thief":
			j.sack.visible = e._carry > 0.0
			j.weapon.visible = e._carry <= 0.0
		"hooker":
			j.ball.visible = e.ai != a.ATTACK and not (e.ai == a.RECOVER and e._t < 0.9)
			_spin += delta * (16.0 if e.ai == a.WINDUP else 4.0)
			j.ball.rotation = Vector3(sin(_spin) * 0.6, 0, cos(_spin) * 0.6) if e.ai != a.WINDUP else Vector3(1.4 + sin(_spin) * 0.3, _spin, 0)
		"warlock":
			_spin += delta * (6.0 if e.ai == a.WINDUP else 1.8)
			j.orbit.rotation.y = _spin
		"shaman":
			var s := 1.0 + 0.12 * sin(_t * 5.0) + (0.7 * clampf(e._t / float(e.data.windup), 0.0, 1.0) if e.ai == a.WINDUP else 0.0)
			j.ball.scale = Vector3.ONE * s
			j.ball.position = Vector3(0, 0.76 * u * (1.0 - s), 0)
		"glitch":
			var amp := 0.015
			if e.ai == a.WINDUP:
				amp = 0.10
			elif e.ai == a.HURT:
				amp = 0.14
			var tick := int(_t * 14.0)
			j.torso.position = Vector3(sin(float(tick * 7)) * amp, 0, sin(float(tick * 3)) * amp)
			j.head.position = Vector3(sin(float(tick * 11)) * amp, 0.525 * u, 0)
		"ghost":
			var solid := 0.45 + 0.06 * sin(_t * 3.0)
			if e.ai == a.WINDUP:
				solid = lerpf(0.45, 1.0, clampf(e._t / float(e.data.windup), 0.0, 1.0))
			elif e.ai in [a.ATTACK, a.RECOVER, a.HURT, a.DEAD] or e.stunned > 0.0:
				solid = 1.0
			set_fade(solid)
		"assassin":
			set_fade(0.35 if e.ai == a.WINDUP else 1.0)
		"juggernaut":
			mat.set_shader_parameter("tint", Color(1.25, 0.8, 0.75) if e.enraged() else Color.WHITE)
	if speed > 0.0 and e.ai == a.ATTACK and style == "thrust":
		pass
