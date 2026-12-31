extends Paint
## The small things of a map that react without changing the fight: jugs that
## break (a sip of energy), birds that fly up, and the marks a blast leaves on
## the ground. Every client has its own, nothing of this goes over the network.
##
## Jugs and marks are one mesh that is only drawn anew when something changes,
## birds are drawn 30 times per second. All places are px in the world.

const JUG_ENERGY := 5.0
const MARK_TIME := 14.0
const MARKS := 12
## How far around the camera things are alive.
const NEAR := 1500.0
const BIRDS := [Color(0.07, 0.06, 0.08), Color(0.88, 0.9, 0.92), Color(0.42, 0.28, 0.18), Color(0.25, 0.4, 0.55), Color(0.75, 0.55, 1.0)]

var _region := 0
var jugs: Array = []        # {at, t}  t < 0: whole
var birds: Array = []       # {at, home, t, dir, d}  t < 0: sitting
var marks: Array = []       # {at, r, t}
var _t := 0.0
var _still: Paint           # jugs and marks
var _close_jugs: Array = []
var _look := 0.0
var _skip := false


func _ready() -> void:
	add_to_group("small_life")
	_region = MapGen.region(GameState.stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.stage * 577 + 21
	_still = Paint.new()
	_still.draw.connect(_draw_still)
	add_child(_still)
	_place.call_deferred(rng)


func _place(rng: RandomNumberGenerator) -> void:
	var m: Dictionary = MapGen.current
	for a: Dictionary in m.get("arenas", []):
		for n in rng.randi_range(3, 6):
			_jug((a.at as Vector3), float(a.r) * rng.randf_range(0.75, 0.98), rng)
	var way: Array = m.get("path", [])
	for i in range(2, way.size()):
		if rng.randf() < 0.14:
			_jug(way[i], rng.randf_range(90.0, 170.0), rng)
		if rng.randf() < 0.16:
			var o: Vector3 = way[i] + Vector3(rng.randf_range(-160, 160), 0, rng.randf_range(-160, 160))
			for n in rng.randi_range(2, 5):
				var p := o + Vector3(rng.randf_range(-70, 70), 0, 0.0 if Deep.flat else rng.randf_range(-70, 70))
				p.y = MapGen.ground_of(p)
				if absf(p.y - way[i].y) < 120.0:
					var dir := Vector2.from_angle(rng.randf() * TAU)
					birds.append({"at": p, "home": p, "t": -1.0, "dir": dir, "d": rng.randf_range(0.0, 0.25)})


func _jug(c: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var a := rng.randf() * TAU
	var p := c + Vector3(cos(a) * r, 0, 0.0 if Deep.flat else sin(a) * r)
	p.y = MapGen.ground_of(p)
	if absf(p.y - c.y) < 60.0:
		jugs.append({"at": p, "t": -1.0})


# -- what happens to them --------------------------------------------------------

func struck(touches: Callable, player: Node, reach: Rect2) -> void:
	for j: Dictionary in _close_jugs:
		var box := Deep.box(Rect2(j.at.x - 15.0, j.at.y - 34.0, 30, 34), j.at.z, 26.0)
		if j.t < 0.0 and reach.intersects(box) and touches.call(box):
			_break(j)
			player.add_energy(JUG_ENERGY)


## An explosion at `at` (in the lane of whoever caused it).
func blast(at: Vector2, radius: float) -> void:
	var o := Deep.out(at.x)
	var c := Vector3(o.x, at.y, o.y)
	for j: Dictionary in jugs:
		if j.t < 0.0 and c.distance_to(j.at) < radius:
			_break(j)
	_scare(c, radius * 3.0)
	var gy := MapGen.ground_of(c)
	if is_finite(gy) and absf(gy - c.y) < radius * 0.8:
		if marks.size() >= MARKS:
			marks.pop_front()
		marks.append({"at": Vector3(c.x, gy, c.z), "r": minf(radius, 190.0), "t": 0.0})
		_still.redraw()


func _break(j: Dictionary) -> void:
	j.t = 0.0
	_still.redraw()
	Sfx.play("hit", 1.7)


func _scare(at: Vector3, radius: float) -> void:
	for b: Dictionary in birds:
		if b.t < 0.0 and at.distance_to(b.at) < radius:
			var d := Vector2(b.at.x - at.x, b.at.z - at.z)
			b.dir = d.normalized() if d.length() > 1.0 else Vector2.RIGHT
			b.t = 0.0


func _near(at: Vector3) -> bool:
	return View.away(at) < NEAR


## What is around the camera, a few times per second.
func _look_around() -> void:
	_close_jugs = jugs.filter(func(j: Dictionary) -> bool: return j.t < 1.0 and _near(j.at))
	marks = marks.filter(func(k: Dictionary) -> bool: return k.t < MARK_TIME)
	birds = birds.filter(func(b: Dictionary) -> bool: return b.t < 5.0)
	var pl = get_tree().get_first_node_in_group("player")
	if pl:
		_scare(pl.spot(), 170.0)
	_still.redraw()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_look_around()
	for k: Dictionary in marks:
		k.t += delta
	_skip = not _skip
	if _skip:
		return
	delta *= 2.0
	for j: Dictionary in _close_jugs:
		if j.t >= 0.0:
			j.t += delta
	for b: Dictionary in birds:
		if b.t >= 0.0:
			b.t += delta
			if b.t > b.d:
				var k: float = b.t - b.d
				var v: float = 150.0 + 60.0 * sin(b.home.x)
				b.at += Vector3(b.dir.x * v, -170.0 - 60.0 * minf(k, 2.0), b.dir.y * v) * delta
	redraw()


# -- drawing ---------------------------------------------------------------------

func _draw() -> void:
	var b := MeshBrush.new()
	for j: Dictionary in _close_jugs:
		if j.t >= 0.0 and j.t < 1.0:
			_draw_jug(b, j)
	for bird: Dictionary in birds:
		if _near(bird.at):
			_draw_bird(b, bird)
	b.commit(self)


func _draw_still() -> void:
	var b := MeshBrush.new()
	for k: Dictionary in marks:
		if _near(k.at):
			_draw_mark(b, k)
	for j: Dictionary in _close_jugs:
		if j.t < 0.0:
			_draw_jug(b, j)
	b.commit(_still)


func _draw_mark(b: MeshBrush, k: Dictionary) -> void:
	var a := clampf((MARK_TIME - k.t) / 4.0, 0.0, 1.0)
	var r: float = k.r * 0.6
	var c := Color(0.02, 0.01, 0.02, 0.6 * a)
	var at: Vector3 = k.at + Vector3(0, -2.5, 0)
	b.lathe(at, [[2, -0.4], [r * 0.55, -0.2], [r, 0]], c, Color(c, 0.0))
	for i in 9:
		var t: float = TAU * i / 9.0 + k.at.x
		b.pole(at + Vector3(cos(t), 0, sin(t)) * r * 0.2, at + Vector3(cos(t + 0.2), 0, sin(t + 0.2)) * r * (0.7 + 0.3 * (i % 2)), 2.0, c)
	if k.t < 2.5:
		b.glow_at(at, r, Color(1.0, 0.45, 0.15, 0.4 * (1.0 - k.t / 2.5)))


func _draw_jug(b: MeshBrush, j: Dictionary) -> void:
	var clay := Color(0.74, 0.48, 0.32) if _region != 4 else Color(0.6, 0.5, 0.78)
	var o: Vector3 = j.at
	if j.t >= 0.0:
		for i in 10:
			var t := i * 0.63
			var p := o + Vector3(cos(t * 2.0) * 150.0 * j.t, -16.0 - (150.0 + (i % 3) * 50.0) * j.t + 620.0 * j.t * j.t, sin(t * 2.0) * 150.0 * j.t)
			p.y = minf(p.y, j.at.y - 2.0)
			b.ball(p, Vector3(7, 4, 6) * maxf(0.05, 1.0 - j.t), clay.darkened(0.08 * (i % 3)))
		b.glow_at(o + Vector3(0, -20 - 60 * j.t, 0), 26, Color(0.45, 0.8, 1.0, 0.7 * (1.0 - j.t)))
		return
	b.lathe(o, [[8, -33], [8, -29], [6, -26], [11, -21], [14.5, -12], [12, -4], [8, 0]], clay.lightened(0.1), clay.darkened(0.22))
	b.lathe(o, [[13.4, -17], [14.8, -14], [14.6, -11]], Color(0.4, 0.72, 0.92))


func _draw_bird(b: MeshBrush, d: Dictionary) -> void:
	var c: Color = BIRDS[_region].lightened(0.08)
	var o: Vector3 = d.at
	var f := Vector3(d.dir.x, 0, d.dir.y)
	var s := Vector3(-f.z, 0, f.x)
	if d.t > d.d:
		var wing := sin((d.t + d.d) * 26.0) * 12.0
		b.ball(o + Vector3(0, -7, 0), Vector3(6, 4, 6), c)
		b.ball(o + f * 9.0 + Vector3(0, -9, 0), Vector3.ONE * 3.4, c)
		for e: float in [-1.0, 1.0]:
			b.quad(o + f * 5.0 + Vector3(0, -8, 0), o - f * 5.0 + Vector3(0, -8, 0), o - f * 6.0 + s * e * 17.0 + Vector3(0, -8 - wing, 0), o + f + s * e * 17.0 + Vector3(0, -8 - wing, 0), c.lightened(0.18))
		return
	# Sitzt und pickt hin und wieder.
	var peck := 4.0 if fmod(_t + absf(o.x) * 0.37, 3.1) < 0.35 else 0.0
	b.ball(o + Vector3(0, -8, 0), Vector3(6, 5, 6), c)
	b.pole(o - f * 6.0 + Vector3(0, -7, 0), o - f * 14.0 + Vector3(0, -4, 0), 2.4, c.darkened(0.15))
	b.ball(o + f * 7.0 + Vector3(0, -13 + peck, 0), Vector3.ONE * 4, c.lightened(0.06))
	b.pole(o + f * 10.0 + Vector3(0, -13 + peck, 0), o + f * 15.0 + Vector3(0, -12 + peck, 0), 1.2, Color(0.95, 0.65, 0.25))
	for e: float in [-2.0, 2.0]:
		b.pole(o + s * e + Vector3(0, -4, 0), o + s * e, 0.8, Color(0.7, 0.5, 0.3))
