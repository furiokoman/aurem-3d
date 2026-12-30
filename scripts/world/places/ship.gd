extends "res://scripts/world/places/place.gd"
## A ship of the sinking fleet. Once its crew is beaten (`after`) it goes down by the
## bow until the deck is awash; the way on stays open.
##   style "cog", "raft": the deck and its platforms belong to this node
##         "galley", "wreck": the floors come from the map, only the picture
##         and the water inside are here

const SINK := 96.0           # how deep it settles
const TIME := 14.0

var _down := 0.0             # 0 afloat, 1 sunk
var _body: AnimatableBody2D
var _piece := {}
var _hull: Node2D
var _sea: Node2D
var _rig: Node2D
var _was := false


func _build() -> void:
	var own: bool = place.style in ["cog", "raft"]
	_hull = _layer(-1 if own else -4, _paint_hull, "wide" if own else "walls")
	_rig = _layer(-1, _paint_rig)
	_sea = _layer(3, _paint_sea)
	if not own:
		return
	for g: Dictionary in MapGen.current.ground:
		if g.has("own") and is_equal_approx(g.x0, x0):
			_piece = g
	_body = AnimatableBody2D.new()
	_body.collision_layer = Deep.SOLID
	_body.collision_mask = 0
	_body.sync_to_physics = true
	_shape(Rect2(x0, y, x1 - x0, 60.0), false)
	for r: Rect2 in place.decks:
		_shape(r, true)
	add_child(_body)


func _shape(r: Rect2, one_way: bool) -> void:
	var s := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	s.shape = box
	s.position = r.get_center()
	s.one_way_collision = one_way
	_body.add_child(s)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	_t += delta
	if MapGen.reached(place):
		if not _was:
			_was = true
			if _t > 0.5:
				Sfx.play("explosion", 0.5)
				GameFeel.shake(8.0)
		_down = minf(1.0, _down + delta / TIME)
	var dip := _dip()
	if _body:
		_body.position.y = dip
		_piece.y = y + dip
		_hull.position.y = dip
		_rig.position.y = dip
	var p := _me()
	if p and _down > 0.35 and p.is_on_floor():
		var wet := y + 66.0 - 10.0 if _body else y + float(place.h) - 110.0 * _down
		if p.global_position.y > wet:
			p.env_slow_t = 0.2
	_sea.redraw()


func _dip() -> float:
	var k := _down * _down * (3.0 - 2.0 * _down)
	return SINK * k


func _wood() -> Color:
	return Color(0.27, 0.2, 0.17) if not StoryData.is_warped(GameState.stage) else Color(0.2, 0.1, 0.28)


func _paint_hull(b: MeshBrush) -> void:
	var c := _wood()
	var d := c.darkened(0.45)
	var w := x1 - x0
	var m := (x0 + x1) * 0.5
	match String(place.style):
		"raft":
			var x := x0
			var i := 0
			while x < x1 - 1.0:
				var pw := minf(46.0 + (i * 17) % 20, x1 - x)
				b.grad(Rect2(x, y, pw - 3, 26 + (i * 7) % 9), c.lightened(0.14 + 0.05 * (i % 3)), c)
				x += pw
				i += 1
			for k in 6:
				var bx := x0 + w * (k + 0.5) / 6.0
				b.draw_circle(Vector2(bx, y + 44), 27, d.lightened(0.1))
				b.draw_circle(Vector2(bx, y + 44), 20, c)
			b.draw_rect(Rect2(x0, y, w, 4), Color(0.72, 0.64, 0.5))
		"cog":
			b.draw_polygon(PackedVector2Array([Vector2(x0 - 50, y + 4), Vector2(x1 + 80, y + 4), Vector2(x1 - 10, y + 210), Vector2(x0 + 40, y + 210)]), PackedColorArray([c, c, d, d]))
			for k in 6:
				b.draw_line(Vector2(x0 - 40 + k * 13, y + 26 + k * 29), Vector2(x1 + 66 - k * 13, y + 26 + k * 29), d, 3.0)
			b.draw_rect(Rect2(x0 - 46, y + 12, w + 118, 9), Color(0.72, 0.5, 0.25))
			for k in int(w / 110.0):
				b.draw_circle(Vector2(x0 + 60 + k * 110, y + 62), 13, d.darkened(0.4))
				b.draw_circle(Vector2(x0 + 60 + k * 110, y + 62), 9, Color(1.0, 0.76, 0.4) if k % 3 else Color(0.1, 0.16, 0.2))
			b.grad(Rect2(x0, y, w, 14), c.lightened(0.25), c)
			b.draw_rect(Rect2(x0, y, w, 4), Color(0.76, 0.68, 0.54))
		_:
			# Hull of a galley or a wreck, below the floors of the map.
			var low := y + float(place.h)
			b.draw_polygon(PackedVector2Array([Vector2(x0 - 60, y + 8), Vector2(x1 + 90, y + 8), Vector2(x1 + 4, low + 130), Vector2(x0 + 20, low + 130)]), PackedColorArray([c, c, d, d]) )
			for k in 7:
				b.draw_line(Vector2(x0 - 44 + k * 10, y + 30 + k * (low + 90 - y) / 7.0), Vector2(x1 + 74 - k * 11, y + 30 + k * (low + 90 - y) / 7.0), d, 3.0)


## Was auf dem Schiff steht: Aufbauten, Mast, Reling.
func _paint_rig(b: MeshBrush) -> void:
	var c := _wood().lightened(0.06)
	var d := c.darkened(0.35)
	var pale := Color(0.76, 0.68, 0.54)
	var m := (x0 + x1) * 0.5
	var own := _body != null
	for r: Rect2 in place.decks:
		b.block(Rect2(r.position.x - 6, r.position.y, r.size.x + 12, 14), -Deep.PLANK, Deep.PLANK, c.lightened(0.25), c)
		b.block(Rect2(r.position.x - 10, r.position.y - 1, r.size.x + 20, 5), -Deep.PLANK - 4.0, Deep.PLANK + 4.0, pale)
		if own:
			for lx: float in [r.position.x + 12.0, r.end.x - 12.0]:
				for z: float in [-Deep.PLANK + 12.0, Deep.PLANK - 12.0]:
					b.pole(Vector3(lx, r.position.y + 10, z), Vector3(lx, y, z), 8.0, d)
	match String(place.style):
		"cog":
			_mast(b, m + 96.0, 560.0, c, Color(0.62, 0.68, 0.7))
			for i in 2:
				# Die Kajüten stehen links und rechts, dazwischen bleibt der Weg frei.
				var r: Rect2 = place.decks[i]
				for s: float in [-1.0, 1.0]:
					var z := s * (Deep.PLANK - 4.0)
					b.block(Rect2(r.position.x + 8, r.end.y, r.size.x - 16, y - r.end.y), minf(z, z + s * 60.0), maxf(z, z + s * 60.0), c.lightened(0.08), c)
					for k in 3:
						var wx := r.position.x + 40 + k * 84
						b.block(Rect2(wx, y - 84, 34, 38), minf(z - s * 5.0, z), maxf(z - s * 5.0, z), Color(1.0, 0.8, 0.46), Color(1.0, 0.74, 0.4))
						b.glow_at(Vector3(wx + 17, y - 60, z - s * 10.0), 60, Color(1.0, 0.65, 0.3, 0.3))
		"wreck":
			b.pole(Vector3(m - 60, y - 40, -120), Vector3(m - 330, y - 520, 60), 13.0, c)
			b.pole(Vector3(m - 330, y - 520, 60), Vector3(m - 420, y - 430, 110), 7.0, c)
			var rag := Color(0.5, 0.55, 0.55)
			b.quad(Vector3(m - 230, y - 340, 0), Vector3(m - 330, y - 505, 60), Vector3(m - 450, y - 250, 190), Vector3(m - 300, y - 210, 90), rag)
	if own:
		var w := Deep.HALF + 14.0
		for s: float in [-1.0, 1.0]:
			var z := s * (w - 6.0)
			for i in 7:
				var px := lerpf(x0 + 10.0, x1 - 10.0, i / 6.0)
				b.pole(Vector3(px, y, z), Vector3(px, y - 40, z), 5.0, c)
			b.pole(Vector3(x0 + 4, y - 40, z), Vector3(x1 - 4, y - 40, z), 4.0, pale.darkened(0.2))


## The sea in front of the hull, and the water that comes in.
func _paint_sea(b: MeshBrush) -> void:
	var t := MapClock.now()
	if _body:
		# Gischt am Rumpf; das Meer selbst liegt schon da.
		var top := y + 95.0
		for i in 34:
			var s := 1.0 if i % 2 == 0 else -1.0
			var u := i / 33.0
			var x := lerpf(x0 - 40.0, x1 + 60.0, u)
			var k := 0.6 + 0.4 * sin(t * 2.6 + i * 1.7)
			b.ball(Vector3(x, top, s * (Deep.HALF + 30.0 + 12.0 * k)), Vector3(26, 9 * k + 2.0, 13), Color(0.86, 0.97, 1.0, 0.75))
	elif place.style == "galley" and _down > 0.0:
		var low := y + float(place.h)
		var rise := 130.0 * _down
		var w := Deep.HALF + 40.0
		b.block(Rect2(x0 + 60, low - rise, x1 - x0 - 120, rise), -w, w, Color(0.2, 0.5, 0.6, 0.5), Color(0.08, 0.25, 0.35, 0.7))
		for i in int((x1 - x0) / 70.0):
			var x := x0 + 90.0 + i * 70.0
			if x < x1 - 80.0:
				var z := (_dice(i * 2.9) - 0.5) * 400.0 + sin(t + i) * 12.0
				b.pole(Vector3(x, low - rise - 1.0, z - 26.0), Vector3(x + 8.0, low - rise - 1.0, z + 26.0), 2.4, Color(0.85, 0.97, 1.0, 0.75))
