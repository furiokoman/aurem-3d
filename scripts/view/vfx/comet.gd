class_name Comet
extends Blast
## Was ein Geschoss oder Strahl in 3D ist: ein Bündel aus Netzen, Partikeln
## und Licht, das seinem Knoten folgt und beim Verschwinden nachglüht. Der
## Knoten selbst (player_projectile.gd, rasengan_ball.gd, beam_fx.gd,
## enemy_projectile.gd) rechnet nur.
##
## Wer durch die Welt fliegt, schlägt auch in sie ein (Ruins.strike) und
## zieht eine Furche in den Boden.

const S := Sketch.S

var who: Node2D
var turn := Basis.IDENTITY
var fwd := Vector3.RIGHT
var _step := Callable()                  # jedes Bild: (delta, fade)
var _end := Callable()
var _flows: Array[GPUParticles3D] = []
var _mats_own: Array[ShaderMaterial] = []
var _shapes: Array[MeshInstance3D] = []
var _lamps: Array = []                   # [Licht, Stärke]
var _bite := 0.0
var _mark := Vector3.INF
var _run := {}
var _quiet := 0


## Gehört zu diesem Knoten schon einer? Sonst einen bauen. Gibt false zurück,
## wenn der Knoten sich selbst malen soll.
static func ride(n: Node2D, make: Callable) -> Comet:
	var c: Variant = n.get_meta("comet") if n.has_meta("comet") else null
	if c != null and is_instance_valid(c) and c.who == n:
		return c
	var out := Comet.new()
	out.life = INF
	out.who = n
	View.place.add_child(out)
	n.set_meta("comet", out)
	n.tree_exiting.connect(out.let_go)
	out._place()
	make.call(out)
	return out


func _place() -> void:
	var g := who.global_position
	var l: Vector2 = who.lane
	var v: Vector2 = who.get("velocity") if "velocity" in who else (who.dir if "dir" in who else Vector2.RIGHT)
	if v == Vector2.ZERO:
		v = Vector2.RIGHT
	v = v.normalized()
	fwd = Vector3(l.x * v.x, -v.y, l.y * v.x).normalized()
	var side := Vector3(-l.y, 0, l.x)
	if v.x < 0.0:
		side = -side
	turn = Basis(fwd, side.cross(fwd).normalized(), side)
	global_transform = Transform3D(turn, Vector3(g.x * S, -g.y * S, who.depth * S))


func _process(delta: float) -> void:
	_t += delta
	if who == null:
		if _t >= life:
			queue_free()
			return
		var k := clampf(1.0 - _t / 0.22, 0.0, 1.0)
		for m in _mats_own:
			m.set_shader_parameter("fade", k)
		for l: Array in _lamps:
			l[0].light_energy = l[1] * k * k
		for f in _ticks:
			f.call(_t / life)
		return
	if not is_instance_valid(who):
		let_go()
		return
	_place()
	visible = who.is_visible_in_tree()
	var fade := 1.0
	if "lifetime" in who and "_t" in who:
		fade = clampf((who.lifetime - who._t) / 0.15, 0.0, 1.0)
	for l: Array in _lamps:
		l[0].light_energy = l[1] * fade * (0.88 + 0.12 * sin(_t * 47.0)) * flash_k()
	if _step.is_valid():
		_step.call(delta, fade)
	for f in _ticks:
		f.call(0.0)


## Der Knoten ist weg: ausglühen, nachrieseln, verschwinden.
func let_go() -> void:
	if who == null:
		return
	if _end.is_valid() and is_instance_valid(who) and not who.get_meta("silent", false) and is_inside_tree():
		_end.call()
	who = null
	_t = 0.0
	life = 1.6
	for f in _flows:
		f.emitting = false


# ---------------------------------------------------------------------------
# Bausteine
# ---------------------------------------------------------------------------

func part(mesh: String, shader: String, vals: Dictionary, size: Vector3, at := Vector3.ZERO) -> MeshInstance3D:
	var m := own(shader, vals)
	_mats_own.append(m)
	var n := shape(mesh, m, size, at)
	n.extra_cull_margin = 2.0
	_shapes.append(n)
	# Die ersten Netze sind immer der Kern, der Rest ist Schmuck.
	n.visible = _shapes.size() <= Budget.PARTS[Budget.level]
	return n


func flow(mesh: String, m: Material, n: int, secs: float, o: Dictionary, at := Vector3.ZERO) -> GPUParticles3D:
	o.flow = true
	var p := spray(mesh, m, n, secs, o, at)
	_flows.append(p)
	return p


func shine(c: Color, energy: float, reach: float, at := Vector3.ZERO) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = energy
	l.position = at
	l.light_volumetric_fog_energy = 2.0
	add_child(l)
	Budget.lamp(l)
	_lamps.append([l, energy])


## Trifft, was am Weg steht; alle 0,07 s.
func bite(delta: float, reach: float, power: float, push := 4.0) -> bool:
	_bite -= delta
	if _bite > 0.0:
		return false
	_bite = 0.07
	return View.place.ruins.strike(global_position, reach, power, fwd * push, get_instance_id())


## Furche im Boden, wenn er nah genug ist.
func furrow(c: Color, r: float, high: float) -> float:
	var y := floor_under(global_position, high)
	if is_nan(y):
		return NAN
	var at := Vector3(global_position.x, y, global_position.z)
	if _mark == Vector3.INF or _mark.distance_to(at) > 0.25:
		_mark = at
		View.place.drag(_run, at, r, Color(c.r, c.g, c.b) * 0.8)
	return y


# ---------------------------------------------------------------------------
# Fähigkeiten
# ---------------------------------------------------------------------------

const DUST := Color(0.72, 0.66, 0.58)


## Aufgewirbelter Staub und Brocken am Boden, mitgeführt.
func _wake(c: Color, w: float, n: int) -> Array[GPUParticles3D]:
	var a := flow("quad", mat("puff"), n, 1.1, {"dir": Vector3.UP, "spread": 50.0, "speed": [0.6, 2.2], "gravity": 0.2, "size": [0.3 * w, 0.8 * w], "box": Vector3(0.2, 0.05, 0.5 * w), "grow": OUT, "damp": 1.0, "ramp": [Color(DUST, 0.0), Color(DUST.lerp(c, 0.15), 0.4), Color(DUST, 0.0)]})
	var b := flow("chunk", mat("debris"), n, 0.9, {"dir": Vector3.UP, "spread": 40.0, "speed": [2.0, 5.5], "size": [0.03, 0.13 * sqrt(w)], "box": Vector3(0.2, 0.05, 0.4 * w), "grow": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [Color(0.6, 0.53, 0.45), Color(0.55, 0.5, 0.44)], "spin": 500.0, "tumble": true})
	a.top_level = true
	b.top_level = true
	return [a, b]


func _wake_at(w: Array[GPUParticles3D], y: float) -> void:
	for p in w:
		p.emitting = not is_nan(y)
		if not is_nan(y):
			p.global_transform = Transform3D(turn, Vector3(global_position.x, y + 0.08, global_position.z))


static func rift(n: Node2D, h: float, tilts: Array, rim: Color, inside: Color, k: float, ember := false) -> void:
	ride(n, func(c: Comet) -> void:
		var hi := bright(rim)
		for a: float in tilts:
			for s in [["blade", 0.0], ["shell", 1.0]]:
				var m := c.part(s[0], "blade", {"color": hi, "core": inside, "shell": s[1], "power": k}, Vector3.ONE * h)
				m.rotation.x = a
		if k > 1.05:
			# Große Formen ziehen ein Nachbild hinter sich her.
			var m := c.part("shell", "blade", {"color": hi, "core": inside, "shell": 1.0, "power": 0.6}, Vector3(1.5, 1.12, 1.4) * h, Vector3(-0.6 * h, 0, 0))
			m.rotation.x = tilts[0]
		c.part("quad", "halo", {"color": hi * 0.7, "rays": 0.6}, Vector3.ONE * h * 1.5)
		c.shine(hi, 2.6 + h, 4.0 + h * 2.5)
		c.flow("spark", mat("spark"), int(40 * h), 0.55, {"dir": -Vector3.RIGHT, "spread": 26.0, "speed": [2.0, 8.0], "gravity": 1.0, "size": [0.15, 0.5], "box": Vector3(0.1, h * 0.8, h * 0.5), "grow": SHRINK, "ramp": [hi.lerp(Color.WHITE, 0.5), hi, Color(hi, 0.0)]})
		if ember:
			c.flow("quad", mat("flame"), int(26 * h), 0.45, {"dir": -Vector3.RIGHT, "spread": 20.0, "speed": [1.0, 4.0], "gravity": -2.0, "size": [0.2 * h, 0.45 * h], "box": Vector3(0.1, h * 0.7, h * 0.3), "grow": SHRINK, "ramp": [Color(1.0, 0.75, 0.3, 0.9), Color(1.0, 0.4, 0.1, 0.7), Color(0.6, 0.1, 0.05, 0.0)]})
		var wake := c._wake(hi, h, int(16 + 10 * h))
		var spark := [0.0]
		c._step = func(delta: float, fade: float) -> void:
			for m in c._mats_own:
				m.set_shader_parameter("fade", fade)
			c.bite(delta, h * 0.95, 1.1 * h * k, 5.0)
			c._wake_at(wake, c.furrow(hi, 0.32 * h + 0.1, h * 1.25 + 0.5))
			spark[0] -= delta
			if k > 0.95 and h > 0.9 and spark[0] <= 0.0:
				spark[0] = 0.12
				var up := c.turn * (Basis(Vector3.RIGHT, tilts[0]) * Vector3(-0.3, randf_range(-1, 1), 0))
				start(c.global_position, 0.4).bolt(c.global_position + up * h, c.global_position + up * h * 0.3 - c.fwd * h * randf_range(1.0, 2.2), hi, 0.05 + 0.02 * h, 0.2, 1)
		c._end = func() -> void:
			var b := start(c.global_position, 0.8)
			b.flare(hi, h * 1.4, Vector3.ZERO, 0.22)
			b.dome(hi, h * 1.1, Vector3.ZERO, 0.6)
			b.spray_sparks(hi, int(40 * h), 9.0, 0.5, {"dir": c.fwd, "spread": 70.0}))


## Mahlstrom.
static func whirl(n: Node2D, r: float, col: Color, elements: Array) -> void:
	ride(n, func(c: Comet) -> void:
		var hi := bright(col)
		var ball := c.part("ball", "orb", {"color": hi, "mode": 1.0, "spin": 4.0}, Vector3.ONE * r)
		c.part("ball", "orb", {"color": hi, "core": Color.WHITE, "mode": 0.0, "power": 1.1}, Vector3.ONE * r * 0.38)
		c.part("ball", "orb", {"color": hi, "mode": 2.0}, Vector3.ONE * r * 1.7)
		c.part("quad", "halo", {"color": hi * 0.8, "rays": 0.5}, Vector3.ONE * r * 2.6)
		var discs := []
		for i in 3:
			var d := c.part("disc", "swirl", {"color": hi.lerp(Color.WHITE, 0.25 * i), "spin": 5.0 + 2.0 * i, "hole": 0.38}, Vector3.ONE * r * (2.4 - 0.3 * i))
			d.rotation = Vector3(0.35 + i * 1.05, 0.0, 0.4 * i)
			discs.append(d)
		c.shine(hi, 2.5 + r * 2.0, 4.0 + r * 4.0)
		c.flow("spark", mat("spark"), 60, 0.5, {"skin": r * 2.8, "speed": [0.0, 0.5], "gravity": 0.0, "suck": r * 40.0, "size": [0.15, 0.4], "ramp": [Color(hi, 0.0), hi, Color.WHITE]})
		c.flow("spark", mat("spark"), 50, 0.45, {"skin": r * 0.9, "speed": [1.0, 5.0], "gravity": 0.0, "size": [0.12, 0.35], "grow": SHRINK, "swirl": 3.0, "ramp": [Color.WHITE, hi, Color(hi, 0.0)]})
		if "fire" in elements:
			c.flow("quad", mat("flame"), 60, 0.5, {"skin": r * 0.7, "dir": -Vector3.RIGHT, "spread": 30.0, "speed": [1.0, 4.5], "gravity": -2.0, "size": [r * 0.35, r * 0.8], "grow": SHRINK, "ramp": [Color(1.0, 0.8, 0.35, 0.9), Color(1.0, 0.4, 0.1, 0.7), Color(0.5, 0.1, 0.05, 0.0)]})
		if "water" in elements:
			c.flow("quad", mat("puff"), 30, 0.7, {"skin": r * 1.1, "speed": [0.3, 1.5], "gravity": 4.0, "size": [r * 0.2, r * 0.5], "grow": OUT, "ramp": [Color(0.8, 0.92, 1.0, 0.0), Color(0.7, 0.88, 1.0, 0.45), Color(0.8, 0.9, 1.0, 0.0)]})
		if "earth" in elements:
			c.flow("chunk", mat("debris"), 36, 0.8, {"skin": r * 1.5, "speed": [0.5, 2.0], "gravity": 0.0, "suck": 12.0, "size": [r * 0.08, r * 0.3], "ramp": [Color(0.7, 0.52, 0.34), Color(0.6, 0.45, 0.3)], "spin": 600.0, "tumble": true})
		var wake := c._wake(hi, r * 1.6, 34)
		var next := [0.0]
		c._step = func(delta: float, _fade: float) -> void:
			for i in discs.size():
				discs[i].rotation.x += delta * (1.7 - i * 1.2)
				discs[i].rotation.z += delta * (0.9 + i * 0.7)
			ball.rotation.y += delta * 6.0
			var grind: float = c.who.get("_grind") if "_grind" in c.who else 0.0
			c.bite(delta, r * 1.35, 0.5 + r * 0.8, 3.0)
			c._wake_at(wake, c.furrow(hi, 0.3 + r * 0.5, r * 2.0 + 0.8))
			next[0] -= delta
			if next[0] <= 0.0 and ("lightning" in elements or grind > 0.0):
				next[0] = 0.07
				var o := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
				var b := start(c.global_position, 0.3)
				b.bolt(c.global_position + o * r * 0.8, c.global_position + o * r * randf_range(2.0, 3.6), Color(1.0, 0.95, 0.45) if "lightning" in elements else hi, 0.05 + r * 0.05, 0.14, 1)
				if grind > 0.0:
					b.spray_sparks(hi, 18, 10.0, 0.5, {"dir": -c.fwd + Vector3.UP * 0.4, "spread": 60.0})
		c._end = func() -> void:
			var b := start(c.global_position, 1.0)
			b.flare(hi, r * 4.0, Vector3.ZERO, 0.25)
			b.dome(hi, r * 3.0)
			b.spray_sparks(hi, 70, 12.0, 0.55))


## Kleine und große Kugeln: Lichtpfeil, Geschosse der Gegner, Bossbälle.
static func ball(n: Node2D, r: float, col: Color, power: float, fiery := false, dart := 1.0) -> void:
	ride(n, func(c: Comet) -> void:
		var hi := bright(col)
		c.part("ball", "orb", {"color": hi, "core": hi.lerp(Color.WHITE, 0.8), "mode": 0.0}, Vector3(r * dart, r, r))
		c.part("quad", "halo", {"color": hi * 0.9, "rays": 0.8 if r > 0.3 else 0.3}, Vector3.ONE * r * 3.6)
		if r > 0.3:
			c.part("ball", "orb", {"color": hi, "mode": 1.0, "spin": 2.5, "power": 0.6}, Vector3.ONE * r * 1.35)
			var d := c.part("disc", "swirl", {"color": hi, "spin": 5.0, "hole": 0.4}, Vector3.ONE * r * 2.4)
			d.rotation = Vector3(0, 0, PI * 0.5)
		c.shine(hi, 1.4 + r * 3.0, 3.0 + r * 5.0)
		c.flow("spark", mat("spark"), int(24 + 40 * r), 0.4, {"dir": -Vector3.RIGHT, "spread": 14.0, "speed": [1.0, 6.0], "gravity": 1.0, "size": [0.12, 0.3 + r * 0.3], "ball": r * 0.6, "grow": SHRINK, "ramp": [Color.WHITE, hi, Color(hi, 0.0)]})
		if fiery or r > 0.3:
			c.flow("quad", mat("flame"), int(24 + 30 * r), 0.5, {"dir": -Vector3.RIGHT, "spread": 18.0, "speed": [0.5, 3.0], "gravity": -1.5, "size": [r * 0.5, r * 1.1], "ball": r * 0.5, "grow": SHRINK, "ramp": [Color(hi.lerp(Color.WHITE, 0.3), 0.9), Color(hi, 0.7), Color(hi.darkened(0.5), 0.0)]})
		if fiery:
			c.flow("quad", mat("puff"), 22, 1.2, {"dir": Vector3.UP, "spread": 30.0, "speed": [0.2, 0.9], "gravity": -0.8, "size": [r * 0.6, r * 1.3], "ball": r * 0.3, "grow": OUT, "ramp": [Color(0.25, 0.22, 0.22, 0.0), Color(0.25, 0.22, 0.22, 0.5), Color(0.3, 0.3, 0.3, 0.0)]})
		c._step = func(delta: float, fade: float) -> void:
			for m in c._mats_own:
				m.set_shader_parameter("fade", fade)
			c.bite(delta, r + 0.15, power, 3.0)
		c._end = func() -> void:
			if r > 0.45:
				boom(c.global_position, r * 2.2, hi, 0.7)
			else:
				Blast.hit(c.global_position, -c.fwd, hi, 0.7 + r * 1.5))


## Druckball der Fäuste: man sieht nur, wie die Luft sich biegt.
static func air_ball(n: Node2D, r: float, col: Color) -> void:
	ride(n, func(c: Comet) -> void:
		var hi := bright(col)
		if WorldLook.rich():
			c.shape("ball", own("lens", {"k": 0.0, "bend": 0.09}), Vector3.ONE * r * 1.4)
		c.shape("ball", own("shock", {"k": 0.15, "color": Color(hi, 0.7), "sharp": 2.0}), Vector3.ONE * r)
		for i in 3:
			var d := c.part("disc", "swirl", {"color": hi.lerp(Color.WHITE, 0.4), "spin": 6.0, "hole": 0.5}, Vector3.ONE * r * (1.9 - 0.4 * i), Vector3(-0.35 * i * r, 0, 0))
			d.rotation = Vector3(0, 0, PI * 0.5)
		c.shine(hi, 1.0, 4.0)
		var wake := c._wake(hi, r * 1.4, 20)
		c._step = func(delta: float, _fade: float) -> void:
			c.bite(delta, r * 1.2, 0.8, 6.0)
			var y := floor_under(c.global_position, r + 1.3)
			c._wake_at(wake, y)
		c._end = func() -> void:
			var b := start(c.global_position, 0.6)
			b.dome(hi, r * 2.6)
			b.spray_sparks(hi, 24, 8.0, 0.4))


## Wasserwand.
static func surge(n: Node2D, high: float, half: float, col: Color) -> void:
	ride(n, func(c: Comet) -> void:
		var w := c.part("surge", "surge", {"color": col}, Vector3(high * 0.9, high, half), Vector3(0, 0, 0))
		c.shine(bright(col), 1.6, high * 3.0, Vector3(0, high, 0))
		var o := {"dir": Vector3(0.6, 1, 0), "spread": 40.0, "speed": [1.0, 5.0], "gravity": 9.0, "box": Vector3(0.3, 0.2, half)}
		var foam := c.flow("quad", mat("puff"), 60, 0.9, o.merged({"size": [0.25, 0.8], "grow": OUT, "ramp": [Color(0.9, 0.96, 1.0, 0.0), Color(0.9, 0.96, 1.0, 0.6), Color(0.9, 0.96, 1.0, 0.0)]}))
		var foot := c.flow("quad", mat("puff"), 50, 0.8, o.merged({"size": [0.4, 1.1], "grow": OUT, "speed": [0.5, 2.5], "ramp": [Color(0.88, 0.95, 1.0, 0.0), Color(0.88, 0.95, 1.0, 0.55), Color(0.9, 0.96, 1.0, 0.0)]}))
		var drops := c.flow("spark", mat("spark"), 80, 0.8, o.merged({"size": [0.08, 0.25], "ramp": [Color(0.7, 0.85, 1.0, 0.8), Color(0.5, 0.75, 1.0, 0.4), Color(0.5, 0.7, 1.0, 0.0)]}))
		c._step = func(delta: float, fade: float) -> void:
			for m in c._mats_own:
				m.set_shader_parameter("fade", fade)
			var y := floor_under(c.global_position, high * 2.0)
			var low := (y - c.global_position.y) if not is_nan(y) else -high * 0.4
			w.position.y = low - 0.1
			foam.position = Vector3(high * 0.3, low + high * 0.95, 0)
			drops.position = foam.position
			foot.position = Vector3(high * 0.1, low + 0.2, 0)
			c._bite -= delta
			if c._bite <= 0.0:
				c._bite = 0.1
				for z in 5:
					View.place.ruins.strike(c.global_position + c.turn.z * half * (z - 2) * 0.45 + Vector3(0, low + high * 0.4, 0), high * 0.5, 1.2, c.fwd * 5.0, c.get_instance_id()))


## Sonnenlanze und andere Strahlen. h = Dicke (m), l = Länge (m).
static func lance(n: Node2D, h: float, l: float, col: Color, inside: Color, tier: int, held: Callable) -> Comet:
	return ride(n, func(c: Comet) -> void:
		var hi := bright(col)
		var tubes := []
		for q: Array in [[0.34, 0.0, 1.0], [0.62, 1.0, 1.0], [0.95 + 0.12 * tier, 1.0, -0.7], [1.7 + 0.35 * tier, 2.0, 1.0]]:
			tubes.append([c.part("tube", "beam", {"color": hi, "core": inside, "layer": q[1], "twist": q[2] * (1.0 + 0.3 * tier)}, Vector3.ONE), q[0]])
		var mouth := c.part("ball", "orb", {"color": hi, "core": inside, "mode": 0.0}, Vector3.ONE)
		var sun := c.part("quad", "halo", {"color": hi, "rays": 1.6}, Vector3.ONE)
		var far := c.part("quad", "halo", {"color": hi, "rays": 2.0}, Vector3.ONE)
		var tip := c.part("ball", "orb", {"color": hi, "core": inside, "mode": 0.0}, Vector3.ONE)
		var disc := c.part("disc", "swirl", {"color": hi, "spin": 6.0, "hole": 0.3}, Vector3.ONE)
		disc.rotation = Vector3(0, 0, PI * 0.5)
		for i in 4 if WorldLook.fine else 1:
			c.shine(hi, 3.5 + h * 2.0, 5.0 + h * 3.0, Vector3(l * (0.04 + i * 0.3), 0.3, 0))
		var o := {"dir": Vector3.RIGHT, "spread": 14.0, "gravity": 0.0, "grow": SHRINK}
		c.flow("spark", mat("spark"), 150, 0.5, o.merged({"speed": [6.0, 22.0], "size": [0.3, 0.9], "box": Vector3(l * 0.45, h * 0.5, h * 0.5), "ramp": [Color(hi, 0.0), hi.lerp(Color.WHITE, 0.6), Color(hi, 0.0)]}), Vector3(l * 0.45, 0, 0))
		var blow := c.flow("spark", mat("spark"), 90, 0.55, {"dir": -Vector3.RIGHT, "spread": 85.0, "speed": [4.0, 14.0], "gravity": 6.0, "size": [0.3, 0.8], "grow": SHRINK, "ramp": [Color.WHITE, hi, Color(hi, 0.0)]})
		var burn := c.flow("quad", mat("flame"), 40, 0.5, {"speed": [1.0, 4.0], "gravity": -1.0, "size": [h * 0.5, h * 1.1], "ball": h * 0.5, "grow": SHRINK, "ramp": [Color(hi, 0.9), Color(hi, 0.6), Color(hi.darkened(0.4), 0.0)]})
		c.flow("quad", mat("puff"), 40, 1.2, {"dir": Vector3.UP, "spread": 60.0, "speed": [0.3, 1.6], "gravity": -0.2, "size": [0.5, 1.2], "box": Vector3(l * 0.45, 0.1, h), "grow": OUT, "ramp": [Color(DUST, 0.0), Color(DUST.lerp(hi, 0.2), 0.3), Color(DUST, 0.0)]}, Vector3(l * 0.45, -0.8, 0))
		var tick := [0.0, 0.0]
		c._step = func(delta: float, _f: float) -> void:
			var s: Array = held.call()   # [Dicke, Stärke, Länge, Vorwärts]
			c.fwd = s[3]
			var side := c.fwd.cross(Vector3.UP).normalized()
			if side == Vector3.ZERO:
				side = Vector3.BACK
			c.turn = Basis(c.fwd, side.cross(c.fwd).normalized(), side)
			c.global_basis = c.turn
			var hh: float = s[0]
			var a: float = s[1]
			var ll: float = s[2]
			for m in c._mats_own:
				m.set_shader_parameter("fade", a)
				m.set_shader_parameter("len", ll)
			for t: Array in tubes:
				t[0].scale = Vector3(ll, hh * 0.5 * t[1], hh * 0.5 * t[1])
			mouth.scale = Vector3.ONE * hh * (0.40 + 0.05 * sin(c._t * 41.0))
			sun.scale = Vector3.ONE * hh * (1.7 + 0.3 * tier)
			tip.position = c.fwd * 0.0 + Vector3(ll * 0.97, 0, 0)
			tip.scale = Vector3(1.5, 0.8, 0.8) * hh * (0.5 + 0.08 * sin(c._t * 53.0))
			far.position = tip.position
			far.scale = Vector3.ONE * hh * 3.6
			disc.scale = Vector3.ONE * hh * (1.7 + 0.3 * tier)
			blow.position = tip.position
			burn.position = tip.position
			tick[0] -= delta
			if tick[0] <= 0.0 and a > 0.4:
				tick[0] = 0.1
				var p := 1.0
				while p < ll:
					View.place.ruins.strike(c.global_position + c.fwd * p, hh * 0.6 + 0.2, 0.35 + 0.25 * hh, c.fwd * 4.0, c.get_instance_id())
					p += maxf(hh, 1.6)
				View.place.ruins.strike(c.global_position + c.fwd * ll, hh * 1.4 + 0.4, 0.8 + 0.5 * hh, c.fwd * 5.0, c.get_instance_id())
			tick[1] -= delta
			if tick[1] <= 0.0 and a > 0.4:
				tick[1] = 0.055
				var q := randf_range(0.02, 0.8)
				var o2 := (c.turn.y * randf_range(-1, 1) + c.turn.z * randf_range(-1, 1)).normalized() * hh * 0.6
				start(c.global_position, 0.3).bolt(c.global_position + c.fwd * ll * q + o2, c.global_position + c.fwd * (ll * q + randf_range(1.5, 3.5)) - o2 * randf_range(-0.6, 1.4), hi.lerp(Color.WHITE, 0.3), 0.06 + 0.03 * hh, 0.16, 1)
		)


## Zündung einer Lanze: Rückstoß in die Luft.
static func ignite(at: Vector3, way: Vector3, h: float, col: Color) -> void:
	var b := start(at, 1.0)
	b.lamp(col, 8.0 + h * 3.0, 12.0, Vector3.ZERO, 0.4)
	b.flare(col, 2.2 + h * 1.6, Vector3.ZERO, 0.35, 2.0)
	b.dome(col, 1.4 + h * 1.5)
	b.spray_sparks(col, 90, 16.0, 0.7, {"dir": way, "spread": 40.0})
	var y := floor_under(at, 2.5)
	if not is_nan(y):
		b.ground_ring(col, 3.0 + h * 2.0, Vector3(0, y - at.y, 0))
		b.spray("quad", mat("puff"), 26, 1.3, {"ring": 0.8, "out": 4.0 + h * 2.0, "dir": Vector3.UP, "spread": 20.0, "speed": [0.1, 0.6], "gravity": -0.1, "size": [0.5, 1.1], "grow": OUT, "damp": 3.0, "ramp": [Color(DUST, 0.0), Color(DUST, 0.45), Color(DUST, 0.0)]}, Vector3(0, y - at.y + 0.25, 0))
	View.punch(at, clampf(0.35 + h * 0.3, 0.0, 1.0))


## Brennender Boden.
static func blaze(n: Node2D, half: Vector2, high: float) -> void:
	ride(n, func(c: Comet) -> void:
		var box := Vector3(half.x, 0.05, half.y)
		c.flow("quad", mat("flame"), int(26 + 30 * half.x), 0.75, {"dir": Vector3.UP, "spread": 8.0, "speed": [0.6 * high, 1.8 * high], "gravity": -1.2, "size": [0.25 * high, 0.55 * high], "box": box, "grow": SHRINK, "ramp": [Color(1.0, 0.72, 0.3, 0.0), Color(1.0, 0.52, 0.14, 0.9), Color(0.9, 0.2, 0.06, 0.0)]}, Vector3(0, 0.3 * high, 0))
		c.flow("spark", mat("spark"), 16, 1.2, {"dir": Vector3.UP, "spread": 25.0, "speed": [1.0, 3.0], "gravity": -1.0, "size": [0.05, 0.14], "box": box, "swirl": 1.5, "ramp": [Color(1.0, 0.7, 0.3), Color(1.0, 0.35, 0.1, 0.0)]}, Vector3(0, 0.3, 0))
		c.flow("quad", mat("puff"), 10, 1.8, {"dir": Vector3.UP, "spread": 14.0, "speed": [0.6, 1.4], "gravity": -0.5, "size": [0.35, 0.8], "box": box, "grow": OUT, "ramp": [Color(0.2, 0.18, 0.18, 0.0), Color(0.24, 0.22, 0.22, 0.35), Color(0.3, 0.29, 0.3, 0.0)]}, Vector3(0, high, 0))
		c.shine(Color(1.0, 0.5, 0.18), 2.2, 4.0 + half.x * 2.0, Vector3(0, 0.6, 0))
		View.place.scar(c.global_position, clampf(half.x, 0.4, 2.0), Color(1.0, 0.4, 0.12)))


## Leerensäule der Bosse.
static func column(n: Node2D, w: float, h: float, col: Color) -> void:
	ride(n, func(c: Comet) -> void:
		c.turn = Basis.IDENTITY
		var hi := bright(col)
		for i in 3:
			c.part("column", "pillar", {"color": hi.lerp(Color.WHITE, 0.4 * (2 - i) * 0.5), "dens": 1.5}, Vector3(w * (0.45 + 0.4 * i), h * (1.1 - 0.15 * i), w * (0.45 + 0.4 * i)))
		c.part("quad", "halo", {"color": hi, "rays": 1.5}, Vector3.ONE * w * 3.0, Vector3(0, 0.4, 0))
		c.shine(hi, 6.0, h * 1.2, Vector3(0, 1.0, 0))
		c.flow("spark", mat("spark"), 90, 0.7, {"dir": Vector3.UP, "spread": 10.0, "speed": [4.0, 14.0], "gravity": 0.0, "size": [0.3, 0.8], "box": Vector3(w * 0.7, 0.1, w * 0.7), "grow": SHRINK, "ramp": [Color.WHITE, hi, Color(hi, 0.0)]})
		boom(c.global_position + Vector3(0, 0.3, 0), w * 2.2, hi, 1.0)
		c._step = func(_delta: float, fade: float) -> void:
			c.global_basis = Basis.IDENTITY
			for m in c._mats_own:
				m.set_shader_parameter("fade", fade))


# ---------------------------------------------------------------------------
# Laden, Auren
# ---------------------------------------------------------------------------

## Was sich vor den Händen sammelt. Muss jedes Bild gerufen werden; bleibt der
## Ruf aus, erlischt es.
static func gather(n: Node2D, at: Vector3, r: float, col: Color, inside: Color, power: float, mode: float) -> void:
	var c: Comet = n.get_meta("gather") if n.has_meta("gather") and is_instance_valid(n.get_meta("gather")) else null
	if c == null or c.who == null or c.get_meta("mode") != mode:
		if c != null and c.who != null:
			c.let_go()
		c = Comet.new()
		c.life = INF
		c.who = n
		c.set_meta("mode", mode)
		View.place.add_child(c)
		n.set_meta("gather", c)
		n.tree_exiting.connect(c.let_go)
		var hi := bright(col)
		if mode < 1.5:
			c.part("ball", "orb", {"color": hi, "core": inside, "mode": mode}, Vector3.ONE)
			c.part("ball", "orb", {"color": hi, "core": Color.WHITE, "mode": 0.0}, Vector3.ONE * 0.42)
			var d := c.part("disc", "swirl", {"color": hi, "spin": 7.0, "hole": 0.4}, Vector3.ONE * 2.5)
			d.rotation = Vector3(0.4, 0, 0.3)
			d = c.part("disc", "swirl", {"color": hi, "spin": 5.0, "hole": 0.4}, Vector3.ONE * 2.2)
			d.rotation = Vector3(1.3, 0, 0.9)
		c.part("quad", "halo", {"color": hi, "rays": 1.2}, Vector3.ONE * 3.2)
		c.shine(hi, 3.0, 7.0)
		c.flow("spark", mat("spark"), 80, 0.55, {"skin": 2.2, "speed": [0.0, 0.3], "gravity": 0.0, "suck": 17.0, "size": [0.15, 0.45], "ramp": [Color(hi, 0.0), hi, Color.WHITE]}).top_level = true
		c.flow("chunk", mat("debris"), 34, 1.6, {"dir": Vector3.UP, "spread": 12.0, "speed": [0.4, 1.8], "gravity": -0.3, "size": [0.03, 0.12], "box": Vector3(1.6, 0.05, 1.6), "grow": [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [Color(0.62, 0.55, 0.48), Color(0.58, 0.52, 0.46)], "spin": 200.0, "tumble": true}).top_level = true
		c.flow("quad", mat("puff"), 26, 1.1, {"ring": 1.5, "out": 1.4, "dir": Vector3.UP, "spread": 20.0, "speed": [0.1, 0.4], "gravity": -0.1, "size": [0.3, 0.7], "grow": OUT, "ramp": [Color(DUST, 0.0), Color(DUST, 0.32), Color(DUST, 0.0)]}).top_level = true
		c.set_meta("next", 0.0)
		c.set_meta("ring", 0.4)
	c._quiet = 0
	c.global_position = at
	c.set_meta("at", at)
	c.set_meta("r", r)
	c.set_meta("power", power)
	c.set_meta("col", bright(col))
	c._step = c._gathering


func _gathering(delta: float, _fade: float) -> void:
	_quiet += 1
	if _quiet > 3:
		let_go()
		return
	var at: Vector3 = get_meta("at")
	var r: float = get_meta("r")
	var power: float = get_meta("power")
	var col: Color = get_meta("col")
	global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r * (1.0 + 0.05 * sin(_t * 40.0))), at)
	var foot := Vector3(who.global_position.x, -who.global_position.y, who.depth / S) * S
	_flows[0].global_position = at
	_flows[1].global_position = foot + Vector3(0, 0.05, 0)
	_flows[2].global_position = foot + Vector3(0, 0.2, 0)
	_flows[1].amount_ratio = clampf(power * 0.5, 0.05, 1.0)
	_flows[2].amount_ratio = clampf(power * 0.6, 0.1, 1.0)
	_lamps[0][1] = 1.5 + 2.0 * minf(power, 4.0)
	var next: float = get_meta("next") - delta
	if next <= 0.0 and power > 0.5:
		next = 0.16 / clampf(power, 0.7, 3.0)
		var o := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		start(at, 0.3).bolt(at + o * r * 0.8, at + o * (r + randf_range(0.6, 1.0 + 0.5 * minf(power, 3.0))), col, 0.05 + 0.015 * minf(power, 4.0), 0.15, 1)
	set_meta("next", next)
	var ring: float = get_meta("ring") - delta
	if ring <= 0.0 and power >= 1.0:
		ring = 0.55
		var b := start(foot, 0.7)
		b.ground_ring(col, 1.6 + minf(power, 4.0) * 0.7)
		if power >= 1.5:
			View.place.scar(foot, minf(0.7 + power * 0.25, 1.8), Color(col.r, col.g, col.b) * 0.7)
	set_meta("ring", ring)


## Flammen, Funken und schwebende Steine um eine verwandelte Figur.
static func aura(rig: Node3D, c: Color, strength: float, size: float, wild: bool) -> void:
	var b: Blast = rig.get_meta("aura_fx") if rig.has_meta("aura_fx") and is_instance_valid(rig.get_meta("aura_fx")) else null
	if b != null and (strength < 0.5 or b.get_meta("wild") != wild or not (b.get_meta("c") as Color).is_equal_approx(c)):
		var dead := b
		rig.remove_meta("aura_fx")
		dead.life = dead._t + 1.6
		for p in dead.get_children():
			if p is GPUParticles3D:
				p.emitting = false
			elif p is OmniLight3D:
				p.queue_free()
		for m in dead.find_children("*", "MeshInstance3D", true, false):
			m.visible = false
		b = null
	if strength < 0.5:
		return
	if b == null:
		b = Blast.new()
		b.life = INF
		rig.add_child(b)
		b.set_meta("wild", wild)
		b.set_meta("c", c)
		rig.set_meta("aura_fx", b)
		var hi := bright(c)
		var k := 1.6 if wild else 1.0
		var box := Vector3(0.34, 0.1, 0.34) * size
		b.spray("quad", mat("flame"), int(46 * k), 0.7, {"flow": true, "dir": Vector3.UP, "spread": 9.0, "speed": [1.6 * k, 3.6 * k], "gravity": -1.0, "size": [0.18 * size, 0.42 * size], "box": box, "grow": SHRINK, "ramp": [Color(hi, 0.0), Color(hi, 0.55), Color(hi, 0.4), Color(hi, 0.0)]}, Vector3(0, 0.25, 0))
		b.spray("spark", mat("spark"), int(40 * k), 1.0, {"flow": true, "dir": Vector3.UP, "spread": 18.0, "speed": [1.0, 5.0 * k], "gravity": -0.5, "size": [0.1, 0.3], "box": box * 1.8, "swirl": 1.2, "grow": SHRINK, "ramp": [Color.WHITE, hi, Color(hi, 0.0)]}, Vector3(0, 0.4, 0))
		b.spray("chunk", mat("debris"), int(16 * k), 1.8, {"flow": true, "dir": Vector3.UP, "spread": 10.0, "speed": [0.4, 1.4 * k], "gravity": -0.2, "size": [0.03, 0.11 * k], "box": Vector3(1.1, 0.05, 1.1) * k, "grow": [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [Color(0.62, 0.55, 0.48), Color(0.58, 0.52, 0.46)], "spin": 200.0, "tumble": true})
		var l := OmniLight3D.new()
		l.light_color = hi
		l.omni_range = 5.0 * k * size
		l.light_energy = 1.8 * k
		l.position = Vector3(0, 1.0, 0)
		b.add_child(l)
		Budget.lamp(l)
		if wild:
			for i in 2:
				b.shape("column", own("pillar", {"color": hi, "dens": 0.8, "fade": 1.0}), Vector3(0.8 + 0.5 * i, 6.0 + 2.0 * i, 0.8 + 0.5 * i) * size)
	b.set_meta("next", float(b.get_meta("next", 0.0)) - rig.get_process_delta_time())
	if float(b.get_meta("next")) <= 0.0:
		b.set_meta("next", randf_range(0.05, 0.12) if wild else randf_range(0.35, 0.8))
		var a := randf() * TAU
		var p := rig.global_position + Vector3(cos(a) * 0.5, randf_range(0.2, 1.8), sin(a) * 0.5) * size
		var z := start(p, 0.4)
		z.bolt(p, rig.global_position + Vector3(cos(a + 0.9) * 0.9, randf_range(0.0, 2.2), sin(a + 0.9) * 0.9) * size * (1.7 if wild else 1.0), c.lerp(Color.WHITE, 0.3), 0.05, 0.18, 1)
		if wild and randf() < 0.3:
			z.ground_ring(c, 3.2, Vector3(rig.global_position.x - p.x, rig.global_position.y - p.y + 0.03, rig.global_position.z - p.z))
