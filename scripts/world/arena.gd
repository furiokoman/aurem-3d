class_name Arena
extends Node3D
## Der Dorfplatz von Ascheheim in der Nacht des Risses: Pflaster, ein Ring aus
## Häusern (manche brennen), Tor, Steinlaternen, Brunnen, Kisten.

const RADIUS := 15.0

const WALL := Color(0.62, 0.53, 0.46)
const TIMBER := Color(0.24, 0.14, 0.12)
const ROOF := Color(0.20, 0.21, 0.30)
const STONE := Color(0.46, 0.44, 0.50)
const RED := Color(0.68, 0.16, 0.13)

var _rng := RandomNumberGenerator.new()
var _mats := {}
var _roofs := {}
var _flicker: Array[OmniLight3D] = []
var _base: Array[float] = []
var _t := 0.0
var _fire: ShaderMaterial
var _quad: QuadMesh


func _ready() -> void:
	_rng.seed = 7
	_fire = ShaderMaterial.new()
	_fire.shader = preload("res://assets/shaders/fire.gdshader")
	_quad = QuadMesh.new()
	_quad.size = Vector2(1, 1)
	_quad.center_offset = Vector3(0, 0.5, 0)
	_sky()
	_ground()
	_walls()
	_houses()
	_gate(Vector3(0, 0, -RADIUS - 0.6))
	for a: float in [40.0, 140.0, 220.0, 320.0]:
		_lantern(Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a))) * 11.2, a in [140.0, 220.0])
	_well(Vector3(-11.6, 0, 2.6))
	_crates(Vector3(11.0, 0, 3.6), 20.0)
	_crates(Vector3(-11.4, 0, -4.4), 75.0)
	_cart(Vector3(9.6, 0, -6.6))
	_merge()
	_embers()


func _process(delta: float) -> void:
	_t += delta
	for i in _flicker.size():
		_flicker[i].light_energy = _base[i] * (0.86 + 0.10 * sin(_t * 11.0 + i * 2.1) + 0.07 * sin(_t * 23.7 + i))


## Tausende Einzelteile werden zu einem Netz pro Material, damit die
## Grafikkarte nur wenige Zeichenbefehle bekommt.
func _merge() -> void:
	var tools := {}
	for v: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var m := v.material_override
		if not m is ShaderMaterial or m.shader != Kit.TOON:
			continue
		# Kisten haben andere Daten je Ecke als die Ringkörper, also getrennt.
		var key := [m, v.mesh is BoxMesh]
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key].append_from(v.mesh, 0, global_transform.affine_inverse() * v.global_transform)
		v.free()
	for key: Array in tools:
		Kit.part(self, tools[key].commit(), key[0])


func _m(color: Color, glow := 0.0, line := 0.0) -> ShaderMaterial:
	var key := [color, glow, line]
	if not _mats.has(key):
		_mats[key] = Kit.toon(color, glow, line, 0.12)
	return _mats[key]


func _solid(pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	b.position = pos
	b.rotation.y = yaw
	add_child(b)


func _sky() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.28, 0.45)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.24, 0.10, 0.14)
	env.fog_density = 0.010
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.72, 0.78, 1.0)
	moon.light_energy = 0.95
	moon.shadow_enabled = true
	moon.shadow_blur = 0.6
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 38.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-5.5, 7.5, -6.2) * 3.0, Vector3.ZERO)


func _ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(140, 140)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/ground.gdshader")
	Kit.part(self, plane, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid(Vector3(0, -0.5, 0), Vector3(140, 1, 140))


## Unsichtbare Grenze ringsum, dazu ein niedriger Zaun, der sie erklärt.
func _walls() -> void:
	var post := Kit.box(Vector3(0.16, 1.15, 0.16))
	var rail := Kit.box(Vector3(1.0, 0.09, 0.07))
	var n := 40
	var w := TAU * RADIUS / n
	for i in n:
		var a := TAU * i / n
		var at := Vector3(sin(a), 0, cos(a)) * (RADIUS + 0.4)
		_solid(at * 1.02 + Vector3(0, 4, 0), Vector3(w * 1.25, 8, 0.6), a)
		if absf(angle_difference(a, PI)) < 0.24:
			continue   # Platz für das Tor
		var b := Vector3(sin(a + TAU / n), 0, cos(a + TAU / n)) * (RADIUS + 0.4)
		var tilt := _rng.randf_range(-7, 7)
		Kit.part(self, post, _m(TIMBER, 0.0, 0.012), at + Vector3(0, 0.55, 0), Vector3(tilt, rad_to_deg(a), tilt * 0.6))
		if absf(angle_difference(a + TAU / n, PI)) < 0.24 or _rng.randf() < 0.12:
			continue
		for y: float in [0.45, 0.88]:
			var r := Kit.part(self, rail, _m(TIMBER.lightened(0.08)), (at + b) * 0.5 + Vector3(0, y, 0), Vector3(0, rad_to_deg(a + TAU / n * 0.5), _rng.randf_range(-3, 3)))
			r.scale.x = at.distance_to(b) * 1.04


func _houses() -> void:
	var burning := [1, 4, 7, 9]
	var lights := 0
	for i in 11:
		var a := PI + TAU * (i + 1.0) / 12.0
		var at := Vector3(sin(a), 0, cos(a)) * _rng.randf_range(20.5, 22.0)
		var fire := i in burning
		_house(at, a + PI + _rng.randf_range(-0.12, 0.12), Vector3(_rng.randf_range(5.6, 7.2), _rng.randf_range(3.0, 3.6), _rng.randf_range(4.6, 5.6)), fire, _rng.randf() < 0.45)
		if fire and lights < 4:
			lights += 1
			_omni(at * 0.86 + Vector3(0, 4.0, 0), Color(1.0, 0.45, 0.16), 3.2, 15.0)
	# Dunkle Dächer dahinter
	for i in 20:
		var a := TAU * i / 20.0 + 0.1
		var at := Vector3(sin(a), 0, cos(a)) * _rng.randf_range(31, 40)
		_house(at, a + PI + _rng.randf_range(-0.4, 0.4), Vector3(_rng.randf_range(6, 9), _rng.randf_range(3.5, 6.0), 6), i % 6 == 2, false, true)


func _house(at: Vector3, yaw: float, size: Vector3, burning: bool, upper: bool, far := false) -> void:
	var h := Kit.joint(self, at)
	h.rotation.y = yaw
	# Vorn zum Platz ist +Z
	var line := 0.0 if far else 0.02
	var wall := WALL.darkened(0.45) if far else (WALL.darkened(0.35) if burning else WALL.darkened(_rng.randf() * 0.15))
	Kit.part(h, Kit.box(Vector3(size.x + 0.4, 0.45, size.z + 0.4)), _m(STONE.darkened(0.3)), Vector3(0, 0.22, 0))
	Kit.part(h, Kit.box(size), _m(wall), Vector3(0, 0.45 + size.y * 0.5, 0))
	var top := 0.45 + size.y
	if not far:
		var front := size.z * 0.5
		for x: float in [-0.5, -0.17, 0.17, 0.5]:
			Kit.part(h, Kit.box(Vector3(0.2, size.y, 0.2)), _m(TIMBER), Vector3(x * size.x, 0.45 + size.y * 0.5, front))
		for y: float in [0.55, 0.45 + size.y * 0.62, top - 0.1]:
			Kit.part(h, Kit.box(Vector3(size.x + 0.15, 0.16, 0.17)), _m(TIMBER), Vector3(0, y, front))
		# Tür und Papierfenster
		var glow := Color(1.0, 0.55, 0.2) if burning else Color(1.0, 0.76, 0.42)
		var lit := burning or _rng.randf() < 0.55
		Kit.part(h, Kit.box(Vector3(size.x * 0.26, size.y * 0.58, 0.1)), _m(TIMBER.darkened(0.35)), Vector3(0, 0.5 + size.y * 0.3, front + 0.05))
		for s: float in [-1.0, 1.0]:
			var win := Vector3(s * size.x * 0.335, 0.45 + size.y * 0.42, front + 0.04)
			Kit.part(h, Kit.box(Vector3(size.x * 0.21, size.y * 0.3, 0.06)), _m(glow, 0.9) if lit else _m(Color(0.16, 0.15, 0.22)), win)
			for q in 3:
				Kit.part(h, Kit.box(Vector3(0.05, size.y * 0.3, 0.05)), _m(TIMBER), win + Vector3((q - 1) * size.x * 0.06, 0, 0.05))
			Kit.part(h, Kit.box(Vector3(size.x * 0.21, 0.05, 0.05)), _m(TIMBER), win + Vector3(0, 0, 0.05))
		# Stoffbahn über der Tür
		Kit.part(h, Kit.box(Vector3(size.x * 0.27, 0.5, 0.04)), _m(RED if _rng.randf() < 0.6 else Color(0.2, 0.28, 0.45)), Vector3(0, 0.45 + size.y * 0.62 - 0.2, front + 0.13))
	var roof := ROOF.lightened(_rng.randf() * 0.06) if not far else ROOF.darkened(0.35)
	if upper:
		_roof(h, Vector3(size.x, 0.9, size.z), top, roof, line)
		var up := Vector3(size.x * 0.66, size.y * 0.62, size.z * 0.62)
		Kit.part(h, Kit.box(up), _m(wall), Vector3(0, top + 0.45 + up.y * 0.5, 0))
		Kit.part(h, Kit.box(Vector3(up.x * 0.7, up.y * 0.36, 0.08)), _m(Color(1.0, 0.7, 0.36), 0.8), Vector3(0, top + 0.65 + up.y * 0.5, up.z * 0.5))
		for q in 6:
			Kit.part(h, Kit.box(Vector3(0.06, up.y * 0.4, 0.06)), _m(TIMBER), Vector3((q - 2.5) * up.x * 0.14, top + 0.65 + up.y * 0.5, up.z * 0.5 + 0.05))
		_roof(h, up * Vector3(1, 0, 1) + Vector3(0, 1.7, 0), top + 0.45 + up.y, roof, line)
	else:
		_roof(h, Vector3(size.x, 2.3, size.z), top, roof, line)
	if burning:
		for q in 5 if not far else 2:
			var f := Kit.part(h, _quad, _fire, Vector3(_rng.randf_range(-0.42, 0.42) * size.x, top + _rng.randf_range(0.1, 1.2), _rng.randf_range(-0.1, 0.42) * size.z))
			f.scale = Vector3(_rng.randf_range(1.8, 3.2), _rng.randf_range(2.6, 4.6), 1)
			f.set_instance_shader_parameter("seed", _rng.randf() * 50.0)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Geschwungenes Satteldach, First entlang x.
func _roof(h: Node3D, size: Vector3, y: float, color: Color, line: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var over := 0.95
	var hx := size.x * 0.5 + over * 0.8
	var hz := size.z * 0.5 + over
	var prof: Array[Vector2] = []
	for i in 6:
		var k := i / 5.0
		prof.append(Vector2(hz * (1.0 - k), size.y * pow(k, 1.45) - 0.12 + 0.22 * pow(1.0 - k, 3.0)))
	var thick := 0.2
	for s: float in [1.0, -1.0]:
		for i in 5:
			var a := prof[i]
			var b := prof[i + 1]
			for q: Array in [[0.0, 1.0], [thick, -1.0]]:
				var v := [Vector3(-hx, a.y - q[0], a.x * s), Vector3(hx, a.y - q[0], a.x * s), Vector3(hx, b.y - q[0], b.x * s), Vector3(-hx, b.y - q[0], b.x * s)]
				_face4(st, v, q[1] * s < 0.0)
			# Stirnseiten und Traufe
			for x: float in [hx, -hx]:
				_face4(st, [Vector3(x, a.y - thick, a.x * s), Vector3(x, b.y - thick, b.x * s), Vector3(x, b.y, b.x * s), Vector3(x, a.y, a.x * s)], (x > 0.0) != (s > 0.0))
				# Giebel
				var gx := signf(x) * size.x * 0.5
				if i > 0:
					_face4(st, [Vector3(gx, prof[1].y - 0.4, a.x * s), Vector3(gx, prof[1].y - 0.4, b.x * s), Vector3(gx, b.y - 0.1, b.x * s), Vector3(gx, a.y - 0.1, a.x * s)], (x > 0.0) != (s > 0.0))
		_face4(st, [Vector3(-hx, prof[0].y - thick, prof[0].x * s), Vector3(hx, prof[0].y - thick, prof[0].x * s), Vector3(hx, prof[0].y, prof[0].x * s), Vector3(-hx, prof[0].y, prof[0].x * s)], s < 0.0)
	st.generate_normals()
	Kit.part(h, st.commit(), _m(color), Vector3(0, y, 0))
	var ridge := _m(color.darkened(0.35), 0.0, line)
	Kit.part(h, Kit.box(Vector3(hx * 2.0 + 0.3, 0.3, 0.34)), ridge, Vector3(0, y + size.y - 0.05, 0))
	# Dachrippen
	if line > 0.0:
		var n := int(hx * 2.0 / 0.62)
		for i in n + 1:
			var x := lerpf(-hx + 0.05, hx - 0.05, float(i) / n)
			for k in 5:
				var a := prof[k]
				var b := prof[k + 1]
				var d := b - a
				Kit.part(h, _rib(), ridge if i in [0, n] else _m(color.darkened(0.2)), Vector3(x, y + (a.y + b.y) * 0.5 + 0.03, (a.x + b.x) * 0.5), Vector3(rad_to_deg(atan2(d.y, -d.x)), 0, 0), Vector3(1, 1, d.length() * 1.02))


func _rib() -> Mesh:
	if not _roofs.has("rib"):
		_roofs["rib"] = Kit.box(Vector3(0.1, 0.1, 1.0))
	return _roofs["rib"]


func _face4(st: SurfaceTool, v: Array, flip: bool) -> void:
	st.set_smooth_group(-1)
	for i: int in ([0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2]):
		st.add_vertex(v[i])


func _gate(at: Vector3) -> void:
	var red := _m(RED, 0.05, 0.02)
	var dark := _m(TIMBER.darkened(0.3), 0.0, 0.02)
	for s: float in [-1.0, 1.0]:
		Kit.part(self, Kit.loft([[Vector3(0, 0, 0), 0.34, 0.34], [Vector3(0, 0.5, 0), 0.32, 0.32], [Vector3(0, 5.4, 0), 0.24, 0.24]], 12), red, at + Vector3(s * 2.5, 0, 0), Vector3(0, 0, s * 2.5))
		Kit.part(self, Kit.loft([[Vector3(0, 0, 0), 0.42, 0.42], [Vector3(0, 0.55, 0), 0.38, 0.38]], 12), dark, at + Vector3(s * 2.5, 0, 0))
		_solid(at + Vector3(s * 2.5, 2.5, 0), Vector3(0.7, 5, 0.7))
	Kit.part(self, Kit.box(Vector3(5.9, 0.36, 0.3)), red, at + Vector3(0, 4.2, 0))
	for i in 9:
		var x := (i - 4) * 0.86
		Kit.part(self, Kit.box(Vector3(0.9, 0.42, 0.5)), red, at + Vector3(x, 5.42 + x * x * 0.018, 0), Vector3(0, 0, rad_to_deg(x * 0.036)))
		Kit.part(self, Kit.box(Vector3(0.92, 0.2, 0.74)), dark, at + Vector3(x * 1.02, 5.74 + x * x * 0.018, 0), Vector3(0, 0, rad_to_deg(x * 0.036)))
	Kit.part(self, Kit.box(Vector3(0.7, 0.85, 0.16)), dark, at + Vector3(0, 4.82, 0.12))
	Kit.part(self, Kit.box(Vector3(0.12, 0.5, 0.05)), _m(Color(0.86, 0.68, 0.32), 0.5), at + Vector3(0, 4.82, 0.22))
	# Dahinter ist der Weg verschüttet.
	for i in 16:
		var b := Kit.part(self, Kit.box(Vector3.ONE), _m(TIMBER.darkened(0.4) if i % 3 else STONE.darkened(0.45)), at + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(0, 1.6), -2.2 - _rng.randf() * 2.0),
			Vector3(_rng.randf_range(0, 90), _rng.randf_range(0, 180), _rng.randf_range(0, 90)))
		b.scale = Vector3(_rng.randf_range(0.4, 2.6), _rng.randf_range(0.3, 0.7), _rng.randf_range(0.3, 0.8))


func _omni(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = at
	add_child(l)
	_flicker.append(l)
	_base.append(energy)


func _lantern(at: Vector3, bright: bool) -> void:
	var st := _m(STONE, 0.0, 0.014)
	var n := Kit.joint(self, at)
	Kit.part(n, Kit.box(Vector3(0.8, 0.22, 0.8)), st, Vector3(0, 0.11, 0))
	Kit.part(n, Kit.loft([[Vector3(0, 0.2, 0), 0.24, 0.24], [Vector3(0, 0.7, 0), 0.15, 0.15], [Vector3(0, 1.1, 0), 0.2, 0.2]], 8), st)
	Kit.part(n, Kit.box(Vector3(0.62, 0.14, 0.62)), st, Vector3(0, 1.17, 0))
	Kit.part(n, Kit.box(Vector3(0.40, 0.40, 0.40)), _m(Color(1.0, 0.72, 0.36), 1.2), Vector3(0, 1.44, 0))
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.21, 0.21]:
			Kit.part(n, Kit.box(Vector3(0.08, 0.42, 0.08)), st, Vector3(x, 1.44, z))
	Kit.part(n, Kit.loft([[Vector3(0, 1.62, 0), 0.52, 0.52], [Vector3(0, 1.74, 0), 0.46, 0.46], [Vector3(0, 1.98, 0), 0.13, 0.13], [Vector3(0, 2.16, 0), 0.06, 0.06]], 8), st)
	_solid(at + Vector3(0, 1, 0), Vector3(0.7, 2, 0.7))
	_omni(at * 0.95 + Vector3(0, 1.8, 0), Color(1.0, 0.66, 0.32), 1.7 if bright else 1.3, 6.5)


func _well(at: Vector3) -> void:
	var st := _m(STONE, 0.0, 0.014)
	var wood := _m(TIMBER.lightened(0.1), 0.0, 0.014)
	for r in 3:
		for i in 12:
			var a := TAU * (i + r * 0.5) / 12.0
			Kit.part(self, Kit.box(Vector3(0.54, 0.3, 0.3)), st if (i + r) % 3 else _m(STONE.darkened(0.2), 0.0, 0.014), at + Vector3(sin(a) * 1.0, 0.15 + r * 0.31, cos(a) * 1.0), Vector3(0, rad_to_deg(a), 0))
	Kit.part(self, Kit.loft([[Vector3.ZERO, 0.88, 0.88], [Vector3(0, 0.02, 0), 0.88, 0.88]], 20), _m(Color(0.05, 0.07, 0.13)), at + Vector3(0, 0.55, 0))
	for s: float in [-1.0, 1.0]:
		Kit.part(self, Kit.box(Vector3(0.14, 2.3, 0.14)), wood, at + Vector3(s * 1.05, 1.15, 0))
	Kit.part(self, Kit.box(Vector3(2.2, 0.12, 0.12)), wood, at + Vector3(0, 2.0, 0))
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 1.18
	c.height = 2.4
	s.shape = c
	b.add_child(s)
	b.position = at + Vector3(0, 1.2, 0)
	add_child(b)


func _crate(at: Vector3, size: float, yaw: float) -> void:
	var n := Kit.joint(self, at)
	n.rotation_degrees.y = yaw
	Kit.part(n, Kit.box(Vector3.ONE * size * 0.94), _m(Color(0.42, 0.27, 0.18)), Vector3(0, size * 0.5, 0))
	var edge := _m(Color(0.30, 0.18, 0.13), 0.0, 0.01)
	for a: float in [-0.46, 0.46]:
		for b: float in [-0.46, 0.46]:
			Kit.part(n, Kit.box(Vector3(size, 0.1, 0.1)), edge, Vector3(0, size * (0.5 + a), size * b))
			Kit.part(n, Kit.box(Vector3(0.1, size, 0.1)), edge, Vector3(size * a, size * 0.5, size * b))
			Kit.part(n, Kit.box(Vector3(0.1, 0.1, size)), edge, Vector3(size * a, size * (0.5 + b), 0))
	_solid(at + Vector3(0, size * 0.5, 0), Vector3.ONE * size, deg_to_rad(yaw))


func _crates(at: Vector3, yaw: float) -> void:
	_crate(at, 1.1, yaw)
	_crate(at + Vector3(1.25, 0, 0.25), 0.95, yaw + 24.0)
	_crate(at + Vector3(0.4, 1.1, 0.1), 0.8, yaw - 14.0)
	var hoop := _m(Color(0.26, 0.25, 0.31), 0.0, 0.008)
	var p := at + Vector3(-0.2, 0, 1.35)
	Kit.part(self, Kit.loft([[Vector3.ZERO, 0.36, 0.36], [Vector3(0, 0.5, 0), 0.46, 0.46], [Vector3(0, 1.0, 0), 0.36, 0.36]], 14), _m(Color(0.40, 0.24, 0.17), 0.0, 0.014), p)
	for y: float in [0.2, 0.74]:
		Kit.part(self, Kit.loft([[Vector3.ZERO, 0.435, 0.435], [Vector3(0, 0.08, 0), 0.445, 0.445]], 14), hoop, p + Vector3(0, y, 0))
	_solid(p + Vector3(0, 0.5, 0), Vector3(0.75, 1, 0.75))


func _cart(at: Vector3) -> void:
	var n := Kit.joint(self, at)
	n.rotation_degrees = Vector3(0, 38, -9)
	var wood := _m(Color(0.38, 0.24, 0.17), 0.0, 0.012)
	Kit.part(n, Kit.box(Vector3(2.4, 0.12, 1.2)), wood, Vector3(0, 0.75, 0))
	for z: float in [-0.6, 0.6]:
		Kit.part(n, Kit.box(Vector3(2.4, 0.34, 0.08)), wood, Vector3(0, 0.98, z))
		Kit.part(n, Kit.box(Vector3(1.6, 0.08, 0.08)), wood, Vector3(1.9, 0.75, z * 0.7))
		for i in 12:
			var a := TAU * i / 12.0
			Kit.part(n, Kit.box(Vector3(0.36, 0.1, 0.1)), wood, Vector3(-0.3 + cos(a) * 0.6, 0.62 + sin(a) * 0.6, z * 1.25), Vector3(0, 0, rad_to_deg(a) + 90))
			if i < 4:
				Kit.part(n, Kit.box(Vector3(1.15, 0.07, 0.07)), wood, Vector3(-0.3, 0.62, z * 1.25), Vector3(0, 0, i * 45.0))
	for i in 3:
		Kit.part(n, Kit.ball(0.34, 0.8), _m(Color(0.55, 0.47, 0.34), 0.0, 0.012), Vector3(-0.75 + i * 0.62, 1.05, (i % 2) * 0.3 - 0.15))
	_solid(at + Vector3(0, 0.7, 0), Vector3(2.5, 1.5, 1.5), deg_to_rad(38))


func _embers() -> void:
	var p := CPUParticles3D.new()
	p.amount = 130
	p.lifetime = 7.0
	p.preprocess = 7.0
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var m := Kit.light(Color(1.0, 0.55, 0.18))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 5.0
	q.material = m
	p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 0.5, 18)
	p.direction = Vector3(0.4, 1, 0.1)
	p.spread = 25.0
	p.gravity = Vector3(0.15, 0.1, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.4
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	add_child(p)
