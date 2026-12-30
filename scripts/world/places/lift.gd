extends "res://scripts/world/places/place.gd"
## The great lift. The platform stands still, the shaft runs past it: fast
## while one fights on it, slower the closer it is to a stop. Now and
## then a beam sticks out of the wall and sweeps the platform at head height
## or at the feet; an arrow of dust shows where it will come.

const FAST := 520.0
const EVERY := 6.5
const WARN := 1.1
const DAMAGE := 0.05
const SWEEP := 0.75

var _v := 0.0
var _way := 0.0
var _deck: Rect2
var _wall: Node2D
var _front: Node2D
var _beam := -1.0            # seconds of the running sweep
var _side := 1.0
var _low := true
var _next := 4.0
var _hit := {}


func _build() -> void:
	_deck = place.deck
	var body := StaticBody2D.new()
	body.collision_layer = Deep.SOLID
	body.collision_mask = 0
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = _deck.size
	s.shape = r
	s.position = _deck.get_center()
	body.add_child(s)
	add_child(body)
	# Railings: nobody falls off.
	for x: float in [_deck.position.x - 20.0, _deck.end.x + 20.0]:
		var w := StaticBody2D.new()
		w.collision_layer = Deep.SOLID
		w.collision_mask = 0
		var ws := CollisionShape2D.new()
		var wr := RectangleShape2D.new()
		wr.size = Vector2(40, 1300)
		ws.shape = wr
		ws.position = Vector2(x, y - 610.0)
		w.add_child(ws)
		add_child(w)
	_wall = _layer(-3, _paint_shaft, "walls")
	_layer(-1, _paint_deck, "", 0.0)
	_front = _layer(4, _paint_beam)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	var p := _me()
	var riding: bool = p != null and _fight()
	_v = move_toward(_v, FAST if riding else 0.0, 260.0 * delta)
	_way += _v * delta
	_t += delta
	# Das Muster wiederholt sich alle 300 px: die Wand wandert, statt neu zu entstehen.
	_wall.position.y = fposmod(-_way, 300.0) - 300.0
	if not riding:
		if _beam >= 0.0:
			_beam = -1.0
			_front.redraw()
		_next = 4.0
		return
	if _beam < 0.0:
		_next -= delta
		if _next <= 0.0:
			_next = EVERY
			_beam = 0.0
			_hit.clear()
			_low = randf() < 0.6
			_side = 1.0 if randf() < 0.5 else -1.0
			Sfx.play("warning", 0.9)
		return
	_beam += delta
	_front.redraw()
	if _beam > WARN + SWEEP:
		_beam = -1.0
		return
	if _beam < WARN:
		return
	var at := _beam_y()
	if absf(p.global_position.x - _beam_mid()) < 330.0 and not _hit.has(p) and absf(p.global_position.y - 40.0 - at) < 46.0:
		_hit[p] = true
		if not p.invulnerable:
			_sting(p, DAMAGE)
			p.throw_way(Vector2(-_side * 380.0, -300.0))
			GameFeel.shake(5.0)
			Sfx.play("hurt")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and not _hit.has(e) and absf(e.global_position.x - _beam_mid()) < 330.0 and absf(e.hurtbox_rect().get_center().y - at) < 60.0:
			_hit[e] = true
			MapObject.hurt(e, 0.25, Vector2(-_side * 420.0, -260.0))


## The beam rushes up from below: it passes the platform's height.
func _beam_y() -> float:
	return lerpf(y + 260.0, y - 760.0, (_beam - WARN) / SWEEP)


func _beam_mid() -> float:
	return (_deck.end.x + 160.0 if _side > 0.0 else _deck.position.x - 160.0) - _side * 330.0


func _paint_shaft(b: MeshBrush) -> void:
	var top := y - 1300.0
	b.grad(Rect2(x0, top - 300.0, x1 - x0, 2700), Color(0.1, 0.15, 0.19), Color(0.05, 0.09, 0.13))
	var row := 150.0
	var o := 0.0
	var yy := top - row * 2.0 + o
	var i := 0
	while yy < y + 1100.0:
		b.draw_rect(Rect2(x0, yy, x1 - x0, 5), Color(0.03, 0.05, 0.07, 0.9))
		var bx := x0 + (60.0 if i % 2 == 0 else 160.0)
		while bx < x1:
			b.draw_rect(Rect2(bx, yy, 4, row), Color(0.03, 0.05, 0.07, 0.6))
			bx += 200.0
		if i % 2 == 0:
			for lx: float in [x0 + 230.0, x1 - 230.0]:
				b.glow(Vector2(lx, yy + 60), 150, 150, Color(0.4, 0.8, 0.85, 0.3))
				b.draw_circle(Vector2(lx, yy + 60), 13, Color(0.7, 1.0, 0.95))
		else:
			# Water that runs down the wall
			b.grad(Rect2(x0 + 520, yy, 46, row * 2.0), Color(0.4, 0.75, 0.85, 0.05), Color(0.4, 0.75, 0.85, 0.3))
		yy += row
		i += 1
	for rx: float in [_deck.position.x + 40.0, _deck.end.x - 52.0]:
		b.draw_rect(Rect2(rx, top, 12, 1300), Color(0.36, 0.3, 0.24))
		var ry := top + 0.0
		while ry < y:
			b.draw_line(Vector2(rx, ry), Vector2(rx + 12, ry + 14), Color(0.2, 0.16, 0.13), 3.0)
			ry += 40.0


func _paint_deck(b: MeshBrush) -> void:
	var c := Color(0.42, 0.33, 0.26)
	var w := Deep.HALF + 26.0
	var a := _deck.position.x - 30.0
	var e := _deck.end.x + 30.0
	var x := a
	var i := 0
	while x < e - 1.0:
		var n := minf(52.0, e - x)
		b.block(Rect2(x + 1, y, n - 2, 30), -w, w, c.lightened(0.08 + 0.05 * (i % 3)), c.darkened(0.3))
		x += 52.0
		i += 1
	b.block(Rect2(a, y + 26, e - a, 20), -w + 10.0, w - 10.0, c.darkened(0.4))
	var iron := Color(0.42, 0.45, 0.5)
	for s: float in [-1.0, 1.0]:
		var z := s * (w - 8.0)
		b.block(Rect2(a, y - 2, e - a, 8), z - 8.0, z + 8.0, Color(0.75, 0.68, 0.55))
		for k in 7:
			var px := lerpf(a + 8.0, e - 8.0, k / 6.0)
			b.pole(Vector3(px, y, z), Vector3(px, y - 62.0, z), 5.0, iron)
		b.pole(Vector3(a + 8.0, y - 62.0, z), Vector3(e - 8.0, y - 62.0, z), 5.0, iron.lightened(0.15))
		var rx := a + 8.0 if s < 0.0 else e - 8.0
		for h: float in [30.0, 62.0]:
			b.pole(Vector3(rx, y - h, -w + 8.0), Vector3(rx, y - h, w - 8.0), 5.0, iron.lightened(0.15))
		# Ketten nach oben.
		for q: float in [a + 8.0, e - 8.0]:
			b.pole(Vector3(q, y, z), Vector3(q, y - 1300.0, z), 6.0, iron.darkened(0.3))


func _paint_beam(b: MeshBrush) -> void:
	if _beam < 0.0:
		return
	var m := _beam_mid()
	var w := Deep.HALF + 20.0
	if _beam < WARN:
		var a := 0.3 + 0.4 * absf(sin(_beam * 12.0))
		b.block(Rect2(m - 330, y - 420, 660, 420), -w, w, Color(1.0, 0.6, 0.3, 0.01), Color(1.0, 0.6, 0.3, 0.16 * a + 0.04))
		b.block(Rect2(m - 330, y - 4, 660, 4), -w, w, Color(1.0, 0.7, 0.35, a * 0.8))
		return
	var at := _beam_y()
	var c := Color(0.4, 0.3, 0.24)
	for i in 4:
		b.pole(Vector3(m - 330, at, -w + (i + 0.5) * w * 0.5), Vector3(m + 330, at, -w + (i + 0.5) * w * 0.5), 19.0, c.lightened(0.08 * (i % 2)))
	for i in 3:
		b.block(Rect2(m - 260 + i * 230, at - 24, 26, 48), -w, w, c.darkened(0.35))
	b.block(Rect2(m - 330, at + 20, 660, 130), -w, w, Color(0.8, 0.85, 0.9, 0.16), Color(0.8, 0.85, 0.9, 0.0))
