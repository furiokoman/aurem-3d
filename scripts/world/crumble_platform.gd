extends StaticBody2D
## Brittle roof / rotten plank (Ascheheim). Holds for a moment when someone
## stands on it, shakes, then breaks away and comes back a little later.
## Players and enemies both set it off. Every client runs its own (a guest
## sees an enemy drop a moment after the host does).

const HOLD := 0.55       # standing time before it gives way
const GONE := 3.2        # how long it stays broken
const BACK := 0.5        # fading back in

var rect := Rect2()
var body_color := Color(0.4, 0.3, 0.3)
var edge_color := Color(0.6, 0.5, 0.5)
## Floating rock instead of a roof: a tapering underside.
var island := false
## Tiled roof of a house (RegionArt draws the house below).
var roof := false

var _shape: CollisionShape2D
var _load := 0.0
var _gone := 0.0
var _fall := 0.0
var _art: Node2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	position = rect.position
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	_shape.shape = r
	_shape.position = rect.size * 0.5
	_shape.one_way_collision = true
	add_child(_shape)
	_art = Paint.new()
	_art.draw.connect(_paint)
	add_child(_art)


func _stood_on() -> bool:
	var top := rect.position.y
	for group in ["player", "bots", "remote_player", "enemies"]:
		for n in get_tree().get_nodes_in_group(group):
			if not (n is CharacterBody2D) or not (n.puppet_floor if n.get("puppet") else n.is_on_floor()):
				continue
			var p: Vector2 = n.global_position
			if absf(p.y - top) < 5.0 and p.x > rect.position.x - 6.0 and p.x < rect.end.x + 6.0:
				return true
	return false


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if _gone > 0.0:
		_gone -= delta
		_fall += delta
		if _gone <= 0.0:
			_shape.set_deferred("disabled", false)
			_load = 0.0
		_art.redraw()
		return
	if _stood_on():
		_load += delta
		if _load >= HOLD:
			_gone = GONE
			_fall = 0.0
			_shape.set_deferred("disabled", true)
			Sfx.play("hit", 0.6)
			GameFeel.hit_spark(global_position + rect.size * 0.5, 1.0, edge_color, 1.4)
		_art.redraw()
	elif _load > 0.0:
		_load = maxf(0.0, _load - delta * 0.5)
		_art.redraw()


func _paint() -> void:
	var b := MeshBrush.new()
	var size := rect.size
	var w := Deep.PLANK
	var a := 1.0
	_art.position = Vector2.ZERO
	if _gone > BACK:
		# Die Stücke fallen.
		var k := _fall
		if k > 1.3:
			return
		for i in 5:
			for n in 4:
				var at := Vector3((i + 0.5) * size.x / 5.0, size.y * 0.5 + k * k * 520.0 + ((i * 3 + n) % 5) * 14.0 * k, -w + (n + 0.5) * w * 0.5)
				b.ball(at, Vector3(size.x / 11.0, size.y * 0.6, w / 4.4) * maxf(0.05, 1.0 - k * 0.7), body_color.darkened(0.06 * ((i + n) % 3)))
		b.commit(_art)
		return
	if _gone > 0.0:
		a = 1.0 - _gone / BACK
	elif _load > 0.0:
		_art.position = Vector2(sin(_load * 70.0) * 3.0 * (_load / HOLD), 0)
	if a < 1.0:
		_art.position.y = (1.0 - a) * 60.0
	if island:
		for i in 5:
			var r := 1.0 - i * 0.17
			b.block(Rect2(size.x * 0.5 * (1.0 - r), size.y + i * 11.0, size.x * r, 12), -w * r, w * r, body_color.darkened(0.12 + 0.07 * i), body_color.darkened(0.18 + 0.07 * i))
	else:
		for x: float in [14.0, size.x - 14.0]:
			b.pole(Vector3(x, size.y + 6, -w + 6.0), Vector3(x, size.y + 6, w - 6.0), 6.0, body_color.darkened(0.35))
	# Platten mit Lücken: so erkennt man das brüchige Dach.
	var n := maxi(3, int(size.x / 44.0))
	for i in n:
		for k in 6:
			var z0 := -w + 2.0 * w * k / 6.0
			var dip := float((i * 5 + k * 3) % 4)
			b.block(Rect2(i * size.x / n + 2.0, dip, size.x / n - 4.0, size.y - dip), z0 + 2.0, z0 + 2.0 * w / 6.0 - 2.0, edge_color.darkened(0.1 * ((i + k) % 3)), body_color.darkened(0.08 * ((i + k) % 2)))
	var crack := Color(0.06, 0.04, 0.05)
	for i in int(size.x / 26.0):
		var p := Vector3(12.0 + i * 26.0, -0.6, sin(i * 2.7) * w * 0.7)
		b.pole(p, p + Vector3(14, 0, 22), 2.0, crack)
		b.pole(p + Vector3(14, 0, 22), p + Vector3(4, 0, 48), 1.5, crack)
	b.commit(_art)
