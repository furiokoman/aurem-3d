class_name LandLook
extends RefCounted
## Das Bild des Geländes (world/land.gd): Netze aus dem Höhenfeld, Gras,
## Wasser und Nebel in der Tiefe. Die Oberflächen macht land.gdshader.

const C := Land.CHUNK
## Je Gebiet: Grund, Fels, Bewuchs (Photos), Farben, wie viel Bewuchs, Pfützen,
## Schichten, Asche, Pflaster.
const LOOK := [
	{"soil": Photos.FOREST, "cliff": Photos.ROCK, "cap": Photos.FOREST, "soil_tint": Color(0.60, 0.56, 0.52), "way_tint": Color(0.70, 0.67, 0.64), "cliff_tint": Color(0.66, 0.68, 0.72),
		"stone_tint": Color(0.50, 0.46, 0.45), "green": Color(0.36, 0.35, 0.17, 0.42), "wet": 0.55, "strata": 0.35, "snow": 0.75, "way": Surfaces.PAVING},
	{"soil": Photos.MOSS, "cliff": Photos.MOSS, "cap": Photos.FOREST, "soil_tint": Color(0.80, 0.80, 0.80), "way_tint": Color(0.72, 0.70, 0.66), "cliff_tint": Color(0.80, 0.86, 0.92),
		"stone_tint": Color(0.52, 0.54, 0.55), "green": Color(0.30, 0.38, 0.19, 0.6), "wet": 0.8, "strata": 0.3, "snow": 0.0, "way": Surfaces.PAVING},
	{"soil": Photos.SANDSTONE, "cliff": Photos.SANDSTONE, "cap": Photos.FOREST, "soil_tint": Color(1.0, 0.92, 0.80), "way_tint": Color(0.74, 0.70, 0.64), "cliff_tint": Color(0.98, 0.82, 0.66),
		"stone_tint": Color(0.78, 0.64, 0.47), "green": Color(0.52, 0.46, 0.24, 0.14), "wet": 0.0, "strata": 0.9, "snow": 0.0, "way": Surfaces.PAVING},
	{"soil": Photos.FOREST, "cliff": Photos.MOSS, "cap": Photos.FOREST, "soil_tint": Color(0.66, 0.56, 0.42), "way_tint": Color(0.74, 0.68, 0.58), "cliff_tint": Color(0.92, 0.94, 0.88),
		"stone_tint": Color(0.46, 0.49, 0.43), "green": Color(0.25, 0.36, 0.10, 1.0), "wet": 0.35, "strata": 0.15, "snow": 0.0, "way": Surfaces.PAVING},
	{"soil": Photos.ROCK, "cliff": Photos.ROCK, "cap": Photos.MOSS, "soil_tint": Color(0.60, 0.55, 0.66), "way_tint": Color(0.72, 0.70, 0.74), "cliff_tint": Color(0.66, 0.60, 0.78),
		"stone_tint": Color(0.52, 0.49, 0.56), "green": Color(0.36, 0.24, 0.56, 0.45), "wet": 0.0, "strata": 0.25, "snow": 0.0, "way": Surfaces.PAVING},
]
const KEYS := ["soil", "cliff", "cap", "soil_tint", "way_tint", "cliff_tint", "stone_tint", "green", "wet", "strata", "snow", "way"]

var land: Land
var look: WorldLook
var mat: ShaderMaterial
var _arrays: Array = []


## Der Stoff eines Gebiets, für Boden und Felsen.
static func material(region: int, warped: bool, mood := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/land.gdshader")
	Photos.ready()
	m.set_shader_parameter("photo", Photos.colour)
	m.set_shader_parameter("photo_n", Photos.tilt)
	m.set_shader_parameter("lite", not WorldLook.fine)
	var how: Dictionary = LOOK[region].duplicate()
	match mood:
		"spring":      # Prolog und Dorf: grün, keine Asche
			how.snow = 0.0
			how.wet = 0.15
			how.green = Color(0.33, 0.44, 0.14, 1.0)
			how.soil_tint = Color(0.74, 0.62, 0.46)
		"ash":
			how.snow = 1.0
			how.green = Color(how.green, 0.1)
		"black":       # die leergetrunkene See
			how.snow = 0.3
			how.wet = 1.0
	if warped:
		for k in ["soil_tint", "cliff_tint", "stone_tint", "green"]:
			var c: Color = how[k]
			how[k] = Color(c.lerp(Color(0.42, 0.26, 0.62), 0.55 * WorldLook.warp()).darkened(0.16 * WorldLook.warp()), c.a)
	for k: String in KEYS:
		m.set_shader_parameter(k, how[k])
	if region == 4 or warped:
		m.set_shader_parameter("spark", Color(0.55, 0.22, 0.9) * (1.0 if region == 4 else 0.35 + 0.65 * WorldLook.warp()))
	return m


func _init(l: Land, w: WorldLook, m: ShaderMaterial) -> void:
	land = l
	look = w
	mat = m


func build(root: Node3D) -> void:
	var nx := (land.nx - 1) / C
	var nz := (land.nz - 1) / C
	_arrays.resize(nx * nz)
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: _arrays[i] = _isle(i % nx, i / nx) if land.floating else _chunk(i % nx, i / nx), nx * nz, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	for i in _arrays.size():
		var a: Array = _arrays[i]
		if a.is_empty():
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		root.add_child(mi)
	_arrays.clear()


func _shade(ix: int, iz: int) -> Color:
	var k := iz * land.nx + ix
	var d := land.d[k]
	var y := land.h[k]
	# Wie tief die Stelle zwischen höheren liegt.
	var sum := 0.0
	for q: Vector2i in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
		var o := land.h[clampi(iz + q.y, 0, land.nz - 1) * land.nx + clampi(ix + q.x, 0, land.nx - 1)]
		sum += maxf(o - y, 0.0) if o > Land.NONE else 0.0
	return Color(land.paved[k], smoothstep(0.7, -1.6, d), smoothstep(0.3, 3.0, d) * 0.6 if land.region != 3 else 0.0, 1.0 - clampf(sum * 0.035, 0.0, 0.55))


func _tilt(ix: int, iz: int) -> Vector3:
	var h := land.h
	var n := land.nx
	var x := clampi(ix, 1, n - 2)
	var z := clampi(iz, 1, land.nz - 2)
	var a := h[z * n + x - 1]
	var b := h[z * n + x + 1]
	var c := h[(z - 1) * n + x]
	var e := h[(z + 1) * n + x]
	if minf(minf(a, b), minf(c, e)) <= Land.NONE:
		return Vector3.UP
	return Vector3(a - b, 2.0, c - e).normalized()


func _chunk(cx: int, cz: int) -> Array:
	var near := land.near(cx, cz)
	# Fern vom Weg reicht ein gröberes Netz.
	var s := 1 if near < 12.0 else (2 if near < 40.0 else 4)
	var n := C / s
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	# Ein Rand nach unten schließt die Fugen zwischen feinen und groben Stücken.
	for j in range(-1, n + 2):
		for i in range(-1, n + 2):
			var ix := cx * C + clampi(i, 0, n) * s
			var iz := cz * C + clampi(j, 0, n) * s
			var y := land.h[iz * land.nx + ix]
			var skirt := i < 0 or j < 0 or i > n or j > n
			v.append(Vector3(land.x0 + ix, y - (1.6 if skirt else 0.0), land.z0 + iz))
			nor.append(_tilt(ix, iz))
			col.append(_shade(ix, iz))
	var w := n + 3
	for j in n + 2:
		for i in n + 2:
			var a := j * w + i
			idx.append_array(PackedInt32Array([a, a + 1, a + w, a + 1, a + w + 1, a + w]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


## Inseln: oben das Land, unten ein Bauch aus Fels, die Kante läuft glatt.
func _isle(cx: int, cz: int) -> Array:
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var bare := Color(0, 0, 1, 0.8)
	var under := func(p: Vector3, f: float) -> Vector3:
		var deep := 0.5 + minf(maxf(f, 0.0) * 1.25, 9.0) * (1.0 + 0.5 * land._crags.get_noise_2d(p.x * 1.7, p.z * 1.7))
		return p - Vector3(0, deep + 0.9 * absf(land._bumps.get_noise_2d(p.x * 6.0, p.z * 6.0)), 0)
	for j in C:
		for i in C:
			var ix := cx * C + i
			var iz := cz * C + j
			var q := [[ix, iz], [ix + 1, iz], [ix + 1, iz + 1], [ix, iz + 1]]
			var f := []
			for e: Array in q:
				f.append(land.rim[e[1] * land.nx + e[0]])
			if f.max() <= 0.0:
				continue
			var ring := []      # [Ort, Normale, Farbe, rim, am Rand]
			for e in 4:
				var g: int = (e + 1) % 4
				var a := _isle_point(q[e][0], q[e][1])
				var b := _isle_point(q[g][0], q[g][1])
				if f[e] > 0.0:
					ring.append([a[0], a[1], a[2], f[e], false])
				if (f[e] > 0.0) != (f[g] > 0.0):
					var t: float = f[e] / (f[e] - f[g])
					ring.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t).normalized(), (a[2] as Color).lerp(b[2], t), 0.0, true])
			for e in range(1, ring.size() - 1):
				for r: Array in [ring[0], ring[e], ring[e + 1]]:
					v.append(r[0])
					nor.append(r[1])
					col.append(r[2])
				var lo: Array[Vector3] = []
				for r: Array in [ring[0], ring[e + 1], ring[e]]:
					lo.append(under.call(r[0], r[3]))
				var n := (lo[2] - lo[0]).cross(lo[1] - lo[0]).normalized()
				for p in lo:
					v.append(p)
					nor.append(n)
					col.append(bare)
			for e in ring.size():
				var a: Array = ring[e]
				var b: Array = ring[(e + 1) % ring.size()]
				if not a[4] or not b[4]:
					continue
				var a2: Vector3 = under.call(a[0], 0.0)
				var b2: Vector3 = under.call(b[0], 0.0)
				var n: Vector3 = ((b[0] as Vector3) - (a[0] as Vector3)).cross(Vector3.UP).normalized()
				for p: Vector3 in [a[0], a2, b2, a[0], b2, b[0]]:
					v.append(p)
					nor.append(n)
					col.append(bare)
	if v.is_empty():
		return []
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = col
	return arr


func _isle_point(ix: int, iz: int) -> Array:
	var y := land.h[iz * land.nx + ix]
	if y <= Land.NONE:
		y = 0.0
	return [Vector3(land.x0 + ix, y, land.z0 + iz), _tilt(ix, iz), _shade(ix, iz)]


# ---------------------------------------------------------------------------
# Gras, Steinchen, Wasser
# ---------------------------------------------------------------------------

## Je Gebiet: Büschel je m², Farbe, Höhe.
const GRASS := [[2.2, Color(0.46, 0.44, 0.24), 0.85], [2.4, Color(0.40, 0.48, 0.26), 0.95], [0.5, Color(0.70, 0.60, 0.34), 0.8], [5.5, Color(0.40, 0.52, 0.20), 1.2], [0.8, Color(0.52, 0.34, 0.80), 0.7]]

func grass(root: Node3D, cx: int, cz: int, warped: bool, mood: String) -> void:
	if land.near(cx, cz) > 9.0:
		return
	var how: Array = GRASS[land.region].duplicate()
	if mood == "spring":
		how = [6.0, Color(0.42, 0.55, 0.20), 1.15]
	if mood == "black" or mood == "ash":
		how[0] *= 0.3
	if warped:
		how[1] = Color(0.42, 0.26, 0.62)
	var rng := RandomNumberGenerator.new()
	rng.seed = cx * 911 + cz * 37 + land._bumps.seed
	var spots := []
	var stones := []
	var n := int(C * C * float(how[0]) * (1.0 if WorldLook.fine else 0.3))
	for i in n:
		var x := land.x0 + cx * C + rng.randf() * C
		var z := land.z0 + cz * C + rng.randf() * C
		var o := land.off_way(x, z)
		if o > 11.0 or land._at(land.paved, x, z) > 0.5 or (o < -0.4 and rng.randf() < 0.8) or land._bumps.get_noise_2d(x * 3.0, z * 3.0) < -0.12:
			continue
		var y := land.height(x, z)
		if y <= Land.NONE or land.flatness(x, z) < 0.76 or (not is_nan(land.sea) and y < land.sea + 0.1):
			continue
		var s: float = rng.randf_range(0.4, 1.0) * how[2]
		spots.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.25), s)), Vector3(x, y - 0.03, z)), Color((how[1] as Color).darkened(rng.randf() * 0.35), 1.0)])
	for i in int(C * C * (0.9 if WorldLook.fine else 0.25)):
		var x := land.x0 + cx * C + rng.randf() * C
		var z := land.z0 + cz * C + rng.randf() * C
		if land.off_way(x, z) > 8.0:
			continue
		var y := land.height(x, z)
		if y <= Land.NONE or land.flatness(x, z) < 0.7 or (land._at(land.paved, x, z) > 0.3 and i % 5):
			continue
		var s := 0.03 + 0.2 * pow(rng.randf(), 4.0)
		stones.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s * rng.randf_range(0.7, 1.3))), Vector3(x, y, z)), Color(0, 0, 1, 1)])
	look.sprinkle(root, look.tuft(), look.leaf.blades, spots)
	look.sprinkle(root, Mason.pebble(), mat, stones)


## Wasserflächen und Dunst in der Tiefe.
func waters(root: Node3D, gaps: Array, void_: bool) -> void:
	if not is_nan(land.sea):
		_sheet(root, Vector3(land.x0 + land.nx * 0.5, land.sea, land.z0 + land.nz * 0.5), Vector2(land.nx + 900.0, land.nz + 900.0), look.water)
	for g: Array in gaps:
		if not is_nan(g[4]):
			var c := (g[0] as Vector3).lerp(g[1], 0.5)
			var size := Vector2(absf(g[0].x - g[1].x), absf(g[0].z - g[1].z)) + Vector2.ONE * float(g[2]) * 2.4
			_sheet(root, Vector3(c.x, g[4], c.z), size, look.water)
	if void_ or land.floating:
		return


func _sheet(root: Node3D, at: Vector3, size: Vector2, m: Material) -> void:
	var p := PlaneMesh.new()
	p.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
