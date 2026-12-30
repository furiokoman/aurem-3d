extends "res://scripts/world/objects/map_object.gd"
## A cracked wall at the end of a tunnel (MapGen._fork). Behind it lies a
## room nobody can see from outside, with a treasure in it. The node stands
## in the doorway, on the floor; `look` says on which side the room is.

const Treasure := preload("res://scripts/world/objects/treasure.gd")
const HITS := 3
const THICK := 34.0

var _left := HITS
var _dir := -1.0            # from the wall into the room
var _shape: CollisionShape2D
var _cover: Node2D
var _chest_art: Node2D
var _break_t := -1.0
var _opened := false
var _open_t := 0.0


func _ready() -> void:
	super()
	z_index = -1
	_dir = -1.0 if look == "left" else 1.0
	set_meta("relief", "walls")
	_chest_art = Paint.new()
	_chest_art.draw.connect(_paint_chest)
	add_child(_chest_art)
	var body := StaticBody2D.new()
	body.collision_layer = Deep.SOLID
	body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(THICK, _height())
	_shape.shape = r
	_shape.position = Vector2(_dir * THICK * 0.5, -_height() * 0.5)
	body.add_child(_shape)
	add_child(body)
	_cover = Paint.new()
	_cover.z_index = 4
	_cover.draw.connect(_paint_cover)
	add_child(_cover)
	_glint.z_index = 6


static func _height() -> float:
	return MapGen.DEEP - MapGen.SLAB


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-20, -_height() + 40.0), Vector2(40, _height() - 50.0))


func can_use() -> bool:
	return _left > 0 and _cool <= 0.0


func is_open() -> bool:
	return _left <= 0


func trigger(_d: float, heavy: bool) -> void:
	if _left <= 0:
		return
	_cool = 0.2
	_left -= HITS if heavy else 1
	Sfx.play("hit", 0.5)
	if _left <= 0:
		_shape.set_deferred("disabled", true)
		_break_t = 0.0
		_glint.visible = false
		Sfx.play("explosion", 0.9)
		GameFeel.shake(6.0)
		GameFeel.hit_spark(global_position + Vector2(0, -80), _dir, edge, 2.4)
	_cover.redraw()


func chest() -> Vector2:
	return Vector2(_dir * (ObjectData.ROOM_W - 90.0), 0)


func _tick(delta: float) -> void:
	if _break_t >= 0.0 and _break_t < 1.0:
		_break_t += delta
		_cover.redraw()
	if _left > 0:
		return
	if _opened:
		if _open_t < 1.0:
			_open_t += delta
			_chest_art.redraw()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_alive() and player.global_position.distance_to(global_position + chest()) < 62.0 and off(player) < 80.0:
		_opened = true
		Treasure.give(player, global_position + chest(), id, true)


func _paint(b: MeshBrush) -> void:
	var w := ObjectData.ROOM_W
	var h := _height()
	var x := 0.0 if _dir > 0.0 else -w
	var wall := ground.darkened(0.45).lerp(Color(0.35, 0.22, 0.12), 0.25)
	b.grad(Rect2(x, -h, w, h), wall.darkened(0.35), wall)
	# Niches with candles on both sides of a tapestry, the chest on a step.
	for k in 4:
		var nx := x + w * (0.14 + 0.24 * k)
		b.draw_rect(Rect2(nx - 15, -150, 30, 52), wall.darkened(0.5))
		b.draw_rect(Rect2(nx - 18, -98, 36, 5), wall.lightened(0.25))
		b.draw_rect(Rect2(nx - 3, -114, 6, 16), Color(0.9, 0.85, 0.7))
		b.draw_colored_polygon(PackedVector2Array([Vector2(nx - 4, -114), Vector2(nx + 4, -114), Vector2(nx, -128)]), Color(1.0, 0.8, 0.4))
		b.glow(Vector2(nx, -118), 74, 66, Color(1.0, 0.7, 0.35, 0.4))
	var c := chest()
	b.draw_rect(Rect2(c.x - 60, -190, 120, 130), Color(0.55, 0.16, 0.16))
	b.draw_circle(c + Vector2(0, -128), 30, GOLD.darkened(0.15))


func _paint_chest() -> void:
	var b := MeshBrush.new()
	var c := chest()
	for i in 40:
		var a := i * 2.4
		var r := 34.0 + (i * 13) % 46
		b.ball(Vector3(c.x + cos(a) * r, -3.0, sin(a) * r), Vector3(7, 3, 7), GOLD.darkened(0.1 * (i % 3)))
	Treasure.paint(b, c, _opened, _open_t)
	b.commit(_chest_art)


## Until the wall falls the room looks like solid earth.
## Lockeres Mauerwerk quer im Gang; ein wenig Licht fällt hindurch.
func _paint_cover() -> void:
	if _break_t >= 1.0:
		return
	var b := MeshBrush.new()
	var h := _height()
	var half := Deep.HALF + 44.0
	var stone := ground.lerp(edge, 0.4).lightened(0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 71 + 9
	var rows := int(ceilf(h / 34.0))
	var cols := 9
	var k := maxf(_break_t, 0.0)
	for i in rows:
		for n in cols:
			var z0 := -half + 2.0 * half * (n + (0.5 if i % 2 == 1 else 0.0)) / cols
			var z1 := minf(z0 + 2.0 * half / cols, half)
			var y0 := -h + i * h / rows
			var c := stone.darkened(rng.randf_range(0.0, 0.25))
			if _left > 0:
				var out := rng.randf_range(0.0, 5.0)
				b.block(Rect2((0.0 if _dir > 0.0 else -THICK) - out * _dir, y0 + 1, THICK, h / rows - 2), z0 + 1.5, z1 - 1.5, c.lightened(0.1), c)
			else:
				var fly := Vector3(_dir * (15.0 + (120.0 + (i * 37 + n * 23) % 90) * k), minf(y0 + 17.0 + 320.0 * k * k, -4.0), (z0 + z1) * 0.5)
				b.ball(fly, Vector3(15, 14, half / cols) * (1.0 - k * 0.7), c)
	if _left > 0:
		for i in 10 + (HITS - _left) * 9:
			var p := Vector3(-_dir * 5.0, -rng.randf_range(20, h - 10), rng.randf_range(-Deep.HALF, Deep.HALF))
			for n in 3:
				var q := p + Vector3(0, rng.randf_range(4, 22), rng.randf_range(-20, 20))
				b.pole(p, q, 2.4 - n * 0.5, Color(0.04, 0.02, 0.04))
				p = q
		for i in 5:
			b.glow_at(Vector3(-_dir * 8.0, -60.0 - (i * 47) % 100, -140.0 + i * 70.0), 46, Color(1.0, 0.75, 0.35, 0.35))
	b.commit(_cover)
