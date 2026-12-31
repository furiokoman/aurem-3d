class_name Giants
extends RefCounted
## Die Wahrzeichen der Karten: was man von weitem sieht und worauf man zugeht.
## Statuen, Türme, ein Weltenbaum, Wasserfälle, der Riss am Himmel. Nur Bild,
## ohne Körper; Maße in Metern, der Fuß im Ursprung, Blick nach +x.

const BONE := Color(0.86, 0.80, 0.68)
const IRON := Color(0.40, 0.42, 0.46)

var look: WorldLook
var s: Scenery
var mat: ShaderMaterial
var region := 0
var rng := RandomNumberGenerator.new()

var _v := PackedVector3Array()
var _i := PackedInt32Array()
var _root: Node3D
var _no := FastNoiseLite.new()
static var _fall: ShaderMaterial
static var _tears := {}


func _init(l: WorldLook, m: ShaderMaterial, r: int) -> void:
	look = l
	s = l.scenery
	mat = m
	region = r


func put(root: Node3D, w: Dictionary) -> void:
	_root = Node3D.new()
	_root.transform = Transform3D(Basis.from_euler(Vector3(float(w.get("roll", 0.0)), 0, float(w.get("lean", 0.0)))).rotated(Vector3.UP, -float(w.yaw)).scaled(Vector3.ONE * float(w.scale)), w.at)
	root.add_child(_root)
	rng.seed = int(w.n) * 71 + 9
	_no.seed = int(w.n) + 3
	_no.frequency = 0.16
	s.b = SolidBrush.new()
	s.stuff = -1
	s._cards.clear()
	call(String(w.make), w)
	if not s.b.empty():
		_root.add_child(s.b.bake(look.solid, look.light, look.glow))
	s._leaves_on(_root)
	s._cards.clear()
	for c in _root.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).visibility_range_end = 0.0


# ---------------------------------------------------------------------------
# Aus Stein gehauen
# ---------------------------------------------------------------------------

## Ein Körper entlang von Punkten: [[Ort, Breite quer, Breite tief]].
## how: folds (Falten), deep (wie tief), seg, hewn (wie rau), up (Richtung quer).
func tube(rings: Array, how := {}) -> void:
	var seg: int = how.get("seg", 20 if WorldLook.fine else 10)
	var folds: float = how.get("folds", 0.0)
	var deep: float = how.get("deep", 0.1)
	var hewn: float = how.get("hewn", 0.05)
	var fine := []
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var m := maxi(1, int((a[0] as Vector3).distance_to(b[0]) / float(how.get("step", 1.6))))
		for k in m:
			var t := k / float(m)
			fine.append([(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t), lerpf(a[2], b[2], t)])
	fine.append(rings[-1])
	var first := _v.size()
	var side: Vector3 = how.get("side", Vector3.BACK)
	for i in fine.size():
		var p: Vector3 = fine[i][0]
		var d: Vector3 = (fine[mini(i + 1, fine.size() - 1)][0] - fine[maxi(i - 1, 0)][0]).normalized()
		var x := side - d * side.dot(d)
		x = x.normalized() if x.length() > 0.05 else d.cross(Vector3.RIGHT).normalized()
		var y := d.cross(x)
		for k in seg:
			var a := TAU * k / seg
			var l := 1.0 + (cos(a * folds) * deep if folds > 0.0 else 0.0)
			var q := p + (x * cos(a) * float(fine[i][1]) + y * sin(a) * float(fine[i][2])) * l
			_v.append(q + (q - p) * _no.get_noise_3dv(q * 1.6) * hewn * 3.0)
	for i in fine.size() - 1:
		for k in seg:
			var a := first + i * seg + k
			var b := first + i * seg + (k + 1) % seg
			_i.append_array(PackedInt32Array([a, b, a + seg, b, b + seg, a + seg]))
	for e: int in [0, fine.size() - 1]:
		_v.append(fine[e][0])
		var c := _v.size() - 1
		for k in seg:
			var a := first + e * seg + k
			var b := first + e * seg + (k + 1) % seg
			_i.append_array(PackedInt32Array([c, b, a] if e == 0 else [c, a, b]))


func ball(at: Vector3, r: Vector3, hewn := 0.06) -> void:
	var rings := []
	for i in 9:
		var a := PI * (i + 0.02) / 8.04 - PI * 0.5
		rings.append([at + Vector3(0, sin(a) * r.y, 0), cos(a) * r.z, cos(a) * r.x])
	tube(rings, {"hewn": hewn, "step": 99.0})


func block(at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var xf := Transform3D(Basis.from_euler(rot * (PI / 180.0)), at)
	var first := _v.size()
	for y: float in [-0.5, 0.5]:
		for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			_v.append(xf * (Vector3(q.x, y, q.y) * size))
	for f: Array in [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
		_i.append_array(PackedInt32Array([first + f[0], first + f[2], first + f[1], first + f[0], first + f[3], first + f[2]]))


## Hinstellen, was gehauen ist.
func done(tint := Color(-1, 0, 0), moss := 0.35) -> void:
	if _v.is_empty():
		return
	var m := mat
	if tint.r >= 0.0:
		m = mat.duplicate()
		m.set_shader_parameter("cliff_tint", tint)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(Color(0, 0, 1.0 - moss, 1))
	mi.material_override = m
	_root.add_child(mi)
	_v = PackedVector3Array()
	_i = PackedInt32Array()


func _mesh(c: Color) -> ArrayMesh:
	# Umlaufsinn prüfen: die Hülle muss nach außen zeigen (Volumen > 0).
	var vol := 0.0
	for i in range(0, _i.size(), 3):
		vol += _v[_i[i]].dot(_v[_i[i + 1]].cross(_v[_i[i + 2]]))
	if vol > 0.0:
		for i in range(0, _i.size(), 3):
			var t := _i[i]
			_i[i] = _i[i + 1]
			_i[i + 1] = t
	return Mason.faceted(_v, _i, c)


# ---------------------------------------------------------------------------
# Wahrzeichen
# ---------------------------------------------------------------------------

## Ein Wächter in Kutte, die Hände auf dem Schwert. 30 m.
func statue(w: Dictionary) -> void:
	block(Vector3(0, 0.9, 0), Vector3(15, 5.8, 15))
	block(Vector3(0, 4.4, 0), Vector3(12.6, 1.6, 12.6))
	tube([[Vector3(-0.2, 5, 0), 5.4, 4.4], [Vector3(-0.2, 10, 0), 4.3, 3.4], [Vector3(-0.1, 14.5, 0), 3.5, 2.7], [Vector3(0, 16, 0), 3.4, 2.6]], {"folds": 11.0, "deep": 0.07, "seg": 66 if WorldLook.fine else 22})
	tube([[Vector3(0, 15.6, 0), 3.7, 2.8], [Vector3(0, 16.6, 0), 3.7, 2.8]])
	tube([[Vector3(0, 16.4, 0), 3.4, 2.5], [Vector3(-0.1, 20, 0), 4.6, 2.7], [Vector3(-0.2, 22.4, 0), 4.4, 2.2], [Vector3(-0.1, 23.7, 0), 1.9, 1.6]], {"folds": 7.0, "deep": 0.03, "seg": 42 if WorldLook.fine else 14})
	for e: float in [-1.0, 1.0]:
		ball(Vector3(-0.1, 21.9, e * 4.7), Vector3(2.0, 1.7, 1.9))
		tube([[Vector3(-0.1, 21.6, e * 4.9), 1.5, 1.5], [Vector3(1.5, 17.8, e * 5.5), 1.5, 1.4], [Vector3(2.4, 16.9, e * 5.0), 1.5, 1.4], [Vector3(4.2, 16.9, e * 2.0), 1.7, 1.5], [Vector3(4.6, 16.8, e * 1.3), 1.2, 1.2]], {"side": Vector3.UP})
		ball(Vector3(4.9, 16.9 + 0.25 * e, e * 0.7), Vector3(0.95, 0.8, 1.0))
	# Kapuze, darin ein Gesicht im Dunkeln
	tube([[Vector3(-0.3, 23.0, 0), 2.4, 2.4], [Vector3(-0.1, 24.6, 0), 2.1, 2.3], [Vector3(0.1, 26.4, 0), 2.0, 2.2], [Vector3(-0.3, 27.9, 0), 1.4, 1.7], [Vector3(-1.0, 28.9, 0), 0.3, 0.4]], {"folds": 3.0, "deep": 0.05})
	tube([[Vector3(1.1, 23.6, 0), 0.7, 0.7], [Vector3(1.7, 24.4, 0), 1.15, 0.9], [Vector3(1.75, 25.8, 0), 1.2, 0.8], [Vector3(1.4, 26.8, 0), 0.6, 0.5]])
	# Schwert
	tube([[Vector3(4.9, 5.2, 0), 0.05, 0.05], [Vector3(4.9, 7.0, 0), 0.95, 0.26], [Vector3(4.9, 15.0, 0), 1.05, 0.30]], {"seg": 4, "hewn": 0.0})
	block(Vector3(4.9, 15.2, 0), Vector3(0.8, 0.7, 5.6))
	tube([[Vector3(4.9, 15.2, 0), 0.4, 0.4], [Vector3(4.9, 18.4, 0), 0.4, 0.4]])
	ball(Vector3(4.9, 18.6, 0), Vector3(0.75, 0.75, 0.75))
	done(w.get("tint", Color(-1, 0, 0)), 0.15)
	if w.get("eyes", true):
		for e: float in [-0.5, 0.5]:
			s.box(Vector3(2.62, 25.5, e), Vector3(0.12, 0.18, 0.42), Color(1.0, 0.76, 0.42) if region != 4 else Color(0.8, 0.5, 1.0))
			s.halo(Vector3(2.8, 25.5, e), 1.5, Color(1.0, 0.6, 0.25, 0.4) if region != 4 else Color(0.7, 0.4, 1.0, 0.4))


## Ein Schwert, das in der Erde steckt. 34 m.
func sword(w: Dictionary) -> void:
	tube([[Vector3(0, -6, 0), 2.6, 0.5], [Vector3(0, 23, 0), 3.0, 0.62]], {"seg": 4, "hewn": 0.03})
	tube([[Vector3(0, -6, 0), 0.8, 0.75], [Vector3(0, 21, 0), 0.8, 0.8]], {"seg": 6, "hewn": 0.02})
	tube([[Vector3(0, 23.4, -7.4), 0.5, 0.5], [Vector3(0, 23.0, -5), 1.1, 1.0], [Vector3(0, 23.2, 0), 1.7, 1.4], [Vector3(0, 23.0, 5), 1.1, 1.0], [Vector3(0, 23.4, 7.4), 0.5, 0.5]], {"side": Vector3.UP, "hewn": 0.03})
	tube([[Vector3(0, 23, 0), 0.9, 0.9], [Vector3(0, 32, 0), 0.75, 0.75]], {"folds": 1.0, "deep": 0.0})
	for i in 9:
		tube([[Vector3(0, 24.4 + i * 0.85, 0), 1.0, 1.0], [Vector3(0, 24.8 + i * 0.85, 0), 1.0, 1.0]], {"hewn": 0.0})
	ball(Vector3(0, 33, 0), Vector3(1.5, 1.5, 1.5))
	done(w.get("tint", Color(0.62, 0.64, 0.70)), 0.0)
	for i in 6:
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(e * 0.86, 5.0 + i * 2.6, 0), Vector3(0.08, 1.3, 0.2), Color(1.0, 0.66, 0.35), Vector3(e * 20.0 * (i % 3 - 1), 0, 0))
			s.halo(Vector3(e * 1.0, 5.0 + i * 2.6, 0), 1.8, Color(1.0, 0.45, 0.15, 0.25))


## Ein Turm, oben abgebrochen. how: tall, wide, roof.
func tower(w: Dictionary) -> void:
	var h: float = w.get("tall", 38.0)
	var r: float = w.get("wide", 4.5)
	var c := _wall()
	s.stuff = Surfaces.CLAY if region != 4 else Surfaces.STONE
	var y := -4.0
	var i := 0
	while y < h:
		var q := lerpf(1.25, 1.0, smoothstep(0.0, h * 0.4, y))
		var belt := i % 5 == 4
		s.loft([[Vector3(0, y, 0), r * q, r * q], [Vector3(0, y + (0.7 if belt else 2.2), 0), r * q * (1.08 if belt else 0.99), r * q * (1.08 if belt else 0.99)]], 16, c.darkened(0.05 * (i % 3)) if not belt else c.lightened(0.08))
		if not belt and i % 5 != 0:
			for k in 4:
				var a := k * TAU / 4.0 + i * 0.5
				var lit: bool = (i * 3 + k) % 4 == 0 and w.get("lit", true)
				s.box(Vector3(cos(a) * r * q, y + 1.1, sin(a) * r * q), Vector3(0.24, 1.5, 0.8), Color(1.0, 0.78, 0.44) if lit else Color(0.10, 0.09, 0.10), Vector3(0, -rad_to_deg(a), 0))
		y += 0.7 if belt else 2.2
		i += 1
	if w.get("roof", false):
		s.stuff = Surfaces.TILE
		s.loft([[Vector3(0, h, 0), r * 1.5, r * 1.5], [Vector3(0, h + r * 0.5, 0), r * 0.95, r * 0.95], [Vector3(0, h + r * 2.4, 0), 0.05, 0.05]], 16, _tile())
	else:
		s.stuff = Surfaces.CLAY if region != 4 else Surfaces.STONE
		for k in 14:
			var a := k * TAU / 14.0
			var up := maxf(0.0, 3.4 * sin(a * 0.5 + 0.3) + rng.randf_range(-1.0, 1.0))
			s.box(Vector3(cos(a) * r * 0.86, h + up * 0.5 - 0.6, sin(a) * r * 0.86), Vector3(r * 0.26, up + 1.2, r * 0.46), c.darkened(rng.randf() * 0.12), Vector3(0, -rad_to_deg(a), 0))
	s.stuff = -1


func _wall() -> Color:
	return [Color(0.46, 0.43, 0.43), Color(0.48, 0.51, 0.54), Color(0.80, 0.62, 0.42), Color(0.44, 0.48, 0.42), Color(0.44, 0.38, 0.60)][region]


func _tile() -> Color:
	return [Color(0.26, 0.27, 0.36), Color(0.22, 0.32, 0.38), Color(0.62, 0.32, 0.20), Color(0.20, 0.36, 0.30), Color(0.32, 0.22, 0.46)][region]


## Geschwungenes Zeltdach auf viereckigem Haus, w = halbe Breite der Traufe.
func hip(y: float, w: float, h: float, c: Color) -> void:
	s.stuff = Surfaces.TILE
	var k := sqrt(2.0)
	s.loft([[Vector3(0, y - 0.35, 0), w * k * 0.98, w * k * 0.98], [Vector3(0, y, 0), w * k, w * k], [Vector3(0, y + h * 0.16, 0), w * k * 0.80, w * k * 0.80], [Vector3(0, y + h * 0.42, 0), w * k * 0.52, w * k * 0.52], [Vector3(0, y + h, 0), w * k * 0.16, w * k * 0.16]], 4, c, Vector3.ZERO, Vector3(0, 45, 0))
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var last := Vector3(q.x * w * 1.1, y + h * 0.17, q.y * w * 1.1)
		for p: Vector2 in [Vector2(1.0, 0.05), Vector2(0.80, 0.18), Vector2(0.52, 0.44), Vector2(0.16, 1.02)]:
			var to := Vector3(q.x * w * p.x, y + h * p.y, q.y * w * p.x)
			s.bar(last, to, 0.16, c.darkened(0.25))
			last = to
	s.stuff = -1


## Eine Pagode. tiers, wide (halbe Breite unten), each (Höhe je Stockwerk).
func pagoda(w: Dictionary) -> void:
	var n: int = w.get("tiers", 6)
	var r: float = w.get("wide", 8.0)
	var each: float = w.get("each", 5.2)
	var c := Color(0.66, 0.56, 0.46)
	s.stuff = Surfaces.STONE
	s.box(Vector3(0, -2.0, 0), Vector3(r * 2.6, 6.0, r * 2.6), _wall())
	var y := 1.0
	for i in n:
		var q := r * lerpf(1.0, 0.5, i / float(maxi(n - 1, 1)))
		s.stuff = Surfaces.PLASTER
		s.box(Vector3(0, y + each * 0.5, 0), Vector3(q * 1.5, each, q * 1.5), c.darkened(0.04 * i))
		s.stuff = -1
		for e: float in [-1.0, 1.0]:
			for k in 5:
				var x := (k - 2) * 0.25 * q * 1.5
				s.box(Vector3(x, y + each * 0.5, e * q * 0.76), Vector3(0.34, each, 0.34), Scenery.RED.darkened(0.15))
				s.box(Vector3(e * q * 0.76, y + each * 0.5, x), Vector3(0.34, each, 0.34), Scenery.RED.darkened(0.15))
			for k in 4:
				var x := (k - 1.5) * 0.25 * q * 1.5
				if (k + i) % 3:
					s.box(Vector3(x, y + each * 0.46, e * q * 0.755), Vector3(q * 0.2, each * 0.36, 0.1), Color(1.0, 0.78, 0.44))
					s.box(Vector3(e * q * 0.755, y + each * 0.46, x), Vector3(0.1, each * 0.36, q * 0.2), Color(1.0, 0.78, 0.44))
			s.bar(Vector3(-q, y + 0.9, e * q * 0.98), Vector3(q, y + 0.9, e * q * 0.98), 0.12, Scenery.RED)
			s.bar(Vector3(e * q * 0.98, y + 0.9, -q), Vector3(e * q * 0.98, y + 0.9, q), 0.12, Scenery.RED)
		hip(y + each, q * 1.32, each * (0.62 if i < n - 1 else 1.1), w.get("tile", _tile()))
		s.box(Vector3(0, y + 0.1, 0), Vector3(q * 2.05, 0.3, q * 2.05), Scenery.TIMBER)
		y += each * 1.28
	s.loft([[Vector3(0, y - each * 0.2, 0), 0.3, 0.3], [Vector3(0, y + 4.5, 0), 0.05, 0.05]], 8, Color(0.72, 0.56, 0.28))
	for k in 4:
		s.loft([[Vector3(0, y + k * 0.8, 0), 0.8 - k * 0.14, 0.8 - k * 0.14], [Vector3(0, y + 0.2 + k * 0.8, 0), 0.8 - k * 0.14, 0.8 - k * 0.14]], 12, Color(0.72, 0.56, 0.28))


## Der Weltenbaum. 60 m, Krone 26 m im Halbmesser.
func tree(w: Dictionary) -> void:
	var leaf: Color = w.get("leaf", Color(0.36, 0.48, 0.20))
	tube([[Vector3(0, -4, 0), 9.0, 8.6], [Vector3(0.4, 3, 0), 6.0, 5.8], [Vector3(-0.8, 14, 0.8), 4.4, 4.6], [Vector3(0.6, 26, -0.4), 4.0, 3.8], [Vector3(0, 38, 0), 2.6, 2.6], [Vector3(0.6, 50, 0.4), 0.8, 0.8]], {"folds": 9.0, "deep": 0.10, "seg": 54 if WorldLook.fine else 18, "hewn": 0.05})
	for i in 9:
		var a := i * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var l := rng.randf_range(12.0, 19.0)
		tube([[d * 3.0 + Vector3(0, 6.0, 0), 1.3, 2.4], [d * 7.0 + Vector3(0, 2.6, 0), 1.2, 1.8], [d * l * 0.7 + Vector3(0, 1.0, 0) + d.cross(Vector3.UP) * 1.5, 0.9, 1.1], [d * l + Vector3(0, -1.2, 0), 0.4, 0.4]])
	var balls := []
	for i in 13:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var y := 20.0 + i * 1.9
		var l := lerpf(23.0, 11.0, i / 12.0) * rng.randf_range(0.85, 1.1)
		var mid := d * l * 0.5 + Vector3(0, y + 5.0, 0)
		var end := d * l + Vector3(0, y + rng.randf_range(6.0, 11.0), 0)
		tube([[Vector3(0, y, 0), 1.5, 1.5], [mid, 0.95, 0.95], [end, 0.3, 0.3]])
		balls.append([end, rng.randf_range(6.5, 8.6)])
		balls.append([mid + Vector3(0, 4.0, 0), rng.randf_range(5.0, 6.6)])
	balls.append([Vector3(0, 53, 0), 10.0])
	done(w.get("tint", Color(0.60, 0.48, 0.38)), 0.3)
	s._crown(balls, leaf, 90 if WorldLook.fine else 26, rng)


## Gerippe eines Drachen, halb im Boden. 46 m lang, Kopf nach +x.
func bones(_w: Dictionary) -> void:
	var spine := []
	for i in 15:
		var t := i / 14.0
		spine.append([Vector3(lerpf(-24, 14, t), 9.5 * sin(t * PI * 0.86) - 1.5, sin(t * 4.0) * 2.4), lerpf(0.4, 1.0, sin(t * PI)), lerpf(0.4, 1.1, sin(t * PI))])
	tube(spine)
	for i in 15:
		var p: Vector3 = spine[i][0]
		var r: float = spine[i][1]
		tube([[p + Vector3(-0.3, 0, 0), r * 1.5, r * 1.4], [p + Vector3(0.3, 0, 0), r * 1.5, r * 1.4]], {"side": Vector3.UP})
		tube([[p, r * 0.5, r * 0.3], [p + Vector3(-0.8, r * 2.6, 0), 0.08, 0.08]])
		if i > 3 and i < 13:
			var k := sin((i - 3) / 9.0 * PI) * 5.0 + 2.6
			for e: float in [-1.0, 1.0]:
				tube([[p, 0.42, 0.42], [p + Vector3(-0.3, 0.6, e * k * 0.7), 0.44, 0.40], [p + Vector3(-0.8, -k * 0.35, e * k * 1.15), 0.38, 0.36], [p + Vector3(-0.6, -k * 1.05, e * k * 0.95), 0.30, 0.28], [p + Vector3(0.2, -k * 1.7, e * k * 0.45), 0.10, 0.10]])
	var h := Vector3(18.5, 2.6, 0.4)
	tube([[Vector3(14, 1.2, 1.6), 1.0, 1.0], [h + Vector3(-1.6, 0.8, 0), 1.3, 1.4]])
	tube([[h + Vector3(-2.2, 1.0, 0), 1.5, 1.3], [h + Vector3(0, 1.4, 0), 2.5, 2.0], [h + Vector3(2.6, 0.7, 0), 1.9, 1.3], [h + Vector3(7.0, -0.6, 0), 1.0, 0.7], [h + Vector3(8.0, -0.9, 0), 0.5, 0.4]])
	for e: float in [-1.0, 1.0]:
		tube([[h + Vector3(-1.4, 0.0, e * 1.7), 0.5, 0.6], [h + Vector3(3.0, -2.0, e * 1.5), 0.45, 0.6], [h + Vector3(7.4, -2.6, e * 0.4), 0.3, 0.3]])
		tube([[h + Vector3(-1.2, 2.2, e * 1.4), 0.7, 0.7], [h + Vector3(-4.6, 4.6, e * 3.0), 0.5, 0.5], [h + Vector3(-8.6, 5.4, e * 3.6), 0.08, 0.08]])
		for i in 7:
			tube([[h + Vector3(2.4 + i * 0.8, -0.2 - i * 0.13, e * (1.5 - i * 0.13)), 0.2, 0.2], [h + Vector3(2.5 + i * 0.8, -1.5 - i * 0.13, e * (1.4 - i * 0.13)), 0.03, 0.03]], {"seg": 6})
	done(BONE, 0.0)
	for e: float in [-1.0, 1.0]:
		s.box(h + Vector3(1.5, 1.5, e * 2.15), Vector3(1.3, 0.8, 0.5), Color(0.06, 0.05, 0.05), Vector3(0, e * 14.0, -14))


## Eine Hand, die aus dem Boden greift. 24 m.
func hand(w: Dictionary) -> void:
	tube([[Vector3(-1, -5, 0), 4.0, 3.4], [Vector3(-0.6, 5, 0), 3.2, 2.7], [Vector3(0, 8, 0), 3.4, 2.4]])
	tube([[Vector3(0, 7, 0), 3.2, 2.2], [Vector3(0.2, 11, 0), 4.6, 2.0], [Vector3(0.6, 15, 0), 4.6, 1.7]])
	for i in 4:
		var z := (i - 1.5) * 2.3
		var l: float = [0.86, 1.0, 0.95, 0.74][i]
		tube([[Vector3(0.4, 14, z), 1.15, 1.1], [Vector3(-0.2, 19.0 * l + 1.0, z * 1.25), 1.05, 1.0], [Vector3(2.2, 23.0 * l + 1.0, z * 1.35), 0.95, 0.9], [Vector3(5.0, 24.2 * l, z * 1.3), 0.6, 0.6]])
	tube([[Vector3(0.6, 9, 3.4), 1.5, 1.3], [Vector3(2.4, 12.5, 6.4), 1.3, 1.2], [Vector3(5.2, 15.6, 6.0), 0.7, 0.7]])
	done(w.get("tint", Color(-1, 0, 0)), 0.3)


## Ein Bogen aus gewachsenem Fels. how: wide, tall, thick.
func arch(w: Dictionary) -> void:
	var a: float = float(w.get("wide", 30.0)) * 0.5
	var h: float = w.get("tall", 20.0)
	var t: float = w.get("thick", 4.0)
	var r := []
	for i in 11:
		var q := PI * i / 10.0
		r.append([Vector3(0, sin(q) * h - (4.0 if i in [0, 10] else 0.0), -cos(q) * a), t * lerpf(1.5, 0.8, sin(q)), t * lerpf(1.5, 0.75, sin(q))])
	tube(r, {"hewn": 0.22, "side": Vector3.RIGHT})
	done()


## Pfeiler und Bögen einer alten Wasserleitung. how: n, tall, step, broken.
func aqueduct(w: Dictionary) -> void:
	var n: int = w.get("n", 5)
	var h: float = w.get("tall", 22.0)
	var d: float = w.get("step", 11.0)
	var gone: int = w.get("broken", 2)
	var c := _wall()
	s.stuff = Surfaces.CLAY if region in [0, 2] else Surfaces.STONE
	for i in n + 1:
		var x := (i - n * 0.5) * d
		var y := -8.0
		var k := 0
		while y < h * 0.72:
			s.box(Vector3(x, y + 1.0, 0), Vector3(2.6, 2.0, 3.6), c.darkened(0.05 * (k % 3)))
			y += 2.0
			k += 1
		s.box(Vector3(x, h * 0.74, 0), Vector3(3.2, 0.6, 4.2), c.lightened(0.06))
		if i == n or i == gone:
			continue
		for q in 9:
			var a := PI * (q + 0.5) / 9.0
			s.box(Vector3(x + d * 0.5 - cos(a) * (d * 0.5 - 0.9), h * 0.74 + sin(a) * h * 0.18, 0), Vector3(1.5, 1.7, 3.4), c.lightened(0.05 * (q % 2)), Vector3(0, 0, 90.0 - rad_to_deg(a)))
		s.box(Vector3(x + d * 0.5, h, 0), Vector3(d, 1.8, 3.8), c)
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(x + d * 0.5, h + 1.3, e * 1.7), Vector3(d - 0.1, 0.9, 0.5), c.lightened(0.07))
			s.box(Vector3(x + d * 0.5 + e * d * 0.36, h * 0.86, 0), Vector3(d * 0.2, h * 0.16, 3.2), c.darkened(0.08))
	s.stuff = -1


## Ein Ring, der im Himmel hängt, zerbrochen. how: wide (Halbmesser).
func ring(w: Dictionary) -> void:
	var r: float = w.get("wide", 22.0)
	var hot := Color(0.72, 0.45, 1.0) if region in [3, 4] else Color(1.0, 0.72, 0.40)
	for i in 5:
		var a0 := i * TAU / 5.0 + 0.14
		var a1 := a0 + TAU / 5.0 - 0.28
		var out := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0) * (1.5 * (i % 3))
		out = Vector3(0, out.y, out.x)
		var line := []
		for k in 7:
			var a := lerpf(a0, a1, k / 6.0)
			line.append([Vector3(0, sin(a) * r, cos(a) * r) + out, 1.6, 2.2])
		tube(line, {"side": Vector3.RIGHT, "seg": 8, "hewn": 0.03})
		for k in 3:
			var a := lerpf(a0, a1, (k + 0.5) / 3.0)
			for e: float in [-1.0, 1.0]:
				s.box(Vector3(e * 1.62, sin(a) * r, cos(a) * r) + out, Vector3(0.12, 2.0, 0.6), hot, Vector3(rad_to_deg(-a) + 90.0, 0, 0))
			s.halo(Vector3(1.8, sin(a) * r, cos(a) * r) + out, 3.0, Color(hot, 0.25))
	done(w.get("tint", Color(-1, 0, 0)), 0.1)


## Ein Wasserfall: `at` ist die Kante oben. how: tall, wide.
func fall(w: Dictionary) -> void:
	if _fall == null:
		_fall = ShaderMaterial.new()
		_fall.shader = preload("res://assets/shaders/fall.gdshader")
	var h: float = w.get("tall", 24.0)
	var wide: float = float(w.get("wide", 7.0)) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	const M := 8
	for sheet in 2:
		for i in N + 1:
			var t := i / float(N)
			var out := 1.2 + 1.3 * sheet + 3.0 * (1.0 - pow(1.0 - minf(t * 2.2, 1.0), 2.0)) * (0.7 + 0.5 * sheet)
			for k in M + 1:
				var q := k / float(M) * 2.0 - 1.0
				var spread := wide * (1.0 + t * 0.25) * (1.0 - 0.25 * sheet)
				st.set_uv(Vector2(q * wide + sheet * 5.3, t * h))
				st.set_uv2(Vector2(q, 0))
				st.set_color(Color(1, 1, 1, t))
				st.set_normal(Vector3(1, 0.3, q * 0.6).normalized())
				st.add_vertex(Vector3(out - 1.6 + (1.0 - q * q) * 0.9 if i > 0 else -1.5, 0.12 - pow(t, 1.25) * h, q * spread))
	for sheet in 2:
		for i in N:
			for k in M:
				var a := sheet * (N + 1) * (M + 1) + i * (M + 1) + k
				for e: int in [a, a + 1, a + M + 1, a + 1, a + M + 2, a + M + 1]:
					st.add_index(e)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _fall
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	for i in 7:
		s.halo(Vector3(3.0 + rng.randf() * 3.0, -h + rng.randf_range(0.0, h * 0.14), rng.randf_range(-1.0, 1.0) * wide * 1.2), wide * rng.randf_range(0.9, 1.7), Color(0.55, 0.65, 0.70, 0.13))


## Der Riss am Himmel. how: tall, hue.
func tear(w: Dictionary) -> void:
	var hue: Color = w.get("hue", Color(0.62, 0.30, 1.0))
	if not _tears.has(hue):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/tear.gdshader")
		m.set_shader_parameter("hue", hue)
		_tears[hue] = m
	var h: float = w.get("tall", 60.0)
	var q := QuadMesh.new()
	q.size = Vector2(h * 0.62, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _tears[hue]
	mi.rotation.y = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.16, 0.42) * h
		tube([[Vector3(rng.randf_range(-6, 6), sin(a) * r * 1.2 - 1.4, cos(a) * r), 0.2, 0.2], [Vector3(0, sin(a) * r * 1.2, cos(a) * r), rng.randf_range(1.0, 2.6), rng.randf_range(0.8, 2.2)], [Vector3(rng.randf_range(-1, 1), sin(a) * r * 1.2 + rng.randf_range(1.2, 3.0), cos(a) * r), 0.3, 0.3]], {"hewn": 0.2})
	done()


## Eine Stadt: Türme dicht an dicht. how: wide (Halbmesser), n, tall.
func city(w: Dictionary) -> void:
	var r: float = w.get("wide", 26.0)
	var n: int = w.get("n", 26)
	var tall: float = w.get("tall", 26.0)
	var c := _wall()
	for i in n:
		var a := i * 2.39996
		var d := r * sqrt((i + 0.4) / n)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := tall * lerpf(1.0, 0.32, d / r) * rng.randf_range(0.7, 1.15)
		var q := rng.randf_range(1.9, 3.4)
		s.stuff = Surfaces.CLAY if i % 2 else Surfaces.PLASTER
		var floors := maxi(1, int(h / 5.0))
		for k in floors:
			var z := q * (1.0 - 0.13 * k)
			s.box(p + Vector3(0, h * (k + 0.5) / floors, 0), Vector3(z * 2, h / floors, z * 2), c.darkened(rng.randf() * 0.12), Vector3(0, a * 40.0, 0))
			s.box(p + Vector3(0, h * (k + 1.0) / floors, 0), Vector3(z * 2.3, 0.3, z * 2.3), c.lightened(0.08), Vector3(0, a * 40.0, 0))
			for e in 4:
				if rng.randf() < 0.62:
					var g := deg_to_rad(-a * 40.0) + e * PI * 0.5
					s.box(p + Vector3(cos(g) * z, h * (k + rng.randf_range(0.35, 0.65)) / floors, sin(g) * z), Vector3(0.14, 1.0, 0.7), Color(1.0, 0.78, 0.44), Vector3(0, -rad_to_deg(g), 0))
		s.stuff = Surfaces.TILE
		s.loft([[Vector3(0, h, 0), q * 1.5, q * 1.5], [Vector3(0, h + q * 1.6, 0), 0.05, 0.05]], 4, _tile(), p, Vector3(0, 45.0 + a * 40.0, 0))
	s.stuff = -1


## Ein Leuchtturm auf seinem Fels.
func lighthouse(w: Dictionary) -> void:
	tube([[Vector3(0, -14, 0), 13, 12], [Vector3(0, -2, 0), 9.5, 9], [Vector3(0, 1.0, 0), 7.5, 7], [Vector3(0, 1.4, 0), 5, 5]], {"hewn": 0.2})
	done()
	var h: float = w.get("tall", 30.0)
	w["tall"] = h
	w["wide"] = 3.6
	w["roof"] = true
	tower(w)
	s.stuff = -1
	s.box(Vector3(0, h - 1.4, 0), Vector3(5.6, 2.4, 5.6), Color(1.0, 0.86, 0.5))
	s.halo(Vector3(0, h - 1.2, 0), 13.0, Color(1.0, 0.75, 0.4, 0.5))
	s.halo(Vector3(0, h - 1.2, 0), 32.0, Color(1.0, 0.7, 0.35, 0.18))


## Schwebende Insel mit Bäumen und Wasserfall.
func isle(w: Dictionary) -> void:
	var r: float = w.get("wide", 14.0)
	tube([[Vector3(0, 0.4, 0), r * 0.7, r * 0.7], [Vector3(0, -0.4, 0), r, r], [Vector3(0, -r * 0.35, 0), r * 0.82, r * 0.8], [Vector3(r * 0.1, -r * 0.8, 0), r * 0.42, r * 0.45], [Vector3(0, -r * 1.35, 0), r * 0.1, r * 0.1]], {"hewn": 0.22})
	done(Color(-1, 0, 0), 0.7)
	var balls := []
	for i in 5:
		var a := i * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * r * 0.45
		s.stuff = Surfaces.BARK
		s.bar(p, p + Vector3(0.4, r * 0.4, 0), 0.4, Color(0.36, 0.29, 0.23))
		s.stuff = -1
		balls.append([p + Vector3(0.4, r * 0.45, 0), r * 0.2])
	s._crown(balls, w.get("leaf", Color(0.40, 0.50, 0.22)), 30 if WorldLook.fine else 12, rng)
	if w.get("water", true):
		fall({"tall": r * 2.2, "wide": r * 0.3})
