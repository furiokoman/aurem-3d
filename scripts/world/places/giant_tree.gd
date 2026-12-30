extends "res://scripts/world/places/place.gd"
## Waldtempel: a tree so big that the path leads up through its hollow
## trunk. Glowing mushrooms throw whoever lands on them up to the next branch.

const THROW := -1240.0
const GLOW := Color(0.5, 1.0, 0.75)

var _h := 0.0
var _caps: Array = []        # seconds since each mushroom was used
var _shrooms: Node2D
var _air: Node2D


func _build() -> void:
	_h = place.h
	for v in place.bounce:
		_caps.append(9.0)
	_layer(-3, _paint_crown)
	_layer(-2, _paint_inside, "walls")
	_shrooms = _layer(1, _paint_shrooms)
	_layer(2, _paint_bark, "wide")
	_air = _layer(3, _paint_air)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	var p := _me()
	for i in _caps.size():
		_caps[i] += delta
		if p == null or _caps[i] < 0.25 or p.velocity.y < 0.0:
			continue
		var at: Vector2 = place.bounce[i]
		var d: Vector2 = p.global_position - at
		if absf(d.x) < 50.0 and _off(p, 0.0) < 80.0 and d.y > -40.0 and d.y < 8.0:
			_caps[i] = 0.0
			p.throw_up(Vector2(p.velocity.x * 0.6, THROW))
			Sfx.play("jump", 0.7)
			GameFeel.hit_spark(at + Vector2(0, -34), 0.0, GLOW, 1.6)
	_shrooms.redraw()
	_air.redraw()


func _paint_crown(b: MeshBrush) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0)
	var c := (x0 + x1) * 0.5
	var top := y - _h
	var bark := RegionArt.BARK.darkened(0.12)
	# Wurzeln zu beiden Seiten, Äste, Krone.
	for i in 12:
		var s := -1.0 if i % 2 == 0 else 1.0
		var x := x0 + 30.0 + (x1 - x0 - 60.0) * _dice(i * 2.3)
		b.pole(Vector3(x, y - 190.0, s * (Deep.HALF + 50.0)), Vector3(x + rng.randf_range(-70, 70), y + 6.0, s * (Deep.HALF + rng.randf_range(170, 330))), 34.0, bark)
	for i in 10:
		var a := TAU * i / 10.0
		b.pole(Vector3(c + cos(a) * 180.0, top - 70.0, sin(a) * 180.0), Vector3(c + cos(a) * 480.0, top - 250.0, sin(a) * 460.0), 26.0, bark)
	for i in 60:
		var a := TAU * _dice(i * 1.7)
		var r := rng.randf_range(280, 620)
		var k := rng.randf_range(90, 170)
		var low := i < 40
		b.ball(Vector3(c + cos(a) * r, top - 250.0 + rng.randf_range(-190, 40), sin(a) * r), Vector3(k, k * 0.72, k), (Color(0.10, 0.28, 0.17) if low else Color(0.17, 0.42, 0.23)).lightened(rng.randf() * 0.09))


func _paint_inside(b: MeshBrush) -> void:
	var top := y - _h - 90.0
	b.grad(Rect2(x0, top, x1 - x0, _h + 90.0), Color(0.13, 0.19, 0.12), Color(0.14, 0.09, 0.07))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0) + 5
	for i in 16:
		var x := x0 + 50.0 + i * 36.0
		var p := Vector2(x, y)
		while p.y > top:
			var q := Vector2(clampf(p.x + rng.randf_range(-12, 12), x0 + 30, x1 - 30), p.y - rng.randf_range(60, 120))
			b.draw_line(p, Vector2(q.x, maxf(q.y, top)), Color(0.08, 0.05, 0.04, 0.8), rng.randf_range(3, 8))
			p = q
	for i in 26:
		var at := Vector2(x0 + (50.0 if i % 2 == 0 else x1 - x0 - 50.0) + rng.randf_range(-10, 10), y - rng.randf_range(60, _h))
		b.glow(at, 30, 26, Color(GLOW, 0.4))
		b.draw_circle(at, rng.randf_range(4, 8), GLOW)


func _paint_bark(b: MeshBrush) -> void:
	var bark := RegionArt.BARK.lightened(0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0) + 9
	for r: Rect2 in [Rect2(x0, y - _h - 90.0, 40, _h - 60.0), Rect2(x1 - 40, y - _h, 40, _h)]:
		b.grad(r, bark.lightened(0.06), bark.darkened(0.25))
		var yy := r.position.y + 6.0
		while yy < r.end.y - 30.0:
			var x := r.position.x + rng.randf_range(4, 34)
			b.draw_line(Vector2(x, yy), Vector2(x + rng.randf_range(-4, 4), yy + rng.randf_range(20, 60)), bark.darkened(0.4), 3.0)
			yy += 22.0
	b.draw_colored_polygon(PackedVector2Array([Vector2(x0 - 26, y - 140), Vector2(x0 + 20, y - 176), Vector2(x0 + 60, y - 146), Vector2(x0 + 40, y - 132)]), bark.lightened(0.1))
	b.draw_colored_polygon(PackedVector2Array([Vector2(x1 - 50, y - _h + 2), Vector2(x1 + 16, y - _h - 2), Vector2(x1 + 6, y - _h + 16), Vector2(x1 - 44, y - _h + 16)]), Color(0.3, 0.52, 0.24))


func _paint_shrooms(b: MeshBrush) -> void:
	for i in _caps.size():
		var at: Vector2 = place.bounce[i]
		var k: float = _caps[i]
		var q := 1.0 + (sin(k * 26.0) * 0.35 * maxf(0.0, 1.0 - k * 1.8) if k < 0.6 else 0.04 * sin(_t * 2.0 + i))
		var mid := Vector3(at.x, at.y, 0)
		b.glow(at + Vector2(0, -26), 92, 66, Color(GLOW, 0.36))
		b.lathe(mid, [[9, -24 * q], [10, -12 * q], [15, 0]], Color(0.9, 0.97, 0.84), Color(0.7, 0.8, 0.68))
		var w := 56.0 / q
		b.lathe(mid, [[2, -47 * q], [w * 0.5, -43 * q], [w * 0.82, -34 * q], [w, -21 * q], [w * 0.9, -17 * q]], Color(0.26, 0.74, 0.62), Color(0.16, 0.5, 0.44))
		b.lathe(mid, [[w * 1.02, -23 * q], [w * 1.03, -20 * q], [w * 0.95, -17 * q]], GLOW)
		for n in 7:
			var a := n * 0.9 + 0.4
			var r := w * (0.36 if n % 2 == 0 else 0.68)
			b.ball(mid + Vector3(cos(a) * r, (-43.0 if n % 2 == 0 else -37.0) * q, sin(a) * r), Vector3(7, 4, 7), Color(0.9, 1.0, 0.94))


func _paint_air(b: MeshBrush) -> void:
	for i in 30:
		var k := fposmod(_t * 0.05 * (1.0 + (i % 4) * 0.4) + i * 0.137, 1.0)
		var at := Vector2(x0 + 60 + fposmod(i * 97.0, x1 - x0 - 120.0) + sin(_t * 1.2 + i) * 18.0, y - k * _h)
		var a := sin(k * PI) * (0.5 + 0.5 * sin(_t * 3.0 + i))
		b.glow_at(Vector3(at.x, at.y, (_dice(i * 4.1) - 0.5) * Deep.HALF * 1.8), 13, Color(0.8, 1.0, 0.5, 0.75 * a))
	# Von oben fällt Licht herein.
	for i in 3:
		var x: float = x0 + [150.0, 330.0, 480.0][i]
		b.pole(Vector3(x, y - _h - 90.0, (i - 1) * 90.0), Vector3(x - 90.0, y - 60.0, (i - 1) * 130.0), 34.0, Color(0.85, 1.0, 0.65, 0.1))
