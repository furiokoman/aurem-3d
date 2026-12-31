extends "res://scripts/world/places/place.gd"
## Ein Riss in der Luft: wer hineinläuft, kommt bei `to` heraus. Er öffnet
## sich, wenn die Gruppe vor `after` besiegt ist oder die Gruppen aus `all`.
## back: es geht auch zurück.

const COOL := 1.2
const R := 85.0

var _to := Vector3.ZERO
var _was_open := false
var _art: Paint
static var _last_use := -10.0


func _build() -> void:
	_to = place.to
	_last_use = -10.0
	_was_open = is_open()
	_solid(base, func(m: Mason) -> void:
		var c := m._stone().darkened(0.1)
		m.s.stuff = Surfaces.STONE
		for i in 11:
			var a := PI * i / 10.0
			m.s.box(Vector3(0, 0.2 + sin(a) * 4.4, cos(a) * 3.4), Vector3(0.9 + 0.2 * (i % 2), 1.35, 1.0), c.darkened(0.08 * (i % 3)), Vector3(rad_to_deg(a) - 90.0 + 6.0 * sin(i * 3.0), 0, 0))
		m.s.box(Vector3(0, -0.1, 0), Vector3(2.6, 0.4, 7.4), c.darkened(0.15))
		m.s.stuff = -1)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(1.0, 5.0, 1.0), Vector3(0, 2.0, s * 3.5))
	_art = _layer(_paint_way)


func is_open() -> bool:
	return MapGen.leads_on(place)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	var now := is_open()
	if now != _was_open:
		_was_open = now
		_art.redraw()
		if now and _awake():
			Sfx.play("levelup", 0.7)
	if not now or not _awake():
		return
	_t += delta
	_art.redraw()
	var p := _me(190.0, 260.0)
	if p == null:
		return
	var q := _local(p.spot())
	if absf(q.x) > 45.0 or absf(q.z) > 150.0 or q.y > 40.0 or q.y < -220.0:
		return
	if Engine.get_physics_frames() / 60.0 - _last_use < COOL:
		return
	_last_use = Engine.get_physics_frames() / 60.0
	_go(p)


func _go(p: Node2D) -> void:
	Sfx.play("dash", 0.8)
	p.set_spot(_to + Vector3(0, -6, 0))
	p.velocity = Vector2.ZERO
	p.rest_at(_to)
	p._last = p.spot()
	View.cam.start(p)
	GameFeel.hit_spark(p.global_position + Vector2(0, -50), 0.0, Color(0.75, 0.55, 1.0), 1.8)
	var main := get_tree().current_scene
	if main and main.get("hud") and main.hud.has_method("blink"):
		main.hud.blink()


func _paint_way(b: MeshBrush) -> void:
	var mid := Vector3(0, -115, 0)
	if not is_open():
		b.pole(mid + Vector3(0, -80, -20), mid + Vector3(0, 0, 14), 3.0, Color(0.7, 0.45, 1.0, 0.6))
		b.pole(mid + Vector3(0, 0, 14), mid + Vector3(0, 80, -12), 3.0, Color(0.7, 0.45, 1.0, 0.6))
		return
	b.glow_at(mid, 330.0 + 20.0 * sin(_t * 2.6), Color(0.62, 0.35, 1.0, 0.35))
	const N := 24
	var ring := []
	for i in N:
		var a := TAU * i / N
		var j := 1.0 + 0.1 * sin(i * 2.7 + _t * 3.0)
		ring.append(mid + Vector3(0, sin(a) * 104.0 * j, cos(a) * 140.0 * j))
	for i in N:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % N]
		b.pole(p, q, 5.0, Color(0.92, 0.75, 1.0))
		for side: float in [-1.0, 1.0]:
			b.tri(mid + Vector3(side * 3.0, 0, 0), p, q, Color(0.13, 0.03, 0.26), Color(0.55, 0.25, 0.95))
	for i in 9:
		var k := fmod(_t * 0.5 + i * 0.11, 1.0)
		b.ball(mid + Vector3(-14.0 * sin(i * 3.0), cos(i * 1.7) * 90.0 * (1.0 - k), sin(i * 2.1) * 130.0 * (1.0 - k)), Vector3.ONE * 3.0, Color(0.95, 0.82, 1.0, k * 0.89))
