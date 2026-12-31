extends "res://scripts/world/places/place.gd"
## Ein Aufwind: eine Säule (r, h in m), die trägt, wer hineinspringt. Oder
## Seitenwind: `push` (Stärke, px/s) weht in Richtung des Orts, `beat` im Takt.

var _art: Paint
var _r := 2.5
var _h := 14.0
var _side := 0.0


func _build() -> void:
	_r = float(place.r)
	_h = float(place.get("h", 14.0))
	_side = float(place.get("push", 0.0))
	_art = _layer(_paint)


func _blows() -> float:
	var beat := float(place.get("beat", 0.0))
	if beat <= 0.0:
		return 1.0
	var k := fposmod(MapClock.now() / beat + float(place.get("phase", 0.0)), 1.0)
	return smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.45, 0.55, k))


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake(3400.0):
		return
	_t += delta
	MapClock.tick(delta)
	_art.redraw()
	var k := _blows()
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("clones"):
		var up: float = at.y - p.global_position.y
		if not p.is_alive() or _off(p) > _r * 50.0 or up < -60.0 or up > _h * 50.0:
			continue
		if _side != 0.0:
			p.env_push = _side * k
			p.env_push_t = 0.1
			p.env_way = lane
		elif not p.is_on_floor() or up < 60.0 and p.velocity.y < 0.0:
			# Oben wird er schwächer: man schwebt in Höhe der Kante.
			var want := -620.0 * clampf((_h * 50.0 - up) / 160.0, 0.0, 1.0) - 30.0
			p.velocity.y = move_toward(p.velocity.y, want, 5200.0 * delta)
			p._thrown = true
			p._air_jumps_left = maxi(p._air_jumps_left, 1)
			p._apex_y = p.global_position.y


func _paint(b: MeshBrush) -> void:
	var c := Color(0.8, 0.7, 1.0) if warped_air() else Color(0.92, 0.95, 1.0)
	var r := _r * 50.0
	var h := _h * 50.0
	if _side != 0.0:
		var k := _blows()
		if k < 0.05:
			return
		for i in 16:
			var x := fposmod(_t * absf(_side) * 2.2 + i * 137.0, r * 2.0) - r
			var z := (_dice(i * 2.3) - 0.5) * r * 1.6
			var y := -30.0 - 170.0 * _dice(i * 5.1)
			b.pole(Vector3(x, y, z), Vector3(x + 110.0, y, z), 2.0, Color(c, 0.45 * k))
		return
	for i in 22:
		var k := fmod(_t * (0.35 + 0.2 * _dice(i * 1.1)) + i * 0.137, 1.0)
		var a := i * 2.4 + k * 5.0
		var q := r * (0.35 + 0.6 * _dice(i * 3.1))
		var p := Vector3(cos(a) * q, -h * k, sin(a) * q)
		var e := Vector3(cos(a + 0.35) * q, -h * k - 60.0, sin(a + 0.35) * q)
		b.pole(p, e, 2.4, Color(c, 0.5 * sin(k * PI)))
	b.glow_at(Vector3(0, -20, 0), r * 1.6, Color(c, 0.22))


func warped_air() -> bool:
	var l := MapGen.land_at(at.x, at.z)
	return l != null and l.floating
