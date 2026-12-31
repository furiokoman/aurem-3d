extends "res://scripts/world/places/place.gd"
## Brennender Boden: r in m. Es sengt, tötet aber nie. `beat`: es lodert nur
## im Takt auf (Sekunden), dazwischen kommt man durch. `after`: erst ab dann.

const BURN := 0.02

var _tick := 0.0
var _fire: Paint
var _r := 3.0
var _hot := 1.0


func _build() -> void:
	_r = float(place.r)
	_fire = _layer(_paint)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not _awake() or not MapGen.leads_on(place):
		return
	_t += delta
	MapClock.tick(delta)
	var beat := float(place.get("beat", 0.0))
	if beat > 0.0:
		var k := fposmod(MapClock.now() / beat + float(place.get("phase", 0.0)), 1.0)
		_hot = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.5, 0.6, k)) + 0.12 * smoothstep(0.86, 1.0, k)
	_fire.redraw()
	_tick -= delta
	if _tick > 0.0 or _hot < 0.5:
		return
	_tick = 0.4
	var p := _me(_r * 50.0, 130.0)
	if p:
		_bite(p, BURN)
		GameFeel.spark_at(p, p.global_position + Vector2(0, -40), 0.0, Color(1.0, 0.5, 0.15), 0.9)


func _paint(b: MeshBrush) -> void:
	var n := int(8 + _r * _r * 2.2)
	for i in n:
		var r := _r * 50.0 * sqrt((i + 0.5) / n)
		var a := i * 2.4
		var h := (60.0 + 70.0 * _dice(i * 3.3)) * (0.7 + 0.3 * sin(_t * 8.0 + i * 1.9)) * maxf(_hot, 0.08)
		var p := Vector3(cos(a) * r, 2, sin(a) * r)
		b.flame(p, 24.0 * (0.4 + 0.6 * _hot), h, Color(1.0, 0.38, 0.1, 0.8), sin(_t * 6.0 + i) * 9.0)
		if i % 2 == 0:
			b.flame(p, 12.0 * _hot, h * 0.6, Color(1.0, 0.82, 0.35, 0.89), 0.0)
	b.glow_at(Vector3(0, -70, 0), _r * 110.0, Color(1.0, 0.45, 0.12, 0.35 * _hot))
