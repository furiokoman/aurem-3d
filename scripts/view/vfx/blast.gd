class_name Blast
extends Node3D
## Alles, was kracht: Trümmer, Staub, Feuer, Druckwellen, Funken, Blitze.
## Jeder Aufruf stellt einen Effekt hin, der sich selbst wegräumt. Zu viele
## auf einmal gibt es nicht: die ältesten gehen zuerst, das Handy zeigt weniger.

static var _all: Array[Blast] = []
static var _mats := {}
static var _meshes := {}

var life := 1.0
var _t := 0.0
var _ticks: Array[Callable] = []      # bekommen das Alter (0 bis 1)


static func cap() -> int:
	return Budget.blasts(64 if WorldLook.fine else 20)


static func share() -> float:
	return (1.0 if WorldLook.fine else 0.35) * Budget.share()


static func flash_k() -> float:
	return 0.35 if Settings.reduce_flashes else 1.0


static func start(at: Vector3, secs: float) -> Blast:
	var b := Blast.new()
	b.life = secs
	View.place.add_child(b)
	b.global_position = at
	var i := 0
	while i < _all.size():
		if is_instance_valid(_all[i]) and not _all[i].is_queued_for_deletion():
			i += 1
		else:
			_all.remove_at(i)
	while _all.size() >= cap():
		(_all.pop_front() as Blast).queue_free()
	_all.append(b)
	return b


## Eigenes Material mit eigenen Werten (Farbe, Alter).
static func own(shader: String, vals := {}) -> ShaderMaterial:
	var m: ShaderMaterial = mat(shader).duplicate()
	for k: String in vals:
		m.set_shader_parameter(k, vals[k])
	return m


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	for f in _ticks:
		f.call(_t / life)


# ---------------------------------------------------------------------------
# Bausteine
# ---------------------------------------------------------------------------

static func mat(shader: String) -> ShaderMaterial:
	if not _mats.has(shader):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/%s.gdshader" % shader)
		if shader in ["shock", "wave", "flame", "blade", "beam", "orb", "swirl", "halo", "pillar", "surge", "trail"]:
			m.set_shader_parameter("grain_tex", load("res://assets/surfaces/grain.png"))
		if shader == "puff":
			m.set_shader_parameter("puffs", load("res://assets/surfaces/smoke.webp"))
		_mats[shader] = m
	return _mats[shader]


static var _warm := false


## Jede Wirkung einmal winzig vor die Kamera, damit die Grafikkarte sie kennt,
## bevor der erste Kampf beginnt. Sonst ruckelt der erste Schlag.
static func warm() -> void:
	if _warm or not is_instance_valid(View.cam):
		return
	_warm = true
	var b := Blast.new()
	b.life = 0.4
	View.cam.cam.add_child(b)
	b.position = Vector3(0, 0, -1.2)
	var small := Vector3.ONE * 0.0004
	for n: String in ["shock", "lens", "wave", "flame", "blade", "beam", "orb", "swirl", "halo", "pillar", "surge", "bolt", "trail"]:
		b.shape("quad", mat(n), small)
	b.shape("ball", mat("halo"), small)
	var o := {"speed": [0.0, 0.0], "size": [0.0004, 0.0004], "ramp": [Color.WHITE, Color(1, 1, 1, 0)]}
	b.spray("quad", mat("flame"), 1, 0.3, o.duplicate())
	b.spray("quad", mat("puff"), 1, 0.3, o.duplicate())
	b.spray("quad", _hot(), 1, 0.3, o.duplicate())
	b.spray("spark", mat("spark"), 1, 0.3, o.duplicate())
	b.spray("chunk", mat("debris"), 1, 0.3, o.duplicate())


## Licht der Gegend für den Rauch.
static func air(l: Dictionary) -> void:
	for n: String in ["puff", "puff_hot"]:
		var m: ShaderMaterial = mat("puff") if n == "puff" else _hot()
		m.set_shader_parameter("lit", (l.sun as Color).lightened(0.15))
		m.set_shader_parameter("dark", (l.sky.zenith as Color).lerp(l.air, 0.5).darkened(0.1))


static func _hot() -> ShaderMaterial:
	if not _mats.has("puff_hot"):
		var m: ShaderMaterial = mat("puff").duplicate()
		m.set_shader_parameter("hot", 1.0)
		_mats["puff_hot"] = m
	return _mats["puff_hot"]


static func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var out: Mesh
	match kind:
		"quad":
			var q := QuadMesh.new()
			q.size = Vector2(2, 2)
			out = q
		"spark":
			var q := QuadMesh.new()
			q.size = Vector2(0.05, 1.0)
			out = q
		"ball":
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = 40 if WorldLook.fine else 20
			s.rings = 20 if WorldLook.fine else 10
			out = s
		"disc":
			var p := PlaneMesh.new()
			p.size = Vector2(2, 2)
			out = p
		"chunk":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
			var p := [Vector3(-0.5, -0.32, -0.4), Vector3(0.45, -0.4, -0.3), Vector3(0.5, -0.25, 0.42), Vector3(-0.38, -0.4, 0.5), Vector3(-0.3, 0.42, -0.28), Vector3(0.28, 0.3, -0.42), Vector3(0.36, 0.44, 0.2), Vector3(-0.42, 0.25, 0.34)]
			for f: Array in [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
				for i: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color.WHITE)
					st.add_vertex(p[f[i]])
			st.generate_normals()
			out = st.commit()
		"blade":
			out = _blade(0.62, 0.09)
		"shell":
			out = _blade(2.1, 0.62)
		"tube":
			out = _tube(30, 48, true)
		"column":
			out = _tube(28, 14, false)
		"surge":
			out = _surge()
		"splinter":
			var b := BoxMesh.new()
			b.size = Vector3(0.22, 1.4, 0.12)
			out = b
		"leaf":
			var q := QuadMesh.new()
			q.size = Vector2(0.5, 0.8)
			out = q
	_meshes[kind] = out
	return out


static func _curve(pts: Array) -> CurveTexture:
	var key := str(pts)
	if not _mats.has(key):
		var c := Curve.new()
		for p: Vector2 in pts:
			c.add_point(p)
		var t := CurveTexture.new()
		t.curve = c
		_mats[key] = t
	return _mats[key]


static func _ramp(cols: Array) -> GradientTexture1D:
	var key := str(cols)
	if not _mats.has(key):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(range(cols.size()).map(func(i: int) -> float: return i / float(cols.size() - 1)))
		g.colors = PackedColorArray(cols)
		var t := GradientTexture1D.new()
		t.gradient = g
		if _mats.size() > 260:
			_mats.erase(key)
		_mats[key] = t
	return _mats[key]


static var _procs := {}


static func _proc(o: Dictionary) -> ParticleProcessMaterial:
	var q := ParticleProcessMaterial.new()
	q.direction = o.get("dir", Vector3.UP)
	q.spread = o.get("spread", 180.0)
	q.initial_velocity_min = o.speed[0]
	q.initial_velocity_max = o.speed[1]
	q.gravity = Vector3(0, -float(o.get("gravity", 9.8)), 0)
	q.scale_min = o.size[0]
	q.scale_max = o.size[1]
	q.scale_curve = _curve(o.get("grow", [Vector2(0, 1), Vector2(1, 1)]))
	q.damping_min = o.get("damp", 0.0)
	q.damping_max = float(o.get("damp", 0.0)) * 1.4
	q.color_ramp = _ramp(o.ramp)
	q.angle_min = -180.0
	q.angle_max = 180.0
	if o.has("spin"):
		q.angular_velocity_min = -float(o.spin)
		q.angular_velocity_max = o.spin
	if o.get("tumble", false):
		q.particle_flag_rotate_y = true
	if o.has("box"):
		q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		q.emission_box_extents = o.box
	elif o.has("ring"):
		q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		q.emission_ring_axis = Vector3.UP
		q.emission_ring_radius = o.ring
		q.emission_ring_inner_radius = float(o.ring) * 0.6
		q.emission_ring_height = 0.1
		q.radial_velocity_min = o.get("out", 0.0)
		q.radial_velocity_max = o.get("out", 0.0)
		q.velocity_pivot = Vector3.ZERO
	elif o.has("ball"):
		q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		q.emission_sphere_radius = o.ball
	elif o.has("skin"):
		q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
		q.emission_sphere_radius = o.skin
	if o.has("suck"):
		q.radial_accel_min = -float(o.suck)
		q.radial_accel_max = -float(o.suck)
	if o.has("swirl"):
		q.turbulence_enabled = true
		q.turbulence_noise_strength = o.swirl
		q.turbulence_noise_scale = 2.5
	q.lifetime_randomness = 0.45
	return q


## Eine Ladung Partikel. o: speed [von, bis], gravity, size [von, bis],
## spread (Grad), dir, box (halbe Ausdehnung), grow (Kurve), ramp, damp, spin.
func spray(mesh: String, m: Material, n: int, secs: float, o: Dictionary, at := Vector3.ZERO) -> GPUParticles3D:
	n = maxi(1, int(n * share()))
	var p := GPUParticles3D.new()
	var key := hash([mesh, o])
	if not _procs.has(key):
		if _procs.size() > 160:
			_procs.clear()
		_procs[key] = _proc(o)
	p.process_material = _procs[key]
	p.draw_pass_1 = _mesh(mesh)
	p.material_override = m
	p.amount = n
	p.lifetime = secs
	p.one_shot = not o.get("flow", false)
	p.explosiveness = 0.0 if o.get("flow", false) else o.get("at_once", 0.96)
	p.randomness = 0.3
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mesh in ["chunk"] and WorldLook.fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh == "spark":
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 24, 28))
	p.position = at
	add_child(p)
	p.emitting = true
	# Jede Quelle kostet, auch mit wenigen Teilchen: Brocken und Staub zuerst weg.
	if mesh == "chunk" and Budget.level >= (3 if o.get("flow", false) else 4) or (Budget.level >= 4 and m == mat("puff") and o.get("flow", false)):
		p.visible = false
	return p


func shape(mesh: String, m: Material, size: Vector3, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(mesh)
	mi.material_override = m
	mi.scale = size
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Blitzlicht, das schnell vergeht.
func lamp(c: Color, energy: float, reach: float, at := Vector3.ZERO, fade := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.position = at
	l.shadow_enabled = false
	add_child(l)
	Budget.lamp(l)
	energy *= flash_k()
	l.light_energy = energy
	_ticks.append(func(k: float) -> void: l.light_energy = energy * pow(maxf(0.0, 1.0 - k / fade), 2.0))
	return l


const OUT := [Vector2(0, 0.35), Vector2(0.25, 0.8), Vector2(1, 1)]
const SHRINK := [Vector2(0, 1), Vector2(0.5, 0.8), Vector2(1, 0)]


# ---------------------------------------------------------------------------
# Bruch und Brand
# ---------------------------------------------------------------------------

## Splitter und Staub an einer Trefferstelle.
static func chips(_root: Node, at: Vector3, size: float, dir: Vector3, leafy: bool, big: bool) -> void:
	var b := start(at, 2.0)
	var c := Color(0.62, 0.54, 0.46)
	var sp := 2.5 + size * 2.0
	var way := dir.normalized() * 0.5 + Vector3.UP * 0.7 if dir != Vector3.ZERO else Vector3.UP
	if leafy:
		b.spray("leaf", mat("debris"), int(26 * size) + 10, 1.8, {"speed": [0.6, sp], "gravity": 2.2, "size": [0.12, 0.3], "ball": size * 0.6, "ramp": [Color(0.36, 0.46, 0.2), Color(0.5, 0.46, 0.2)], "damp": 1.0, "swirl": 1.2, "spin": 300.0, "tumble": true})
	b.spray("chunk", mat("debris"), int((10 if leafy else 22) * size) + 5, 1.5, {"dir": way, "spread": 70.0, "speed": [sp * 0.5, sp * 1.5], "size": [0.03, 0.08 + 0.07 * size], "ball": size * 0.35, "grow": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [c.lightened(0.15), c], "spin": 500.0, "tumble": true})
	if WorldLook.fine or big:
		b.spray("quad", mat("puff"), int(5 * size) + 3, 1.5, {"dir": way, "spread": 80.0, "speed": [0.3, 1.6], "gravity": -0.2, "size": [size * 0.5, size * 1.0], "ball": size * 0.3, "grow": OUT, "ramp": [Color(0.75, 0.68, 0.60, 0.0), Color(0.75, 0.68, 0.60, 0.45), Color(0.7, 0.66, 0.62, 0.0)], "damp": 1.5})


## Staubwolke eines Einsturzes.
static func dust(_root: Node, at: Vector3, wide: float, high: float) -> void:
	var b := start(at, 5.0)
	var c := Color(0.74, 0.67, 0.58)
	b.spray("quad", mat("puff"), int(26 + wide * 6.0), 4.2, {"dir": Vector3.UP, "spread": 88.0, "speed": [0.6, 2.4 + wide * 0.4], "gravity": -0.25, "size": [wide * 0.35, wide * 0.8], "box": Vector3(wide * 0.8, high * 0.5, wide * 0.7), "grow": OUT, "ramp": [Color(c, 0.0), Color(c, 0.75), Color(c, 0.4), Color(c, 0.0)], "damp": 0.9, "at_once": 0.8}, Vector3(0, high * 0.4, 0))
	b.spray("quad", mat("puff"), int(18 + wide * 4.0), 2.4, {"ring": wide * 0.7, "out": 4.5, "dir": Vector3.UP, "spread": 20.0, "speed": [0.1, 0.5], "gravity": -0.1, "size": [wide * 0.25, wide * 0.45], "grow": OUT, "ramp": [Color(c, 0.0), Color(c, 0.6), Color(c, 0.0)], "damp": 2.6}, Vector3(0, 0.3, 0))
	b.spray("chunk", mat("debris"), int(14 + wide * 8.0), 1.7, {"dir": Vector3.UP, "spread": 65.0, "speed": [2.0, 7.0], "size": [0.05, 0.26], "box": Vector3(wide * 0.7, high * 0.4, wide * 0.6), "grow": [Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0)], "ramp": [Color(0.66, 0.58, 0.5), Color(0.58, 0.51, 0.45)], "spin": 400.0, "tumble": true})


## Trümmer brennen noch eine Weile, schwarzer Rauch steigt auf.
static func fire(_root: Node, at: Vector3, wide: float, secs: float) -> void:
	var b := start(at, secs + 3.0)
	var box := Vector3(wide, 0.2, wide * 0.8)
	var f := b.spray("quad", mat("flame"), int(26 + wide * 5.0), 0.9, {"flow": true, "dir": Vector3.UP, "spread": 12.0, "speed": [0.8, 2.0], "gravity": -1.5, "size": [0.35, 0.85], "box": box, "grow": SHRINK, "ramp": [Color(1.0, 0.72, 0.3, 0.0), Color(1.0, 0.55, 0.16, 0.9), Color(0.9, 0.25, 0.08, 0.0)]}, Vector3(0, 0.5, 0))
	var e := b.spray("spark", mat("spark"), 20, 1.8, {"flow": true, "dir": Vector3.UP, "spread": 30.0, "speed": [1.0, 3.5], "gravity": -1.0, "size": [0.05, 0.12], "box": box, "swirl": 1.5, "ramp": [Color(1.0, 0.7, 0.3), Color(1.0, 0.35, 0.1, 0.0)]}, Vector3(0, 0.8, 0))
	var s := b.spray("quad", mat("puff"), 24, 4.0, {"flow": true, "dir": Vector3.UP, "spread": 14.0, "speed": [1.0, 2.2], "gravity": -0.7, "size": [wide * 0.4, wide * 0.8], "box": box * 0.7, "grow": OUT, "ramp": [Color(0.2, 0.18, 0.18, 0.0), Color(0.24, 0.22, 0.22, 0.5), Color(0.3, 0.29, 0.3, 0.0)]}, Vector3(0, 1.4, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	l.omni_range = 6.0 + wide * 1.5
	l.position = Vector3(0, 1.2, 0)
	b.add_child(l)
	Budget.lamp(l)
	b._ticks.append(func(k: float) -> void:
		var on := 1.0 - smoothstep(0.55, 0.8, k)
		l.light_energy = (2.0 + 0.5 * sin(b._t * 11.0) + 0.3 * sin(b._t * 23.0)) * on * minf(b._t, 1.0)
		if k > secs / (secs + 3.0):
			f.emitting = false
			e.emitting = false
			s.emitting = false)


# ---------------------------------------------------------------------------
# Netze für die Fähigkeiten
# ---------------------------------------------------------------------------

static func _grid(n: int, m: int, f: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		for k in m + 1:
			var r: Array = f.call(float(i) / n, float(k) / m)
			st.set_uv(r[1])
			st.set_normal(r[2])
			st.add_vertex(r[0])
	for i in n:
		for k in m:
			var a := i * (m + 1) + k
			for q: int in [a, a + 1, a + m + 2, a, a + m + 2, a + m + 1]:
				st.add_index(q)
	return st.commit()


## Sichel: x voraus, y die Schneide entlang (-1 bis 1), hinten offen wie ein
## Bug, damit man auch von hinten hineinsieht.
static func _blade(long: float, thick: float) -> ArrayMesh:
	return _grid(36 if WorldLook.fine else 20, 14 if WorldLook.fine else 8, func(a: float, b: float) -> Array:
		var k := a * 2.0 - 1.0
		var s := b * 2.0 - 1.0
		var w := pow(maxf(0.0, 1.0 - k * k), 0.7)
		var v := absf(s)
		return [Vector3(-k * k * 0.62 - v * v * long * w, k * (1.0 + 0.12 * v), signf(s) * pow(v, 0.7) * thick * w), Vector2(a, v), Vector3(0.3, k * 0.3, signf(s) if s != 0.0 else 1.0).normalized()])


## Rohr, Halbmesser 1, Länge 1: liegend entlang +x oder stehend.
static func _tube(n: int, m: int, lying: bool) -> ArrayMesh:
	return _grid(m, n, func(a: float, b: float) -> Array:
		var c := cos(b * TAU)
		var s := sin(b * TAU)
		if lying:
			return [Vector3(a, c, s), Vector2(a, b), Vector3(0, c, s)]
		return [Vector3(c, a, s), Vector2(b, 1.0 - a), Vector3(c, 0, s)])


## Welle, die sich nach vorn (+x) überschlägt; quer von -1 bis 1, 1 hoch.
static func _surge() -> ArrayMesh:
	return _grid(40 if WorldLook.fine else 20, 18 if WorldLook.fine else 10, func(a: float, b: float) -> Array:
		var z := a * 2.0 - 1.0
		var t := b * 3.6
		var p := Vector2(-0.75 + b * 0.55, b * 0.9) if b < 0.6 else Vector2.ZERO
		if b >= 0.6:
			var q := (b - 0.6) / 0.4 * 3.3
			p = Vector2(-0.42 + 0.30 + 0.30 * -cos(q) + 0.12 * q * 0.5, 0.54 + 0.30 * sin(q) + 0.05)
		t = t
		var low := 1.0 - 0.35 * z * z
		return [Vector3(p.x - 0.35 * z * z, p.y * low, z), Vector2(a, b), Vector3(-0.8, 0.5, 0).normalized()])


# ---------------------------------------------------------------------------
# Kraft
# ---------------------------------------------------------------------------

## Boden unter einer Stelle (m); NAN, wenn er zu weit weg ist.
static func floor_under(at: Vector3, most := 3.0) -> float:
	var y := -MapGen.floor_of(MapGen.px(at)) * Sketch.S
	return y if is_finite(y) and absf(at.y - y) < most else NAN


static func bright(c: Color) -> Color:
	return Color.from_hsv(c.h, c.s, maxf(c.v, 0.85))


## Lebende Werte im Material: f(alter) wird jedes Bild gefragt.
func drive(m: ShaderMaterial, name_: String, f: Callable) -> void:
	_ticks.append(func(k: float) -> void: m.set_shader_parameter(name_, f.call(k)))


func swell(n: Node3D, from: Vector3, to: Vector3, over := 1.0) -> void:
	n.scale = from
	_ticks.append(func(k: float) -> void:
		var q := clampf(k / over, 0.0, 1.0)
		n.scale = from.lerp(to, 1.0 - pow(1.0 - q, 3.0)))


## Druckkuppel, dazu auf dem PC die Luft, die sich davor verzieht.
func dome(c: Color, r: float, at := Vector3.ZERO, strength := 1.0) -> void:
	var m := own("shock", {"color": Color(bright(c), 0.8 * strength)})
	swell(shape("ball", m, Vector3.ONE, at), Vector3.ONE * r * 0.15, Vector3.ONE * r, 0.7)
	drive(m, "k", func(k: float) -> float: return minf(k / 0.75, 1.0))
	if WorldLook.rich():
		var l := own("lens", {"bend": 0.035})
		swell(shape("ball", l, Vector3.ONE, at), Vector3.ONE * r * 0.2, Vector3.ONE * r * 1.35, 0.8)
		drive(l, "k", func(k: float) -> float: return minf(k / 0.8, 1.0))


func ground_ring(c: Color, r: float, at := Vector3.ZERO) -> void:
	var m := own("wave", {"color": Color(bright(c), 1.0)})
	shape("disc", m, Vector3(r, 1, r), at + Vector3(0, 0.06, 0))
	drive(m, "k", func(k: float) -> float: return k)


func flare(c: Color, r: float, at := Vector3.ZERO, secs := 0.25, rays := 1.0) -> void:
	var m := own("halo", {"color": bright(c), "rays": rays})
	var n := shape("quad", m, Vector3.ONE * r, at)
	drive(m, "fade", func(k: float) -> float: return pow(maxf(0.0, 1.0 - k * life / secs), 1.6) * flash_k())
	n.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)


## Glühender Ball, der aufgeht und verpufft.
func core(c: Color, r: float, secs: float, at := Vector3.ZERO, inside := Color.WHITE) -> void:
	var m := own("orb", {"color": bright(c), "core": inside, "mode": 0.0})
	swell(shape("ball", m, Vector3.ONE, at), Vector3.ONE * r * 0.2, Vector3.ONE * r, secs / life)
	drive(m, "fade", func(k: float) -> float: return pow(maxf(0.0, 1.0 - k * life / secs), 1.3))


func spray_sparks(c: Color, n: int, speed: float, size: float, o := {}, at := Vector3.ZERO) -> GPUParticles3D:
	c = bright(c)
	var q := {"speed": [speed * 0.25, speed], "gravity": 7.0, "size": [size * 0.5, size], "damp": speed * 0.25, "grow": SHRINK, "ramp": [c.lerp(Color.WHITE, 0.6), c, Color(c, 0.0)]}
	q.merge(o, true)
	return spray("spark", mat("spark"), n, 0.9, q, at)


## Zackiger Blitz zwischen zwei Orten, alle paar Bilder ein anderer Weg.
func bolt(from: Vector3, to: Vector3, c: Color, wide: float, secs: float, twigs := 2, wild := 0.16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.material_override = mat("bolt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	if Budget.level >= 3:
		twigs = 0
	var next := [0.0]
	c = bright(c)
	_ticks.append(func(_k: float) -> void:
		if _t > secs:
			mi.visible = false
			return
		if _t < next[0]:
			return
		next[0] = _t + (0.045 if Budget.level < 2 else 0.08)
		var im: ImmediateMesh = mi.mesh
		im.clear_surfaces()
		arc(im, from, to, Color(c, (1.0 - _t / secs) * (0.5 if Settings.reduce_flashes else 1.0)), wide, twigs, wild))
	return mi


## Ein Blitz als Band in ein ImmediateMesh.
static func arc(im: ImmediateMesh, a: Vector3, b: Vector3, c: Color, wide: float, twigs: int, wild: float) -> void:
	var l := a.distance_to(b)
	if l < 0.05:
		return
	var n := clampi(int(l * 2.5) + 4, 5, 22)
	var way := (b - a) / l
	var side := way.cross(Vector3(0.31, 0.83, 0.46)).normalized()
	var up := way.cross(side)
	var pts: Array[Vector3] = []
	var off := Vector2.ZERO
	for i in n + 1:
		var q := float(i) / n
		off = off * 0.72 + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * l * wild * 0.42
		var bow := sin(q * PI)
		pts.append(a.lerp(b, q) + (side * off.x + up * off.y) * bow)
	var eye := View.cam.cam.get_viewport().get_camera_3d()
	var from := eye.global_position if eye else Vector3.ZERO
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n + 1:
		var t := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var s := t.cross((from - pts[i]).normalized()).normalized() * wide * (1.0 - 0.6 * float(i) / n)
		im.surface_set_color(c)
		im.surface_set_uv(Vector2(0, 0))
		im.surface_add_vertex(pts[i] - s)
		im.surface_set_color(c)
		im.surface_set_uv(Vector2(0, 1))
		im.surface_add_vertex(pts[i] + s)
	im.surface_end()
	for i in twigs:
		var p := pts[randi_range(1, n - 1)]
		var d := (way * 0.7 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))).normalized()
		arc(im, p, p + d * l * randf_range(0.18, 0.42), Color(c, c.a * 0.7), wide * 0.5, 0, wild)


## Eine Explosion aus Kraft der Farbe c, Halbmesser r (m).
static func boom(at: Vector3, r: float, c: Color, k := 1.0) -> Blast:
	var b := start(at, 1.5)
	var warm := c.s > 0.35 and (c.h < 0.14 or c.h > 0.95)
	b.lamp(c, 3.0 * k + r * 0.6, r * 3.0 + 2.0, Vector3(0, 0.4, 0), 0.5)
	b.flare(c, r * 1.7, Vector3.ZERO, 0.3)
	b.core(c, r * 0.55, 0.28)
	b.dome(c, r * 1.1, Vector3.ZERO, 0.8)
	b.spray_sparks(c, int(34 + 26 * r * k), 5.0 + r * 3.5, 0.45 + 0.12 * r, {"ball": r * 0.2})
	var hot := bright(c)
	b.spray("quad", mat("flame"), int(12 + 8 * r * k), 0.55, {"speed": [r * 1.0, r * 3.2], "gravity": -1.0, "size": [r * 0.22, r * 0.5], "ball": r * 0.15, "damp": r * 4.0, "grow": [Vector2(0, 0.5), Vector2(0.3, 1), Vector2(1, 0.5)], "ramp": [Color(hot, 0.95), Color(hot, 0.6), Color(hot.darkened(0.3), 0.0)]})
	var ash := Color(0.42, 0.38, 0.36) if warm else hot.lerp(Color(0.4, 0.4, 0.46), 0.75)
	b.spray("quad", _hot() if warm else mat("puff"), int(8 + 5 * r), 1.35, {"speed": [r * 0.5, r * 1.5], "gravity": -0.7, "size": [r * 0.35, r * 0.75], "ball": r * 0.3, "damp": r * 1.4, "grow": OUT, "ramp": [Color(ash, 0.0), Color(ash, 0.6), Color(ash, 0.3), Color(ash, 0.0)]})
	var y := floor_under(at, r * 1.1 + 0.6)
	if not is_nan(y):
		var foot := Vector3(0, y - at.y, 0)
		b.ground_ring(c, r * 1.9, foot)
		b.spray("chunk", mat("debris"), int(10 + 9 * r * k), 1.4, {"dir": Vector3.UP, "spread": 48.0, "speed": [2.0, 4.5 + r * 1.6], "size": [0.04, 0.10 + 0.05 * r], "box": Vector3(r * 0.4, 0.05, r * 0.4), "grow": [Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0)], "ramp": [Color(0.6, 0.52, 0.44), Color(0.55, 0.48, 0.42)], "spin": 500.0, "tumble": true}, foot + Vector3(0, 0.1, 0))
		var d := Color(0.72, 0.65, 0.56)
		b.spray("quad", mat("puff"), int(9 + 4 * r), 1.4, {"ring": r * 0.5, "out": r * 1.8, "dir": Vector3.UP, "spread": 25.0, "speed": [0.1, 0.8], "gravity": -0.1, "size": [r * 0.22, r * 0.45], "grow": OUT, "ramp": [Color(d, 0.0), Color(d, 0.42), Color(d, 0.0)], "damp": r * 1.6}, foot + Vector3(0, 0.25, 0))
		View.place.scar(at + foot, clampf(r * 0.55, 0.4, 3.0), Color(hot.r, hot.g, hot.b) * 0.9)
	if k * r > 2.2:
		for i in 3 + int(r * 0.5):
			var out := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()
			b.bolt(at, at + out * r * randf_range(0.8, 1.3), c, 0.10, 0.35)
	View.place.ruins.strike(at, r, clampf(r * 0.85, 0.4, 5.0) * k, Vector3.ZERO, b.get_instance_id())
	View.punch(at, clampf(r * 0.16 * k, 0.05, 0.8))
	return b


## Funken eines Treffers.
static func hit(at: Vector3, dir: Vector3, c: Color, size: float) -> void:
	var b := start(at, 0.7)
	b.flare(c, 0.55 * size, Vector3.ZERO, 0.12, 1.4)
	b.spray_sparks(c, int(16 * size) + 4, 7.0 * sqrt(size), 0.34 * sqrt(size), {"dir": dir if dir != Vector3.ZERO else Vector3.UP, "spread": 62.0 if dir != Vector3.ZERO else 180.0})
	if size >= 0.9:
		b.lamp(c, 1.6 * size, 3.0, Vector3.ZERO, 0.25)
	if size >= 1.3:
		b.dome(c, 0.8 * size, Vector3.ZERO, 0.5)


## Wille der Wacht: die Luft reißt, der Boden springt, schwarze Blitze laufen
## über das ganze Feld.
static func will(at: Vector3, r: float, c: Color) -> void:
	var b := start(at, 2.4)
	b.lamp(c, 9.0, r * 2.0, Vector3(0, 1, 0), 0.45)
	b.flare(c, r * 0.9, Vector3.ZERO, 0.45, 2.0)
	b.dome(c, r, Vector3.ZERO, 0.9)
	var y := floor_under(at, 4.0)
	var foot := Vector3(0, (0.0 if is_nan(y) else y - at.y), 0)
	b.ground_ring(c, r * 1.15, foot)
	b.ground_ring(Color(1.0, 0.85, 0.35), r * 0.6, foot + Vector3(0, 0.03, 0))
	var red := Color(1.0, 0.18, 0.25)
	for i in 14 if WorldLook.fine else 6:
		var a := i * TAU / (14.0 if WorldLook.fine else 6.0) + randf() * 0.3
		var out := Vector3(cos(a), randf_range(0.0, 0.5), sin(a))
		b.bolt(at + out * 0.5, at + foot + Vector3(out.x, 0.05 + out.y * 0.5, out.z) * r * randf_range(0.5, 0.95), c if i % 3 else red, 0.13, 0.9, 3, 0.13)
	if not is_nan(y):
		b.spray("chunk", mat("debris"), 90, 2.2, {"dir": Vector3.UP, "spread": 8.0, "speed": [0.8, 3.2], "gravity": 0.6, "size": [0.04, 0.2], "box": Vector3(r * 0.7, 0.05, minf(r * 0.7, 6.0)), "damp": 1.2, "grow": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [Color(0.6, 0.55, 0.5), Color(0.55, 0.5, 0.46)], "spin": 160.0, "tumble": true}, foot)
		var d := Color(0.72, 0.68, 0.62)
		b.spray("quad", mat("puff"), 44, 1.8, {"ring": r * 0.35, "out": r * 1.3, "dir": Vector3.UP, "spread": 20.0, "speed": [0.1, 0.6], "gravity": -0.1, "size": [0.7, 1.7], "grow": OUT, "ramp": [Color(d, 0.0), Color(d, 0.4), Color(d, 0.0)], "damp": r * 0.7}, foot + Vector3(0, 0.3, 0))
		View.place.scar(at + foot, 2.6, Color(c.r, c.g, c.b))
		for i in 6:
			var a := i * TAU / 6.0 + 0.4
			View.place.scar(at + foot + Vector3(cos(a), 0, sin(a) * 0.6) * r * 0.45, 1.1, Color(c.r, c.g, c.b))
	View.place.ruins.strike(at, r * 0.9, 1.4, Vector3(0, 0.01, 0), b.get_instance_id())
	View.punch(at, 1.0)


## Verwandlung: Lichtsäule, Druckwelle, Steine, die in der Luft hängen.
static func awaken(at: Vector3, c: Color, k := 1.0) -> void:
	var b := start(at, 2.6)
	var hi := bright(c)
	b.lamp(c, 14.0 * k, 16.0, Vector3(0, 1.5, 0), 0.5)
	b.flare(c, 5.0 * k, Vector3(0, 1, 0), 0.6, 2.0)
	for i in 3 if Budget.level < 2 else 1:
		var m := own("pillar", {"color": hi if i else hi.lerp(Color.WHITE, 0.5), "dens": 0.6})
		var w := (0.6 + 0.7 * i) * k
		var n := b.shape("column", m, Vector3(w, 14.0, w))
		b.swell(n, Vector3(w * 0.4, 2.0, w * 0.4), Vector3(w * 1.3, 16.0 - i * 3.0, w * 1.3), 0.35)
		b.drive(m, "fade", func(q: float) -> float: return minf(q * 14.0, 1.0) * pow(1.0 - q, 1.4))
	b.ground_ring(c, 7.0 * k)
	b.dome(c, 4.5 * k, Vector3(0, 1, 0))
	b.spray_sparks(c, 140, 13.0, 0.6, {"ball": 0.6, "gravity": 1.0}, Vector3(0, 1, 0))
	b.spray("chunk", mat("debris"), 60, 2.4, {"dir": Vector3.UP, "spread": 10.0, "speed": [1.0, 4.5], "gravity": 0.4, "size": [0.04, 0.17], "box": Vector3(2.6, 0.05, 2.6), "damp": 1.5, "grow": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [Color(0.6, 0.54, 0.48), Color(0.55, 0.5, 0.45)], "spin": 200.0, "tumble": true})
	var arcs: int = [8, 6, 4, 3, 2][Budget.level]
	for i in arcs:
		var a := i * TAU / arcs
		b.bolt(at + Vector3(0, 1.2, 0), at + Vector3(cos(a) * 3.4, randf_range(0.1, 3.5), sin(a) * 3.4) * k, c, 0.12, 0.7, 2)
	View.place.scar(at, 2.4 * k, Color(hi.r, hi.g, hi.b))
	View.place.ruins.strike(at + Vector3(0, 0.8, 0), 3.0 * k, 1.5, Vector3.ZERO, b.get_instance_id())
	View.punch(at + Vector3(0, 1, 0), 0.9)
