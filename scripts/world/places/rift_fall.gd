extends "res://scripts/world/places/place.gd"
## Himmelsriss: the ground is gone. One falls for seconds through the rift,
## steers around the debris along a trail of light, and is thrown out on the
## other side. The rocks only cost a little life, the fall itself nothing.

const FALL_SPEED := 660.0
const BUMP := 0.03
const LIGHT := Color(0.75, 0.9, 1.0)

var _depth := 0.0
var _taken := {}
var _bump_t := 0.0
var _inside := false
var _things: Node2D


func _build() -> void:
	_depth = place.depth
	_layer(0, _paint_shaft, "walls")
	_things = _layer(3, _paint_things)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	_bump_t = maxf(0.0, _bump_t - delta)
	_things.redraw()
	var p := _me()
	if p == null or p.global_position.y < y + 30.0:
		_inside = false
		return
	if not _inside:
		_inside = true
		_taken.clear()
		Sfx.play("dash", 0.5)
	p.velocity.y = minf(p.velocity.y, FALL_SPEED)
	var c: Vector2 = p.global_position + Vector2(0, -42)
	for r: Vector3 in place.rocks:
		var d := c - Vector2(r.x, r.y)
		if _bump_t <= 0.0 and Vector2(d.length(), _off(p, _rock_z(r))).length() < r.z + 24.0:
			_bump_t = 0.45
			p.velocity = Vector2(signf(d.x if d.x != 0.0 else 1.0) * 460.0, -120.0)
			_sting(p, BUMP)
			Sfx.play("hurt", 1.1)
			GameFeel.shake(5.0)
			GameFeel.spark_at(p, c, 0.0, Color(0.75, 0.5, 1.0), 1.4)
	var motes: Array = place.motes
	for i in motes.size():
		if not _taken.has(i) and c.distance_to(motes[i]) < 62.0 and _off(p, 0.0) < 130.0:
			_taken[i] = true
			p.add_energy(4.0)
			p.heal(p.stats.max_hp * 0.01)
			Sfx.play("orb", 1.0 + 0.03 * _taken.size())
	if p.global_position.y > y + _depth:
		_out(p)


## Die Brocken verteilen sich quer über den Schacht.
func _rock_z(r: Vector3) -> float:
	return 0.0 if Deep.flat else (_dice(r.x * 0.37 + r.y) - 0.5) * 2.0 * (Deep.HALF - r.z)


func _out(p: Node2D) -> void:
	_inside = false
	p.global_position = Vector2(x1 + 80.0, y - 40.0)
	p.throw_way(Vector2(240.0, -640.0))
	Sfx.play("aura", 1.3)
	GameFeel.shake(6.0)
	GameFeel.spark_at(p, p.global_position, 1.0, Color(0.8, 0.5, 1.0), 2.4)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("snap"):
		cam.snap()
	if _taken.size() == (place.motes as Array).size():
		GameFeel.text_popup(p.global_position + Vector2(0, -90), "Perfekter Fall!", LIGHT)
		var main := get_tree().current_scene
		if main and main.has_method("_on_xp_collected"):
			main._on_xp_collected(int(round(8.0 * GameState.enemy_mult())))


func _paint_shaft(b: MeshBrush) -> void:
	var low := y + _depth + 900.0
	var dark := Color(0.06, 0.02, 0.13)
	b.grad(Rect2(x0, y + 60, x1 - x0, 500), Color(dark, 0.0), dark)
	b.grad(Rect2(x0, y + 560, x1 - x0, low - y - 560), dark, Color(0.26, 0.1, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0)
	for i in 90:
		var at := Vector2(rng.randf_range(x0, x1), y + rng.randf_range(400, _depth + 500))
		b.draw_rect(Rect2(at, Vector2(3, 3)), Color(0.8, 0.7, 1.0, rng.randf_range(0.2, 0.7)))
	# The rift itself, zigzagging down.
	var p := Vector2((x0 + x1) * 0.5, y + 300)
	var w := 2.0
	while p.y < low - 200.0:
		var q := p + Vector2(clampf(rng.randf_range(-120, 120), x0 + 160 - p.x, x1 - 160 - p.x), rng.randf_range(90, 190))
		var w2 := minf(w + 4.0, 34.0) * rng.randf_range(0.8, 1.15)
		for band: Array in [[3.4, Color(0.5, 0.2, 0.85, 0.16)], [1.9, Color(0.6, 0.28, 0.95, 0.22)], [0.6, Color(0.85, 0.65, 1.0, 0.34)]]:
			var k: float = band[0]
			b.draw_colored_polygon(PackedVector2Array([p - Vector2(w * k, 0), p + Vector2(w * k, 0), q + Vector2(w2 * k, 0), q - Vector2(w2 * k, 0)]), band[1])
		w = w2
		p = q
	# Rock on both sides, down to the end.
	var stone := ground.darkened(0.45)
	for s: float in [-1.0, 1.0]:
		var wall := x0 if s < 0.0 else x1
		b.draw_rect(Rect2(wall - (900.0 if s < 0.0 else 0.0), y + 330, 900, low - y - 330), stone.darkened(0.4))
		var yy := y + 30.0
		while yy < low:
			var h := rng.randf_range(50, 130)
			var out := rng.randf_range(4, 38)
			b.draw_colored_polygon(PackedVector2Array([Vector2(wall + s * 70, yy), Vector2(wall - s * out * 0.4, yy + 8), Vector2(wall - s * out, yy + h * 0.5), Vector2(wall + s * 70, yy + h)]), stone.lightened(rng.randf() * 0.1))
			if rng.randf() < 0.3:
				b.draw_line(Vector2(wall + s * 60, yy + 10), Vector2(wall - s * out * 0.7, yy + h * 0.5), Color(0.72, 0.4, 1.0, 0.7), 3.0)
			yy += h * 0.8
	# The way out.
	var g := Vector2((x0 + x1) * 0.5, y + _depth + 60.0)
	b.glow(g, 620, 420, Color(0.85, 0.6, 1.0, 0.9))
	b.glow(g, 380, 200, Color(1, 0.95, 1.0, 0.9))


func _paint_things(b: MeshBrush) -> void:
	var cam := get_viewport().get_camera_2d()
	var mid := cam.get_screen_center_position().y if cam else y
	for i in 7:
		# Am Rand: Pfeile aus Licht, die hinabführen.
		var k := fposmod(_t * 0.8 + i / 7.0, 1.0)
		var m := (x0 + x1) * 0.5
		var c := Color(0.8, 0.65, 1.0, 0.8 * sin(k * PI))
		for s: float in [-1.0, 1.0]:
			b.pole(Vector3(m, y + 6 + k * 260, s * 34.0), Vector3(m, y + 20 + k * 260, 0), 4.0, c)
	for r: Vector3 in place.rocks:
		if absf(r.y - mid) > 900.0:
			continue
		var at := Vector3(r.x, r.y + sin(_t + r.x) * 6.0, _rock_z(r))
		var turn := _t * (0.25 if int(r.y) % 2 == 0 else -0.25) + r.x
		b.glow_at(at, r.z * 1.7, Color(0.6, 0.3, 0.95, 0.35))
		var c := ground.lightened(0.2)
		b.ball(at, Vector3(r.z, r.z * 0.85, r.z * 0.92), c)
		for k in 4:
			var a := turn + k * 1.7
			b.ball(at + Vector3(cos(a) * r.z * 0.55, sin(a * 1.3) * r.z * 0.4, sin(a) * r.z * 0.55), Vector3.ONE * r.z * 0.52, c.darkened(0.08 * k))
			b.pole(at + Vector3(cos(a), -0.6, sin(a)) * r.z * 0.86, at + Vector3(cos(a + 0.8), 0.5, sin(a + 0.8)) * r.z * 0.9, 2.5, Color(0.8, 0.5, 1.0))
	var motes: Array = place.motes
	for i in motes.size():
		var m: Vector2 = motes[i]
		if _taken.has(i) or absf(m.y - mid) > 1100.0:
			continue
		var s := 1.0 + 0.2 * sin(_t * 5.0 + i)
		b.glow(m, 40 * s, 40 * s, Color(LIGHT, 0.6))
		b.ball(Vector3(m.x, m.y, 0), Vector3(8, 13, 8), Color(0.95, 0.99, 1.0))
	if _inside:
		for i in 46:
			var at := Vector3(x0 + fposmod(i * 131.0, x1 - x0), mid - 700.0 + fposmod(i * 71.0 - _t * 1500.0, 1400.0), (_dice(i * 1.9) - 0.5) * Deep.HALF * 2.4)
			b.pole(at, at + Vector3(0, 80, 0), 1.2, Color(0.8, 0.75, 1.0, 0.25))
