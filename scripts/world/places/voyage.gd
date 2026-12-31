extends "res://scripts/world/places/place.gd"
## Die Reise: solange die Schiffe fahren, zieht der Himmel vorbei, und hin und
## wieder schlägt ein Splitter des Risses ein, wo ein Ring aus Licht ihn
## ankündigt. Er trifft Freund und Feind.

const SPEED := 1500.0
const EVERY := 4.6
const WARN := 1.3
const R := 100.0

var _hole := Vector3.ZERO
var _k := -1.0
var _wait := 5.0
var _art: Paint
var _wind: Paint


func _build() -> void:
	_art = _layer(_paint)
	_wind = _layer(_paint_wind)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake(float(place.r) * 50.0 + 1000.0):
		return
	_t += delta
	_wind.redraw()
	var p := _me(float(place.r) * 50.0, 4000.0)
	if _k < 0.0:
		_wait -= delta
		if _wait <= 0.0 and p and _fight() and p.is_on_floor():
			_k = 0.0
			_wait = EVERY
			_hole = _local(p.spot() + Vector3(p.velocity.x * p.lane.x, 0, p.velocity.x * p.lane.y) * 0.35)
			Sfx.play("warning", 1.2)
		return
	var before := _k
	_k += delta
	_art.redraw()
	if before < WARN and _k >= WARN:
		var here := _world(_hole)
		Sfx.play("explosion", 1.1)
		GameFeel.shake(5.0)
		if View.on:
			View.place.ruins.strike(MapGen.to_m(here), 2.0, 2.0)
		if p and _off(p, here) < R and absf(p.global_position.y - here.y) < 120.0:
			_bite(p, 0.05, _toward(p, here) * 260.0, 300.0)
		for e in _foes():
			if _off(e, here) < R + 20.0 and absf(e.global_position.y - here.y) < 160.0:
				_hit_foe(e, 0.3, _toward(e, here) * 260.0, 280.0)
	elif _k > WARN + 0.5:
		_k = -1.0


## Wolkenfetzen und Splitter, die an den Schiffen vorbeifliegen.
func _paint_wind(b: MeshBrush) -> void:
	var c := _local(View.cam.spot())
	for i in 70:
		var f := 0.7 + 0.6 * _dice(i * 0.377)
		var x := c.x + 4000.0 - fposmod(_t * SPEED * f + i * 331.0, 8000.0)
		var a := i * 2.4
		var r := 1100.0 + 1900.0 * _dice(i * 2.3)
		var q := Vector3(x, c.y + sin(a) * r * 0.7, cos(a) * r)
		if i % 5 == 0:
			b.ball(q, Vector3.ONE * (30.0 + 50.0 * _dice(i * 5.1)), Color(0.36, 0.24, 0.5).lightened(0.1 * (i % 3)))
		else:
			b.pole(q, q + Vector3(420.0 * f, 0, 0), 4.0, Color(0.85, 0.8, 1.0, 0.35))


func _paint(b: MeshBrush) -> void:
	if _k < 0.0:
		return
	if _k < WARN:
		var k := _k / WARN
		var r := R * (1.6 - 0.6 * k)
		b.lathe(_hole, [[r - 4.0, -3], [r, -8], [r + 4.0, -3]], Color(0.85, 0.6, 1.0, 0.3 + 0.6 * k))
		b.lathe(_hole, [[2, -3], [R, -2]], Color(0.85, 0.6, 1.0, 0.1 + 0.3 * k))
		if k > 0.7:
			var q := _hole + Vector3(620, -700, 160) * (1.0 - (k - 0.7) / 0.3)
			b.pole(q, q + Vector3(150, -170, 40), 14.0, Color(0.8, 0.5, 1.0, 0.5))
			b.ball(q, Vector3(26, 30, 24), Color(0.95, 0.85, 1.0))
		return
	var a := 1.0 - (_k - WARN) / 0.5
	for i in 14:
		var t := TAU * i / 14.0
		var dir := Vector3(cos(t) * 0.8, -0.35 - 0.6 * _dice(i * 3.1), sin(t) * 0.8)
		b.pole(_hole + dir * 30.0 * (2.0 - a), _hole + dir * R * (1.7 - a * 0.7), 5.0, Color(0.92, 0.75, 1.0, a * 0.89))
