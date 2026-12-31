extends "res://scripts/world/places/place.gd"
## Felsen, die die Verteidiger den Weg hinunterrollen lassen: `way` [Vector3],
## von oben nach unten, bis die Gruppe `until` besiegt ist. Ausweichen,
## springen, oder in eine Nische treten. Sie reißen auch Gegner mit.

const EVERY := 3.6
const SPEED := 460.0
const R := 62.0
const DAMAGE := 0.06

var _rocks: Array = []       # {k, off, hit, node}
var _next := 1.0
var _long := 0.0
var _way: Array = []


func _build() -> void:
	_way = place.way
	for i in _way.size() - 1:
		_long += _way[i].distance_to(_way[i + 1])


func _spot(k: float) -> Vector3:
	for i in _way.size() - 1:
		var d: float = _way[i].distance_to(_way[i + 1])
		if k <= d or i == _way.size() - 2:
			return (_way[i] as Vector3).lerp(_way[i + 1], k / maxf(d, 1.0))
		k -= d
	return _way[-1]


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var on: bool = p != null and p.is_alive() and not MapGen.won.has(int(place.until) - 1) and not _fight() \
		and _way.any(func(q: Vector3) -> bool: return q.distance_to(p.spot()) < 900.0)
	if on:
		_next -= delta
		if _next <= 0.0:
			_next = EVERY
			var n: Node3D
			if View.on:
				n = Node3D.new()
				base.add_child(n)
				n.top_level = true
				var m := mason()
				m.rock(n, Mason.stone(Vector3.ONE * R * 0.021, 9 + _rocks.size(), false, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, -R * 0.0105, 0)))
				m.rock(n, Mason.stone(Vector3.ONE * R * 0.021, 5, false, 0.7), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, R * 0.0105, 0)))
			_rocks.append({"k": 0.0, "off": randf_range(-70.0, 70.0), "hit": {}, "node": n, "y": NAN, "turn": 0.0})
			Sfx.play("hit", 0.4)
	for r: Dictionary in _rocks:
		r.k += SPEED * delta
		var q := _spot(r.k)
		var ahead := _spot(r.k + 40.0) - _spot(r.k - 40.0)
		var way := Vector2(ahead.x, ahead.z).normalized()
		q += Vector3(-way.y, 0, way.x) * float(r.off)
		var y := MapGen.ground_of(q + Vector3(0, -60, 0))
		q.y = y if is_finite(y) else q.y
		r.y = q.y if is_nan(r.y) else maxf(lerpf(r.y, q.y, 0.3), q.y - 90.0)
		var mid := Vector3(q.x, float(r.y) - R, q.z)
		r.turn += SPEED * delta / R
		if r.node:
			var t := Basis(Vector3(way.y, 0, -way.x), -float(r.turn))
			r.node.global_transform = Transform3D(t, MapGen.to_m(mid))
		if p and p.is_alive() and not r.hit.has(p) and (p.spot() + Vector3(0, -40, 0)).distance_to(mid) < R + 26.0:
			r.hit[p] = true
			_bite(p, DAMAGE, way * 420.0, 380.0)
		for e in _foes():
			if not r.hit.has(e) and (e.spot() + Vector3(0, -40, 0)).distance_to(mid) < R + 40.0:
				r.hit[e] = true
				_hit_foe(e, 0.25, way * 460.0, 260.0)
	for r: Dictionary in _rocks.filter(func(o: Dictionary) -> bool: return o.k >= _long):
		if r.node:
			r.node.queue_free()
			Sfx.play("explosion", 1.2)
		_rocks.erase(r)
