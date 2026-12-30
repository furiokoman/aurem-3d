extends "res://scripts/world/places/place.gd"
## Ascheheim: the bell tower burns. One climbs it from the inside while the
## fire rises from below, and when one leaps out at the top the bell breaks
## loose and crashes down behind. The fire hurts but never kills and never
## takes the stairs away, so nobody can get stuck.

const SPEED := 74.0          # of the rising fire, px per second
const BURN := 0.025          # share of life per half second
const WAIT := 5.0            # burns at the top this long, then sinks

var _h := 0.0
var _fire := 0.0
var _state := 0              # 0 embers, 1 rising, 2 full, 3 sinking
var _hold := 0.0
var _tick := 0.0
var _bell := -1.0            # seconds since it fell, -1 = hangs
var _flames: Node2D
var _bell_art: Node2D


func _build() -> void:
	_h = place.h
	_layer(-2, _paint_inside, "walls")
	_bell_art = _layer(-1, _paint_bell)
	_layer(2, _paint_walls, "wide")
	_flames = _layer(4, _paint_fire)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	var p := _me()
	match _state:
		0:
			if p and p.global_position.y < y - 90.0 and p.global_position.y > y - _h * 0.6:
				_state = 1
				Sfx.play("warning", 0.8)
				GameFeel.shake(5.0)
		1:
			_fire = minf(_fire + SPEED * delta, _h - 60.0)
			if _fire >= _h - 61.0:
				_state = 2
				_hold = WAIT
		2:
			_hold -= delta
			if _hold <= 0.0 and p == null:
				_state = 3
		3:
			_fire = maxf(0.0, _fire - 260.0 * delta)
			if _fire <= 0.0:
				_state = 0
	if _bell >= 0.0:
		var before := _bell
		_bell += delta
		if before < 0.75 and _bell >= 0.75:
			Sfx.play("explosion", 0.7)
			Sfx.play("bell", 0.6)
			GameFeel.shake(12.0)
		if _bell < 1.2:
			_bell_art.redraw()
	elif _state in [1, 2]:
		# Out over the wall at the top: that was the last beam's cue.
		var q := _me(200.0)
		if q and q.global_position.x > x1 - 34.0:
			_bell = 0.0
			_state = 1 if _state == 1 else 2
			Sfx.play("bell", 0.8)
			GameFeel.shake(6.0)
	_tick += delta
	if _tick >= 0.5:
		_tick = 0.0
		if p and _fire > 30.0 and p.global_position.y > y - _fire + 24.0 and p.global_position.x < x1 - 30.0:
			_sting(p, BURN)
			GameFeel.spark_at(p, p.global_position + Vector2(0, -40), 0.0, Color(1.0, 0.5, 0.15), 1.0)
			Sfx.play("hurt", 1.3)
	_flames.redraw()


func _paint_inside(b: MeshBrush) -> void:
	var top := y - _h - 90.0
	b.grad(Rect2(x0, top, x1 - x0, _h + 90.0), Color(0.12, 0.06, 0.07), Color(0.3, 0.12, 0.07))
	var beam := Color(0.09, 0.05, 0.05)
	for i in 4:
		b.draw_rect(Rect2(x0 + 60.0 + i * 170.0, top, 12, _h + 90.0), beam)
	var yy := y - 124.0
	while yy > top + 40.0:
		b.draw_rect(Rect2(x0, yy + 34.0, x1 - x0, 9), beam)
		b.draw_line(Vector2(x0 + 66, yy + 38), Vector2(x0 + 236, yy - 86), beam, 7.0)
		b.draw_line(Vector2(x1 - 66, yy + 38), Vector2(x1 - 236, yy - 86), beam, 7.0)
		yy -= 124.0
	# Windows with the red sky behind them.
	for i in 5:
		var at := Vector2(x0 + (170.0 if i % 2 == 0 else 420.0), y - 150.0 - i * 124.0)
		b.glow(at + Vector2(28, 20), 90, 70, Color(1.0, 0.4, 0.15, 0.4))
		b.grad(Rect2(at, Vector2(56, 46)), Color(0.75, 0.25, 0.22), Color(1.0, 0.5, 0.25))
		b.draw_rect(Rect2(at + Vector2(26, 0), Vector2(4, 46)), beam)
	var belfry := y - _h
	for x: float in [x0 + 210.0, x1 - 220.0]:
		b.draw_rect(Rect2(x, belfry - 236.0, 14, 236.0), Color(0.24, 0.12, 0.1))


## Die Mauern vorn und hinten, quer über dem Weg, und das Dach.
func _paint_walls(b: MeshBrush) -> void:
	var w := Deep.HALF + 60.0
	var c := Color(0.42, 0.28, 0.25)
	for r: Rect2 in [Rect2(x0, y - _h - 90.0, 40, _h - 60.0), Rect2(x1 - 40, y - _h, 40, _h)]:
		b.block(r, -w, w, c.lightened(0.1), c)
		var yy := r.end.y - 14.0
		while yy > r.position.y + 10.0:
			b.block(Rect2(r.position.x - 4, yy, 48, 10), -w - 4.0, w + 4.0, c.darkened(0.5), c.darkened(0.5))
			yy -= 124.0
		for z: float in [-w + 12.0, -w * 0.33, w * 0.33, w - 12.0]:
			b.block(Rect2(r.position.x - 6, r.position.y, 52, r.size.y), z - 9.0, z + 9.0, c.darkened(0.4), c.darkened(0.45))
	# Türrahmen, Sims an der hinteren Mauer.
	b.block(Rect2(x0 - 10, y - 164, 60, 16), -w - 8.0, w + 8.0, Color(0.6, 0.25, 0.18), Color(0.5, 0.2, 0.15))
	b.block(Rect2(x1 - 46, y - _h - 3, 54, 8), -w, w, Color(0.6, 0.4, 0.33), Color(0.5, 0.33, 0.28))
	# Der Glockenstuhl: offen nach allen Seiten, darüber zwei Dächer.
	var top := y - _h - 236.0
	for x: float in [x0 + 20.0, x1 - 20.0]:
		for z: float in [-w + 14.0, w - 14.0]:
			b.pole(Vector3(x, y - _h, z), Vector3(x, top, z), 11.0, Color(0.5, 0.2, 0.15))
	b.block(Rect2(x0 - 10, top - 4, x1 - x0 + 20, 14), -w - 10.0, w + 10.0, Color(0.36, 0.18, 0.14), Color(0.3, 0.15, 0.12))
	var tile := Color(0.2, 0.19, 0.28)
	for i in 6:
		var k := i / 6.0
		var sx := (x1 - x0) * 0.5 + 95.0 - 290.0 * pow(k, 0.7)
		var sz := w + 95.0 - 250.0 * pow(k, 0.7)
		b.block(Rect2((x0 + x1) * 0.5 - sx, top - 24.0 - i * 26.0, sx * 2.0, 27.0), -sz, sz, tile.lightened(0.08), tile)
	b.pole(Vector3((x0 + x1) * 0.5, top - 170.0, 0), Vector3((x0 + x1) * 0.5, top - 250.0, 0), 7.0, Color(0.6, 0.44, 0.24))


func _paint_bell(b: MeshBrush) -> void:
	var at := Vector2(x0 + 300.0, y - _h - 205.0)
	var turn := 0.0
	if _bell >= 0.0:
		var k := minf(_bell / 0.75, 1.0)
		at.y = lerpf(at.y, y - 128.0, k * k)
		turn = k * 0.25
	else:
		b.pole(Vector3(at.x, at.y - 26.0, 0), Vector3(at.x, at.y + 6.0, 0), 7.0, Color(0.16, 0.1, 0.1))
	b.draw_set_transform(at, turn, Vector2(1.5, 1.5))
	b.lathe(Vector3.ZERO, [[6, 0], [17, 4], [24, 14], [28, 34], [31, 58], [38, 76], [43, 86], [38, 86]], Color(0.86, 0.6, 0.28), Color(0.55, 0.36, 0.16))
	b.lathe(Vector3.ZERO, [[31.5, 52], [33, 54], [31.8, 57]], Color(0.4, 0.26, 0.12))
	b.draw_set_transform(Vector2.ZERO)


func _paint_fire(b: MeshBrush) -> void:
	var calm := 0.6 if Settings.reduce_flashes else 1.0
	var a := x0 + 40.0
	var w := x1 - x0 - 80.0
	var half := Deep.HALF + 20.0
	if _fire <= 0.0:
		# Glut am Boden: eine Warnung.
		for i in 26:
			_flame(b, Vector2(a + 20 + _dice(i * 3.1) * (w - 40.0), y), 11, 24 + 12 * sin(_t * 7.0 + i * 2.0), Color(1.0, 0.45, 0.12, 0.8 * calm), 4 * sin(_t * 5.0 + i), (_dice(i * 7.7) - 0.5) * 2.0 * half)
		return
	var top := y - _fire
	b.block(Rect2(a, top, w, _fire), -half, half, Color(1.0, 0.42, 0.1, 0.4 * calm), Color(0.9, 0.22, 0.05, 0.62))
	for z: float in [-150.0, 150.0]:
		b.glow_at(Vector3(a + w * 0.5, top, z), w * 0.55, Color(1.0, 0.5, 0.15, 0.3 * calm))
	for i in 60:
		var ph := i * 1.7
		var h := (86.0 - (i % 3) * 18.0) * (0.75 + 0.35 * sin(_t * (6.0 + i % 3) + ph))
		var c: Color = [Color(0.95, 0.28, 0.06, 0.85), Color(1.0, 0.55, 0.12, 0.85), Color(1.0, 0.88, 0.45, 0.8)][i % 3]
		_flame(b, Vector2(a + (_dice(i * 1.31) * 0.94 + 0.03) * w, top + 10.0), 30.0 - (i % 3) * 7.0, h, c, 9.0 * sin(_t * 4.0 + ph), (_dice(i * 5.17) - 0.5) * 2.0 * half)
	for i in 22:
		var k := fposmod(_t * (0.5 + 0.03 * i) + i * 0.37, 1.0)
		b.ball(Vector3(a + fposmod(i * 83.0 + sin(_t * 2.0 + i) * 20.0, w), top - k * 330.0, (_dice(i * 2.9) - 0.5) * 2.0 * half), Vector3.ONE * 2.5, Color(1.0, 0.7, 0.3, 0.89 * (1.0 - k)))
