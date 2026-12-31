class_name MeshBrush
extends RefCounted
## Collects shapes and hands them to a canvas item as ONE triangle mesh.
##
## Polygons, circles and lines drawn directly on a canvas item cost a draw
## call each, which is what makes detailed scenery stutter on phones. The
## brush has the same draw_ methods as a CanvasItem, so art code can draw on
## either; a whole chunk of scenery then costs a single draw call, however
## many shapes it has. Use it for art that is drawn once and then only moved.

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _xf := Transform2D.IDENTITY
var _moved := false
## Jede Form einzeln, für 3D (view/solid_brush.gd): [erste Ecke, Anzahl, Art].
var shapes: Array[PackedInt32Array] = []
enum { FACE, FAN, GLOW }
## Körper, die es nur in 3D gibt: [Ecke, Ecke, oben, Seite] und
## [Anfang, Ende, Radius, Radius, Farbe, Farbe]; px, y nach unten, z quer zum Weg.
var blocks: Array[Array] = []
var poles: Array[Array] = []
var fires: Array = []         # [Fuß, Breite, Höhe, Farbe, Neigung]
var balls: Array[Array] = []
var lathes: Array[Array] = []
var tris: Array[Array] = []
var lamps: Array[Array] = []
var quads: Array[Array] = []


## Puts everything on the canvas item, once per offset. A repeating backdrop
## draws the same shapes several times side by side.
func commit(ci, offsets: Array = [Vector2.ZERO]) -> void:
	if empty():
		return
	if "sketch" in ci:
		if ci.sketch and View.drawing == ci:
			View.relief(ci, self)
		return
	for o: Vector2 in offsets:
		ci.draw_set_transform(o)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols)
	ci.draw_set_transform(Vector2.ZERO)


## Trennt, was sich seit dem letzten Mal bewegt hat, vom Rest: [still, bewegt].
## `memo` merkt sich das Bild davor. Was einmal zappelt, gilt noch eine Weile
## als bewegt, damit der Rest nicht dauernd neu entsteht.
const RESTLESS := 90
const BODIES := ["blocks", "poles", "fires", "balls", "lathes", "tris", "lamps", "quads"]


func split(memo: Dictionary) -> Array[MeshBrush]:
	var n: int = memo.get("n", 0) + 1
	var seen: Dictionary = memo.get("seen", {})
	var busy: Dictionary = memo.get("busy", {})
	var now := {}
	var still := MeshBrush.new()
	var moving := MeshBrush.new()
	var key := 17
	for k in BODIES.size():
		var from: Array = get(BODIES[k])
		if from.is_empty():
			continue
		var a: Array = still.get(BODIES[k])
		var b: Array = moving.get(BODIES[k])
		for i in from.size():
			var h: int = hash(from[i]) * 31 + k
			now[h] = true
			var slot := i * 8 + k
			if n > 1 and not seen.has(h):
				busy[slot] = n + RESTLESS
			if busy.get(slot, 0) >= n:
				b.append(from[i])
			else:
				a.append(from[i])
				key = hash(key * 31 + h)
	if not _idx.is_empty():
		var h := hash([_pts, _cols])
		now[h] = true
		if n > 1 and not seen.has(h):
			busy[-1] = n + RESTLESS
		var to := moving if busy.get(-1, 0) >= n else still
		to._pts = _pts
		to._cols = _cols
		to._idx = _idx
		to.shapes = shapes
		if to == still:
			key = hash(key * 31 + h)
	memo.n = n
	memo.seen = now
	memo.busy = busy
	memo.key = key
	return [still, moving]


func empty() -> bool:
	return _idx.is_empty() and BODIES.all(func(k: String) -> bool: return get(k).is_empty())


## Runs every color through `f` (weather of an act, the warped act IV).
func tone(f: Callable) -> void:
	for i in _cols.size():
		_cols[i] = f.call(_cols[i])


func triangle_count() -> int:
	return _idx.size() / 3


# -- the draw_ methods of CanvasItem -----------------------------------------

func draw_set_transform(at: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	_xf = Transform2D(rot, sc, 0.0, at)
	_moved = _xf != Transform2D.IDENTITY


func draw_rect(r: Rect2, c: Color, _filled := true, _width := -1.0) -> void:
	_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), c, c, c, c)


func draw_colored_polygon(pts: PackedVector2Array, c: Color) -> void:
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(c)
	draw_polygon(pts, cols)


func draw_polygon(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var n := pts.size()
	if n < 3:
		return
	if n == 4:
		_quad(pts[0], pts[1], pts[2], pts[3], cols[0], cols[1], cols[2], cols[3])
		return
	var base := _pts.size()
	shapes.append(PackedInt32Array([base, n, FACE]))
	for i in n:
		_pts.append(_xf * pts[i] if _moved else pts[i])
		_cols.append(cols[i])
	if n == 3:
		_idx.append(base)
		_idx.append(base + 1)
		_idx.append(base + 2)
		return
	for i in Geometry2D.triangulate_polygon(pts):
		_idx.append(base + i)


func draw_circle(at: Vector2, r: float, c: Color) -> void:
	_fan(at, r, r, c, c)


func draw_line(a: Vector2, b: Vector2, c: Color, w := 1.0, _aa := false) -> void:
	var side := (b - a).normalized().orthogonal() * maxf(w, 1.0) * 0.5
	_quad(a + side, b + side, b - side, a - side, c, c, c, c)


func draw_polyline(pts: PackedVector2Array, c: Color, w := 1.0, _aa := false) -> void:
	for i in pts.size() - 1:
		# Slightly longer pieces close the gaps at the corners.
		var d := (pts[i + 1] - pts[i]).normalized() * w * 0.2
		draw_line(pts[i] - d, pts[i + 1] + d, c, w)


func draw_arc(at: Vector2, r: float, from: float, to: float, n: int, c: Color, w := 1.0, _aa := false) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := lerpf(from, to, i / float(n - 1))
		pts.append(at + Vector2(cos(a), sin(a)) * r)
	draw_polyline(pts, c, w)


# -- Körper quer zum Weg --------------------------------------------------------

func block(r: Rect2, z0: float, z1: float, top: Color, side := Color.TRANSPARENT) -> void:
	blocks.append([Vector3(r.position.x, r.position.y, z0), Vector3(r.end.x, r.end.y, z1), top, side if side.a > 0.0 else top.darkened(0.2)])


func pole(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	poles.append([a, b, r, r, c, c])


## Kegel, dessen Spitze verblasst: Flammen, Gischt.
func flame(at: Vector3, w: float, h: float, c: Color, lean := 0.0, tip := -1.0) -> void:
	fires.append([at, w, h, c, lean])


## Freies Dreieck im Raum.
func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color) -> void:
	tris.append([a, b, c, ca, cb])


## Festes Viereck im Raum, von beiden Seiten zu sehen.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	quads.append([a, b, c, d, col])


func glow_at(at: Vector3, r: float, c: Color) -> void:
	lamps.append([at, r, c])


func ball(at: Vector3, r: Vector3, c: Color) -> void:
	balls.append([at, r, c])


## Drehkörper um eine senkrechte Achse: Ringe [Radius, y], von oben nach unten.
## Folgt draw_set_transform (die Glocke schwingt).
func lathe(at: Vector3, rings: Array, c: Color, low := Color.TRANSPARENT) -> void:
	lathes.append([at, rings, c, low if low.a > 0.0 else c.darkened(0.3), _xf])


# -- extras --------------------------------------------------------------------

## Rectangle that runs from one color to another, top to bottom.
func grad(r: Rect2, top: Color, low: Color) -> void:
	_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), top, top, low, low)


## Soft light: bright in the middle, nothing at the rim. Cheap, no texture.
func glow(at: Vector2, rx: float, ry: float, c: Color) -> void:
	const N := 18
	const RINGS := [[0.22, 0.62], [0.5, 0.22], [1.0, 0.0]]
	var base := _pts.size()
	shapes.append(PackedInt32Array([base, N * RINGS.size() + 1, GLOW]))
	_add(at, c)
	for ring: Array in RINGS:
		var rc := Color(c, c.a * float(ring[1]))
		for i in N:
			var a := TAU * i / N
			_add(at + Vector2(cos(a) * rx, sin(a) * ry) * float(ring[0]), rc)
	for i in N:
		var j := (i + 1) % N
		_tri(base, base + 1 + i, base + 1 + j)
		for k in RINGS.size() - 1:
			var o := base + 1 + k * N
			_tri(o + i, o + N + i, o + N + j)
			_tri(o + i, o + N + j, o + j)


## Curved temple roof between x0 and x1, its eaves at height y.
func eave(x0: float, x1: float, y: float, h: float, c: Color) -> void:
	var m := (x0 + x1) * 0.5
	var w := (x1 - x0) * 0.5
	const N := 7
	for i in N:
		var a := i / float(N)
		var b := (i + 1) / float(N)
		var ya := y - h * pow(a, 1.7)
		var yb := y - h * pow(b, 1.7)
		var da := w * (1.0 - 0.86 * a)
		var db := w * (1.0 - 0.86 * b)
		_quad(Vector2(m - da, ya), Vector2(m + da, ya), Vector2(m + db, yb), Vector2(m - db, yb), c, c, c, c)
	_quad(Vector2(x0, y), Vector2(x1, y), Vector2(x1 - 8, y + 7), Vector2(x0 + 8, y + 7), c, c, c, c)


## Rough stone.
func rock(at: Vector2, rx: float, ry: float, c: Color, rng: RandomNumberGenerator) -> void:
	const N := 8
	var base := _pts.size()
	shapes.append(PackedInt32Array([base, N + 1, FAN]))
	_add(at, c)
	for i in N:
		var a := TAU * i / N
		# Lit from above.
		_add(at + Vector2(cos(a) * rx, sin(a) * ry) * rng.randf_range(0.76, 1.06), c.lightened(0.08) if sin(a) < -0.3 else c.darkened(0.08))
	for i in N:
		_tri(base, base + 1 + i, base + 1 + (i + 1) % N)


func _fan(at: Vector2, rx: float, ry: float, inner: Color, rim: Color) -> void:
	var n := clampi(int(rx * 0.7), 8, 40)
	var base := _pts.size()
	shapes.append(PackedInt32Array([base, n + 1, FAN]))
	_add(at, inner)
	for i in n:
		var a := TAU * i / n
		_add(at + Vector2(cos(a) * rx, sin(a) * ry), rim)
	for i in n:
		_tri(base, base + 1 + i, base + 1 + (i + 1) % n)


func _add(p: Vector2, c: Color) -> void:
	_pts.append(_xf * p if _moved else p)
	_cols.append(c)


func _tri(a: int, b: int, c: int) -> void:
	_idx.append(a)
	_idx.append(b)
	_idx.append(c)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var base := _pts.size()
	shapes.append(PackedInt32Array([base, 4, FACE]))
	_add(a, ca)
	_add(b, cb)
	_add(c, cc)
	_add(d, cd)
	_tri(base, base + 1, base + 2)
	_tri(base, base + 2, base + 3)
