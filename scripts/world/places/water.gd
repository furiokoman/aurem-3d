extends "res://scripts/world/places/place.gd"
## Wasser, dessen Spiegel sich bewegt. Darin schwimmt man: jeder Sprung ist
## ein Zug. `at` ist sein tiefster Stand, r der Halbmesser in m.
##   levels  [m]: so hoch steht es nach 0, 1, 2 … besiegten Gruppen
##   tide    [m, Sekunden]: oder es kommt und geht

const SPEED := 1.6

var _top := 0.0              # m über `at`
var _r := 20.0
var _sheet: MeshInstance3D


func _build() -> void:
	_r = float(place.r)
	_top = _goal()
	if not View.on:
		return
	var disc := CylinderMesh.new()
	disc.top_radius = _r
	disc.bottom_radius = _r
	disc.height = 0.02
	disc.cap_bottom = false
	disc.radial_segments = 48
	_sheet = MeshInstance3D.new()
	_sheet.mesh = disc
	_sheet.material_override = View.place.water
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(_sheet)


func _goal() -> float:
	if place.has("tide"):
		return float(place.tide[0]) * (0.5 - 0.5 * cos(MapClock.now() / float(place.tide[1]) * TAU))
	var b := int(place.get("base", 0))
	var n := 0
	while MapGen.won.has(b + n):
		n += 1
	return float(place.levels[mini(n, place.levels.size() - 1)])


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake(_r * 50.0 + 2500.0):
		return
	MapClock.tick(delta)
	_top = move_toward(_top, _goal(), SPEED * delta)
	if _sheet:
		_sheet.position.y = _top
	var y := at.y - _top * 50.0
	for p in get_tree().get_nodes_in_group("player"):
		if _off(p) < _r * 50.0 and p.global_position.y - 30.0 > y:
			p.env_water_t = 0.12
	for e in _foes():
		if e.get("slowed") != null and _off(e) < _r * 50.0 and e.global_position.y - 50.0 > y:
			e.slowed = maxf(e.slowed, 0.2)
