class_name Mason
extends RefCounted
## Baut das Bild zu den Bauten der Karten (world/works.gd): Felsen und Tritte
## aus demselben Stoff wie das Gelände, Mauern, Treppen, Brücken, Gänge aus
## Quadern und Bohlen. Steht im Ursprung wie der Körper; Maße in Metern.

const CLAY := Color(0.80, 0.60, 0.38)
const VOID := Color(0.46, 0.40, 0.62)

var s: Scenery
var look: WorldLook
var region := 0
var rock_mat: ShaderMaterial
var b: SolidBrush
var _rocks := {}


func _init(l: WorldLook) -> void:
	look = l
	s = l.scenery


# ---------------------------------------------------------------------------
# Fels
# ---------------------------------------------------------------------------

## Maße eines Felsblocks (Fundus "crag"): halbe Breite, Höhe, halbe Tiefe.
static func crag_size(n: int) -> Vector3:
	return [Vector3(2.0, 3.4, 1.7), Vector3(1.6, 5.2, 1.5), Vector3(2.8, 2.6, 2.0), Vector3(2.2, 6.8, 1.8), Vector3(1.4, 2.4, 1.6), Vector3(3.2, 4.2, 2.2), Vector3(1.8, 4.4, 2.4), Vector3(2.5, 3.0, 2.6), Vector3(1.5, 8.0, 1.6)][n % 9]


## Ein gewachsener Fels. flat: oben eben (man steht darauf).
static func stone(r: Vector3, seed_: int, flat: bool, sharp := 1.0) -> ArrayMesh:
	var fine := WorldLook.fine
	var seg := 28 if fine else 16
	var rows := clampi(int(r.y / (0.55 if fine else 1.0)), 5, 22)
	var no := FastNoiseLite.new()
	no.seed = seed_
	no.frequency = 0.34 / maxf(minf(r.x, r.z), 0.6) * 1.6
	no.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	no.fractal_octaves = 3
	var cuts := []
	for i in 9:
		var a := no.get_noise_1d(i * 91.7) * 7.0 + i * 2.4
		cuts.append([Vector2(cos(a), sin(a)), 0.72 + 0.22 * absf(no.get_noise_1d(i * 37.0 + 9.0))])
	var rings: Array[PackedVector3Array] = []
	var ring := func(y: float, k: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in seg:
			var a := TAU * i / seg
			var d := Vector2(cos(a), sin(a))
			var l := 1.0
			for q: Array in cuts:
				var on := d.dot(q[0])
				if on > 0.05:
					l = minf(l, (float(q[1]) + 0.05 * sin(y * 1.7 + float(q[1]) * 50.0)) / on)
			var p := Vector3(d.x * r.x, y, d.y * r.z) * Vector3(l * 1.22, 1, l * 1.22)
			l = 1.0 + (no.get_noise_3dv(p * Vector3(1, 0.7, 1)) - 0.1) * 0.26 * sharp
			out.append(Vector3(p.x * l * k, y, p.z * l * k))
		return out
	if flat:
		# Oben 0, nach unten bis -r.y; die Kante ist angeschlagen.
		rings.append(ring.call(0.0, 0.55))
		rings.append(ring.call(0.0, 0.93))
		rings.append(ring.call(-0.10, 1.0))
		for i in rows:
			var q := (i + 1.0) / rows
			rings.append(ring.call(-0.1 - (r.y - 0.1) * q, 1.0 + 0.16 * q))
	else:
		rings.append(ring.call(r.y, 0.16))
		for i in rows:
			var q := (i + 1.0) / rows
			rings.append(ring.call(r.y * (1.0 - q) - 1.2 * q, 0.34 + 0.66 * pow(q, 0.62)))
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	v.append(Vector3(0, rings[0][0].y, 0))
	for o in rings:
		v.append_array(o)
	for i in seg:
		idx.append_array(PackedInt32Array([0, 1 + i, 1 + (i + 1) % seg]))
	for k in rings.size() - 1:
		for i in seg:
			var a := 1 + k * seg + i
			var e := 1 + k * seg + (i + 1) % seg
			idx.append_array(PackedInt32Array([a, a + seg, e, e, a + seg, e + seg]))
	return faceted(v, idx, Color(0, 0.0 if not flat else 0.5, 0.75 if not flat else 0.2, 1.0))


## Netz mit halb weichen Kanten, wie gebrochener Stein.
static func faceted(v: PackedVector3Array, idx: PackedInt32Array, c: Color) -> ArrayMesh:
	var soft := PackedVector3Array()
	soft.resize(v.size())
	for i in range(0, idx.size(), 3):
		var n := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]])
		for e in 3:
			soft[idx[i + e]] += n
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	for i in range(0, idx.size(), 3):
		var n := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]]).normalized()
		if n == Vector3.ZERO:
			continue
		for e in 3:
			pts.append(v[idx[i + e]])
			nor.append((n * 0.5 + soft[idx[i + e]].normalized() * 0.5).normalized())
	var col := PackedColorArray()
	col.resize(pts.size())
	col.fill(c)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static var _pebble: ArrayMesh

static func pebble() -> ArrayMesh:
	if _pebble == null:
		var was := WorldLook.fine
		WorldLook.fine = false
		_pebble = stone(Vector3(0.9, 1.1, 0.8), 5, false)
		WorldLook.fine = was
	return _pebble


func _crag(n: int) -> ArrayMesh:
	if not _rocks.has(n):
		_rocks[n] = stone(crag_size(n), n * 17 + 3, false)
	return _rocks[n]


func rock(root: Node3D, mesh: Mesh, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = rock_mat
	mi.transform = xf
	root.add_child(mi)
	return mi


# ---------------------------------------------------------------------------
# Bauten
# ---------------------------------------------------------------------------

func put(root: Node3D, w: Dictionary) -> void:
	match String(w.k):
		"prop":
			if w.make == "crag":
				rock(root, _crag(w.n), Transform3D(Basis(Vector3.UP, -float(w.yaw)).scaled(Vector3.ONE * float(w.scale)), w.at))
			else:
				s.put(root, w.make, w.n, w.at, -float(w.yaw), w.scale)
		"post":
			_post(root, w)
		"slab":
			_slab(root, w)
		"ramp":
			_ramp(root, w)
		"wall":
			_wall(root, w)
		"bridge":
			_bridge(root, w)
		"vault":
			_vault(root, w)
		"hull":
			_hull(root, w)


func _begin() -> void:
	b = SolidBrush.new()
	s.b = b
	s.stuff = -1


## Was gebaut ist, hinstellen. Es kann zerbrechen; `w.frail`: auch als Boden.
func _end(root: Node3D, xf: Transform3D, w: Dictionary, ground: float, tough := 0.0) -> void:
	if b.empty():
		return
	var n := b.bake(look.solid, look.light, look.glow)
	n.transform = xf
	root.add_child(n)
	var opts := {"ground": ground}
	if tough > 0.0:
		opts["tough"] = tough
	if w.has("frail"):
		opts.merge({"back": true, "on_down": _walk.bind(w, false), "on_back": _walk.bind(w, true)})
	else:
		opts["stands"] = true
	look.ruins.add(n, "plank" if w.has("frail") else "", opts)


## Der Boden fehlt, solange er in Stücken liegt. Online bleibt er.
func _walk(w: Dictionary, on: bool) -> void:
	var body: Node = w.get("body")
	if not is_instance_valid(body) or Net.is_coop() or VersusData.on():
		return
	for c in body.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", not on)


func _stone() -> Color:
	return [Color(0.50, 0.46, 0.46), Color(0.50, 0.53, 0.56), CLAY, Color(0.46, 0.50, 0.44), VOID][region]


func _wood() -> Color:
	return [Color(0.40, 0.29, 0.22), Color(0.50, 0.41, 0.32), Color(0.52, 0.38, 0.24), Color(0.46, 0.34, 0.23), Color(0.34, 0.26, 0.42)][region]


func _post(root: Node3D, w: Dictionary) -> void:
	var r: float = w.r
	var h: float = w.h
	var seed_ := int(w.n) * 13 + int(absf(w.at.x) * 7.0)
	match String(w.look):
		"rock":
			rock(root, stone(Vector3(r, h, r), seed_, true), Transform3D(Basis.IDENTITY, w.at))
		"island":
			var m := stone(Vector3(r, h, r), seed_, true, 1.3)
			# Nach unten spitz zulaufend.
			var a := m.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var k := clampf(-v[i].y / h, 0.0, 1.0)
				k = 1.0 - 0.94 * pow(k, 1.3)
				v[i] = Vector3(v[i].x * k, v[i].y, v[i].z * k)
			a[Mesh.ARRAY_VERTEX] = v
			var out := ArrayMesh.new()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			rock(root, out, Transform3D(Basis.IDENTITY, w.at))
			if region == 4:
				_begin()
				var rng := RandomNumberGenerator.new()
				rng.seed = seed_
				s.crystal_at(Vector3(r * 0.15, -h * 0.55, 0), -h * 0.4, rng)
				_end(root, Transform3D(Basis.IDENTITY, w.at), w, -90.0)
		"mast":
			_mast(root, w)
		"disc":
			_disc(root, w)
		"tower":
			_tower(root, w)
		"trunk":
			_begin()
			s.stuff = Surfaces.BARK
			s.loft([[Vector3(0, -h, 0), r * 1.7, r * 1.7], [Vector3(0, -h + r * 1.5, 0), r * 1.12, r * 1.12], [Vector3(0, 0, 0), r * 0.9, r * 0.9]], 16, Color(0.40, 0.33, 0.26))
			for k in 7:
				var a := TAU * k / 7.0 + seed_
				s.bar(Vector3(cos(a) * r * 0.8, -h + r * 1.6, sin(a) * r * 0.8), Vector3(cos(a) * r * 2.6, -h - 0.1, sin(a) * r * 2.6), r * 0.3, Color(0.38, 0.31, 0.24))
			s.stuff = -1
			_end(root, Transform3D(Basis.IDENTITY, w.at), w, -h)
		"stump":
			_begin()
			s.stuff = Surfaces.BARK
			s.loft([[Vector3(0, -h, 0), r * 1.35, r * 1.35], [Vector3(0, -h * 0.5, 0), r * 1.04, r * 1.04], [Vector3(0, -0.12, 0), r, r], [Vector3(0, -0.02, 0), r * 0.93, r * 0.93]], 16, Color(0.38, 0.31, 0.24))
			s.stuff = Surfaces.WOOD
			for k in 4:
				s.loft([[Vector3(0, -0.03, 0), r * (0.9 - k * 0.2), r * (0.9 - k * 0.2)], [Vector3(0, k * 0.008, 0), r * (0.9 - k * 0.2), r * (0.9 - k * 0.2)]], 16, Color(0.62, 0.48, 0.32).darkened(0.12 * (k % 2)))
			s.stuff = -1
			_end(root, Transform3D(Basis.IDENTITY, w.at), w, -h)
		_:
			_begin()
			var c := _stone()
			var y := -h
			var i := 0
			s.stuff = Surfaces.STONE if region != 2 else Surfaces.CLAY
			while y < -0.45:
				var d := minf(0.95, -0.45 - y)
				var q := r * (0.90 if i % 3 else 0.93)
				s.loft([[Vector3(0, y, 0), q, q], [Vector3(0, y + d - 0.03, 0), q, q]], 16, c.darkened(0.05 * (i % 3)))
				y += d
				i += 1
			s.loft([[Vector3(0, -0.45, 0), r * 0.92, r * 0.92], [Vector3(0, -0.25, 0), r * 1.02, r * 1.02], [Vector3(0, 0, 0), r * 1.0, r * 1.0]], 16, c.lightened(0.06))
			s.stuff = -1
			_end(root, Transform3D(Basis.IDENTITY, w.at), w, -h)


## Ein Turm, um den sich ein Weg windet: Lagen aus Quadern, Fenster, Bänder.
func _tower(root: Node3D, w: Dictionary) -> void:
	_begin()
	var r: float = w.r
	var h: float = w.h
	var c := _stone()
	var y := -h
	var i := 0
	while y < -0.1:
		var belt := i % 4 == 3
		var d := minf(1.0 if belt else 3.0, -y)
		s.stuff = Surfaces.CLAY if region == 2 else Surfaces.STONE
		var q := r * (1.0 if belt else 0.965)
		s.loft([[Vector3(0, y, 0), q, q], [Vector3(0, y + d, 0), q, q]], 32, c.lightened(0.07) if belt else c.darkened(0.05 * (i % 3)))
		if not belt:
			for k in 9:
				var a := TAU * (k + 0.5 * (i % 2)) / 9.0
				if (k + i) % 3 == 0:
					s.box(Vector3(cos(a) * q, y + 1.6, sin(a) * q), Vector3(0.3, 1.9, 1.1), Color(1.0, 0.78, 0.44), Vector3(0, -rad_to_deg(a), 0))
				else:
					s.box(Vector3(cos(a) * q, y + 1.5, sin(a) * q), Vector3(0.7, 3.0, 0.9), c.darkened(0.1), Vector3(0, -rad_to_deg(a), 0))
		y += d
		i += 1
	s.stuff = -1
	_end(root, Transform3D(Basis.IDENTITY, w.at), w, -h - 1.0, 60.0)


## Eine runde Bühne: Platten im Kreis, Rand aus Quadern, darunter Kragsteine.
func _disc(root: Node3D, w: Dictionary) -> void:
	_begin()
	var r: float = w.r
	var h: float = w.h
	var c := _stone()
	s.stuff = Surfaces.CLAY if region == 2 else Surfaces.STONE
	s.loft([[Vector3(0, -h, 0), r * 0.80, r * 0.80], [Vector3(0, -h * 0.45, 0), r * 0.95, r * 0.95], [Vector3(0, -0.32, 0), r * 0.97, r * 0.97]], 36, c.darkened(0.15))
	s.stuff = Surfaces.PAVING
	s.loft([[Vector3(0, -0.3, 0), r * 0.96, r * 0.96], [Vector3(0, -0.02, 0), r * 0.96, r * 0.96]], 36, c.lightened(0.02))
	s.stuff = Surfaces.CLAY if region == 2 else Surfaces.STONE
	var n := int(TAU * r / 1.5)
	for i in n:
		var a := TAU * i / n
		var q := fposmod(sin(i * 12.9 + r) * 43758.5, 1.0)
		s.box(Vector3(cos(a) * (r - 0.45), -0.17 + q * 0.03, sin(a) * (r - 0.45)), Vector3(0.95, 0.42, TAU * r / n - 0.05), c.lightened(0.04 + 0.08 * q), Vector3(0, -rad_to_deg(a), 0))
	for i in 12:
		var a := TAU * i / 12.0
		s.box(Vector3(cos(a) * r * 0.86, -h * 0.75, sin(a) * r * 0.86), Vector3(r * 0.2, h * 0.7, 0.7), c.darkened(0.08), Vector3(0, -rad_to_deg(a), 0))
	s.stuff = -1
	_end(root, Transform3D(Basis.IDENTITY, w.at), w, -h - 0.2, 12.0)


func _slab(root: Node3D, w: Dictionary) -> void:
	var z: Vector3 = w.size
	var xf := Works.xf(w.at, w.yaw)
	var seed_ := int(w.get("n", 0)) * 7 + int(absf(w.at.z) * 5.0)
	var kind := String(w.look)
	if kind == "ledge" or kind == "rock":
		# Ein Felsabsatz: breiter Block, oben eben.
		rock(root, stone(Vector3(z.x * 0.56, z.y, z.z * 0.56), seed_, true, 0.8), xf)
		return
	_begin()
	match kind:
		"roof":
			_roof(z, seed_)
		"plank", "deck":
			_planks(z, _wood(), kind == "deck", seed_)
		"clay":
			_masonry(z, CLAY, Surfaces.CLAY, seed_)
		"glass":
			s.stuff = Surfaces.CRYSTAL
			s.box(Vector3(0, -z.y * 0.5, 0), z, Color(0.62, 0.52, 0.95))
			s.stuff = -1
			s.halo(Vector3(0, 0.1, 0), z.x * 0.7, Color(0.6, 0.4, 1.0, 0.22))
		"gold":
			_masonry(z, Color(0.62, 0.50, 0.30), Surfaces.STONE, seed_)
		"floor":
			s.stuff = Surfaces.PLANKS
			s.box(Vector3(0, -z.y * 0.5, 0), z, Color(0.50, 0.34, 0.22))
			s.stuff = -1
			for e: float in [-1.0, 1.0]:
				s.box(Vector3(0, -0.14, e * z.z * 0.5), Vector3(z.x + 0.2, 0.32, 0.22), Scenery.RED.darkened(0.2))
				s.box(Vector3(e * z.x * 0.5, -0.14, 0), Vector3(0.22, 0.32, z.z + 0.2), Scenery.RED.darkened(0.2))
		_:
			_masonry(z, _stone(), Surfaces.STONE, seed_)
	_end(root, xf, w, -z.y - 0.2, 6.0 if not w.has("frail") else clampf(1.6 + z.x * 0.3, 1.8, 4.5))


## Gemauerter Block mit Deckplatten.
func _masonry(z: Vector3, c: Color, stuff: int, seed_: int) -> void:
	s.stuff = stuff
	if z.y > 0.45:
		s.box(Vector3(0, -0.3 - (z.y - 0.3) * 0.5, 0), Vector3(z.x - 0.16, z.y - 0.3, z.z - 0.16), c.darkened(0.12))
	var nx := maxi(1, roundi(z.x / 1.15))
	var nz := maxi(1, roundi(z.z / 1.15))
	var t := minf(0.3, z.y)
	for i in nx:
		for k in nz:
			var on_edge := i == 0 or k == 0 or i == nx - 1 or k == nz - 1
			if not on_edge and nx * nz > 30:
				continue
			var q := fposmod(sin((i * 12.9 + k * 78.2 + seed_) * 1.7) * 43758.5, 1.0)
			s.box(Vector3(((i + 0.5) / nx - 0.5) * z.x, -t * 0.5 - q * 0.02, ((k + 0.5) / nz - 0.5) * z.z), Vector3(z.x / nx - 0.035, t, z.z / nz - 0.035), c.lightened(0.02 + q * 0.09))
	if nx * nz > 30:
		s.box(Vector3(0, -t * 0.5 - 0.03, 0), Vector3(z.x - 2.0 * z.x / nx, t, z.z - 2.0 * z.z / nz), c.lightened(0.04))
	s.stuff = -1


## Ein flaches Dach, auf dem man läuft: Ziegel am Rand, Balken, darunter Haus.
func _roof(z: Vector3, _seed: int) -> void:
	var tile := Color(0.27, 0.28, 0.42)
	if region == 3:
		tile = Color(0.24, 0.40, 0.34)
	s.stuff = Surfaces.TILE
	s.box(Vector3(0, -0.09, 0), Vector3(z.x, 0.18, z.z), tile)
	for e: float in [-1.0, 1.0]:
		s.box(Vector3(0, -0.26, e * (z.z * 0.5 + 0.22)), Vector3(z.x + 0.9, 0.12, 0.9), tile.darkened(0.06), Vector3(e * 24, 0, 0))
		s.box(Vector3(e * (z.x * 0.5 + 0.22), -0.26, 0), Vector3(0.9, 0.12, z.z + 0.9), tile.darkened(0.06), Vector3(0, 0, -e * 24))
	s.stuff = -1
	var n := int(z.x / 0.6)
	for i in n + 1:
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(lerpf(-0.5, 0.5, i / float(n)) * z.x, -0.2, e * (z.z * 0.5 + 0.2)), Vector3(0.11, 0.1, 0.95), tile.darkened(0.2), Vector3(e * 24, 0, 0))
	if z.y < 1.5:
		return
	var h := z.y - 0.4
	var wall := Color(0.66, 0.56, 0.48).darkened(0.1)
	s.stuff = Surfaces.PLASTER
	s.box(Vector3(0, -0.4 - h * 0.5, 0), Vector3(z.x - 0.7, h, z.z - 0.7), wall)
	s.stuff = -1
	for x: float in [-0.5, 0.0, 0.5]:
		for e: float in [-0.5, 0.5]:
			s.box(Vector3(x * (z.x - 0.6), -0.4 - h * 0.5, e * (z.z - 0.6)), Vector3(0.2, h, 0.2), Scenery.TIMBER)
	for e: float in [-1.0, 1.0]:
		s.box(Vector3(0, -0.55, e * (z.z * 0.5 - 0.3)), Vector3(z.x - 0.5, 0.2, 0.2), Scenery.TIMBER)
		for x: float in [-0.25, 0.25]:
			s.box(Vector3(x * z.x, -h * 0.45, e * (z.z * 0.5 - 0.33)), Vector3(1.0, 0.9, 0.06), Color(1.0, 0.76, 0.42))
			for k in 3:
				s.box(Vector3(x * z.x + (k - 1) * 0.3, -h * 0.45, e * (z.z * 0.5 - 0.28)), Vector3(0.06, 0.95, 0.06), Scenery.TIMBER)


func _planks(z: Vector3, c: Color, legs: bool, seed_: int) -> void:
	s.stuff = Surfaces.WOOD
	var n := maxi(3, int(z.x / 0.34))
	for i in n:
		var q := fposmod(sin(i * 12.9 + seed_) * 43758.5, 1.0)
		s.box(Vector3(((i + 0.5) / n - 0.5) * z.x, -0.05 - q * 0.015, (q - 0.5) * 0.14), Vector3(z.x / n - 0.025, 0.1, z.z + q * 0.2), c.darkened(0.16 * q))
	for e: float in [-0.36, 0.36]:
		s.box(Vector3(0, -0.2, e * z.z), Vector3(z.x, 0.2, 0.18), c.darkened(0.3))
	if legs or z.y > 1.2:
		for x: float in [-0.42, 0.42]:
			for e: float in [-0.42, 0.42]:
				s.post(Vector3(x * z.x, -z.y, e * z.z), z.y - 0.15, 0.13, c.darkened(0.28))
			s.bar(Vector3(x * z.x, -0.4, -0.42 * z.z), Vector3(x * z.x, -minf(z.y, 3.0), 0.42 * z.z), 0.06, c.darkened(0.25))
	s.stuff = -1


func _ramp(root: Node3D, w: Dictionary) -> void:
	_begin()
	var d: Vector3 = w.b - w.a
	var long := Vector2(d.x, d.z).length()
	var n := maxi(2, int(ceilf(absf(d.y) / 0.21)))
	var c := _stone()
	var wood := String(w.look) == "wood"
	for i in n:
		var q := (i + 0.5) / n
		var y := d.y * q + absf(d.y) / n * 0.5 - 0.03
		var x := long * q
		if wood:
			s.stuff = Surfaces.WOOD
			s.box(Vector3(x, y - 0.05, 0), Vector3(long / n + 0.05, 0.1, w.w), _wood().darkened(0.05 * (i % 3)))
		else:
			s.stuff = Surfaces.STONE if region != 2 else Surfaces.CLAY
			s.box(Vector3(x, y - 0.45, 0), Vector3(long / n + 0.03, 0.9, w.w), c.darkened(0.05 * ((i * 5) % 3)))
	for e: float in [-1.0, 1.0]:
		var z: float = e * (float(w.w) * 0.5 + 0.2)
		if wood:
			s.bar(Vector3(0, -0.15, z), Vector3(long, d.y - 0.15, z), 0.12, _wood().darkened(0.25))
		else:
			var m := maxi(2, int(long / 1.4))
			for i in m:
				var q := (i + 0.5) / m
				s.box(Vector3(long * q, d.y * q - 0.1, z), Vector3(long / m - 0.04, 1.3, 0.42), c.lightened(0.05 * (i % 2)))
	s.stuff = -1
	_end(root, Works.xf(w.a, atan2(d.z, d.x)), w, minf(0.0, d.y) - 0.5, 9.0)


func _wall(root: Node3D, w: Dictionary) -> void:
	_begin()
	var d: Vector3 = w.b - w.a
	var long := Vector2(d.x, d.z).length()
	var h: float = w.h
	var t: float = w.thick
	var c := _stone()
	match String(w.look):
		"wood":
			s.stuff = Surfaces.WOOD
			var n := maxi(2, int(long / 0.42))
			for i in n:
				var q := fposmod(sin(i * 9.1) * 437.5, 1.0)
				s.loft([[Vector3(0, -0.6, 0), 0.2, 0.2], [Vector3(0, h - 0.35 + q * 0.3, 0), 0.19, 0.19], [Vector3(0, h + q * 0.3, 0), 0.02, 0.02]], 8, _wood().darkened(0.12 * q), Vector3(((i + 0.5) / n - 0.5) * long, d.y * ((i + 0.5) / n - 0.5), 0))
			for y: float in [0.3, 0.75]:
				s.box(Vector3(0, h * y, t * 0.3), Vector3(long, 0.14, 0.12), _wood().darkened(0.3))
		"hall":
			# Innenwand: Holzrahmen mit hellen Feldern.
			s.stuff = Surfaces.PLASTER
			s.box(Vector3(0, h * 0.5, 0), Vector3(long, h, t * 0.6), Color(0.72, 0.62, 0.46))
			s.stuff = Surfaces.WOOD
			var n := maxi(1, roundi(long / 2.4))
			for i in n + 1:
				s.box(Vector3((i / float(n) - 0.5) * long, h * 0.5, 0), Vector3(0.3, h, t), Scenery.RED.darkened(0.25))
			for y: float in [0.12, h * 0.62, h - 0.12]:
				s.box(Vector3(0, y, 0), Vector3(long, 0.26, t * 0.9), Scenery.TIMBER)
			for i in n:
				if i % 2 == 0:
					for e: float in [-1.0, 1.0]:
						s.box(Vector3(((i + 0.5) / n - 0.5) * long, h * 0.36, e * t * 0.32), Vector3(1.3, h * 0.34, 0.05), Color(1.0, 0.80, 0.48))
		_:
			s.stuff = Surfaces.CLAY if region == 2 else Surfaces.STONE
			s.box(Vector3(0, h * 0.5 - 0.4, 0), Vector3(long, h + 0.8, t), c.darkened(0.06))
			var n := maxi(2, int(long / 1.3))
			for i in n:
				var q := fposmod(sin(i * 4.7) * 437.5, 1.0)
				if q < 0.12 and region != 2:
					continue
				s.box(Vector3(((i + 0.5) / n - 0.5) * long, h + 0.14, 0), Vector3(long / n - 0.03, 0.34, t + 0.22), c.lightened(0.04 + q * 0.06))
				if region == 2 and i % 2 == 0:
					s.box(Vector3(((i + 0.5) / n - 0.5) * long, h + 0.62, 0), Vector3(long / n * 0.8, 0.66, t * 0.8), c.lightened(0.08))
	s.stuff = -1
	_end(root, Works.xf((w.a + w.b) * 0.5, atan2(d.z, d.x)), w, -0.6, 8.0)


func _bridge(root: Node3D, w: Dictionary) -> void:
	var d: Vector3 = w.b - w.a
	var long := Vector2(d.x, d.z).length()
	var wide: float = w.w
	var kind := String(w.look)
	_begin()
	if kind == "chain":
		var last := Vector3.ZERO
		s.stuff = Surfaces.METAL
		for i in 12:
			var p := Vector3(long, d.y, 0) * ((i + 1.0) / 12.0)
			s.bar(last, p, 0.05 if i % 2 else 0.075, Color(0.36, 0.37, 0.40))
			last = p
		s.stuff = -1
		_end(root, Works.xf(w.a, atan2(d.z, d.x)), w, -90.0, 7.0)
		return
	for q: Array in Works.spans(w):
		var x0: float = long * q[0]
		var x1: float = long * q[1]
		if kind == "stone":
			var c := _stone()
			s.stuff = Surfaces.CLAY if region == 2 else Surfaces.STONE
			var n := maxi(1, int((x1 - x0) / 1.2))
			for i in n:
				var x := lerpf(x0, x1, (i + 0.5) / n)
				var k := absf(x / long * 2.0 - 1.0)
				s.box(Vector3(x, d.y * x / long - 0.5 - k * k * 1.6, 0), Vector3((x1 - x0) / n - 0.02, 1.0 + k * k * 3.0, wide), c.darkened(0.06 * (i % 3)))
				for e: float in [-1.0, 1.0]:
					s.box(Vector3(x, d.y * x / long + 0.35, e * (wide * 0.5 - 0.14)), Vector3((x1 - x0) / n - 0.05, 0.75, 0.3), c.lightened(0.05 * (i % 2)))
		else:
			s.stuff = Surfaces.WOOD
			var n := maxi(2, int((x1 - x0) / 0.36))
			for i in n:
				var x := lerpf(x0, x1, (i + 0.5) / n)
				var r := fposmod(sin(i * 12.9) * 43758.5, 1.0)
				s.box(Vector3(x, d.y * x / long - 0.06, (r - 0.5) * 0.12), Vector3((x1 - x0) / n - 0.05, 0.1, wide + r * 0.2), _wood().darkened(0.2 * r))
			for e: float in [-0.38, 0.38]:
				s.box(Vector3((x0 + x1) * 0.5, d.y * (x0 + x1) * 0.5 / long - 0.2, e * wide), Vector3(x1 - x0, 0.2, 0.16), _wood().darkened(0.35), Vector3(0, 0, rad_to_deg(atan2(d.y, long))))
	if kind == "rope":
		var rope := Color(0.62, 0.50, 0.32)
		s.stuff = Surfaces.CLOTH
		for e: float in [-1.0, 1.0]:
			for x: float in [0.0, long]:
				s.post(Vector3(x, d.y * x / long - 0.8, e * wide * 0.55), 2.2, 0.13, _wood().darkened(0.3))
			var last := Vector3(0, 1.25, e * wide * 0.55)
			for i in 12:
				var q := (i + 1.0) / 12.0
				var p := Vector3(long * q, d.y * q + 1.25 - sin(q * PI) * 0.45, e * wide * 0.55)
				s.bar(last, p, 0.035, rope)
				s.bar(p, Vector3(p.x, d.y * q, p.z), 0.02, rope)
				last = p
	s.stuff = -1
	_end(root, Works.xf(w.a, atan2(d.z, d.x)), w, -14.0, 7.0)


## Ein Schiff: Planken um Spanten, Deck, Reling, Heckaufbau.
func _hull(root: Node3D, w: Dictionary) -> void:
	_begin()
	var z: Vector3 = w.size
	var c: Color = w.get("color", Color(0.30, 0.22, 0.17))
	var trim: Color = w.get("trim", Color(0.55, 0.40, 0.22))
	var n := int(z.x / 1.6)
	var rows := int(z.y / 0.55)
	s.stuff = Surfaces.WOOD
	for r in rows:
		var q := (r + 0.5) / rows
		var narrow := lerpf(1.0, 0.45, q * q)
		var long := lerpf(1.0, 0.9, q)
		for i in n:
			var t0 := i / float(n) - 0.5
			var t1 := (i + 1.0) / n - 0.5
			for e: float in [-0.5, 0.5]:
				var a := Vector3(t0 * z.x * long, -q * z.y, e * z.z * Works.beam(t0) * narrow)
				var d := Vector3(t1 * z.x * long, -q * z.y, e * z.z * Works.beam(t1) * narrow)
				var tint := fposmod(sin(i * 7.3 + r * 3.1) * 437.5, 1.0)
				s.box((a + d) * 0.5, Vector3(a.distance_to(d) + 0.04, z.y / rows - 0.02, 0.2), c.darkened(0.1 * tint + (0.12 if r % 4 == 3 else 0.0)), Vector3(e * 30.0 * q, -rad_to_deg(atan2(d.z - a.z, d.x - a.x)), 0))
		s.box(Vector3(-0.5 * z.x * long, -q * z.y, 0), Vector3(0.2, z.y / rows - 0.02, z.z * 0.74 * narrow), c.darkened(0.08 * (r % 2)))
	var m := int(z.x / 0.5)
	for i in m:
		var t := (i + 0.5) / m - 0.5
		var q := fposmod(sin(i * 12.9) * 43758.5, 1.0)
		s.box(Vector3(t * z.x, -0.06 - q * 0.012, 0), Vector3(z.x / m - 0.025, 0.12, z.z * Works.beam(t)), Color(0.50, 0.41, 0.31).darkened(0.18 * q))
	for i in n:
		var t0 := i / float(n) - 0.5
		var t1 := (i + 1.0) / n - 0.5
		for e: float in [-0.5, 0.5]:
			var a := Vector3(t0 * z.x, 0, e * z.z * Works.beam(t0))
			var d := Vector3(t1 * z.x, 0, e * z.z * Works.beam(t1))
			s.bar(a, d, 0.14, trim)
			if w.get("rail", true) and i % 4 != 1:
				s.bar(a + Vector3(0, 0.9, 0), d + Vector3(0, 0.9, 0), 0.07, trim)
				s.post(a, 0.9, 0.05, c.lightened(0.1))
	s.bar(Vector3(0.5 * z.x - 0.6, 0.1, 0), Vector3(0.5 * z.x + z.x * 0.13, z.x * 0.06, 0), 0.16, trim)
	for i in int(z.x / 4.0):
		for e: float in [-0.5, 0.5]:
			var t := (i + 1.0) / (int(z.x / 4.0) + 1.0) - 0.5
			if absf(t) < 0.4:
				s.box(Vector3(t * z.x, -z.y * 0.32, e * (z.z * Works.beam(t) * 0.93 + 0.1)), Vector3(0.7, 0.55, 0.16), Color(1.0, 0.74, 0.38))
	s.stuff = -1
	_end(root, Works.xf(w.at, w.yaw), w, -z.y, 30.0)


## Ein Mast mit Rahen und Segeln, `at` = Fuß + h.
func _mast(root: Node3D, w: Dictionary) -> void:
	_begin()
	var h: float = w.h
	var c := Color(0.42, 0.31, 0.22)
	var sail: Color = w.get("sail", Color(0.66, 0.62, 0.54))
	s.stuff = Surfaces.WOOD
	s.loft([[Vector3(0, -h, 0), w.r, w.r], [Vector3(0, 0, 0), w.r * 0.45, w.r * 0.45]], 10, c)
	var wide := h * 0.36
	var rows := [[-0.05, -0.36, 0.72], [-0.39, -0.74, 1.0]] if h > 9.0 else [[-0.06, -0.66, 1.0]]
	for row: Array in rows:
		var y0: float = row[0] * h
		var y1: float = row[1] * h
		var half: float = wide * row[2]
		s.stuff = Surfaces.WOOD
		s.bar(Vector3(0.2, y0, -half - 0.4), Vector3(0.2, y0, half + 0.4), 0.11, c)
		s.stuff = Surfaces.CLOTH
		var nz := 8
		var ny := 4
		for i in nz:
			for k in ny:
				var u := (i + 0.5) / nz
				var v := (k + 0.5) / ny
				if fposmod(sin(i * 7.7 + k * 13.1 + h) * 437.5, 1.0) < 0.07 and k > 1:
					continue
				var belly := sin(v * PI) * 0.9 * (0.6 + 0.4 * sin(u * PI))
				s.box(Vector3(0.3 + belly, lerpf(y0, y1, v), lerpf(-half, half, u)), Vector3(0.05, (y0 - y1) / ny + 0.08, half * 2.0 / nz + 0.02), sail.darkened(0.07 * (i % 2) + 0.05 * k), Vector3(0, 0, cos(v * PI) * 34.0))
	s.stuff = Surfaces.CLOTH
	for e: float in [-1.0, 1.0]:
		s.bar(Vector3(0, -h * 0.04, 0), Vector3(-1.6, -h, e * wide * 0.62), 0.03, Color(0.3, 0.25, 0.2))
		s.bar(Vector3(0, -h * 0.04, 0), Vector3(1.6, -h, e * wide * 0.62), 0.03, Color(0.3, 0.25, 0.2))
	s.stuff = -1
	_end(root, Transform3D(Basis(Vector3.UP, -float(w.get("yaw", 0.0))), w.at), w, -h, 12.0)


## Die Decke eines Gangs: gewölbter Fels oder Balken, dazu Licht.
func _vault(root: Node3D, w: Dictionary) -> void:
	var d: Vector3 = w.b - w.a
	var long := Vector2(d.x, d.z).length()
	var xf := Works.xf(w.a, atan2(d.z, d.x))
	var wide: float = w.w
	var h: float = w.h
	if String(w.look) == "cave":
		var no := FastNoiseLite.new()
		no.seed = int(w.n) * 3 + 1
		no.frequency = 0.28
		var v := PackedVector3Array()
		var idx := PackedInt32Array()
		const N := 14
		const M := 6
		for k in M + 1:
			for i in N + 1:
				var a := PI * (i / float(N)) * 1.24 - PI * 0.12
				var x := lerpf(-0.8, long + 0.8, k / float(M))
				var p := Vector3(x, 0.6 + sin(a) * (h - 0.6), -cos(a) * (wide + 1.3))
				var g := xf * p
				var l := 1.0 + no.get_noise_3dv(g) * 0.24
				v.append(Vector3(p.x, p.y * lerpf(1.0, l, 0.5), p.z * l) + Vector3(0, d.y * x / maxf(long, 0.1), 0))
		for k in M:
			for i in N:
				var a := k * (N + 1) + i
				idx.append_array(PackedInt32Array([a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]))
		var back := v.size()
		# Außen drüber eine zweite Schale, damit der Berg geschlossen ist.
		for p in v.duplicate():
			v.append(Vector3(p.x, p.y + 1.6 + absf(p.y) * 0.25, p.z * 1.4))
		for i in range(0, back and idx.size(), 3):
			idx.append_array(PackedInt32Array([idx[i] + back, idx[i + 2] + back, idx[i + 1] + back]))
		for k: int in [0, M]:
			for i in N:
				var a := k * (N + 1) + i
				var q := [a, a + 1, a + back, a + 1, a + back + 1, a + back]
				if k == 0:
					q = [a, a + back, a + 1, a + 1, a + back, a + back + 1]
				idx.append_array(PackedInt32Array(q))
		rock(root, faceted(v, idx, Color(0, 0, 1, 0.75)), xf)
	else:
		_begin()
		s.stuff = Surfaces.STONE if region != 2 else Surfaces.CLAY
		s.box(Vector3(long * 0.5, d.y * 0.5 + h + 0.3, 0), Vector3(long + 0.2, 0.6, wide * 2.0 + 2.6), _stone().darkened(0.15))
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(long * 0.5, h * 0.5, e * (wide + 0.7)), Vector3(long + 0.2, h + 1.0, 0.8), _stone().darkened(0.05))
		s.stuff = Surfaces.WOOD
		s.box(Vector3(0.3, d.y * 0.1 + h - 0.2, 0), Vector3(0.34, 0.4, wide * 2.0 + 0.8), _wood())
		for e: float in [-1.0, 1.0]:
			s.box(Vector3(0.3, h * 0.5, e * (wide + 0.15)), Vector3(0.36, h, 0.36), _wood())
		s.stuff = -1
		_end(root, xf, w, -0.5, 12.0)
	if w.get("lamp", false):
		_torch(root, xf * Vector3(long * 0.5, 2.3, wide - 0.1), region == 4 or String(w.look) == "void")


func _torch(root: Node3D, at: Vector3, cold: bool) -> void:
	_begin()
	var c := Color(1.0, 0.62, 0.28) if not cold else Color(0.62, 0.45, 1.0)
	s.bar(Vector3(0, -0.5, 0), Vector3(0, 0, 0), 0.05, Scenery.TIMBER)
	if cold:
		s.crystal_at(Vector3.ZERO, 0.6, RandomNumberGenerator.new())
	else:
		b.fires.append([Vector3(0, 0, 0), 0.7, 1.0, Color(1.0, 0.55, 0.15, 0.95)])
	s.halo(Vector3(0, 0.25, 0), 1.6, Color(c, 0.3))
	var n := b.bake(look.solid, look.light, look.glow)
	n.position = at
	root.add_child(n)
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = 2.2
	o.omni_range = 9.0
	o.distance_fade_enabled = true
	o.distance_fade_begin = 26.0
	o.distance_fade_length = 8.0
	n.add_child(o)
