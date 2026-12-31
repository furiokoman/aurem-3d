extends "res://scripts/world/places/place.gd"
## Eine große Plattform, die in einem Schacht fährt: `stops` [Vector3] sind
## ihre Halte. Sie fährt weiter, sobald ein Spieler darauf steht und die Gruppe
## vor Nummer `needs`[i] besiegt ist. Steht keiner darauf und jemand wartet an einem
## anderen Halt, kommt sie dorthin.
##   r  Halbmesser in m, look "disc" (Stein), "cage" (Holz und Eisen)

const SPEED := 5.2

var _body: AnimatableBody3D
var _stops: Array = []
var _i := 0                 # Halt, an dem sie ist oder zu dem sie fährt
var _wait := 0.0
var _goes := false
var _r := 6.0


func _build() -> void:
	base.transform = Transform3D.IDENTITY
	_r = float(place.r)
	_stops = place.stops.map(func(p: Vector3) -> Vector3: return MapGen.to_m(p))
	_body = AnimatableBody3D.new()
	_body.collision_layer = Solid.GROUND
	_body.collision_mask = 0
	_body.set_meta("shaky", true)
	_body.position = _stops[0]
	var c := CylinderShape3D.new()
	c.radius = _r
	c.height = 0.8
	Solid.shape(_body, c, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)))
	base.add_child(_body)
	_solid(_body, _paint_deck)


func _paint_deck(m: Mason) -> void:
	var s := m.s
	var c := m._stone()
	var iron := Color(0.34, 0.35, 0.39)
	s.stuff = Surfaces.STONE
	s.loft([[Vector3(0, -0.8, 0), _r * 0.86, _r * 0.86], [Vector3(0, -0.3, 0), _r, _r], [Vector3(0, 0, 0), _r, _r]], 28, c)
	s.loft([[Vector3(0, 0, 0), _r * 0.72, _r * 0.72], [Vector3(0, 0.02, 0), _r * 0.72, _r * 0.72]], 28, c.lightened(0.1))
	s.loft([[Vector3(0, 0, 0), _r * 0.34, _r * 0.34], [Vector3(0, 0.035, 0), _r * 0.34, _r * 0.34]], 24, c.darkened(0.15))
	s.stuff = Surfaces.METAL
	for i in 24:
		var a := TAU * i / 24.0
		s.box(Vector3(cos(a), 0, sin(a)) * (_r - 0.12) + Vector3(0, -0.12, 0), Vector3(0.3, 0.34, _r * 0.24), iron.lightened(0.06 * (i % 2)), Vector3(0, -rad_to_deg(a), 0))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		s.bar(Vector3(cos(a), 0, sin(a)) * (_r - 0.2), Vector3(cos(a) * _r * 0.3, 14.0, sin(a) * _r * 0.3), 0.07, iron)
	s.stuff = -1
	for i in 6:
		var a := TAU * i / 6.0
		s.halo(Vector3(cos(a), 0.02, sin(a)) * _r * 0.72, 0.9, Color(0.4, 0.85, 1.0, 0.35))


func _on_board(p: Node2D) -> bool:
	var q: Vector3 = Solid.m(p.global_position.x, p.global_position.y, Deep.z(p)) - _body.position
	return Vector2(q.x, q.z).length() < _r and absf(q.y) < 1.6


func _free(i: int) -> bool:
	return i < _stops.size() and (not place.has("needs") or int(place.needs[i]) <= 0 or MapGen.won.has(int(place.needs[i]) - 1 + int(place.get("base", 0))))


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if _goes:
		_body.position = _body.position.move_toward(_stops[_i], SPEED * delta * clampf(_body.position.distance_to(_stops[_i]) * 0.5 + 0.12, 0.2, 1.0))
		if _body.position.distance_to(_stops[_i]) < 0.01:
			_goes = false
			_wait = 0.8
			GameFeel.shake(3.0)
			Sfx.play("hit", 0.5)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var who := (get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_player")).filter(func(p: Node2D) -> bool: return p.is_alive())
	if who.any(_on_board):
		if not _free(_i):   # wer in den Schacht gestürzt ist, kommt wieder hinauf
			_start(range(_stops.size()).filter(_free).back())
			return
		if _i < _stops.size() - 1 and _free(_i + 1) and not _fight():
			_start(_i + 1)
		return
	# Niemand darauf: dorthin, wo jemand steht und wartet.
	for p: Node2D in who:
		var q := Solid.m(p.global_position.x, p.global_position.y, Deep.z(p))
		for i in _stops.size():
			var d: Vector3 = q - _stops[i]
			if i != _i and absf(d.y) < 2.5 and Vector2(d.x, d.z).length() < _r + 9.0:
				_start(i)
				return


func _start(i: int) -> void:
	_i = i
	_goes = true
	if _awake():
		Sfx.play("warning", 0.5)
