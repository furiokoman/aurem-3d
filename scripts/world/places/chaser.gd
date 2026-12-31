extends "res://scripts/world/places/place.gd"
## Die Maske jagt, wer durch diese Strecke läuft, dem Weg `way` nach, bis man
## hindurch ist. Sie ist etwas langsamer als ein Läufer. Holt sie einen
## ein, beißt sie und stößt ihn weiter; sie tötet nie.

const SPEED := 268.0
const BITE := 0.07
const PAUSE := 2.2           # at the start, and after a bite

var _way: Array = []
var _long := PackedFloat32Array()
var _k := 0.0
var _on := false
var _over := false
var _wait := PAUSE
var _art: Paint
var _jaw := 0.0
var _here := Vector3.ZERO


func _build() -> void:
	_way = place.way
	_long.append(0.0)
	for i in _way.size() - 1:
		_long.append(_long[-1] + _way[i].distance_to(_way[i + 1]))
	_art = Paint.new()
	_art.draw.connect(func() -> void:
		var b := MeshBrush.new()
		_paint(b)
		b.commit(_art))
	_art.set_meta("most", 42.0)
	_art.visible = false
	get_parent().add_child.call_deferred(_art)


func _spot(k: float) -> Vector3:
	for i in _way.size() - 1:
		if k <= _long[i + 1] or i == _way.size() - 2:
			return (_way[i] as Vector3).lerp(_way[i + 1], clampf((k - _long[i]) / maxf(_long[i + 1] - _long[i], 1.0), 0.0, 1.0))
	return _way[-1]


## Wie weit auf der Strecke ist dieser Ort?
func _progress(p: Vector3) -> float:
	var best := 0.0
	var best_d := INF
	for i in _way.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(p, _way[i], _way[i + 1])
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = _long[i] + q.distance_to(_way[i])
	return best if best_d < 1.4e6 else -1.0


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or _over:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var now := _progress(p.spot()) if p and p.is_alive() else -1.0
	if MapGen.won.has(int(place.until) - 1) or now >= _long[-1] - 60.0:
		_over = _on or _over
		now = -1.0
	if now < 120.0 and not _on or now < 0.0:
		_art.visible = false
		_on = false
		return
	_t += delta
	if not _on:
		_on = true
		_wait = PAUSE
		_k = now - 900.0
		Sfx.play("warning", 0.6)
	_wait -= delta
	var gap := now - _k
	if _wait <= 0.0:
		# Far behind it hurries, so it never gets lost.
		_k += SPEED * (1.6 if gap > 800.0 else 1.0) * delta
	_jaw = lerpf(_jaw, clampf(1.0 - gap / 500.0, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	var at_now := _spot(_k) + Vector3(0, -130.0 + sin(_t * 3.0) * 22.0, 0)
	_here = at_now if not _art.visible else _here.lerp(at_now, 1.0 - exp(-6.0 * delta))
	var to := _spot(_k + 200.0) - _spot(_k)
	if _wait <= 0.0 and gap < 90.0:
		_wait = PAUSE
		_k -= 300.0
		var dir := Vector2(to.x, to.z).normalized()
		_bite(p, BITE, dir * 560.0, 420.0)
	_art.position = Vector2(_here.x, _here.y)
	_art.depth = _here.z
	if to.length() > 1.0:
		_art.lane = Vector2(-to.z, to.x).normalized()
	_art.visible = true
	_art.redraw()
	if Engine.get_physics_frames() % 8 == 0 and View.on:
		View.place.ruins.strike(MapGen.to_m(_here), 2.4, 2.0, Vector3(to.x, 0, to.z).normalized() * 6.0, get_instance_id())


## Das Gesicht zeigt dorthin, wohin gejagt wird (die Tafel steht quer).
func _paint(b: MeshBrush) -> void:
	var red := Color(1.0, 0.25, 0.2)
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.5, 1.5))
	b.glow_at(Vector3(0, 0, -30), 330, Color(0.75, 0.08, 0.1, 0.35))
	for i in 14:
		var k := fmod(_t * 0.6 + i / 14.0, 1.0)
		b.ball(Vector3(sin(i * 2.3 + _t) * 130.0, cos(i * 1.7 + _t * 0.8) * 90.0, 60.0 + 380.0 * k), Vector3.ONE * (90.0 * (1.0 - k) + 14.0), Color(0.05, 0.02, 0.05, 0.6 * (1.0 - k)))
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
		var eye := Vector2(s * 34, -44 - o)
		b.draw_colored_polygon(PackedVector2Array([eye + Vector2(-20, 6 if s > 0.0 else -12), eye + Vector2(20, -12 if s > 0.0 else 6), eye + Vector2(12, 16), eye + Vector2(-12, 16)]), Color(0.06, 0.02, 0.04))
		for z: float in [-46.0, 46.0]:
			b.glow_at(Vector3(eye.x, eye.y, z), 34, Color(red, 0.7))
			b.ball(Vector3(eye.x, eye.y, z), Vector3(6, 6, 6), Color(1.0, 0.75, 0.5))
		b.pole(Vector3(s * 52, -92 - o, 0), Vector3(s * 92, -150 - o, 12), 13.0, bone.darkened(0.3))
		b.pole(Vector3(s * 92, -150 - o, 12), Vector3(s * 84, -196 - o, 20), 7.0, bone.darkened(0.45))
	b.draw_set_transform(Vector2.ZERO)
