extends "res://scripts/world/places/place.gd"
## Ein Tor quer über dem Weg. Es öffnet sich für immer, wenn die Gruppe vor
## Nummer `after` besiegt ist, wenn alle aus `all` [von, bis] besiegt sind, oder
## wenn sein Schloss aufgeht (`lock`: alle Lampen brennen).
##   look  "wood" brennt nieder, "iron" und "stone" fahren hoch, "light" erlischt
##   w, h  Breite und Höhe in m

var _shape: CollisionShape3D
var _open := -1.0          # seconds since it opened, < 0 = shut
var _bars: Paint
var _seals: Paint
var _lit := -1
var _w := 8.0
var _h := 4.6
var _look := "wood"


func _build() -> void:
	_w = float(place.w)
	_h = float(place.h)
	_look = String(place.get("look", "wood"))
	if place.has("lock"):
		add_to_group("gate_%s" % place.lock)
	_shape = _box(Vector3(0.6, _h + 3.0, _w), Vector3(0, _h * 0.5, 0))
	if _look != "light":
		for s: float in [-1.0, 1.0]:
			_box(Vector3(1.6, _h + 1.2, 1.5), Vector3(0, _h * 0.5, s * (_w * 0.5 + 0.75)))
		_box(Vector3(2.0, 1.0, _w + 3.6), Vector3(0, _h + 0.7, 0))
		_solid(base, _paint_frame)
	_bars = _layer(_paint_bars)
	if place.has("all"):
		_seals = _layer(_paint_seals)


func is_open() -> bool:
	return _open >= 0.0


func open(quiet := false) -> void:
	if is_open():
		return
	_open = 5.0 if quiet else 0.0
	place["open"] = true   # for the enemies (enemy_roaming.gd)
	_shape.set_deferred("disabled", true)
	if not quiet and _awake():
		Sfx.play("explosion" if _look == "wood" else "warning", 0.8)
		GameFeel.shake(4.0)
	_bars.redraw()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if _seals and _lit != MapGen.won.size():
		_lit = MapGen.won.size()
		_seals.redraw()
	if _open < 0.0:
		if not place.has("lock") and MapGen.leads_on(place):
			open()
	elif _open < 1.5:
		_open += delta
		_bars.redraw()


func _paint_frame(m: Mason) -> void:
	var c := m._stone().lightened(0.04)
	var s := m.s
	for e: float in [-1.0, 1.0]:
		var z := e * (_w * 0.5 + 0.75)
		s.stuff = Surfaces.STONE
		s.box(Vector3(0, 0.3, z), Vector3(2.1, 0.9, 1.9), c.darkened(0.12))
		var y := 0.75
		var i := 0
		while y < _h + 0.2:
			s.box(Vector3(0.02 * (i % 2), y + 0.36, z), Vector3(1.6 - 0.06 * (i % 2), 0.7, 1.5 - 0.05 * (i % 2)), c.darkened(0.05 * (i % 3)))
			y += 0.72
			i += 1
	s.box(Vector3(0, _h + 0.6, 0), Vector3(1.9, 0.8, _w + 3.6), c)
	s.box(Vector3(0, _h + 1.15, 0), Vector3(2.3, 0.34, _w + 4.2), c.lightened(0.08))
	s.stuff = -1
	for e: float in [-1.0, 1.0]:
		s.halo(Vector3(e * 1.2, _h - 0.6, _w * 0.5 + 0.75), 0.9, Color(1.0, 0.7, 0.35, 0.25))


func _paint_seals(b: MeshBrush) -> void:
	var n := int(place.all[1]) - int(place.all[0])
	var gold := Color(1.0, 0.85, 0.45)
	for i in n:
		var on: bool = MapGen.won.has(int(place.all[0]) + i)
		var z := (i - (n - 1) * 0.5) * 100.0
		for x: float in [-54.0, 54.0]:
			b.ball(Vector3(x, -_h * 50.0 - 30.0, z), Vector3(9, 30, 30), gold if on else Color(0.24, 0.23, 0.26))
			if on:
				b.glow_at(Vector3(x * 1.2, -_h * 50.0 - 30.0, z), 90, Color(gold, 0.5))


func _paint_bars(b: MeshBrush) -> void:
	var k := clampf(_open / 1.2, 0.0, 1.0) if _open >= 0.0 else 0.0
	if k >= 1.0:
		return
	var half := _w * 25.0
	var h := _h * 50.0
	match _look:
		"wood":
			for i in int(h / 26.0):
				var py := -26.0 * (i + 1) + 12.0
				var fall := minf(k * k * (180.0 + (i * 53) % 90), -py - 9.0)
				var tilt := sin(i * 2.4) * (5.0 + 40.0 * k)
				var c := Color(0.44, 0.31, 0.21).darkened(0.12 * (i % 3))
				b.pole(Vector3(40.0 * k * sin(i * 3.1), py + fall - tilt, -half), Vector3(-40.0 * k * sin(i * 1.7), py + fall + minf(tilt, -py - fall - 8.0), half), 11.0 * (1.0 - k * 0.6), c)
			for s: float in [-0.55, 0.0, 0.55]:
				b.pole(Vector3(-10.0, -4.0, s * half), Vector3(-10.0, -h * (1.0 - k) + 6.0, s * half), 9.0 * (1.0 - k), Color(0.32, 0.22, 0.15))
			if k > 0.0:
				for i in 9:
					b.flame(Vector3(0, 0, -half + i * half * 0.25), 26.0, h * (0.5 + 0.3 * sin(i * 2.1)) * sin(k * PI), Color(1.0, 0.5, 0.15, 0.8), 10.0 * sin(i * 1.3))
		"light":
			var c := Color(0.75, 0.45, 1.0, 0.7 * (1.0 - k))
			for i in 3:
				b.block(Rect2(-14.0 + i * 11.0, -h, 5, h), -half, half, Color(c, c.a * 0.25), c)
			for i in 7:
				b.glow_at(Vector3(0, -h * 0.5, (i - 3) * half / 3.5), 120, Color(c, 0.2 * (1.0 - k)))
		_:
			var up := k * h
			var c := Color(0.42, 0.42, 0.48) if _look == "iron" else ground.lightened(0.3)
			if up >= h - 4.0:
				return
			var n := maxi(6, int(_w * (1.6 if _look == "iron" else 0.8)))
			for i in n:
				var z := -half + half * 2.0 * (i + 0.5) / n
				if _look == "iron":
					b.pole(Vector3(0, -h, z), Vector3(0, -up, z), 7.0, c)
				else:
					b.block(Rect2(-13, -h, 26, h - up), z - half / n + 2.0, z + half / n - 2.0, c.lightened(0.2), c.darkened(0.06 * (i % 2)))
			var by := -h + 26.0
			while by < -up - 8.0:
				b.block(Rect2(-10.0, by, 20, 8), -half, half, c.darkened(0.1), c.darkened(0.2))
				by += 52.0
