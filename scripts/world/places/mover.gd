extends "res://scripts/world/places/place.gd"
## Eine Platte, die hin und her fährt: von `at` nach `to` und zurück in
## `period` Sekunden. Der Ort kommt aus der MapClock und ist für alle
## Spieler derselbe.
##   look  "crane" (Bohlen an Ketten), "rock", "island", "deck", "stone"
##   size  [lang, dick, breit] in m, phase 0 bis 1

var _body: AnimatableBody3D
var _from := Vector3.ZERO
var _way := Vector3.ZERO


func _build() -> void:
	base.transform = Transform3D.IDENTITY
	_from = MapGen.to_m(at)
	_way = MapGen.to_m(place.to) - _from
	if Deep.flat:
		_way.z = 0.0
	var z: Vector3 = place.get("size", Vector3(4, 0.4, 4))
	_body = AnimatableBody3D.new()
	_body.collision_layer = Solid.GROUND
	_body.collision_mask = 0
	_body.set_meta("shaky", true)
	_body.transform = Works.xf(_from, yaw)
	Solid.shape(_body, Solid.block(z), Transform3D(Basis.IDENTITY, Vector3(0, -z.y * 0.5, 0)))
	base.add_child(_body)
	if not View.on:
		return
	var look := String(place.get("look", "crane"))
	if look in ["rock", "island"]:
		var m := mason()
		m.put(_body, {"k": "post", "at": Vector3.ZERO, "r": z.x * 0.55, "h": z.x * 0.9, "look": "island", "n": 3, "yaw": 0.0})
		return
	_solid(_body, func(m: Mason) -> void:
		if look == "stone":
			m._masonry(z, m._stone(), Surfaces.STONE, 5)
			return
		m._planks(Vector3(z.x, 0.4, z.z), m._wood(), false, 5)
		if look == "crane":
			var iron := Color(0.36, 0.37, 0.40)
			for x: float in [-0.46, 0.46]:
				for e: float in [-0.46, 0.46]:
					m.s.bar(Vector3(x * z.x, 0, e * z.z), Vector3(0, 6.0, 0), 0.035, iron)
			m.s.bar(Vector3(0, 6.0, 0), Vector3(0, 40.0, 0), 0.06, iron)
			m.s.box(Vector3(0, 6.0, 0), Vector3(0.4, 0.5, 0.4), iron))


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	_body.global_position = _from + _way * _k()


## Mit kurzer Rast an beiden Enden.
func _k() -> float:
	var t := fposmod(MapClock.now() / float(place.get("period", 7.0)) + float(place.get("phase", 0.0)), 1.0)
	return smoothstep(0.08, 0.46, t) if t < 0.5 else 1.0 - smoothstep(0.58, 0.96, t)
