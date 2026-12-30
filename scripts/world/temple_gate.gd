extends Paint
## Wooden temple gate of the prologue. Closed it is a wall up to the sky; it
## opens when the lesson before it is done, or bursts (Mahlstrom).

const HALF := 34.0
const H := 210.0

var _open := 0.0
var _opening := false
var _burst := false
var _body: StaticBody2D


func _ready() -> void:
	z_index = -1
	_body = StaticBody2D.new()
	_body.collision_layer = Deep.SOLID
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 3000)
	shape.shape = rect
	shape.position = Vector2(0, -1500)
	_body.add_child(shape)
	add_child(_body)
	redraw()


func open(burst := false, at_once := false) -> void:
	if _opening:
		return
	_opening = true
	_burst = burst
	_body.queue_free()
	if at_once:
		_open = 1.0
	elif burst:
		Sfx.play("explosion", 0.9)
		GameFeel.shake(8.0)
		for i in 4:
			GameFeel.hit_spark(global_position + Vector2(0, -30 - i * 40), 1.0, Color(0.7, 0.5, 0.3), 1.8)
	else:
		Sfx.play("swing", 0.5)


func _process(delta: float) -> void:
	if _opening and _open < 1.0:
		_open = minf(1.0, _open + delta * (4.0 if _burst else 1.4))
		redraw()


## Das Tor steht quer über dem Weg: zwei Pfosten, zwei Dächer übereinander,
## dazwischen die Schiebetür.
func _draw() -> void:
	var b := MeshBrush.new()
	var red := Color(0.72, 0.24, 0.18)
	var wood := Color(0.44, 0.31, 0.21)
	var w := Deep.HALF + 20.0
	if _burst and _open > 0.0:
		for i in 9:
			var k := _open
			var z := -w * 0.8 + i * w * 0.2
			var at := Vector3(30.0 + (i * 47) % 110 * k, -7.0 - 60.0 * sin(k * PI) - (1.0 - k) * (20.0 + (i * 53) % 150), z)
			var turn := Vector3(cos(i * 1.9 + k * 2.0), 0.0, sin(i * 1.9 + k * 2.0)) * 42.0
			b.pole(at - turn, at + turn, 7.0, wood.darkened(0.08 * (i % 3)))
	elif _open < 1.0:
		var top := -H + 26.0
		var h := (H - 26.0) * (1.0 - _open)
		var n := 12
		for i in n:
			var z0 := -w + 2.0 * w * i / n
			b.block(Rect2(-9, top, 18, h), z0 + 1.5, z0 + 2.0 * w / n - 1.5, wood.darkened(0.07 * (i % 3)))
		for y: float in [0.22, 0.75]:
			b.block(Rect2(-13, top + h * y - 7.0, 26, 14), -w, w, wood.darkened(0.45))
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(0, 0, s * w), Vector3(0, -H - 14.0, s * w), 17.0, red)
		b.pole(Vector3(0, 0, s * w), Vector3(0, -16, s * w), 23.0, Color(0.42, 0.4, 0.42))
	b.block(Rect2(-9, -H + 20.0, 18, 14), -w - 30.0, w + 30.0, red.darkened(0.12))
	b.block(Rect2(-17, -H - 16.0, 34, 18), -w - 60.0, w + 60.0, red)
	b.block(Rect2(-26, -H - 27.0, 52, 11), -w - 78.0, w + 78.0, Color(0.22, 0.2, 0.26))
	b.commit(self)
