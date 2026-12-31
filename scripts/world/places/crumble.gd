extends "res://scripts/world/places/place.gd"
## Morscher Boden: hält kurz, wenn jemand darauf steht, wackelt, bricht weg
## und ist später wieder da. `work`: der Bau (world/works.gd).

const HOLD := 0.6
const GONE := 3.4

var _body: StaticBody3D
var _load := 0.0
var _gone := 0.0
var _fall := 0.0
var _art: Node3D


func _build() -> void:
	base.transform = Transform3D.IDENTITY
	_body = Works.build(base, place.work)
	_body.collision_layer = Solid.GROUND
	_body.set_meta("shaky", true)
	if View.on:
		_art = Node3D.new()
		base.add_child(_art)
		mason().put(_art, place.work)


func _stood_on() -> bool:
	for group: String in ["player", "bots", "remote_player", "enemies"]:
		for n: Node in get_tree().get_nodes_in_group(group):
			if not n is PaintBody or _off(n) > 260.0 or not n._floor():
				continue
			var p := Solid.m(n.global_position.x, n.global_position.y - 10.0, n.depth)
			var hit := Solid.ray(p, p - Vector3(0, 0.7, 0))
			if not hit.is_empty() and hit.collider == _body:
				return true
	return false


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake():
		return
	if _gone > 0.0:
		_gone -= delta
		_fall += delta
		if _art:
			_art.position = Vector3(0, -7.0 * _fall * _fall, 0) if _gone > 0.5 else Vector3(0, -_gone * 1.6, 0)
			_art.visible = _fall < 1.2 or _gone < 0.5
		if _gone <= 0.0:
			for c in _body.get_children():
				c.set_deferred("disabled", false)
			_load = 0.0
		return
	if _stood_on():
		_load += delta
		if _art:
			_art.position = Vector3(sin(_load * 70.0), 0, cos(_load * 53.0)) * 0.03
		if _load >= HOLD:
			_gone = GONE
			_fall = 0.0
			for c in _body.get_children():
				c.set_deferred("disabled", true)
			Sfx.play("hit", 0.6)
			GameFeel.shake(2.0)
	else:
		_load = maxf(0.0, _load - delta * 0.5)
		if _art and _load == 0.0:
			_art.position = Vector3.ZERO
