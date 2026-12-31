class_name Kit
## Baukasten für alle Formen. Das Spiel hat keine Modelldateien: Figuren und
## Bauten entstehen hier aus Ringen, Kisten und Kegeln.

const TOON := preload("res://assets/shaders/toon.gdshader")


static func toon(color: Color, glow := 0.0, _line := 0.0, rim := 0.25) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("rim_strength", rim)
	return m


## Selbstleuchtend, durchscheinend (Spuren, Flammen, Markierungen).
static func light(color: Color, add := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func part(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = size
	parent.add_child(mi)
	return mi


static func joint(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Körper aus Ringen: jeder Ring ist [Mitte: Vector3, Radius x, Radius z].
## Von unten nach oben angeben. Weiche Normalen, damit die Tuschelinie hält.
## Gleiche Ringe geben dasselbe Netz: Wer sich verwandelt oder andere Farben
## trägt, muss nicht neu genäht werden.
static var _known := {}


static func loft(rings: Array, seg := 12) -> ArrayMesh:
	if seg >= 8 and seg < 20 and WorldLook.fine:
		seg *= 2
	var key := [rings, seg]
	if not _known.has(key):
		_known[key] = _loft(rings, seg)
	return _known[key]


static func _loft(rings: Array, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pts: Array[PackedVector3Array] = []
	for r: Array in rings:
		var row := PackedVector3Array()
		for i in seg:
			var a := TAU * i / seg
			row.append(r[0] + Vector3(cos(a) * r[1], 0, sin(a) * r[2]))
		pts.append(row)
	for k in rings.size() - 1:
		for i in seg:
			var j := (i + 1) % seg
			_quad(st, pts[k][i], pts[k][j], pts[k + 1][j], pts[k + 1][i])
	for i in seg:
		var j := (i + 1) % seg
		_tri(st, rings[0][0], pts[0][j], pts[0][i])
		_tri(st, rings[-1][0], pts[-1][i], pts[-1][j])
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-20:
		return
	for p: Vector3 in [a, b, c]:
		st.add_vertex(p)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


## Gliedmaße, hängt vom Gelenk nach unten.
static func limb(length: float, top: float, bottom: float) -> ArrayMesh:
	return loft([
		[Vector3(0, -length - bottom * 0.5, 0), bottom * 0.55, bottom * 0.55],
		[Vector3(0, -length, 0), bottom, bottom],
		[Vector3(0, -length * 0.35, 0), lerpf(top, bottom, 0.25), lerpf(top, bottom, 0.25)],
		[Vector3(0, 0, 0), top, top],
		[Vector3(0, top * 0.6, 0), top * 0.6, top * 0.6]], 10)


static func ball(r: float, sy := 1.0) -> ArrayMesh:
	var rings := []
	var n := 16 if WorldLook.fine else 8
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		rings.append([Vector3(0, sin(a) * r * sy, 0), maxf(cos(a) * r, 0.0), maxf(cos(a) * r, 0.0)])
	return loft(rings, 14)


## Spitze, zeigt nach oben.
static func spike(length: float, r: float, seg := 7) -> ArrayMesh:
	return loft([[Vector3.ZERO, r * 0.7, r * 0.7], [Vector3(0, length * 0.25, 0), r, r], [Vector3(0, length, 0), 0.0, 0.0]], seg)


static func box(size: Vector3) -> BoxMesh:
	if _known.has(size):
		return _known[size]
	var b := BoxMesh.new()
	b.size = size
	_known[size] = b
	return b


static func _bell(x: float, w: float) -> float:
	return exp(-(x * x) / (w * w))


## Ein Kopf mit Gesicht: Stirn, Augenhöhlen, Nase, Lippen, Kinn, Kiefer.
## Mitte bei y = 0.165, vorn ist -Z.
static func head() -> ArrayMesh:
	var n := 72 if WorldLook.fine else 40
	var m := 56 if WorldLook.fine else 30
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows: Array[PackedVector3Array] = []
	for k in m + 1:
		var row := PackedVector3Array()
		var b := -PI * 0.5 + PI * k / m
		for i in n:
			# Vorn liegen die Ecken dichter.
			var t := float(i) / n * TAU
			var a := t + 0.42 * sin(t)
			row.append(_skull(Vector3(-sin(a) * cos(b), sin(b), cos(a) * cos(b))))
		rows.append(row)
	for k in m:
		for i in n:
			var j := (i + 1) % n
			_quad(st, rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i])
	st.generate_normals()
	return st.commit()


static func _skull(d: Vector3) -> Vector3:
	var p := Vector3(d.x * 0.094, d.y * 0.132, d.z * 0.110)
	var low := smoothstep(0.15, -0.95, d.y)
	p.x *= 1.0 - 0.13 * smoothstep(0.35, -0.45, d.y) * smoothstep(0.6, -0.3, d.z)
	p.x *= 1.0 - 0.36 * low * smoothstep(0.7, -0.5, d.z)
	p.z *= 1.0 - (0.10 if d.z < 0.0 else 0.42) * low
	if d.z > 0.0:
		p.z *= 1.06                      # Hinterkopf
	if d.z < 0.1:
		var f := smoothstep(0.1, -0.55, d.z)
		var x := absf(p.x)
		var y := p.y
		var out := 0.0
		out += 0.0055 * _bell(x - 0.030, 0.024) * _bell(y - 0.034, 0.010)      # Brauen
		out -= 0.0125 * _bell(x - 0.034, 0.018) * _bell(y - 0.012, 0.013)      # Augenhöhlen
		out += 0.0060 * _bell(x - 0.052, 0.022) * _bell(y + 0.016, 0.016)      # Wangen
		out -= 0.0050 * _bell(x - 0.050, 0.018) * _bell(y + 0.052, 0.020)
		var t := clampf((0.026 - y) / 0.052, 0.0, 1.0)                          # Nase
		var tip := smoothstep(-0.036, -0.024, y)
		out += (0.005 + 0.019 * t) * _bell(x, 0.0075 + 0.0065 * t) * tip * smoothstep(0.036, 0.012, y)
		out += 0.0050 * _bell(x - 0.0115, 0.0055) * _bell(y + 0.025, 0.0060)   # Nasenflügel
		out += 0.0060 * _bell(x, 0.021) * _bell(y + 0.0530, 0.0055)            # Lippen
		out += 0.0065 * _bell(x, 0.018) * _bell(y + 0.0650, 0.0060)
		out -= 0.0050 * _bell(x, 0.024) * _bell(y + 0.0590, 0.0026)
		out -= 0.0030 * _bell(x, 0.020) * _bell(y + 0.0765, 0.0050)
		out += 0.0085 * _bell(x, 0.022) * _bell(y + 0.0960, 0.0160)            # Kinn
		p.z -= out * f
	return p + Vector3(0, 0.165, 0)


## Eine Haarsträhne: flach, spitz, gebogen. Wächst nach +Y, biegt sich nach -Z.
static func lock(length: float, wide: float, bend: float) -> ArrayMesh:
	var rings := []
	var n := 6
	for i in n + 1:
		var k := float(i) / n
		var a := bend * k
		var at := Vector3(0, sin(a) / maxf(bend, 0.01), -(1.0 - cos(a)) / maxf(bend, 0.01)) * length
		var w := wide * (1.0 - pow(k, 2.2)) * (0.65 + 0.35 * minf(k * 5.0, 1.0))
		rings.append([at, w, w * 0.42])
	return loft(rings, 7)


## Stoff in Falten: Ringe wie bei loft, der Halbmesser wellt sich.
static func folds(rings: Array, waves: int, amp: float, seg := 48) -> ArrayMesh:
	if not WorldLook.fine:
		seg = 26
	var key := [rings, waves, amp, seg]
	if not _known.has(key):
		_known[key] = _folds(rings, waves, amp, seg)
	return _known[key]


static func _folds(rings: Array, waves: int, amp: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pts: Array[PackedVector3Array] = []
	var n := (rings.size() - 1) * 4
	for i in n + 1:
		var q := float(i) / 4.0
		var k := mini(int(q), rings.size() - 2)
		var f := q - k
		var a: Array = rings[k]
		var b: Array = rings[k + 1]
		var at: Vector3 = (a[0] as Vector3).lerp(b[0], f)
		var rx := lerpf(a[1], b[1], f)
		var rz := lerpf(a[2], b[2], f)
		var h := 1.0 - float(i) / n       # unten mehr
		var row := PackedVector3Array()
		for s in seg:
			var t := TAU * s / seg
			var w := 1.0 + amp * (0.25 + 0.75 * h) * (sin(t * waves + sin(t * 3.0) * 0.8) * 0.7 + sin(t * (waves * 2 - 3) + h * 2.0) * 0.3)
			row.append(at + Vector3(cos(t) * rx * w, 0, sin(t) * rz * w))
		pts.append(row)
	for i in n:
		for s in seg:
			var e := (s + 1) % seg
			_quad(st, pts[i][s], pts[i][e], pts[i + 1][e], pts[i + 1][s])
	for s in seg:
		var e := (s + 1) % seg
		_tri(st, rings[0][0], pts[0][e], pts[0][s])
		_tri(st, rings[-1][0], pts[-1][s], pts[-1][e])
	st.generate_normals()
	return st.commit()


## Ärmel oder Hosenbein: Gliedmaße mit Querfalten.
static func sleeve(length: float, top: float, bottom: float, creases := 5, amp := 0.05) -> ArrayMesh:
	var rings := []
	var n := creases * 4
	for i in n + 1:
		var k := float(i) / n
		var r := lerpf(bottom, top, k) * (1.0 + 0.06 * sin(k * PI))
		r *= 1.0 + amp * sin(k * creases * TAU) * (0.4 + 0.6 * absf(k - 0.5) * 2.0)
		rings.append([Vector3(0.0, -length * (1.0 - k), 0.004 * sin(k * creases * TAU + 1.0)), r, r])
	rings.insert(0, [Vector3(0, -length - bottom * 0.3, 0), bottom * 0.6, bottom * 0.6])
	rings.append([Vector3(0, top * 0.55, 0), top * 0.62, top * 0.62])
	return loft(rings, 10)
