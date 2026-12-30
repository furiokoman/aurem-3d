extends "res://scripts/world/places/place.gd"
## Nebelhafen: a wave fought on a ship in a storm. The picture rolls with the
## sea, and breakers sweep the deck from one side to the other. Whoever is up
## on the decks or the masts stays dry; enemies are swept along as well.

const CYCLE := 11.0
const WARN := 1.6
const SWEEP := 1.7
const HEIGHT := 104.0
const DAMAGE := 0.04
const ROLL := 0.022          # radians

var _front := INF            # x of the breaker, INF = none
var _dir := 1.0
var _warned := false
var _hit := {}
var _round := -1
var _roll := 0.0
var _flash := 0.0
var _next_flash := 3.0
var _sea: Node2D
var _rain: Node2D
var _on_board := false


func _build() -> void:
	_layer(-2, _paint_rig)
	_layer(-1, _paint_hull, "wide")
	_sea = _layer(5, _paint_sea)
	_rain = _layer(31, _paint_rain)


func _exit_tree() -> void:
	_set_roll(0.0)


func _set_roll(a: float) -> void:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam:
		cam.ignore_rotation = false
		cam.rotation = a


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		_sea.visible = false
		_rain.visible = false
		return
	_sea.visible = true
	_t += delta
	MapClock.tick(delta)
	var p := _me(60.0)
	_on_board = p != null
	_rain.visible = _on_board
	# The options' "Bildschirmwackeln" also calms the sea.
	var want := sin(MapClock.now() * 0.9) * ROLL * clampf(Settings.shake, 0.0, 1.0) if _on_board else 0.0
	_roll = lerpf(_roll, want, 1.0 - exp(-3.0 * delta))
	_set_roll(_roll)
	_breaker(p)
	_flash = maxf(0.0, _flash - delta * 2.4)
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(4.0, 9.0)
		if _on_board:
			_flash = 1.0
			Sfx.play("explosion", 0.45)
	_sea.redraw()
	_rain.redraw()


## Timing from MapClock, so every player sees the same breaker.
func _breaker(p: Node2D) -> void:
	var now := MapClock.now()
	var n := int(now / CYCLE)
	var k := fmod(now, CYCLE) - (CYCLE - SWEEP)
	_dir = 1.0 if n % 2 == 0 else -1.0
	if k < -WARN:
		_front = INF
		_warned = false
		return
	if k < 0.0:
		_front = INF
		if not _warned and _on_board:
			_warned = true
			Sfx.play("warning", 1.2)
		return
	if n != _round:
		_round = n
		_hit.clear()
		if _on_board:
			Sfx.play("wave", 0.5)
			GameFeel.shake(4.0)
	var way := k / SWEEP
	_front = lerpf(x0 - 80.0, x1 + 80.0, way) if _dir > 0.0 else lerpf(x1 + 80.0, x0 - 80.0, way)
	var low := y - HEIGHT * 0.75
	if p and not _hit.has(p) and absf(p.global_position.x - _front) < 55.0 and p.global_position.y > low:
		_hit[p] = true
		if not p.invulnerable:
			_sting(p, DAMAGE)
			p.throw_way(Vector2(_dir * 420.0, -330.0))
			p.env_push = _dir * 300.0
			p.env_push_t = 0.45
			Sfx.play("hurt")
	for e in get_tree().get_nodes_in_group("enemies"):
		if _hit.has(e) or not e.has_method("shove") or e.ai == e.AI.DEAD:
			continue
		if absf(e.global_position.x - _front) < 55.0 and e.global_position.y > low:
			_hit[e] = true
			MapObject.hurt(e, 0.1, Vector2(_dir * 520.0, -300.0))


func _paint_rig(b: MeshBrush) -> void:
	var wood := Color(0.36, 0.25, 0.18)
	var sail := Color(0.66, 0.73, 0.76)
	var w := Deep.HALF + 14.0
	# Bugspriet, Heck mit Laterne.
	b.pole(Vector3(x1 - 60, y - 20, 0), Vector3(x1 + 210, y - 190, 0), 11.0, wood)
	b.pole(Vector3(x0 + 10, y - 20, 0), Vector3(x0 - 34, y - 220, 0), 7.0, wood)
	b.block(Rect2(x0 - 48, y - 256, 28, 36), -14.0, 14.0, Color(1.0, 0.86, 0.5))
	b.glow(Vector2(x0 - 34, y - 238), 130, 130, Color(1.0, 0.75, 0.35, 0.45))
	var i := 0
	for x: float in [x0 + 485.0, x0 + 700.0, x0 + 925.0]:
		var h := 690.0 if i != 1 else 830.0
		_mast(b, x, h, wood, sail.darkened(0.08 * (i % 2)))
		b.quad(Vector3(x, y - h - 4, 0), Vector3(x + 60, y - h + 6, 10), Vector3(x + 56, y - h + 18, 8), Vector3(x, y - h + 24, 0), Color(0.75, 0.2, 0.2))
		i += 1
	# Kajüten unter den erhöhten Decks: links und rechts, der Gang bleibt frei.
	for a: float in [x0 + 20.0, x0 + 1050.0]:
		for s: float in [-1.0, 1.0]:
			var z := s * (Deep.PLANK + 4.0)
			var z2 := s * (w - 6.0)
			b.block(Rect2(a + 8, y - 112, 314, 112), minf(z, z2), maxf(z, z2), Color(0.44, 0.3, 0.2), Color(0.38, 0.25, 0.17))
			for n in 6:
				b.block(Rect2(a + 20 + n * 56, y - 112, 6, 112), minf(z - s * 4.0, z), maxf(z - s * 4.0, z), Color(0.2, 0.13, 0.1))
			for n in 3:
				var at := Vector3(a + 78 + n * 96, y - 62, z - s * 4.0)
				b.ball(at, Vector3(17, 17, 5), Color(0.66, 0.47, 0.25))
				b.ball(at - Vector3(0, 0, s * 3.0), Vector3(12, 12, 4), Color(1.0, 0.84, 0.5))
				b.glow_at(at - Vector3(0, 0, s * 12.0), 56, Color(1.0, 0.7, 0.3, 0.35))
	for s: float in [-1.0, 1.0]:
		var z := s * (w - 4.0)
		for n in 12:
			var px := lerpf(x0 + 6.0, x1 - 6.0, n / 11.0)
			b.pole(Vector3(px, y, z), Vector3(px, y - 46, z), 5.0, wood)
		b.pole(Vector3(x0, y - 46, z), Vector3(x1, y - 46, z), 6.0, wood.lightened(0.25))


func _paint_hull(b: MeshBrush) -> void:
	var wood := Color(0.36, 0.23, 0.15)
	b.draw_polygon(PackedVector2Array([Vector2(x0 - 40, y - 6), Vector2(x1 + 70, y - 6), Vector2(x1 - 30, y + 330), Vector2(x0 + 50, y + 330)]),
		PackedColorArray([wood, wood, wood.darkened(0.6), wood.darkened(0.6)]))
	for n in 5:
		b.draw_line(Vector2(x0 - 30 + n * 6, y + 34 + n * 24), Vector2(x1 + 58 - n * 8, y + 34 + n * 24), wood.darkened(0.4), 3.0)
	b.draw_line(Vector2(x0 - 34, y + 30), Vector2(x1 + 60, y + 30), Color(0.72, 0.55, 0.26), 6.0)
	var x := x0
	while x < x1:
		b.grad(Rect2(x, y, 62, 15), wood.lightened(0.24), wood.lightened(0.05))
		x += 64.0
	b.draw_rect(Rect2(x0 - 44, y - 4, x1 - x0 + 116, 5), wood.lightened(0.42))
	for n in 11:
		var at := Vector2(x0 + 90 + n * 122, y + 66)
		b.draw_rect(Rect2(at - Vector2(14, 12), Vector2(28, 24)), Color(0.1, 0.07, 0.06))
		b.draw_circle(at, 8, Color(0.3, 0.3, 0.33))


func _paint_sea(b: MeshBrush) -> void:
	# Hohe See zu beiden Seiten: Wellenkämme, die am Rumpf entlangrollen.
	var c := Color(0.12, 0.34, 0.44)
	for i in 30:
		var s := 1.0 if i % 2 == 0 else -1.0
		var x := x0 - 260.0 + fposmod(i * 131.0 + _t * 60.0, x1 - x0 + 520.0)
		var z := s * (Deep.HALF + 120.0 + 430.0 * _dice(i * 1.9))
		var k := 0.5 + 0.5 * sin(_t * 1.6 + i * 2.3)
		b.ball(Vector3(x, y + 118.0, z), Vector3(130, 18.0 + 52.0 * k, 58), c.lightened(0.05 * (i % 3)))
		b.ball(Vector3(x + 10.0, y + 104.0 - 48.0 * k, z), Vector3(74, 9, 20), Color(0.86, 0.97, 1.0, 0.85 * k))
	var w := Deep.HALF + 24.0
	var k := fmod(MapClock.now(), CYCLE) - (CYCLE - SWEEP)
	if k > -WARN and k < 0.0:
		# Gischt dort, wo er kommt.
		var side := x0 if _dir > 0.0 else x1
		var g := 1.0 + k / WARN
		for i in 26:
			b.ball(Vector3(side + sin(i * 2.4) * 60.0, y + 20.0 - g * (40.0 + (i % 5) * 34.0), -w + 2.0 * w * i / 25.0), Vector3.ONE * (7.0 + (i % 3) * 5.0), Color(0.85, 0.96, 1.0, 0.75 * g))
	if is_finite(_front):
		# Der Brecher, so breit wie das Schiff.
		const N := 9
		var shape := [Vector2(-330, 0), Vector2(-210, -46), Vector2(-90, -88), Vector2(-10, -HEIGHT - 14), Vector2(42, -HEIGHT + 2), Vector2(58, -HEIGHT + 30), Vector2(26, -HEIGHT + 34), Vector2(14, -40), Vector2(34, 0)]
		var deep := Color(0.16, 0.45, 0.56, 0.88)
		for i in shape.size() - 1:
			var p: Vector2 = shape[i]
			var q: Vector2 = shape[i + 1]
			var col := deep.lightened(0.12 * (i % 2)) if i < 3 else Color(0.8, 0.95, 1.0, 0.88)
			var at := func(v: Vector2, z: float) -> Vector3:
				return Vector3(_front + _dir * v.x, y + v.y * (0.9 + 0.1 * sin(z * 0.03 + _t * 9.0)), z)
			for n in N:
				var z0 := -w + 2.0 * w * n / N
				var z1 := -w + 2.0 * w * (n + 1) / N
				b.tri(at.call(p, z0), at.call(q, z0), at.call(q, z1), col, col)
				b.tri(at.call(p, z0), at.call(q, z1), at.call(p, z1), col, col)
		for i in 34:
			b.ball(Vector3(_front + _dir * (30.0 + 18.0 * sin(i * 3.1 + _t * 20.0) - (i % 7) * 9.0), y - HEIGHT + 20.0 - absf(sin(i * 1.7 + _t * 15.0)) * 40.0, -w + 2.0 * w * i / 33.0), Vector3.ONE * (7.0 + (i % 3) * 4.0), Color(0.93, 0.99, 1.0, 0.8))


func _paint_rain(b: MeshBrush) -> void:
	var mid := View.cam._focus / Sketch.S
	for i in 130:
		var sp := 1300.0 + (i % 5) * 160.0
		var at := Vector3(mid.x - 800.0 + fposmod(i * 191.0 - _t * 420.0, 1600.0), -mid.y - 560.0 + fposmod(i * 137.0 + _t * sp, 900.0), mid.z + (_dice(i * 1.37) - 0.5) * 1300.0)
		b.pole(at, at + Vector3(-14, 46, 0), 1.2, Color(0.78, 0.88, 0.96, 0.4))
	View.veil(self, Color(0.8, 0.9, 1.0, 0.24 * _flash * _flash if not Settings.reduce_flashes else 0.0))
