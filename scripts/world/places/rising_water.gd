extends "res://scripts/world/places/place.gd"
## Water in a tower. It stands one floor (`rise`) higher for every group
## of the tower that is beaten (`after`..`until`); inside it one swims: every jump is a stroke.

const SPEED := 74.0

var _top := 0.0              # surface
var _art: Node2D


func _build() -> void:
	_top = _goal()
	_art = _layer(4, _paint)


func _goal() -> float:
	var k := MapGen.won_of(int(place.after), int(place.until))
	return y + 30.0 - float(place.rise) * k - (90.0 if k > 0 else 0.0)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	MapClock.tick(delta)
	var goal := _goal()
	# On the last floor it only wets the feet.
	if MapGen.won_of(int(place.after), int(place.until)) == int(place.until) - int(place.after):
		goal += 84.0
	if _top > goal:
		_top = maxf(goal, _top - SPEED * delta)
	for p in get_tree().get_nodes_in_group("player"):
		var at: Vector2 = p.global_position
		if at.x > x0 and at.x < x1 and at.y - 30.0 > _top and at.y < y + 20.0:
			p.env_water_t = 0.12
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is CharacterBody2D and e.get("slowed") != null and e.global_position.x > x0 and e.global_position.x < x1 and e.global_position.y - 50.0 > _top:
			e.slowed = maxf(e.slowed, 0.2)
	_art.redraw()


func _paint(b: MeshBrush) -> void:
	if _top >= y - 2.0:
		return
	var t := MapClock.now()
	var w := Deep.HALF + 44.0
	b.block(Rect2(x0, _top, x1 - x0, y - _top), -w, w, Color(0.2, 0.55, 0.65, 0.5), Color(0.06, 0.24, 0.36, 0.55))
	var n := int((x1 - x0) / 74.0)
	for i in n:
		for k in 3:
			var x := x0 + (i + 0.5 + 0.3 * sin(k * 2.0 + i)) * 74.0
			var z := -w + (k + 0.5) * w * 0.66 + 16.0 * sin(t * 1.1 + i * 1.7 + k)
			var l := 22.0 + 10.0 * sin(t * 1.6 + i + k * 2.0)
			b.pole(Vector3(x, _top - 1.0, z - l), Vector3(x + 9.0, _top - 1.0, z + l), 2.2, Color(0.85, 0.98, 1.0, 0.75))
	for i in 26:
		var bx := x0 + fmod(i * 223.0, x1 - x0)
		var k := fmod(t * 0.16 + i * 0.137, 1.0)
		var by := _top + (1.0 - k) * minf(y - _top, 900.0)
		b.ball(Vector3(bx + sin(t * 2.0 + i) * 9.0, by, (_dice(i * 3.3) - 0.5) * w * 1.8), Vector3.ONE * (3.0 + i % 4), Color(0.8, 0.95, 1.0, 0.45))
