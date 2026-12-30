extends "res://scripts/world/objects/map_object.gd"
## A crystal that holds the weight of things. A hit turns it off for a
## moment: every enemy around floats up helplessly, then it slams them down.

const REST := 12.0
const FLOATS := 1.0

var _lift := -1.0           # seconds left until the slam
var _held: Array = []
var _wave := 9.0


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-32, -112), Vector2(64, 100))


func trigger(_dir: float, _heavy: bool) -> void:
	_cool = REST
	_lift = FLOATS
	_wave = 0.0
	_held.clear()
	Sfx.play("aura", 1.5)
	var at := global_position + Vector2(0, -60)
	for e in foes():
		if far(e, at) < ObjectData.CRYSTAL_RADIUS:
			_held.append(e)
			stun(e, FLOATS + 0.5)


func _tick(delta: float) -> void:
	_wave += delta
	if _lift > 0.0:
		_lift -= delta
		if rules():
			for e in _held:
				if is_instance_valid(e) and e.ai != e.AI.DEAD and not is_boss(e):
					e.velocity.y = -150.0 * clampf(_lift / FLOATS * 1.6, 0.0, 1.0)
		if _lift <= 0.0:
			_slam()
	if _awake():
		redraw()


func _slam() -> void:
	Sfx.play("explosion", 0.7)
	GameFeel.shake(7.0)
	for e in _held:
		if is_instance_valid(e) and e.ai != e.AI.DEAD:
			hurt(e, ObjectData.SHARE.crystal, Vector2(0, 900))
			GameFeel.spark_at(e, e.global_position, 0.0, Color(0.75, 0.45, 1.0), 1.4)
	_held.clear()


func _paint(b: MeshBrush) -> void:
	var on := 1.0 if _cool <= 0.0 or _lift > 0.0 else 0.35
	var bob := sin(_t * 1.8) * 5.0 - (14.0 if _lift > 0.0 else 0.0)
	var c := Color(0.66, 0.4, 1.0)
	for i in 5:
		var a := TAU * i / 5.0
		b.pole(Vector3(cos(a) * 34, 0, sin(a) * 34), Vector3(cos(a) * 24, -24, sin(a) * 24), 7.0, ground.lightened(0.18))
	b.glow(Vector2(0, -60 + bob), 70, 80, Color(c, 0.35 * on))
	var at := Vector3(0, -60 + bob, 0)
	var turn := _t * 0.7
	for i in 6:
		var a := TAU * i / 6.0 + turn
		var e := TAU * (i + 1) / 6.0 + turn
		var p := at + Vector3(cos(a) * 22, -12, sin(a) * 22)
		var q := at + Vector3(cos(e) * 22, -12, sin(e) * 22)
		var col := c.lerp(Color.WHITE, 0.12 * (i % 3) * on).darkened(0.45 * (1.0 - on))
		b.quad(at + Vector3(0, -46, 0), p, q, at + Vector3(0, -46, 0), col.lightened(0.2 * on))
		b.quad(at + Vector3(0, 42, 0), p, q, at + Vector3(0, 42, 0), col.darkened(0.2))
	for i in 5:
		var a := _t * 1.3 + i * TAU / 5.0
		b.ball(at + Vector3(cos(a) * 40, 8 + sin(a * 2.0) * 6, sin(a) * 40), Vector3(5, 4, 5), ground.lightened(0.35))
	if _lift > 0.0:
		var r := ObjectData.CRYSTAL_RADIUS
		for i in 46:
			var d := r * sqrt(fposmod(i * 0.381, 1.0))
			var y := -fposmod(_t * 340.0 + i * 97.0, 300.0)
			var q := Vector3(cos(i * 2.4) * d, y, sin(i * 2.4) * d)
			b.pole(q, q - Vector3(0, 34, 0), 1.6, Color(c, 0.5))
		ring(b, r, Color(c, 0.6), 6.0)
	if _wave < 0.5:
		ring(b, ObjectData.CRYSTAL_RADIUS * _wave * 2.0, Color(c, 1.0 - _wave * 2.0), 9.0)
