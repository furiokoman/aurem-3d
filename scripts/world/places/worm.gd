extends "res://scripts/world/places/place.gd"
## Something big digs under the sand (r in m). The sand trembles where it will
## come up; whoever stands there is thrown into the air, friend or foe. Rocks
## and walls are safe. It leaves once group `after` is beaten.

const CYCLE := 6.0
const WARN := 1.3
const OUT := 1.1
const DAMAGE := 0.05

var _hole := Vector3.ZERO    # px, von hier aus
var _round := -1
var _k := -1.0               # -1 away, 0..1 warning, 1..2 out
var _hit := {}
var _art: Paint


func _build() -> void:
	_art = _layer(_paint)


func _sand(p: Node2D) -> bool:
	var l := MapGen.land_at(p.global_position.x, Deep.z(p))
	return l != null and absf(-p.global_position.y / 50.0 - l.height(p.global_position.x / 50.0, Deep.z(p) / 50.0)) < 0.7


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake(float(place.r) * 50.0 + 1200.0):
		return
	MapClock.tick(delta)
	var p := _me(float(place.r) * 50.0)
	if MapGen.won.has(int(place.after)) or p == null:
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
		if not _sand(p):
			_k = -1.0
			return
		_round = round_n
		_hit.clear()
		# Dorthin, wo einer gleich ist.
		var to: Vector3 = p.spot() + Vector3(p.velocity.x * p.lane.x, 0, p.velocity.x * p.lane.y) * 0.55
		to.y = MapGen.floor_of(to)
		_hole = _local(to)
		Sfx.play("warning", 0.5)
	_t += delta
	if t < WARN:
		_k = t / WARN
	else:
		var here := _world(_hole)
		if _k < 1.0:
			Sfx.play("explosion", 0.7)
			GameFeel.shake(8.0)
			if View.on:
				View.place.scar(MapGen.to_m(here), 2.2, Color(0.5, 0.3, 0.1))
		_k = 1.0 + (t - WARN) / OUT
		if _k < 1.6:
			if not _hit.has(p) and _off(p, here) < 95.0 and p.global_position.y > here.y - 240.0:
				_hit[p] = true
				_bite(p, DAMAGE, _toward(p, here) * 220.0, 900.0)
			for e in _foes():
				if not _hit.has(e) and _off(e, here) < 110.0 and e.global_position.y > here.y - 240.0:
					_hit[e] = true
					_hit_foe(e, 0.25, _toward(e, here) * 260.0, 620.0)
	_art.redraw()


func _paint(b: MeshBrush) -> void:
	if _k < 0.0:
		return
	var o := _hole
	var sand := Color(0.92, 0.76, 0.45)
	if _k < 1.0:
		for i in 26:
			var a := i * 2.4
			var r := 84.0 * sqrt(_dice(i * 1.3))
			var h := (14.0 + 22.0 * _k) * absf(sin(_t * 21.0 + i * 1.7))
			b.ball(o + Vector3(cos(a) * r, -h, sin(a) * r), Vector3.ONE * (4.0 + 4.0 * _k), sand)
		b.ball(o + Vector3(0, 6, 0), Vector3(104, 30.0 * _k + 4.0, 104), sand.darkened(0.1))
		b.lathe(o, [[92, -5], [95, -8], [99, -5]], Color(1.0, 0.45, 0.2))
		return
	var up := sin(clampf(_k - 1.0, 0.0, 1.0) * PI)
	var h := 330.0 * up
	var skin := Color(0.50, 0.30, 0.25)
	var on := func(k: float) -> Vector3:
		return o + Vector3(sin(k * 2.4 + _t * 2.0) * 26.0, -h * k, cos(k * 2.0 + _t * 2.0) * 18.0)
	for i in 11:
		var k := i / 11.0
		b.ball(on.call(k), Vector3(64.0 - 12.0 * k, 34, 64.0 - 12.0 * k), skin.darkened(0.22 * (i % 2)))
	var head: Vector3 = on.call(1.0)
	b.ball(head, Vector3(54, 48, 54), skin)
	b.lathe(head, [[41, -44], [38, -42], [9, -24]], Color(0.8, 0.4, 0.36), Color(0.2, 0.04, 0.06))
	for i in 13:
		var a := TAU * i / 13.0
		b.pole(head + Vector3(cos(a) * 42.0, -38, sin(a) * 42.0), head + Vector3(cos(a) * 22.0, -76, sin(a) * 22.0), 5.5, Color(0.95, 0.9, 0.78))
	b.ball(o + Vector3(0, 8, 0), Vector3(120, 46, 120), sand)
	for i in 18:
		var a := i * 2.4
		b.ball(o + Vector3(cos(a) * (90.0 + 60.0 * up), -120.0 * up * _dice(i * 1.7), sin(a) * (90.0 + 60.0 * up)), Vector3.ONE * (7.0 + 5.0 * _dice(i * 2.9)), sand.darkened(0.1 * (i % 3)))
