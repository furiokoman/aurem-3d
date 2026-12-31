extends Paint
## What the versus maps do on their own (VersusMaps `extras`), and what the
## modes put on them: the watchfires and the rift of Letzte Wacht.
##
## Everything runs on the clock of the match, so all devices see the same
## without a message. Every device lets it act on its own figures only.

const V := preload("res://data/versus_data.gd")
const HudSign := preload("res://scripts/versus/versus_hud.gd")

const BREAKER_SPEED := 950.0
const BREAKER_WARN := 1.6
const DOOR_STAND := 0.45
const SHIP_EVERY := 32.0             # one of the three goes down
const SHIP_WARN := 5.0
const SHIP_DOWN := 9.0               # stays under
const SHIP_MOVE := 4.0
const SHIP_DEPTH := 520.0

var match_node

var _t := 0.0
var _extras: Array = []
var _front: Paint                   # drawn over the figures
var _hit_wave := -1                  # breaker that is running
var _caught := {}                    # figure -> true, by the running breaker
var _stood := {}                     # figure -> seconds in a door
var _door_rest := {}                 # figure -> seconds until the next door
var _ships: Array = []               # [{body, at, no}]
var _warned := -1
var _doors_art: Array = []


func _ready() -> void:
	z_index = 1
	_extras = MapGen.current.get("extras", [])
	_front = Paint.new()
	_front.z_index = 40
	_front.draw.connect(_draw_front)
	add_child(_front)
	for e: Dictionary in _extras:
		if e.kind == "ship":
			_build_ship(e)
		elif e.kind == "doors":
			for i in e.at.size():
				var n := Paint.new()
				var at: Vector3 = e.at[i]
				n.position = Vector2(at.x, at.y)
				n.depth = 0.0 if Deep.flat else at.z
				n.lane = Vector2.RIGHT if Deep.flat else Deep.lane_of(Vector2(at.x, at.z))
				n.draw.connect(_draw_door.bind(n, e, i))
				add_child(n)
				_doors_art.append(n)


func _figures() -> Array:
	return match_node.figures.values().filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.puppet and p.is_alive())


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	for s: Dictionary in _ships:
		_move_ship(s)
	for id: int in _door_rest.keys():
		_door_rest[id] -= delta
	if match_node.phase == "fight":
		for e: Dictionary in _extras:
			match String(e.kind):
				"breakers":
					_breakers(e)
				"throne":
					_throne(e, delta)
				"doors":
					_doors(e, delta)
				"mushroom":
					_mushroom(e)
				"rifts":
					_edges()
	redraw()
	_front.redraw()
	for n: Paint in _doors_art:
		n.redraw()


# -- Sturmdeck: breakers -------------------------------------------------------------

## [number of the wave, seconds since it was announced]
func _breaker(e: Dictionary) -> Array:
	return [int(match_node.clock / e.every), fmod(match_node.clock, e.every) - (e.every - BREAKER_WARN - _wide() * 2.0 / BREAKER_SPEED)]


## Half of what a breaker runs across.
func _wide() -> float:
	return float(MapGen.current.field) + 250.0


func _breakers(e: Dictionary) -> void:
	var b := _breaker(e)
	if b[1] < 0.0:
		return
	if _hit_wave != b[0]:
		_hit_wave = b[0]
		_caught.clear()
		Sfx.play("warning", 0.7)
	if b[1] < BREAKER_WARN:
		return
	var dir := 1.0 if b[0] % 2 == 0 else -1.0
	var x := _breaker_x(b, dir)
	for r in match_node.own_figures():
		var p = r.figure
		if _caught.has(p) or p.global_position.y < -float(e.top) * 50.0 or absf(p.global_position.x - x) > 60.0:
			continue
		_caught[p] = true
		var was := Deep.enter_at(x, p.depth, Vector2.RIGHT)
		match_node.effect(r, "shove", 0.0, Vector2(dir * 760.0, -260.0), "map")
		r.take_hit(40, Vector2(dir * 300.0, -120.0))
		Deep.leave(was)


func _breaker_x(b: Array, dir: float) -> float:
	return ((b[1] - BREAKER_WARN) * BREAKER_SPEED - _wide()) * dir


# -- Throntreppe, Tempel der Türen, Riesenbaum, Himmel ---------------------------------

func _throne(e: Dictionary, delta: float) -> void:
	for p in _figures():
		if p.spot().distance_to(e.at) < float(e.r) * 50.0:
			p.add_overdrive(7.0 * delta)
			p.add_energy(8.0 * delta)


## Where the doors lead right now: number of a door -> number of the other end.
func door_pairs(e: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(V.running.seed) + int(match_node.clock / e.every) * 7919
	var order: Array = range(e.at.size())
	for i in range(order.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[k]
		order[k] = keep
	var out := {}
	for i in range(0, order.size() - 1, 2):
		out[order[i]] = order[i + 1]
		out[order[i + 1]] = order[i]
	return out


func _doors(e: Dictionary, delta: float) -> void:
	for p in _figures():
		var id: int = p.fighter
		var at := -1
		for i in e.at.size():
			if p.spot().distance_to(e.at[i]) < 46.0:
				at = i
		if at < 0 or absf(p.velocity.x) > 90.0 or _door_rest.get(id, 0.0) > 0.0 or p.state != p.State.NORMAL:
			_stood[id] = 0.0
			continue
		_stood[id] = _stood.get(id, 0.0) + delta
		if _stood[id] >= DOOR_STAND:
			_stood[id] = 0.0
			_door_rest[id] = 1.5
			_carry(p, e.at[door_pairs(e)[at]] + Vector3(0, -4, 0))


func _mushroom(e: Dictionary) -> void:
	for p in _figures():
		var d: Vector3 = p.spot() - e.at
		if Vector2(d.x, d.z).length() < 54.0 and d.y > -50.0 and d.y < 12.0 and p.velocity.y >= 0.0 and p.state != p.State.DASH:
			p.throw_up(Vector2(p.velocity.x, -e.up))
			Sfx.play("jump", 0.6)


## Zerbrochener Himmel: out over the edge, in on the other side.
func _edges() -> void:
	var r: float = MapGen.current.field + 90.0
	for p in _figures():
		if _door_rest.get(p.fighter, 0.0) > 0.0:
			continue
		var at := Vector2(p.global_position.x, p.depth)
		if at.length() > r:
			_door_rest[p.fighter] = 1.2
			var to := -at.normalized() * (r - 60.0)
			_carry(p, Vector3(to.x, p.global_position.y, to.y))


func _carry(p: Node, to: Vector3) -> void:
	GameFeel.spark_at(p, p.global_position + Vector2(0, -44), 0.0, Color(0.75, 0.55, 1.0), 2.0)
	p.set_spot(to)
	p._last = to
	GameFeel.spark_at(p, p.global_position + Vector2(0, -44), 0.0, Color(0.75, 0.55, 1.0), 2.0)
	Sfx.play("dash", 0.6)
	if p == match_node.main.player:
		match_node.main.hud.blink()
		View.cam.snap()


# -- Sinkende Flotte -------------------------------------------------------------------

func _build_ship(e: Dictionary) -> void:
	var body := AnimatableBody3D.new()
	body.collision_layer = Solid.GROUND
	body.collision_mask = 0
	body.set_meta("shaky", true)
	add_child(body)
	var z: Vector3 = e.size
	var turn := PI * 0.5 if e.no != 1 else -PI * 0.5
	var deck: Dictionary = {"k": "hull", "at": Vector3.ZERO, "size": z, "yaw": turn, "n": e.no, "rail": false,
		"color": [Color(0.30, 0.22, 0.17), Color(0.25, 0.22, 0.25), Color(0.22, 0.25, 0.27)][e.no]}
	var works := [deck]
	for k: Array in [[-20.0, 2.3, Vector3(9, 2.6, 12), "deck"], [17.0, 2.1, Vector3(7, 2.4, 8), "deck"], [0.0, 3.4, Vector3(5, 0.4, 5), "plank"]]:
		works.append({"k": "slab", "at": Vector3(0, k[1], k[0] * sin(turn)), "size": k[2], "yaw": turn, "look": k[3], "n": 3})
	for t: float in [-9.0, 9.0]:
		works.append({"k": "post", "at": Vector3(0, 17.0, t), "r": 0.35, "h": 17.0, "look": "mast", "yaw": turn, "n": 1})
	for w: Dictionary in works:
		var b := Works.build(body, w)
		for c in b.get_children():
			var xf: Transform3D = (b as Node3D).transform * (c as Node3D).transform
			b.remove_child(c)
			body.add_child(c)
			c.transform = xf
		b.free()
		if View.on:
			var m := Mason.new(View.place)
			m.region = 1
			m.rock_mat = View.place.terrain[0]
			m.put(body, w)
	_ships.append({"body": body, "at": MapGen.to_m(e.at), "no": e.no})


## Which ship is next and how far down it is: [number, 0 afloat .. 1 under, seconds until it goes].
func _sinking() -> Array:
	var c: float = match_node.clock
	var n := int(c / SHIP_EVERY)
	var k := fmod(c, SHIP_EVERY)
	var start := SHIP_EVERY - SHIP_DOWN - 2.0 * SHIP_MOVE
	var no := (n + int(V.running.seed)) % 3
	if k < start:
		return [no, 0.0, start - k]
	k -= start
	if k < SHIP_MOVE:
		return [no, smoothstep(0.0, 1.0, k / SHIP_MOVE), 0.0]
	return [no, 1.0 - smoothstep(0.0, 1.0, (k - SHIP_MOVE - SHIP_DOWN) / SHIP_MOVE), 0.0]


func ship_offset(no: int) -> float:
	var s := _sinking()
	return SHIP_DEPTH * s[1] if s[0] == no else 0.0


func _move_ship(s: Dictionary) -> void:
	var off := ship_offset(s.no)
	var sink := _sinking()
	if s.no == sink[0] and off == 0.0 and sink[2] < SHIP_WARN:
		off = sin(_t * 9.0) * 3.0
		var n := int(match_node.clock / SHIP_EVERY)
		if _warned != n and match_node.phase == "fight":
			_warned = n
			Sfx.play("warning", 0.6)
	else:
		off += sin(_t * 1.1 + s.no * 2.0) * 3.0
	s.body.position = s.at - Vector3(0, off * 0.02, 0)


# -- the modes -----------------------------------------------------------------------

## A watchfire on a ship goes down with it.
func fire_at(i: int) -> Vector3:
	var at: Vector3 = MapGen.current.fires[i]
	for s: Dictionary in _ships:
		if absf(at.x * 0.02 - s.at.x) < 8.0:
			at.y -= (s.body.position.y - s.at.y) * 50.0
	return at


# -- drawing ---------------------------------------------------------------------------

func _draw() -> void:
	if View.drawing != self:
		return
	var b := MeshBrush.new()
	for e: Dictionary in _extras:
		match String(e.kind):
			"throne":
				_draw_throne(b, e)
			"mushroom":
				var at: Vector3 = e.at
				b.lathe(at, [[9, -30], [10, -14], [14, 0]], Color(0.9, 0.86, 0.76), Color(0.7, 0.62, 0.52))
				b.lathe(at, [[4, -52], [26, -47], [44, -37], [52, -25], [46, -21], [10, -24]], Color(0.92, 0.36, 0.5), Color(0.6, 0.2, 0.32))
				for k in 7:
					var a := k * TAU / 6.0
					var q := 0.0 if k == 6 else 31.0
					b.ball(at + Vector3(cos(a) * q, -45.0 if q > 0.0 else -52.0, sin(a) * q), Vector3(7, 3.5, 7), Color(1.0, 0.92, 0.88))
				var up := fmod(_t * 60.0, 60.0)
				for k in 10:
					var a := k * TAU / 10.0
					var a2 := (k + 1) * TAU / 10.0
					b.pole(at + Vector3(cos(a) * 26.0, -58.0 - up, sin(a) * 26.0), at + Vector3(cos(a2) * 26.0, -58.0 - up, sin(a2) * 26.0), 2.2, Color(1.0, 0.8, 0.85, 0.85 * (1.0 - up / 60.0)))
			"rifts":
				_ring(b, MapGen.current.field + 90.0, 0.35)
	if V.running.get("mode") == "fires":
		for i in match_node.fires.size():
			_draw_fire(b, i)
	b.commit(self)
	if V.running.get("mode") == "fires":
		for i in match_node.fires.size():
			_fire_sign(i)


## A wall of torn light around the middle, r away.
func _ring(b: MeshBrush, r: float, a: float) -> void:
	const N := 48
	if View.on:
		_curtain(r, a)
	for i in N:
		var p := Vector3(cos(TAU * i / N), 0, sin(TAU * i / N)) * r
		var q := Vector3(cos(TAU * (i + 1) / N), 0, sin(TAU * (i + 1) / N)) * r
		for k in 0 if View.on else 3:
			var lo := 500.0 - k * 500.0
			var c := Color(0.55, 0.3, 1.0, a * (1.0 - k * 0.28) * (0.75 + 0.25 * sin(_t * 3.0 + i * 1.7 + k)))
			b.quad(p + Vector3(0, lo, 0), q + Vector3(0, lo, 0), q + Vector3(0, lo - 500.0, 0), p + Vector3(0, lo - 500.0, 0), c)
		var up := fposmod(i * 97.0 + _t * 140.0, 900.0)
		b.pole(p + Vector3(0, -up, 0), p + Vector3(sin(i + _t * 3.0) * 20.0, -up - 60.0, 0), 2.4, Color(0.9, 0.75, 1.0, 0.8))


## In 3D steht die Wand schon fertig da: Sie wird nur enger und flackert.
const CURTAINS := 6
var _walls := {}


func _curtain(r: float, a: float) -> void:
	var full: float = MapGen.current.field + 300.0
	if not _walls.has(a):
		const N := 48
		_walls[a] = []
		for g in CURTAINS:
			var b := MeshBrush.new()
			for i in range(g, N, CURTAINS):
				var p := Vector3(cos(TAU * i / N), 0, sin(TAU * i / N)) * full
				var q := Vector3(cos(TAU * (i + 1) / N), 0, sin(TAU * (i + 1) / N)) * full
				for k in 3:
					var up := Vector3(0, 500.0 - k * 500.0, 0)
					var over := up - Vector3(0, 500, 0)
					b.quad(p + up, q + up, q + over, p + over, Color(0.55, 0.3, 1.0, a * (1.0 - k * 0.28)))
			var s := SolidBrush.new()
			s.add(b)
			var n := s.bake(View.place.solid, View.place.light, View.place.glow)
			add_child(n)
			_walls[a].append(n)
	for g in CURTAINS:
		var n: Node3D = _walls[a][g]
		n.scale = Vector3(r / full, 1.0, r / full)
		n.get_child(0).set_instance_shader_parameter("fade", 0.75 + 0.25 * sin(_t * 3.0 + g * 1.7))


func _draw_throne(b: MeshBrush, e: Dictionary) -> void:
	var c := Color(1.0, 0.82, 0.35)
	var o: Vector3 = e.at
	var r := float(e.r) * 50.0
	b.lathe(o, [[r - 8.0, -2], [r, -7], [r + 8.0, -2]], Color(c, 0.7))
	for k in 12:
		var a := TAU * k / 12.0
		var h := 60.0 + 18.0 * sin(_t * 2.0 + k)
		b.pole(o + Vector3(cos(a) * r, 0, sin(a) * r), o + Vector3(cos(a) * r, -h, sin(a) * r), 4.0, Color(c, 0.3))
	b.glow_at(o + Vector3(0, -70, 0), 150.0, Color(c, 0.35))


## One door, across the way to the middle.
func _draw_door(ci: Paint, e: Dictionary, i: int) -> void:
	var b := MeshBrush.new()
	var pairs := door_pairs(e)
	var left: float = e.every - fmod(match_node.clock, e.every)
	var a := 0.85 if left > 4.0 or Settings.reduce_flashes else 0.5 + 0.35 * sin(_t * 14.0)
	var no := mini(i, pairs.get(i, i))
	var c: Color = V.COLORS[no % V.COLORS.size()]
	var at := Vector2.ZERO
	var o := Vector3.ZERO
	# Ein Türrahmen quer zum Weg, darin leuchtet es.
	for z: float in [-42.0, 42.0]:
		b.block(Rect2(at.x - 9, at.y - 112, 18, 112), z - 7.0, z + 7.0, Color(0.4, 0.33, 0.29), Color(0.33, 0.27, 0.24))
	b.block(Rect2(at.x - 12, at.y - 124, 24, 13), -58, 58, c, c.darkened(0.25))
	b.block(Rect2(at.x - 2, at.y - 111, 4, 110), -35, 35, Color(c.darkened(0.3), 0.6 * a), Color(c.darkened(0.3), 0.6 * a))
	for k in 3:
		var r := fmod(_t * 0.5 + k / 3.0, 1.0)
		var y0 := lerpf(-108.0, -58.0, r)
		var y1 := lerpf(-4.0, -52.0, r)
		var z := lerpf(34.0, 3.0, r)
		var col := Color(c.lightened(0.35), a * (1.0 - r))
		for seg: Array in [[Vector3(-3, y0, -z), Vector3(-3, y0, z)], [Vector3(-3, y1, -z), Vector3(-3, y1, z)], [Vector3(-3, y0, -z), Vector3(-3, y1, -z)], [Vector3(-3, y0, z), Vector3(-3, y1, z)]]:
			b.pole(o + seg[0], o + seg[1], 1.6, col)
	b.glow_at(o + Vector3(0, -55, 0), 100.0, Color(c, 0.5 * a))
	# Türen, die zusammengehören, tragen gleich viele Punkte.
	var dots := no % 4 + 1
	for k in dots:
		b.ball(Vector3(at.x, at.y - 134.0, (k - (dots - 1) * 0.5) * 17.0), Vector3.ONE * 6.0, c.lightened(0.2))
	b.commit(ci)


func _draw_fire(b: MeshBrush, i: int) -> void:
	var f: Array = match_node.fires[i]
	var o := fire_at(i)
	var c: Color = V.TEAMS[f[0]].color if f[0] >= 0 else Color(0.65, 0.63, 0.7)
	b.lathe(o, [[V.FIRE_REACH - 5.0, -2], [V.FIRE_REACH, -6], [V.FIRE_REACH + 5.0, -2]], Color(c, 0.7))
	b.lathe(o, [[2, -2], [V.FIRE_REACH, -2]], Color(c, 0.1))
	var stone := Color(0.42, 0.38, 0.46)
	b.lathe(o, [[13, -20], [27, -6], [29, 0]], stone.darkened(0.2))
	b.lathe(o, [[11, -72], [9, -45], [12, -18]], stone)
	b.lathe(o, [[34, -94], [36, -90], [22, -74], [10, -68]], stone.lightened(0.08), stone.darkened(0.35))
	if f[0] >= 0:
		b.glow_at(o + Vector3(0, -112, 0), 110.0, Color(c, 0.6))
		for k in 7:
			var a := k * 2.4
			var q := 5.0 * sqrt(k)
			var h := 46.0 + 14.0 * sin(_t * 9.0 + k * 1.9) - q * 1.6
			b.flame(o + Vector3(cos(a) * q, -92, sin(a) * q), 9.0, h, Color(c, 0.85) if k % 2 else Color(c.lightened(0.5), 0.8), 3.0 * sin(_t * 7.0 + k), 1.0)


## Wem das Feuer bald gehört: ein Ring über der Schale.
func _fire_sign(i: int) -> void:
	var f: Array = match_node.fires[i]
	var at := fire_at(i)
	var ax: Array = sketch.eye_axes()
	var mid := at + Vector3(0, -176, 0)
	sketch.arc3(mid, ax[0], ax[1], 17.0, 0, TAU, 3.4, Color(0.05, 0.04, 0.08, 0.7), 24)
	if absf(f[1]) > 0.01:
		sketch.arc3(mid, ax[0], ax[1], 17.0, PI * 0.5, PI * 0.5 - TAU * absf(f[1]), 2.8, V.TEAMS[0 if f[1] > 0.0 else 1].color, 24)
	if f[0] >= 0:
		sketch.ball3(mid, Vector3.ONE * 8.0, V.TEAMS[f[0]].color)


func _draw_front() -> void:
	if View.drawing != _front:
		return
	var b := MeshBrush.new()
	if match_node.mode() == "last":
		var r: float = match_node.rift(match_node.clock)
		if r < MapGen.current.field + 280.0:
			_ring(b, r, 0.55)
	for e: Dictionary in _extras:
		if e.kind == "breakers" and match_node.phase == "fight":
			_draw_breaker(b, e)
	b.commit(_front)


func _draw_breaker(b: MeshBrush, e: Dictionary) -> void:
	var w := _breaker(e)
	var top := -float(e.top) * 50.0
	if w[1] < 0.0:
		return
	var dir := 1.0 if w[0] % 2 == 0 else -1.0
	var half := 700.0
	if w[1] < BREAKER_WARN:
		var x: float = -dir * (float(MapGen.current.field) - 60.0)
		var a := 0.8 if Settings.reduce_flashes else 0.5 + 0.4 * sin(_t * 12.0)
		for k in 3:
			for z: float in [-300.0, 0.0, 300.0]:
				var p := Vector3(x + dir * k * 26.0, top + 34.0, z)
				b.pole(p + Vector3(-dir * 8, -16, 0), p + Vector3(dir * 8, 0, 0), 3.0, Color(0.7, 0.92, 1.0, a))
				b.pole(p + Vector3(dir * 8, 0, 0), p + Vector3(-dir * 8, 16, 0), 3.0, Color(0.7, 0.92, 1.0, a))
		return
	var x := _breaker_x(w, dir)
	const N := 24
	var last := []
	for i in N + 1:
		var z := lerpf(-half, half, float(i) / N)
		var wob := 9.0 * sin(_t * 7.0 + i * 1.4)
		var row := [Vector3(x - dir * 190.0, 160, z), Vector3(x - dir * 120.0, top * 0.7 + wob, z), Vector3(x - dir * 20.0, top - 18.0 + wob, z), Vector3(x + dir * 46.0, top + 6.0 + wob, z), Vector3(x + dir * 20.0, top * 0.5, z), Vector3(x + dir * 62.0, 160, z)]
		if i > 0:
			for k in 5:
				var c := Color(0.2, 0.5, 0.62, 0.8).lightened([0.0, 0.1, 0.3, 0.12, 0.02][k])
				b.tri(last[k], last[k + 1], row[k + 1], c, c)
				b.tri(last[k], row[k + 1], row[k], c, c)
			b.pole(last[2], row[2], 6.0, Color(0.9, 0.98, 1.0))
			b.pole(last[3], row[3], 7.0, Color(0.9, 0.98, 1.0))
		b.ball(row[3] + Vector3(dir * 10.0, 14.0 + 20.0 * absf(sin(_t * 9.0 + i)), 12), Vector3.ONE * 7.0, Color(0.9, 0.98, 1.0, 0.8))
		last = row
