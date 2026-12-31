class_name Scenery
extends RefCounted
## Bauten und Dinge neben dem Weg, je Region: Häuser, Laternen, Zäune, Zelte,
## Tempel, Speicher, Säulen, Kristalle. Alles steht im Ursprung, vorn ist +Z,
## Maße in Metern. Was einmal gebaut ist, wird danach nur noch kopiert.

const STONE := Color(0.50, 0.48, 0.55)
const TIMBER := Color(0.27, 0.16, 0.13)
const RED := Color(0.72, 0.18, 0.14)

var look: WorldLook
var warped := false
var b: SolidBrush
var _made := {}
var _fire: ShaderMaterial
var _flames: Array = []
var _lamps: Array = []
static var _quad: QuadMesh
## Stoff der nächsten Teile (Surfaces), -1 = aus der Farbe.
var stuff := -1
## Karten mit Laub: Name -> [Ecken, Normalen, UV, Farben, Zufall, Bruchstück].
var _cards := {}


func _init(l: WorldLook) -> void:
	look = l
	_fire = ShaderMaterial.new()
	_fire.shader = preload("res://assets/shaders/fire.gdshader")
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.center_offset = Vector3(0, 0.5, 0)


## Eine Kopie von `make` (Name einer Funktion hier) in der Ausführung n.
func put(root: Node3D, make: String, n: int, at: Vector3, yaw := 0.0, k := 1.0) -> Node3D:
	var key := "%s%d%s" % [make, n, warped]
	if not _made.has(key):
		b = SolidBrush.new()
		_flames = []
		_lamps = []
		_cards = {}
		stuff = -1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		call(make, n, rng)
		var node := b.bake(look.solid, look.light, look.glow)
		_leaves_on(node)
		for f: Array in _flames:
			var q := MeshInstance3D.new()
			q.mesh = _quad
			q.material_override = _fire
			q.position = f[0]
			q.scale = Vector3(f[1], f[2], 1)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.set_instance_shader_parameter("seed", rng.randf() * 50.0)
			node.add_child(q)
		_made[key] = [node, _lamps]
	var out: Node3D = _made[key][0].duplicate()
	out.position = at
	out.rotation.y = yaw
	out.scale = Vector3.ONE * k
	root.add_child(out)
	look.ruins.add(out, make, {"ground": -9.0 / k if make in ["warehouse"] else (-70.0 if make == "island" else 0.0)})
	for l: Array in _made[key][1]:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.omni_attenuation = 1.2
		o.position = l[0]
		o.distance_fade_enabled = true
		o.distance_fade_begin = 22.0
		o.distance_fade_length = 6.0
		out.add_child(o)
	return out


func clear() -> void:
	for k: String in _made:
		_made[k][0].free()
	_made.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for k: String in _made:
			if is_instance_valid(_made[k][0]):
				_made[k][0].free()


# --- Bausteine -------------------------------------------------------------

func c_(c: Color) -> Color:
	return look._art._void(c) if warped else c


func _kind(c: Color) -> int:
	return stuff if stuff >= 0 else (Surfaces.WOOD if c == RED else Surfaces.guess(c))


func box(at: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	b.kind = _kind(c)
	c = c_(c)
	b.at = Transform3D(Basis.from_euler(rot * (PI / 180.0)), at)
	b.block(-size * 0.5, size * 0.5, c.lightened(0.06), c)
	b.at = Transform3D.IDENTITY
	b.kind = -1


func loft(rings: Array, seg: int, c: Color, at := Vector3.ZERO, rot := Vector3.ZERO, size := Vector3.ONE) -> void:
	_round(rings, seg, c, Transform3D(Basis.from_euler(rot * (PI / 180.0)) * Basis.from_scale(size), at), 0.04)


## Runde Körper: auf dem PC feiner unterteilt und mit weichen Kanten.
func _round(rings: Array, seg: int, c: Color, xf: Transform3D, shade: float) -> void:
	b.kind = _kind(c)
	if seg == 7 and WorldLook.fine:
		seg = 14
	# Lange Körper in Abschnitte teilen: so brechen sie auch.
	var parts := []
	var wide := 0.0
	var sy := xf.basis.y.length()
	for i in rings.size():
		var r: Array = rings[i]
		wide = maxf(wide, maxf(r[1], r[2]) * xf.basis.x.length())
		if i > 0:
			var p: Array = rings[i - 1]
			var n := int((r[0] as Vector3).distance_to(p[0]) * sy / 1.3)
			for k in n:
				var q := (k + 1.0) / (n + 1.0)
				parts.append([(p[0] as Vector3).lerp(r[0], q), lerpf(p[1], r[1], q), lerpf(p[2], r[2], q)])
		parts.append(r)
	var m := Kit.loft(parts, seg)
	var arr := m.surface_get_arrays(0)
	var real := seg * 2 if seg >= 8 and seg < 20 and WorldLook.fine else seg
	b.body(m.get_faces(), c_(c), xf, shade, arr[Mesh.ARRAY_NORMAL] if seg >= 7 and arr[Mesh.ARRAY_INDEX] == null else PackedVector3Array(), true, real * 2 if wide < 0.6 else 4)
	b.kind = -1


## Eine Karte mit Laub. `up` ist ihre Länge ab `at`, `wide` ihre halbe Breite.
func card(kind: String, at: Vector3, up: Vector3, wide: Vector3, n: Vector3, c: Color, sway: float) -> void:
	if not _cards.has(kind):
		_cards[kind] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedVector2Array(), PackedFloat32Array()]
	var t: Array = _cards[kind]
	c = c_(c)
	var mid := at + up * 0.5
	var seed_ := float((t[0] as PackedVector3Array).size() % 997)
	for q: Array in [[-1, 0], [1, 1], [1, 0], [-1, 0], [-1, 1], [1, 1]]:
		t[0].append(at + wide * q[0] + up * q[1])
		t[1].append(n)
		t[2].append(Vector2(q[0] * 0.5 + 0.5, 1.0 - q[1]))
		t[3].append(Color(c, sway * (0.4 + 0.6 * q[1])))
		t[4].append(Vector2(0, seed_))
		t[5].append_array(PackedFloat32Array([mid.x, mid.y, mid.z, 0.1]))


func _leaves_on(node: Node3D) -> void:
	for k: String in _cards:
		var t: Array = _cards[k]
		var mi := MeshInstance3D.new()
		mi.mesh = SolidBrush.mesh_of(t[0], t[1], t[3], t[2], t[4], t[5])
		mi.material_override = look.leaf[k]
		mi.name = "leaf_" + k
		node.add_child(mi)


func post(at: Vector3, h: float, r: float, c: Color, top := -1.0, seg := 8) -> void:
	loft([[Vector3.ZERO, r, r], [Vector3(0, h, 0), r if top < 0.0 else top, r if top < 0.0 else top]], seg, c, at)


func bar(p: Vector3, q: Vector3, r: float, c: Color) -> void:
	var d := q - p
	var axis := Vector3.UP.cross(d.normalized())
	var bs := Basis.IDENTITY if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(d))
	_round([[Vector3.ZERO, r, r], [Vector3(0, d.length(), 0), r, r]], 7, c, Transform3D(bs, p), 0.04)


func halo(at: Vector3, r: float, c: Color) -> void:
	b.glows.append([at, r, c])


func rock(at: Vector3, r: Vector3, c: Color, turn := 0.0) -> void:
	var was := stuff
	if stuff < 0:
		stuff = Surfaces.GRASS if c.g > c.r and c.g > c.b else (Surfaces.ROCK if r.x > 0.2 else -1)
	if r.x < 0.3 or stuff == Surfaces.GRASS:
		loft([[Vector3(0, -0.6, 0), 0.7, 0.7], [Vector3(0.08, -0.1, 0), 1.0, 0.92], [Vector3(-0.1, 0.45, 0.05), 0.78, 0.85], [Vector3(0.05, 0.9, 0), 0.32, 0.35]], 7, c, at, Vector3(0, turn, 0), r)
	else:
		_boulder(at, r, c, turn)
	stuff = was


## Ein Findling: Kugel mit Beulen und abgeschlagenen Flächen.
func _boulder(at: Vector3, r: Vector3, c: Color, turn: float) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 26 if WorldLook.fine else 12
	s.rings = 14 if WorldLook.fine else 7
	var f := s.get_faces()
	var no := FastNoiseLite.new()
	no.seed = int(at.x * 37.0 + turn * 11.0 + r.x * 91.0) & 0xffff
	no.frequency = 0.9
	no.fractal_octaves = 4
	var cuts := []
	for i in 7:
		cuts.append([Vector3(no.get_noise_1d(i * 7.7), no.get_noise_1d(i * 3.1 + 50.0) * 0.8 + 0.1, no.get_noise_1d(i * 5.3 + 90.0)).normalized(), 0.68 + 0.16 * absf(no.get_noise_1d(i * 2.0 + 7.0)) * 2.0])
	for i in f.size():
		var p := f[i].normalized()
		var l := 0.96 + no.get_noise_3dv(p * 1.3) * 0.42
		for q: Array in cuts:
			var d := p.dot(q[0])
			if d > 0.05:
				l = minf(l, q[1] / d)
		f[i] = p * l
	b.kind = _kind(c) if stuff >= 0 else Surfaces.ROCK
	# Nach Achteln ordnen: in solchen Schalen zerspringt er.
	var eighth: Array[PackedVector3Array] = []
	for i in 8:
		eighth.append(PackedVector3Array())
	for i in range(0, f.size(), 3):
		var m := f[i] + f[i + 1] + f[i + 2]
		eighth[int(m.x + m.y * 0.3 > 0.0) + 2 * int(m.y - m.z * 0.2 > 0.0) + 4 * int(m.z + m.x * 0.25 > 0.0)].append_array(f.slice(i, i + 3))
	for g in eighth:
		if not g.is_empty():
			b.body(g, c_(c), Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_scale(r), at), 0.0, PackedVector3Array(), true, g.size())
	b.kind = -1


# --- Bäume und Büsche ------------------------------------------------------

## 0 bis 4 Nadelbäume, 5 bis 8 Laubbäume.
func tree(n: int, rng: RandomNumberGenerator) -> void:
	stuff = Surfaces.BARK
	var bark := Color(0.36, 0.29, 0.23)
	if n < 5:
		var h := rng.randf_range(9.0, 14.0)
		var r := h * 0.028
		loft([[Vector3(0, -0.2, 0), r * 1.9, r * 1.8], [Vector3(0, 0.35, 0), r * 1.25, r * 1.2], [Vector3(0.05, h * 0.4, 0), r * 0.85, r * 0.85], [Vector3(0, h * 0.98, 0), 0.02, 0.02]], 9, bark)
		_roots(r, bark, rng)
		var leaf := Color(0.40, 0.50, 0.30).lerp(Color(0.32, 0.46, 0.34), rng.randf())
		var rows := 15 if WorldLook.fine else 9
		for i in rows:
			var q := i / float(rows - 1)
			var y := h * lerpf(0.17, 0.95, q)
			var l := h * 0.27 * pow(1.0 - q, 0.72) + 0.5
			var m := maxi(4, int((8.0 if WorldLook.fine else 6.0) * (1.0 - q * 0.45)))
			for k in m:
				var a := (k + rng.randf() * 0.5) * TAU / m + i * 0.7
				var d := Vector3(cos(a), 0, sin(a))
				var ln := l * rng.randf_range(0.8, 1.12)
				var up := (d + Vector3(0, lerpf(-0.42, 0.35, q) + rng.randf_range(-0.12, 0.12), 0)) * ln
				var wide := Vector3(-d.z, rng.randf_range(-0.25, 0.25), d.x) * ln * 0.40
				var c := leaf.darkened(rng.randf() * 0.3 + (1.0 - q) * 0.12)
				card("needles", Vector3(0, y, 0), up, wide, (d * 0.7 + Vector3.UP).normalized(), c, 0.5)
				if WorldLook.fine:
					card("needles", Vector3(0, y - 0.1, 0) + up * 0.12, up * 0.86 + Vector3(0, -0.26 * ln, 0), wide.cross(up).normalized() * ln * 0.26, d, c.darkened(0.2), 0.5)
		for k in 3:
			var a := k * TAU / 3.0
			card("needles", Vector3(0, h * 0.86, 0), Vector3(0, h * 0.17, 0), Vector3(cos(a), 0, sin(a)) * h * 0.05, Vector3.UP, leaf, 0.6)
	else:
		var h := rng.randf_range(6.5, 9.5)
		var r := h * 0.038
		var lean := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
		loft([[Vector3(0, -0.2, 0), r * 2.0, r * 1.8], [Vector3(0, 0.35, 0), r * 1.2, r * 1.15], [lean * 0.4 + Vector3(0, h * 0.3, 0), r * 0.9, r * 0.9], [lean + Vector3(0, h * 0.62, 0), r * 0.5, r * 0.5]], 9, bark)
		_roots(r, bark, rng)
		var leaf := Color(0.46, 0.56, 0.26).lerp(Color(0.60, 0.56, 0.24), rng.randf() * 0.8)
		var balls := []
		var arms := 6
		for i in arms:
			var a := (i + rng.randf() * 0.6) * TAU / arms
			var from := lean * rng.randf_range(0.5, 0.95) + Vector3(0, h * rng.randf_range(0.36, 0.6), 0)
			var to := from + Vector3(cos(a) * h * 0.26, h * rng.randf_range(0.10, 0.26), sin(a) * h * 0.26)
			var mid := (from + to) * 0.5 + Vector3(0, -0.2, 0)
			bar(from, mid, r * 0.36, bark)
			bar(mid, to, r * 0.24, bark)
			balls.append([to, h * rng.randf_range(0.17, 0.23)])
		balls.append([lean + Vector3(0, h * 0.82, 0), h * 0.24])
		balls.append([lean + Vector3(0, h * 0.62, 0), h * 0.22])
		_crown(balls, leaf, 26 if WorldLook.fine else 11, rng)
	stuff = -1


func _roots(r: float, c: Color, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var a := i * TAU / 5.0 + rng.randf() * 0.6
		var d := Vector3(cos(a), 0, sin(a))
		bar(d * r * 0.7 + Vector3(0, r * 1.1, 0), d * r * rng.randf_range(3.0, 4.6) + Vector3(0, -0.08, 0), r * 0.34, c)


func _crown(balls: Array, leaf: Color, n: int, rng: RandomNumberGenerator) -> void:
	var mid := Vector3.ZERO
	for q: Array in balls:
		mid += q[0] / balls.size()
	for q: Array in balls:
		var r: float = q[1]
		for i in n:
			var d := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.15, rng.randfn()).normalized()
			var p: Vector3 = q[0] + d * r * rng.randf_range(0.45, 0.95)
			var u := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var w := u.cross(d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.5).normalized()
			var s := r * rng.randf_range(0.75, 1.1)
			var n2 := ((p - mid).normalized() + Vector3(0, 0.45, 0)).normalized()
			var c := leaf.darkened(rng.randf() * 0.3 + 0.32 * clampf(0.5 - d.y * 0.5, 0.0, 1.0)).lerp(Color(0.66, 0.58, 0.22), rng.randf() * 0.18)
			card("leaves", p - u * s, u * s * 2.0, w * s, n2, c, 0.7)


func shrub(_n: int, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(0.5, 0.9)
	_crown([[Vector3(0, r * 0.6, 0), r], [Vector3(r * 0.8, r * 0.4, 0.1), r * 0.7]], Color(0.42, 0.50, 0.24), 16 if WorldLook.fine else 7, rng)


# --- Dächer (Aschenheim, auch Tempel und Speicher) -------------------------

## Geschwungenes Satteldach, First entlang x.
func roof(size: Vector3, y: float, c: Color, ribs := true, z0 := 0.0) -> void:
	c = c_(c)
	b.kind = Surfaces.TILE
	var hx := size.x * 0.5 + 0.75
	var hz := size.z * 0.5 + 0.95
	var prof: Array[Vector2] = []
	for i in 6:
		var k := i / 5.0
		prof.append(Vector2(hz * (1.0 - k), size.y * pow(k, 1.45) - 0.12 + 0.22 * pow(1.0 - k, 3.0)))
	var t := 0.2
	for s: float in [1.0, -1.0]:
		var q := func(x: float, p: Vector2, dy: float) -> Vector3: return Vector3(x, y + p.y - dy, z0 + p.x * s)
		for i in 5:
			var a := prof[i]
			var e := prof[i + 1]
			_quad4(q.call(-hx, a, 0), q.call(hx, a, 0), q.call(hx, e, 0), q.call(-hx, e, 0), c.lightened(0.03 * (i % 2)), s > 0.0)
			_quad4(q.call(-hx, a, t), q.call(hx, a, t), q.call(hx, e, t), q.call(-hx, e, t), c.darkened(0.4), s < 0.0)
			for x: float in [hx, -hx]:
				_quad4(q.call(x, a, t), q.call(x, e, t), q.call(x, e, 0), q.call(x, a, 0), c.darkened(0.3), (x > 0.0) != (s > 0.0))
				var gx := signf(x) * size.x * 0.5
				if i > 0:
					var g := Color(c.darkened(0.15))
					_quad4(Vector3(gx, y - 0.1, z0 + a.x * s), Vector3(gx, y - 0.1, z0 + e.x * s), Vector3(gx, y + e.y - 0.1, z0 + e.x * s), Vector3(gx, y + a.y - 0.1, z0 + a.x * s), g, (x > 0.0) != (s > 0.0))
		_quad4(q.call(-hx, prof[0], t), q.call(hx, prof[0], t), q.call(hx, prof[0], 0), q.call(-hx, prof[0], 0), c.darkened(0.35), s > 0.0)
		if ribs:
			var n := int(hx * 2.0 / 0.62)
			for i in n + 1:
				var x := lerpf(-hx + 0.05, hx - 0.05, float(i) / n)
				for k in 5:
					var m := (prof[k] + prof[k + 1]) * 0.5
					var d := prof[k + 1] - prof[k]
					b.at = Transform3D(Basis(Vector3.RIGHT, atan2(d.y, -d.x) * 1.0 if s > 0.0 else atan2(d.y, d.x)), Vector3(x, y + m.y + 0.03, z0 + m.x * s))
					var l := d.length() * 0.51
					b.block(Vector3(-0.05, -0.05, -l), Vector3(0.05, 0.05, l), c.darkened(0.12), c.darkened(0.2))
			b.at = Transform3D.IDENTITY
	b.block(Vector3(-hx - 0.15, y + size.y - 0.2, z0 - 0.17), Vector3(hx + 0.15, y + size.y + 0.12, z0 + 0.17), c.darkened(0.1), c.darkened(0.3))
	b.kind = -1


## Viereck; lange werden quer geteilt, damit sie in Stücken brechen.
func _quad4(p: Vector3, q: Vector3, r: Vector3, s: Vector3, c: Color, front: bool) -> void:
	var n := roundi(p.distance_to(q) / SolidBrush.shard)
	if n > 1:
		for i in n:
			var k := i / float(n)
			var m := (i + 1) / float(n)
			_quad4(p.lerp(q, k), p.lerp(q, m), s.lerp(r, m), s.lerp(r, k), c, front)
		return
	b.begin()
	_quad5(p, q, r, s, c, front)
	b.end(0.12)


func _quad5(p: Vector3, q: Vector3, r: Vector3, s: Vector3, c: Color, front: bool) -> void:
	if front:
		b._t(p, r, q, c, c, c)
		b._t(p, s, r, c, c, c)
	else:
		b._t(p, q, r, c, c, c)
		b._t(p, r, s, c, c, c)


func _front(size: Vector3, wall: Color, wood: Color, glow: Color, lit: bool, cloth: Color) -> void:
	var f := size.z * 0.5
	var top := 0.45 + size.y
	for s: float in [1.0, -1.0]:
		for x: float in [-0.5, -0.17, 0.17, 0.5]:
			box(Vector3(x * size.x, 0.45 + size.y * 0.5, f * s), Vector3(0.2, size.y, 0.2), wood)
		for y: float in [0.55, 0.45 + size.y * 0.62, top - 0.1]:
			box(Vector3(0, y, f * s), Vector3(size.x + 0.15, 0.16, 0.17), wood)
		for q: float in [-1.0, 1.0]:
			var win := Vector3(q * size.x * 0.335, 0.45 + size.y * 0.42, (f + 0.04) * s)
			box(win, Vector3(size.x * 0.21, size.y * 0.3, 0.06), glow if lit else Color(0.20, 0.19, 0.27))
			for k in 3:
				box(win + Vector3((k - 1) * size.x * 0.06, 0, 0.05 * s), Vector3(0.05, size.y * 0.3, 0.05), wood)
			box(win + Vector3(0, 0, 0.05 * s), Vector3(size.x * 0.21, 0.05, 0.05), wood)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.5, 0.0, 0.5]:
			box(Vector3(x * size.x * 0.5, 0.45 + size.y * 0.5, z * size.z), Vector3(0.18, size.y, 0.2), wood)
		box(Vector3(x * size.x * 0.5, 0.45 + size.y * 0.62, 0), Vector3(0.16, 0.16, size.z), wood)
	box(Vector3(0, 0.5 + size.y * 0.3, f + 0.05), Vector3(size.x * 0.26, size.y * 0.58, 0.1), wood.darkened(0.3))
	box(Vector3(0, 0.45 + size.y * 0.62 - 0.2, f + 0.13), Vector3(size.x * 0.27, 0.5, 0.04), cloth.darkened(0.05))
	if lit:
		halo(Vector3(size.x * 0.335, 0.45 + size.y * 0.42, f + 0.25), 1.5, Color(1.0, 0.6, 0.25, 0.22))
		halo(Vector3(-size.x * 0.335, 0.45 + size.y * 0.42, f + 0.25), 1.5, Color(1.0, 0.6, 0.25, 0.22))
	wall = wall


func house(n: int, rng: RandomNumberGenerator) -> void:
	var burning := n % 4 == 1 and not (StageData.village or StageData.prologue)
	var upper := n % 3 == 0
	var size := Vector3(rng.randf_range(5.4, 7.0), rng.randf_range(2.9, 3.5), rng.randf_range(4.4, 5.2))
	var wall := Color(0.68, 0.58, 0.51).darkened(0.32 if burning else rng.randf() * 0.18)
	box(Vector3(0, 0.22, 0), Vector3(size.x + 0.4, 0.45, size.z + 0.4), STONE.darkened(0.25))
	stuff = Surfaces.PLASTER
	box(Vector3(0, 0.45 + size.y * 0.5, 0), size, wall)
	stuff = -1
	_front(size, wall, TIMBER, Color(1.0, 0.62, 0.24) if burning else Color(1.0, 0.80, 0.46), burning or n % 2 == 0, RED if n % 3 != 2 else Color(0.24, 0.32, 0.52))
	var top := 0.45 + size.y
	var tile := Color(0.27, 0.28, 0.42).lightened(rng.randf() * 0.06)
	if upper:
		roof(Vector3(size.x, 0.9, size.z), top, tile)
		var up := Vector3(size.x * 0.66, size.y * 0.62, size.z * 0.62)
		stuff = Surfaces.PLASTER
		box(Vector3(0, top + 0.45 + up.y * 0.5, 0), up, wall)
		stuff = -1
		box(Vector3(0, top + 0.65 + up.y * 0.5, up.z * 0.5), Vector3(up.x * 0.7, up.y * 0.36, 0.08), Color(1.0, 0.76, 0.42))
		for q in 6:
			box(Vector3((q - 2.5) * up.x * 0.14, top + 0.65 + up.y * 0.5, up.z * 0.5 + 0.05), Vector3(0.06, up.y * 0.4, 0.06), TIMBER)
		roof(Vector3(up.x, 1.7, up.z), top + 0.45 + up.y, tile)
	else:
		roof(Vector3(size.x, 2.2, size.z), top, tile)
	if burning:
		for q in 5:
			_flames.append([Vector3(rng.randf_range(-0.42, 0.42) * size.x, top + rng.randf_range(0.1, 1.2), rng.randf_range(-0.1, 0.42) * size.z), rng.randf_range(1.8, 3.2), rng.randf_range(2.6, 4.6)])
		_lamps.append([Vector3(0, top - 0.4, size.z * 0.5 + 2.2), Color(1.0, 0.45, 0.16), 2.4, 11.0])
		halo(Vector3(0, top + 1.6, size.z * 0.3), 4.5, Color(1.0, 0.4, 0.12, 0.3))


## Dunkle Häuser der zweiten Reihe: nur Umrisse und ein Licht.
func house_far(n: int, rng: RandomNumberGenerator) -> void:
	var size := Vector3(rng.randf_range(6, 9), rng.randf_range(3.5, 6.5), 6)
	var wall := Color(0.40, 0.32, 0.34)
	stuff = Surfaces.PLASTER
	box(Vector3(0, size.y * 0.5, 0), size, wall)
	stuff = -1
	for i in 3:
		if rng.randf() < 0.6:
			box(Vector3((i - 1) * size.x * 0.3, size.y * rng.randf_range(0.45, 0.75), size.z * 0.5 + 0.03), Vector3(0.8, 0.6, 0.06), Color(1.0, 0.66, 0.32))
	roof(Vector3(size.x, 2.4, size.z), size.y, Color(0.19, 0.19, 0.30), false)
	if n % 5 == 2 and not (StageData.village or StageData.prologue):
		for q in 2:
			_flames.append([Vector3(rng.randf_range(-0.4, 0.4) * size.x, size.y + 0.6, 0.5), 3.0, 4.6])


func lantern(n: int, _rng: RandomNumberGenerator) -> void:
	var st := STONE if n < 10 else Color(0.42, 0.50, 0.42)
	box(Vector3(0, 0.11, 0), Vector3(0.8, 0.22, 0.8), st)
	loft([[Vector3(0, 0.2, 0), 0.24, 0.24], [Vector3(0, 0.7, 0), 0.15, 0.15], [Vector3(0, 1.1, 0), 0.2, 0.2]], 8, st)
	box(Vector3(0, 1.17, 0), Vector3(0.62, 0.14, 0.62), st)
	var c := Color(1.0, 0.78, 0.42) if n < 10 else Color(0.80, 1.0, 0.55)
	box(Vector3(0, 1.44, 0), Vector3(0.40, 0.40, 0.40), c)
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.21, 0.21]:
			box(Vector3(x, 1.44, z), Vector3(0.08, 0.42, 0.08), st)
	loft([[Vector3(0, 1.62, 0), 0.52, 0.52], [Vector3(0, 1.74, 0), 0.46, 0.46], [Vector3(0, 1.98, 0), 0.13, 0.13], [Vector3(0, 2.16, 0), 0.06, 0.06]], 8, st)
	halo(Vector3(0, 1.44, 0), 1.3, Color(c, 0.35))
	_lamps.append([Vector3(0, 1.75, 0.5), c.lerp(Color(1.0, 0.62, 0.3), 0.4), 1.5, 6.5])


func fence(n: int, rng: RandomNumberGenerator) -> void:
	var c := TIMBER.lightened(0.06)
	for i in 3:
		box(Vector3((i - 1) * 2.1, 0.55, 0), Vector3(0.16, 1.15, 0.16), c, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-5, 5)))
	for i in 2:
		for y: float in [0.45, 0.88]:
			if n % 4 != 3 or i == 0:
				box(Vector3((i - 0.5) * 2.1, y, 0), Vector3(2.15, 0.09, 0.07), c.lightened(0.06), Vector3(0, 0, rng.randf_range(-3, 3)))


func crates(n: int, rng: RandomNumberGenerator) -> void:
	var one := func(at: Vector3, s: float, yaw: float) -> void:
		var r := Vector3(0, yaw, 0)
		box(at + Vector3(0, s * 0.5, 0), Vector3.ONE * s * 0.94, Color(0.52, 0.35, 0.23), r)
		var bs := Basis(Vector3.UP, deg_to_rad(yaw))
		for q: float in [-0.46, 0.46]:
			for w: float in [-0.46, 0.46]:
				box(at + bs * Vector3(0, s * (0.5 + q), s * w), Vector3(s, 0.1, 0.1), Color(0.38, 0.24, 0.16), r)
				box(at + bs * Vector3(s * q, s * 0.5, s * w), Vector3(0.1, s, 0.1), Color(0.38, 0.24, 0.16), r)
				box(at + bs * Vector3(s * q, s * (0.5 + w), 0), Vector3(0.1, 0.1, s), Color(0.38, 0.24, 0.16), r)
	one.call(Vector3.ZERO, 1.1, rng.randf_range(-20, 20))
	if n % 3 != 1:
		one.call(Vector3(1.25, 0, 0.15), 0.95, rng.randf_range(0, 40))
	if n % 2 == 0:
		one.call(Vector3(0.35, 1.1, 0), 0.8, rng.randf_range(-20, 20))
	barrel(Vector3(-1.0, 0, 0.3))
	if n % 3 == 2:
		barrel(Vector3(-1.1, 0, -0.65))


func barrel(at: Vector3) -> void:
	loft([[Vector3.ZERO, 0.36, 0.36], [Vector3(0, 0.5, 0), 0.46, 0.46], [Vector3(0, 1.0, 0), 0.36, 0.36]], 12, Color(0.50, 0.31, 0.20), at)
	for y: float in [0.2, 0.74]:
		loft([[Vector3.ZERO, 0.44, 0.44], [Vector3(0, 0.08, 0), 0.45, 0.45]], 12, Color(0.33, 0.33, 0.40), at + Vector3(0, y, 0))


func well(_n: int, _rng: RandomNumberGenerator) -> void:
	for r in 3:
		for i in 12:
			var a := TAU * (i + r * 0.5) / 12.0
			box(Vector3(sin(a), 0.15 + r * 0.31, cos(a)), Vector3(0.54, 0.3, 0.3), STONE if (i + r) % 3 else STONE.darkened(0.2), Vector3(0, rad_to_deg(a), 0))
	loft([[Vector3.ZERO, 0.88, 0.88], [Vector3(0, 0.02, 0), 0.88, 0.88]], 16, Color(0.10, 0.14, 0.24), Vector3(0, 0.55, 0))
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 1.05, 1.15, 0), Vector3(0.14, 2.3, 0.14), TIMBER.lightened(0.1))
	box(Vector3(0, 2.0, 0), Vector3(2.2, 0.12, 0.12), TIMBER.lightened(0.1))
	roof(Vector3(1.6, 0.7, 0.3), 2.25, Color(0.27, 0.28, 0.42), false)


func cart(_n: int, _rng: RandomNumberGenerator) -> void:
	var wood := Color(0.46, 0.30, 0.21)
	box(Vector3(0, 0.75, 0), Vector3(2.4, 0.12, 1.2), wood)
	for z: float in [-0.6, 0.6]:
		box(Vector3(0, 0.98, z), Vector3(2.4, 0.34, 0.08), wood)
		box(Vector3(1.9, 0.75, z * 0.7), Vector3(1.6, 0.08, 0.08), wood)
		for i in 12:
			var a := TAU * i / 12.0
			box(Vector3(-0.3 + cos(a) * 0.6, 0.62 + sin(a) * 0.6, z * 1.25), Vector3(0.36, 0.1, 0.1), wood.darkened(0.15), Vector3(0, 0, rad_to_deg(a) + 90))
			if i < 4:
				box(Vector3(-0.3, 0.62, z * 1.25), Vector3(1.15, 0.07, 0.07), wood, Vector3(0, 0, i * 45.0))
	for i in 3:
		rock(Vector3(-0.75 + i * 0.62, 1.0, (i % 2) * 0.3 - 0.15), Vector3(0.34, 0.3, 0.34), Color(0.62, 0.54, 0.40))


## Tor über dem Weg.
func gate(_n: int, _rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		loft([[Vector3(0, 0, 0), 0.34, 0.34], [Vector3(0, 0.5, 0), 0.32, 0.32], [Vector3(0, 6.4, 0), 0.26, 0.26]], 12, RED, Vector3(0, 0, s * 5.2))
		loft([[Vector3(0, 0, 0), 0.42, 0.42], [Vector3(0, 0.55, 0), 0.38, 0.38]], 12, TIMBER, Vector3(0, 0, s * 5.2))
	box(Vector3(0, 5.1, 0), Vector3(0.3, 0.36, 11.2), RED)
	for i in 13:
		var z := (i - 6) * 0.98
		var up := 6.4 + z * z * 0.012
		box(Vector3(0, up, z), Vector3(0.5, 0.42, 1.02), RED, Vector3(rad_to_deg(-z * 0.024), 0, 0))
		box(Vector3(0, up + 0.32, z * 1.02), Vector3(0.74, 0.2, 1.04), TIMBER.darkened(0.1), Vector3(rad_to_deg(-z * 0.024), 0, 0))
	box(Vector3(0, 5.75, 0), Vector3(0.16, 0.95, 0.8), TIMBER.darkened(0.1))
	box(Vector3(0, 5.75, 0), Vector3(0.22, 0.55, 0.14), Color(0.9, 0.72, 0.34))


# --- Wüstenfestung ---------------------------------------------------------

const CLAY := Color(0.80, 0.60, 0.38)


func clay_house(n: int, rng: RandomNumberGenerator) -> void:
	var c := CLAY.lerp(Color(0.86, 0.70, 0.50), rng.randf()).darkened(rng.randf() * 0.12)
	var size := Vector3(rng.randf_range(4.8, 7.0), rng.randf_range(3.2, 5.2), rng.randf_range(4.2, 5.4))
	box(Vector3(0, size.y * 0.5, 0), size, c)
	box(Vector3(0, 0.25, 0), Vector3(size.x + 0.3, 0.5, size.z + 0.3), c.darkened(0.2))
	_battle(Vector3(size.x, 0, size.z), size.y, c)
	var f := size.z * 0.5
	# Bogentür und Bogenfenster
	_arch(Vector3(-size.x * 0.18, 0, f), 1.3, 2.3, Color(0.22, 0.12, 0.12), Color(0.24, 0.50, 0.56) if n % 2 else Color(0.62, 0.22, 0.16))
	for i in 2:
		var lit := (n + i) % 3 == 0
		_arch(Vector3(size.x * (0.2 + 0.22 * i), 1.3, f), 0.7, 1.1, Color(1.0, 0.80, 0.42) if lit else Color(0.24, 0.14, 0.14), c.darkened(0.25))
	for i in 4:
		bar(Vector3((i - 1.5) * size.x * 0.24, size.y - 0.55, f - 0.1), Vector3((i - 1.5) * size.x * 0.24, size.y - 0.55, f + 0.5), 0.09, TIMBER.lightened(0.15))
	if n % 2 == 0:   # Sonnensegel
		var cloth := [Color(0.80, 0.30, 0.20), Color(0.24, 0.52, 0.60), Color(0.90, 0.68, 0.28)][n % 3] as Color
		for k in 6:
			box(Vector3((k - 2.5) * 0.62 - size.x * 0.12, 2.72 - 0.02, f + 0.85), Vector3(0.62, 0.05, 1.9), cloth if k % 2 else Color(0.95, 0.88, 0.74), Vector3(16, 0, 0))
		for s: float in [-1.0, 1.0]:
			post(Vector3(s * 1.75 - size.x * 0.12, 0, f + 1.7), 2.45, 0.06, TIMBER.lightened(0.2))
	if n % 3 == 1:   # Kuppel
		loft([[Vector3(0, 0, 0), 1.7, 1.7], [Vector3(0, 0.6, 0), 1.75, 1.75], [Vector3(0, 1.4, 0), 1.3, 1.3], [Vector3(0, 1.9, 0), 0.6, 0.6], [Vector3(0, 2.5, 0), 0.05, 0.05]], 14, Color(0.28, 0.56, 0.60), Vector3(size.x * 0.12, size.y, -0.4))
	elif n % 3 == 2:   # Aufsatz
		box(Vector3(-size.x * 0.2, size.y + 0.9, -0.5), Vector3(size.x * 0.5, 1.9, size.z * 0.55), c.lightened(0.05))
		_battle(Vector3(size.x * 0.5, 0, size.z * 0.55), size.y + 1.85, c.lightened(0.05), Vector3(-size.x * 0.2, 0, -0.5))


func _battle(size: Vector3, y: float, c: Color, off := Vector3.ZERO) -> void:
	for s: float in [-1.0, 1.0]:
		var n := int(size.x / 0.9)
		for i in n:
			box(off + Vector3((i - (n - 1) * 0.5) * size.x / n, y + 0.28, s * (size.z * 0.5 - 0.14)), Vector3(0.5, 0.56, 0.28), c.lightened(0.06))
		n = int(size.z / 0.9)
		for i in n:
			box(off + Vector3(s * (size.x * 0.5 - 0.14), y + 0.28, (i - (n - 1) * 0.5) * size.z / n), Vector3(0.28, 0.56, 0.5), c.lightened(0.06))


func _arch(at: Vector3, w: float, h: float, hole: Color, frame: Color) -> void:
	box(at + Vector3(0, (h - w * 0.5) * 0.5, 0.02), Vector3(w + 0.24, h - w * 0.5, 0.10), frame)
	loft([[Vector3(0, -0.05, 0), w * 0.5 + 0.12, w * 0.5 + 0.12], [Vector3(0, 0.05, 0), w * 0.5 + 0.12, w * 0.5 + 0.12]], 14, frame, at + Vector3(0, h - w * 0.5, 0.02), Vector3(90, 0, 0))
	box(at + Vector3(0, (h - w * 0.5) * 0.5, 0.06), Vector3(w, h - w * 0.5, 0.10), hole)
	loft([[Vector3(0, -0.05, 0), w * 0.5, w * 0.5], [Vector3(0, 0.05, 0), w * 0.5, w * 0.5]], 14, hole, at + Vector3(0, h - w * 0.5, 0.06), Vector3(90, 0, 0))


func fort(n: int, rng: RandomNumberGenerator) -> void:
	var c := CLAY.darkened(0.12)
	var h := rng.randf_range(6.0, 11.0)
	if n % 3 == 0:
		loft([[Vector3.ZERO, 2.6, 2.6], [Vector3(0, h, 0), 2.1, 2.1], [Vector3(0, h + 0.1, 0), 2.6, 2.6], [Vector3(0, h + 1.0, 0), 2.6, 2.6]], 12, c)
		for i in 10:
			var a := i * TAU / 10.0
			box(Vector3(sin(a) * 2.35, h + 1.3, cos(a) * 2.35), Vector3(0.7, 0.6, 0.4), c.lightened(0.08), Vector3(0, rad_to_deg(a), 0))
		loft([[Vector3.ZERO, 2.0, 2.0], [Vector3(0, 1.6, 0), 1.1, 1.1], [Vector3(0, 3.0, 0), 0, 0]], 12, Color(0.76, 0.32, 0.20), Vector3(0, h + 1.0, 0))
		for i in 3:
			_arch(Vector3(0, h * (0.3 + i * 0.22), 2.35 - i * 0.12), 0.5, 1.0, Color(1.0, 0.78, 0.42) if i == n % 2 else Color(0.25, 0.14, 0.14), c.darkened(0.2))
	else:
		var size := Vector3(rng.randf_range(7, 10), h * 0.75, 6)
		box(Vector3(0, size.y * 0.5, 0), size, c)
		_battle(size, size.y, c)
		for i in 4:
			_arch(Vector3((i - 1.5) * size.x * 0.22, size.y * 0.55, 3.0), 0.7, 1.4, Color(1.0, 0.78, 0.42) if (i + n) % 3 == 0 else Color(0.25, 0.14, 0.14), c.darkened(0.2))


func palm(_n: int, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(4.0, 6.2)
	var bend := rng.randf_range(-0.9, 0.9)
	var last := Vector3.ZERO
	for i in 7:
		var k := (i + 1) / 7.0
		var q := Vector3(bend * k * k, h * k, 0)
		bar(last, q, 0.20 - 0.09 * k, Color(0.52, 0.38, 0.24) if i % 2 else Color(0.44, 0.31, 0.20))
		last = q
	for i in 9:
		var a := i * TAU / 9.0 + rng.randf() * 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var c := Color(0.40, 0.56, 0.22).lightened(rng.randf() * 0.12)
		var p0 := last
		for k in 4:
			var p1 := p0 + d * 0.62 + Vector3(0, 0.28 - k * 0.26, 0)
			var w := d.cross(Vector3.UP) * (0.30 - k * 0.06)
			var w1 := d.cross(Vector3.UP) * (0.30 - (k + 1) * 0.07)
			_quad4(p0 - w, p0 + w, p1 + w1, p1 - w1, c_(c), true)
			_quad4(p0 - w, p0 + w, p1 + w1, p1 - w1, c_(c.darkened(0.2)), false)
			p0 = p1
	for i in 3:
		rock(last + Vector3(cos(i * 2.1) * 0.2, -0.22, sin(i * 2.1) * 0.2), Vector3.ONE * 0.13, Color(0.62, 0.36, 0.18))


func pots(n: int, rng: RandomNumberGenerator) -> void:
	for i in 2 + n % 3:
		var s := rng.randf_range(0.6, 1.1)
		var c := [Color(0.76, 0.42, 0.26), Color(0.30, 0.54, 0.58), Color(0.86, 0.70, 0.46)][(n + i) % 3] as Color
		loft([[Vector3.ZERO, 0.2, 0.2], [Vector3(0, 0.35, 0), 0.42, 0.42], [Vector3(0, 0.7, 0), 0.34, 0.34], [Vector3(0, 0.85, 0), 0.18, 0.18], [Vector3(0, 0.98, 0), 0.24, 0.24]], 12, c, Vector3((i - 1) * 0.8, 0, rng.randf_range(-0.3, 0.3)), Vector3.ZERO, Vector3.ONE * s)


func sun_banner(n: int, _rng: RandomNumberGenerator) -> void:
	post(Vector3.ZERO, 4.6, 0.09, TIMBER.lightened(0.2))
	bar(Vector3(-0.8, 4.4, 0), Vector3(0.8, 4.4, 0), 0.05, TIMBER.lightened(0.2))
	var c := Color(0.80, 0.28, 0.18) if n % 2 else Color(0.90, 0.66, 0.26)
	box(Vector3(0, 3.1, 0), Vector3(1.4, 2.5, 0.05), c)
	loft([[Vector3(0, -0.06, 0), 0.40, 0.40], [Vector3(0, 0.06, 0), 0.40, 0.40]], 16, Color(1.0, 0.86, 0.42), Vector3(0, 3.3, 0), Vector3(90, 0, 0))
	for i in 8:
		var a := i * TAU / 8.0
		box(Vector3(cos(a) * 0.55, 3.3 + sin(a) * 0.55, 0), Vector3(0.2, 0.07, 0.10), Color(1.0, 0.86, 0.42), Vector3(0, 0, rad_to_deg(a)))


func brazier(_n: int, _rng: RandomNumberGenerator) -> void:
	for i in 3:
		var a := i * TAU / 3.0
		bar(Vector3(sin(a) * 0.45, 0, cos(a) * 0.45), Vector3(sin(a) * 0.2, 1.1, cos(a) * 0.2), 0.05, Color(0.34, 0.26, 0.24))
	loft([[Vector3(0, 0.95, 0), 0.2, 0.2], [Vector3(0, 1.25, 0), 0.5, 0.5], [Vector3(0, 1.32, 0), 0.5, 0.5]], 12, Color(0.42, 0.32, 0.26))
	_flames.append([Vector3(0, 1.15, 0), 1.1, 1.6])
	halo(Vector3(0, 1.7, 0), 1.7, Color(1.0, 0.5, 0.15, 0.35))
	_lamps.append([Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.25), 1.4, 6.5])


# --- Waldtempel ------------------------------------------------------------

func temple(n: int, rng: RandomNumberGenerator) -> void:
	var size := Vector3(rng.randf_range(5.6, 7.4), 3.0, 4.8)
	var wood := Color(0.44, 0.26, 0.18)
	for i in 3:
		box(Vector3(0, 0.15 + i * 0.28, 0.0), Vector3(size.x + 1.8 - i * 0.5, 0.3, size.z + 1.8 - i * 0.5), Color(0.44, 0.50, 0.44).lightened(i * 0.03))
	b.at = Transform3D.IDENTITY
	var y := 0.8
	box(Vector3(0, y + size.y * 0.5, 0), size, Color(0.74, 0.70, 0.56))
	for x: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for z: float in [-0.5, 0.5]:
			post(Vector3(x * size.x, y, z * (size.z + 0.5)), size.y, 0.16, Color(0.66, 0.22, 0.16))
	box(Vector3(0, y + size.y - 0.15, size.z * 0.5 + 0.3), Vector3(size.x + 0.6, 0.24, 0.2), wood)
	for x: float in [-0.375, -0.125, 0.125, 0.375]:
		box(Vector3(x * size.x, y + 1.35, size.z * 0.5 + 0.04), Vector3(size.x * 0.2, 2.2, 0.06), Color(1.0, 0.84, 0.52) if (n + int(x * 8.0)) % 3 == 0 else Color(0.34, 0.24, 0.18))
		for k in 3:
			box(Vector3(x * size.x + (k - 1) * 0.35, y + 1.35, size.z * 0.5 + 0.09), Vector3(0.05, 2.2, 0.05), wood)
	var tile := Color(0.24, 0.40, 0.34)
	roof(Vector3(size.x, 1.2 if n % 2 else 2.3, size.z), y + size.y, tile)
	if n % 2:
		box(Vector3(0, y + size.y + 1.6, 0), Vector3(size.x * 0.6, 1.6, size.z * 0.55), Color(0.70, 0.64, 0.50))
		roof(Vector3(size.x * 0.62, 1.7, size.z * 0.55), y + size.y + 2.4, tile)
	for i in 6:   # Moos
		rock(Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0.86, size.z * 0.5 + 0.7), Vector3(0.4, 0.08, 0.2), Color(0.40, 0.58, 0.26))


func torii(n: int, _rng: RandomNumberGenerator) -> void:
	var c := RED if n % 2 else Color(0.48, 0.52, 0.46)
	for s: float in [-1.0, 1.0]:
		post(Vector3(s * 1.6, 0, 0), 3.7, 0.2, c, 0.16, 10)
	box(Vector3(0, 3.0, 0), Vector3(3.9, 0.24, 0.2), c)
	for i in 7:
		var x := (i - 3) * 0.72
		box(Vector3(x, 3.75 + x * x * 0.03, 0), Vector3(0.76, 0.28, 0.36), c, Vector3(0, 0, rad_to_deg(x * 0.06)))
	box(Vector3(0, 3.38, 0), Vector3(0.4, 0.5, 0.12), Color(0.86, 0.70, 0.34))
	bar(Vector3(-1.5, 3.2, 0.2), Vector3(0, 2.75, 0.2), 0.07, Color(0.86, 0.80, 0.60))
	bar(Vector3(0, 2.75, 0.2), Vector3(1.5, 3.2, 0.2), 0.07, Color(0.86, 0.80, 0.60))


func boulder(n: int, rng: RandomNumberGenerator) -> void:
	var c := Color(0.44, 0.50, 0.46)
	for i in 1 + n % 3:
		var r := rng.randf_range(0.45, 1.1)
		var at := Vector3(rng.randf_range(-1.0, 1.0), r * 0.3, rng.randf_range(-0.6, 0.6))
		rock(at, Vector3(r, r * 0.8, r), c.darkened(rng.randf() * 0.15), rng.randf() * 360)
		rock(at + Vector3(0, r * 0.32, 0), Vector3(r * 0.84, r * 0.5, r * 0.84), Color(0.40, 0.58, 0.26), rng.randf() * 360)


func fern(n: int, rng: RandomNumberGenerator) -> void:
	for i in 10:
		var a := i * TAU / 10.0 + rng.randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var c := c_(Color(0.34, 0.58, 0.28).lightened(rng.randf() * 0.15))
		var p0 := Vector3.ZERO
		for k in 3:
			var p1 := p0 + d * 0.30 + Vector3(0, 0.34 - k * 0.24, 0)
			var w: Vector3 = d.cross(Vector3.UP) * [0.05, 0.13, 0.09][k]
			var w1: Vector3 = d.cross(Vector3.UP) * [0.13, 0.09, 0.0][k]
			_quad4(p0 - w, p0 + w, p1 + w1, p1 - w1, c, true)
			_quad4(p0 - w, p0 + w, p1 + w1, p1 - w1, c.darkened(0.2), false)
			p0 = p1
	if n % 3 == 0:
		for i in 3:
			var at := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.5, 0.5))
			post(at, 0.28, 0.05, Color(0.9, 0.86, 0.74))
			loft([[Vector3(0, 0, 0), 0.20, 0.20], [Vector3(0, 0.08, 0), 0.16, 0.16], [Vector3(0, 0.15, 0), 0.03, 0.03]], 9, Color(0.55, 0.95, 0.85), at + Vector3(0, 0.26, 0))
			halo(at + Vector3(0, 0.35, 0), 0.6, Color(0.4, 1.0, 0.8, 0.3))


# --- Hafen -----------------------------------------------------------------

func warehouse(n: int, rng: RandomNumberGenerator) -> void:
	var size := Vector3(rng.randf_range(5.5, 8.0), rng.randf_range(3.2, 4.4), 5.0)
	var wood := [Color(0.46, 0.36, 0.30), Color(0.34, 0.42, 0.46), Color(0.52, 0.32, 0.26)][n % 3] as Color
	for x: float in [-0.45, -0.15, 0.15, 0.45]:
		for z: float in [-0.45, 0.45]:
			post(Vector3(x * size.x, -4.5, z * size.z), 4.8, 0.2, Color(0.28, 0.23, 0.20))
	box(Vector3(0, 0.1, 0.5), Vector3(size.x + 1.0, 0.24, size.z + 2.0), Color(0.50, 0.41, 0.32))
	box(Vector3(0, 0.2 + size.y * 0.5, 0), size, wood)
	var k := int(size.x / 0.55)
	for i in k + 1:
		box(Vector3(lerpf(-0.5, 0.5, i / float(k)) * size.x, 0.2 + size.y * 0.5, size.z * 0.5 + 0.03), Vector3(0.06, size.y, 0.06), wood.darkened(0.3))
	box(Vector3(-size.x * 0.15, 1.4, size.z * 0.5 + 0.06), Vector3(2.0, 2.4, 0.1), wood.darkened(0.35))
	for i in 2:
		box(Vector3(size.x * (0.2 + 0.18 * i), 2.0, size.z * 0.5 + 0.06), Vector3(0.75, 0.75, 0.08), Color(1.0, 0.82, 0.48) if (n + i) % 2 else Color(0.18, 0.22, 0.28))
		box(Vector3(size.x * (0.2 + 0.18 * i), 2.0, size.z * 0.5 + 0.11), Vector3(0.06, 0.75, 0.05), wood.lightened(0.2))
	roof(Vector3(size.x, 1.9, size.z), 0.2 + size.y, Color(0.24, 0.32, 0.40))
	bar(Vector3(size.x * 0.5, size.y + 0.6, size.z * 0.4), Vector3(size.x * 0.5, size.y + 1.2, size.z * 0.5 + 2.2), 0.09, wood.darkened(0.2))
	bar(Vector3(size.x * 0.5, size.y + 1.2, size.z * 0.5 + 2.2), Vector3(size.x * 0.5, 1.6, size.z * 0.5 + 2.2), 0.025, Color(0.8, 0.74, 0.58))


func harbor_lamp(_n: int, _rng: RandomNumberGenerator) -> void:
	post(Vector3.ZERO, 3.2, 0.10, Color(0.36, 0.28, 0.24))
	bar(Vector3(0, 3.0, 0), Vector3(0, 3.2, 0.7), 0.05, Color(0.36, 0.28, 0.24))
	box(Vector3(0, 2.75, 0.7), Vector3(0.26, 0.36, 0.26), Color(1.0, 0.84, 0.50))
	loft([[Vector3.ZERO, 0.26, 0.26], [Vector3(0, 0.18, 0), 0.05, 0.05]], 8, Color(0.24, 0.24, 0.30), Vector3(0, 2.93, 0.7))
	halo(Vector3(0, 2.75, 0.7), 1.5, Color(1.0, 0.7, 0.35, 0.35))
	_lamps.append([Vector3(0, 2.5, 1.0), Color(1.0, 0.72, 0.4), 1.5, 7.0])


func nets(n: int, rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		post(Vector3(s * 1.4, 0, 0), 2.1, 0.07, Color(0.42, 0.33, 0.26))
	bar(Vector3(-1.4, 2.0, 0), Vector3(1.4, 2.0, 0), 0.05, Color(0.42, 0.33, 0.26))
	for i in 8:
		bar(Vector3(-1.2 + i * 0.34, 2.0, 0.02), Vector3(-1.2 + i * 0.34 + rng.randf_range(-0.2, 0.2), 0.35, 0.2), 0.018, Color(0.72, 0.68, 0.52))
	for i in 5:
		bar(Vector3(-1.3, 1.75 - i * 0.32, 0.05 + i * 0.03), Vector3(1.3, 1.7 - i * 0.32, 0.05 + i * 0.03), 0.018, Color(0.72, 0.68, 0.52))
	for i in 4:
		rock(Vector3(-0.9 + i * 0.6, 0.3, 0.22), Vector3.ONE * 0.11, Color(0.86, 0.32, 0.22) if (i + n) % 2 else Color(0.94, 0.90, 0.80))


func ropes(_n: int, _rng: RandomNumberGenerator) -> void:
	post(Vector3.ZERO, 0.8, 0.16, Color(0.36, 0.38, 0.44))
	loft([[Vector3(0, 0.75, 0), 0.17, 0.17], [Vector3(0, 0.88, 0), 0.24, 0.24], [Vector3(0, 0.98, 0), 0.12, 0.12]], 10, Color(0.36, 0.38, 0.44))
	for i in 3:
		loft([[Vector3(0, 0, 0), 0.52 - i * 0.05, 0.52 - i * 0.05], [Vector3(0, 0.10, 0), 0.52 - i * 0.05, 0.52 - i * 0.05]], 14, Color(0.74, 0.64, 0.44).darkened(0.08 * (i % 2)), Vector3(0.9, i * 0.10, 0.1))


# --- Trümmer der Leere -----------------------------------------------------

const VOID_STONE := Color(0.46, 0.40, 0.62)


func island(n: int, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(2.6, 5.5)
	var c := VOID_STONE.darkened(0.1)
	loft([[Vector3(0, -w * 1.1, 0), 0.05, 0.05], [Vector3(w * 0.1, -w * 0.6, 0), w * 0.38, w * 0.34], [Vector3(0, -w * 0.2, 0), w * 0.8, w * 0.7], [Vector3(0, 0, 0), w, w * 0.86], [Vector3(0, 0.15, 0), w * 0.94, w * 0.8]], 9, c)
	loft([[Vector3(0, 0.12, 0), w * 0.95, w * 0.81], [Vector3(0, 0.24, 0), w * 0.86, w * 0.74]], 9, Color(0.58, 0.46, 0.84))
	for i in 3 + n % 3:
		crystal_at(Vector3(rng.randf_range(-0.5, 0.5) * w, 0.15, rng.randf_range(-0.5, 0.5) * w), rng.randf_range(0.6, 1.8), rng)
	if n % 2 == 0:
		column_at(Vector3(-w * 0.3, 0.2, 0), rng.randf_range(1.6, 4.0), rng)
		column_at(Vector3(w * 0.3, 0.2, 0.2), rng.randf_range(1.6, 4.0), rng)
	if n % 4 == 0:
		box(Vector3(0, 4.3, 0.1), Vector3(w * 0.9, 0.5, 0.8), VOID_STONE, Vector3(0, 4, 6))
	for i in 3:
		crystal_at(Vector3(rng.randf_range(-0.4, 0.4) * w, -w * 0.35, rng.randf_range(-0.4, 0.4) * w), -rng.randf_range(0.6, 1.6), rng)


func crystal_at(at: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	var c := Color(0.80, 0.46, 1.0) if rng.randf() < 0.6 else Color(0.46, 0.76, 1.0)
	for i in 3:
		var k := 1.0 if i == 0 else rng.randf_range(0.4, 0.7)
		loft([[Vector3.ZERO, 0.16 * k, 0.16 * k], [Vector3(0, h * 0.6 * k, 0), 0.20 * k, 0.20 * k], [Vector3(0, h * k, 0), 0, 0]], 5, c.lightened(0.1 * i), at + Vector3((i - 1) * 0.2 * float(i > 0), 0, 0.1 * i), Vector3(rng.randf_range(-24, 24), rng.randf() * 90, rng.randf_range(-24, 24)))
	halo(at + Vector3(0, h * 0.5, 0), absf(h) * 0.9, Color(c, 0.22))


func crystals(_n: int, rng: RandomNumberGenerator) -> void:
	crystal_at(Vector3.ZERO, rng.randf_range(0.7, 1.9), rng)


func column_at(at: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	box(at + Vector3(0, 0.15, 0), Vector3(1.1, 0.3, 1.1), VOID_STONE)
	var y := 0.3
	while y < h:
		post(at + Vector3(rng.randf_range(-0.04, 0.04), y, 0), 0.72, 0.40, VOID_STONE.lightened(0.08 * (int(y * 3.0) % 2)), 0.38, 10)
		y += 0.74
	if rng.randf() < 0.5:
		box(at + Vector3(0, y + 0.14, 0), Vector3(1.1, 0.3, 1.1), VOID_STONE.lightened(0.05))


func column(_n: int, rng: RandomNumberGenerator) -> void:
	column_at(Vector3.ZERO, rng.randf_range(0.8, 4.5), rng)
	rock(Vector3(0.9, 0.15, 0.3), Vector3(0.35, 0.3, 0.3), VOID_STONE.darkened(0.15), rng.randf() * 360)


func void_arch(_n: int, rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		column_at(Vector3(s * 2.0, 0, 0), 3.2, rng)
	for i in 9:
		if i == 6:
			continue
		var a := PI * i / 8.0
		box(Vector3(cos(a) * 2.0, 3.8 + sin(a) * 1.6, 0), Vector3(0.9, 0.62, 0.8), VOID_STONE.lightened(0.05 * (i % 2)), Vector3(0, 0, rad_to_deg(a) + 90))
	halo(Vector3(0, 2.6, 0), 2.6, Color(0.6, 0.3, 1.0, 0.25))


# --- Plattformen -----------------------------------------------------------

## Begehbares Dach über dem Weg: Breite w, Oberkante bei 0, Boden bei -h.
## Gebaut direkt (jede ist anders lang).
func deck(brush: SolidBrush, sky: String, x: float, y: float, w: float, h: float, z: float, seed_: int) -> void:
	b = brush
	b.at = Transform3D.IDENTITY
	var x0 := x - w * 0.5
	var x1 := x + w * 0.5
	match sky:
		"roofs":
			var tile := Color(0.30, 0.30, 0.46)
			box(Vector3(x, y - 0.10, 0), Vector3(w, 0.20, z * 2.0 + 0.5), tile)
			var n := maxi(2, int(w / 0.7))
			for i in n + 1:
				for s: float in [-1.0, 1.0]:
					box(Vector3(lerpf(x0 + 0.08, x1 - 0.08, i / float(n)), y - 0.30, s * (z + 0.42)), Vector3(0.13, 0.13, 0.75), tile.darkened(0.15), Vector3(s * 28, 0, 0))
			for s: float in [-1.0, 1.0]:
				box(Vector3(x, y - 0.32, s * (z + 0.40)), Vector3(w + 0.2, 0.10, 0.72), tile.darkened(0.05), Vector3(s * 28, 0, 0))
				box(Vector3(x, y - 0.40, s * (z - 0.1)), Vector3(w, 0.24, 0.2), RED.darkened(0.15))
			_legs(x0, x1, y, h, z, TIMBER.lightened(0.05), 0.15)
			for q: float in [x0 - 0.12, x1 + 0.12]:
				if (seed_ + int(q)) % 2 == 0:
					box(Vector3(q, y - 0.72, z), Vector3(0.24, 0.32, 0.24), Color(1.0, 0.66, 0.34))
					halo(Vector3(q, y - 0.72, z), 1.1, Color(1.0, 0.5, 0.2, 0.4))
		"masts":
			_boards(x0, x1, y, z, Color(0.56, 0.45, 0.34))
			_legs(x0, x1, y, h, z, Color(0.40, 0.31, 0.25), 0.13)
		"towers":
			box(Vector3(x, y - 0.22, 0), Vector3(w, 0.44, z * 2.0), CLAY)
			box(Vector3(x, y - 0.05, 0), Vector3(w + 0.16, 0.10, z * 2.0 + 0.16), Color(0.90, 0.74, 0.52))
			for i in maxi(1, int(w / 1.6)):
				for s: float in [-1.0, 1.0]:
					box(Vector3(x0 + 0.8 + i * 1.6, y - 0.24, s * z), Vector3(0.5, 0.18, 0.08), Color(0.28, 0.54, 0.60) if i % 2 else Color(0.76, 0.32, 0.20))
			for q: float in [x0 + 0.5, x1 - 0.5]:
				for s: float in [-1.0, 1.0]:
					box(Vector3(q, y - 0.44 - (h - 0.44) * 0.5, s * (z - 0.45)), Vector3(0.62, h - 0.44, 0.62), CLAY.darkened(0.08))
					box(Vector3(q, y - h + 0.15, s * (z - 0.45)), Vector3(0.82, 0.3, 0.82), CLAY)
					box(Vector3(q, y - 0.62, s * (z - 0.45)), Vector3(0.80, 0.22, 0.80), CLAY)
		"pines":
			_boards(x0, x1, y, z, Color(0.50, 0.36, 0.24))
			for i in maxi(2, int(w / 0.9)):
				rock(Vector3(x0 + 0.4 + i * 0.9, y - 0.1, z * (1.0 if (i + seed_) % 2 else -1.0)), Vector3(0.45, 0.16, 0.18), Color(0.42, 0.60, 0.27))
			_legs(x0, x1, y, h, z, Color(0.40, 0.28, 0.20), 0.22)
		_:
			box(Vector3(x, y - 0.18, 0), Vector3(w, 0.36, z * 2.0), VOID_STONE)
			box(Vector3(x, y - 0.04, 0), Vector3(w + 0.14, 0.08, z * 2.0 + 0.14), VOID_STONE.lightened(0.15))
			for q: float in [x0 + 0.6, x1 - 0.6]:
				for s: float in [-1.0, 1.0]:
					box(Vector3(q, y - h + 0.15, s * (z - 0.6)), Vector3(0.9, 0.3, 0.9), VOID_STONE)
					post(Vector3(q, y - h, s * (z - 0.6)), h - 0.36, 0.30, VOID_STONE.darkened(0.08), 0.27, 9)


func _boards(x0: float, x1: float, y: float, z: float, c: Color) -> void:
	var n := maxi(2, int((x1 - x0) / 0.36))
	var w := (x1 - x0) / n
	for i in n:
		box(Vector3(x0 + (i + 0.5) * w, y - 0.06, 0), Vector3(w * 0.93, 0.12, z * 2.0 + 0.1 * ((i * 7) % 3)), c.darkened(0.07 * ((i * 5) % 3)))
	for s: float in [-1.0, 1.0]:
		box(Vector3((x0 + x1) * 0.5, y - 0.22, s * (z - 0.25)), Vector3(x1 - x0, 0.2, 0.2), c.darkened(0.3))


func _legs(x0: float, x1: float, y: float, h: float, z: float, c: Color, r: float) -> void:
	if h > 60.0:
		return
	for q: float in [x0 + 0.35, x1 - 0.35]:
		for s: float in [-1.0, 1.0]:
			box(Vector3(q, y - 0.2 - (h - 0.2) * 0.5, s * (z - 0.25)), Vector3(r * 2.0, h - 0.2, r * 2.0), c)
			box(Vector3(q, y - h + 0.12, s * (z - 0.25)), Vector3(r * 2.0 + 0.2, 0.24, r * 2.0 + 0.2), STONE.darkened(0.2))
		box(Vector3(q, y - 0.62, 0), Vector3(r * 1.3, r * 1.4, z * 2.0 - 0.4), c)
