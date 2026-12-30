extends "res://scripts/world/objects/map_object.gd"
## A crate hanging from a harbor crane. A hit on the winch lets it drop on
## whoever stands below; after a while it is pulled up again.

const REST := 12.0
const SIZE := Vector2(104, 78)
const FALL := 2600.0
const WINCH := -112.0       # x of the winch

var _drop := 0.0            # how far the crate is down
var _speed := 0.0
var _falling := false
var _dust := 9.0


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(WINCH - 26, -74), Vector2(52, 74))


## Bottom of the crate above the ground.
func _low() -> float:
	return ObjectData.CRANE_HEIGHT - 110.0


func trigger(_dir: float, _heavy: bool) -> void:
	_cool = REST
	_falling = true
	_speed = 0.0
	Sfx.play("dash", 0.6)


func _tick(delta: float) -> void:
	_dust += delta
	if _falling:
		_speed += FALL * delta
		_drop += _speed * delta
		if _drop >= _low():
			_drop = _low()
			_falling = false
			_land()
	elif _drop > 0.0 and _cool < REST - 3.0:
		_drop = maxf(0.0, _drop - 42.0 * delta)
	elif _dust > 0.6:
		return
	redraw()


func _land() -> void:
	_dust = 0.0
	Sfx.play("explosion", 0.8)
	GameFeel.shake(9.0)
	GameFeel.hit_spark(global_position, 0.0, Color(0.85, 0.8, 0.7), 2.4)
	var r := Rect2(global_position + Vector2(-SIZE.x * 0.5 - 40.0, -110), Vector2(SIZE.x + 80.0, 116))
	for e in foes():
		var box: Rect2 = e.hurtbox_rect()
		if r.intersects(box) and off(e) < 85.0:
			hurt(e, ObjectData.SHARE.crane, Vector2(signf(box.get_center().x - global_position.x) * 420.0, -300.0))
	for life in get_tree().get_nodes_in_group("small_life"):
		life.blast(global_position, 110.0)


func _paint(b: MeshBrush) -> void:
	var wood := Color(0.44, 0.34, 0.25).lerp(ground, 0.25)
	var dark := wood.darkened(0.35)
	var top := -ObjectData.CRANE_HEIGHT
	var mz := -110.0
	# Mast am Rand, Ausleger bis über die Mitte, Strebe.
	b.pole(Vector3(WINCH - 34, 0, mz), Vector3(WINCH - 34, top - 6, mz), 10.0, wood)
	b.pole(Vector3(WINCH - 54, top - 10, mz * 1.3), Vector3(16, top - 10, 16), 9.0, wood.lightened(0.08))
	b.pole(Vector3(WINCH - 34, top + 90, mz), Vector3(WINCH + 40, top - 8, mz * 0.42), 6.0, dark)
	b.ball(Vector3(0, top + 4, 0), Vector3.ONE * 10, Color(0.3, 0.3, 0.34))
	# Die Winde: hier schlägt man zu.
	for z: float in [-24.0, 24.0]:
		b.pole(Vector3(WINCH - 18, 0, z), Vector3(WINCH, -42, z), 5.0, dark)
		b.pole(Vector3(WINCH + 18, 0, z), Vector3(WINCH, -42, z), 5.0, dark)
	b.pole(Vector3(WINCH, -42, -28), Vector3(WINCH, -42, 28), 6.0, Color(0.3, 0.3, 0.34))
	b.pole(Vector3(WINCH, -42, -18), Vector3(WINCH, -42, 18), 16.0, Color(0.7, 0.58, 0.4))
	var a := _drop * 0.05 - 0.8
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(WINCH, -42, s * 29), Vector3(WINCH + cos(a) * 32.0, -42 + sin(a) * 32.0, s * 29), 4.0, Color(0.85, 0.34, 0.22))
	b.pole(Vector3(WINCH + 8, -54, 0), Vector3(0, top + 4, 0), 1.6, Color(0.7, 0.64, 0.5))
	# Kette und Kiste.
	var y := -_low() - SIZE.y + _drop
	var chain := Color(0.5, 0.5, 0.55)
	b.pole(Vector3(0, top + 6, 0), Vector3(0, y - 24, 0), 2.6, chain)
	var h := SIZE.x * 0.5
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			b.pole(Vector3(0, y - 24, 0), Vector3(s * h * 0.8, y, q * h * 0.8), 2.0, chain)
	var box := Color(0.62, 0.42, 0.24)
	b.block(Rect2(-h, y, SIZE.x, SIZE.y), -h, h, box.lightened(0.05), box)
	for e: Rect2 in [Rect2(-h - 3, y - 2, SIZE.x + 6, 11), Rect2(-h - 3, y + SIZE.y - 9, SIZE.x + 6, 10)]:
		b.block(e, -h - 3.0, h + 3.0, box.lightened(0.25), box.lightened(0.16))
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			b.block(Rect2(s * h - 6, y, 12, SIZE.y), q * h - 6.0, q * h + 6.0, box.lightened(0.16))
	# Wo sie landet.
	if _drop < _low():
		b.block(Rect2(-h, -3, SIZE.x, 2), -h, h, Color(0, 0, 0, 0.34))
	if _dust < 0.6:
		var k := _dust / 0.6
		for i in 12:
			var t := TAU * i / 12.0
			var r := 60.0 + k * (70.0 + (i % 3) * 26.0)
			b.ball(Vector3(cos(t) * r, -10 - (i % 3) * 10 * k, sin(t) * r), Vector3.ONE * (17 + 12 * k), Color(0.75, 0.7, 0.62, 0.5 * (1.0 - k)))
