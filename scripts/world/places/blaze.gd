extends "res://scripts/world/places/place.gd"
## A room that catches fire once the group before number `after` is beaten. The flames eat their
## way from one end to the other (`dir`) and drive everyone out. They sting,
## but never kill.

const SPEED := 90.0
const BURN := 0.012

var _front := 0.0            # how far the fire has come
var _tick := 0.0
var _fire: Node2D
var _dir := 1.0


func _build() -> void:
	_dir = float(place.get("dir", 1))
	_fire = _layer(3, _paint_fire)
	_layer(-2, _paint_char)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not MapGen.reached(place):
		return
	if _front == 0.0 and _awake():
		Sfx.play("explosion", 0.7)
	_front = minf(_front + SPEED * delta, x1 - x0 - 330.0)
	if not _awake():
		return
	_t += delta
	_fire.redraw()
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	var p := _me()
	if p and p.global_position.y > y - 100.0 and p.global_position.y < y + 10.0:
		var way: float = p.global_position.x - x0 if _dir > 0.0 else x1 - p.global_position.x
		if way < _front - 40.0:
			_sting(p, BURN)
			GameFeel.spark_at(p, p.global_position + Vector2(0, -40), 0.0, Color(1.0, 0.5, 0.15), 0.9)


func _paint_char(_b: MeshBrush) -> void:
	pass


func _paint_fire(b: MeshBrush) -> void:
	if _front <= 0.0:
		return
	var h := float(place.h)
	var n := int(_front / 40.0)
	for i in n:
		var px: float = x0 + i * 40.0 + 14.0 if _dir > 0.0 else x1 - i * 40.0 - 14.0
		var near := clampf((_front - i * 40.0) / 160.0, 0.2, 1.0)
		var dense := 5 if i > n - 7 else 2      # vorn dicht, dahinter glimmt es
		for k in dense:
			var z := (_dice(i * 3.7 + k * 1.3) - 0.5) * 2.0 * (Deep.HALF + 20.0)
			var fl := (0.7 + 0.3 * sin(_t * 9.0 + i * 1.9 + k)) * near
			var tall := (64.0 + 70.0 * absf(sin(i * 2.3 + k))) * fl
			var lean := sin(_t * 6.0 + i + k) * 9.0
			_flame(b, Vector2(px, y + 2), 24.0, tall, Color(1.0, 0.38, 0.1, 0.8), lean, z)
			_flame(b, Vector2(px, y + 2), 12.0, tall * 0.6, Color(1.0, 0.82, 0.35, 0.89), lean * 0.6, z)
		if i % 3 == 0:
			# An den Balken der Wände hinauf.
			for s: float in [-1.0, 1.0]:
				_flame(b, Vector2(px, y - 20.0), 26.0, (h * 0.5 + 60.0 * sin(_t * 5.0 + i)) * near, Color(1.0, 0.42, 0.12, 0.6), sin(_t * 6.0 + i) * 12.0, s * (Deep.HALF + 30.0))
			b.glow(Vector2(px, y - 60), 170, 170, Color(1.0, 0.45, 0.12, 0.2 * near))
	b.block(Rect2(x0 if _dir > 0.0 else x1 - _front, y - h, _front, 90), -Deep.HALF - 30.0, Deep.HALF + 30.0, Color(0.05, 0.03, 0.03, 0.55), Color(0.05, 0.03, 0.03, 0.0))
