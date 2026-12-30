extends "res://scripts/world/places/place.gd"
## One of the five watchfires on the last climb: a tall bowl that burns again
## once its terrace is won (`after`). `mark`: the path it belongs to.

const MARKS := [Color(0.9, 0.3, 0.4), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.4, 0.9, 0.5), Color(0.68, 0.5, 0.98)]

var _glow := 0.0
var _fire: Node2D


func _build() -> void:
	_glow = 1.0 if MapGen.reached(place) else 0.0
	_layer(-2, _paint)
	_fire = _layer(2, _paint_fire)


func _process(delta: float) -> void:
	if not MapGen.reached(place):
		return
	if _glow == 0.0 and _awake():
		Sfx.play("levelup", 0.6)
		GameFeel.shake(4.0)
	_glow = minf(1.0, _glow + delta)
	_t += delta
	if _awake():
		_fire.redraw()


func _paint(b: MeshBrush) -> void:
	var m := Vector3((x0 + x1) * 0.5, y, 0)
	var c := Color(0.42, 0.39, 0.47)
	b.lathe(m, [[52, -34], [76, 0]], c.darkened(0.3))
	b.lathe(m, [[28, -250], [30, -140], [34, -30]], c, c.darkened(0.35))
	b.lathe(m, [[98, -318], [98, -304], [48, -246], [28, -240]], c.lightened(0.2), c.darkened(0.35))
	b.lathe(m + Vector3(0, -319, 0), [[84, 0], [84, 2]], Color(0.16, 0.12, 0.12))
	var s: Color = MARKS[int(place.mark)]
	for q: Vector3 in [Vector3(-32, -140, 0), Vector3(0, -140, 32), Vector3(0, -140, -32), Vector3(32, -140, 0)]:
		b.ball(m + q, Vector3(7 if q.x != 0.0 else 18, 30, 18 if q.x != 0.0 else 7), s)
		b.glow_at(m + q * 1.2, 46, Color(s, 0.4))


func _paint_fire(b: MeshBrush) -> void:
	if _glow <= 0.0:
		return
	var m := Vector2((x0 + x1) * 0.5, y - 314)
	var s: Color = MARKS[int(place.mark)]
	b.glow(m + Vector2(0, -70), 420 * _glow, 340 * _glow, Color(1.0, 0.66, 0.3, 0.34 * _glow))
	for i in 13:
		var r := 58.0 * sqrt(_dice(i * 2.7))
		var h := (170.0 + 60.0 * sin(_t * 6.0 + i * 1.9)) * _glow * (1.0 - r / 110.0)
		_flame(b, m + Vector2(cos(i * 2.4) * r, 0), 25.0, h, Color(1.0, 0.5, 0.15, 0.85), sin(_t * 4.0 + i) * 14.0, sin(i * 2.4) * r)
	for i in 6:
		_flame(b, m + Vector2(cos(i * 1.05) * 26.0, 0), 16.0, (90.0 + 26.0 * sin(_t * 8.0 + i * 2.3)) * _glow, Color(1.0, 0.92, 0.62, 0.89), 0.0, sin(i * 1.05) * 26.0)
	for i in 10:
		var k := fmod(_t * 0.45 + i * 0.1, 1.0)
		b.ball(Vector3(m.x + sin(_t * 1.5 + i * 2.1) * 60.0, m.y - 90.0 - k * 300.0, cos(_t * 1.2 + i * 1.7) * 60.0), Vector3.ONE * 4.0, Color(s.lightened(0.3), (1.0 - k) * _glow * 0.89))
