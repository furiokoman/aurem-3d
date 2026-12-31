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
	return 64 if WorldLook.fine else 20


static func share() -> float:
	return 1.0 if WorldLook.fine else 0.35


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
		if shader in ["shock", "wave", "flame", "bolt", "beam", "orb"]:
			m.set_shader_parameter("grain_tex", load("res://assets/surfaces/grain.png"))
		if shader == "puff":
			m.set_shader_parameter("puffs", load("res://assets/surfaces/smoke.webp"))
		_mats[shader] = m
	return _mats[shader]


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


## Eine Ladung Partikel. o: speed [von, bis], gravity, size [von, bis],
## spread (Grad), dir, box (halbe Ausdehnung), grow (Kurve), ramp, damp, spin.
func spray(mesh: String, m: Material, n: int, secs: float, o: Dictionary, at := Vector3.ZERO) -> GPUParticles3D:
	n = maxi(1, int(n * share()))
	var p := GPUParticles3D.new()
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
	if o.has("suck"):
		q.radial_accel_min = -float(o.suck)
		q.radial_accel_max = -float(o.suck)
	if o.has("swirl"):
		q.turbulence_enabled = true
		q.turbulence_noise_strength = o.swirl
		q.turbulence_noise_scale = 2.5
	p.process_material = q
	p.draw_pass_1 = _mesh(mesh)
	p.material_override = m
	p.amount = n
	p.lifetime = secs
	p.one_shot = not o.get("flow", false)
	p.explosiveness = 0.0 if o.get("flow", false) else o.get("at_once", 0.96)
	p.randomness = 0.3
	q.lifetime_randomness = 0.45
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mesh in ["chunk"] and WorldLook.fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh == "spark":
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	if o.has("floor"):
		pass
	p.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 24, 28))
	p.position = at
	add_child(p)
	p.emitting = true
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
	var c := Color(0.42, 0.36, 0.30)
	var sp := 2.5 + size * 2.0
	var way := dir.normalized() * 0.5 + Vector3.UP * 0.7 if dir != Vector3.ZERO else Vector3.UP
	if leafy:
		b.spray("leaf", mat("debris"), int(26 * size) + 10, 1.8, {"speed": [0.6, sp], "gravity": 2.2, "size": [0.12, 0.3], "ball": size * 0.6, "ramp": [Color(0.36, 0.46, 0.2), Color(0.5, 0.46, 0.2)], "damp": 1.0, "swirl": 1.2, "spin": 300.0, "tumble": true})
	b.spray("chunk", mat("debris"), int((10 if leafy else 22) * size) + 5, 1.5, {"dir": way, "spread": 70.0, "speed": [sp * 0.5, sp * 1.5], "size": [0.04, 0.10 + 0.10 * size], "ball": size * 0.35, "grow": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)], "ramp": [c.lightened(0.15), c], "spin": 500.0, "tumble": true})
	if WorldLook.fine or big:
		b.spray("quad", mat("puff"), int(5 * size) + 3, 1.5, {"dir": way, "spread": 80.0, "speed": [0.3, 1.6], "gravity": -0.2, "size": [size * 0.5, size * 1.0], "ball": size * 0.3, "grow": OUT, "ramp": [Color(0.75, 0.68, 0.60, 0.0), Color(0.75, 0.68, 0.60, 0.45), Color(0.7, 0.66, 0.62, 0.0)], "damp": 1.5})


## Staubwolke eines Einsturzes.
static func dust(_root: Node, at: Vector3, wide: float, high: float) -> void:
	var b := start(at, 5.0)
	var c := Color(0.74, 0.67, 0.58)
	b.spray("quad", mat("puff"), int(26 + wide * 6.0), 4.2, {"dir": Vector3.UP, "spread": 88.0, "speed": [0.6, 2.4 + wide * 0.4], "gravity": -0.25, "size": [wide * 0.35, wide * 0.8], "box": Vector3(wide * 0.8, high * 0.5, wide * 0.7), "grow": OUT, "ramp": [Color(c, 0.0), Color(c, 0.75), Color(c, 0.4), Color(c, 0.0)], "damp": 0.9, "at_once": 0.8}, Vector3(0, high * 0.4, 0))
	b.spray("quad", mat("puff"), int(18 + wide * 4.0), 2.4, {"ring": wide * 0.7, "out": 4.5, "dir": Vector3.UP, "spread": 20.0, "speed": [0.1, 0.5], "gravity": -0.1, "size": [wide * 0.25, wide * 0.45], "grow": OUT, "ramp": [Color(c, 0.0), Color(c, 0.6), Color(c, 0.0)], "damp": 2.6}, Vector3(0, 0.3, 0))
	b.spray("chunk", mat("debris"), int(14 + wide * 8.0), 1.7, {"dir": Vector3.UP, "spread": 65.0, "speed": [2.0, 7.0], "size": [0.08, 0.36], "box": Vector3(wide * 0.7, high * 0.4, wide * 0.6), "grow": [Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0)], "ramp": [Color(0.5, 0.43, 0.36), Color(0.42, 0.36, 0.31)], "spin": 400.0, "tumble": true})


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
	b._ticks.append(func(k: float) -> void:
		var on := 1.0 - smoothstep(0.55, 0.8, k)
		l.light_energy = (2.0 + 0.5 * sin(b._t * 11.0) + 0.3 * sin(b._t * 23.0)) * on * minf(b._t, 1.0)
		if k > secs / (secs + 3.0):
			f.emitting = false
			e.emitting = false
			s.emitting = false)
