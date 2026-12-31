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
var fires: Array = []
## Stoff (Surfaces), -1 = aus der Farbe geschlossen.
var kind := -1
## So groß ist ein Bruchstück höchstens (m).
static var shard := 1.15
var _uv := PackedVector2Array()
var _k := PackedVector2Array()       # Stoff, Zufallszahl des Bruchstücks
var _part := PackedFloat32Array()    # Mitte und Größe des Bruchstücks
var _open := -1                      # erste Ecke des Bruchstücks, das gerade entsteht
var _count := 0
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
	for q: Array in b.fires:
		fires.append([_p3(q[0]), q[1] * S * 2.6, q[2] * S * 1.35, _toned(q[3])])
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
	if _open < 0:
		# Freie Dreiecke: große in Scherben teilen.
		var ab := a.distance_squared_to(b)
		var bc := b.distance_squared_to(c)
		var ac := c.distance_squared_to(a)
		var l := maxf(ab, maxf(bc, ac))
		if l > shard * shard * 3.2 and l < 900.0:
			if l == ab:
				_t(a, (a + b) * 0.5, c, ca, ca.lerp(cb, 0.5), cc)
				_t((a + b) * 0.5, b, c, ca.lerp(cb, 0.5), cb, cc)
			elif l == bc:
				_t(a, b, (b + c) * 0.5, ca, cb, cb.lerp(cc, 0.5))
				_t(a, (b + c) * 0.5, c, ca, cb.lerp(cc, 0.5), cc)
			else:
				_t(a, b, (a + c) * 0.5, ca, cb, ca.lerp(cc, 0.5))
				_t((a + c) * 0.5, b, c, ca.lerp(cc, 0.5), cb, cc)
			return
	_tri(a, b, c, n, ca, cb, cc)


func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	_v.append(a); _v.append(b); _v.append(c)
	_nrm.append(n); _nrm.append(n); _nrm.append(n)
	_c.append(ca); _c.append(cb); _c.append(cc)
	# Bild: auf die Ebene gelegt, zu der die Fläche am ehesten gehört.
	var ax := absf(n.x)
	var ay := absf(n.y)
	var az := absf(n.z)
	if ay >= ax and ay >= az:
		_uv.append(Vector2(a.x, a.z)); _uv.append(Vector2(b.x, b.z)); _uv.append(Vector2(c.x, c.z))
	elif ax > az:
		_uv.append(Vector2(a.z, -a.y)); _uv.append(Vector2(b.z, -b.y)); _uv.append(Vector2(c.z, -c.y))
	else:
		_uv.append(Vector2(a.x, -a.y)); _uv.append(Vector2(b.x, -b.y)); _uv.append(Vector2(c.x, -c.y))
	var q := Vector2(kind if kind >= 0 else Surfaces.guess(ca), _count)
	_k.append(q); _k.append(q); _k.append(q)
	if _open < 0:
		_piece((a + b + c) / 3.0, 0.12, 3)


## Ein Bruchstück: alles zwischen begin() und end() bricht zusammen heraus.
func begin() -> void:
	_open = _v.size()


func end(size := -1.0) -> void:
	var from := _open
	_open = -1
	var n := _v.size() - from
	if n <= 0:
		return
	var lo := _v[from]
	var hi := lo
	for i in range(from, _v.size()):
		lo = lo.min(_v[i])
		hi = hi.max(_v[i])
	var d := hi - lo
	_piece((lo + hi) * 0.5, size if size > 0.0 else maxf(minf(d.x, minf(d.y, d.z)), 0.06), n)


func _piece(mid: Vector3, size: float, n: int) -> void:
	for i in n:
		_part.append(mid.x); _part.append(mid.y); _part.append(mid.z); _part.append(size)
	_count = (_count + 7) % 997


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


## Ein freies Dreiecksnetz (Kronen, Felsen) dazu. Runde Körper: `axis` ist ihre
## Achse, das Bild läuft dann um sie herum.
## `ring`: so viele Dreiecke hat ein Abschnitt; dünne Körper brechen darin.
func body(mesh_v: PackedVector3Array, c: Color, xf: Transform3D, shade := 0.12, normals := PackedVector3Array(), round_uv := true, ring := 0) -> void:
	var nx := xf.basis.inverse().transposed()
	var i := 0
	var k := kind if kind >= 0 else Surfaces.guess(c)
	var sz := Vector3(xf.basis.x.length(), xf.basis.y.length(), xf.basis.z.length())
	var big := 0.0
	for p in mesh_v:
		big = maxf(big, maxf(absf(p.x) * sz.x, absf(p.z) * sz.z))
	var smooth := normals.size() == mesh_v.size()
	var piece := maxi(1, ring)
	var got := 0
	if ring > 0 and _open < 0:
		begin()
	while i < mesh_v.size():
		var a := xf * mesh_v[i]
		var b := xf * mesh_v[i + 1]
		var d := xf * mesh_v[i + 2]
		var n := (d - a).cross(b - a)
		if n.length_squared() < 1e-12:
			i += 3
			continue
		n = n.normalized()
		var col := c.darkened(shade * fposmod(a.x * 7.3 + a.y * 3.1 + a.z * 5.7, 1.0)) if not smooth else c
		_v.append(a); _v.append(b); _v.append(d)
		for e in 3:
			_nrm.append((nx * normals[i + e]).normalized() if smooth else n)
			_c.append(col)
			_k.append(Vector2(k, _count))
		if round_uv:
			var first := 0.0
			for e in 3:
				var p := mesh_v[i + e]
				var w := atan2(p.x * sz.x, p.z * sz.z) / TAU
				if e == 0:
					first = w
				elif w - first > 0.5:
					w -= 1.0
				elif w - first < -0.5:
					w += 1.0
				if absf(n.dot(xf.basis.y.normalized())) > 0.85:
					_uv.append(Vector2(p.x * sz.x, p.z * sz.z))
				else:
					# Ganze Zahl von Bildern rundherum, sonst gäbe es eine Naht.
					_uv.append(Vector2(w * maxf(big, 0.05) * TAU, -p.y * sz.y))
		else:
			for p: Vector3 in [a, b, d]:
				_uv.append(Vector2(p.x, -p.y) if absf(n.z) > absf(n.x) else Vector2(p.z, -p.y))
		i += 3
		if ring <= 0:
			_piece((a + b + d) / 3.0, minf(0.16, big * 0.5), 3)
			continue
		got += 1
		if got >= piece:
			got = 0
			end(minf(big, 0.5))
			begin()
	if ring > 0:
		end(minf(big, 0.5))


## Quader. Große zerfallen in Platten mit Dicke, kleine sind ein Stück.
func block(lo: Vector3, hi: Vector3, top: Color, side: Color) -> void:
	var d := hi - lo
	var low := side.darkened(0.16)
	var long := d[d.max_axis_index()]
	var mid := d.x + d.y + d.z - long - d[d.min_axis_index()]
	var most := shard * 1.35
	if long <= most or long > 200.0:
		begin()
		_shell(lo, hi, top, side, low, Vector3.ZERO)
		end()
		return
	if mid <= most:
		# Balken, Bretter: quer in Stücke, die Enden bleiben an ihrem Platz.
		var a := d.max_axis_index()
		var n := maxi(2, ceili(long / (most * 1.25)))
		for i in n:
			var l2 := lo
			var h2 := hi
			l2[a] = lo[a] + long * i / n
			h2[a] = lo[a] + long * (i + 1) / n
			begin()
			_shell(l2, h2, top, side, low, Vector3(a, i > 0, i < n - 1))
			end()
		return
	# Wände: jede Seite ein Gitter aus schiefen Platten.
	var thick := minf(0.24, d[d.min_axis_index()] * 0.45)
	for f in 6:
		var a := f >> 1
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		var out := hi[a] if f % 2 == 0 else lo[a]
		var inn := out - thick if f % 2 == 0 else out + thick
		var nu := maxi(1, roundi(d[u] / shard))
		var nv := maxi(1, roundi(d[v] / shard))
		if f == 3:      # die Unterseite sieht niemand
			nu = 1
			nv = 1
		var at2 := func(i: int, k: int, w: float, in_: float) -> Vector3:
			var p := Vector3.ZERO
			p[a] = w
			var ju := (fposmod(sin(i * 12.9 + k * 78.2 + f * 3.7 + out) * 43758.5, 1.0) - 0.5) * 0.62 if i > 0 and i < nu else 0.0
			var jv := (fposmod(sin(i * 39.3 + k * 11.1 + f * 9.1 + out) * 24634.6, 1.0) - 0.5) * 0.62 if k > 0 and k < nv else 0.0
			p[u] = lerpf(lo[u] + in_, hi[u] - in_, (i + ju) / nu)
			p[v] = lerpf(lo[v] + in_, hi[v] - in_, (k + jv) / nv)
			return p
		var c0 := top if f == 2 else side
		for i in nu:
			for k in nv:
				var q := [at2.call(i, k, out, 0.0), at2.call(i + 1, k, out, 0.0), at2.call(i + 1, k + 1, out, 0.0), at2.call(i, k + 1, out, 0.0)]
				var r := [at2.call(i, k, inn, thick), at2.call(i + 1, k, inn, thick), at2.call(i + 1, k + 1, inn, thick), at2.call(i, k + 1, inn, thick)]
				begin()
				_quad_out(q, r, f % 2 == 0, c0, low if a != 1 else c0, lo.y, hi.y)
				end(thick)


func _quad_out(q: Array, r: Array, front: bool, c: Color, low: Color, y0: float, y1: float) -> void:
	var cols := []
	for p: Vector3 in q:
		cols.append(low.lerp(c, clampf((p.y - y0) / maxf(y1 - y0, 0.01) * 1.6, 0.0, 1.0)))
	for i in 4:
		q[i] = at * (q[i] as Vector3)
		r[i] = at * (r[i] as Vector3)
	var dark := c.darkened(0.25)
	if front:
		_t(q[0], q[2], q[1], cols[0], cols[2], cols[1])
		_t(q[0], q[3], q[2], cols[0], cols[3], cols[2])
	else:
		_t(q[0], q[1], q[2], cols[0], cols[1], cols[2])
		_t(q[0], q[2], q[3], cols[0], cols[2], cols[3])
	if not deep_shards:
		return
	for i in 4:
		var j := (i + 1) % 4
		if front:
			_t(q[i], q[j], r[j], dark, dark, dark)
			_t(q[i], r[j], r[i], dark, dark, dark)
		else:
			_t(q[i], r[j], q[j], dark, dark, dark)
			_t(q[i], r[i], r[j], dark, dark, dark)
	if front:
		_t(r[0], r[1], r[2], dark, dark, dark)
		_t(r[0], r[2], r[3], dark, dark, dark)
	else:
		_t(r[0], r[2], r[1], dark, dark, dark)
		_t(r[0], r[3], r[2], dark, dark, dark)


## Platten mit Rückseite und Kanten (PC); sonst nur die Vorderseite.
static var deep_shards := true


## Sechs Seiten; Holz läuft längs. cut = (Achse, Schnitt unten, Schnitt oben).
func _shell(lo: Vector3, hi: Vector3, top: Color, side: Color, low: Color, _cut: Vector3) -> void:
	var d := hi - lo
	var a := d.max_axis_index()
	var i0 := _v.size()
	var c := [Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	var e := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)]
	var plain: Array[Vector3] = []
	var put := func(p: Vector3, q: Vector3, r: Vector3, cp: Color, cq: Color, cr: Color) -> void:
		var was := _v.size()
		_t(at * p, at * q, at * r, cp, cq, cr)
		if _v.size() > was:
			plain.append(p); plain.append(q); plain.append(r)
	put.call(c[0], c[1], c[2], top, top, top)
	put.call(c[0], c[2], c[3], top, top, top)
	put.call(e[0], e[2], e[1], low, low, low)
	put.call(e[0], e[3], e[2], low, low, low)
	for i in 4:
		var j := (i + 1) % 4
		put.call(c[i], e[j], c[j], side, low, side)
		put.call(c[i], e[i], e[j], side, low, low)
	# Bild am Quader ausgerichtet, die lange Seite entlang der Maserung.
	var shift := fposmod(_count * 0.377, 5.0)
	for i in range(0, plain.size(), 3):
		var n := (plain[i + 2] - plain[i]).cross(plain[i + 1] - plain[i]).abs()
		var f := n.max_axis_index()
		var u := 3 - f - a if f != a else (a + 1) % 3
		var w := a if f != a else (a + 2) % 3
		for k in 3:
			var p := plain[i + k] - lo
			_uv[i0 + i + k] = Vector2(p[u] + shift, -p[w] + shift * 1.7)


func empty() -> bool:
	return _v.is_empty() and _lv.is_empty() and glows.is_empty() and fires.is_empty()


## Alles bisher als Knoten; danach ist der Pinsel leer.
func bake(solid: Material, light: Material, glow: Material) -> Node3D:
	var out := Node3D.new()
	if not _v.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = mesh_of(_v, _nrm, _c, _uv, _k, _part)
		mi.material_override = solid
		mi.name = "solid"
		out.add_child(mi)
	if not _lv.is_empty():
		var mi := _mesh(_lv, PackedVector3Array(), _lc, light)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "light"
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
		inst.name = "glow"
		out.add_child(inst)
	if not fires.is_empty():
		out.add_child(_burning())
	_v = PackedVector3Array()
	_nrm = PackedVector3Array()
	_c = PackedColorArray()
	_uv = PackedVector2Array()
	_k = PackedVector2Array()
	_part = PackedFloat32Array()
	_lv = PackedVector3Array()
	_lc = PackedColorArray()
	glows = []
	fires = []
	return out


static var _fire_mat: ShaderMaterial


static func fire_mat() -> ShaderMaterial:
	if _fire_mat == null:
		_fire_mat = ShaderMaterial.new()
		_fire_mat.shader = load("res://assets/shaders/fire.gdshader")
		_fire_mat.set_shader_parameter("grain_tex", load("res://assets/surfaces/grain.png"))
	return _fire_mat


## Flammen stehen auf Flächen, die sich zur Kamera drehen.
func _burning() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	mm.mesh = q
	mm.instance_count = fires.size()
	for i in fires.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(fires[i][1], fires[i][2], 1)), fires[i][0]))
		mm.set_instance_color(i, fires[i][3])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = fire_mat()
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.extra_cull_margin = 1.0
	inst.name = "fire"
	return inst


const PART := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT


static func mesh_of(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, k: PackedVector2Array, part: PackedFloat32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = k
	arr[Mesh.ARRAY_CUSTOM0] = part
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, PART)
	return mesh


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
