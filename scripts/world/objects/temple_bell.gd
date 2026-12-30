extends "res://scripts/world/objects/map_object.gd"
## A bell in its frame. Its sound stuns every enemy nearby for a moment
## (bosses only get slower).

const REST := 13.0
const HANG := -172.0        # where it hangs from

var _angle := 0.0
var _speed := 0.0
var _ring := 9.0            # seconds since the last ring


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-38, -156), Vector2(76, 122))


func trigger(dir: float, _heavy: bool) -> void:
	_cool = REST
	_speed = dir * 5.0
	_ring = 0.0
	Sfx.play("bell", 1.0)
	GameFeel.shake(4.0)
	var at := global_position + Vector2(0, -110)
	for e in foes():
		if far(e, at) < ObjectData.BELL_RADIUS:
			stun(e, ObjectData.BELL_STUN)
			GameFeel.spark_at(e, e.global_position + Vector2(0, -float(e.data.size.y) - 14.0), 0.0, GOLD, 0.9)
	redraw()


func _tick(delta: float) -> void:
	_ring += delta
	if absf(_speed) < 0.03 and absf(_angle) < 0.01 and _ring > 1.2:
		return
	_speed += -46.0 * sin(_angle) * delta
	_speed *= 1.0 - 1.1 * delta
	_angle += _speed * delta
	redraw()


func _paint(b: MeshBrush) -> void:
	var wood := Color(0.5, 0.22, 0.17).lerp(ground, 0.15)
	for s: float in [-1.0, 1.0]:
		for z: float in [-46.0, 46.0]:
			b.pole(Vector3(s * 56, 0, z * 1.15), Vector3(s * 46, -186, z), 6.5, wood)
			b.lathe(Vector3(s * 56, 0, z * 1.15), [[9, -12], [13, 0]], Color(0.5, 0.48, 0.48).lerp(ground, 0.2))
		b.pole(Vector3(s * 49, -140, -48), Vector3(s * 49, -140, 48), 4.5, wood)
		b.pole(Vector3(-60, -140, s * 48), Vector3(60, -140, s * 48), 4.5, wood)
	b.block(Rect2(-60, -186, 120, 9), -9.0, 9.0, wood.darkened(0.15))
	var tile := Color(0.24, 0.25, 0.36)
	for i in 5:
		var r := 92.0 - i * 18.0
		b.block(Rect2(-r, -196 - i * 9, r * 2.0, 10), -r * 0.86, r * 0.86, tile.lightened(0.06), tile.darkened(0.04 * i))
	b.ball(Vector3(0, -242, 0), Vector3(6, 9, 6), GOLD)
	# Die Glocke schwingt um ihren Haken.
	b.draw_set_transform(Vector2(0, HANG), -_angle)
	var g := Color(0.9, 0.66, 0.3)
	b.lathe(Vector3.ZERO, [[3, 0], [3, 8]], wood.darkened(0.3))
	b.lathe(Vector3.ZERO, [[5, 6], [17, 11], [23, 20], [27, 36], [30, 62], [36, 78], [41, 88], [36, 88]], g, g.darkened(0.42))
	b.lathe(Vector3.ZERO, [[29.6, 54], [32, 57], [30.6, 61]], g.darkened(0.5))
	b.lathe(Vector3.ZERO, [[26.6, 30], [28.6, 33], [27.6, 37]], g.darkened(0.5))
	b.draw_set_transform(Vector2.ZERO)
	b.ball(Vector3(-sin(_angle * 1.6) * 96.0, -78, 0), Vector3.ONE * 8, g.darkened(0.4))
	if _ring < 1.2:
		var calm := 0.4 if Settings.reduce_flashes else 1.0
		for k in 3:
			var t := _ring - k * 0.16
			if t > 0.0 and t < 0.8:
				var r := lerpf(50.0, ObjectData.BELL_RADIUS, 1.0 - pow(1.0 - t / 0.8, 2.0))
				ring(b, r, Color(GOLD, (1.0 - t / 0.8) * 0.75 * calm), 9.0, 0.0)
				ring(b, r * 0.96, Color(GOLD, (1.0 - t / 0.8) * 0.4 * calm), 6.0, 90.0)
