extends "res://scripts/world/places/place.gd"
## A barrier across the way. It opens for good once the group
## before number `after` is beaten ("wood" burns down, "iron" and "stone" rise, "light" goes out), or
## when its place calls open() (a lamp is lit, a mirror is turned: `lock`).

var _shape: CollisionShape2D
var _open := -1.0          # seconds since it opened, < 0 = shut
var _bars: Node2D
var _h := 200.0
var _look := "wood"


func _build() -> void:
	_h = float(place.h)
	_look = String(place.get("look", "wood"))
	if place.has("lock"):
		add_to_group("gate_%s" % place.lock)
	var body := StaticBody2D.new()
	body.collision_layer = Deep.SOLID
	body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(x1 - x0, _h)
	_shape.shape = r
	_shape.position = Vector2((x0 + x1) * 0.5, y - _h * 0.5)
	body.add_child(_shape)
	add_child(body)
	_layer(-1, _paint_frame)
	_bars = _layer(1, _paint_bars)


func is_open() -> bool:
	return _open >= 0.0


func open(quiet := false) -> void:
	if is_open():
		return
	_open = 5.0 if quiet else 0.0
	place["open"] = true   # for the enemies (MapGen.stretch)
	_shape.set_deferred("disabled", true)
	if not quiet and _awake():
		Sfx.play("explosion" if _look == "wood" else "warning", 0.8)
		GameFeel.hit_spark(Vector2((x0 + x1) * 0.5, y - _h * 0.4), 0.0, edge, 2.2)
	_bars.redraw()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if _open < 0.0:
		if not place.has("lock") and MapGen.reached(place):
			open()
	elif _open < 1.5:
		_open += delta
		_bars.redraw()


func _paint_frame(b: MeshBrush) -> void:
	if _look == "light":
		return
	var c := ground.lightened(0.16)
	var w := Deep.HALF
	for s: float in [-1.0, 1.0]:
		var z := s * (w + 26.0)
		b.block(Rect2(x0 - 16, y - _h, x1 - x0 + 32, _h), z - 34.0, z + 34.0, c.lightened(0.1), c)
		b.block(Rect2(x0 - 22, y - 16, x1 - x0 + 44, 16), z - 40.0, z + 40.0, c.darkened(0.2), c.darkened(0.3))
	b.block(Rect2(x0 - 24, y - _h - 40, x1 - x0 + 48, 44), -w - 66.0, w + 66.0, edge, c.lightened(0.06))
	b.block(Rect2(x0 - 30, y - _h - 50, x1 - x0 + 60, 12), -w - 74.0, w + 74.0, edge.lightened(0.1), edge.darkened(0.15))


func _paint_bars(b: MeshBrush) -> void:
	var k := clampf(_open / 1.2, 0.0, 1.0) if _open >= 0.0 else 0.0
	if k >= 1.0:
		return
	var w := x1 - x0
	var m := (x0 + x1) * 0.5
	var half := Deep.HALF - 6.0
	match _look:
		"wood":
			for i in int(_h / 26.0):
				var py := y - 26.0 * (i + 1) + 12.0
				var fall := minf(k * k * (180.0 + (i * 53) % 90), y - py - 9.0)
				var tilt := sin(i * 2.4) * (5.0 + 40.0 * k)
				var c := Color(0.44, 0.31, 0.21).darkened(0.12 * (i % 3))
				b.pole(Vector3(m + 40.0 * k * sin(i * 3.1), py + fall - tilt, -half), Vector3(m - 40.0 * k * sin(i * 1.7), py + fall + minf(tilt, y - py - fall - 8.0), half), 11.0 * (1.0 - k * 0.6), c)
			for s: float in [-0.55, 0.0, 0.55]:
				b.pole(Vector3(m - 10.0, y - 4.0, s * half), Vector3(m - 10.0, y - _h * (1.0 - k) + 6.0, s * half), 9.0 * (1.0 - k), Color(0.32, 0.22, 0.15))
			if k > 0.0:
				for i in 9:
					b.flame(Vector3(m, y, -half + i * half * 0.25), 26.0, _h * (0.5 + 0.3 * sin(i * 2.1)) * sin(k * PI), Color(1.0, 0.5, 0.15, 0.8), 10.0 * sin(i * 1.3))
		"light":
			var c := Color(0.75, 0.45, 1.0, 0.7 * (1.0 - k))
			for i in 3:
				b.block(Rect2(m - 14.0 + i * 11.0, y - _h, 5, _h), -Deep.HALF - 30.0, Deep.HALF + 30.0, Color(c, c.a * 0.25), c)
			for i in 7:
				b.glow(Vector2(m, y - _h * (i + 0.5) / 7.0), 90, 60, Color(c, 0.16 * (1.0 - k)))
		_:
			var up := k * _h
			var c := Color(0.42, 0.42, 0.48) if _look == "iron" else ground.lightened(0.3)
			if up >= _h - 4.0:
				return
			var n := 11 if _look == "iron" else 6
			for i in n:
				var z := -half + half * 2.0 * (i + 0.5) / n
				if _look == "iron":
					b.pole(Vector3(m, y - _h, z), Vector3(m, y - up, z), 7.0, c)
					b.pole(Vector3(m, y - up, z), Vector3(m, minf(y - up + 14.0, y), z), 5.0, c.lightened(0.15))
				else:
					b.block(Rect2(x0, y - _h, w, _h - up), z - half / n + 2.0, z + half / n - 2.0, c.lightened(0.2), c.darkened(0.06 * (i % 2)))
			var by := y - _h + 26.0
			while by < y - up - 8.0:
				b.block(Rect2(m - 10.0, by, 20, 8), -half, half, c.darkened(0.1), c.darkened(0.2))
				by += 52.0
