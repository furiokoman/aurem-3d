extends "res://scripts/world/places/place.gd"
## The journey: while the ships sail (until every crew is beaten) the backdrop
## rushes past (MapGen.drift), and now and then a splinter of the rift hits
## the deck where a ring of light announces it. Friend and foe get hurt.

const SPEED := 620.0
const EVERY := 4.6
const WARN := 1.3
const R := 86.0

var _v := 0.0
var _hit := Vector2.ZERO
var _at := -1.0
var _z := 0.0
var _wait := 5.0
var _art: Node2D
var _wind: Node2D


func _build() -> void:
	_art = _layer(5, _paint)
	_wind = _layer(-6, _paint_wind)
	MapGen.drift = 0.0


func _exit_tree() -> void:
	MapGen.drift = 0.0


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	var p := _me()
	var sails: bool = MapGen.won_of(int(place.after), int(place.until)) < int(place.until) - int(place.after) and p != null
	_v = move_toward(_v, SPEED if sails else 0.0, 200.0 * delta)
	MapGen.drift += _v * delta
	_wind.redraw()
	if _at < 0.0:
		_wait -= delta
		if _wait <= 0.0 and p and _fight() and p.is_on_floor():
			_at = 0.0
			_wait = EVERY
			_hit = p.global_position + Vector2(p.velocity.x * 0.35, 0.0)
			_z = clampf(p.depth + p.velocity.x * p.lane.y * 0.35, -Deep.HALF + 20.0, Deep.HALF - 20.0)
			Sfx.play("warning", 1.2)
		return
	var before := _at
	_at += delta
	_art.redraw()
	if before < WARN and _at >= WARN:
		Sfx.play("explosion", 1.1)
		GameFeel.shake(5.0)
		if p and Vector2(p.global_position.distance_to(_hit), _off(p, _z)).length() < R and not p.invulnerable:
			_sting(p, 0.05)
			p.throw_way(Vector2(signf(p.global_position.x - _hit.x) * 260.0, -300.0), clampf(p.depth - _z, -1.0, 1.0) * 120.0)
			Sfx.play("hurt")
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and Vector2(e.global_position.distance_to(_hit), _off(e, _z)).length() < R + 20.0:
				MapObject.hurt(e, 0.3, Vector2(signf(e.global_position.x - _hit.x) * 260.0, -280.0))
	elif _at > WARN + 0.5:
		_at = -1.0


## Shreds of cloud and splinters that fly past far behind the ships.
func _paint_wind(b: MeshBrush) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or _v < 10.0:
		return
	var c := cam.get_screen_center_position()
	var k := _v / SPEED
	for i in 60:
		var f := 1.2 + 0.9 * fposmod(i * 0.377, 1.0)
		var px := c.x + 2400.0 - fposmod(MapGen.drift * f + i * 331.0, 4000.0)
		var py := c.y - 700.0 + fposmod(i * 197.0, 1400.0)
		var pz := (1.0 if i % 2 == 0 else -1.0) * (Deep.HALF + 160.0 + 900.0 * _dice(i * 2.3))
		if i % 4 == 0:
			var r := 24.0 + 30.0 * _dice(i * 5.1)
			b.ball(Vector3(px, py, pz), Vector3(r, r * 0.7, r), Color(0.36, 0.24, 0.5).lightened(0.1 * (i % 3)))
		else:
			b.pole(Vector3(px, py, pz), Vector3(px + 200.0 * f * k, py, pz), 2.5, Color(0.8, 0.7, 1.0, 0.4 * k))


func _paint(b: MeshBrush) -> void:
	if _at < 0.0:
		return
	var foot := Vector3(_hit.x, _hit.y, _z)
	if _at < WARN:
		var k := _at / WARN
		var r := R * (1.6 - 0.6 * k)
		b.lathe(foot, [[r - 4.0, -3], [r, -8], [r + 4.0, -3]], Color(0.85, 0.6, 1.0, 0.3 + 0.6 * k))
		b.lathe(foot, [[2, -3], [R, -2]], Color(0.85, 0.6, 1.0, 0.1 + 0.3 * k))
		if k > 0.7:
			var u := (k - 0.7) / 0.3
			var at := foot + Vector3(620, -700, 160) * (1.0 - u)
			b.pole(at, at + Vector3(150, -170, 40), 14.0, Color(0.8, 0.5, 1.0, 0.5))
			b.ball(at, Vector3(26, 30, 24), Color(0.95, 0.85, 1.0))
		return
	var a := 1.0 - (_at - WARN) / 0.5
	for i in 14:
		var t := TAU * i / 14.0
		var dir := Vector3(cos(t) * 0.8, -0.35 - 0.6 * _dice(i * 3.1), sin(t) * 0.8)
		b.pole(foot + dir * 30.0 * (2.0 - a), foot + dir * R * (1.7 - a * 0.7), 5.0, Color(0.92, 0.75, 1.0, a * 0.89))
