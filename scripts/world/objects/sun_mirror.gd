extends "res://scripts/world/objects/map_object.gd"
## A big sun mirror. A hit turns it that way, and it throws a beam of
## sunlight along the ground that burns whoever stands in it.

const REST := 10.0
const LASTS := 1.2
const EVERY := 0.18
const HEIGHT := 64.0        # of the beam above the ground
const THICK := 58.0

var _dir := 1.0
var _turn := 0.0            # -1 .. 1, where the disc faces
var _beam := 0.0            # seconds left
var _next := 0.0


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-34, -112), Vector2(68, 112))


func trigger(dir: float, _heavy: bool) -> void:
	_cool = REST
	_dir = dir
	_beam = LASTS
	_next = 0.12
	Sfx.play("beam", 1.35)


func _tick(delta: float) -> void:
	if _beam <= 0.0 and is_equal_approx(_turn, _dir if _cool > 0.0 else 0.0):
		return
	_turn = move_toward(_turn, _dir if _cool > 1.0 else 0.0, delta * 9.0)
	_beam = maxf(0.0, _beam - delta)
	_next -= delta
	if _beam > 0.0 and _next <= 0.0:
		_next = EVERY
		var x := global_position.x + (0.0 if _dir > 0.0 else -ObjectData.MIRROR_LENGTH)
		var r := Rect2(x, global_position.y - HEIGHT - THICK * 0.5, ObjectData.MIRROR_LENGTH, THICK)
		for e in foes():
			if off(e) < 75.0 and r.intersects(e.hurtbox_rect()):
				hurt(e, ObjectData.SHARE.mirror, Vector2(_dir * 90.0, -40.0))
	redraw()


func _paint(b: MeshBrush) -> void:
	var gold := Color(0.93, 0.7, 0.32)
	var stone := ground.lightened(0.3)
	b.lathe(Vector3.ZERO, [[24, -14], [34, 0]], stone)
	b.lathe(Vector3.ZERO, [[9, -40], [15, -12]], stone.darkened(0.1))
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(0, -30, 0), Vector3(0, -68, s * 48), 4.5, gold.darkened(0.3))
	# Die Scheibe dreht sich um die senkrechte Achse in Richtung des Schlags.
	var c := Vector3(0, -68, 0)
	var a := PI * 0.5 * (1.0 - _turn)
	var n := Vector3(cos(a), 0, sin(a))       # wohin sie schaut
	var side := Vector3(-n.z, 0, n.x)
	b.pole(c - n * 5.0, c + n * 3.0, 46.0, gold)
	b.pole(c + n * 3.0, c + n * 5.0, 38.0, Color(1.0, 0.96, 0.82))
	b.pole(c - n * 7.0, c - n * 5.0, 34.0, gold.darkened(0.25))
	for i in 12:
		var t := TAU * i / 12.0
		var d := side * cos(t) + Vector3(0, sin(t), 0)
		b.pole(c + d * 45.0, c + d * 58.0, 3.0, gold.lightened(0.1))
	if _beam > 0.0:
		var k := minf(1.0, _beam * 4.0) * minf(1.0, (LASTS - _beam) * 9.0) * (0.55 if Settings.reduce_flashes else 1.0)
		var far_x := _dir * ObjectData.MIRROR_LENGTH
		b.pole(Vector3(-_dir * 150, -900, -160), c, 20.0, Color(1, 0.92, 0.6, 0.3 * k))
		for band: Array in [[1.0, Color(1.0, 0.72, 0.25, 0.35)], [0.62, Color(1.0, 0.86, 0.45, 0.6)], [0.26, Color(1, 1, 0.92, 0.89)]]:
			var h: float = THICK * 0.5 * float(band[0])
			var col: Color = band[1]
			b.pole(Vector3(0, -HEIGHT, 0), Vector3(far_x, -HEIGHT, 0), h, Color(col, col.a * k))
		b.glow(Vector2(0, -68), 90, 90, Color(1, 0.95, 0.7, 0.8 * k))
