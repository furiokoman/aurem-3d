extends "res://scripts/world/objects/map_object.gd"
## A cracked slab in the path with a room below it. Three hits break it, a
## strong one does it at once. Down there waits a chest.

const Treasure := preload("res://scripts/world/objects/treasure.gd")
const HITS := 3
const THICK := 24.0

var _left := HITS
var _shape: CollisionShape2D
var _break_t := -1.0
var _pieces: Node2D
var _chest_art: Node2D
var _opened := false
var _open_t := 0.0


func _ready() -> void:
	super()
	z_index = -1
	set_meta("relief", "walls")
	var body := StaticBody2D.new()
	body.collision_layer = Deep.SOLID
	body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(ObjectData.CELLAR_W, THICK)
	_shape.shape = r
	_shape.position = r.size * 0.5
	body.add_child(_shape)
	add_child(body)
	# The slab lies over everything, also over someone in the room below.
	_pieces = Paint.new()
	_pieces.z_index = 3
	_chest_art = Paint.new()
	_chest_art.draw.connect(_paint_chest)
	add_child(_chest_art)
	_pieces.draw.connect(_paint_slab)
	add_child(_pieces)


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(0, -30), Vector2(ObjectData.CELLAR_W, 60))


func can_use() -> bool:
	return _left > 0 and _cool <= 0.0


func is_open() -> bool:
	return _left <= 0


func trigger(_dir: float, heavy: bool) -> void:
	if _left <= 0:
		return
	_cool = 0.2
	_left -= HITS if heavy else 1
	Sfx.play("hit", 0.5)
	if _left <= 0:
		_shape.set_deferred("disabled", true)
		_break_t = 0.0
		_glint.visible = false
		Sfx.play("explosion", 1.0)
		GameFeel.shake(6.0)
		GameFeel.hit_spark(global_position + Vector2(ObjectData.CELLAR_W * 0.5, 0), 0.0, edge, 2.4)
		redraw()
		_chest_art.redraw()
	_pieces.redraw()


func _chest() -> Vector2:
	return Vector2(ObjectData.CELLAR_W - 62.0, ObjectData.CELLAR_DEPTH)


func _tick(delta: float) -> void:
	if _break_t >= 0.0 and _break_t < 1.0:
		_break_t += delta
		_pieces.redraw()
	if _left > 0:
		return
	if _opened:
		if _open_t < 1.0:
			_open_t += delta
			_chest_art.redraw()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_alive() and player.global_position.distance_to(global_position + _chest()) < 60.0 and off(player) < 80.0:
		_open(player)


## Every player of a co-op game opens the chest on their own screen.
func _open(player: Node) -> void:
	_opened = true
	Treasure.give(player, global_position + _chest(), id, false)


## The room: only seen once the slab is gone.
func _paint(b: MeshBrush) -> void:
	if _left > 0:
		return
	var w := ObjectData.CELLAR_W
	var d := ObjectData.CELLAR_DEPTH
	var wall := ground.darkened(0.55)
	b.grad(Rect2(0, 0, w, d), wall.lightened(0.06), wall.darkened(0.45))
	var i := 0
	var y := 12.0
	while y < d - 8.0:
		var x := -20.0 + (i % 2) * 24.0
		while x < w:
			var l := maxf(x, 2.0)
			var r := minf(x + 45.0, w - 2.0)
			if r > l:
				b.draw_rect(Rect2(l, y, r - l, 19), Color(wall.lightened(0.05 + 0.03 * ((i + int(x)) % 3)), 0.8))
			x += 48.0
		y += 22.0
		i += 1
	b.glow(Vector2(34, 58), 110, 90, Color(1.0, 0.65, 0.3, 0.4))
	b.draw_line(Vector2(26, 74), Vector2(34, 56), Color(0.3, 0.2, 0.14), 5.0)
	b.draw_colored_polygon(PackedVector2Array([Vector2(28, 58), Vector2(41, 58), Vector2(35, 38)]), Color(1.0, 0.75, 0.35))


## Stufe zum Hinausklettern (ihre Fläche: ObjectData._cellar) und die Truhe.
func _paint_chest() -> void:
	if _left > 0:
		return
	var b := MeshBrush.new()
	var d := ObjectData.CELLAR_DEPTH
	var wall := edge.darkened(0.3)
	b.block(Rect2(0, d * 0.5, 70, 13), -Deep.PLANK, Deep.PLANK, wall.lightened(0.2), wall)
	Treasure.paint(b, _chest(), _opened, _open_t)
	b.commit(_chest_art)


func _paint_slab() -> void:
	var w := ObjectData.CELLAR_W
	var half := Deep.HALF + 60.0
	var b := MeshBrush.new()
	var stone := edge.darkened(0.25)
	if _left <= 0:
		if _break_t >= 1.0:
			return
		# Sie stürzt hinab.
		for i in 24:
			var k := _break_t
			var at := Vector3(18 + (i % 6) * w / 6.0, 12 + k * k * 420.0 + (i % 3) * 20.0 * k, -half + (i / 6 + 0.5) * half * 0.5)
			b.ball(at, Vector3(w / 13.0, 12, half * 0.2) * (1.0 - k * 0.5), stone.lightened(0.05 * (i % 3)))
		b.commit(_pieces)
		return
	var n := 4
	for i in n:
		for k in 5:
			var z0 := -half + 2.0 * half * k / 5.0
			b.block(Rect2(i * w / n + 1, (i + k) % 2 - 3, w / n - 2, THICK), z0 + 1.5, z0 + 2.0 * half / 5.0 - 1.5, stone.lightened(0.07 * ((i * 3 + k) % 3)), stone.darkened(0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 77 + 3
	for i in 14 + (HITS - _left) * 12:
		var p := Vector3(rng.randf_range(12, w - 12), -0.5, rng.randf_range(-Deep.HALF, Deep.HALF))
		for k in 3:
			var q := p + Vector3(rng.randf_range(-26, 26), 0, rng.randf_range(-26, 26))
			q.x = clampf(q.x, 4.0, w - 4.0)
			b.pole(p, q, 2.4 - k * 0.5, Color(0.05, 0.03, 0.06))
			p = q
	b.commit(_pieces)
