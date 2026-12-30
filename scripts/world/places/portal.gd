extends "res://scripts/world/places/place.gd"
## A way to somewhere else on the map: a door between two rooms or a tear in
## the air between two stretches. Walk into it and you come out at `to`.
## Opens once the group before number `after` is beaten, or the groups of `all`
## (or with open() when it has a `lock`).
##   look  "door" (default), "rift", "well"
##   until shut again once the group before this number is beaten

const COOL := 0.9

var _look := "door"
var _to := Vector2.ZERO
var _was_open := false
var _forced := false
var _art: Node2D
static var _last_use := -10.0


func _build() -> void:
	_look = String(place.get("look", "door"))
	_to = place.to
	_last_use = -10.0
	if place.has("lock"):
		add_to_group("gate_%s" % place.lock)
	_was_open = is_open()
	if _look != "rift" and _look != "turn":
		_layer(-1, _paint_frame)
	_art = _layer(-1, _paint_way)


func is_open() -> bool:
	return _forced if place.has("lock") else MapGen.leads_on(place)


func open(_quiet := false) -> void:
	_forced = true


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	var now := is_open()
	if now != _was_open:
		_was_open = now
		_art.redraw()
		if now and _awake():
			Sfx.play("levelup", 0.7)
	if not now or not _awake():
		return
	_t += delta
	if _look == "rift":
		_art.redraw()
	var p := _me()
	if p == null or p.global_position.y > y + 30.0 or p.global_position.y < y - 150.0:
		return
	if Engine.get_physics_frames() / 60.0 - _last_use < COOL:
		return
	_last_use = Engine.get_physics_frames() / 60.0
	_go(p)


func _go(p: Node2D) -> void:
	Sfx.play("dash", 0.8)
	p.global_position = _to + Vector2(0, -4)
	p.velocity = Vector2.ZERO
	p.depth = clampf(p.depth, -120.0, 120.0)
	p._safe_pos = _to
	p._has_safe = true
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("snap"):
		cam.snap()
	GameFeel.hit_spark(_to + Vector2(0, -50), 0.0, Color(0.75, 0.55, 1.0) if _look == "rift" else Color(1.0, 0.85, 0.55), 1.8)
	var main := get_tree().current_scene
	if main and main.get("hud") and main.hud.has_method("blink"):
		main.hud.blink()


## Eine Wand quer über dem Weg mit einer Tür darin.
func _paint_frame(b: MeshBrush) -> void:
	var c := ground.lightened(0.2)
	var m := (x0 + x1) * 0.5
	var w := Deep.HALF + 60.0
	for s: float in [-1.0, 1.0]:
		var a := 66.0 if s > 0.0 else -w
		var e := w if s > 0.0 else -66.0
		b.block(Rect2(m - 18, y - 250, 36, 250), a, e, c.lightened(0.12), c)
		b.block(Rect2(m - 24, y - 22, 48, 22), a, e, c.darkened(0.1), c.darkened(0.25))
		b.block(Rect2(m - 28, y - 176, 56, 176), s * 60.0 - 13.0, s * 60.0 + 13.0, edge, edge.darkened(0.12))
	b.block(Rect2(m - 18, y - 250, 36, 84), -66.0, 66.0, c.lightened(0.12), c)
	b.block(Rect2(m - 32, y - 184, 64, 20), -90.0, 90.0, edge.lightened(0.2), edge.darkened(0.1))
	b.block(Rect2(m - 30, y - 264, 60, 16), -w - 10.0, w + 10.0, edge.lightened(0.1), edge.darkened(0.2))
	for s: float in [-1.0, 1.0]:
		b.ball(Vector3(m + s * 30.0, y - 206, 0), Vector3(8, 15, 15), Color(1.0, 0.83, 0.4))


func _paint_way(b: MeshBrush) -> void:
	var m := (x0 + x1) * 0.5
	if _look == "rift":
		if not is_open():
			b.pole(Vector3(m, y - 190, -8), Vector3(m, y - 100, 6), 3.0, Color(0.7, 0.45, 1.0, 0.6))
			b.pole(Vector3(m, y - 100, 6), Vector3(m, y - 30, -5), 3.0, Color(0.7, 0.45, 1.0, 0.6))
			return
		# Ein Riss quer in der Luft, so breit wie der Weg.
		var s := 1.0 + 0.06 * sin(_t * 2.6)
		var mid := Vector2(m, y - 104)
		for z: float in [-120.0, 0.0, 120.0]:
			b.glow_at(Vector3(mid.x, mid.y, z), 190.0 * s, Color(0.62, 0.35, 1.0, 0.3))
		const N := 20
		var ring := []
		for i in N:
			var a := TAU * i / N
			var j := 1.0 + 0.14 * sin(i * 2.7 + _t * 3.0)
			ring.append(Vector3(mid.x, mid.y + sin(a) * 92.0 * j, cos(a) * 170.0 * j))
		for i in N:
			var p: Vector3 = ring[i]
			var q: Vector3 = ring[(i + 1) % N]
			b.pole(p, q, 5.0, Color(0.92, 0.75, 1.0))
			for side: float in [-1.0, 1.0]:
				b.tri(Vector3(mid.x + side * 3.0, mid.y, 0), p, q, Color(0.13, 0.03, 0.26), Color(0.55, 0.25, 0.95))
		for i in 9:
			var k := fmod(_t * 0.5 + i * 0.11, 1.0)
			b.ball(Vector3(mid.x - 14.0 * sin(i * 3.0), mid.y + cos(i * 1.7) * 76.0 * (1.0 - k), sin(i * 2.1) * 150.0 * (1.0 - k)), Vector3.ONE * 3.0, Color(0.95, 0.82, 1.0, k * 0.89))
		return
	if _look == "turn":
		# Die Treppe geht hinter dem Turm weiter.
		if is_open():
			b.block(Rect2(m - 6, y - 210, 12, 210), -Deep.HALF, Deep.HALF, Color(1.0, 0.9, 0.6, 0.02), Color(1.0, 0.86, 0.5, 0.45))
			for i in 3:
				var z := (i - 1) * 120.0
				for s: float in [-1.0, 1.0]:
					b.pole(Vector3(m - 20.0, y - 104.0, z + s * 26.0), Vector3(m - 20.0, y - 76.0, z), 5.0, Color(1.0, 0.95, 0.75))
		return
	if is_open():
		b.glow_at(Vector3(m, y - 74, 0), 170.0, Color(1.0, 0.8, 0.45, 0.4))
		b.block(Rect2(m - 6, y - 164, 12, 164), -48.0, 48.0, Color(1.0, 0.86, 0.55, 0.55), Color(1.0, 0.8, 0.45, 0.85))
	else:
		var wood := Color(0.36, 0.25, 0.18)
		for i in 5:
			b.block(Rect2(m - 8, y - 164, 16, 164), -47.0 + i * 19.0, -29.5 + i * 19.0, wood.lightened(0.1), wood.darkened(0.08 * (i % 2)))
		for py: float in [y - 132, y - 44]:
			b.block(Rect2(m - 11, py, 22, 9), -47.0, 47.0, Color(0.45, 0.45, 0.5), Color(0.35, 0.35, 0.4))
		b.ball(Vector3(m - 13.0, y - 84, 32), Vector3(5, 6, 6), Color(0.9, 0.7, 0.35))
