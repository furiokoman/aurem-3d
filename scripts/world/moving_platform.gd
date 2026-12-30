extends AnimatableBody2D
## Crane platform (Nebelhafen): a one-way platform that travels back and
## forth over a pit, hanging on chains. Its position comes from MapClock,
## so it is the same for every player in co-op.

var rect := Rect2()
## How far it travels from its start (x and / or y).
var travel := Vector2(200, 0)
var period := 6.0
var phase := 0.0
## "crane" (planks on chains), "shade" (a cloth on kites) or "island" (a drifting rock of the rift).
var look := "crane"
var body_color := Color(0.3, 0.3, 0.35)
var edge_color := Color(0.6, 0.6, 0.7)


func _ready() -> void:
	add_to_group("movers")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	z_index = -1
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	shape.shape = r
	shape.position = rect.size * 0.5
	shape.one_way_collision = true
	add_child(shape)
	var art := Paint.new()
	art.draw.connect(_paint.bind(art))
	add_child(art)
	position = _pos()


func _pos() -> Vector2:
	var k := 0.5 - 0.5 * cos((MapClock.now() / period + phase) * TAU)
	return rect.position + travel * k


## Where it is right now.
func box() -> Rect2:
	return Rect2(position, rect.size)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	position = _pos()


func _paint(art: Node2D) -> void:
	var b := MeshBrush.new()
	var size := rect.size
	var w := Deep.PLANK
	match look:
		"island":
			for i in 5:
				var r := 1.0 - i * 0.17
				b.block(Rect2(size.x * 0.5 * (1.0 - r), size.y - 4.0 + i * 12.0, size.x * r, 13), -w * r, w * r, body_color.darkened(0.08 * i), body_color.darkened(0.12 + 0.07 * i))
			b.block(Rect2(0, 0, size.x, size.y), -w, w, edge_color, body_color.lightened(0.05))
			# Leuchtet von unten: diese hier bewegt sich.
			b.ball(Vector3(size.x * 0.5, size.y + 66, 0), Vector3(12, 20, 12), Color(0.8, 0.62, 1.0))
			b.glow(Vector2(size.x * 0.5, size.y + 66), 90, 90, Color(0.7, 0.5, 1.0, 0.5))
		"shade":
			# Ein breites Tuch, das vier Drachen tragen.
			var n := 8
			for k in n:
				var c := Color(0.8, 0.34, 0.28) if k % 2 == 0 else Color(0.93, 0.78, 0.54)
				b.block(Rect2(size.x * k / n, 0, size.x / n, 12), -w, w, c.lightened(0.06), c)
				for z: float in [-w, w]:
					b.tri(Vector3(size.x * (k + 0.5) / n, 34, z), Vector3(size.x * k / n, 12, z), Vector3(size.x * (k + 1) / n, 12, z), Color(c, 0.89), Color(c, 0.89))
			for s: float in [0.12, 0.88]:
				for z: float in [-w + 16.0, w - 16.0]:
					var at := Vector3(size.x * s, -170.0, z)
					b.pole(Vector3(size.x * s, 0, z), at, 1.6, Color(0.8, 0.7, 0.5))
					b.quad(at + Vector3(0, -52, 0), at + Vector3(12, 0, -34), at + Vector3(0, 44, 0), at + Vector3(12, 0, 34), Color(0.93, 0.5, 0.34))
					b.pole(at + Vector3(0, -52, 0), at + Vector3(0, 44, 0), 2.0, Color(0.5, 0.36, 0.22))
		_:
			var wood := Color(0.46, 0.35, 0.24)
			var iron := Color(0.5, 0.52, 0.56)
			var n := maxi(4, int(size.x / 28.0))
			for i in n:
				b.block(Rect2(i * size.x / n + 1.0, 0, size.x / n - 2.0, size.y), -w, w, wood.lightened(0.12 + 0.05 * (i % 3)), wood)
			for z: float in [-w + 14.0, w - 14.0]:
				b.block(Rect2(-4, size.y - 2, size.x + 8, 9), z - 7.0, z + 7.0, iron, iron.darkened(0.2))
				for x: float in [8.0, size.x - 8.0]:
					b.pole(Vector3(x, 0, z), Vector3(size.x * 0.5, -300, 0), 2.2, iron)
			# Kette hinauf zum Kran, weit oben.
			b.pole(Vector3(size.x * 0.5, -300, 0), Vector3(size.x * 0.5, -1300, 0), 3.6, iron)
			b.ball(Vector3(size.x * 0.5, -300, 0), Vector3(9, 12, 9), iron.lightened(0.1))
	b.commit(art)
