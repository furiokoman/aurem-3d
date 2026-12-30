extends Paint
## The small things of a map that react without changing the fight: grass that
## bends, lanterns that swing, jugs that break (a sip of energy), birds that
## fly up, and the marks a blast leaves on the ground. Every client has its
## own, nothing of this goes over the network.
##
## The grass is one still mesh per chunk, a shader bends it. Jugs and marks are
## one mesh that is only drawn anew when something changes, lanterns and birds
## are drawn 30 times per second.

const CHUNK := 1280.0
const JUG_ENERGY := 5.0
const MARK_TIME := 14.0
const MARKS := 12
## How far around the middle of the screen things are alive.
const NEAR := 1000.0

const GRASS := """
shader_type canvas_item;
// COLOR.r: 0 at the root, 1 at the tip. COLOR.g: shade of the blade.
uniform vec2 feet[10];
uniform vec4 root_c : source_color;
uniform vec4 tip_c : source_color;
void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float o = sin(TIME * 1.7 + w.x * 0.021) * 3.0 + sin(TIME * 0.9 + w.x * 0.07) * 2.0;
	for (int i = 0; i < 10; i++) {
		float d = w.x - feet[i].x;
		float k = max(0.0, 1.0 - abs(d) / 44.0) * step(abs(w.y - feet[i].y), 46.0);
		o += (d < 0.0 ? -1.0 : 1.0) * k * 24.0;
		VERTEX.y += COLOR.r * k * 9.0;
	}
	VERTEX.x += o * COLOR.r;
}
void fragment() {
	COLOR = vec4(mix(root_c.rgb, tip_c.rgb, COLOR.r) * (0.75 + COLOR.g * 0.5), 1.0);
}
"""
## [root, tip, height] per region.
const BLADES := [
	[Color(0.2, 0.15, 0.13), Color(0.52, 0.4, 0.28), 24.0],
	[Color(0.14, 0.27, 0.26), Color(0.36, 0.56, 0.48), 20.0],
	[Color(0.5, 0.36, 0.17), Color(0.92, 0.76, 0.42), 27.0],
	[Color(0.1, 0.25, 0.13), Color(0.36, 0.6, 0.28), 32.0],
	[Color(0.24, 0.12, 0.4), Color(0.74, 0.5, 1.0), 22.0],
]
const LIGHTS := [Color(1.0, 0.62, 0.28), Color(1.0, 0.8, 0.45), Color(1.0, 0.85, 0.5), Color(0.75, 1.0, 0.55), Color(0.8, 0.55, 1.0)]
const BIRDS := [Color(0.07, 0.06, 0.08), Color(0.88, 0.9, 0.92), Color(0.42, 0.28, 0.18), Color(0.25, 0.4, 0.55), Color(0.75, 0.55, 1.0)]

var _region := 0
var _grass_mat: ShaderMaterial
var lanterns: Array = []    # {at, a, v}
var jugs: Array = []        # {at, t}  t < 0: whole
var birds: Array = []       # {at, home, t, dir}  t < 0: sitting
var marks: Array = []       # {at, r, t}
var _t := 0.0


func _ready() -> void:
	add_to_group("small_life")
	z_index = 1
	var m: Dictionary = MapGen.current
	_region = MapGen.region(GameState.stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.stage * 577 + 21
	_still = Paint.new()
	_still.draw.connect(_draw_still)
	add_child(_still)
	_place(m, rng)
	if not View.on:   # das Gras der 3D-Welt kommt aus view/world_look.gd
		_grow_grass(m, rng)
	for l: Dictionary in lanterns:
		l["z"] = (Deep.PLANK - 14.0) * (1.0 if int(l.at.x) % 2 == 0 else -1.0)
	for j: Dictionary in jugs:
		var high: bool = j.at.y < MapGen.floor_at(j.at.x) - 40.0
		j["z"] = _across(j.at.x) * (Deep.PLANK - 30.0 if high else Deep.HALF - 40.0)
	for b: Dictionary in birds:
		b["z"] = _across(b.at.x * 1.3) * (Deep.PLANK - 24.0)


func _place(m: Dictionary, rng: RandomNumberGenerator) -> void:
	var kinds: Array = m.kinds
	for i in m.platforms.size():
		var r: Rect2 = m.platforms[i]
		if not String(kinds[i]) in ["plat", "tower"] or m.get("groups", {}).has(i):
			continue
		if r.size.x > 150.0 and rng.randf() < 0.3:
			lanterns.append({"at": Vector2(r.position.x + r.size.x * rng.randf_range(0.2, 0.8), r.end.y + 6.0), "a": 0.0, "v": 0.0})
		if String(kinds[i]) == "plat" and rng.randf() < 0.22:
			jugs.append({"at": Vector2(rng.randf_range(r.position.x + 20.0, r.end.x - 20.0), r.position.y), "t": -1.0})
		elif rng.randf() < 0.16:
			_flock(Vector2(r.get_center().x, r.position.y), minf(r.size.x * 0.35, 70.0), rng)
	var seen := []           # halls that are fought in more than once
	for a: Dictionary in m.get("arenas", []):
		if seen.has(Vector2(a.x, a.y)):
			continue
		seen.append(Vector2(a.x, a.y))
		for n in rng.randi_range(1, 3):
			var x := float(a.x) + rng.randf_range(-1.0, 1.0) * (float(a.get("half", 700.0)) - 100.0)
			if not m.get("objects", []).any(func(o: Dictionary) -> bool: return absf(float(o.x) - x) < 80.0):
				jugs.append({"at": Vector2(x, MapGen.floor_at(x, float(a.y) - 10.0)), "t": -1.0})
	for pc: Dictionary in m.get("pieces", []):
		if pc.kind in ["walk", "tower", "start"] and rng.randf() < 0.45:
			var x := rng.randf_range(float(pc.x0) + 80.0, float(pc.x1) - 60.0)
			_flock(Vector2(x, MapGen.floor_at(x, float(pc.y) - 10.0)), 60.0, rng)


## Quer zum Weg, -1 bis 1, für jede Stelle fest.
static func _across(x: float) -> float:
	return 0.0 if Deep.flat else fposmod(x * 0.7317, 2.0) - 1.0


func _flock(at: Vector2, spread: float, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(2, 4):
		var p := at + Vector2(rng.randf_range(-spread, spread), 0)
		birds.append({"at": p, "home": p, "t": -1.0, "dir": -1.0 if rng.randf() < 0.5 else 1.0, "d": rng.randf_range(0.0, 0.25)})


func _grow_grass(m: Dictionary, rng: RandomNumberGenerator) -> void:
	var style: Array = BLADES[_region]
	var sh := Shader.new()
	sh.code = GRASS
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = sh
	_grass_mat.set_shader_parameter("root_c", style[0])
	_grass_mat.set_shader_parameter("tip_c", style[1])
	var brushes := {}
	var strips: Array = []
	for g: Dictionary in m.get("ground", []):
		if not g.has("look") and not g.has("skin") and not g.has("own"):
			strips.append([float(g.x0) + 4.0, float(g.x1) - 4.0, float(g.y)])
	if _region == 3:
		for i in m.platforms.size():
			if String(m.kinds[i]) in ["plat", "tower", "ledge"]:
				var r: Rect2 = m.platforms[i]
				strips.append([r.position.x + 6.0, r.end.x - 6.0, r.position.y])
	for s: Array in strips:
		var x: float = s[0]
		while x < float(s[1]) - 10.0:
			# Clumps with bare ground between them.
			var n := rng.randi_range(4, 9)
			for i in n:
				x += rng.randf_range(5.0, 11.0)
				if x > float(s[1]) - 4.0:
					break
				var key := int(x / CHUNK)
				if not brushes.has(key):
					brushes[key] = MeshBrush.new()
				var h := float(style[2]) * rng.randf_range(0.5, 1.15)
				var shade := rng.randf()
				var lean := rng.randf_range(-5.0, 5.0)
				var y: float = s[2]
				(brushes[key] as MeshBrush).draw_polygon(PackedVector2Array([Vector2(x - 2.6, y + 2.0), Vector2(x + 2.6, y + 2.0), Vector2(x + lean, y - h)]),
					PackedColorArray([Color(0, shade, 0), Color(0, shade, 0), Color(1, shade, 0)]))
			x += rng.randf_range(20.0, 150.0)
	for key: int in brushes:
		var c := Paint.new()
		c.material = _grass_mat
		c.draw.connect((brushes[key] as MeshBrush).commit.bind(c))
		add_child(c)


# -- what happens to them --------------------------------------------------------

func struck(touches: Callable, player: Node, reach: Rect2) -> void:
	for j: Dictionary in _close_jugs:
		var box := Rect2(j.at + Vector2(-15, -34), Vector2(30, 34))
		box = Deep.box(box, j.z, 26.0)
		if j.t < 0.0 and reach.intersects(box) and touches.call(box):
			_break(j)
			player.add_energy(JUG_ENERGY)
	for l: Dictionary in _close_lanterns:
		var box := Rect2(l.at + Vector2(-14, 0), Vector2(28, 48))
		box = Deep.box(box, l.z, 26.0)
		if reach.intersects(box) and touches.call(box):
			l.v += player.facing * (1.0 if player.lane.x >= 0.0 else -1.0) * 6.0


## A piece of the map breaks away with everything on it.
func sweep(r: Rect2) -> void:
	for list: Array in [jugs, lanterns, birds]:
		for i in range(list.size() - 1, -1, -1):
			if r.has_point(list[i].at):
				list.remove_at(i)
	_look_around()


## An explosion at `at`.
func blast(at: Vector2, radius: float) -> void:
	for j: Dictionary in jugs:
		if j.t < 0.0 and at.distance_to(j.at) < radius:
			_break(j)
	for l: Dictionary in lanterns:
		var d: Vector2 = l.at - at
		if d.length() < radius * 2.2:
			l.v += signf(d.x) * 7.0
	_scare(at, radius * 3.0)
	var gy := MapGen.ground_at(at.x, at.y - 20.0)
	if is_finite(gy) and absf(gy - at.y) < radius * 0.8 and not MapGen.hollow_at(at.x, at.y - 20.0):
		if marks.size() >= MARKS:
			marks.pop_front()
		marks.append({"at": Vector2(at.x, gy), "r": minf(radius, 190.0), "t": 0.0})
		_still.redraw()


func _break(j: Dictionary) -> void:
	j.t = 0.0
	_still.redraw()
	Sfx.play("hit", 1.7)


func _scare(at: Vector2, radius: float) -> void:
	for b: Dictionary in birds:
		if b.t < 0.0 and at.distance_to(b.at) < radius:
			b.dir = 1.0 if b.at.x >= at.x else -1.0
			b.t = 0.0


func _near(x: float) -> bool:
	return absf(x - _middle) < NEAR


var _middle := 0.0
var _still: Node2D          # jugs and marks
var _close_jugs: Array = []
var _close_lanterns: Array = []
var _look := 0.0
var _skip := false


## What is around the camera, a few times per second.
func _look_around() -> void:
	_close_jugs = jugs.filter(func(j: Dictionary) -> bool: return j.t < 1.0 and _near(j.at.x))
	_close_lanterns = lanterns.filter(func(l: Dictionary) -> bool: return _near(l.at.x))
	marks = marks.filter(func(k: Dictionary) -> bool: return k.t < MARK_TIME)
	birds = birds.filter(func(b: Dictionary) -> bool: return b.t < 5.0)
	var pl = get_tree().get_first_node_in_group("player")
	if pl:
		_scare(pl.global_position, 170.0)
	_still.redraw()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	var cam := get_viewport().get_camera_2d()
	if cam:
		_middle = cam.get_screen_center_position().x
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
	var feet := PackedVector2Array()
	var walkers: Array = []
	for g in ["player", "remote_player", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node2D and _near(n.global_position.x):
				if feet.size() < 10:
					feet.append(n.global_position)
				if walkers.size() < 10:
					walkers.append(n)
	while feet.size() < 10:
		feet.append(Vector2(-99999, -99999))
	if _grass_mat:
		_grass_mat.set_shader_parameter("feet", feet)
	for l: Dictionary in _close_lanterns:
		for n in walkers:
			var p: Vector2 = n.global_position
			if absf(p.x - l.at.x) < 26.0 and p.y > l.at.y and p.y - 90.0 < l.at.y + 46.0 and "velocity" in n:
				l.v += clampf(n.velocity.x * 0.03, -9.0, 9.0) * delta * 3.0
		l.v += (-22.0 * sin(l.a) + sin(_t * 1.1 + l.at.x) * 0.35) * delta
		l.v *= 1.0 - 0.9 * delta
		l.a = clampf(l.a + l.v * delta, -1.2, 1.2)
	for j: Dictionary in _close_jugs:
		if j.t >= 0.0:
			j.t += delta
	for b: Dictionary in birds:
		if b.t >= 0.0:
			b.t += delta
			if b.t > b.d:
				var k: float = b.t - b.d
				b.at += Vector2(b.dir * (150.0 + 60.0 * sin(b.home.x)), -170.0 - 60.0 * minf(k, 2.0)) * delta
				b.z += signf(b.z + 0.01) * 90.0 * delta
	redraw()


# -- drawing ---------------------------------------------------------------------

func _draw() -> void:
	var b := MeshBrush.new()
	for l: Dictionary in _close_lanterns:
		_draw_lantern(b, l)
	for j: Dictionary in _close_jugs:
		if j.t >= 0.0 and j.t < 1.0:
			_draw_jug(b, j)
	for bird: Dictionary in birds:
		if _near(bird.at.x):
			_draw_bird(b, bird)
	b.commit(self)


func _draw_still() -> void:
	var b := MeshBrush.new()
	for k: Dictionary in marks:
		if _near(k.at.x):
			_draw_mark(b, k)
	for j: Dictionary in _close_jugs:
		if j.t < 0.0:
			_draw_jug(b, j)
	b.commit(_still)


func _draw_mark(b: MeshBrush, k: Dictionary) -> void:
	var a := clampf((MARK_TIME - k.t) / 4.0, 0.0, 1.0)
	var r: float = k.r * 0.6
	var c := Color(0.02, 0.01, 0.02, 0.6 * a)
	var at := Vector3(k.at.x, k.at.y - 1.2, 0)
	b.lathe(at, [[2, -0.4], [r * 0.55, -0.2], [r, 0]], c, Color(c, 0.0))
	for i in 9:
		var t: float = TAU * i / 9.0 + k.at.x
		b.pole(at + Vector3(cos(t), 0, sin(t)) * r * 0.2, at + Vector3(cos(t + 0.2), 0, sin(t + 0.2)) * r * (0.7 + 0.3 * (i % 2)), 2.0, c)
	if k.t < 2.5:
		b.glow_at(at, r, Color(1.0, 0.45, 0.15, 0.4 * (1.0 - k.t / 2.5)))


func _draw_lantern(b: MeshBrush, l: Dictionary) -> void:
	var c: Color = LIGHTS[_region]
	var o := Vector3(0, 0, l.z)
	b.draw_set_transform(l.at, -l.a)
	b.lathe(o, [[1.2, 0], [1.2, 17]], Color(0.2, 0.16, 0.16))
	var low: Vector2 = Vector2(0, 30).rotated(-l.a) + l.at
	b.glow_at(Vector3(low.x, low.y, l.z), 52, Color(c, 0.45))
	if _region == 4:
		b.lathe(o, [[1, 12], [9, 28], [1, 48]], c.lightened(0.25), c)
	else:
		b.lathe(o, [[8, 15], [10, 19]], Color(0.2, 0.15, 0.15))
		b.lathe(o, [[7, 19], [12, 25], [13, 31], [11, 37], [7, 42]], c.lightened(0.3), c.darkened(0.08))
		b.lathe(o, [[8, 42], [7, 45]], Color(0.2, 0.15, 0.15))
		b.lathe(o, [[2.5, 45], [2.5, 58]], c.darkened(0.3))
	b.draw_set_transform(Vector2.ZERO)


func _draw_jug(b: MeshBrush, j: Dictionary) -> void:
	var clay := Color(0.74, 0.48, 0.32) if _region != 4 else Color(0.6, 0.5, 0.78)
	var o := Vector3(j.at.x, j.at.y, j.z)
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
	var o := Vector3(d.at.x, d.at.y, d.z)
	var f: float = d.dir
	if d.t > d.d:
		var wing := sin((d.t + d.d) * 26.0) * 12.0
		b.ball(o + Vector3(0, -7, 0), Vector3(9, 4, 4), c)
		b.ball(o + Vector3(f * 9, -9, 0), Vector3.ONE * 3.4, c)
		for s: float in [-1.0, 1.0]:
			b.quad(o + Vector3(f * 5, -8, 0), o + Vector3(-f * 5, -8, 0), o + Vector3(-f * 6, -8 - wing, s * 17), o + Vector3(f * 1, -8 - wing, s * 17), c.lightened(0.18))
		return
	# Sitzt und pickt hin und wieder.
	var peck := 4.0 if fmod(_t + absf(o.x) * 0.37, 3.1) < 0.35 else 0.0
	b.ball(o + Vector3(-f * 1, -8, 0), Vector3(8, 5, 5), c)
	b.pole(o + Vector3(-f * 6, -7, 0), o + Vector3(-f * 14, -4, 0), 2.4, c.darkened(0.15))
	b.ball(o + Vector3(f * 7, -13 + peck, 0), Vector3.ONE * 4, c.lightened(0.06))
	b.pole(o + Vector3(f * 10, -13 + peck, 0), o + Vector3(f * 15, -12 + peck, 0), 1.2, Color(0.95, 0.65, 0.25))
	for s: float in [-2.0, 2.0]:
		b.pole(o + Vector3(0, -4, s), o + Vector3(0, 0, s), 0.8, Color(0.7, 0.5, 0.3))
