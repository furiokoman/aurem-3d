class_name Ruins
extends Node3D
## Schadensmodelle für alles, was in der Welt steht. Jedes Ding hat Festigkeit;
## Treffer brechen Stücke heraus und hinterlassen Ruß und Risse, ist die
## Festigkeit weg, stürzt es ganz ein. Wohin die Stücke fallen, rechnet der
## Shader aus der Uhr (assets/shaders/ruin.gdshaderinc): hier stehen nur die
## Treffer. Was man zum Spielen braucht (Plattformen), setzt sich nach einer
## Weile wieder zusammen.
##
## Rein fürs Auge: jedes Gerät rechnet es selbst aus den Effekten, die es
## ohnehin zeigt. Nur Plattformen sagen dem Spiel, dass sie weg sind.

const CELL := 8.0
const HITS := 10
const BACK_AFTER := 7.0       # so lange bleibt eine Plattform zerstört
const MEND := 1.1             # so lange setzt sie sich zusammen

## Festigkeit nach Bauart; sonst aus der Größe.
const TOUGH := {"crates": 0.9, "lantern": 0.9, "fence": 0.7, "well": 2.2, "cart": 1.0, "gate": 4.5, "house": 7.0, "house_far": 9.0,
	"clay_house": 7.0, "fort": 14.0, "palm": 1.6, "pots": 0.35, "sun_banner": 0.7, "brazier": 0.8, "temple": 7.0, "torii": 2.5,
	"boulder": 3.0, "fern": 0.3, "shrub": 0.4, "tree": 2.6, "warehouse": 6.0, "harbor_lamp": 0.8, "nets": 0.6, "ropes": 1.0,
	"island": 7.0, "crystals": 0.9, "column": 2.4, "void_arch": 4.0}
const LEAFY := ["fern", "shrub", "tree", "palm"]
const FALLS := ["tree", "palm", "harbor_lamp", "sun_banner"]


class Ruin:
	var node: Node3D
	var kind := ""
	var box := AABB()            # in der Welt
	var tough := 3.0
	var full := 3.0
	var hits: Array = []         # [Ort im Netz, Radius, Richtung, Zeit]
	var down := -1.0             # wann es eingestürzt ist
	var mend_at := -1.0
	var ground := 0.0            # Boden im Netz
	var from: Dictionary = {}    # wer zuletzt wann traf
	var back := false            # setzt sich wieder zusammen
	var stands := false          # stürzt nie ganz ein
	var holes := false           # ... bekommt aber richtige Löcher
	var local := AABB()          # im Netz, für alles, was sich bewegt
	var on_down := Callable()
	var on_back := Callable()
	var mats: Array = []
	var dark := false


var look: WorldLook
var _bins := {}
var _mending: Array[Ruin] = []
var _held: Array[Ruin] = []     # hängt an einem Knoten des Spiels und kann sich bewegen
var _late: Array = []           # [wann, was]
var _booms := 0
var _all: Array = []            # alles, was steht oder hängt
var _wild := ShaderMaterial.new()


func _init(l: WorldLook) -> void:
	look = l


## Der Leistungsmodus hat eine neue Stufe: Kleinkram nur noch in der Nähe.
func reach() -> void:
	_all = _all.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for n: Node3D in _all:
		_far_as(n)


func _far_as(node: Node3D) -> void:
	var k := node.scale.x
	for c in node.get_children():
		if c is MeshInstance3D or (c is MultiMeshInstance3D and c.name == &"glow"):
			var g: GeometryInstance3D = c
			var r: float = Budget.seen((g.get_aabb().size * k).length())
			# Auf den oberen Stufen werfen nur noch Figuren Schatten.
			if g is MeshInstance3D and g.name != &"light":
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Budget.level < 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g.visibility_range_end != r:
				g.visibility_range_end = r


func clear() -> void:
	_all.clear()
	_bins.clear()
	_held.clear()
	_mending.clear()
	_late.clear()


## Ein Ding anmelden. opts: tough, ground (Höhe im Netz), back, stands, on_down, on_back.
func add(node: Node3D, kind := "", opts := {}) -> Ruin:
	var r := Ruin.new()
	r.node = node
	r.kind = kind
	var first := true
	for c in node.get_children():
		if c is MeshInstance3D and (c.name == &"solid" or String(c.name).begins_with("leaf_")):
			var b: AABB = c.mesh.get_aabb()
			r.box = b if first else r.box.merge(b)
			first = false
	if first:
		return null
	_all.append(node)
	_far_as(node)
	var local := r.box
	r.box = (node.global_transform if node.is_inside_tree() else node.transform) * r.box
	var s := r.box.size
	r.tough = opts.get("tough", TOUGH.get(kind, clampf(pow(s.x * s.y * s.z, 0.45), 0.6, 14.0)))
	r.full = r.tough
	r.ground = opts.get("ground", minf(0.0, local.position.y) if not opts.has("ground") else 0.0)
	r.back = opts.get("back", false)
	r.stands = opts.get("stands", false)
	r.holes = opts.get("holes", false)
	r.local = local
	r.on_down = opts.get("on_down", Callable())
	r.on_back = opts.get("on_back", Callable())
	if opts.get("held", false):
		_held.append(r)
		return r
	for i in range(floori(r.box.position.x / CELL), floori(r.box.end.x / CELL) + 1):
		if not _bins.has(i):
			_bins[i] = []
		_bins[i].append(r)
	return r


## Was ein Knoten des Spiels in die Welt stellt (WorldLook.relief). Zeichnet er
## sich neu, behält er seine Schäden.
func hold(n: Node2D, node: Node3D, kind := "", opts := {}) -> void:
	if n.is_in_group("small_life"):
		return   # Vögel und Laternen haben ihr eigenes Leben
	var old: Ruin = n.get_meta("ruin") if n.has_meta("ruin") else null
	opts.held = true
	var r := add(node, kind, opts)
	if r == null:
		return
	var s := r.box.size
	if maxf(s.x, s.z) > 9.0:
		# Ganze Häuserzeilen aus einem Stück: Löcher ja, aber nicht alles auf einmal.
		r.stands = true
		r.holes = true
	elif not opts.has("back"):
		r.back = true
	if old:
		_held.erase(old)
		r.tough = old.tough
		r.hits = old.hits
		r.down = old.down
		r.mend_at = old.mend_at
		if old in _mending:
			_mending.erase(old)
			_mending.append(r)
		if not r.hits.is_empty():
			_wear(r)
			_lights(r)
	n.set_meta("ruin", r)


## Alles um `at` (m) bekommt `power` ab. dir: wohin die Wucht geht.
## who: wer da trifft; derselbe trifft dasselbe nur ein paarmal je Sekunde.
func strike(at: Vector3, reach: float, power: float, dir := Vector3.ZERO, who := 0) -> bool:
	var any := false
	var seen := {}
	var near_by: Array = []
	for i in range(floori((at.x - reach) / CELL), floori((at.x + reach) / CELL) + 1):
		near_by.append_array(_bins.get(i, []))
	var k := 0
	while k < _held.size():
		var h := _held[k]
		if not is_instance_valid(h.node):
			_held[k] = _held[-1]
			_held.pop_back()
			continue
		if h.node.is_visible_in_tree():
			h.box = h.node.global_transform * h.local
			near_by.append(h)
		k += 1
	for r: Ruin in near_by:
		if seen.has(r) or not is_instance_valid(r.node):
			continue
		seen[r] = true
		if r.down >= 0.0:
			continue
		var near := at.clamp(r.box.position, r.box.end)
		var d := near.distance_to(at)
		if d > reach:
			continue
		if who != 0:
			if look.clock - float(r.from.get(who, -9.0)) < 0.28:
				continue
			if r.from.size() > 12:
				r.from.clear()
			r.from[who] = look.clock
		any = true
		hurt(r, near, reach, power * (1.0 - 0.6 * d / reach), dir)
	return any


func hurt(r: Ruin, at: Vector3, reach: float, power: float, dir: Vector3) -> void:
	r.tough -= power
	if r.stands:
		r.tough = maxf(r.tough, 0.1)
	var inv := r.node.global_transform.affine_inverse()
	var k := inv.basis.x.length()
	var local := inv * at
	var way := (inv.basis * dir).normalized() * minf(dir.length(), 7.0) if dir != Vector3.ZERO else Vector3.ZERO
	# Wie tief es hineingeht: Wucht gegen Festigkeit.
	var size := clampf(reach * (0.35 + 0.65 * clampf(power / maxf(r.full, 0.1) * 2.5, 0.0, 1.0)), 0.18, 3.6) * k
	if r.stands and not r.holes:
		size = minf(size, 0.55 * k)
	var merged := false
	if r.hits.size() >= HITS:
		var best := 0
		for i in r.hits.size():
			if local.distance_squared_to(r.hits[i][0]) < local.distance_squared_to(r.hits[best][0]):
				best = i
		r.hits[best][1] = maxf(r.hits[best][1], size)
		merged = true
	if not merged:
		r.hits.append([local, size, way, look.clock])
	var gone := r.tough <= 0.0
	if gone:
		_down(r, local, way, at)
	_wear(r)
	_lights(r)
	var wood := r.kind in LEAFY
	if power > 0.08:
		Blast.chips(self, at, clampf(size / k, 0.2, 2.5), dir, wood, gone)
	if gone or power > 0.5:
		_noise(at, gone, r)


func _down(r: Ruin, local: Vector3, way: Vector3, at: Vector3) -> void:
	r.down = look.clock
	var foot := Vector3(r.box.get_center().x, r.node.global_transform.origin.y + r.ground, r.box.get_center().z)
	var wide := maxf(r.box.size.x, r.box.size.z) * 0.5
	if wide > 1.2 and not r.back:
		_late.append([look.clock + (1.7 if r.kind in FALLS else 0.35), func() -> void:
			Blast.dust(self, foot, wide, clampf(r.box.size.y * 0.35, 0.8, 4.0))
			look.scar(foot, minf(wide * 0.8, 4.0), Color(0.9, 0.35, 0.1))])
	if r.kind in ["house", "house_far", "temple", "warehouse", "crates", "cart", "clay_house"] and not r.kind == "crates":
		_late.append([look.clock + 1.1, func() -> void: Blast.fire(self, foot, wide * 0.6, 14.0)])
	if r.on_down.is_valid():
		r.on_down.call()
	if r.back:
		r.mend_at = look.clock + BACK_AFTER
		_mending.append(r)
	local = local
	way = way
	at = at


## Dem Ding eigene Materialien geben und die Treffer hineinschreiben.
func _wear(r: Ruin) -> void:
	if r.mats.is_empty():
		for c in r.node.get_children():
			if not c is MeshInstance3D:
				continue
			var m: ShaderMaterial
			if c.name == &"solid":
				m = ShaderMaterial.new()
				m.shader = preload("res://assets/shaders/shape_ruin.gdshader")
				m.set_shader_parameter("lift", 0.10)
			elif String(c.name).begins_with("leaf_"):
				m = look.leaf[String(c.name).trim_prefix("leaf_").rstrip("0123456789")].duplicate()
				m.shader = preload("res://assets/shaders/foliage_ruin.gdshader")
			else:
				continue
			m.set_shader_parameter("ground", r.ground)
			m.set_shader_parameter("scale", r.node.global_transform.basis.x.length())
			m.set_shader_parameter("topple", 1.0 if r.kind in FALLS else 0.0)
			c.material_override = m
			# Trümmer fliegen aus dem Rahmen des heilen Netzes.
			c.extra_cull_margin = 6.0
			r.mats.append(m)
			_worn.append(weakref(m))
	var at := PackedVector4Array()
	var from := PackedVector4Array()
	for h: Array in r.hits:
		at.append(Vector4(h[0].x, h[0].y, h[0].z, h[1]))
		from.append(Vector4(h[2].x, h[2].y, h[2].z, h[3]))
	at.resize(HITS)
	from.resize(HITS)
	var last: Array = r.hits[-1]
	for m: ShaderMaterial in r.mats:
		m.set_shader_parameter("hits", r.hits.size())
		m.set_shader_parameter("hit", at)
		m.set_shader_parameter("hit_from", from)
		m.set_shader_parameter("fall", Vector4(last[0].x, last[0].y, last[0].z, r.down if r.down >= 0.0 else 1e9))
		m.set_shader_parameter("blow", last[2] if last[2] != Vector3.ZERO else Vector3(0.01, 0, 0))
		m.set_shader_parameter("mend", r.mend_at if r.mend_at >= 0.0 else 1e9)


var _worn: Array[WeakRef] = []


## Beschädigtes wird vor der Figur genauso durchsichtig wie Heiles.
func see(at: Vector3) -> void:
	var i := 0
	while i < _worn.size():
		var m: ShaderMaterial = _worn[i].get_ref()
		if m == null:
			_worn[i] = _worn[-1]
			_worn.pop_back()
			continue
		m.set_shader_parameter("hero", at)
		i += 1


## Lampen, Flammen und Lichthöfe, die getroffen sind, gehen aus.
func _lights(r: Ruin) -> void:
	for c in r.node.get_children():
		if not c is Node3D or c.name == &"solid" or String(c.name).begins_with("leaf_"):
			continue
		var out := r.down >= 0.0
		if not out and (c is OmniLight3D or c is MeshInstance3D):
			for h: Array in r.hits:
				if c.position.distance_to(h[0]) < h[1] * 1.2:
					out = true
		if not out and c is MultiMeshInstance3D and r.tough < r.full * 0.45:
			out = true
		if out:
			c.visible = false


func _noise(at: Vector3, gone: bool, r: Ruin) -> void:
	if _booms > 2:
		return
	_booms += 1
	var big := clampf(r.full / 8.0, 0.1, 1.0)
	var far := View.cam.cam.global_position.distance_to(at)
	if far < 40.0:
		Sfx.play("explosion" if gone and big > 0.2 else "hit", clampf(1.05 - big * 0.5 + randf() * 0.15, 0.4, 1.3))
	if gone and far < 30.0:
		GameFeel.shake(2.0 + 7.0 * big * (1.0 - far / 30.0))


func _process(_delta: float) -> void:
	_booms = maxi(0, _booms - 1) if Engine.get_process_frames() % 6 == 0 else _booms
	for i in range(_late.size() - 1, -1, -1):
		if look.clock >= _late[i][0]:
			var job: Callable = _late[i][1]
			_late.remove_at(i)
			job.call()
	for i in range(_mending.size() - 1, -1, -1):
		var r := _mending[i]
		if not is_instance_valid(r.node):
			_mending.remove_at(i)
		elif look.clock >= r.mend_at + _mend_time(r):
			_mending.remove_at(i)
			_whole(r)


## Bis alle Stücke wieder sitzen (der Shader läuft dreimal so schnell zurück).
func _mend_time(r: Ruin) -> float:
	return (r.mend_at - r.down) / 3.0 + 0.2


func _whole(r: Ruin) -> void:
	r.tough = r.full
	r.hits.clear()
	r.down = -1.0
	r.mend_at = -1.0
	r.from.clear()
	r.mats.clear()
	for c in r.node.get_children():
		if c is Node3D:
			c.visible = true
		if c is MeshInstance3D and c.name == &"solid":
			c.material_override = look.solid
	if r.on_back.is_valid():
		r.on_back.call()
