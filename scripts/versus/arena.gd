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
const WATER := 150.0
const THRONE := 120.0                # half its depth

var match_node

var _t := 0.0
var _extras: Array = []
var _front: Node2D                   # drawn over the figures
var _hit_wave := -1                  # breaker that is running
var _caught := {}                    # figure -> true, by the running breaker
var _stood := {}                     # figure -> seconds in a door
var _door_rest := {}                 # figure -> seconds until the next door
var _ships: Array = []               # [{body, piece, no}]
var _warned := -1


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


# -- Sturmdeck: breakers -------------------------------------------------------------

## [number of the wave, seconds since it was announced]
func _breaker(e: Dictionary) -> Array:
	return [int(match_node.clock / e.every), fmod(match_node.clock, e.every) - (e.every - BREAKER_WARN - MapGen.current.length / BREAKER_SPEED)]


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
		if _caught.has(p) or p.global_position.y < e.top or absf(p.global_position.x - x) > 60.0:
			continue
		_caught[p] = true
		match_node.effect(r, "shove", 0.0, Vector2(dir * 760.0, -260.0), "map")
		r.take_hit(40, Vector2(dir * 300.0, -120.0))


func _breaker_x(b: Array, dir: float) -> float:
	var way: float = (b[1] - BREAKER_WARN) * BREAKER_SPEED
	return way if dir > 0.0 else MapGen.current.length - way


# -- Throntreppe, Tempel der Türen, Riesenbaum, Himmel ---------------------------------

func _throne(e: Dictionary, delta: float) -> void:
	for p in _figures():
		if p.global_position.x > e.x0 and p.global_position.x < e.x1 and absf(p.depth) < THRONE and absf(p.global_position.y - e.y) < 30.0:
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
			if absf(p.global_position.x - e.at[i].x) < 34.0 and absf(p.depth) < 46.0 and absf(p.global_position.y - e.at[i].y) < 8.0:
				at = i
		if at < 0 or absf(p.velocity.x) > 90.0 or _door_rest.get(id, 0.0) > 0.0 or p.state != p.State.NORMAL:
			_stood[id] = 0.0
			continue
		_stood[id] = _stood.get(id, 0.0) + delta
		if _stood[id] >= DOOR_STAND:
			_stood[id] = 0.0
			_door_rest[id] = 1.5
			_carry(p, e.at[door_pairs(e)[at]] + Vector2(0, -4))


func _mushroom(e: Dictionary) -> void:
	for p in _figures():
		var d: Vector2 = p.global_position - e.at
		if absf(d.x) < 46.0 and absf(p.depth) < 52.0 and d.y > -44.0 and d.y < 12.0 and p.velocity.y >= 0.0 and p.state != p.State.DASH:
			p.throw_up(Vector2(p.velocity.x, -e.up))
			Sfx.play("jump", 0.6)


## Zerbrochener Himmel: out on the left, in on the right.
func _edges() -> void:
	for p in _figures():
		if _door_rest.get(p.fighter, 0.0) > 0.0:
			continue
		var x: float = p.global_position.x
		if x < 26.0 or x > MapGen.current.length - 26.0:
			_door_rest[p.fighter] = 1.2
			var to: float = MapGen.current.length - 60.0 if x < 26.0 else 60.0
			_carry(p, Vector2(to, minf(p.global_position.y, MapGen.floor_at(to) - 4.0)))


func _carry(p: Node, to: Vector2) -> void:
	for at: Vector2 in [p.global_position, to]:
		GameFeel.spark_at(p, at + Vector2(0, -44), 0.0, Color(0.75, 0.55, 1.0), 2.0)
	p.global_position = to
	Sfx.play("dash", 0.6)
	if p == match_node.main.player:
		match_node.main.hud.blink()
		match_node.main.camera.snap()


# -- Sinkende Flotte -------------------------------------------------------------------

func _build_ship(e: Dictionary) -> void:
	var body := AnimatableBody2D.new()
	body.collision_layer = Deep.SOLID
	body.collision_mask = 0
	body.sync_to_physics = true
	_shape(body, Rect2(e.x0, e.y, e.x1 - e.x0, 60.0), false)
	var decks := []
	for m: Dictionary in _extras:
		if m.kind == "mast" and m.no == e.no:
			_shape(body, m.rect, true)
			decks.append(m.rect)
	body.z_index = -3
	var art := Paint.new()
	art.draw.connect(_paint_ship.bind(art, e, decks))
	body.add_child(art)
	add_child(body)
	var piece := {}
	for g: Dictionary in MapGen.current.ground:
		if g.has("own") and is_equal_approx(g.x0, e.x0):
			piece = g
	_ships.append({"body": body, "piece": piece, "no": e.no})


func _shape(body: Node, r: Rect2, one_way: bool) -> void:
	var s := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	s.shape = box
	s.position = r.get_center()
	s.one_way_collision = one_way
	body.add_child(s)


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
	s.body.position.y = off
	if s.piece.is_empty():
		return
	s.piece.y = off
	if off > 60.0:
		s.piece["gone"] = true
	else:
		s.piece.erase("gone")


func _paint_ship(ci, e: Dictionary, decks: Array) -> void:
	var b := MeshBrush.new()
	var x0: float = e.x0
	var x1: float = e.x1
	var y: float = e.y
	var m := (x0 + x1) * 0.5
	var w := Deep.HALF + 20.0
	var c: Color = [Color(0.42, 0.3, 0.22), Color(0.36, 0.29, 0.32), Color(0.31, 0.35, 0.37)][e.no]
	var d := c.darkened(0.45)
	# Rumpf: nach unten schmaler, mit Planken und Bullaugen
	for k in 6:
		var q := k / 6.0
		b.block(Rect2(x0 - 44.0 + q * 70.0, y + 14.0 + k * 36.0, x1 - x0 + 88.0 - q * 140.0, 37), -w * (1.0 - q * 0.45), w * (1.0 - q * 0.45), c.darkened(0.1 * q), c.darkened(0.08 + 0.35 * q))
	b.block(Rect2(x0, y, x1 - x0, 14), -w, w, Color(0.66, 0.56, 0.43), c)
	for k in int((x1 - x0) / 46.0):
		b.block(Rect2(x0 + k * 46.0, y - 0.6, 2.4, 3), -w, w, d, d)
	for s: float in [-1.0, 1.0]:
		b.block(Rect2(x0 - 46, y - 4, x1 - x0 + 92, 12), s * w - 5.0, s * w + 5.0, Color(0.72, 0.5, 0.25), Color(0.6, 0.4, 0.2))
		b.block(Rect2(x0 - 30, y - 44, x1 - x0 + 60, 7), s * w - 5.0, s * w + 5.0, Color(0.72, 0.5, 0.25), Color(0.6, 0.4, 0.2))
		for k in int((x1 - x0) / 90.0) + 1:
			b.pole(Vector3(x0 + 10.0 + k * 90.0, y, s * w), Vector3(x0 + 10.0 + k * 90.0, y - 42, s * w), 3.4, c.lightened(0.12))
		for k in int((x1 - x0) / 120.0):
			var at := Vector3(x0 + 60.0 + k * 120.0, y + 62.0, s * w * 0.94)
			b.ball(at, Vector3(14, 14, 7), d.darkened(0.3))
			b.ball(at + Vector3(0, 0, s * 4.0), Vector3(9, 9, 5), Color(1.0, 0.76, 0.4) if k % 3 else Color(0.1, 0.16, 0.2))
	for off: float in [-300.0, 300.0]:
		b.pole(Vector3(m + off, y, 0), Vector3(m + off, y - 660, 0), 10.0, c.lightened(0.12))
		var sail := Color(0.62, 0.66, 0.66)
		for row: Array in [[-620.0, -430.0, 150.0], [-410.0, -250.0, 190.0]]:
			b.pole(Vector3(m + off, y + row[0], -row[2] - 14.0), Vector3(m + off, y + row[0], row[2] + 14.0), 5.0, c)
			for k in 6:
				var z0 := lerpf(-row[2], row[2], k / 6.0)
				var z1 := lerpf(-row[2], row[2], (k + 1) / 6.0)
				var low0: float = row[1] + 26.0 * sin(k * 2.3)
				var low1: float = row[1] + 26.0 * sin((k + 1) * 2.3)
				b.quad(Vector3(m + off, y + row[0], z0), Vector3(m + off, y + row[0], z1), Vector3(m + off + 26.0, y + low1, z1), Vector3(m + off + 26.0, y + low0, z0), sail.darkened(0.08 * (k % 2)))
	for r: Rect2 in decks:
		b.block(Rect2(r.position, Vector2(r.size.x, 14)), -Deep.PLANK, Deep.PLANK, Color(0.76, 0.66, 0.5), c)
		for x: float in [r.position.x + 12.0, r.end.x - 12.0]:
			for z: float in [-Deep.PLANK + 14.0, Deep.PLANK - 14.0]:
				b.pole(Vector3(x, r.end.y, z), Vector3(lerpf(x, r.get_center().x, 0.15), minf(y, r.end.y + 120.0), z * 0.9), 4.0, d)
	b.commit(ci)


# -- the modes -----------------------------------------------------------------------

## A watchfire on a ship goes down with it.
func fire_at(i: int) -> Vector2:
	var at: Vector2 = MapGen.current.fires[i]
	for s: Dictionary in _ships:
		if not s.piece.is_empty() and at.x > s.piece.x0 and at.x < s.piece.x1:
			at.y += s.body.position.y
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
			"doors":
				_draw_doors(b, e)
			"mushroom":
				var at := Vector3(e.at.x, e.at.y, 0)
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
				for x: float in [0.0, MapGen.current.length]:
					for k in 4:
						var w := 34.0 - k * 7.0 + sin(_t * 3.0 + k) * 4.0
						b.block(Rect2(x - w, -1400, w * 2.0, 2100), -Deep.HALF - 60.0, Deep.HALF + 60.0, Color(0.62, 0.4, 1.0, 0.1 + 0.05 * k), Color(0.62, 0.4, 1.0, 0.1 + 0.05 * k))
	if V.running.get("mode") == "fires":
		for i in match_node.fires.size():
			_draw_fire(b, i)
	b.commit(self)
	if V.running.get("mode") == "fires":
		for i in match_node.fires.size():
			_fire_sign(i)


func _draw_throne(b: MeshBrush, e: Dictionary) -> void:
	var c := Color(1.0, 0.82, 0.35)
	var m: float = (e.x0 + e.x1) * 0.5
	var y: float = e.y
	b.block(Rect2(e.x0, y - 3, e.x1 - e.x0, 4), -THRONE, THRONE, Color(c, 0.35), Color(c, 0.35))
	for k in 12:
		var x := lerpf(e.x0 + 12.0, e.x1 - 12.0, (k % 6) / 5.0)
		var h := 60.0 + 18.0 * sin(_t * 2.0 + k)
		b.pole(Vector3(x, y, THRONE if k < 6 else -THRONE), Vector3(x, y - h, THRONE if k < 6 else -THRONE), 4.0, Color(c, 0.3))
	# Der Sitz selbst, hinten quer zum Weg
	var wood := Color(0.5, 0.37, 0.2)
	b.block(Rect2(m - 20, y - 34, 44, 34), -34, 34, Color(0.75, 0.2, 0.22), wood)
	b.block(Rect2(m + 14, y - 112, 12, 112), -34, 34, wood.lightened(0.1), wood)
	for z: float in [-34.0, 34.0]:
		b.block(Rect2(m - 22, y - 56, 46, 8), z - 6.0, z + 6.0, c.darkened(0.15), c.darkened(0.3))
		b.pole(Vector3(m + 20, y, z), Vector3(m + 20, y - 130, z), 5.0, c.darkened(0.2))
		b.ball(Vector3(m + 20, y - 134, z), Vector3.ONE * 9.0, c)
	b.ball(Vector3(m + 18, y - 122, 0), Vector3(8, 14, 20), c)
	b.glow_at(Vector3(m, y - 70, 0), 150.0, Color(c, 0.35))


func _draw_doors(b: MeshBrush, e: Dictionary) -> void:
	var pairs := door_pairs(e)
	var left: float = e.every - fmod(match_node.clock, e.every)
	var a := 0.85 if left > 4.0 or Settings.reduce_flashes else 0.5 + 0.35 * sin(_t * 14.0)
	for i in e.at.size():
		var at: Vector2 = e.at[i]
		var no := mini(i, pairs.get(i, i))
		var c: Color = V.COLORS[no % V.COLORS.size()]
		var o := Vector3(at.x, at.y, 0)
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


func _draw_fire(b: MeshBrush, i: int) -> void:
	var f: Array = match_node.fires[i]
	var at := fire_at(i)
	var o := Vector3(at.x, at.y, 0)
	var c: Color = V.TEAMS[f[0]].color if f[0] >= 0 else Color(0.65, 0.63, 0.7)
	for s: float in [-1.0, 1.0]:
		b.block(Rect2(at.x + s * V.FIRE_REACH - 3.0, at.y - 3, 6, 4), -Deep.HALF, Deep.HALF, Color(c, 0.7), Color(c, 0.7))
	b.block(Rect2(at.x - V.FIRE_REACH, at.y - 2, V.FIRE_REACH * 2.0, 2), -Deep.HALF, Deep.HALF, Color(c, 0.12), Color(c, 0.12))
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
	var mid := Vector3(at.x, at.y - 176.0, 0)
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
		var r: Vector2 = match_node.rift(match_node.clock)
		var wide: float = MapGen.current.length
		var w := Deep.HALF + 60.0
		for side in 2:
			var x: float = r.x if side == 0 else r.y
			var s := -1.0 if side == 0 else 1.0
			if (side == 0 and x <= -40.0) or (side == 1 and x >= wide + 40.0):
				continue
			for k in 6:
				var q := 14.0 + k * 90.0 + 5.0 * sin(_t * 4.0 + k)
				var c := Color(0.72, 0.45, 1.0, 0.3) if k == 0 else Color(0.25, 0.06, 0.4, 0.28)
				b.block(Rect2(x if s > 0.0 else x - q, -1500, q, 2300), -w, w, c, c)
			for k in 26:
				var at := Vector3(x + s * 3.0, -40.0 - fposmod(k * 97.0 + _t * 140.0, 900.0), (fposmod(k * 0.618, 1.0) - 0.5) * 2.0 * w)
				b.pole(at, at + Vector3(0, -60, sin(k + _t * 3.0) * 20.0), 2.0, Color(0.9, 0.75, 1.0, 0.8))
	for e: Dictionary in _extras:
		if e.kind == "breakers" and match_node.phase == "fight":
			_draw_breaker(b, e)
	if not _ships.is_empty():
		_draw_sea(b)
	b.commit(_front)


func _draw_breaker(b: MeshBrush, e: Dictionary) -> void:
	var w := _breaker(e)
	if w[1] < 0.0:
		return
	var dir := 1.0 if w[0] % 2 == 0 else -1.0
	var half := Deep.HALF + 50.0
	if w[1] < BREAKER_WARN:
		var x: float = 40.0 if dir > 0.0 else MapGen.current.length - 40.0
		var a := 0.8 if Settings.reduce_flashes else 0.5 + 0.4 * sin(_t * 12.0)
		for k in 3:
			for z: float in [-160.0, 0.0, 160.0]:
				var p := Vector3(x + dir * k * 26.0, e.top + 34.0, z)
				b.pole(p + Vector3(-dir * 8, -16, 0), p + Vector3(dir * 8, 0, 0), 3.0, Color(0.7, 0.92, 1.0, a))
				b.pole(p + Vector3(dir * 8, 0, 0), p + Vector3(-dir * 8, 16, 0), 3.0, Color(0.7, 0.92, 1.0, a))
		return
	var x := _breaker_x(w, dir)
	const N := 10
	var last := []
	for i in N + 1:
		var z := lerpf(-half, half, float(i) / N)
		var wob := 9.0 * sin(_t * 7.0 + i * 1.4)
		var row := [Vector3(x - dir * 190.0, 30, z), Vector3(x - dir * 120.0, e.top * 0.7 + wob, z), Vector3(x - dir * 20.0, e.top - 18.0 + wob, z), Vector3(x + dir * 46.0, e.top + 6.0 + wob, z), Vector3(x + dir * 20.0, e.top * 0.5, z), Vector3(x + dir * 62.0, 30, z)]
		if i > 0:
			for k in 5:
				var c := Color(0.2, 0.5, 0.62, 0.8).lightened([0.0, 0.1, 0.3, 0.12, 0.02][k])
				b.tri(last[k], last[k + 1], row[k + 1], c, c)
				b.tri(last[k], row[k + 1], row[k], c, c)
			b.pole(last[2], row[2], 6.0, Color(0.9, 0.98, 1.0))
			b.pole(last[3], row[3], 7.0, Color(0.9, 0.98, 1.0))
		b.ball(row[3] + Vector3(dir * 10.0, 14.0 + 20.0 * absf(sin(_t * 9.0 + i)), 12), Vector3.ONE * 7.0, Color(0.9, 0.98, 1.0, 0.8))
		last = row


func _draw_sea(b: MeshBrush) -> void:
	var x := floorf((View.cam.focus_x() - 1700.0) / 100.0) * 100.0
	var end: float = x + 3400.0
	var w := Deep.HALF + 900.0
	b.block(Rect2(x, WATER - 40.0, end - x, 6), -w, w, Color(0.1, 0.32, 0.42, 0.86), Color(0.08, 0.25, 0.33, 0.85))
	while x < end:
		for k in 6:
			var z := (fposmod(x * 0.0137 + k * 0.37, 1.0) - 0.5) * 2.0 * w
			var y := WATER - 42.0 + sin(_t * 1.6 + x * 0.02 + k) * 2.0
			var l := 26.0 + 12.0 * sin(_t * 1.3 + k + x)
			b.pole(Vector3(x + k * 16.0, y, z - l), Vector3(x + k * 16.0 + 6.0, y, z + l), 2.0, Color(0.75, 0.93, 0.98, 0.75))
		x += 100.0
