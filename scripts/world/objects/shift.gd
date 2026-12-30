extends "res://scripts/world/objects/map_object.gd"
## The crystal between two worlds. A blow turns one into the other and stuns
## every enemy near it for a moment.

const RADIUS := 420.0

var _ring := 9.0


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-32, -112), Vector2(64, 112))


func trigger(_dir: float, _heavy: bool) -> void:
	_cool = 0.6
	_ring = 0.0
	Sfx.play("levelup", 0.5)
	get_tree().call_group("two_worlds", "turn")
	for e in foes():
		if Deep.dist(e, self) < RADIUS:
			stun(e, 1.3)


func _tick(delta: float) -> void:
	_ring += delta
	if _awake():
		redraw()


func _paint(b: MeshBrush) -> void:
	var bob := sin(_t * 2.0 + id) * 5.0
	b.lathe(Vector3.ZERO, [[18, -16], [32, 0]], ground.lightened(0.3))
	b.glow(Vector2(0, -66 + bob), 110, 120, Color(0.7, 0.45, 1.0, 0.4))
	# Halb Licht, halb Schatten.
	var c := Vector3(0, -66 + bob, 0)
	for i in 6:
		var a := TAU * i / 6.0 + _t * 0.5
		var e := TAU * (i + 1) / 6.0 + _t * 0.5
		var p := c + Vector3(cos(a), 0.05, sin(a)) * 25.0
		var q := c + Vector3(cos(e), 0.05, sin(e)) * 25.0
		var col := (Color(1.0, 0.87, 0.52) if i < 3 else Color(0.5, 0.24, 0.92)).lightened(0.08 * (i % 3))
		b.quad(c + Vector3(0, -47, 0), p, q, c + Vector3(0, -47, 0), col)
		b.quad(c + Vector3(0, 45, 0), p, q, c + Vector3(0, 45, 0), col.darkened(0.14))
	if _ring < 0.7:
		ring(b, 60.0 + _ring * 520.0, Color(0.85, 0.65, 1.0, 0.8 * (1.0 - _ring / 0.7)), 8.0)
