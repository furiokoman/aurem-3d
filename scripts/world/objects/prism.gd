extends "res://scripts/world/objects/map_object.gd"
## A glass on a stand. Every blow turns it on by one notch; the lock with the
## same `look` (places/sun_lock.gd) watches where its light goes.

const NOTCHES := 3

var side := 0
var _shown := 0.0


func _ready() -> void:
	super()
	add_to_group("prism_%s" % look)


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-36, -128), Vector2(72, 128))


func trigger(_dir: float, _heavy: bool) -> void:
	_cool = 0.35
	side = (side + 1) % NOTCHES
	Sfx.play("pick", 0.8)


func _tick(delta: float) -> void:
	if absf(_shown - side) > 0.01:
		_shown = move_toward(_shown, side, delta * 8.0)
		redraw()


func _paint(b: MeshBrush) -> void:
	var gold := Color(0.93, 0.7, 0.32)
	b.lathe(Vector3.ZERO, [[14, -12], [28, 0]], gold.darkened(0.35))
	b.lathe(Vector3.ZERO, [[6, -58], [8, -10]], gold.darkened(0.1), gold.darkened(0.4))
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(0, -56, 0), Vector3(0, -90, s * 32), 3.5, gold)
	b.glow(Vector2(0, -90), 80, 80, Color(0.7, 0.9, 1.0, 0.4))
	var c := Vector3(0, -90, 0)
	var turn := _shown * 0.7
	for i in 4:
		var a := TAU * i / 4.0
		var e := TAU * (i + 1) / 4.0
		var on := func(t: float) -> Vector3:
			var v := Vector2(cos(t) * 27.0, 0).rotated(turn)
			return c + Vector3(v.x, v.y, sin(t) * 27.0)
		var up := Vector2(0, -38).rotated(turn)
		var col := Color(0.78, 0.92, 1.0).lightened(0.12 * i)
		b.quad(c + Vector3(up.x, up.y, 0), on.call(a), on.call(e), c + Vector3(up.x, up.y, 0), col)
		b.quad(c - Vector3(up.x, up.y, 0), on.call(a), on.call(e), c - Vector3(up.x, up.y, 0), col.darkened(0.18))
