class_name Rig
extends Node3D
## Bewegliche Figur mit Gelenken. Vorn ist -Z, die Füße stehen im Ursprung.
## Posen sind Dictionaries: Gelenkname -> Drehung in Grad. Arme und Beine
## hängen nach unten; x > 0 hebt sie nach vorn, y > 0 dreht nach links.
## "hips_at" verschiebt die Hüfte, "blade" ist die Richtung der Waffe,
## gesehen vom Oberkörper.
##
## Gebaut wird mit p(): alle Teile eines Gelenks werden ein Netz. Was einmal
## gebaut ist, teilen sich alle Figuren mit demselben Schlüssel (_store).

const JOINTS := ["hips", "torso", "head", "arm_r", "fore_r", "arm_l", "fore_l", "leg_r", "shin_r", "leg_l", "shin_l"]

static var _store := {}
static var _prims := {}

var j := {}
var pose := {}
var hip_height := 0.9
var mat: ShaderMaterial
## Alle Maße der Teile beziehen sich auf eine Figur von 1,75 m.
var u := 1.0
var human := false
## Stoff der nächsten Teile (Surfaces), -1 = aus der Farbe.
var stuff := -1
## Haarfarbe: bekommt Strähnen.
var hair := Color(0, 0, 0, 0)
var flash := 0.0
var flash_color := Color.WHITE
var yaw := 0.0
var turned := false
var _flash_set := false
var _key := ""
var _buf := {}


func build(h: float, bulk := 1.0) -> void:
	human = true
	u = h / 1.75
	hip_height = 0.90 * u
	jo("hips", "", Vector3(0, 0.90, 0))
	jo("torso", "hips")
	jo("head", "torso", Vector3(0, 0.525, 0))
	for side: Array in [["r", 1.0], ["l", -1.0]]:
		var s: String = side[0]
		jo("arm_" + s, "torso", Vector3(side[1] * 0.225 * bulk, 0.435, 0))
		jo("fore_" + s, "arm_" + s, Vector3(0, -0.29, 0))
		jo("hand_" + s, "fore_" + s, Vector3(0, -0.285, 0))
		jo("leg_" + s, "hips", Vector3(side[1] * 0.10 * lerpf(1.0, bulk, 0.7), 0, 0))
		jo("shin_" + s, "leg_" + s, Vector3(0, -0.42, 0))
	# Waffe: +Y zeigt vom Griff zur Spitze.
	jo("weapon", "hand_r").rotation_degrees.x = -90.0
	for n: String in JOINTS:
		pose[n] = Vector3.ZERO
	pose.hips_at = Vector3.ZERO
	pose.blade = Vector3(0, -0.5, -1)


## Ein Gelenk anlegen. pos in den Maßen der 1,75-m-Figur.
func jo(name_: String, parent := "", pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos * u
	if parent == "":
		add_child(n)
	else:
		j[parent].add_child(n)
	j[name_] = n
	return n


## Muss das Kleid erst gebaut werden? Danach p() für jedes Teil und wear().
func fresh(key: String) -> bool:
	_key = key
	_buf = {}
	return not _store.has(key)


## Ecken und Normalen eines Netzes, Dreieck für Dreieck. Sie vom Netz zu holen
## hieße, auf die Grafikkarte zu warten: einmal reicht.
static var _corners := {}


static func _corners_of(mesh: Mesh) -> Array:
	if _corners.has(mesh):
		return _corners[mesh]
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	if a[Mesh.ARRAY_INDEX] != null:
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		v2.resize(idx.size())
		n2.resize(idx.size())
		for i in idx.size():
			v2[i] = v[idx[i]]
			n2[i] = n[idx[i]]
		v = v2
		n = n2
	_corners[mesh] = [v, n, mesh.get_aabb()]
	return _corners[mesh]


## glow: wie sehr das Teil leuchtet, 0 bis 1.
func p(joint: String, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, size := Vector3.ONE, glow := 0.0) -> void:
	var a := _corners_of(mesh)
	var b := Basis.from_euler(rot * (PI / 180.0)) * Basis.from_scale(size)
	var place := Transform3D(b.scaled(Vector3.ONE * u), pos * u)
	var v: PackedVector3Array = place * (a[0] as PackedVector3Array)
	var n: PackedVector3Array = Transform3D(b.inverse().transposed(), Vector3.ZERO) * (a[1] as PackedVector3Array)
	if b.determinant() < 0.0:
		v.reverse()
		n.reverse()
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(Color(color, 1.0 - glow))
	if not _buf.has(joint):
		_buf[joint] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), place * (a[2] as AABB)]
	var t: Array = _buf[joint]
	t[0].append_array(v)
	t[1].append_array(n)
	t[2].append_array(c)
	# Stoff und Gelenk; das Bild dazu legt der Shader selbst auf.
	var k := PackedVector2Array()
	k.resize(v.size())
	k.fill(Vector2(stuff if stuff >= 0 else (Surfaces.WOOD if color == hair else Surfaces.guess_wear(color)), j.keys().find(joint)))
	t[3].append_array(k)
	t[4] = (t[4] as AABB).merge(place * (a[2] as AABB))


## So viele Gelenke kennt assets/shaders/bones.gdshaderinc.
const BONES := 40
const BONES_BIG := 96         # figure_big.gdshader
## Die ganze Figur ist ein Netz: ein Zeichenaufruf statt einem je Gelenk. Jede
## Ecke weiß ihr Gelenk (UV2.y), die Haltung bekommt der Shader als Liste.
var body: MeshInstance3D
var _bones: Array[Node3D] = []
var _above: PackedInt32Array = []        # Nummer des Gelenks darüber, -1 = keins
var _pose_now := PackedVector4Array()


## Fertig: aus allen Teilen ein Netz machen.
func wear() -> void:
	if not _buf.is_empty() or not _store.has(_key):
		var names := j.keys()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var all := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		var box := AABB()
		for joint: String in _buf:
			var b: Array = _buf[joint]
			for q in 4:
				all[q].append_array(b[q])
			var part := _rel(j[joint]) * (b[4] as AABB)
			box = box.merge(part) if box.has_surface() else part
		arr[Mesh.ARRAY_VERTEX] = all[0]
		arr[Mesh.ARRAY_NORMAL] = all[1]
		arr[Mesh.ARRAY_COLOR] = all[2]
		arr[Mesh.ARRAY_TEX_UV2] = all[3]
		var m := ArrayMesh.new()
		if not all[0].is_empty():
			# Jede Ecke nur einmal: ein Fünftel der Arbeit für die Grafikkarte.
			var st := SurfaceTool.new()
			st.create_from_arrays(arr)
			st.index()
			arr = st.commit_to_arrays()
			var threads := OS.has_feature("threads")
			if not threads and View.calm():
				m = _with_far(arr)
			else:
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				if threads:
					_sewing[_key] = WorkerThreadPool.add_task(_later.bind(_key, arr))
		# Arme und Waffen reichen weiter als in Ruhe.
		_store[_key] = [m, names, box.grow(box.get_longest_axis_size() * 0.8)]
		_buf = {}
	mat = ShaderMaterial.new()
	var many: bool = _store[_key][1].size() > BONES
	mat.shader = preload("res://assets/shaders/figure_big.gdshader") if many else preload("res://assets/shaders/figure.gdshader")
	mat.set_shader_parameter("shade", View.place.figure_shade())
	if is_instance_valid(body):
		body.queue_free()
	body = MeshInstance3D.new()
	body.mesh = _store[_key][0]
	body.custom_aabb = _store[_key][2]
	body.material_override = mat
	add_child(body)
	_bones.clear()
	_above.clear()
	for joint: String in _store[_key][1]:
		_above.append(_bones.find(j[joint].get_parent()))
		_bones.append(j[joint])
	assert(_bones.size() <= BONES_BIG)
	process_priority = 101   # nach View: Dort bekommt die Figur ihre Haltung
	_carry()


## Dasselbe Netz mit gröberen Fassungen für die Ferne (Godot wählt selbst).
static func _with_far(arr: Array) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 0.0, [])
	return im.get_mesh()


static var _sewing := {}


## Nebenher, damit eine Verwandlung oder ein neuer Gegner nicht ruckelt. Der
## Browser hat nur einen Strang: Dort geht es nur, solange noch geladen wird.
static func _later(key: String, arr: Array) -> void:
	_finer.call_deferred(key, _with_far(arr))


static func _finer(key: String, m: ArrayMesh) -> void:
	WorkerThreadPool.wait_for_task_completion(_sewing[key])
	_sewing.erase(key)
	var was: Mesh = _store[key][0]
	_store[key][0] = m
	for r in View.rigs:
		if r.body and r.body.mesh == was:
			r.body.mesh = m


## Lage eines Gelenks, von der Figur aus gesehen.
func _rel(n: Node3D) -> Transform3D:
	var t := n.transform
	var up := n.get_parent()
	while up != self and up is Node3D:
		t = (up as Node3D).transform * t
		up = up.get_parent()
	return t


func _process(_delta: float) -> void:
	if visible and body and not still:
		_carry()


## Im Leistungsmodus bewegen sich ferne Figuren nur jedes zweite oder dritte
## Bild, ihr Platz stimmt trotzdem immer.
var still := false
var _owed := 0.0
var _turn := randi() % 12


func due(n: Node2D, delta: float, pace_: int) -> float:
	_owed += delta
	_turn += 1
	if pace_ > 1 and _turn % pace_ != 0:
		position = Vector3(n.global_position.x, -n.global_position.y, n.depth) * Sketch.S
		still = true
		return -1.0
	still = false
	var out := _owed
	_owed = 0.0
	return out


## Jede halbe Sekunde: was diese Figur in dieser Entfernung (m) braucht.
func thrift(d: float) -> void:
	if body:
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Budget.level < 1 or d < 14.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in get_children():
		if c is Ribbon:
			c.far = Budget.level >= 3 and d > 14.0


## Die Haltung an den Shader geben: je Gelenk drei Zeilen.
func _carry() -> void:
	mat.set_shader_parameter("bones", bone_rows())


func bone_rows(without: Node3D = null) -> PackedVector4Array:
	var n := _bones.size()
	var rows := PackedVector4Array()
	rows.resize((BONES if n <= BONES else BONES_BIG) * 3)
	var rel: Array[Transform3D] = []
	rel.resize(n)
	var hidden := 0
	for i in n:
		var node := _bones[i]
		var up := _above[i]
		var t := node.transform if up < 0 else rel[up] * node.transform
		rel[i] = t
		if not node.visible or node == without or (up >= 0 and hidden & (1 << up)):
			hidden |= 1 << i
			continue   # Nullen: Das Teil schrumpft auf einen Punkt.
		var b := t.basis
		var o := t.origin
		rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, o.x)
		rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y)
		rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)
	return rows


## Feste Körper merken, damit sie nur einmal entstehen.
static func prim(key: String, make: Callable) -> Mesh:
	if not _prims.has(key):
		_prims[key] = make.call()
	return _prims[key]


static func ball(r: float, sy := 1.0) -> Mesh:
	return prim("b%.3f/%.2f" % [r, sy], Kit.ball.bind(r, sy))


static func spike(l: float, r: float) -> Mesh:
	return prim("s%.3f/%.3f" % [l, r], Kit.spike.bind(l, r))


static func box(x: float, y: float, z: float) -> Mesh:
	return Kit.box(Vector3(x, y, z))


## Stab zwischen zwei Punkten eines Gelenks.
func bar(joint: String, a: Vector3, b: Vector3, r: float, color: Color, glow := 0.0, r2 := -1.0) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001:
		return
	var m := Kit.loft([[Vector3.ZERO, r, r], [Vector3(0, l, 0), r if r2 < 0.0 else r2, r if r2 < 0.0 else r2]], 8)
	var up := d / l
	var axis := Vector3.UP.cross(up)
	var bs := Basis.IDENTITY
	if axis.length() > 0.0001:
		bs = Basis(axis.normalized(), Vector3.UP.angle_to(up))
	elif up.y < 0.0:
		bs = Basis(Vector3.RIGHT, PI)
	p(joint, m, color, a, bs.get_euler() * (180.0 / PI), Vector3.ONE, glow)


## Nähert die Haltung der Zielpose an. rate: höher = schneller.
func blend(target: Dictionary, rate: float, delta: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	for n: String in pose:
		var goal: Vector3 = target.get(n, Vector3.ZERO if n != "blade" else Vector3(0.1, -0.5, -0.85))
		pose[n] = pose[n].lerp(goal, k)
	apply()


func take(target: Dictionary) -> void:
	for n: String in pose:
		pose[n] = target.get(n, Vector3.ZERO)
	apply()


func apply() -> void:
	for n: String in JOINTS:
		j[n].rotation_degrees = pose[n]
	j.hips.position = Vector3(0, hip_height, 0) + pose.hips_at * u
	var arm: Basis = j.arm_r.basis * j.fore_r.basis
	var dir: Vector3 = pose.blade
	if dir.length_squared() > 0.001:
		dir = (arm.inverse() * dir).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK
		j.hand_r.basis = Basis.looking_at(dir, up)


## Laufzyklus. phase in Bogenmaß, amount 0..1
static func run_pose(phase: float, amount: float) -> Dictionary:
	var s := sin(phase)
	var c := cos(phase)
	return {
		"hips_at": Vector3(0, (absf(c) * 0.07 - 0.07) * amount, 0),
		"hips": Vector3(0, s * 9.0, 0) * amount,
		"torso": Vector3(-15.0, -s * 16.0, 0) * amount,
		"head": Vector3(10.0, s * 7.0, 0) * amount,
		"leg_r": Vector3(8.0 + s * 48.0, 0, 0) * amount,
		"shin_r": Vector3(-18.0 - 72.0 * maxf(0.0, c), 0, 0) * amount,
		"leg_l": Vector3(8.0 - s * 48.0, 0, 0) * amount,
		"shin_l": Vector3(-18.0 - 72.0 * maxf(0.0, -c), 0, 0) * amount,
		"arm_l": Vector3(s * 46.0, 0, -12.0) * amount,
		"fore_l": Vector3(68.0, 0, 0) * amount,
	}


## Klinge in Verlängerung des rechten Arms, leicht nach vorn gekippt.
static func arm_line(target: Dictionary, tilt := 0.0) -> Vector3:
	var arm := Basis.from_euler(target.arm_r * (PI / 180.0)) * Basis.from_euler(target.get("fore_r", Vector3.ZERO) * (PI / 180.0))
	return (arm * Vector3(0, -1, -tilt)).normalized()


## Platz in der Welt: wo der Knoten steht, Blick in seine Richtung.
func stand(n: Node2D, delta: float, turn := 14.0) -> void:
	position = Vector3(n.global_position.x, -n.global_position.y, n.depth) * Sketch.S
	var h := Deep.heading(n)
	var goal := atan2(-h.x, -h.y)
	if not turned:
		yaw = goal
		turned = true
	yaw = lerp_angle(yaw, goal, 1.0 - exp(-turn * delta))
	rotation = Vector3(0, yaw, 0.0)


## Tempo aus Sicht der Figur in m/s: x rechts, y hoch, z hinten.
func pace(n: Node2D) -> Vector3:
	var v := Vector3(n.velocity.x * n.lane.x, -n.velocity.y, n.velocity.x * n.lane.y) * Sketch.S
	return Basis(Vector3.UP, yaw).inverse() * v


func set_fade(k: float) -> void:
	mat.set_shader_parameter("fade", k)


func tick_flash(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 7.0)
	if flash > 0.0 or _flash_set:
		mat.set_shader_parameter("flash", Color(flash_color, minf(flash, 1.0)))
		_flash_set = flash > 0.0


func hit_flash(color := Color.WHITE, amount := 1.0) -> void:
	flash = amount
	flash_color = color


## Die Figur noch einmal, in der Haltung von jetzt: Nachbilder und Schatten.
func copy(color: Color, add := true, without: Node3D = null) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/still.gdshader") if add else preload("res://assets/shaders/still_mix.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("bones", bone_rows(without))
	var c := MeshInstance3D.new()
	c.mesh = body.mesh
	c.custom_aabb = body.custom_aabb
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c


var _aura: MeshInstance3D

static var _aura_mesh: SphereMesh


## Lichthülle um die Figur; Stärke 0 nimmt sie weg.
func aura(c: Color, strength: float, size: Vector3) -> void:
	if strength <= 0.01:
		if _aura:
			_aura.visible = false
		return
	if _aura == null:
		if _aura_mesh == null:
			_aura_mesh = SphereMesh.new()
			_aura_mesh.radius = 1.0
			_aura_mesh.height = 2.0
			_aura_mesh.radial_segments = 28
			_aura_mesh.rings = 14
		_aura = MeshInstance3D.new()
		_aura.mesh = _aura_mesh
		_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/aura.gdshader")
		_aura.material_override = m
		_aura.top_level = true
		add_child(_aura)
	_aura.visible = true
	_aura.global_transform = Transform3D(Basis.from_scale(size), global_position + Vector3(0, size.y * 0.72, 0))
	_aura.material_override.set_shader_parameter("color", c)
	_aura.material_override.set_shader_parameter("strength", strength)


## Eine Hand, die etwas hält: Ballen, vier gekrümmte Finger, Daumen.
func grip(joint: String, c: Color, s: float, big: float) -> void:
	p(joint, Kit.loft([[Vector3(0, -0.045, 0), 0.020, 0.032], [Vector3(0, -0.015, 0), 0.024, 0.040], [Vector3(0, 0.025, 0), 0.022, 0.034], [Vector3(0, 0.045, 0), 0.020, 0.024]], 10), c, Vector3(s * 0.010, 0, 0), Vector3.ZERO, Vector3.ONE * big)
	for i in 4:
		var z := (-0.030 + i * 0.0195) * big
		var a := Vector3(s * 0.018 * big, -0.040 * big, z)
		var b := a + Vector3(-s * 0.016, -0.026, 0) * big
		var e := b + Vector3(-s * 0.026, 0.008, 0) * big
		bar(joint, a, b, 0.0098 * big, c)
		bar(joint, b, e, 0.0092 * big, c, 0.0, 0.0072 * big)
		p(joint, ball(0.0100), c, b, Vector3.ZERO, Vector3.ONE * big)
	bar(joint, Vector3(0, 0.005, -0.034) * big, Vector3(-s * 0.026, -0.022, -0.038) * big, 0.0112 * big, c, 0.0, 0.0085 * big)


## Auge mit Iris, Lidern, Wimpern und Braue. s: Seite, k: Größe.
func eye(at: Vector3, s: float, skin: Color, iris: Color, brow: Color, k := 1.0) -> void:
	var one := Vector3.ONE * k
	stuff = Surfaces.LAMP
	p("head", ball(0.0135), Color(0.93, 0.92, 0.90), at, Vector3.ZERO, one)
	p("head", ball(0.0072), iris, at + Vector3(-s * 0.001, 0, -0.0085) * k, Vector3.ZERO, Vector3(1, 1, 0.75) * k)
	p("head", ball(0.0038), Color(0.01, 0.01, 0.02), at + Vector3(-s * 0.001, 0, -0.0122) * k, Vector3.ZERO, Vector3(1, 1, 0.7) * k)
	p("head", ball(0.0014), Color.WHITE, at + Vector3(0.002, 0.003, -0.0146) * k, Vector3.ZERO, one, 0.7)
	p("head", ball(0.0152, 0.62), skin.darkened(0.10), at + Vector3(0, 0.0068, 0.0006) * k, Vector3(-14, 0, -s * 5), one)
	p("head", ball(0.0150, 0.45), skin.darkened(0.06), at + Vector3(0, -0.0095, 0.001) * k, Vector3.ZERO, one)
	bar("head", at + Vector3(-s * 0.012, 0.0030, -0.0105) * k, at + Vector3(s * 0.001, 0.0050, -0.0150) * k, 0.0011 * k, Color(0.08, 0.05, 0.05))
	bar("head", at + Vector3(s * 0.001, 0.0050, -0.0150) * k, at + Vector3(s * 0.0135, 0.0018, -0.0080) * k, 0.0013 * k, Color(0.08, 0.05, 0.05))
	bar("head", at + Vector3(-s * 0.018, 0.0190, -0.0165) * k, at + Vector3(s * 0.004, 0.0255, -0.0165) * k, 0.0032 * k, brow, 0.0, 0.0036 * k)
	bar("head", at + Vector3(s * 0.004, 0.0255, -0.0165) * k, at + Vector3(s * 0.022, 0.0215, -0.0035) * k, 0.0034 * k, brow, 0.0, 0.0012 * k)
	stuff = -1
