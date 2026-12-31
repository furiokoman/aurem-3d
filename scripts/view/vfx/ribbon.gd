class_name Ribbon
extends MeshInstance3D
## Stoffband (Schal, Haarband): eine Kette von Punkten, die dem Anker folgt.

var anchor: Node3D
var points: PackedVector3Array = []
var old: PackedVector3Array = []
var seg := 0.13
var width := 0.12
var sway := 1.0
var far := false              # zu weit weg, um ihn zu sehen (Leistungsmodus)
var _t := randf() * 9.0


const MOST := 10              # Punkte, siehe assets/shaders/ribbon.gdshader
static var _strips := {}
var _mat: ShaderMaterial


func setup(to: Node3D, material: Material, count: int, seg_len: float, w: float) -> void:
	anchor = to
	seg = seg_len
	width = w
	assert(count <= MOST)
	points.resize(count)
	_mat = material
	_mat.shader = preload("res://assets/shaders/ribbon.gdshader")
	_mat.set_shader_parameter("count", count)
	_mat.set_shader_parameter("width", w)
	_mat.set_shader_parameter("seg", seg_len)
	material_override = _mat
	mesh = _strip((count - 1) * (4 if WorldLook.fine else 2))
	var r := seg_len * count + w
	custom_aabb = AABB(Vector3.ONE * -r, Vector3.ONE * r * 2.0)
	top_level = true


## Flacher Streifen mit so vielen Reihen; alle Bänder gleicher Länge teilen ihn.
static func _strip(rows: int) -> ArrayMesh:
	if _strips.has(rows):
		return _strips[rows]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in rows + 1:
		for q in 5:
			v.append(Vector3.ZERO)
			uv.append(Vector2(q / 2.0 - 1.0, float(r) / rows))
			if r > 0 and q < 4:
				var a := (r - 1) * 5 + q
				idx.append_array(PackedInt32Array([a, a + 1, a + 6, a, a + 6, a + 5]))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_strips[rows] = m
	return m


func _process(delta: float) -> void:
	visible = not far
	if anchor == null or not anchor.is_inside_tree() or delta <= 0.0 or not is_visible_in_tree():
		return
	_t += delta
	var a := anchor.global_position
	var turn := anchor.global_basis
	var back := turn.z.normalized()
	var side := turn.x.normalized()
	var n := points.size()
	if old.is_empty() or points[0].distance_to(a) > 3.0:
		for i in n:
			points[i] = a + back * seg * i
		old = points.duplicate()
	var dt := minf(delta, 0.033)
	var dt2 := dt * dt
	points[0] = a
	var wind := back * 5.0 - Vector3(0, 6, 0)
	for i in range(1, n):
		var p := points[i]
		points[i] = p + (p - old[i]) * 0.9 + (wind + side * (sin(_t * 5.0 - i * 0.9) * 7.0 * sway) + Vector3(0, cos(_t * 6.3 - i) * 3.0, 0)) * dt2
		old[i] = p
	for k in 3:
		var before := a
		for i in range(1, n):
			before += (points[i] - before).normalized() * seg
			points[i] = before
	var out := PackedVector4Array()
	out.resize(MOST)
	for i in n:
		var p := points[i] - a
		out[i] = Vector4(p.x, p.y, p.z, 0)
	global_transform = Transform3D(Basis.IDENTITY, a)
	_mat.set_shader_parameter("points", out)
	_mat.set_shader_parameter("across", side)
	_mat.set_shader_parameter("t", _t)
