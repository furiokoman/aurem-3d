class_name SolidBrush
extends RefCounted
## Macht aus dem, was ein MeshBrush gesammelt hat, Körper: jede gemalte Form
## bekommt eine Dicke, spätere Formen schauen auf beiden Seiten aus früheren
## heraus. Viele Bilder an verschiedenen Orten werden ein Netz.

const S := Sketch.S

## Wo das nächste Bild steht; (0, 0) des Bildes ist `origin`.
var at := Transform3D.IDENTITY
var origin := Vector2.ZERO
## Halbe Dicke (px): fest, oder 0 = aus der Größe der Form.
var half := 0.0
var most := 90.0
var tone := Callable()

var _v := PackedVector3Array()
var _nrm := PackedVector3Array()
var _c := PackedColorArray()
var _lv := PackedVector3Array()
var _lc := PackedColorArray()
var glows: Array = []        # [Ort, Radius, Farbe]
var _under: Array = []


func add(b: MeshBrush) -> void:
	_solids(b)
	_under.clear()
	var k := 0.0
	for sh in b.shapes:
		var base := sh[0]
		var n := sh[1]
		var c := b._cols[base]
		if tone.is_valid():
			c = tone.call(c)
		if sh[2] == MeshBrush.GLOW:
			var mid := b._pts[base]
			var rx := absf(b._pts[base + 1 + 36].x - mid.x)
			glows.append([_p(mid, 0.0), rx * S, c])
			continue
		var lo := Vector2(INF, INF)
		var hi := -lo
		for i in range(base, base + n):
			lo = lo.min(b._pts[i])
			hi = hi.max(b._pts[i])
		var hx := (hi.x - lo.x) * 0.5
		var hy := (hi.y - lo.y) * 0.5
		if hx < 0.05 or hy < 0.05:
			continue
		k += 0.02
		if c.a < 0.9:
			_flat(b, base, n, sh[2], c, _thick(lo, hi, hx, hy) + 0.8 + k)
			continue
		var h := _thick(lo, hi, hx, hy) + k
		var c2 := b._cols[base + n - 1]
		if tone.is_valid():
			c2 = tone.call(c2)
		if sh[2] == MeshBrush.FAN:
			_fan(b, base, n, c, c2, h, minf(hx, hy) / maxf(hx, hy) > 0.4)
		else:
			_face(b, base, n, h)


## Körper aus dem MeshBrush: Blöcke, Stäbe, Kugeln, Drehkörper.
func _solids(b: MeshBrush) -> void:
	for q: Array in b.blocks:
		var c := _toned(q[2])
		var d := _toned(q[3])
		var lo: Vector3 = q[0]
		var hi: Vector3 = q[1]
		var l3 := Vector3((lo.x - origin.x) * S, (origin.y - hi.y) * S, lo.z * S)
		var h3 := Vector3((hi.x - origin.x) * S, (origin.y - lo.y) * S, hi.z * S)
		if c.a < 0.9:
			_pane(l3, h3, c, d)
		else:
			block(l3, h3, c, d)
	for q: Array in b.poles:
		_pole(_p3(q[0]), _p3(q[1]), q[2] * S, q[3] * S, _toned(q[4]), _toned(q[5]))
	for q: Array in b.balls:
		_ball(q[0], q[1], _toned(q[2]))
	for q: Array in b.tris:
		var c := _toned(q[3])
		var d := _toned(q[4])
		_any(_p3(q[0]), _p3(q[1]), _p3(q[2]), c, d, d, true)
	for q: Array in b.quads:
		var c := _toned(q[4])
		var a := _p3(q[0])
		var e := _p3(q[1])
		var f := _p3(q[2])
		var g := _p3(q[3])
		_t(a, e, f, c, c, c)
		_t(a, f, g, c, c, c)
		_t(a, f, e, c, c, c)
		_t(a, g, f, c, c, c)
	for q: Array in b.lamps:
		glows.append([_p3(q[0]), q[1] * S, _toned(q[2])])
	for q: Array in b.lathes:
		_lathe(q[0], q[1], _toned(q[2]), _toned(q[3]), q[4])


func _toned(c: Color) -> Color:
	return tone.call(c) if tone.is_valid() else c


func _p3(p: Vector3) -> Vector3:
	return at * Vector3((p.x - origin.x) * S, (origin.y - p.y) * S, p.z * S)


## Dreieck: durchscheinend oder fest.
func _any(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, thin: bool) -> void:
	if thin:
		_lv.append(a); _lv.append(b); _lv.append(c)
		_lc.append(ca); _lc.append(cb); _lc.append(cc)
	else:
		_t(a, b, c, ca, cb, cc)


func _pole(a: Vector3, e: Vector3, r0: float, r1: float, c0: Color, c1: Color) -> void:
	var way := e - a
	if way.length() < 0.001:
		return
	var thin := c0.a < 0.9 or c1.a < 0.9
	var n1 := (Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT).cross(way).normalized()
	var n2 := way.normalized().cross(n1)
	const N := 8
	for i in N:
		var u := n1 * cos(TAU * i / N) + n2 * sin(TAU * i / N)
		var v := n1 * cos(TAU * (i + 1) / N) + n2 * sin(TAU * (i + 1) / N)
		var k0 := c0 if thin else c0.darkened(0.06 * (i % 2))
		var k1 := c1 if thin else c1.darkened(0.06 * (i % 2))
		if r1 > 0.0:
			_any(a + u * r0, e + v * r1, e + u * r1, k0, k1, k1, thin)
		_any(a + u * r0, a + v * r0, e + v * r1, k0, k0, k1, thin)
		if not thin:
			_t(e, e + u * r1, e + v * r1, k1, k1, k1)
			_t(a, a + v * r0, a + u * r0, k0, k0, k0)


func _ball(mid: Vector3, r: Vector3, c: Color) -> void:
	const N := 10
	const M := 6
	var thin := c.a < 0.9
	var on := func(i: int, k: int) -> Vector3:
		var up := PI * k / M
		var a := TAU * i / N
		return _p3(mid + Vector3(cos(a) * sin(up) * r.x, -cos(up) * r.y, sin(a) * sin(up) * r.z))
	for k in M:
		for i in N:
			var p0: Vector3 = on.call(i, k)
			var p1: Vector3 = on.call(i + 1, k)
			var q0: Vector3 = on.call(i, k + 1)
			var q1: Vector3 = on.call(i + 1, k + 1)
			if k > 0:
				_any(p0, p1, q1, c, c, c, thin)
			if k < M - 1:
				_any(p0, q1, q0, c, c, c, thin)


func _lathe(mid: Vector3, rings: Array, top: Color, low: Color, xf: Transform2D) -> void:
	const N := 14
	var thin := top.a < 0.9
	var on := func(i: int, k: int) -> Vector3:
		var a := TAU * i / N
		var q := xf * Vector2(mid.x + cos(a) * float(rings[k][0]), mid.y + float(rings[k][1]))
		return _p3(Vector3(q.x, q.y, mid.z + sin(a) * float(rings[k][0])))
	var n := rings.size()
	for k in n - 1:
		var c0 := top.lerp(low, k / float(n - 1))
		var c1 := top.lerp(low, (k + 1) / float(n - 1))
		for i in N:
			var p0: Vector3 = on.call(i, k)
			var p1: Vector3 = on.call(i + 1, k)
			var q0: Vector3 = on.call(i, k + 1)
			var q1: Vector3 = on.call(i + 1, k + 1)
			_any(p0, p1, q1, c0, c0, c1, thin)
			_any(p0, q1, q0, c0, c1, c1, thin)
	if thin:
		return
	for i in range(1, N - 1):
		_t(on.call(0, 0), on.call(i + 1, 0), on.call(i, 0), top, top, top)
		_t(on.call(0, n - 1), on.call(i, n - 1), on.call(i + 1, n - 1), low, low, low)


## Durchscheinender Quader (Wasser, Licht): oben c, unten d.
func _pane(lo: Vector3, hi: Vector3, c: Color, d: Color) -> void:
	var t := [Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	_any(at * t[0], at * t[1], at * t[2], c, c, c, true)
	_any(at * t[0], at * t[2], at * t[3], c, c, c, true)
	for i in 4:
		var p: Vector3 = t[i]
		var q: Vector3 = t[(i + 1) % 4]
		var p2 := Vector3(p.x, lo.y, p.z)
		var q2 := Vector3(q.x, lo.y, q.z)
		_any(at * p, at * q2, at * q, c, d, c, true)
		_any(at * p, at * p2, at * q2, c, d, d, true)


func _thick(lo: Vector2, hi: Vector2, hx: float, hy: float) -> float:
	var h := half if half > 0.0 else clampf(minf(hx, hy) * 1.0, 1.5, most)
	var mid := (lo + hi) * 0.5
	for u: Array in _under:
		if (u[0] as Rect2).has_point(mid):
			h = maxf(h, u[1] + (0.6 if half > 0.0 else 1.4)) if half <= 0.0 or minf(hx, hy) > 0.0 else h
	if hx > 3.0 and hy > 3.0:
		_under.append([Rect2(lo, hi - lo), h])
		if _under.size() > 40:
			_under.remove_at(0)
	return h


func _p(p: Vector2, z: float) -> Vector3:
	return at * Vector3((p.x - origin.x) * S, (origin.y - p.y) * S, z * S)


func _t(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	_v.append(a); _v.append(b); _v.append(c)
	_nrm.append(n); _nrm.append(n); _nrm.append(n)
	_c.append(ca); _c.append(cb); _c.append(cc)


func _face(b: MeshBrush, base: int, n: int, h: float) -> void:
	var pts := b._pts.slice(base, base + n)
	var cols := b._cols.slice(base, base + n)
	if tone.is_valid():
		for i in n:
			cols[i] = tone.call(cols[i])
	var turned := Geometry2D.is_polygon_clockwise(pts)
	if turned:
		pts.reverse()
		cols.reverse()
	var idx: PackedInt32Array = [0, 1, 2]
	if n == 4 and (pts[1] - pts[0]).cross(pts[2] - pts[0]) * (pts[2] - pts[0]).cross(pts[3] - pts[0]) >= 0.0:
		idx = [0, 1, 2, 0, 2, 3]
	elif n > 3:
		idx = Geometry2D.triangulate_polygon(pts)
	var f := PackedVector3Array()
	var r := PackedVector3Array()
	for p in pts:
		f.append(_p(p, h))
		r.append(_p(p, -h))
	for i in range(0, idx.size(), 3):
		var i0 := idx[i]
		var i1 := idx[i + 1]
		var i2 := idx[i + 2]
		if (pts[i1] - pts[i0]).cross(pts[i2] - pts[i0]) < 0.0:
			var sw := i1
			i1 = i2
			i2 = sw
		_t(f[i0], f[i1], f[i2], cols[i0], cols[i1], cols[i2])
		_t(r[i0], r[i2], r[i1], cols[i0], cols[i2], cols[i1])
	for i in n:
		var j := (i + 1) % n
		_t(f[i], r[i], r[j], cols[i], cols[i], cols[j])
		_t(f[i], r[j], f[j], cols[i], cols[j], cols[j])


## Kreise und Steine: gewölbt.
func _fan(b: MeshBrush, base: int, n: int, c: Color, rim: Color, h: float, dome: bool) -> void:
	var mid := b._pts[base]
	var m := n - 1
	var rings := [0.0, 0.62, 1.0] if dome else [0.0, 1.0]
	var deep := func(q: float) -> float:
		return h * sqrt(maxf(0.0, 1.0 - q * q)) if dome else h
	for k in rings.size() - 1:
		var q0: float = rings[k]
		var q1: float = rings[k + 1]
		var z0: float = deep.call(q0)
		var z1: float = deep.call(q1)
		var c0 := c.lerp(rim, q0)
		var c1 := c.lerp(rim, q1)
		for i in m:
			var a := b._pts[base + 1 + i] - mid
			var e := b._pts[base + 1 + (i + 1) % m] - mid
			for s: float in [1.0, -1.0]:
				var a0 := _p(mid + a * q0, z0 * s)
				var e0 := _p(mid + e * q0, z0 * s)
				var a1 := _p(mid + a * q1, z1 * s)
				var e1 := _p(mid + e * q1, z1 * s)
				if s > 0.0:
					_t(a0, a1, e1, c0, c1, c1)
					_t(a0, e1, e0, c0, c1, c0)
				else:
					_t(a0, e1, a1, c0, c1, c1)
					_t(a0, e0, e1, c0, c0, c1)
	if not dome:
		for i in m:
			var a := b._pts[base + 1 + i]
			var e := b._pts[base + 1 + (i + 1) % m]
			_t(_p(a, h), _p(a, -h), _p(e, -h), rim, rim, rim)
			_t(_p(a, h), _p(e, -h), _p(e, h), rim, rim, rim)


## Durchscheinendes: dünne Folie auf beiden Seiten.
func _flat(b: MeshBrush, base: int, n: int, kind: int, _c0: Color, h: float) -> void:
	var idx: PackedInt32Array
	if kind == MeshBrush.FAN:
		for i in n - 1:
			idx.append_array(PackedInt32Array([0, 1 + i, 1 + (i + 1) % (n - 1)]))
	elif n == 3:
		idx = [0, 1, 2]
	elif n == 4:
		idx = [0, 1, 2, 0, 2, 3]
	else:
		idx = Geometry2D.triangulate_polygon(b._pts.slice(base, base + n))
	for s: float in [1.0, -1.0]:
		for i in idx:
			_lv.append(_p(b._pts[base + i], h * s))
			_lc.append(b._cols[base + i])


## Ein freies Dreiecksnetz (Kronen, Felsen) dazu.
func body(mesh_v: PackedVector3Array, c: Color, xf: Transform3D, shade := 0.12) -> void:
	for i in range(0, mesh_v.size(), 3):
		var a := xf * mesh_v[i]
		var b := xf * mesh_v[i + 1]
		var d := xf * mesh_v[i + 2]
		var col := c.darkened(shade * fposmod(a.x * 7.3 + a.y * 3.1 + a.z * 5.7, 1.0))
		_t(a, b, d, col, col, col)


func block(lo: Vector3, hi: Vector3, top: Color, side: Color) -> void:
	var c := [Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	var d := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)]
	_t(at * c[0], at * c[1], at * c[2], top, top, top)
	_t(at * c[0], at * c[2], at * c[3], top, top, top)
	var low := side.darkened(0.45)
	for i in 4:
		var j := (i + 1) % 4
		_t(at * c[i], at * d[j], at * c[j], side, low, side)
		_t(at * c[i], at * d[i], at * d[j], side, low, low)


## Alles bisher als Knoten; danach ist der Pinsel leer.
func bake(solid: Material, light: Material, glow: Material) -> Node3D:
	var out := Node3D.new()
	if not _v.is_empty():
		out.add_child(_mesh(_v, _nrm, _c, solid))
	if not _lv.is_empty():
		var mi := _mesh(_lv, PackedVector3Array(), _lc, light)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	if not glows.is_empty() and glow:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		mm.mesh = q
		mm.instance_count = glows.size()
		for i in glows.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * glows[i][1]), glows[i][0]))
			mm.set_instance_color(i, glows[i][2])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = glow
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(inst)
	_v = PackedVector3Array()
	_nrm = PackedVector3Array()
	_c = PackedColorArray()
	_lv = PackedVector3Array()
	_lc = PackedColorArray()
	glows = []
	return out


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, m: Material) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	if not n.is_empty():
		arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	return mi
