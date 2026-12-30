extends "res://scripts/world/places/place.gd"
## Something big digs under the floor of a cave. The sand trembles where it
## will come up; whoever stands there is thrown into the air, friend or foe. It leaves
## once the cave's group is beaten.

const CYCLE := 7.5
const WARN := 1.3
const OUT := 1.1
const DAMAGE := 0.05

var _at := 0.0
var _z := 0.0
var _round := -1
var _k := -1.0               # -1 away, 0..1 warning, 1..2 out
var _hit := {}
var _art: Node2D


func _build() -> void:
	_art = _layer(3, _paint)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	MapClock.tick(delta)
	var p := _me()
	if MapGen.won.has(int(place.after)) or p == null or absf(p.global_position.y - y) > 700.0:
		if _k >= 0.0:
			_k = -1.0
			_art.redraw()
		return
	var now := MapClock.now()
	var round_n := int(now / CYCLE)
	var t := fmod(now, CYCLE) - (CYCLE - WARN - OUT)
	if t < 0.0:
		if _k >= 0.0:
			_k = -1.0
			_art.redraw()
		return
	if round_n != _round:
		_round = round_n
		_hit.clear()
		# The same place for everyone in co-op.
		_at = lerpf(x0 + 130.0, x1 - 130.0, fposmod(sin(round_n * 12.9898 + x0) * 43758.5, 1.0))
		_z = 0.0 if Deep.flat else (_dice(round_n * 5.371 + x1) - 0.5) * 2.0 * (Deep.HALF - 90.0)
		Sfx.play("warning", 0.5)
	_t += delta
	if t < WARN:
		_k = t / WARN
	else:
		if _k < 1.0:
			Sfx.play("explosion", 0.7)
			GameFeel.shake(8.0)
		_k = 1.0 + (t - WARN) / OUT
		var box := Rect2(_at - 70.0, y - 240.0, 140.0, 246.0)
		if _k < 1.6:
			if not _hit.has(p) and box.has_point(p.global_position + Vector2(0, -20)) and _off(p, _z) < 80.0:
				_hit[p] = true
				if not p.invulnerable:
					_sting(p, DAMAGE)
					p.throw_way(Vector2(signf(p.global_position.x - _at) * 200.0, -900.0))
					Sfx.play("hurt")
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and not _hit.has(e) and box.intersects(e.hurtbox_rect()) and _off(e, _z) < 90.0:
					_hit[e] = true
					MapObject.hurt(e, 0.25, Vector2(signf(e.global_position.x - _at) * 260.0, -620.0))
	_art.redraw()


func _paint(b: MeshBrush) -> void:
	if _k < 0.0:
		return
	var sand := Color(0.92, 0.76, 0.45)
	if _k < 1.0:
		for i in 22:
			var a := i * 2.4
			var r := 74.0 * sqrt(_dice(i * 1.3))
			var h := (14.0 + 20.0 * _k) * absf(sin(_t * 21.0 + i * 1.7))
			b.ball(Vector3(_at + cos(a) * r, y - h, _z + sin(a) * r), Vector3.ONE * (4.0 + 4.0 * _k), sand)
		b.ball(Vector3(_at, y + 4, _z), Vector3(92, 26.0 * _k + 4.0, 92), sand.darkened(0.1))
		b.lathe(Vector3(_at, y, _z), [[78, -3], [80, -5], [84, -3]], Color(1.0, 0.45, 0.2))
		return
	var up := sin(clampf(_k - 1.0, 0.0, 1.0) * PI)
	var h := 260.0 * up
	var skin := Color(0.62, 0.34, 0.28)
	var on := func(k: float) -> Vector3:
		return Vector3(_at + sin(k * 2.4 + _t * 2.0) * 20.0, y - h * k, _z + cos(k * 2.0 + _t * 2.0) * 14.0)
	for i in 8:
		var k := i / 8.0
		b.ball(on.call(k), Vector3(52.0 - 10.0 * k, 34, 52.0 - 10.0 * k), skin.darkened(0.25 * (i % 2)))
	var head: Vector3 = on.call(1.0)
	b.ball(head, Vector3(44, 40, 44), skin)
	b.lathe(head, [[33, -36], [31, -34], [8, -20]], Color(0.95, 0.5, 0.45), Color(0.2, 0.04, 0.06))
	for i in 11:
		var a := TAU * i / 11.0
		b.pole(head + Vector3(cos(a) * 34.0, -30, sin(a) * 34.0), head + Vector3(cos(a) * 18.0, -60, sin(a) * 18.0), 5.0, Color(0.95, 0.9, 0.78))
	b.ball(Vector3(_at, y + 6, _z), Vector3(100, 40, 100), sand)
