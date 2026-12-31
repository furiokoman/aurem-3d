class_name HeroLook
extends Rig
## Die Wacht: Mantel, Gürtel, Schal, Haar mit Zopf, Schwert oder Fäuste, und
## was jede Evolution an der Figur ändert (Heiligenschein, Geweih, Rüstung aus
## Wasser, Glut, Schatten). Farben wie im 2D-Spiel (player.gd). Dient auch
## Mitspielern, Rivalen und Klonen.

const Trail := preload("res://scripts/view/vfx/slash_trail.gd")
const Band := preload("res://scripts/view/vfx/ribbon.gd")
const TRIM := Color(0.86, 0.68, 0.32)
const SKIN := Color(1.0, 0.80, 0.64)
const BOOT := Color(0.24, 0.15, 0.12)
const NIGHT := Color(0.07, 0.06, 0.16)

const SWINGS := [
	[{"arm_r": Vector3(118, -120, 0), "fore_r": Vector3(38, 0, 0), "torso": Vector3(-4, -46, 0), "arm_l": Vector3(45, 30, -10)},
	 {"arm_r": Vector3(62, 72, 0), "fore_r": Vector3(6, 0, 0), "torso": Vector3(-14, 46, 0), "arm_l": Vector3(-35, 0, -32)}],
	[{"arm_r": Vector3(70, 88, 0), "fore_r": Vector3(42, 0, 0), "torso": Vector3(-10, 50, 0), "arm_l": Vector3(-20, 0, -30)},
	 {"arm_r": Vector3(106, -100, 0), "fore_r": Vector3(4, 0, 0), "torso": Vector3(-8, -48, 0), "arm_l": Vector3(30, 0, -48)}],
	[{"arm_r": Vector3(205, -8, 0), "fore_r": Vector3(48, 0, 0), "torso": Vector3(20, -14, 0), "arm_l": Vector3(195, 18, 0), "fore_l": Vector3(50, 0, 0)},
	 {"arm_r": Vector3(34, 14, 0), "fore_r": Vector3(4, 0, 0), "torso": Vector3(-44, 8, 0), "arm_l": Vector3(38, -24, 0), "fore_l": Vector3(16, 0, 0)}],
]

var who
var phase := 0.0
var trail: SlashTrail
var low: Node3D
var tip: Node3D
var _t := randf() * 9.0
var _worn := ""
var _bands: Array = []
var _swing_k := 0.0
var _cast := 0.0
var _shadows: Array[Node3D] = []
var _path: Array[Vector3] = []
var _halo_rings: Array[MeshInstance3D] = []
var _spin := 0.0


func setup(p_: Node2D) -> void:
	who = p_
	build(1.75)
	low = jo("low", "weapon", Vector3(0, 0.45, 0))
	tip = jo("tip", "weapon", Vector3(0, 1.22, 0))
	jo("skirt", "hips", Vector3(0, 0.03, 0))
	jo("fist_r", "hand_r")
	jo("fist_l", "hand_l")
	jo("back", "torso", Vector3(0, 0.25, 0.16))
	jo("antlers", "head", Vector3(0, 0.28, 0))
	jo("crown", "head", Vector3(0, 0.40, 0))
	jo("halo", "torso", Vector3(0, 0.45, 0.34))
	jo("flames", "torso", Vector3(0, 0.30, 0.14))
	trail = Trail.new()
	add_child(trail)
	_clothes()


# ---------------------------------------------------------------------------
# Kleider
# ---------------------------------------------------------------------------

func _look_now() -> Dictionary:
	var p = who
	var path: String = p.puppet_path if p.puppet else GameState.dominant_path()
	var modes: Array = p.skills.modes if p.skills else []
	var ssj: int = p.skills.ssj_stage if (p.skills and "super_saiyan" in modes) else 0
	var l := {"coat": Color(0.14, 0.26, 0.35), "trim": TRIM, "scarf": Color(0.92, 0.17, 0.22), "hair": p._own_color(), "fist": p.is_fist(),
		"ssj": ssj, "sage": 0, "gear": 0, "bankai": 0, "dusk": 0, "blade": Color(0.85, 0.9, 1.0), "wide": 1.0, "iron": false}
	for m: String in ["sage", "gear", "bankai", "dusk"]:
		if m in modes:
			l[m] = p._stage_of(m)
	match path:
		"technique": l.scarf = Color(0.35, 0.75, 0.45)
		"shadow": l.scarf = Color(0.56, 0.42, 0.85)
		"power": l.scarf = Color(0.3, 0.5, 0.95)
	if ssj > 0:
		l.trim = Color(1.0, 0.9, 0.5)
		l.scarf = Color(1.0, 0.8, 0.3) if ssj < 4 else Color(0.95, 0.95, 1.0)
	if l.sage:
		l.trim = Color(0.65, 0.9, 0.35)
		l.scarf = Color(0.35, 0.65, 0.25)
	if l.gear:
		l.trim = Color(0.7, 0.95, 1.0)
		l.scarf = Color(0.2, 0.6, 0.95)
	if l.bankai:
		l.coat = Color(0.36, 0.34, 0.36)
		l.scarf = Color(1.0, 0.45, 0.12)
	if l.dusk:
		l.scarf = Color(0.56, 0.55, 0.95)
		if modes.size() == 1:
			l.coat = Color(0.20, 0.18, 0.38)
			l.trim = Color(0.75, 0.74, 1.0)
	if l.fist and modes.is_empty():
		l.coat = l.coat.lerp(Color(0.40, 0.22, 0.13), 0.6)
	if path == "sword":
		l.blade = Color(0.75, 0.78, 0.85)
		l.wide = 1.35
	var forged: String = Economy.weapon("sword") if not p.puppet else ""
	if forged != "":
		l.blade = EconomyData.WEAPONS[forged].color
		l.wide = 1.35
	var hands: String = Economy.weapon("fist") if not p.puppet else ""
	l.hands = EconomyData.WEAPONS[hands].color if hands != "" else (Color(0.5, 0.55, 0.62) if (not p.puppet and GameState.has_perk("fist", "armament")) or path == "power" or l.gear else SKIN)
	if l.gear:
		l.blade = Color(0.35, 0.75, 1.0)
	l.reach = snappedf(p.stat("reach_mult"), 0.1) if not p.stats.is_empty() else 1.0
	return l


func _clothes() -> void:
	var l := _look_now()
	var k := str(l)
	if k == _worn:
		return
	_worn = k
	for m in find_children("*", "MeshInstance3D", true, false):
		if not m.top_level:
			m.queue_free()
	for b: Node in _bands:
		b.queue_free()
	_bands.clear()
	_halo_rings.clear()
	hair = l.hair
	if fresh("hero" + k):
		_sew(l)
	wear()
	tip.position.y = 1.22 * float(l.reach)
	if l.dusk:
		mat.set_shader_parameter("rim", Color(0.6, 0.58, 1.0))
	j.weapon.visible = not l.fist
	_band("torso", Vector3(0.06, 0.50, 0.11), l.scarf.darkened(0.2), 9, 0.12, 0.17)
	_band("torso", Vector3(-0.05, 0.50, 0.11), l.scarf.darkened(0.2), 7, 0.12, 0.14)
	var tail: Ribbon = _band("head", Vector3(0, 0.215, 0.132), l.hair, 6, 0.075, 0.065)
	tail.sway = 0.4


func _band(joint: String, at: Vector3, c: Color, n: int, seg: float, w: float) -> Ribbon:
	var name_ := "band%s%s" % [joint, at]
	if not j.has(name_):
		jo(name_, joint, at)
	var m := Kit.toon(c, 0.12, 0.0)
	m.set_shader_parameter("shade", View.place.figure_shade())
	var r: Ribbon = Band.new()
	r.setup(j[name_], m, n, seg, w)
	add_child(r)
	_bands.append(r)
	return r


func _sew(l: Dictionary) -> void:
	var coat: Color = l.coat
	var dark := coat.darkened(0.45)
	var trim: Color = l.trim
	var hair: Color = l.hair
	var scarf: Color = l.scarf
	p("torso", Kit.loft([
		[Vector3(0, -0.04, 0), 0.135, 0.105], [Vector3(0, 0.08, 0), 0.13, 0.10],
		[Vector3(0, 0.18, -0.002), 0.158, 0.116], [Vector3(0, 0.29, -0.006), 0.182, 0.132], [Vector3(0, 0.37, -0.004), 0.190, 0.126],
		[Vector3(0, 0.43, 0), 0.165, 0.105], [Vector3(0, 0.48, 0), 0.105, 0.08], [Vector3(0, 0.54, 0), 0.065, 0.065]], 16), coat)
	p("torso", Kit.loft([[Vector3(0, 0.02, 0), 0.145, 0.115], [Vector3(0, 0.075, 0), 0.143, 0.113]], 16), trim if not (l.fist and l.trim == TRIM) else Color(0.85, 0.2, 0.2))
	p("torso", box(0.07, 0.07, 0.03), trim, Vector3(0, 0.05, -0.12))
	if l.fist:
		# Offene Weste
		p("torso", Kit.loft([[Vector3(0, 0.08, 0), 0.05, 0.02], [Vector3(0, 0.40, -0.012), 0.075, 0.03]], 10), SKIN, Vector3(0, 0, -0.10))
	else:
		p("torso", box(0.022, 0.30, 0.012), trim, Vector3(0, 0.26, -0.122), Vector3(5, 0, 0))
	# Der Mantel fällt in Falten bis übers Knie, darüber kürzere Schöße.
	p("skirt", Kit.folds([
		[Vector3(0, -0.46, 0.035), 0.255, 0.225], [Vector3(0, -0.30, 0.02), 0.220, 0.190],
		[Vector3(0, -0.15, 0), 0.178, 0.150], [Vector3(0, 0.02, 0), 0.138, 0.108]], 9, 0.085), coat.darkened(0.12))
	p("skirt", Kit.folds([[Vector3(0, -0.475, 0.035), 0.259, 0.229], [Vector3(0, -0.447, 0.035), 0.256, 0.226]], 9, 0.085), trim)
	p("skirt", Kit.folds([
		[Vector3(0, -0.21, 0.01), 0.212, 0.182], [Vector3(0, -0.10, 0), 0.172, 0.143], [Vector3(0, 0.03, 0), 0.142, 0.112]], 7, 0.05), coat.lightened(0.05))
	p("skirt", Kit.folds([[Vector3(0, -0.220, 0.01), 0.216, 0.186], [Vector3(0, -0.204, 0.01), 0.213, 0.183]], 7, 0.05), trim)
	# Gürtel mit Taschen, zweiter Gurt schräg
	for q: Array in [[-0.13, -0.05, 0.10, 34], [0.135, -0.04, 0.085, -38], [0.10, -0.05, -0.10, 40]]:
		p("skirt", Kit.loft([[Vector3(0, -0.045, 0), 0.034, 0.018], [Vector3(0, 0.02, 0), 0.036, 0.022], [Vector3(0, 0.035, 0), 0.030, 0.018]], 8), BOOT.lightened(0.08), Vector3(q[0], q[1], -q[2]), Vector3(0, q[3], 0))
		p("skirt", ball(0.007), trim, Vector3(q[0] * 1.10, q[1] - 0.005, -q[2] * 1.22))
	bar("torso", Vector3(-0.135, 0.02, -0.085), Vector3(0.150, 0.40, -0.108), 0.014, BOOT.lightened(0.05))
	bar("torso", Vector3(0.150, 0.40, -0.108), Vector3(0.145, 0.44, 0.02), 0.014, BOOT.lightened(0.05))
	bar("torso", Vector3(-0.145, 0.02, 0.085), Vector3(0.145, 0.44, 0.02), 0.014, BOOT.lightened(0.05))
	p("torso", box(0.034, 0.034, 0.012), trim, Vector3(0.02, 0.225, -0.133), Vector3(0, 0, -38))
	# Revers und Kragen
	for q: float in [-1.0, 1.0]:
		p("torso", Kit.loft([[Vector3(0, 0, 0), 0.010, 0.006], [Vector3(0, 0.12, 0), 0.032, 0.010], [Vector3(0, 0.20, 0.012), 0.030, 0.010]], 8), coat.lightened(0.10), Vector3(q * 0.030, 0.235, -0.128), Vector3(4, q * 14, -q * 17))
	# Kopf
	p("head", Kit.limb(0.07, 0.050, 0.056), SKIN, Vector3(0, 0.05, 0.008))
	p("head", prim("skull", Kit.head), SKIN)
	stuff = Surfaces.LAMP   # Haut, glatt
	var ember: bool = l.bankai > 0
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.0335, 0.176, -0.0855)
		p("head", ball(0.0135), Color(1.0, 0.5, 0.1) if ember else Color(0.93, 0.92, 0.90), at, Vector3.ZERO, Vector3.ONE, 1.0 if ember else 0.0)
		if not ember:
			p("head", ball(0.0072), Color(0.20, 0.36, 0.42), at + Vector3(-s * 0.001, 0, -0.0085), Vector3.ZERO, Vector3(1, 1, 0.75))
			p("head", ball(0.0038), Color(0.01, 0.01, 0.02), at + Vector3(-s * 0.001, 0, -0.0122), Vector3.ZERO, Vector3(1, 1, 0.7))
			p("head", ball(0.0014), Color.WHITE, at + Vector3(0.002, 0.003, -0.0146), Vector3.ZERO, Vector3.ONE, 0.7)
		# Lider, Wimpern, Brauen
		p("head", ball(0.0152, 0.62), SKIN.darkened(0.10), at + Vector3(0, 0.0068, 0.0006), Vector3(-14, 0, -s * 5))
		p("head", ball(0.0150, 0.45), SKIN.darkened(0.06), at + Vector3(0, -0.0095, 0.001))
		bar("head", at + Vector3(-s * 0.012, 0.0030, -0.0105), at + Vector3(s * 0.001, 0.0050, -0.0150), 0.0011, Color(0.08, 0.05, 0.05))
		bar("head", at + Vector3(s * 0.001, 0.0050, -0.0150), at + Vector3(s * 0.0135, 0.0018, -0.0080), 0.0013, Color(0.08, 0.05, 0.05))
		var brow := hair.darkened(0.25)
		bar("head", at + Vector3(-s * 0.018, 0.0190, -0.0165), at + Vector3(s * 0.004, 0.0255, -0.0165), 0.0032, brow, 0.0, 0.0036)
		bar("head", at + Vector3(s * 0.004, 0.0255, -0.0165), at + Vector3(s * 0.022, 0.0215, -0.0035), 0.0034, brow, 0.0, 0.0012)
		# Ohr
		p("head", ball(0.026), SKIN, Vector3(s * 0.091, 0.165, 0.006), Vector3(0, s * 22, s * 8), Vector3(0.30, 1.15, 0.68))
		p("head", ball(0.015), SKIN.darkened(0.22), Vector3(s * 0.096, 0.167, 0.003), Vector3(0, s * 22, s * 8), Vector3(0.25, 1.2, 0.7))
	var lip := SKIN.lerp(Color(0.86, 0.36, 0.22), 0.4)
	p("head", ball(0.020), lip, Vector3(0, 0.1125, -0.0985), Vector3(8, 0, 0), Vector3(1.0, 0.18, 0.36))
	p("head", ball(0.018), lip.lightened(0.05), Vector3(0, 0.1020, -0.0975), Vector3(-8, 0, 0), Vector3(1.0, 0.24, 0.40))
	_hair(hair)
	p("head", ball(0.024), trim, Vector3(0, 0.215, 0.128))
	# Glieder
	for s: String in ["r", "l"]:
		var way := 1.0 if s == "r" else -1.0
		p("arm_" + s, ball(0.070), coat)
		p("arm_" + s, Kit.sleeve(0.29, 0.064, 0.052), coat)
		p("fore_" + s, Kit.limb(0.22, 0.050, 0.040) if l.fist else Kit.sleeve(0.22, 0.053, 0.046, 4), SKIN if l.fist else dark)
		# Schulterstück aus Leder, drei Lagen mit Metallkante
		for i in 3:
			p("arm_" + s, Kit.loft([[Vector3(0, -0.030, 0), 0.084 - i * 0.004, 0.086 - i * 0.004], [Vector3(0, 0.012, 0), 0.077, 0.079], [Vector3(0, 0.050, 0), 0.050, 0.052], [Vector3(0, 0.060, 0), 0.02, 0.02]], 12), BOOT.lightened(0.10 - 0.03 * i), Vector3(way * 0.012, 0.018 - i * 0.034, 0), Vector3(0, 0, way * (16 - i * 9)))
			p("arm_" + s, Kit.loft([[Vector3(0, -0.034, 0), 0.0855 - i * 0.004, 0.0875 - i * 0.004], [Vector3(0, -0.026, 0), 0.0850 - i * 0.004, 0.0870 - i * 0.004]], 12), trim, Vector3(way * 0.012, 0.018 - i * 0.034, 0), Vector3(0, 0, way * (16 - i * 9)))
		# Armschiene mit Riemen
		p("fore_" + s, Kit.loft([[Vector3(0, -0.225, 0), 0.050, 0.050], [Vector3(0, -0.15, 0), 0.056, 0.056], [Vector3(0, -0.075, 0), 0.061, 0.061]], 12), BOOT.lightened(0.06))
		for y: float in [-0.215, -0.145, -0.082]:
			p("fore_" + s, Kit.loft([[Vector3(0, y - 0.006, 0), 0.056 - y * 0.03, 0.056 - y * 0.03], [Vector3(0, y + 0.006, 0), 0.056 - y * 0.03, 0.056 - y * 0.03]], 12), trim)
		p("leg_" + s, Kit.sleeve(0.43, 0.086, 0.064, 5, 0.04), dark)
		p("shin_" + s, Kit.sleeve(0.40, 0.066, 0.052, 4, 0.035), BOOT)
		p("shin_" + s, Kit.loft([
			[Vector3(0, -0.485, -0.058), 0.050, 0.122], [Vector3(0, -0.470, -0.058), 0.054, 0.126], [Vector3(0, -0.440, -0.05), 0.052, 0.112],
			[Vector3(0, -0.405, -0.025), 0.050, 0.078], [Vector3(0, -0.36, 0), 0.052, 0.056]], 12), BOOT)
		p("shin_" + s, Kit.loft([[Vector3(0, -0.492, -0.058), 0.054, 0.128], [Vector3(0, -0.478, -0.058), 0.055, 0.129]], 12), BOOT.darkened(0.5))
		# Knieschutz und Stulpe
		p("shin_" + s, Kit.loft([[Vector3(0, -0.12, 0), 0.075, 0.075], [Vector3(0, -0.05, 0), 0.082, 0.082]], 12), BOOT.lightened(0.09))
		p("shin_" + s, Kit.loft([[Vector3(0, -0.058, 0), 0.084, 0.084], [Vector3(0, -0.046, 0), 0.084, 0.084]], 12), trim)
		p("shin_" + s, ball(0.050), trim.darkened(0.25), Vector3(0, -0.01, -0.052), Vector3.ZERO, Vector3(0.95, 1.2, 0.5))
		for y: float in [-0.22, -0.31]:
			p("shin_" + s, Kit.loft([[Vector3(0, y - 0.009, 0), 0.066, 0.066], [Vector3(0, y + 0.009, 0), 0.067, 0.067]], 12), BOOT.darkened(0.25))
			p("shin_" + s, box(0.022, 0.024, 0.008), trim, Vector3(way * 0.045, y, -0.050), Vector3(0, -way * 42, 0))
		# Hand oder Faust
		var big := (1.7 if l.gear else 1.0) * (1.25 if l.fist else 1.0)
		if l.gear:
			p("fist_" + s, ball(0.056), l.hands, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * big)
		_hand("fist_" + s, l.hands if l.fist or l.gear else SKIN, way, big * 1.08)
		if l.fist:
			p("fist_" + s, Kit.loft([[Vector3(0, -0.015, 0), 0.075 * big, 0.075 * big], [Vector3(0, 0.02, 0), 0.075 * big, 0.075 * big]], 10), Color(0.92, 0.92, 0.97), Vector3.ZERO, Vector3(90, 0, 0))
			if l.gear:
				for q: float in [-1.0, 1.0]:
					bar("fist_" + s, Vector3(0, 0, -0.10), Vector3(q * 0.17, 0, -0.02), 0.028, Color(0.75, 0.95, 1.0), 0.4)
					p("fist_" + s, spike(0.12, 0.05), Color(0.75, 0.95, 1.0), Vector3(q * 0.17, 0, -0.02), Vector3(-60, 0, -q * 20), Vector3.ONE, 0.4)
	# Schwert: in der Hand oder auf dem Rücken
	if l.fist:
		bar("torso", Vector3(-0.20, 0.52, 0.17), Vector3(0.22, -0.12, 0.17), 0.035, Color(0.27, 0.2, 0.2))
		bar("torso", Vector3(-0.29, 0.65, 0.17), Vector3(-0.20, 0.52, 0.17), 0.02, BOOT)
	elif l.bankai:
		_ember_sword(l)
	else:
		_sword(l)
	# Schal um den Hals
	p("torso", Kit.loft([
		[Vector3(0, 0.440, 0), 0.125, 0.105], [Vector3(0, 0.462, -0.004), 0.142, 0.122], [Vector3(0, 0.488, -0.004), 0.130, 0.112], [Vector3(0, 0.497, -0.004), 0.112, 0.096],
		[Vector3(0, 0.505, -0.004), 0.120, 0.104], [Vector3(0, 0.528, -0.002), 0.112, 0.098], [Vector3(0, 0.545, 0), 0.085, 0.08]], 22), scarf.darkened(0.22), Vector3(0, -0.03, 0), Vector3(4, 0, 3), Vector3(1.16, 1.08, 1.18))
	if l.bankai:
		_cracks(l.bankai)
	if l.gear:
		_water(l.gear)
	if l.sage:
		_antlers(l.sage)
	if l.ssj:
		_halo(l.ssj)
	if l.dusk:
		_night(l.dusk)


## Haar aus vielen Strähnen über einer Kappe; vorn fällt es in die Stirn.
func _hair(c: Color) -> void:
	stuff = Surfaces.WOOD   # feine Maserung wie Strähnen
	p("head", Kit.loft([
		[Vector3(0, 0.085, 0.074), 0.056, 0.034], [Vector3(0, 0.13, 0.066), 0.084, 0.052],
		[Vector3(0, 0.185, 0.052), 0.097, 0.070], [Vector3(0, 0.225, 0.026), 0.098, 0.092], [Vector3(0, 0.255, 0.008), 0.088, 0.101],
		[Vector3(0, 0.290, 0.010), 0.055, 0.068], [Vector3(0, 0.303, 0.012), 0.015, 0.02]], 14), c.darkened(0.25))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var n := 230 if WorldLook.fine else 60
	for i in n:
		# Gleichmäßig über den Schädel, nur wo Haar wächst.
		var k := (i + 0.5) / n
		var y := lerpf(1.0, -0.42, k)
		var a := i * 2.39996
		var r := sqrt(1.0 - y * y)
		var d := Vector3(sin(a) * r, y, cos(a) * r)
		if d.z < -0.30 and d.y < 0.52:
			continue
		if d.z < 0.10 and d.y < 0.05:
			continue
		var root := Vector3(d.x * 0.094, 0.180 + d.y * 0.116, 0.012 + d.z * 0.102)
		var front := d.z < -0.15 and d.y < 0.93
		# Wohin es fällt: vorn in die Stirn, oben nach hinten hoch, hinten hinab.
		var way := Vector3(d.x * 1.0, 0.75, 0.65 + d.z * 0.4)
		if front:
			way = Vector3(d.x * 1.2 + (0.35 if d.x > -0.02 else -0.25), 0.10, -1.0)
		elif d.y < 0.55:
			way = Vector3(d.x * 0.9, -0.55, d.z * 0.9 + 0.15)
		way = (way.normalized() + Vector3(dice.randf_range(-0.22, 0.22), dice.randf_range(-0.16, 0.22), dice.randf_range(-0.22, 0.22))).normalized()
		var long := dice.randf_range(0.085, 0.130) if front else (dice.randf_range(0.10, 0.165) if d.y > 0.5 else dice.randf_range(0.085, 0.125))
		# y zeigt die Strähne entlang, -z nach innen (dorthin biegt sie sich).
		var inside := -d if not front else Vector3(-d.x * 0.3, -1.0, 0.35)
		var side := way.cross(inside).normalized()
		var b := Basis(side, way, side.cross(way).normalized())
		if b.z.dot(inside) > 0.0:
			b = Basis(-side, way, (-side).cross(way).normalized())
		var thin := dice.randf_range(0.5, 0.8) if WorldLook.fine else 0.9
		p("head", prim("lock%d" % (i % 5), Kit.lock.bind(1.0, 0.15 + 0.02 * (i % 5), 0.75 + 0.16 * (i % 5))), c.lightened(dice.randf_range(0.0, 0.10)) if dice.randf() < 0.5 else c.darkened(dice.randf_range(0.0, 0.16)), root, b.get_euler() * (180.0 / PI), Vector3(thin, 1.0, thin) * long)
	stuff = -1


## Eine Hand, die etwas hält: Ballen, vier gekrümmte Finger, Daumen.
func _hand(joint: String, c: Color, s: float, big: float) -> void:
	p(joint, Kit.loft([[Vector3(0, -0.045, 0), 0.020, 0.032], [Vector3(0, -0.015, 0), 0.024, 0.040], [Vector3(0, 0.025, 0), 0.022, 0.034], [Vector3(0, 0.045, 0), 0.020, 0.024]], 10), c, Vector3(s * 0.010, 0, 0), Vector3.ZERO, Vector3.ONE * big)
	for i in 4:
		var z := (-0.030 + i * 0.0195) * big
		var a := Vector3(s * 0.018 * big, -0.040 * big, z)
		var b := a + Vector3(-s * 0.016, -0.026, 0) * big
		var e := b + Vector3(-s * 0.026, 0.008, 0) * big
		bar(joint, a, b, 0.0098 * big, c)
		bar(joint, b, e, 0.0092 * big, c, 0.0, 0.0072 * big)
		p(joint, ball(0.0100), c, b, Vector3.ZERO, Vector3.ONE * big)
	bar(joint, Vector3(0, 0.005, -0.034) * big, Vector3(-s * 0.026, -0.022, -0.038) * big, 0.0112 * big, c, 0.0, 0.0085 * big)


func _hilt() -> void:
	p("weapon", Kit.loft([[Vector3(0, -0.16, 0), 0.026, 0.026], [Vector3(0, -0.13, 0), 0.018, 0.018], [Vector3(0, 0.08, 0), 0.018, 0.018]], 8), BOOT)
	p("weapon", Kit.loft([[Vector3(0, 0.08, 0), 0.03, 0.10], [Vector3(0, 0.115, 0), 0.026, 0.12]], 10), TRIM)


func _sword(l: Dictionary) -> void:
	_hilt()
	var n: float = 1.18 * l.reach
	var w: float = l.wide
	p("weapon", Kit.loft([
		[Vector3(0, 0.11, 0), 0.009, 0.034 * w], [Vector3(0, n * 0.6, 0), 0.009, 0.036 * w],
		[Vector3(0, n - 0.10, 0), 0.008, 0.032 * w], [Vector3(0, n + 0.05, 0.02), 0.0, 0.0]], 4), l.blade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.35 if not l.gear else 0.6)


## Schwarzglut: Splitter hängen hintereinander in der Luft.
func _ember_sword(l: Dictionary) -> void:
	_hilt()
	var stage: int = l.bankai
	var n := 4 + stage
	var edge := Color(1.0, 0.5, 0.12).lerp(Color(1.0, 0.93, 0.7), 0.25 * (stage - 1))
	var len_: float = 1.22 * l.reach
	for i in n:
		var a := 0.12 + len_ * (i + 0.06) / n
		var b := 0.12 + len_ * (i + 0.94) / n
		var w := (0.085 - 0.045 * i / n) * (0.9 + 0.1 * stage)
		var off := Vector3(0.012 * sin(i * 2.6), 0, 0.02 * sin(i * 1.7))
		p("weapon", Kit.loft([[Vector3(0, a, 0), 0, 0], [Vector3(0, lerpf(a, b, 0.45), 0), 0.020, w * 0.8], [Vector3(0, b, 0), 0, 0]], 4), Color(0.16, 0.12, 0.13), off)
		p("weapon", Kit.loft([[Vector3(0, a - 0.012, 0), 0, 0], [Vector3(0, lerpf(a, b, 0.45), 0), 0.010, w], [Vector3(0, b + 0.012, 0), 0, 0]], 4), edge, off, Vector3.ZERO, Vector3.ONE, 1.0)


func _cracks(stage: int) -> void:
	var glow := Color(1.0, 0.5, 0.12).lerp(Color(1.0, 0.95, 0.75), 0.22 * (stage - 1))
	var r := 0.007 + 0.002 * stage
	for side: float in [-1.0, 1.0]:   # vorn und hinten
		for crack: Array in [[Vector2(-0.12, 0.40), Vector2(-0.05, 0.28), Vector2(-0.12, 0.19), Vector2(-0.04, 0.08)], [Vector2(0.12, 0.38), Vector2(0.05, 0.25), Vector2(0.13, 0.15)], [Vector2(-0.05, 0.28), Vector2(0.05, 0.25)]]:
			for i in crack.size() - 1:
				var a: Vector2 = crack[i]
				var b: Vector2 = crack[i + 1]
				var z := func(q: Vector2) -> float: return side * -(0.128 * sqrt(maxf(0.0, 1.0 - pow(q.x / 0.22, 2.0))) + 0.004)
				bar("torso", Vector3(a.x, a.y, z.call(a)), Vector3(b.x, b.y, z.call(b)), r, glow, 1.0)
		for i in 4:
			var x := (i - 1.5) * 0.11
			bar("skirt", Vector3(x * 0.7, -0.08, side * -0.17), Vector3(x + 0.03, -0.24, side * -0.215), r, glow, 1.0)
	for s: String in ["r", "l"]:
		bar("arm_" + s, Vector3(0.04, -0.05, -0.06), Vector3(-0.03, -0.24, -0.055), r, glow, 1.0)
		bar("leg_" + s, Vector3(0.03, -0.15, -0.075), Vector3(-0.03, -0.38, -0.065), r, glow, 1.0)
	if stage >= 3:
		for i in 7:
			var a := (i - 3) * 24.0
			p("flames", spike(0.55 + 0.10 * (stage - 3) - absf(i - 3) * 0.05, 0.075), Color(1.0, 0.42, 0.1), Vector3((i - 3) * 0.045, 0.05 - absf(i - 3) * 0.03, 0.02), Vector3(38, 0, -a), Vector3.ONE, 1.0)
			p("flames", spike(0.30, 0.045), Color(1.0, 0.85, 0.4), Vector3((i - 3) * 0.045, 0.07 - absf(i - 3) * 0.03, 0.06), Vector3(38, 0, -a), Vector3.ONE, 1.0)
	if stage >= 4:
		for i in 9:
			var a := i * TAU / 9.0
			p("crown", Kit.loft([[Vector3(0, -0.07, 0), 0, 0], [Vector3(0, 0, 0), 0.030, 0.030], [Vector3(0, 0.12 if i % 3 else 0.17, 0), 0, 0]], 4), Color(1.0, 0.72, 0.3), Vector3(sin(a) * 0.19, 0.06, cos(a) * 0.19), Vector3.ZERO, Vector3.ONE, 1.0)


func _water(stage: int) -> void:
	var water := Color(0.30, 0.70, 1.0)
	var foam := Color(0.85, 0.97, 1.0)
	p("torso", Kit.loft([[Vector3(0, 0.10, -0.01), 0.155, 0.125], [Vector3(0, 0.28, -0.01), 0.21, 0.155], [Vector3(0, 0.42, 0), 0.205, 0.14], [Vector3(0, 0.45, 0), 0.15, 0.11]], 16), water, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.35)
	p("torso", Kit.loft([[Vector3(0, 0.09, -0.01), 0.165, 0.135], [Vector3(0, 0.12, -0.01), 0.168, 0.138]], 16), foam, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.6)
	for s: String in ["r", "l"]:
		var r := 0.12 + 0.015 * stage
		p("arm_" + s, ball(r, 0.8), water, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE, 0.35)
		p("arm_" + s, Kit.loft([[Vector3(0, -0.03, 0), r * 1.02, r * 1.02], [Vector3(0, -0.005, 0), r * 1.04, r * 1.04]], 14), foam, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.6)
		if stage >= 2:
			p("shin_" + s, Kit.loft([[Vector3(0, -0.34, 0), 0.08, 0.08], [Vector3(0, -0.12, 0), 0.10, 0.10]], 12), water, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.35)
	if stage >= 4:
		for i in 9:
			var a := i * TAU / 9.0
			p("crown", spike(0.16 if i % 2 else 0.24, 0.05), foam, Vector3(sin(a) * 0.12, -0.10, cos(a) * 0.12), Vector3(cos(a) * 14, 0, -sin(a) * 14), Vector3.ONE, 0.7)


func _antlers(stage: int) -> void:
	var c := Color(0.75, 1.0, 0.45)
	var big := (0.9 + 0.12 * stage) * 0.0165
	for s: float in [-1.0, 1.0]:
		var at := func(x: float, y: float, z := 0.0) -> Vector3: return Vector3(s * (0.09 + x * big), y * big, z * big + 0.02)
		bar("antlers", at.call(0, 0), at.call(8, 11), 0.022, c, 0.9)
		bar("antlers", at.call(8, 11), at.call(11, 24, 2), 0.019, c, 0.9)
		bar("antlers", at.call(11, 24, 2), at.call(7, 36, 6), 0.016, c, 0.9, 0.006)
		bar("antlers", at.call(8, 11), at.call(20, 16, -5), 0.014, c, 0.9, 0.006)
		bar("antlers", at.call(11, 24, 2), at.call(22, 33, -4), 0.014, c, 0.9, 0.006)
		if stage >= 2:
			for q: Vector3 in [at.call(20, 16, -5), at.call(22, 33, -4), at.call(7, 36, 6)]:
				p("antlers", ball(0.03 + 0.008 * stage), Color(1.0, 0.75, 0.85), q, Vector3.ZERO, Vector3.ONE, 0.5)
				p("antlers", ball(0.018), Color(1.0, 0.95, 0.6), q + Vector3(0, 0, -0.035), Vector3.ZERO, Vector3.ONE, 0.9)
		if stage >= 3:
			bar("antlers", at.call(11, 24, 2), at.call(30, 20, 5), 0.014, c, 0.9, 0.006)
			bar("antlers", at.call(7, 36, 6), at.call(18, 48, 8), 0.014, c, 0.9, 0.006)
	p("torso", Kit.loft([[Vector3(0, 0.40, 0), 0.225, 0.15], [Vector3(0, 0.47, 0), 0.16, 0.12]], 9), Color(0.36, 0.60, 0.24))


func _halo(stage: int) -> void:
	var gold := Color(1.0, 0.86, 0.42)
	if stage >= 4:
		p("halo", ball(0.70), Color(0.03, 0.02, 0.08), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.06))
		_hoop(0.72, 0.025, Color(1, 1, 1))
		for i in 16:
			var a := i * TAU / 16.0
			var d := Vector3(sin(a), cos(a), 0)
			bar("halo", d * 0.72, d * (1.18 if i % 2 == 0 else 0.98), 0.055, Color(0.95, 0.95, 1.0), 1.0, 0.0)
		return
	for i in stage:
		var r := 0.48 + i * 0.18
		_hoop(r, 0.016, gold.lightened(0.3))
		var n := 8 + i * 4
		for k in n:
			var a := k * TAU / n
			var d := Vector3(sin(a), cos(a), 0)
			bar("halo", d * (r + 0.02), d * (r + 0.10), 0.018, gold.lightened(0.3), 1.0, 0.0)


func _hoop(r: float, w: float, c: Color) -> void:
	for i in 40:
		var a := i * TAU / 40.0
		var b := (i + 1) * TAU / 40.0
		bar("halo", Vector3(sin(a), cos(a), 0) * r, Vector3(sin(b), cos(b), 0) * r, w, c, 1.0)


## Zwielicht: die linke Hälfte ist Nacht.
func _night(stage: int) -> void:
	for joint: String in _buf:
		if joint in ["weapon", "halo", "antlers", "crown", "flames"]:
			continue
		var left: bool = joint.ends_with("_l")
		if joint.ends_with("_r"):
			continue
		var v: PackedVector3Array = _buf[joint][0]
		var c: PackedColorArray = _buf[joint][2]
		for i in range(0, v.size(), 3):
			if left or v[i].x + v[i + 1].x + v[i + 2].x < -0.004:
				for k in 3:
					c[i + k] = Color(NIGHT.lerp(c[i + k], 0.18), 1.0)
		_buf[joint][2] = c
	p("head", ball(0.0145), Color(0.75, 0.73, 1.0), Vector3(-0.0335, 0.176, -0.087), Vector3.ZERO, Vector3.ONE, 1.0)
	if stage >= 3:
		var n := 24
		var pale := Color(0.86, 0.86, 1.0)
		if stage >= 4:
			p("halo", ball(0.62), pale, Vector3(0, 0.15, 0.1), Vector3.ZERO, Vector3(1, 1, 0.05), 0.8)
		else:
			for i in n:
				var a := PI * i / n
				var b := PI * (i + 1) / n
				for k in 5:
					var q := lerpf(0.36, 0.60, k / 4.0)
					bar("halo", Vector3(sin(a) * q, 0.15 + cos(a) * 0.60, 0.1), Vector3(sin(b) * q, 0.15 + cos(b) * 0.60, 0.1), 0.035, pale, 0.9)


# ---------------------------------------------------------------------------
# Bewegung
# ---------------------------------------------------------------------------

func look(delta: float) -> void:
	var p_ = who
	var state: int = p_.state
	var S: Dictionary = p_.State
	_t += delta
	_clothes()
	stand(p_, delta, 60.0 if state == S.ATTACK else 20.0)
	scale = Vector3(p_._squash.x, p_._squash.y, p_._squash.x)
	var v := pace(p_)
	if p_.puppet:
		v = Basis(Vector3.UP, yaw).inverse() * (Vector3(p_._net_vel.x * p_.lane.x, -p_._net_vel.y, p_._net_vel.x * p_.lane.y) * Sketch.S)
	var speed := Vector2(v.x, v.z).length()
	_cast = maxf(0.0, _cast - delta)
	var blink: bool = p_._iframes > 0.0 and state != S.HURT and not (p_.guard and p_.guard.steady())
	visible = p_.is_visible_in_tree() and not (blink and not Settings.reduce_flashes and int(p_._iframes * 20.0) % 2 == 0)
	set_fade((0.72 if p_.is_clone else 1.0) * (0.55 if blink and Settings.reduce_flashes else 1.0))
	mat.set_shader_parameter("tint", Color(0.8, 0.88, 1.15) if p_.is_clone else (Color(1.5, 0.55, 0.55) if state == S.HURT else Color.WHITE))
	if state == S.DASH and p_.invulnerable:
		hit_flash(Color(0.6, 0.9, 1.0), 0.8)
	_pose(delta, v, speed)
	tick_flash(delta)
	_gear(delta, v, speed)


func _idle() -> Dictionary:
	var b := sin(_t * 2.2)
	var q := {
		"hips_at": Vector3(0, -0.035 + b * 0.008, 0),
		"torso": Vector3(-4, -14, 0), "head": Vector3(2, 14, 0), "hips": Vector3(0, -12, 0),
		"arm_r": Vector3(8, 0, 20 + b * 2.0), "fore_r": Vector3(30, 0, 0),
		"arm_l": Vector3(10, 0, -14 - b * 2.0), "fore_l": Vector3(28, 0, 0),
		"leg_l": Vector3(16, 8, -5), "shin_l": Vector3(-20, 0, 0),
		"leg_r": Vector3(-10, -14, 6), "shin_r": Vector3(-14, 0, 0),
		"blade": Vector3(0.35, -0.55, -0.75)}
	if who.is_fist():
		_fists_up(q)
	return q


func _fists_up(q: Dictionary) -> void:
	q.arm_r = Vector3(42, 22, 4)
	q.fore_r = Vector3(98, 0, 0)
	q.arm_l = Vector3(58, -14, -4)
	q.fore_l = Vector3(88, 0, 0)
	q.torso = Vector3(-10, -20, 0)
	q.head = Vector3(6, 20, 0)


func _pose(delta: float, v: Vector3, speed: float) -> void:
	var p_ = who
	var S: Dictionary = p_.State
	var sk = p_.skills
	var target := {}
	var rate := 16.0
	var guarding: bool = p_.guard != null and p_.guard.active
	var broken: bool = p_.guard != null and p_.guard.has_method("helpless") and p_.guard.helpless()
	match p_.state:
		S.DEAD:
			target = {"hips_at": Vector3(0, -0.74, 0.1), "hips": Vector3(82, 0, 0), "torso": Vector3(4, 6, 0), "head": Vector3(8, 30, 0),
				"arm_r": Vector3(20, 0, 60), "arm_l": Vector3(10, 0, -55), "fore_l": Vector3(20, 0, 0),
				"leg_r": Vector3(4, 0, 10), "leg_l": Vector3(12, 0, -8), "shin_l": Vector3(-20, 0, 0), "blade": Vector3(0.9, -0.3, 0.1)}
			rate = 9.0
		S.HURT:
			target = {"hips_at": Vector3(0, -0.08, 0.05), "torso": Vector3(24, 18, 0), "head": Vector3(18, 0, 0),
				"arm_r": Vector3(35, 0, 50), "fore_r": Vector3(30, 0, 0), "arm_l": Vector3(40, 0, -55), "fore_l": Vector3(40, 0, 0),
				"leg_l": Vector3(34, 0, -6), "shin_l": Vector3(-30, 0, 0), "leg_r": Vector3(-12, 0, 8), "shin_r": Vector3(-24, 0, 0), "blade": Vector3(0.6, 0.2, -0.6)}
			rate = 30.0
		S.DASH:
			target = {"hips_at": Vector3(0, -0.26, 0), "torso": Vector3(-42, 10, 0), "head": Vector3(32, 0, 0),
				"arm_r": Vector3(-45, 0, 25), "fore_r": Vector3(10, 0, 0), "arm_l": Vector3(-50, 0, -25), "fore_l": Vector3(20, 0, 0),
				"leg_l": Vector3(70, 0, 0), "shin_l": Vector3(-75, 0, 0), "leg_r": Vector3(-35, 0, 0), "shin_r": Vector3(-20, 0, 0), "blade": Vector3(0.25, 0.1, 1.0)}
			rate = 38.0
		S.ATTACK:
			_attack(delta)
			return
		_:
			if p_.get("hang") != null:
				target = {"arm_r": Vector3(172, 0, 6), "arm_l": Vector3(176, 0, -6), "fore_r": Vector3(10, 0, 0), "fore_l": Vector3(8, 0, 0), "torso": Vector3(6, 0, 0),
					"leg_l": Vector3(26 + sin(_t * 3.0) * 8.0, 0, 0), "shin_l": Vector3(-40, 0, 0), "leg_r": Vector3(8, 0, 0), "shin_r": Vector3(-26, 0, 0), "blade": Vector3(0.2, -1, 0.2)}
				rate = 14.0
			elif p_.flying:
				var lean := clampf(speed / 8.0, 0.0, 1.0)
				var b := sin(_t * 3.0)
				target = {"hips": Vector3(-58 * lean, 0, 0), "torso": Vector3(-8, 0, 0), "head": Vector3(46 * lean, 0, 0), "hips_at": Vector3(0, b * 0.04, 0),
					"arm_r": Vector3(-24, 0, 26 + b * 4.0), "arm_l": Vector3(-24, 0, -26 - b * 4.0), "fore_r": Vector3(16, 0, 0), "fore_l": Vector3(16, 0, 0),
					"leg_l": Vector3(22 - 20 * lean, 0, -4), "shin_l": Vector3(-46 + 30 * lean, 0, 0), "leg_r": Vector3(-4, 0, 4), "shin_r": Vector3(-24, 0, 0), "blade": Vector3(0.3, -0.3, 0.9)}
				rate = 9.0
			elif not p_._floor():
				var up := clampf(v.y / 9.0, -1.0, 1.0)
				target = {"torso": Vector3(-10 - up * 6.0, 0, 0), "head": Vector3(6, 0, 0),
					"arm_r": Vector3(-20, 0, 45 - up * 18.0), "fore_r": Vector3(25, 0, 0),
					"arm_l": Vector3(20, 0, -50 + up * 20.0), "fore_l": Vector3(30, 0, 0),
					"leg_l": Vector3(48 + up * 14.0, 0, -3), "shin_l": Vector3(-70, 0, 0),
					"leg_r": Vector3(-8, 0, 3), "shin_r": Vector3(-38 + up * 12.0, 0, 0), "blade": Vector3(0.4, -0.35, 0.75)}
				rate = 13.0
			elif speed > 0.6:
				var dir := -1.0 if v.z > speed * 0.35 else 1.0
				phase += delta * (4.6 + speed * 1.25) * dir
				var k := clampf(speed / 6.0, 0.25, 1.0)
				target = Rig.run_pose(phase, k)
				target.torso.x *= dir
				target.arm_r = Vector3(-28 - sin(phase) * 12.0, 0, 22) if not p_.is_fist() else Vector3(-sin(phase) * 46.0 * k, 0, 12)
				target.fore_r = Vector3(22, 0, 0) if not p_.is_fist() else Vector3(68, 0, 0)
				target.blade = Vector3(0.35, -0.25, 0.85)
				var way := rad_to_deg(atan2(-v.x * dir, -v.z * dir))
				target.hips.y += way * 0.6
				target.torso.y -= way * 0.5
				rate = 22.0
			else:
				target = _idle()
				rate = 11.0
	if sk != null and p_.state == S.NORMAL:
		if sk.powering_up():
			target = {"torso": Vector3(18 + sin(_t * 50.0), 0, 0), "head": Vector3(22, 0, 0), "arm_r": Vector3(18, 0, 46), "fore_r": Vector3(72, 0, 0), "arm_l": Vector3(18, 0, -46), "fore_l": Vector3(72, 0, 0),
				"hips_at": Vector3(0, -0.14, 0), "leg_l": Vector3(26, 0, -16), "shin_l": Vector3(-40, 0, 0), "leg_r": Vector3(18, 0, 16), "shin_r": Vector3(-36, 0, 0), "blade": Vector3(0.6, -0.7, -0.3)}
			rate = 20.0
		elif sk.charge_t >= 0.08:
			target.merge(_reach_out(rad_to_deg(p_.puppet_aim if p_.puppet else sk.aim)), true)
			rate = 20.0
		elif p_.cast_t > 0.0:
			target.merge(_reach_out(0.0), true)
			rate = 34.0
	if guarding:
		target.torso = Vector3(-8, 24, 0)
		target.head = Vector3(4, -20, 0)
		target.arm_r = Vector3(62, 38, 0)
		target.fore_r = Vector3(58, 0, 0)
		target.arm_l = Vector3(66, -30, 0)
		target.fore_l = Vector3(70, 0, 0)
		target.blade = Vector3(-0.82, 0.55, -0.12)
		if speed < 0.6:
			target.hips_at = Vector3(0, -0.12, 0)
			target.leg_l = Vector3(38, 6, -6)
			target.shin_l = Vector3(-46, 0, 0)
			target.leg_r = Vector3(-16, -12, 8)
			target.shin_r = Vector3(-34, 0, 0)
		rate = 30.0
	elif broken:
		target = {"hips_at": Vector3(0, -0.30, 0), "torso": Vector3(-34, 0, sin(_t * 9.0) * 5.0), "head": Vector3(-22, 0, 0),
			"arm_r": Vector3(20, 0, 14), "arm_l": Vector3(30, 0, -14), "leg_l": Vector3(62, 0, -5), "shin_l": Vector3(-84, 0, 0),
			"leg_r": Vector3(-8, 0, 5), "shin_r": Vector3(-68, 0, 0), "blade": Vector3(0.2, -0.95, -0.3)}
		rate = 14.0
	blend(target, rate, delta)


## Beide Hände nach vorn: laden, werfen, strahlen. up in Grad (minus = hoch).
func _reach_out(up: float) -> Dictionary:
	var a := 84.0 - clampf(up, -80.0, 80.0)
	return {"arm_r": Vector3(a, 16, 0), "fore_r": Vector3(6, 0, 0), "arm_l": Vector3(a, -16, 0), "fore_l": Vector3(6, 0, 0), "torso": Vector3(-6, 0, 0), "head": Vector3(4 - up * 0.4, 0, 0),
		"hips_at": Vector3(0, -0.10, 0), "leg_l": Vector3(34, 0, -6), "shin_l": Vector3(-36, 0, 0), "leg_r": Vector3(-24, 0, 6), "shin_r": Vector3(-18, 0, 0), "blade": Vector3(0.75, 0.6, 0.1)}


func _swing_pose(index: int, k: float, air: bool) -> Dictionary:
	var a: Dictionary = SWINGS[index][0]
	var b: Dictionary = SWINGS[index][1]
	var out := {}
	for n: String in ["arm_r", "fore_r", "torso", "arm_l", "fore_l"]:
		out[n] = Vector3(a.get(n, Vector3(35, 0, 0))).lerp(b.get(n, Vector3(35, 0, 0)), k)
	out.head = Vector3(-out.torso.x * 0.7, -out.torso.y * 0.75, 0)
	out.hips = Vector3(0, out.torso.y * 0.3, 0)
	_stance(out, 1.0 if index < 2 else lerpf(0.35, 1.5, k), air)
	out.blade = arm_line(out, 0.35 * (1.0 - k))
	return out


func _stance(out: Dictionary, deep: float, air: bool) -> void:
	if air:
		out.leg_l = Vector3(55, 0, 0)
		out.shin_l = Vector3(-80, 0, 0)
		out.leg_r = Vector3(-15, 0, 0)
		out.shin_r = Vector3(-50, 0, 0)
		return
	out.hips_at = Vector3(0, -0.13 * deep, 0)
	out.leg_l = Vector3(44, 0, -4) * minf(deep, 1.25)
	out.shin_l = Vector3(-46, 0, 0) * minf(deep, 1.25)
	out.leg_r = Vector3(-34, 0, 5) * minf(deep, 1.25)
	out.shin_r = Vector3(-18, 0, 0)


func _punch_pose(index: int, k: float, air: bool) -> Dictionary:
	var out := {}
	_fists_up(out)
	var left := index % 2 == 1
	var s := "l" if left else "r"
	var d := -1.0 if left else 1.0
	var high: float = float(who._move().get("punch", 0.0))
	if index == 3:   # Aufwärtshaken
		out["arm_" + s] = Vector3(-30, 0, 10 * d).lerp(Vector3(150, 10 * d, 0), k)
		out["fore_" + s] = Vector3(80, 0, 0).lerp(Vector3(24, 0, 0), k)
		out.torso = Vector3(-26, 34 * d, 0).lerp(Vector3(12, -30 * d, 0), k)
	elif index == 2:   # Haken
		out["arm_" + s] = Vector3(60, -70, 40).lerp(Vector3(80, 50, 0), k)
		out["fore_" + s] = Vector3(70, 0, 0).lerp(Vector3(40, 0, 0), k)
		out.torso = Vector3(-8, -46, 0).lerp(Vector3(-18, 50, 0), k)
	else:
		out["arm_" + s] = Vector3(10, 0, 16 * d).lerp(Vector3(88 + high * 40.0, 24 * d, 0), k)
		out["fore_" + s] = Vector3(120, 0, 0).lerp(Vector3(2, 0, 0), k)
		out.torso = Vector3(-8, -30 * d, 0).lerp(Vector3(-20, 42 * d, 0), k)
	out.head = Vector3(-out.torso.x * 0.7, -out.torso.y * 0.8, 0)
	out.hips = Vector3(0, out.torso.y * 0.3, 0)
	_stance(out, 0.8 if index < 3 else lerpf(1.6, 0.2, k), air)
	return out


func _attack(delta: float) -> void:
	var p_ = who
	var move: Dictionary = p_._move()
	var fist: bool = p_.is_fist()
	var index: int = mini(p_._combo_index, p_._combo().size() - 1)
	var t: float = p_._attack_time
	var air: bool = not p_._floor()
	var make := _punch_pose if fist else _swing_pose
	if t < move.startup:
		_swing_k = 0.0
		blend(make.call(index, 0.0, air), 40.0, delta)
		return
	var k := clampf((t - move.startup) / float(move.active), 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 2.2)
	if k < _swing_k - 0.01:
		_swing_k = 0.0
	if _swing_k < 1.0:
		var aura: Color = p_._aura()
		var col := Color(1.0, 0.72, 0.3) if index == p_._combo().size() - 1 else Color(0.5, 0.8, 1.0)
		if p_.skills and "bankai" in p_.skills.modes:
			col = Color(1.0, 0.42, 0.1)
		elif aura.a > 0.0:
			col = aura.lerp(col, 0.5)
		trail.color = Color(col, 1.0)
		if _swing_k == 0.0:
			trail.cut()
		for i in range(1, 7):
			take(make.call(index, lerpf(_swing_k, k, i / 6.0), air))
			if fist:
				var h: Node3D = j["fist_l" if index % 2 == 1 else "fist_r"]
				trail.add(h.global_position - Vector3(0, 0.07, 0), h.global_position + Vector3(0, 0.07, 0), delta * (1.0 - i / 6.0))
			else:
				trail.add(low.global_position, tip.global_position, delta * (1.0 - i / 6.0))
		_swing_k = k
		var last_one: bool = index == p_._combo().size() - 1
		trail.bite((0.9 if last_one else 0.4) * (1.3 if fist else 1.0) * (2.0 if p_.skills and not p_.skills.modes.is_empty() else 1.0), Basis(Vector3.UP, yaw) * Vector3(0, 0.6, -3.5 if last_one else -2.2))
	else:
		blend(make.call(index, 1.0, air), 20.0, delta)


func _gear(delta: float, v: Vector3, speed: float) -> void:
	var p_ = who
	var sk = p_.skills
	var modes: Array = sk.modes if sk else []
	j.skirt.rotation_degrees.x = lerpf(j.skirt.rotation_degrees.x, clampf(-v.z * 2.6, -16, 24) + clampf(-v.y * 1.5, -12, 14), 1.0 - exp(-12.0 * delta))
	j.skirt.scale.y = lerpf(j.skirt.scale.y, 0.8 if v.y < -2.0 else 1.0, 0.1)
	j.skirt.scale.x = lerpf(j.skirt.scale.x, 1.0 + clampf(speed * 0.02, 0.0, 0.12), 0.1)
	_spin += delta
	# Der Schein steht aufrecht hinter dem Rücken, egal wie die Figur sich beugt.
	var halo: Node3D = j.halo
	if "super_saiyan" in modes or "dusk" in modes:
		halo.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _spin * 0.4 if "super_saiyan" in modes else 0.0)
	if "bankai" in modes:
		var f := 0.9 + 0.18 * sin(_t * 13.0) + 0.1 * sin(_t * 23.0)
		j.flames.scale = Vector3(1, f, 1)
		j.crown.rotation.y = _t * 0.8
	mat.set_shader_parameter("glow", 1.0 + 0.25 * sin(_t * 5.0))
	_night_shadows(delta, "dusk" in modes)
	_shine(modes)
	# Fliegende Faust (Kettenfaust)
	for s: String in ["r", "l"]:
		var out := 0.0
		if p_.is_fist() and p_.state == p_.State.ATTACK and (s == "l") == (p_._combo_index % 2 == 1):
			out = maxf(0.0, 0.8 * p_.stat("reach_mult") * p_.fist_reach() - 0.62) * _swing_k * (1.0 - smoothstep(0.0, 1.0, (p_._attack_time - float(p_._move().startup) - float(p_._move().active)) / 0.12))
		var f: Node3D = j["fist_" + s]
		f.position = Vector3.ZERO if out < 0.01 else j["hand_" + s].global_basis.inverse() * (Basis(Vector3.UP, yaw) * Vector3(0, 0, -out))


var _form := ""


func _shine(modes: Array) -> void:
	var p_ = who
	var sk = p_.skills
	var c: Color = p_._aura()
	var strength := 0.0
	var size := 1.0 + 0.03 * sin(_t * 9.0)
	var powering: bool = sk != null and sk.powering_up()
	if powering or "super_saiyan" in modes:
		var stage: int = maxi(sk.ssj_stage, 1)
		var lvl: int = p_.puppet_ssj_lvl if p_.puppet else GameState.prof_level("super_saiyan")
		size *= sqrt(MasteryData.ssj_aura_scale(lvl) * float(MasteryData.SSJ_STAGES[stage - 1].aura)) * (1.25 if powering else 1.0)
		c = Color(1.0, 0.82, 0.35) if stage < 4 else Color(0.85, 0.85, 1.0)
		strength = 0.9
	elif not modes.is_empty():
		strength = 0.75
	elif c.a > 0.0:
		var path: String = p_.puppet_path if p_.puppet else GameState.dominant_path()
		strength = clampf((p_.puppet_path_lvl if p_.puppet else GameState.path_level(path)) * 0.02, 0.0, 0.4)
	if p_.state == p_.State.DEAD:
		strength = 0.0
	var form := "" if modes.is_empty() else ",".join(modes) + str(sk.ssj_stage)
	if form != _form:
		if form != "" and strength > 0.0:
			Blast.awaken(global_position, c, 0.9 + 0.12 * (sk.ssj_stage + modes.size() - 1))
		_form = form
	Comet.aura(self, Color(c, 1.0), strength if visible else 0.0, size, powering)
	aura(Color(c, 1.0), strength, Vector3(0.95, 1.35, 0.95) * size)


## Wie weit die Faust gerade fliegt: [von, bis] in der Welt oder leer.
func chain() -> Array:
	for s: String in ["r", "l"]:
		if j["fist_" + s].position.length_squared() > 0.01:
			return [j["hand_" + s].global_position, j["fist_" + s].global_position]
	return []


## Zwielicht: Schatten der Klone gehen einen Moment später mit.
func _night_shadows(_delta: float, on_: bool) -> void:
	var n: int = 0
	if on_:
		n = who.puppet_shadows if who.puppet else who.skills.shadow_count()
	while _shadows.size() > n:
		_shadows.pop_back().queue_free()
	if n == 0:
		_path.clear()
		return
	_path.push_front(position)
	if _path.size() > 60:
		_path.pop_back()
	while _shadows.size() < n:
		var m := Kit.light(Color(0.16, 0.12, 0.36, 0.55))
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		var s := still(m)
		s.top_level = true
		add_child(s)
		_shadows.append(s)
	var parts := visuals().filter(func(v: Node) -> bool: return v.get_parent() != j.halo)
	for i in _shadows.size():
		var s := _shadows[i]
		if s.get_child_count() != parts.size():
			s.queue_free()
			_shadows.remove_at(i)
			return
		var side := -1.0 if i % 2 == 0 else 1.0
		var back: Vector3 = _path[mini((i + 1) * 4, _path.size() - 1)] - position
		var off := Basis(Vector3.UP, yaw) * Vector3(side * (0.45 + 0.28 * (i / 2)), 0, 0.35 + 0.12 * i) + back * 0.6
		s.global_transform = Transform3D.IDENTITY
		for k in parts.size():
			var c: Node3D = s.get_child(k)
			c.global_transform = parts[k].global_transform.translated(off)


## Standbild: dieselben Netze in derselben Haltung, mit eigenem Material.
func still(m: Material) -> Node3D:
	var n := Node3D.new()
	var inv := global_transform.affine_inverse()
	for v in visuals():
		if v.get_parent() == j.halo or v == trail:
			continue
		var c := MeshInstance3D.new()
		c.mesh = v.mesh
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.transform = inv * v.global_transform
		n.add_child(c)
	return n
