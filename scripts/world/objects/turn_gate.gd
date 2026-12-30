extends "res://scripts/world/objects/map_object.gd"
## The gate that turns the world over (places/upside.gd does the turning).


func hit_rect() -> Rect2:
	return Rect2(global_position, Vector2.ZERO)


func trigger(_dir: float, _heavy: bool) -> void:
	pass


func _tick(_delta: float) -> void:
	if _awake():
		redraw()


func _paint(b: MeshBrush) -> void:
	var c := Color(0.8, 0.24, 0.22)
	var w := Deep.HALF - 40.0
	# Zwei Tore, zusammengewachsen, eins steht auf dem Kopf.
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(0, 0, s * w), Vector3(0, -290, s * w), 15.0, c)
	b.block(Rect2(-18, -306, 36, 20), -w - 54.0, w + 54.0, c.lightened(0.1), c)
	b.block(Rect2(-10, -258, 20, 14), -w - 24.0, w + 24.0, c.darkened(0.12))
	b.block(Rect2(-18, -6, 36, 8), -w - 40.0, w + 40.0, c.darkened(0.2))
	b.glow(Vector2(0, -136), 220, 200, Color(0.75, 0.5, 1.0, 0.3))
	var m := Vector3(0, -136, 0)
	for i in 2:
		var a := _t * 1.6 + PI * i
		var last := Vector3.ZERO
		for k in 12:
			var t := a + 2.2 * k / 11.0
			var q := m + Vector3(0, sin(t), cos(t)) * 74.0
			if k > 0:
				b.pole(last, q, 7.0, Color(1.0, 0.86, 0.6))
			last = q
		b.ball(last, Vector3.ONE * 14, Color(1.0, 0.92, 0.7))
