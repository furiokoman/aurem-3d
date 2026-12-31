class_name SlashTrail
extends MeshInstance3D
## Leuchtende Bahn der Klinge. add() bekommt Griff- und Spitzenpunkt.

const LIFE := 0.20

var color := Color(0.6, 0.85, 1.0)
var _p: Array[Array] = []   # [unten, oben, Alter]


func _ready() -> void:
	top_level = true
	mesh = ImmediateMesh.new()
	material_override = Blast.mat("trail")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func cut() -> void:
	_p.clear()


func add(low: Vector3, high: Vector3, age := 0.0) -> void:
	_p.append([low, high, age])


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	for q in _p:
		q[2] += delta
	while not _p.is_empty() and _p[0][2] > LIFE:
		_p.pop_front()
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	if _p.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for q in _p:
		var k := clampf(q[2] / LIFE, 0.0, 1.0)
		var out: Vector3 = (q[1] - q[0]) * 0.12
		im.surface_set_color(color)
		im.surface_set_uv(Vector2(k, 0.0))
		im.surface_add_vertex(q[0])
		im.surface_set_color(color)
		im.surface_set_uv(Vector2(k, 1.0))
		im.surface_add_vertex(q[1] + out)
	im.surface_end()


## Die Klinge trifft, was in der Welt steht. push: wohin der Hieb geht.
func bite(power: float, push: Vector3) -> void:
	if _p.is_empty():
		return
	var q: Array = _p[-1]
	if View.place.ruins.strike(q[1], 0.55, power, push, get_instance_id()):
		Blast.hit(q[1], -push.normalized() + Vector3.UP * 0.4, Color(1.0, 0.8, 0.5), 0.7)
