extends "res://scripts/world/places/place.gd"
## Sunlight, a glass one can turn (objects/prism.gd) and an eye over a barred
## gate: with the light in the eye the gate "sun_<lock>"
## opens. The first notch never fits, the last one always does.

const LIGHT := Color(1.0, 0.88, 0.5)

var _done := false
var _seen := -1
var _art: Node2D


func _build() -> void:
	_art = _layer(3, _paint)


func _aim() -> int:
	var p := get_tree().get_first_node_in_group("prism_%s" % place.lock)
	return p.side if p else 0


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	var s := _aim()
	if s != _seen:
		_seen = s
		_art.redraw()
	if not _done and s == 2:
		_done = true
		get_tree().call_group("gate_sun_%s" % place.lock, "open")
		_art.redraw()


func _paint(b: MeshBrush) -> void:
	var from := Vector3(place.from.x, place.from.y, 0)
	var glass := Vector3(place.glass.x, place.glass.y, 0)
	var eye := Vector3(place.eye.x, place.eye.y, 0)
	b.ball(from, Vector3(26, 26, 34), ground.lightened(0.2))
	b.ball(from, Vector3(17, 28, 24), LIGHT)
	b.glow_at(from, 110, Color(LIGHT, 0.5))
	var to: Vector3 = [glass + Vector3(-240, 88, 0), glass + Vector3(-60, -300, 0), eye][clampi(_seen, 0, 2)]
	for seg: Array in [[from, glass], [glass, to]]:
		b.pole(seg[0], seg[1], 11.0, Color(LIGHT, 0.16))
		b.pole(seg[0], seg[1], 5.0, Color(LIGHT, 0.4))
		b.pole(seg[0], seg[1], 1.6, Color(1, 1, 0.92))
	b.glow_at(to, 90, Color(LIGHT, 0.5))
	var lit := _seen == 2
	b.ball(eye, Vector3(34, 20, 34), LIGHT if lit else ground.darkened(0.4))
	b.ball(eye, Vector3(15, 22, 15), Color(1, 1, 0.9) if lit else Color(0.4, 0.3, 0.2))
