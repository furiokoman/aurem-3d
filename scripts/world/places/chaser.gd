extends "res://scripts/world/places/place.gd"
## The mask that hunts whoever runs through this stretch, until one
## is through or the group at its end (number `until`) is beaten. It is a bit slower than a runner. When it catches one
## it bites and shoves him on; it never kills.

const SPEED := 262.0
const BITE := 0.07
const PAUSE := 2.2           # at the start, and after a bite

var _x := 0.0
var _y := 0.0
var _on := false
var _over := false
var _wait := PAUSE
var _dir := 1.0
var _art: Node2D
var _jaw := 0.0


func _build() -> void:
	_dir = float(place.dir)
	_x = x0 if _dir > 0.0 else x1
	_y = y - 110.0
	_art = _layer(6, _paint)
	_art.visible = false
	_art.lane = Vector2(0, 1) if _dir > 0.0 else Vector2(0, -1)
	_art.set_meta("most", 42.0)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	var p := _me(60.0) if not _over and not MapGen.won.has(int(place.until) - 1) else null
	if p == null:
		# Out at the far end: it gives up on this stretch.
		if _on:
			var who := get_tree().get_first_node_in_group("player") as Node2D
			_over = who != null and (who.global_position.x > x1 if _dir > 0.0 else who.global_position.x < x0)
		_art.visible = false
		_on = false
		return
	_t += delta
	if not _on:
		_on = true
		_wait = PAUSE
		_x = p.global_position.x - _dir * 620.0
		_y = p.global_position.y - 90.0
		if int(place.after) == 0 or randf() < 0.4:
			Sfx.play("warning", 0.6)
	_wait -= delta
	var gap: float = (p.global_position.x - _x) * _dir
	if _wait <= 0.0:
		# Far behind it hurries, so it never gets lost.
		_x += _dir * SPEED * (1.5 if gap > 640.0 else 1.0) * delta
	_y = lerpf(_y, p.global_position.y - 90.0 + sin(_t * 3.0) * 22.0, 1.0 - exp(-2.5 * delta))
	_jaw = lerpf(_jaw, clampf(1.0 - gap / 420.0, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	if _wait <= 0.0 and gap < 70.0 and absf(p.global_position.y - 60.0 - _y) < 190.0:
		_wait = PAUSE
		_x -= _dir * 260.0
		if not p.invulnerable:
			_sting(p, BITE)
			p.throw_way(Vector2(_dir * 520.0, -420.0))
			p.env_push = _dir * 260.0
			p.env_push_t = 0.4
			GameFeel.shake(7.0)
			Sfx.play("hurt")
	_art.position = Vector2(_x, _y)
	_art.depth = lerpf(_art.depth, p.depth, 1.0 - exp(-2.5 * delta))
	_art.visible = true
	_art.redraw()


## Das Gesicht zeigt dorthin, wohin gejagt wird (die Tafel steht quer).
func _paint(b: MeshBrush) -> void:
	var red := Color(1.0, 0.25, 0.2)
	b.glow_at(Vector3(0, 0, -30), 250, Color(0.75, 0.08, 0.1, 0.35))
	for i in 12:
		var k := fmod(_t * 0.6 + i / 12.0, 1.0)
		b.ball(Vector3(sin(i * 2.3 + _t) * 80.0, cos(i * 1.7 + _t * 0.8) * 70.0, 60.0 + 280.0 * k), Vector3.ONE * (66.0 * (1.0 - k) + 14.0), Color(0.05, 0.02, 0.05, 0.6 * (1.0 - k)))
	var o := 26.0 * _jaw
	var bone := Color(0.93, 0.89, 0.82)
	b.draw_polygon(PackedVector2Array([Vector2(-70, -84 - o), Vector2(-34, -112 - o), Vector2(34, -112 - o), Vector2(70, -84 - o), Vector2(80, -40 - o), Vector2(58, 18 - o), Vector2(-58, 18 - o), Vector2(-80, -40 - o)]),
		PackedColorArray([bone.darkened(0.15), bone, bone, bone.darkened(0.15), bone, bone.darkened(0.1), bone.darkened(0.1), bone]))
	b.draw_polygon(PackedVector2Array([Vector2(-54, 26 + o), Vector2(54, 26 + o), Vector2(30, 84 + o), Vector2(-30, 84 + o)]),
		PackedColorArray([bone.darkened(0.12), bone.darkened(0.12), bone.darkened(0.3), bone.darkened(0.3)]))
	for i in 5:
		var tx := -44.0 + 22.0 * i
		b.draw_colored_polygon(PackedVector2Array([Vector2(tx - 10, 14 - o), Vector2(tx + 10, 14 - o), Vector2(tx, 40 - o)]), bone.lightened(0.3))
		b.draw_colored_polygon(PackedVector2Array([Vector2(tx - 10, 32 + o), Vector2(tx + 10, 32 + o), Vector2(tx, 6 + o)]), bone.lightened(0.1))
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * 34, -44 - o)
		b.draw_colored_polygon(PackedVector2Array([at + Vector2(-20, 6 if s > 0.0 else -12), at + Vector2(20, -12 if s > 0.0 else 6), at + Vector2(12, 16), at + Vector2(-12, 16)]), Color(0.06, 0.02, 0.04))
		for z: float in [-46.0, 46.0]:
			b.glow_at(Vector3(at.x, at.y, z), 34, Color(red, 0.7))
			b.ball(Vector3(at.x, at.y, z), Vector3(6, 6, 6), Color(1.0, 0.75, 0.5))
		b.draw_line(Vector2(s * 12, -108 - o), Vector2(s * 20, 10 - o), red.darkened(0.25), 6.0)
		# Hörner
		b.pole(Vector3(s * 52, -92 - o, 0), Vector3(s * 92, -150 - o, 12), 13.0, bone.darkened(0.3))
		b.pole(Vector3(s * 92, -150 - o, 12), Vector3(s * 84, -196 - o, 20), 7.0, bone.darkened(0.45))
