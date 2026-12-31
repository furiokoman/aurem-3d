extends "res://scripts/world/places/place.gd"
## The black sun over a whole stretch (r in m). Every CYCLE seconds it opens
## its eye: whoever stands in its light loses life, friend and foe alike.
## Anything between him and the sun gives shade: a roof, a rock, a wall. Never
## kills the player.

const CYCLE := 13.0
const WARN := 2.6
const OPEN := 4.2
const BURN := 0.035          # share of the player's life per second
const FOES := 0.05
## Dorther scheint sie (nach oben).
const FROM := Vector3(-0.55, 0.78, -0.3)

var _tick := 0.0
var _sun: Paint
var _light: Paint
var _warned := false


func _build() -> void:
	_sun = _layer(_paint_sun)
	_sun.face = Sketch.CAM
	_sun.set_meta("half", 6.0)
	_light = _layer(_paint_light)


## Seconds into the open eye, negative before.
func _phase() -> float:
	return fposmod(MapClock.now(), CYCLE) - (CYCLE - OPEN)


static func shaded(p: Vector3) -> bool:
	var a := MapGen.to_m(p) + Vector3(0, 1.1, 0)
	return not Solid.ray(a, a + FROM.normalized() * 60.0).is_empty()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	_t += delta
	var p := _me(float(place.r) * 50.0, 1.0e6)
	_sun.visible = p != null
	_light.visible = p != null and _phase() > -WARN
	if p == null:
		View.veil(self, Color.TRANSPARENT)
		return
	var k := _phase()
	_sun.redraw()
	if k < -WARN:
		_warned = false
		View.veil(self, Color.TRANSPARENT)
		return
	_light.redraw()
	if not _warned:
		_warned = true
		Sfx.play("warning", 0.5)
	var a := 0.10 if k < 0.0 else 0.22 * minf(1.0, k * 4.0) * minf(1.0, (OPEN - k) * 3.0)
	View.veil(self, Color(0.5, 0.1, 0.8, a))
	if k < 0.0:
		return
	_tick += delta
	if _tick < 0.25:
		return
	_tick = 0.0
	if not shaded(p.spot()):
		_bite(p, BURN * 0.25)
		GameFeel.spark_at(p, p.global_position + Vector2(0, -60), 0.0, Color(0.7, 0.3, 1.0), 0.8)
	for e in _foes():
		if e.type_key != "boss" and e.get("awake") and Deep.dist(e, p) < 1100.0 and not shaded(e.spot()):
			_hit_foe(e, FOES * 0.25)


func _paint_sun(b: MeshBrush) -> void:
	# Weit weg am Himmel.
	var eye: Vector3 = View.cam.cam.global_position / Sketch.S
	var far := FROM.normalized() * 14000.0
	_sun.position = Vector2(eye.x + far.x - at.x, -eye.y - far.y - at.y)
	_sun.depth = eye.z + far.z - at.z
	_sun.scale = Vector2.ONE * 17.0
	var k := _phase()
	var open := clampf(1.0 + k / WARN, 0.0, 1.0) if k < 0.0 else 1.0
	b.glow(Vector2.ZERO, 330, 330, Color(0.75, 0.3, 1.0, 0.25 + 0.3 * open))
	for i in 20:
		var a := TAU * i / 20.0 + _t * 0.06
		var r := 104.0 + 14.0 * sin(_t * 1.7 + i * 2.1) + 34.0 * open
		b.draw_colored_polygon(PackedVector2Array([Vector2.from_angle(a - 0.13) * 78.0, Vector2.from_angle(a) * r, Vector2.from_angle(a + 0.13) * 78.0]), Color(0.95, 0.6, 0.4, 0.8))
	b.draw_circle(Vector2.ZERO, 84, Color(0.95, 0.62, 0.45))
	b.draw_circle(Vector2.ZERO, 78, Color(0.05, 0.01, 0.09))
	if open > 0.02:
		var h := 40.0 * open
		var pts := PackedVector2Array()
		for i in 13:
			pts.append(Vector2(-58.0 + 116.0 * i / 12.0, -h * sin(PI * i / 12.0)))
		for i in range(11, 0, -1):
			pts.append(Vector2(-58.0 + 116.0 * i / 12.0, h * sin(PI * i / 12.0)))
		b.draw_colored_polygon(pts, Color(0.85, 0.5, 1.0))
		b.draw_circle(Vector2.ZERO, minf(26.0, h * 0.8), Color(0.08, 0.0, 0.12))


## Wo ihr Licht den Boden rings um den Spieler trifft, glüht er.
func _paint_light(b: MeshBrush) -> void:
	var p := View.player
	if not is_instance_valid(p):
		return
	var k := _phase()
	var a := 0.3 + 0.15 * sin(_t * 14.0) if k < 0.0 else 0.9
	if Settings.reduce_flashes and k < 0.0:
		a = 0.3
	const STEP := 90.0
	var c := Color(0.72, 0.34, 1.0, a)
	var mx := floorf(p.global_position.x / STEP) * STEP
	var mz := floorf(p.depth / STEP) * STEP
	for i in range(-6, 7):
		for j in range(-6, 7):
			if i * i + j * j > 38:
				continue
			var q := Vector3(mx + (i + 0.5 * (j & 1)) * STEP, p.global_position.y, mz + j * STEP)
			q.y = MapGen.ground_of(q)
			if is_finite(q.y) and absf(q.y - p.global_position.y) < 300.0 and not shaded(q):
				var o := _local(q)
				b.ball(o + Vector3(0, -4, 0), Vector3(15, 4, 15), c)
				if k > 0.0:
					b.flame(o, 7.0, 40.0 + 20.0 * sin(_t * 9.0 + i * 2.0 + j), Color(c, 0.6), 3.0)
