class_name BeastLook
extends FoeLook
## Gegner ohne Menschengestalt: Tiere, Geister, Dinge. Maße in Metern
## (50 px = 1 m). Jeder Typ hat make_<typ> (Teile) und act_<typ> (Bewegung).

var lit := 1.0


func setup(e: Node2D) -> void:
	foe = e
	stance = "beast"
	var pal: Dictionary = e._palette()
	var key: String = e.type_key
	if key == "broodling":
		key = "brood"
	jo("root")
	var body := FoeLook.lift(pal.body)
	call("bones_" + key)
	if fresh("%s/%s%s%s" % [key, pal.body.to_html(false), pal.accent.to_html(false), pal.mask.to_html(false)]):
		call("make_" + key, body, pal.accent, pal.mask)
	wear()


func look(delta: float) -> void:
	super(delta)


func _own(delta: float, v: Vector3) -> bool:
	var a = foe.AI
	var key: String = foe.type_key
	lit = 1.0
	var root: Node3D = j.root
	if foe.ai == a.DEAD:
		root.rotation.z = lerpf(root.rotation.z, 1.4, 1.0 - exp(-8.0 * delta))
		return true
	root.rotation.z = lerpf(root.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	if foe.ai == a.HURT or foe.stunned > 0.0:
		root.rotation.x = lerpf(root.rotation.x, 0.35, 1.0 - exp(-20.0 * delta))
		root.rotation.z = sin(_t * 9.0) * 0.12
	else:
		root.rotation.x = lerpf(root.rotation.x, 0.0, 1.0 - exp(-10.0 * delta))
	call("act_" + ("brood" if key == "broodling" else key), delta, v)
	return true


func _extras(_delta: float, _v: Vector3) -> void:
	mat.set_shader_parameter("glow", lit)


func _wind() -> float:
	return clampf(foe._t / maxf(float(foe.data.get("windup", 0.5)), 0.01), 0.0, 1.0) if foe.ai == foe.AI.WINDUP else 0.0


## Dreieckige Haut (Flügel), beidseitig sichtbar.
static func skin(a: Vector3, b: Vector3, c: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (c - a).cross(b - a).normalized()
	var o := n * 0.008
	for q: Array in [[a + o, b + o, c + o, n], [a - o, c - o, b - o, -n]]:
		for i in 3:
			st.set_normal(q[3])
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q[i])
	return st.commit()


func look_eyes(joint: String, c: Color, at: Vector3, wide: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		p(joint, ball(r), c, at + Vector3(s * wide, 0, 0), Vector3(0, 0, s * 20), Vector3(1.2, 0.6, 0.6), 1.0)


# --- Leerenflatterer -------------------------------------------------------

func bones_flyer() -> void:
	jo("body", "root", Vector3(0, 0.44, 0))
	jo("wing_r", "body", Vector3(0.18, 0.08, 0.02))
	jo("tip_r", "wing_r", Vector3(0.52, 0, 0))
	jo("wing_l", "body", Vector3(-0.18, 0.08, 0.02))
	jo("tip_l", "wing_l", Vector3(-0.52, 0, 0))


func make_flyer(body: Color, accent: Color, mask: Color) -> void:
	p("body", ball(0.27), body, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.95, 1.15))
	p("body", Kit.loft([[Vector3(0, -0.10, 0), 0.06, 0.03], [Vector3(0, 0.0, 0), 0.15, 0.06], [Vector3(0, 0.14, 0), 0.15, 0.06], [Vector3(0, 0.22, 0), 0.05, 0.03]], 12), mask, Vector3(0, 0.02, -0.27), Vector3(8, 0, 0))
	look_eyes("body", accent, Vector3(0, 0.09, -0.33), 0.065, 0.035)
	for s: float in [-1.0, 1.0]:
		p("body", spike(0.24, 0.07), body, Vector3(s * 0.13, 0.20, -0.05), Vector3(-8, 0, -s * 22))
		p("body", spike(0.09, 0.02), mask, Vector3(s * 0.04, -0.05, -0.30), Vector3(170, 0, 0))
	for i in 5:
		p("body", ball(0.055 - i * 0.008), body, Vector3(0, -0.10 - i * 0.05, 0.24 + i * 0.09))
	p("body", spike(0.16, 0.05), accent, Vector3(0, -0.34, 0.62), Vector3(110, 0, 0))
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		var s: float = q[1]
		var w: String = "wing_" + q[0]
		var t: String = "tip_" + q[0]
		var skin_c := body.lightened(0.12)
		bar(w, Vector3.ZERO, Vector3(s * 0.52, 0, 0), 0.032, accent.darkened(0.2))
		bar(t, Vector3.ZERO, Vector3(s * 0.55, 0.0, 0.10), 0.026, accent.darkened(0.2), 0.0, 0.004)
		p(w, skin(Vector3.ZERO, Vector3(s * 0.52, 0, 0), Vector3(s * 0.40, -0.02, 0.50)), skin_c)
		p(w, skin(Vector3.ZERO, Vector3(s * 0.40, -0.02, 0.50), Vector3(s * 0.05, -0.05, 0.36)), skin_c)
		p(t, skin(Vector3.ZERO, Vector3(s * 0.55, 0, 0.10), Vector3(s * 0.22, -0.02, 0.44)), skin_c.darkened(0.12))
		p(t, skin(Vector3.ZERO, Vector3(s * 0.22, -0.02, 0.44), Vector3(-s * 0.12, -0.02, 0.50)), skin_c)


func act_flyer(delta: float, v: Vector3) -> void:
	var dive: bool = foe.ai == foe.AI.ATTACK
	phase += delta * (7.0 if dive else 12.0 + _wind() * 14.0)
	var fl := sin(phase) * 0.75
	if dive:
		fl = 0.55
		lit = 2.5
	for q: Array in [["r", 1.0], ["l", -1.0]]:
		j["wing_" + q[0]].rotation = Vector3(0, -q[1] * (0.7 if dive else 0.1), q[1] * fl)
		j["tip_" + q[0]].rotation = Vector3(0, -q[1] * (0.5 if dive else 0.0), q[1] * sin(phase - 0.9) * 0.6)
	var b: Node3D = j.body
	b.position.y = 0.44 - sin(phase) * 0.05
	b.rotation.x = lerp_angle(b.rotation.x, clampf(v.z * 0.05 + (v.y * 0.07 if dive else 0.0), -1.2, 0.5), 1.0 - exp(-8.0 * delta))
	b.rotation.z = lerp_angle(b.rotation.z, clampf(-v.x * 0.08, -0.6, 0.6), 1.0 - exp(-8.0 * delta))


# --- Irrlicht --------------------------------------------------------------

func bones_wisp() -> void:
	jo("body", "root", Vector3(0, 0.28, 0))


func make_wisp(body: Color, accent: Color, mask: Color) -> void:
	p("body", ball(0.21), body.lightened(0.35), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.6)
	p("body", ball(0.15), mask, Vector3(0, 0.0, -0.10), Vector3.ZERO, Vector3(1, 1.1, 0.9))
	for s: float in [-1.0, 1.0]:
		p("body", ball(0.035), Color(0.03, 0.01, 0.05), Vector3(s * 0.055, 0.02, -0.225), Vector3.ZERO, Vector3(0.8, 1.3, 0.6))
	for i in 7:
		var a := i * TAU / 7.0
		p("body", spike(0.30 + 0.12 * (i % 2), 0.10), accent, Vector3(sin(a) * 0.11, 0.05 + 0.08 * cos(a), 0.12), Vector3(62 + 20 * cos(a), 0, -sin(a) * 40), Vector3.ONE, 0.95)


func act_wisp(delta: float, v: Vector3) -> void:
	var b: Node3D = j.body
	b.scale = Vector3.ONE * (1.0 + 0.10 * sin(_t * 10.0) + 0.45 * _wind())
	b.position.y = 0.28 + sin(_t * 3.0) * 0.06
	b.rotation.z = sin(_t * 7.0) * 0.18
	b.rotation.x = lerpf(b.rotation.x, clampf(v.z * 0.06, -0.6, 0.6), 1.0 - exp(-6.0 * delta))
	lit = 1.0 + 1.5 * _wind()


# --- Risshund (Leaper) -----------------------------------------------------

func bones_leaper() -> void:
	jo("body", "root", Vector3(0, 0.62, 0))
	jo("head", "body", Vector3(0, 0.16, -0.48))
	for q: Array in [["fr", 0.17, -0.32], ["fl", -0.17, -0.32], ["br", 0.17, 0.34], ["bl", -0.17, 0.34]]:
		jo("leg_" + q[0], "body", Vector3(q[1], -0.02, q[2]))
		jo("shin_" + q[0], "leg_" + q[0], Vector3(0, -0.30, 0))
	jo("tail", "body", Vector3(0, 0.05, 0.48))


func make_leaper(body: Color, accent: Color, mask: Color) -> void:
	hound(body, accent, mask)
	for s: float in [-1.0, 1.0]:
		bar("head", Vector3(s * 0.08, 0.13, 0.02), Vector3(s * 0.17, 0.38, 0.14), 0.035, mask, 0.0, 0.022)
		bar("head", Vector3(s * 0.17, 0.38, 0.14), Vector3(s * 0.14, 0.60, 0.36), 0.022, mask, 0.0, 0.002)


func hound(body: Color, accent: Color, mask: Color) -> void:
	var dark := body.darkened(0.35)
	p("body", Kit.loft([[Vector3(0, -0.50, 0), 0.10, 0.12], [Vector3(0, -0.25, 0), 0.17, 0.18], [Vector3(0, 0.20, 0.02), 0.23, 0.27], [Vector3(0, 0.45, 0.02), 0.16, 0.18], [Vector3(0, 0.55, 0), 0.05, 0.06]], 14), body, Vector3.ZERO, Vector3(-90, 0, 0))
	for i in 5:
		p("body", spike(0.22 - absf(i - 1.0) * 0.03, 0.06), dark, Vector3(0, 0.22 - absf(i - 1.0) * 0.02, -0.32 + i * 0.17), Vector3(38, 0, 0))
		p("body", ball(0.05 - absf(i - 1.0) * 0.008), accent, Vector3(0, 0.235 - absf(i - 1.0) * 0.025, -0.38 + i * 0.17), Vector3.ZERO, Vector3.ONE, 0.9)
	p("body", Kit.limb(0.24, 0.15, 0.13), body, Vector3(0, 0.02, -0.38), Vector3(-120, 0, 0))
	p("head", ball(0.15), dark, Vector3(0, 0.02, 0.03))
	p("head", Kit.loft([[Vector3(0, -0.02, 0), 0.13, 0.11], [Vector3(0, 0.16, 0), 0.10, 0.08], [Vector3(0, 0.34, -0.01), 0.055, 0.045], [Vector3(0, 0.37, -0.01), 0.02, 0.02]], 12), mask, Vector3(0, 0.03, -0.02), Vector3(-96, 0, 0))
	p("head", Kit.loft([[Vector3(0, 0, 0), 0.08, 0.05], [Vector3(0, 0.28, 0), 0.04, 0.025]], 10), dark, Vector3(0, -0.07, -0.02), Vector3(-80, 0, 0))
	look_eyes("head", accent, Vector3(0, 0.085, -0.16), 0.075, 0.03)
	for q: Array in [["fr", -1], ["fl", -1], ["br", 1], ["bl", 1]]:
		p("leg_" + q[0], Kit.limb(0.30, 0.10, 0.06), body)
		p("shin_" + q[0], Kit.limb(0.28, 0.055, 0.035), dark)
		p("shin_" + q[0], ball(0.06), dark, Vector3(0, -0.29, -0.03), Vector3.ZERO, Vector3(1, 0.7, 1.4))
		for i in 3:
			p("shin_" + q[0], spike(0.09, 0.018), mask, Vector3((i - 1) * 0.04, -0.29, -0.08), Vector3(-100, 0, 0))
	for i in 6:
		p("tail", ball(0.055 - i * 0.006), body, Vector3(0, i * 0.05, i * 0.085))
	p("tail", spike(0.16, 0.04), accent, Vector3(0, 0.28, 0.50), Vector3(60, 0, 0), Vector3.ONE, 0.8)


func act_leaper(delta: float, v: Vector3) -> void:
	_four(delta, v, 0.62)


func _four(delta: float, v: Vector3, high: float) -> void:
	var b: Node3D = j.body
	var speed := Vector2(v.x, v.z).length()
	var w := _wind()
	var air: bool = not foe._floor()
	phase += delta * (4.0 + speed * 1.7)
	var amt := clampf(speed / 3.0, 0.0, 1.0)
	b.position.y = lerpf(b.position.y, high * (1.0 - 0.30 * w) + (0.0 if air else absf(sin(phase)) * 0.06 * amt), 1.0 - exp(-14.0 * delta))
	b.rotation.x = lerpf(b.rotation.x, clampf(v.y * 0.09, -0.7, 0.7) if air else w * 0.12 + sin(phase) * 0.10 * amt, 1.0 - exp(-12.0 * delta))
	for q: Array in [["fr", 0.0, 1.0], ["fl", 0.9, 1.0], ["br", PI + 0.3, -1.0], ["bl", PI + 1.2, -1.0]]:
		var leg: Node3D = j["leg_" + q[0]]
		var shin: Node3D = j["shin_" + q[0]]
		var s := sin(phase + q[1])
		var la := s * 0.85 * amt + (0.35 if q[2] > 0.0 else -0.25) * (1.0 + w)
		var sh: float = (-0.5 if q[2] > 0.0 else 0.5) * (1.0 + w * 0.9) - maxf(0.0, cos(phase + q[1])) * 0.7 * amt * q[2]
		if air:
			la = 1.25 * q[2]
			sh = -0.15 * q[2]
		leg.rotation.x = lerpf(leg.rotation.x, la, 1.0 - exp(-18.0 * delta))
		shin.rotation.x = lerpf(shin.rotation.x, sh, 1.0 - exp(-18.0 * delta))
	j.head.rotation.x = -b.rotation.x * 0.8 + sin(_t * 2.0) * 0.05 - w * 0.2
	if j.has("tail"):
		j.tail.rotation = Vector3(0.2 + sin(_t * 5.0) * 0.15, sin(_t * 7.0) * 0.4, 0)
	lit = 1.0 + 2.0 * w + (1.0 if foe.ai == foe.AI.ATTACK else 0.0)


# --- Glasbulle -------------------------------------------------------------

func bones_glassbull() -> void:
	jo("body", "root", Vector3(0, 1.12, 0))
	jo("head", "body", Vector3(0, 0.02, -0.80))
	for q: Array in [["fr", 0.30, -0.45], ["fl", -0.30, -0.45], ["br", 0.28, 0.55], ["bl", -0.28, 0.55]]:
		jo("leg_" + q[0], "body", Vector3(q[1], -0.20, q[2]))
		jo("shin_" + q[0], "leg_" + q[0], Vector3(0, -0.45, 0))


func make_glassbull(body: Color, accent: Color, mask: Color) -> void:
	var edge := mask.lerp(body, 0.35)
	p("body", Kit.loft([[Vector3(0, -0.86, 0), 0.10, 0.12], [Vector3(0, -0.55, 0), 0.34, 0.36], [Vector3(0, 0.05, -0.04), 0.38, 0.38], [Vector3(0, 0.50, -0.14), 0.46, 0.54], [Vector3(0, 0.82, -0.05), 0.25, 0.30]], 6), body, Vector3.ZERO, Vector3(-90, 30, 0))
	for i in 7:
		p("body", Kit.loft([[Vector3(0, -0.10, 0), 0.10, 0.07], [Vector3(0, 0.12, 0), 0.08, 0.06], [Vector3(0, 0.38 - absf(i - 2.0) * 0.05, 0), 0, 0]], 4), edge, Vector3(0.12 * (i % 2 * 2 - 1), 0.42 - absf(i - 2) * 0.05, -0.62 + i * 0.2), Vector3(26, 0, -12 * (i % 2 * 2 - 1)), Vector3.ONE, 0.25)
	for i in 6:
		var a := i * TAU / 6.0
		bar("body", Vector3(sin(a) * 0.40, cos(a) * 0.40 + 0.03, -0.45), Vector3(sin(a + 0.5) * 0.36, cos(a + 0.5) * 0.34, 0.05), 0.022, accent, 1.0)
		bar("body", Vector3(sin(a + 0.5) * 0.36, cos(a + 0.5) * 0.34, 0.05), Vector3(sin(a) * 0.34, cos(a) * 0.32, 0.5), 0.018, accent, 0.9)
	p("head", Kit.loft([[Vector3(0, -0.12, 0), 0.20, 0.22], [Vector3(0, 0.14, 0), 0.22, 0.20], [Vector3(0, 0.50, 0.04), 0.12, 0.11], [Vector3(0, 0.56, 0.04), 0.06, 0.06]], 6), body.lightened(0.12), Vector3.ZERO, Vector3(-112, 0, 0))
	look_eyes("head", accent, Vector3(0, 0.08, -0.30), 0.15, 0.045)
	for s: float in [-1.0, 1.0]:
		bar("head", Vector3(s * 0.18, 0.12, -0.05), Vector3(s * 0.46, 0.22, -0.14), 0.08, edge, 0.2, 0.055)
		bar("head", Vector3(s * 0.46, 0.22, -0.14), Vector3(s * 0.52, 0.56, -0.50), 0.055, edge, 0.3, 0.002)
	for q: String in ["fr", "fl", "br", "bl"]:
		p("leg_" + q, Kit.loft([[Vector3(0, -0.47, 0), 0.08, 0.08], [Vector3(0, -0.1, 0), 0.15, 0.17], [Vector3(0, 0.12, 0), 0.10, 0.12]], 5), body.darkened(0.15))
		p("shin_" + q, Kit.loft([[Vector3(0, -0.46, 0), 0.11, 0.12], [Vector3(0, -0.36, 0), 0.07, 0.075], [Vector3(0, 0.02, 0), 0.08, 0.08]], 5), edge, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.1)


func act_glassbull(delta: float, v: Vector3) -> void:
	_four(delta, v, 1.12)
	if foe.ai == foe.AI.ATTACK:
		j.head.rotation.x = -0.45
	elif _wind() > 0.0:
		j.leg_fr.rotation.x += sin(_t * 22.0) * 0.35
		j.head.rotation.x = -0.35


# --- Sandläufer ------------------------------------------------------------

func bones_burrower() -> void:
	jo("body", "root", Vector3(0, 0.55, 0))
	jo("head", "body", Vector3(0, 0.30, -0.42))
	jo("arm_r", "body", Vector3(0.30, 0.10, -0.32))
	jo("arm_l", "body", Vector3(-0.30, 0.10, -0.32))
	jo("mound", "", Vector3.ZERO)


func make_burrower(body: Color, accent: Color, mask: Color) -> void:
	for i in 5:
		var k := i / 4.0
		var r := 0.36 - absf(i - 1.5) * 0.05
		p("body", ball(r), body.darkened(0.10 * (i % 2)), Vector3(0, 0.16 - k * 0.34, -0.26 + i * 0.24), Vector3(-20, 0, 0), Vector3(1.0, 0.85, 0.75))
		p("body", Kit.loft([[Vector3(0, 0, 0), r * 1.03, r * 0.8], [Vector3(0, 0.03, 0), r * 0.98, r * 0.76]], 12), accent.darkened(0.2), Vector3(0, 0.22 - k * 0.34, -0.20 + i * 0.24), Vector3(68, 0, 0))
	for i in 3:
		for s: float in [-1.0, 1.0]:
			bar("body", Vector3(s * 0.22, 0.02 - i * 0.06, i * 0.22), Vector3(s * 0.48, -0.10, i * 0.22 + 0.04), 0.045, body.darkened(0.3))
			bar("body", Vector3(s * 0.48, -0.10, i * 0.22 + 0.04), Vector3(s * 0.52, -0.54, i * 0.22 + 0.10), 0.04, body.darkened(0.3), 0.0, 0.015)
	p("head", ball(0.23), mask, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1.15))
	p("head", ball(0.235), body.darkened(0.15), Vector3(0, 0.05, 0.05), Vector3.ZERO, Vector3(1.03, 0.85, 1.05))
	look_eyes("head", Color(1.0, 0.35, 0.15), Vector3(0, 0.05, -0.22), 0.09, 0.04)
	for s: float in [-1.0, 1.0]:
		p("head", spike(0.16, 0.035), accent, Vector3(s * 0.08, -0.12, -0.22), Vector3(-130, 0, s * 20))
	for s: String in ["r", "l"]:
		p("arm_" + s, Kit.limb(0.36, 0.11, 0.10), body)
		p("arm_" + s, ball(0.13), body.darkened(0.2), Vector3(0, -0.38, 0))
		for i in 3:
			p("arm_" + s, Kit.loft([[Vector3(0, 0, 0), 0.05, 0.03], [Vector3(0, 0.30, -0.05), 0, 0]], 6), accent, Vector3((i - 1) * 0.09, -0.42, -0.05), Vector3(-160 , 0, -(i - 1) * 16), Vector3.ONE, 0.2)
	for i in 7:
		var a := i * TAU / 7.0
		var r := 0.30 if i else 0.0
		p("mound", Kit.loft([[Vector3(0, -0.1, 0), 0.52, 0.52], [Vector3(0, 0.12, 0), 0.32, 0.32], [Vector3(0, 0.30, 0), 0.03, 0.03]], 8), body.lightened(0.12 * (i % 2)), Vector3(sin(a) * r, 0, cos(a) * r), Vector3(0, i * 40, 0), Vector3(0.9, 0.8 if i else 1.2, 0.9))


func act_burrower(delta: float, v: Vector3) -> void:
	var hid: bool = foe.is_buried()
	j.root.visible = not hid
	j.mound.visible = hid
	if hid:
		var w := _wind()
		j.mound.position = Vector3(sin(_t * 50.0) * 0.06 * w, 0, 0)
		j.mound.scale = Vector3(1, 0.8 + 1.1 * w + 0.1 * sin(_t * 20.0), 1)
		return
	var up := 0.0
	if foe.ai == foe.AI.ATTACK:
		up = sin(clampf(foe._t / 0.3, 0.0, 1.0) * PI)
	var b: Node3D = j.body
	b.position.y = 0.55 + up * 0.95
	b.rotation.x = up * 0.9 + (sin(_t * 9.0) * 0.05 if foe.ai == foe.AI.RECOVER else 0.0)
	j.head.rotation.x = -up * 0.3 + sin(_t * 3.0) * 0.08
	var reach := 1.0 + up * 1.4 + sin(_t * 4.0) * 0.1
	j.arm_r.rotation = Vector3(reach, 0, 0.35)
	j.arm_l.rotation = Vector3(reach + 0.15 * sin(_t * 4.0 + 1.0), 0, -0.35)
	lit = 1.0 + up
	if v == Vector3.INF or delta < 0.0:
		return


# --- Leerenbrut ------------------------------------------------------------

func bones_brood() -> void:
	jo("body", "root", Vector3.ZERO)
	for i in 6:
		jo("foot%d" % i, "root", Vector3(sin(i * TAU / 6.0 + 0.5) * 0.34, 0.24, cos(i * TAU / 6.0 + 0.5) * 0.34))


func make_brood(body: Color, accent: Color, mask: Color) -> void:
	p("body", ball(0.56), body, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3(1, 0.92, 1))
	p("body", ball(0.40), body.darkened(0.15), Vector3(0.12, 0.44, 0.30))
	p("body", ball(0.38), body.lightened(0.05), Vector3(0, 0.86, -0.16))
	p("body", ball(0.24), body.darkened(0.1), Vector3(-0.36, 0.72, 0.14))
	for q: Array in [[0.16, 0.98, -0.40, 0.085], [-0.14, 0.92, -0.46, 0.105], [0.32, 0.80, -0.36, 0.055], [-0.36, 0.72, -0.34, 0.06], [0.02, 1.16, -0.26, 0.05], [0.50, 0.62, -0.10, 0.05]]:
		p("body", ball(q[3]), Color(0.95, 0.92, 0.9), Vector3(q[0], q[1], q[2]))
		p("body", ball(q[3] * 0.66), accent, Vector3(q[0] * 1.03, q[1], q[2] - q[3] * 0.55), Vector3.ZERO, Vector3.ONE, 1.0)
	p("body", ball(0.20), Color(0.05, 0.0, 0.05), Vector3(0, 0.56, -0.42), Vector3.ZERO, Vector3(1.2, 0.75, 0.8))
	for i in 6:
		var x := (i - 2.5) * 0.075
		p("body", spike(0.12, 0.035), mask, Vector3(x, 0.69 - absf(x) * 0.25, -0.54), Vector3(180, 0, 0))
		p("body", spike(0.10, 0.03), mask, Vector3(x, 0.42 + absf(x) * 0.25, -0.54))
	for i in 3:
		var a := 1.6 + i * 1.5
		p("body", ball(0.13), accent, Vector3(sin(a) * 0.46, 0.50, cos(a) * 0.46), Vector3.ZERO, Vector3.ONE, 0.55)
	for i in 6:
		p("foot%d" % i, Kit.limb(0.24, 0.11, 0.08), body.darkened(0.3))


func act_brood(_delta: float, _v: Vector3) -> void:
	var s := 1.0 if foe.type_key == "brood" else 0.52
	var sq := 1.0 + sin(_t * (7.0 if s > 0.8 else 13.0)) * 0.07 - 0.25 * _wind()
	if foe.ai == foe.AI.ATTACK:
		sq = 1.2
	j.root.scale = Vector3.ONE * s
	j.body.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	for i in 6:
		j["foot%d" % i].rotation.x = sin(_t * 14.0 + i * 2.0) * (0.6 if foe.ai == foe.AI.CHASE else 0.12)
	lit = 1.0 + 2.0 * _wind()


# --- Flutschlinger ---------------------------------------------------------

func bones_grabber() -> void:
	jo("body", "root", Vector3.ZERO)
	jo("eye", "body", Vector3(0, 0.74, 0))
	for i in 9:
		for k in 4:
			jo("t%d_%d" % [i, k], "body" if k == 0 else "t%d_%d" % [i, k - 1], Vector3(sin(i * TAU / 9.0) * 0.34, 0.92, cos(i * TAU / 9.0) * 0.34) if k == 0 else Vector3(0, 0.19, 0))


func make_grabber(body: Color, accent: Color, mask: Color) -> void:
	p("body", Kit.loft([[Vector3(0, 0, 0), 1.15, 1.15], [Vector3(0, 0.035, 0), 1.05, 1.05], [Vector3(0, 0.06, 0), 0.7, 0.7]], 22), body.lightened(0.05))
	p("body", Kit.loft([[Vector3(0, 0.02, 0), 0.82, 0.82], [Vector3(0, 0.30, 0), 0.55, 0.55], [Vector3(0, 0.75, 0), 0.52, 0.52], [Vector3(0, 1.02, 0), 0.36, 0.36], [Vector3(0, 1.08, 0), 0.05, 0.05]], 18), body)
	for i in 11:
		var a := (i - 5) * 0.17
		p("body", spike(0.13, 0.04), mask, Vector3(sin(a) * 0.55, 0.40, -cos(a) * 0.55), Vector3(180 if i % 2 else 0, 0, 0))
	p("eye", ball(0.24), mask, Vector3(0, 0, -0.40))
	p("eye", ball(0.13), accent, Vector3(0, 0, -0.55), Vector3.ZERO, Vector3.ONE, 0.6)
	p("eye", ball(0.07), Color(0.0, 0.08, 0.12), Vector3(0, 0, -0.645), Vector3.ZERO, Vector3(0.6, 1.3, 0.6))
	for i in 9:
		for k in 4:
			p("t%d_%d" % [i, k], Kit.limb(0.20, 0.075 - k * 0.013, 0.085 - k * 0.013), body.lightened(0.12), Vector3(0, 0.19, 0))
		p("t%d_3" % i, ball(0.055), accent, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, 0.7)


func act_grabber(_delta: float, _v: Vector3) -> void:
	var w := _wind()
	for i in 9:
		var a := i * TAU / 9.0
		for k in 4:
			var s := sin(_t * (3.0 + 6.0 * w) + i * 0.8 + k * 0.7) * 0.25
			j["t%d_%d" % [i, k]].rotation = Vector3(cos(a) * (0.16 + s), 0, -sin(a) * (0.16 + s))
	j.eye.rotation.y = sin(_t * 1.3) * 0.12
	j.body.scale = Vector3(1, 1.0 + sin(_t * 3.0) * 0.03 - w * 0.12, 1)
	lit = 1.0 + 2.0 * w


# --- Sonnenspiegel ---------------------------------------------------------

func bones_turret() -> void:
	jo("head", "root", Vector3(0, 1.50, 0))
	jo("rim", "head", Vector3.ZERO)


func make_turret(body: Color, accent: Color, mask: Color) -> void:
	for i in 3:
		var a := i * TAU / 3.0
		bar("root", Vector3(0, 0.95, 0), Vector3(sin(a) * 0.52, 0, cos(a) * 0.52), 0.07, body.darkened(0.3), 0.0, 0.05)
	bar("root", Vector3(0, 0.85, 0), Vector3(0, 1.10, 0), 0.10, body.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		bar("root", Vector3(0, 1.05, 0), Vector3(s * 0.62, 1.25, 0), 0.05, body.darkened(0.2))
		bar("root", Vector3(s * 0.62, 1.25, 0), Vector3(s * 0.62, 1.55, 0), 0.05, body.darkened(0.2))
	# Scheibe, schaut nach -Z
	p("head", Kit.loft([[Vector3(0, -0.10, 0), 0.40, 0.40], [Vector3(0, -0.02, 0), 0.54, 0.54], [Vector3(0, 0.08, 0), 0.54, 0.54], [Vector3(0, 0.10, 0), 0.44, 0.44]], 22), body, Vector3.ZERO, Vector3(-90, 0, 0))
	p("head", ball(0.42), mask, Vector3(0, 0, -0.06), Vector3.ZERO, Vector3(1, 1, 0.25), 0.25)
	p("head", ball(0.16), accent, Vector3(0, 0, -0.14), Vector3.ZERO, Vector3(1, 1, 0.5), 1.0)
	p("head", ball(0.07), Color(0.15, 0.05, 0.0), Vector3(0, 0, -0.21), Vector3.ZERO, Vector3(1, 1, 0.5))
	for i in 10:
		var a := i * TAU / 10.0
		p("rim", spike(0.24, 0.10), accent, Vector3(sin(a) * 0.50, cos(a) * 0.50, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3(1, 1, 0.5), 0.2)


func act_turret(_delta: float, _v: Vector3) -> void:
	var h: Node3D = j.head
	var f: float = foe.facing
	var up := asin(clampf(-sin(foe._aim_ang), -1.0, 1.0))
	h.rotation.x = up
	h.rotation.y = 0.0 if cos(foe._aim_ang) * f >= 0.0 else PI
	j.rim.rotation.z = _t * (0.3 + 3.0 * _wind())
	lit = 1.0 + 3.0 * _wind() + (3.0 if foe.ai == foe.AI.ATTACK else 0.0)


# --- Helfer der Bosse ------------------------------------------------------

func bones_sunorb() -> void:
	jo("body", "root", Vector3(0, 0.46, 0))


func make_sunorb(body: Color, accent: Color, mask: Color) -> void:
	p("body", ball(0.32), body, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.5)
	p("body", ball(0.20), mask, Vector3(0, 0, -0.18), Vector3.ZERO, Vector3.ONE, 0.8)
	for i in 14:
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var a := i * 2.4
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		bar("body", d * 0.30, d * 0.62, 0.06, accent, 0.9, 0.0)


func act_sunorb(delta: float, _v: Vector3) -> void:
	j.body.rotate_y(delta * 1.4)
	j.body.rotate_x(delta * 0.8)
	j.body.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 6.0))
	lit = 1.5


func bones_shard() -> void:
	jo("body", "root", Vector3(0, 0.40, 0))


func make_shard(_body: Color, accent: Color, mask: Color) -> void:
	p("body", Kit.loft([[Vector3(0, -0.32, 0), 0, 0], [Vector3(0, -0.05, 0.02), 0.22, 0.06], [Vector3(0.05, 0.12, 0), 0.18, 0.06], [Vector3(0.10, 0.46, 0), 0, 0]], 5), mask)
	p("body", ball(0.07), accent, Vector3(0.02, 0.05, -0.05), Vector3.ZERO, Vector3(1.4, 0.7, 0.8), 1.0)
	bar("body", Vector3(0.12, 0.25, -0.04), Vector3(-0.02, -0.18, -0.05), 0.012, Color(0.1, 0.05, 0.1))


func act_shard(delta: float, _v: Vector3) -> void:
	j.body.rotation.z += delta * (14.0 if foe.ai == foe.AI.ATTACK else 1.2)
	j.body.rotation.y = sin(_t * 2.0) * 0.6
	j.body.position.y = 0.40 + sin(_t * 5.0) * 0.06
	lit = 1.0 + 2.0 * _wind()
