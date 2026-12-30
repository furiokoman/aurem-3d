extends "res://scripts/world/objects/map_object.gd"
## A chest walled up behind cracked stone. Three hits, or one heavy one, and
## it lies open. Counts as a secret of the stage.

const Treasure := preload("res://scripts/world/objects/treasure.gd")
const HITS := 3

var _left := HITS
var _opened := false
var _open_t := 0.0


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-46, -84), Vector2(92, 84))


func can_use() -> bool:
	return _left > 0 and _cool <= 0.0


func is_open() -> bool:
	return _left <= 0


func trigger(dir: float, heavy: bool) -> void:
	if _left <= 0:
		return
	_cool = 0.2
	_left -= HITS if heavy else 1
	Sfx.play("hit", 0.5)
	if _left <= 0:
		Sfx.play("explosion", 1.0)
		GameFeel.shake(5.0)
		GameFeel.hit_spark(global_position + Vector2(0, -40), dir, edge, 2.2)
	redraw()


func _tick(delta: float) -> void:
	if _left > 0:
		return
	if _opened:
		if _open_t < 1.0:
			_open_t += delta
			redraw()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_alive() and Deep.dist(player, self) < 62.0:
		_opened = true
		Treasure.give(player, global_position, id, true)


func _paint(b: MeshBrush) -> void:
	if _left <= 0:
		Treasure.paint(b, Vector2.ZERO, _opened, _open_t)
		return
	var c := ground.lightened(0.28)
	for i in 9:
		var a := i * 2.4 + id
		var low := i < 6
		var r := 34.0 if low else 15.0
		b.ball(Vector3(cos(a) * r, -18.0 if low else -48.0, sin(a) * r), Vector3(27, 23, 26), c.darkened(0.07 * (i % 4)))
	# Risse: je öfter getroffen, desto mehr.
	for i in (HITS - _left) * 4 + 5:
		var a := i * 1.7 + id
		var p := Vector3(cos(a) * 46.0, -44.0, sin(a) * 46.0)
		b.pole(p, p + Vector3(cos(a + 1.0) * 7.0, 14, sin(a + 1.0) * 7.0), 2.0, c.darkened(0.7))
		b.glow_at(p, 16, Color(1.0, 0.8, 0.4, 0.4))
