class_name Land
extends RefCounted
## Das Gelände eines Abschnitts: ein Höhenfeld, 1 m je Zelle, gerechnet aus den
## Stempeln, die der Entwurf hinterlässt (data/world/level.gd). Ein Stempel ist
## eine Strecke, auf der man läuft: innen eben, nach links und rechts steigt
## das Land zu Felsen an, fällt in die Tiefe oder verliert sich im Hang.
##
## Alles hier ist reine Rechnung mit festem Zufall: jedes Gerät bekommt aus
## denselben Stempeln dasselbe Land. Bild: view/land_look.gd.
## Maße in Metern, y nach oben.

const CHUNK := 32
const NEAR := 15.0           # bis hierhin zählt jeder Stempel genau
const ROUGH := 8             # Raster fürs Ferne
const MARGIN := 46.0
const NONE := -9000.0

var x0 := 0.0
var z0 := 0.0
var nx := 0
var nz := 0
## Höhe je Punkt; NONE = kein Land (Inseln).
var h := PackedFloat32Array()
## Abstand zum Weg: < 0 auf ihm.
var d := PackedFloat32Array()
## Unter dieser Höhe ist man abgestürzt; NONE = hier nicht.
var kill := PackedFloat32Array()
## Wie gebaut der Boden ist: 1 Pflaster, 0 loser Grund.
var paved := PackedFloat32Array()
var region := 0
## Inseln im Nichts statt durchgehendem Land. rim: > 0, wo die Insel trägt.
var floating := false
var rim := PackedFloat32Array()
var sea := NAN

var _stamps: Array           # [a, b, breit, Kante rechts, Kante links, Pflaster]
var _gaps: Array             # [a, b, breit, Höhe, Wasser]
var _rough := PackedFloat32Array()
var _rnx := 0
var _bumps := FastNoiseLite.new()
var _crags := FastNoiseLite.new()
var _rows: Array = []


func _init(level: Dictionary) -> void:
	_stamps = level.stamps
	_gaps = level.gaps
	region = level.region
	floating = level.floating
	sea = level.sea
	_bumps.seed = level.seed
	_bumps.frequency = 0.045
	_bumps.fractal_octaves = 3
	_crags.seed = level.seed + 5
	_crags.frequency = 0.05
	_crags.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_crags.fractal_octaves = 3
	var lo := Vector2(INF, INF)
	var hi := -lo
	for s: Array in _stamps:
		var w: float = s[2]
		for p: Vector3 in [s[0], s[1]]:
			lo = lo.min(Vector2(p.x - w, p.z - w))
			hi = hi.max(Vector2(p.x + w, p.z + w))
	var margin := 6.0 if floating else MARGIN
	x0 = floorf(lo.x - margin)
	z0 = floorf(lo.y - margin)
	nx = int(ceilf((hi.x + margin - x0) / CHUNK)) * CHUNK + 1
	nz = int(ceilf((hi.y + margin - z0) / CHUNK)) * CHUNK + 1
	if not floating:
		_far_away()
	_rows.resize(nz)
	var id := WorkerThreadPool.add_group_task(_row, nz, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	for r: Array in _rows:
		h.append_array(r[0])
		d.append_array(r[1])
		kill.append_array(r[2])
		paved.append_array(r[3])
		rim.append_array(r[4])
	_rows.clear()
	_rough.clear()


## Das ferne Land, grob: dahin läuft die Kante eines Stempels aus.
func _far_away() -> void:
	_rnx = (nx - 1) / ROUGH + 2
	var rnz := (nz - 1) / ROUGH + 2
	_rough.resize(_rnx * rnz)
	for iz in rnz:
		for ix in _rnx:
			var p := Vector2(x0 + ix * ROUGH, z0 + iz * ROUGH)
			var sum := 0.0
			var n := 0.0
			for s: Array in _stamps:
				var a: Vector3 = s[0]
				var b: Vector3 = s[1]
				var ab := Vector2(b.x - a.x, b.z - a.z)
				var ap := Vector2(p.x - a.x, p.y - a.z)
				var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
				var off := maxf((ap - ab * t).length() - float(s[2]), 0.0)
				var q := 1.0 / pow(off + 2.0, 3.0)
				var side := clampf(0.5 + 1.6 * ab.cross(ap) / maxf(ab.length() * ap.length(), 0.0001), 0.0, 1.0)
				sum += q * (lerpf(a.y, b.y, t) + lerpf(_slope(s[4], off), _slope(s[3], off), side))
				n += q
			_rough[iz * _rnx + ix] = sum / maxf(n, 1e-9)


## So viel höher (tiefer) ist es `off` neben dem Weg. Kante: [Anstieg, auf so
## viel Metern, danach je Meter].
static func _slope(e: Array, off: float) -> float:
	var k := clampf(off / float(e[1]), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k) if float(e[0]) > 0.0 else 1.0 - (1.0 - k) * (1.0 - k)
	return float(e[0]) * k + maxf(off - float(e[1]), 0.0) * float(e[2])


func _row(iz: int) -> void:
	var z := z0 + iz
	var inn := PackedFloat32Array()
	var inn_w := PackedFloat32Array()
	var out := PackedFloat32Array()
	var out_w := PackedFloat32Array()
	var base := PackedFloat32Array()
	var dist := PackedFloat32Array()
	var pave := PackedFloat32Array()
	var low := PackedFloat32Array()
	for a: PackedFloat32Array in [inn, inn_w, out, out_w, base, dist, pave, low]:
		a.resize(nx)
	low.fill(INF)
	dist.fill(99.0)
	for s: Array in _stamps:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var w: float = s[2]
		var reach := w + NEAR
		if z < minf(a.z, b.z) - reach or z > maxf(a.z, b.z) + reach:
			continue
		var i0 := maxi(0, int(minf(a.x, b.x) - reach - x0))
		var i1 := mini(nx - 1, int(maxf(a.x, b.x) + reach - x0) + 1)
		var ex := b.x - a.x
		var ez := b.z - a.z
		var ll := maxf(ex * ex + ez * ez, 0.0001)
		var er: Array = s[3]
		var el: Array = s[4]
		var pv: float = s[5]
		for i in range(i0, i1 + 1):
			var qx := x0 + i - a.x
			var qz := z - a.z
			var t := clampf((qx * ex + qz * ez) / ll, 0.0, 1.0)
			var dx := qx - ex * t
			var dz := qz - ez * t
			var off := sqrt(dx * dx + dz * dz) - w
			if off > NEAR:
				continue
			var y := a.y + (b.y - a.y) * t
			if off < 0.0:
				var k := (0.15 - off) * (0.15 - off)
				inn[i] += k * y
				inn_w[i] += k
				pave[i] += k * pv
			low[i] = minf(low[i], y)
			var q := maxf(off, 0.0) + 0.35
			q = 1.0 / (q * q * q * q)
			var side := clampf(0.5 + 1.6 * (ex * qz - ez * qx) / maxf(sqrt(ll * (qx * qx + qz * qz)), 0.0001), 0.0, 1.0)
			out[i] += q * (y + lerpf(_slope(el, maxf(off, 0.0)), _slope(er, maxf(off, 0.0)), side))
			base[i] += q * y
			out_w[i] += q
			dist[i] = minf(dist[i], off)
	var hh := PackedFloat32Array()
	var dd := PackedFloat32Array()
	var kk := PackedFloat32Array()
	hh.resize(nx)
	kk.resize(nx)
	kk.fill(NONE)
	var rr := PackedFloat32Array()
	if floating:
		rr.resize(nx)
		rr.fill(-9.0)
	for i in nx:
		var x := x0 + i
		var off := dist[i]
		if off < 0.0:
			var y := inn[i] / inn_w[i]
			# Ein Hauch Bewegung, damit der Weg nicht wie gewalzt aussieht.
			hh[i] = y + _bumps.get_noise_2d(x * 2.3, z * 2.3) * 0.10 * clampf(-off - 0.4, 0.0, 1.0) * (1.0 - pave[i] / inn_w[i] * 0.8)
			pave[i] /= inn_w[i]
			if floating:
				rr[i] = 1.0 - off
			elif not is_nan(sea) and y < sea - 1.3:
				kk[i] = sea - 1.0
			continue
		pave[i] = 0.0
		if floating:
			rr[i] = 1.0 + 1.1 * _crags.get_noise_2d(x * 2.0, z * 2.0) - off
			hh[i] = NONE if rr[i] < -2.0 or out_w[i] <= 0.0 else base[i] / out_w[i] - off * 0.3
			continue
		var y := 0.0
		var far := 0.0
		if off > NEAR * 0.5:
			var gx := (x - x0) / ROUGH
			var gz := (z - z0) / ROUGH
			var ix := int(gx)
			var jz := int(gz)
			var fx := gx - ix
			var fz := gz - jz
			var k := jz * _rnx + ix
			far = lerpf(lerpf(_rough[k], _rough[k + 1], fx), lerpf(_rough[k + _rnx], _rough[k + _rnx + 1], fx), fz)
		if out_w[i] > 0.0:
			y = out[i] / out_w[i]
			if off > NEAR * 0.5:
				y = lerpf(y, far, smoothstep(NEAR * 0.5, NEAR - 1.0, off))
		else:
			y = far
		var walk := base[i] / out_w[i] if out_w[i] > 0.0 else y
		# Fels bricht unruhig, Hänge wellen sich.
		var rough := smoothstep(0.6, 9.0, off)
		y += _crags.get_noise_2d(x, z) * rough * clampf(absf(y - walk) * 0.34, 0.6, 7.0)
		y += _bumps.get_noise_2d(x, z) * smoothstep(0.0, 4.0, off) * 1.1
		for g: Array in _gaps:
			var a: Vector3 = g[0]
			var b: Vector3 = g[1]
			var ex := b.x - a.x
			var ez := b.z - a.z
			var qx := x - a.x
			var qz := z - a.z
			var t := clampf((qx * ex + qz * ez) / maxf(ex * ex + ez * ez, 0.0001), 0.0, 1.0)
			var into := float(g[2]) - Vector2(qx - ex * t, qz - ez * t).length() + _crags.get_noise_2d(x * 1.5, z * 1.5) * 1.2
			if into > 0.0:
				var floor_y: float = g[3] + _bumps.get_noise_2d(x * 1.4, z * 1.4) * 1.6
				y = lerpf(y, minf(floor_y, y), smoothstep(0.0, 1.5, off) * smoothstep(0.0, 2.6, into))
		hh[i] = y
		if y < (low[i] if is_finite(low[i]) else walk) - 4.5:
			kk[i] = y + 2.2
		if not is_nan(sea) and y < sea - 1.3:
			kk[i] = maxf(kk[i], sea - 1.0)
	_rows[iz] = [hh, dist, kk, pave, rr]


# ---------------------------------------------------------------------------
# Fragen
# ---------------------------------------------------------------------------

func has(x: float, z: float) -> bool:
	return x >= x0 and z >= z0 and x < x0 + nx - 1 and z < z0 + nz - 1


func _at(a: PackedFloat32Array, x: float, z: float) -> float:
	return a[clampi(roundi(z - z0), 0, nz - 1) * nx + clampi(roundi(x - x0), 0, nx - 1)]


## Höhe des Geländes, NONE = keins.
func height(x: float, z: float) -> float:
	if not has(x, z):
		return NONE
	var i := int(x - x0)
	var j := int(z - z0)
	var fx := x - x0 - i
	var fz := z - z0 - j
	var k := j * nx + i
	var a := h[k]
	var b := h[k + 1]
	var c := h[k + nx]
	var e := h[k + nx + 1]
	if minf(minf(a, b), minf(c, e)) <= NONE:
		return NONE
	if floating and lerpf(lerpf(rim[k], rim[k + 1], fx), lerpf(rim[k + nx], rim[k + nx + 1], fx), fz) < 0.0:
		return NONE
	return lerpf(lerpf(a, b, fx), lerpf(c, e, fx), fz)


func off_way(x: float, z: float) -> float:
	return _at(d, x, z) if has(x, z) else 99.0


func deadly(x: float, z: float) -> float:
	return _at(kill, x, z) if has(x, z) else NONE


## 1 = eben, 0 = senkrecht.
func flatness(x: float, z: float) -> float:
	var a := height(x - 0.8, z)
	var b := height(x + 0.8, z)
	var c := height(x, z - 0.8)
	var e := height(x, z + 0.8)
	if minf(minf(a, b), minf(c, e)) <= NONE:
		return 0.0
	return Vector3((a - b) / 1.6, 1.0, (c - e) / 1.6).normalized().y


# ---------------------------------------------------------------------------
# Körper
# ---------------------------------------------------------------------------

## Stellt das Gelände als festen Grund in die Welt.
func build(root: Node3D) -> void:
	var body := Solid.body()
	root.add_child(body)
	for cz in (nz - 1) / CHUNK:
		for cx in (nx - 1) / CHUNK:
			if near(cx, cz) > 34.0:
				continue
			var data := PackedFloat32Array()
			var any := not floating
			for j in CHUNK + 1:
				var k := (cz * CHUNK + j) * nx + cx * CHUNK
				data.append_array(h.slice(k, k + CHUNK + 1))
				if floating:
					for i in CHUNK + 1:
						if rim[k + i] < -0.35:
							data[j * (CHUNK + 1) + i] = NAN
						else:
							any = true
			if not any:
				continue
			var s := HeightMapShape3D.new()
			s.map_width = CHUNK + 1
			s.map_depth = CHUNK + 1
			s.map_data = data
			Solid.shape(body, s, Transform3D(Basis.IDENTITY, Vector3(x0 + (cx + 0.5) * CHUNK, 0, z0 + (cz + 0.5) * CHUNK)))


## Wie nah ein Stück dem Weg kommt.
func near(cx: int, cz: int) -> float:
	var best := 99.0
	for j in range(0, CHUNK + 1, 4):
		for i in range(0, CHUNK + 1, 4):
			best = minf(best, d[(cz * CHUNK + j) * nx + cx * CHUNK + i])
	return best


# ---------------------------------------------------------------------------
# Was von selbst dort wächst und liegt
# ---------------------------------------------------------------------------

## Je Gebiet: [Ding, je 100 m² , Abstand vom Weg von, bis, wie eben, Größe].
const WILD := [
	[["tree", 1.1, 3.0, 30.0, 0.80, 1.1], ["crag", 0.9, 1.5, 24.0, 0.0, 1.0], ["boulder", 0.8, 0.4, 14.0, 0.75, 1.0], ["shrub", 1.2, 0.8, 14.0, 0.8, 1.0]],
	[["tree", 0.5, 4.0, 30.0, 0.80, 1.0], ["crag", 1.3, 1.5, 24.0, 0.0, 1.1], ["boulder", 1.4, 0.4, 14.0, 0.7, 1.1]],
	[["crag", 0.8, 1.5, 26.0, 0.0, 1.2], ["boulder", 0.7, 0.4, 16.0, 0.75, 1.0], ["palm", 0.25, 1.2, 14.0, 0.88, 1.1]],
	[["tree", 3.0, 1.8, 30.0, 0.72, 1.35], ["fern", 3.4, 0.4, 12.0, 0.75, 1.3], ["shrub", 1.5, 0.8, 14.0, 0.75, 1.1], ["crag", 0.7, 1.5, 22.0, 0.0, 1.0], ["boulder", 1.0, 0.4, 14.0, 0.7, 1.2]],
	[["crystals", 1.2, -0.2, 14.0, 0.7, 1.2], ["crag", 0.7, 0.8, 22.0, 0.0, 0.9], ["column", 0.3, 0.8, 12.0, 0.85, 1.0]],
]
var _wild: Array = []


## Bäume, Felsen, Farn: [{make, n, at, yaw, scale, off}], überall gleich.
func wild(works: Array) -> Array:
	if not _wild.is_empty():
		return _wild
	var rng := RandomNumberGenerator.new()
	rng.seed = _bumps.seed * 31 + 7
	var taken := []
	for w: Dictionary in works:
		if w.k == "giant":
			taken.append([Vector2(w.at.x, w.at.z), 9.0 * float(w.scale)])
		elif w.has("at"):
			taken.append([Vector2(w.at.x, w.at.z), 1.4 + (float(w.r) if w.has("r") else (Vector2(w.size.x, w.size.z).length() * 0.5 if w.has("size") else 3.4 if w.make in ["house", "house_far", "clay_house", "fort", "temple", "warehouse"] else 1.2))])
		elif w.has("a"):
			for i in 5:
				var q := (w.a as Vector3).lerp(w.b, i / 4.0)
				taken.append([Vector2(q.x, q.z), float(w.get("w", 2.0)) * 0.5 + 2.0])
	for how: Array in WILD[region]:
		var n := int(nx * nz * 0.01 * float(how[1]))
		var made := 0
		for i in n:
			var x := x0 + rng.randf() * (nx - 1)
			var z := z0 + rng.randf() * (nz - 1)
			var pick := rng.randi() % 9
			var yaw := rng.randf() * TAU
			var k: float = how[5] * rng.randf_range(0.75, 1.3)
			var o := off_way(x, z)
			if o < how[2] or o > how[3]:
				continue
			var y := height(x, z)
			if y <= NONE or flatness(x, z) < how[4] or (not is_nan(sea) and y < sea + 0.2) or deadly(x, z) > NONE:
				continue
			var p := Vector2(x, z)
			if taken.any(func(t: Array) -> bool: return p.distance_squared_to(t[0]) < t[1] * t[1]):
				continue
			if how[0] in ["tree", "crag"]:
				taken.append([p, 1.7 if how[0] == "tree" else 2.2])
			_wild.append({"k": "prop", "make": how[0], "n": pick, "at": Vector3(x, y - (0.5 if how[0] == "crag" else 0.08), z), "yaw": yaw, "scale": k, "off": o})
			made += 1
			if made > 420:
				break
	return _wild
