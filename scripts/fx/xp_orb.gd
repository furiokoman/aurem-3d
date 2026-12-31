extends Paint
## XP / essence orb dropped by enemies. Pops out, falls to the ground, and is
## pulled to the player once inside the magnet radius.

signal collected(amount: int)

var amount := 1
## A Glutsplitter instead of essence.
var ember := false
var velocity := Vector2.ZERO
var _t := 0.0
var _pulled := false
var _side := 0.0             # quer zum Weg


func _ready() -> void:
	z_index = 25
	velocity = Vector2(randf_range(-160, 160), randf_range(-420, -260))
	if not Deep.flat:
		_side = randf_range(-160, 160)


func pull() -> void:
	_pulled = true
	_t = maxf(_t, 0.35)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_alive():
		var target: Vector2 = player.global_position + Vector2(0, -45)
		var off := Vector3(target.x - global_position.x, target.y - global_position.y, 0.0 if Deep.flat else player.depth - depth)
		var dist := off.length()
		if _t > 0.35 and (dist < player.stat("magnet") or _pulled):
			_pulled = true
			var v := off.normalized() * (500.0 + _t * 400.0)
			velocity = Vector2(v.x, v.y)
			_side = v.z
			if dist < 24.0:
				collected.emit(amount)
				queue_free()
				return
	if not _pulled:
		velocity.y += 1400.0 * delta
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
		_side = move_toward(_side, 0.0, 200.0 * delta)
		var gy := MapGen.floor_of(Vector3(position.x, position.y - 40.0, depth)) - 10.0
		if position.y > gy and velocity.y > 0.0:
			position.y = gy
			velocity.y = -velocity.y * 0.3
	position += velocity * delta
	depth = 0.0 if Deep.flat else depth + _side * delta
	redraw()


func _draw() -> void:
	var r := 6.0 + minf(amount, 10) * 0.6
	var pulse := 1.0 + sin(_t * 10.0) * 0.15
	if View.drawing == self:
		if ember:
			sketch.glow3(Vector3.ZERO, 34.0 * pulse, Color(EconomyData.EMBER, 0.8))
			sketch.seed3(Vector3.ZERO, Vector3(sin(_t * 3.0) * 0.4, -1, cos(_t * 3.0) * 0.4), 11.0, 6.0, EconomyData.EMBER)
			sketch.seed3(Vector3.ZERO, Vector3(sin(_t * 3.0) * 0.4, -1, cos(_t * 3.0) * 0.4), 8.0, 7.0, Color(1.0, 0.82, 0.5, 0.6))
		else:
			sketch.glow3(Vector3.ZERO, r * 4.0 * pulse, Color(0.4, 1.0, 0.7, 0.7))
			sketch.ball3(Vector3.ZERO, Vector3.ONE * r, Color(0.5, 1.0, 0.75))
			sketch.ball3(Vector3.ZERO, Vector3.ONE * r * 1.25, Color(0.8, 1.0, 0.9, 0.3))
		return
	if ember:
		pen_circle(Vector2.ZERO, 13.0 * pulse, Color(EconomyData.EMBER, 0.2))
		pen_set_transform(Vector2.ZERO, sin(_t * 3.0) * 0.4)
		pen_colored_polygon(PackedVector2Array([Vector2(0, -10), Vector2(6, -1), Vector2(1, 9), Vector2(-6, 2)]), EconomyData.EMBER)
		pen_colored_polygon(PackedVector2Array([Vector2(0, -10), Vector2(1, 9), Vector2(-6, 2)]), Color(1.0, 0.82, 0.5))
		pen_set_transform(Vector2.ZERO)
		return
	pen_circle(Vector2.ZERO, r * 2.0 * pulse, Color(0.4, 1.0, 0.7, 0.2))
	pen_circle(Vector2.ZERO, r, Color(0.5, 1.0, 0.75))
	pen_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.9))
