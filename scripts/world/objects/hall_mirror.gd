extends "res://scripts/world/objects/map_object.gd"
## One mirror of the mirror hall (places/mirror_hall.gd traces the beam). Its
## position is the middle of the disc. Every blow turns it to its next side.

var sides: Array = [0.0]     # angles it can point at, filled in by the hall
var side := 0
var _shown := 0.0


func aim() -> float:
	return sides[side % sides.size()]


func hit_rect() -> Rect2:
	return Rect2(global_position - Vector2(36, 40), Vector2(72, 100))


func trigger(_dir: float, _heavy: bool) -> void:
	_cool = 0.4
	side = (side + 1) % sides.size()
	Sfx.play("pick", 0.7)
	redraw()


func _tick(delta: float) -> void:
	var goal := aim()
	if absf(angle_difference(_shown, goal)) > 0.01:
		_shown = rotate_toward(_shown, goal, delta * 14.0)
		redraw()


func _paint(b: MeshBrush) -> void:
	var gold := Color(0.93, 0.7, 0.32)
	b.lathe(Vector3.ZERO, [[8, 40], [9, 54], [26, 60]], gold.darkened(0.35))
	for i in 20:
		var a := TAU * i / 20.0
		var e := TAU * (i + 1) / 20.0
		b.pole(Vector3(0, sin(a) * 44.0, cos(a) * 44.0), Vector3(0, sin(e) * 44.0, cos(e) * 44.0), 4.0, gold.darkened(0.2))
	var d := Vector3(cos(_shown), sin(_shown), 0)
	b.pole(-d * 8.0, d * 3.0, 38.0, gold)
	b.pole(d * 3.0, d * 6.0, 33.0, Color(1.0, 0.96, 0.82))
	b.pole(d * 20.0, d * 34.0, 4.0, gold.lightened(0.3))
