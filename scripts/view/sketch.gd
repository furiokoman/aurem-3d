class_name Sketch
extends Node3D
## Das Bild eines Gegenstands in 3D. Bekommt dieselben Formen, die das 2D-Spiel
## zeichnet, und macht Körper daraus: Kreise werden Kugeln, Linien Stäbe,
## Flächen Platten. Alles einer Sorte geht in einem Rutsch an die Grafikkarte
## (MultiMesh). Lokal: x in die Bahn, y nach oben, z quer dazu; 50 px = 1 m.

const S := 0.02
enum { BALL, ROD, BOX, PRISM, GLOW = 8 }
## Ausrichtung: in der Bahn, zur Kamera, oder um die Flugrichtung gekippt.
enum { LANE, CAM, ROLL }

static var _meshes: Array[Mesh] = []
static var _solid: ShaderMaterial
static var _light: ShaderMaterial
static var _halo: ShaderMaterial
static var _quad: QuadMesh

var xf := Transform2D.IDENTITY
## Dicke quer zur Bahn im Verhältnis zur kleineren Seite einer Form.
var deep := 0.6
## So dick höchstens (px, halb).
var deep_most := 34.0
var face := LANE
var roll := 0.9
## Farbe des Knotens und seiner Eltern (modulate).
var tint := Color.WHITE
## Alles leuchtend, ohne Schatten (Effekte).
var glowing := false
var _buf: Array[PackedFloat32Array] = []
var _n: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0, 0]
var _mm: Array = [null, null, null, null, null, null, null, null, null]
var _labels: Array[Label3D] = []
var _labels_used := 0
var _pics: Array[Sprite3D] = []
var _pics_used := 0
var _statics: Array[Node] = []
## Was beim nächsten Bild stehen bleibt (WorldLook.relief).
var memo := {}
var kept: Node3D
var kept_key := 0
var keep_on := false
## Zweites Bild in der Bahn, siehe View.paint.
var aim: Sketch
## Größere Formen von diesem Bild: [Mitte, halbe Breite, halbe Höhe, Dicke, rund].
var _under: Array = []


static func _shape_mesh(k: int) -> Mesh:
	if _meshes.is_empty():
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 14
		ball.rings = 7
		var rod := CylinderMesh.new()
		rod.top_radius = 1.0
		rod.bottom_radius = 1.0
		rod.height = 1.0
		rod.radial_segments = 8
		rod.rings = 0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(rod, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
		var box := BoxMesh.new()
		_meshes = [ball, st.commit(), box, _prism()]
	return _meshes[k]


## Einheitsdreieck (0,0) (1,0) (0,1), einen Meter dick.
static func _prism() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		for v: Vector3 in [a, c, b]:
			st.set_normal(n)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(v)
	tri.call(Vector3(0, 0, 0.5), Vector3(1, 0, 0.5), Vector3(0, 1, 0.5), Vector3.BACK)
	tri.call(Vector3(0, 0, -0.5), Vector3(0, 1, -0.5), Vector3(1, 0, -0.5), Vector3.FORWARD)
	for i in 3:
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % 3]
		var d := (b - a).normalized()
		var n := Vector3(d.y, -d.x, 0)
		tri.call(Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x, b.y, 0.5), n)
		tri.call(Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, 0.5), Vector3(a.x, a.y, 0.5), n)
	return st.commit()


static func _mat(k: int) -> ShaderMaterial:
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = preload("res://assets/shaders/shape.gdshader")
		_light = ShaderMaterial.new()
		_light.shader = preload("res://assets/shaders/shape_light.gdshader")
		_halo = ShaderMaterial.new()
		_halo.shader = preload("res://assets/shaders/glow.gdshader")
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	return _halo if k == GLOW else _solid if k < 4 else _light


## Neues Bild anfangen.
func begin() -> void:
	xf = Transform2D.IDENTITY
	if _buf.is_empty():
		for i in 9:
			_buf.append(PackedFloat32Array())
	for i in 9:
		_n[i] = 0
	_labels_used = 0
	_pics_used = 0
	_under.clear()
	for s in _statics:
		s.queue_free()
	_statics.clear()
	keep_on = false


func finish() -> void:
	if kept:
		kept.visible = keep_on
	for k in 9:
		var n := _n[k]
		var inst: MultiMeshInstance3D = _mm[k]
		if n == 0:
			if inst:
				inst.visible = false
			continue
		if inst == null:
			inst = MultiMeshInstance3D.new()
			var fresh := MultiMesh.new()
			fresh.transform_format = MultiMesh.TRANSFORM_3D
			fresh.use_colors = true
			inst.material_override = _mat(k)
			fresh.mesh = _quad if k == GLOW else _shape_mesh(k % 4)
			inst.multimesh = fresh
			if k == GLOW:
				inst.extra_cull_margin = 4.0
			if k >= 4 or glowing:
				inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)
			_mm[k] = inst
		var mm := inst.multimesh
		var room := _buf[k].size() / 16
		if mm.instance_count != room:
			mm.instance_count = room
		mm.visible_instance_count = n
		mm.buffer = _buf[k]
		inst.visible = true
	for i in range(_labels_used, _labels.size()):
		_labels[i].visible = false
	for i in range(_pics_used, _pics.size()):
		_pics[i].visible = false


func _put(k: int, ax: Vector2, ay: Vector2, half: float, at: Vector2, c: Color) -> void:
	var b := _buf[k]
	var i := _n[k] * 16
	if i >= b.size():
		b.resize(maxi(b.size() * 2, 16 * 8))
		_buf[k] = b
	_n[k] += 1
	b = _buf[k]
	b[i] = ax.x * S
	b[i + 1] = ay.x * S
	b[i + 2] = 0.0
	b[i + 3] = at.x * S
	b[i + 4] = -ax.y * S
	b[i + 5] = -ay.y * S
	b[i + 6] = 0.0
	b[i + 7] = -at.y * S
	b[i + 8] = 0.0
	b[i + 9] = 0.0
	b[i + 10] = half * S
	b[i + 11] = 0.0
	b[i + 12] = c.r
	b[i + 13] = c.g
	b[i + 14] = c.b
	b[i + 15] = c.a
	_buf[k] = b


## Halbe Dicke für eine Form, die über früheren liegt: ein Auge muss auf beiden
## Seiten aus dem Kopf schauen.
func _over(at: Vector2, hx: float, hy: float, want: float, round_shape: bool) -> float:
	var h := want
	for u: Array in _under:
		var d: Vector2 = at - u[0]
		var qx: float = absf(d.x) / u[1]
		var qy: float = absf(d.y) / u[2]
		if qx < 1.0 and qy < 1.0:
			var t: float = u[3]
			if u[4]:
				var q := qx * qx + qy * qy
				if q >= 1.0:
					continue
				t *= sqrt(1.0 - q)
			h = maxf(h, t + 0.7)
	if hx > 4.0 and hy > 4.0 and _under.size() < 24:
		_under.append([at, hx, hy, h, round_shape])
	return h


func disc(at: Vector2, r: float, c: Color) -> void:
	if r <= 0.05 or c.a <= 0.004:
		return
	c *= tint
	var p := xf * at
	var ax := xf.x * r
	var ay := xf.y * r
	if ax.x * ay.y - ax.y * ay.x > 0.0:
		ay = -ay
	if c.a < 0.9 * tint.a or glowing:
		_put(4 + BALL, ax, ay, minf(ax.length(), ay.length()) * (1.0 if r < 30.0 else 0.5), p, c)
		return
	_put(BALL, ax, ay, _over(p, ax.length(), ay.length(), minf(minf(ax.length(), ay.length()), deep_most), true), p, c)


func line(a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	if c.a <= 0.004:
		return
	c *= tint
	a = xf * a
	b = xf * b
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return
	var r := maxf(w, 1.2) * 0.5 * xf.x.length()
	var side := Vector2(d.y, -d.x) / l * r
	var k := 4 + ROD if c.a < 0.9 * tint.a or glowing else ROD
	_put(k, d, side, r if k > 3 else _over((a + b) * 0.5, 0.0, 0.0, r, true), (a + b) * 0.5, c)


func rect(r: Rect2, c: Color) -> void:
	if c.a <= 0.004:
		return
	c *= tint
	var sz := r.size
	var ax := xf.x * sz.x
	var ay := xf.y * sz.y
	if ax.x * ay.y - ax.y * ay.x > 0.0:
		ay = -ay
	var p := xf * r.get_center()
	var hx := ax.length() * 0.5
	var hy := ay.length() * 0.5
	if c.a < 0.9 * tint.a or glowing:
		_put(4 + BOX, ax, ay, minf(hx, hy) * 0.5, p, c)
		return
	_put(BOX, ax, ay, _over(p, hx, hy, clampf(minf(hx, hy) * deep * 1.4, 1.0, deep_most), false) * 2.0, p, c)


func poly(pts: PackedVector2Array, c: Color) -> void:
	var n := pts.size()
	if n < 3 or c.a <= 0.004:
		return
	c *= tint
	pts = xf * pts
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var hx := (hi.x - lo.x) * 0.5
	var hy := (hi.y - lo.y) * 0.5
	var glow := c.a < 0.9 * tint.a or glowing
	var h := minf(hx, hy) * 0.3 if glow else _over((lo + hi) * 0.5, hx, hy, clampf(minf(hx, hy) * deep * 1.2, 1.0, deep_most), false) * 2.0
	var k := 4 + PRISM if glow else PRISM
	if n == 3:
		_tri(k, pts[0], pts[1], pts[2], h, c)
	elif n == 4:
		# Vierecke (meist gewölbt oder leicht eingedellt): Diagonale nach innen.
		if (pts[1] - pts[0]).cross(pts[2] - pts[0]) * (pts[2] - pts[0]).cross(pts[3] - pts[0]) >= 0.0:
			_tri(k, pts[0], pts[1], pts[2], h, c)
			_tri(k, pts[0], pts[2], pts[3], h, c)
		else:
			_tri(k, pts[1], pts[2], pts[3], h, c)
			_tri(k, pts[1], pts[3], pts[0], h, c)
	else:
		var idx := Geometry2D.triangulate_polygon(pts)
		for i in range(0, idx.size(), 3):
			_tri(k, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], h, c)


func _tri(k: int, a: Vector2, b: Vector2, c: Vector2, h: float, col: Color) -> void:
	var u := b - a
	var v := c - a
	var x := u.cross(v)
	if absf(x) < 0.02:
		return
	if x > 0.0:
		_put(k, v, u, h, a, col)
	else:
		_put(k, u, v, h, a, col)


func polyline(pts: PackedVector2Array, c: Color, w := 1.0) -> void:
	for i in pts.size() - 1:
		line(pts[i], pts[i + 1], c, w)


func arc(at: Vector2, r: float, from: float, to: float, n: int, c: Color, w := 1.0) -> void:
	n = clampi(n, 3, 33)
	var last := at + Vector2.from_angle(from) * r
	for i in range(1, n):
		var p := at + Vector2.from_angle(lerpf(from, to, i / float(n - 1))) * r
		line(last, p, c, w)
		last = p


func text(at: Vector2, s: String, al: int, width: float, size: int, c: Color) -> void:
	if s == "" or c.a <= 0.01:
		return
	var l: Label3D
	if _labels_used < _labels.size():
		l = _labels[_labels_used]
	else:
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 5
		l.outline_render_priority = 4
		l.double_sided = true
		l.font = ThemeDB.fallback_font
		add_child(l)
		_labels.append(l)
	_labels_used += 1
	l.visible = true
	l.text = s
	var k := 3
	l.font_size = size * k
	l.outline_size = maxi(2, size * k / 5)
	l.pixel_size = S / k * xf.y.length() * 1.15
	l.modulate = c * tint
	l.outline_modulate = Color(0.02, 0.02, 0.06, c.a * tint.a)
	var p := at
	if al == HORIZONTAL_ALIGNMENT_CENTER and width > 0.0:
		p.x += width * 0.5
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif al == HORIZONTAL_ALIGNMENT_RIGHT and width > 0.0:
		p.x += width
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		p.x += ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p = xf * (p - Vector2(0, size * 0.35))
	l.position = Vector3(p.x * S, -p.y * S, 0.0)


## Ein Bild (Zeichen der Skills), immer zur Kamera.
func picture(tex: Texture2D, r: Rect2, c: Color) -> void:
	if tex == null or c.a <= 0.01:
		return
	var s: Sprite3D
	if _pics_used < _pics.size():
		s = _pics[_pics_used]
	else:
		s = Sprite3D.new()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.render_priority = 6
		add_child(s)
		_pics.append(s)
	_pics_used += 1
	s.visible = true
	s.texture = tex
	s.pixel_size = S * r.size.x * xf.x.length() / tex.get_width()
	s.modulate = c * tint
	var p := xf * r.get_center()
	s.position = Vector3(p.x * S, -p.y * S, 0.08)


## Fertige Netze (MeshBrush, View) in dieses Bild hängen; das nächste ersetzt sie.
func hold(n: Node3D) -> void:
	add_child(n)
	_statics.append(n)


func keep(n: Node3D, key: int) -> void:
	if kept:
		kept.queue_free()
	kept = n
	kept_key = key
	add_child(n)


## Kreis am Boden (Reichweite, Welle), leuchtend.
func ring(at: Vector2, r: float, c: Color, w := 3.0, n := 28) -> void:
	if c.a <= 0.004:
		return
	var k := 4 + ROD
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(at.x + cos(a) * r, -at.y, sin(a) * r) * S
		var q := Vector3(at.x + cos(b) * r, -at.y, sin(b) * r) * S
		_rod(k, p, q, w * 0.5 * S, c * tint)


## Stab frei im Raum (Meter).
func _rod(k: int, p: Vector3, q: Vector3, r: float, c: Color) -> void:
	_put(k, Vector2.RIGHT, Vector2.DOWN, 1.0, Vector2.ZERO, c)
	var b := _buf[k]
	var i := (_n[k] - 1) * 16
	var x := q - p
	var y := (Vector3.UP if absf(x.normalized().y) < 0.9 else Vector3.RIGHT).cross(x).normalized() * r
	var z := x.cross(y).normalized() * r
	var m := (p + q) * 0.5
	for v in 3:
		b[i + v * 4] = x[v]
		b[i + v * 4 + 1] = y[v]
		b[i + v * 4 + 2] = z[v]
		b[i + v * 4 + 3] = m[v]
	_buf[k] = b


## Liegende Scheibe am Boden.
func disc_flat(at: Vector2, r: float, c: Color, h := 2.0) -> void:
	if c.a <= 0.004:
		return
	var k := 4 + BALL
	_put(k, Vector2(r, 0), Vector2(0, -h), r, at, c * tint)


## Eine Kuppel oder Kugel in wahrer Rundung.
func globe(at: Vector2, r: float, c: Color) -> void:
	if c.a > 0.004:
		_put(4 + BALL, Vector2(r, 0), Vector2(0, -r), r, at, c * tint)


# -- frei im Raum: x in die Bahn, y nach unten, z quer dazu, alles in px -------

func _free(k: int, x: Vector3, y: Vector3, z: Vector3, o: Vector3, c: Color) -> void:
	_put(k, Vector2.RIGHT, Vector2.DOWN, 1.0, Vector2.ZERO, c * tint)
	var b := _buf[k]
	var i := (_n[k] - 1) * 16
	for v in 3:
		var f := -S if v == 1 else S
		b[i + v * 4] = x[v] * f
		b[i + v * 4 + 1] = y[v] * f
		b[i + v * 4 + 2] = z[v] * f
		b[i + v * 4 + 3] = o[v] * f
	_buf[k] = b


func _kind(k: int, c: Color) -> int:
	return k + 4 if c.a < 0.9 or glowing else k


func ball3(at: Vector3, r: Vector3, c: Color) -> void:
	if c.a > 0.004:
		_free(_kind(BALL, c), Vector3(r.x, 0, 0), Vector3(0, -r.y, 0), Vector3(0, 0, r.z), at, c)


## Gestreckte Kugel in Richtung `way`.
func seed3(at: Vector3, way: Vector3, long: float, thick: float, c: Color) -> void:
	if c.a <= 0.004:
		return
	var x := way.normalized()
	var y := (Vector3.UP if absf(x.y) < 0.9 else Vector3.RIGHT).cross(x).normalized()
	_free(_kind(BALL, c), x * long, y * thick, x.cross(y) * thick, at, c)


func rod3(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	if c.a <= 0.004 or a.is_equal_approx(b):
		return
	var x := b - a
	var u := x.normalized()
	var y := (Vector3.UP if absf(u.y) < 0.9 else Vector3.RIGHT).cross(u).normalized() * r
	_free(_kind(ROD, c), x, y, u.cross(y), (a + b) * 0.5, c)


func tri3(a: Vector3, b: Vector3, c: Vector3, thick: float, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if col.a <= 0.004 or n.length_squared() < 0.01:
		return
	_free(_kind(PRISM, col), b - a, c - a, n.normalized() * maxf(thick, 0.5), a, col)


func path3(pts: Array, r: float, c: Color) -> void:
	for i in pts.size() - 1:
		rod3(pts[i], pts[i + 1], r, c)


## Bogen in der Ebene u, v.
func arc3(at: Vector3, u: Vector3, v: Vector3, r: float, from: float, to: float, w: float, c: Color, n := 16) -> void:
	var last := at + (u * cos(from) + v * sin(from)) * r
	for i in range(1, n + 1):
		var a := lerpf(from, to, float(i) / n)
		var p := at + (u * cos(a) + v * sin(a)) * r
		rod3(last, p, w, c)
		last = p


func glow3(at: Vector3, r: float, c: Color) -> void:
	if c.a > 0.004:
		_free(GLOW, Vector3(r, 0, 0), Vector3(0, -r, 0), Vector3(0, 0, r), at, c)


## Die Achsen der Kamera in diesem Bild.
func eye_axes() -> Array:
	var b := global_basis.orthonormalized().inverse() * View.cam.cam.global_basis
	return [Vector3(b.x.x, -b.x.y, b.x.z), Vector3(b.y.x, -b.y.y, b.y.z)]
