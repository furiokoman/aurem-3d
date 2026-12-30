extends "res://scripts/world/objects/map_object.gd"
## A heavy trunk on two ropes. A hit sets it swinging, and it sweeps away
## every enemy in its path. More hits keep it going.

const SIZE := Vector2(156, 34)
const REST := 62.0          # height of its middle above the ground
const PULL := 9.5           # gravity / rope length
const PUSH := 3.5
const AGAIN := 0.45         # seconds until it hits the same enemy again

var _angle := 0.0
var _speed := 0.0
var _hit := {}              # enemy -> time of the last hit
var _clock := 0.0


func _at() -> Vector2:
	var l := ObjectData.LOG_ROPE
	return Vector2(sin(_angle) * l, -REST - l + cos(_angle) * l)


func hit_rect() -> Rect2:
	# In 3D hängt der Stamm quer zum Weg.
	var size := SIZE if Deep.flat else Vector2(84, 40)
	return Rect2(global_position + _at() - size * 0.5, size).grow(6.0)


func trigger(dir: float, heavy: bool) -> void:
	_cool = 0.3
	_speed = clampf(_speed + dir * PUSH * (1.25 if heavy else 1.0), -4.6, 4.6)
	Sfx.play("hit", 0.55)
	GameFeel.shake(3.0)


func _tick(delta: float) -> void:
	if absf(_speed) < 0.02 and absf(_angle) < 0.01:
		return
	_clock += delta
	_speed += -PULL * sin(_angle) * delta
	_speed *= 1.0 - 0.45 * delta
	_angle += _speed * delta
	if absf(_speed) > 0.8:
		var r := hit_rect()
		for e in foes():
			if _clock - float(_hit.get(e, -9.0)) > AGAIN and off(e) < 95.0 and r.intersects(e.hurtbox_rect()):
				_hit[e] = _clock
				hurt(e, ObjectData.SHARE.log * clampf(absf(_speed) / 3.0, 0.4, 1.1), Vector2(signf(_speed) * 720.0, -260.0))
				GameFeel.hitstop(0.05)
				GameFeel.shake(5.0)
				Sfx.play("hit", 0.6)
	_glint.position = _at() + Vector2(0, REST)
	redraw()


func _paint(b: MeshBrush) -> void:
	var l := ObjectData.LOG_ROPE
	var wood := Color(0.44, 0.31, 0.2).lerp(ground, 0.2)
	var top := -REST - l
	# Das Gestell; der Stamm hängt quer darin und fegt den Weg entlang.
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			b.pole(Vector3(q * 66, 0, s * 122), Vector3(0, top - 6, s * 100), 8.0, wood.darkened(0.2))
		b.pole(Vector3(-34, top * 0.5, s * 111), Vector3(34, top * 0.5, s * 111), 5.0, wood.darkened(0.3))
	b.pole(Vector3(0, top - 6, -132), Vector3(0, top - 6, 132), 9.0, wood)
	var at := _at()
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(0, top - 4, s * 54), Vector3(at.x, at.y - 12, s * 54), 2.4, Color(0.7, 0.57, 0.37))
	b.pole(Vector3(at.x, at.y, -84), Vector3(at.x, at.y, 84), 18.0, wood.lightened(0.2))
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(at.x, at.y, s * 54 - 7.0), Vector3(at.x, at.y, s * 54 + 7.0), 20.0, Color(0.7, 0.57, 0.37))
		b.pole(Vector3(at.x, at.y, s * 84), Vector3(at.x, at.y, s * 86), 15.0, wood.lightened(0.42))
		b.pole(Vector3(at.x, at.y, s * 86), Vector3(at.x, at.y, s * 87.5), 8.0, wood.lightened(0.15))
