extends "res://scripts/world/places/place.gd"
## Rocks the defenders let roll down a terrace, from `from` in direction
## `dir`, until the group that waits there (number `until`) is beaten. They
## pause while one fights. Jump over them, or stand on
## something. They sweep enemies along as well.

const EVERY := 3.4
const SPEED := 330.0
const R := 34.0
const DAMAGE := 0.05

var _rocks: Array = []       # {x, a, hit}
var _next := 1.0
var _art: Node2D


func _build() -> void:
	_art = _layer(2, _paint)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	var dir := float(place.dir)
	var on: bool = not MapGen.won.has(int(place.until) - 1) and not _fight()
	var p := _me(100.0)
	if on and p and absf(p.global_position.y - y) < 260.0:
		_next -= delta
		if _next <= 0.0:
			_next = EVERY
			_rocks.append({"x": (place.from as Vector2).x, "a": 0.0, "z": clampf(p.depth, -Deep.HALF + 60.0, Deep.HALF - 60.0), "hit": {}})
			Sfx.play("hit", 0.4)
	if _rocks.is_empty():
		return
	for r: Dictionary in _rocks:
		r.x += dir * SPEED * delta
		r.a += dir * SPEED * delta / R
		var at := Vector2(r.x, y - R)
		if p and not r.hit.has(p) and Vector2((p.global_position + Vector2(0, -36)).distance_to(at), _off(p, r.z)).length() < R + 24.0:
			r.hit[p] = true
			if not p.invulnerable:
				_sting(p, DAMAGE)
				p.throw_way(Vector2(dir * 360.0, -380.0))
				GameFeel.shake(4.0)
				Sfx.play("hurt")
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and not r.hit.has(e) and e.hurtbox_rect().grow(R * 0.7).has_point(at) and _off(e, r.z) < R + 24.0:
				r.hit[e] = true
				MapObject.hurt(e, 0.2, Vector2(dir * 420.0, -260.0))
	_rocks = _rocks.filter(func(r: Dictionary) -> bool: return is_finite(MapGen.ground_at(r.x, y - 40.0)) and absf(r.x - (place.from as Vector2).x) < 1500.0)
	_art.redraw()


func _paint(b: MeshBrush) -> void:
	for r: Dictionary in _rocks:
		var at := Vector3(r.x, y - R, r.z)
		var c := ground.lightened(0.3)
		b.ball(at, Vector3.ONE * R, c)
		for i in 9:
			var a: float = r.a + i * 2.1
			var z := (_dice(i * 1.9) - 0.5) * 1.5
			var k := sqrt(maxf(0.1, 1.0 - z * z))
			b.ball(at + Vector3(cos(a) * k, sin(a) * k, z) * R * 0.62, Vector3.ONE * R * 0.5, c.darkened(0.05 * (i % 4)))
