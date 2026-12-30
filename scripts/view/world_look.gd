class_name WorldLook
extends Node3D
## Die Landschaft um den Weg: Himmel und Horizont aus den gemalten Kulissen des
## 2D-Spiels, der Boden als Körper, Plattformen, und zu beiden Seiten Häuser,
## Mauern, Bäume, Schiffe oder Trümmer der Region. Gebaut wird stückweise, was
## in der Nähe der Kamera liegt.

const S := Sketch.S
const HALF := Deep.HALF
const CHUNK := 640.0
const NEAR := 3000.0
const Backdrop := preload("res://scripts/world/backdrop_art.gd")
const RoomArt := preload("res://scripts/world/room_art.gd")

## Licht je Region: [Sonne, Stärke, Richtung (woher), Schattenfarbe, Nebel, Nebeldichte]
const LIGHT := {
	"roofs": [Color(1.0, 0.80, 0.66), 1.35, Vector3(-0.5, 0.75, -0.6), Color(0.62, 0.52, 0.72), Color(0.36, 0.16, 0.20), 0.006],
	"masts": [Color(0.72, 0.86, 1.0), 1.25, Vector3(-0.4, 0.8, -0.6), Color(0.60, 0.74, 0.86), Color(0.20, 0.36, 0.44), 0.009],
	"towers": [Color(1.0, 0.88, 0.66), 1.45, Vector3(-0.6, 0.6, -0.55), Color(0.72, 0.56, 0.60), Color(0.80, 0.48, 0.26), 0.005],
	"pines": [Color(1.0, 0.96, 0.74), 1.4, Vector3(-0.45, 0.85, -0.4), Color(0.62, 0.78, 0.70), Color(0.32, 0.48, 0.36), 0.009],
	"ruins": [Color(0.86, 0.72, 1.0), 1.3, Vector3(-0.3, 0.8, -0.6), Color(0.66, 0.52, 0.90), Color(0.20, 0.08, 0.32), 0.006],
}

var solid: ShaderMaterial
var light: ShaderMaterial
var glow: ShaderMaterial
var terrain := {}
var water: ShaderMaterial

var scenery: Scenery

var _env: Environment
var _sun: DirectionalLight3D
var _far: Node3D              # geht mit der Kamera mit
var _land: Node3D
var _todo: Array = []         # [x, Aufruf]
var _stage: Node2D
var _art: RegionArt
var _sky := "roofs"
var _warped := false
var _layered := false
var _theme := {}
var _sun_full := 1.0
var _wide := 60.0             # m, wie weit der Boden zu den Seiten reicht


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	solid = ShaderMaterial.new()
	solid.shader = preload("res://assets/shaders/shape.gdshader")
	light = ShaderMaterial.new()
	light.shader = preload("res://assets/shaders/shape_light.gdshader")
	glow = ShaderMaterial.new()
	glow.shader = preload("res://assets/shaders/glow.gdshader")
	water = ShaderMaterial.new()
	water.shader = preload("res://assets/shaders/water.gdshader")
	scenery = Scenery.new(self)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.4, 0.4, 0.5)
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.45
	_env.glow_bloom = 0.03
	_env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 0.7
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 42.0
	add_child(_sun)


## Fürs Handy. 1: ohne Leuchten um helle Stellen, Schatten nur in der Nähe,
## 2: auch ohne Schatten.
func save(step: int) -> void:
	_env.glow_enabled = false
	_sun.directional_shadow_max_distance = 26.0
	_sun.shadow_enabled = step < 2


func _process(delta: float) -> void:
	_dim(delta)
	_see_through()
	if _far == null or not is_instance_valid(View.cam):
		return
	var eye := View.cam.cam.global_position
	_far.position = Vector3(eye.x, _far.position.y, eye.z * 0.5)
	_far.scale.y = -1.0 if MapGen.upside != null else 1.0
	# Zwei Stücke pro Bild, die nächsten zuerst.
	var x := eye.x / S
	for i in 2:
		if _todo.is_empty():
			return
		var best := 0
		for k in _todo.size():
			if absf(_todo[k][0] - x) < absf(_todo[best][0] - x):
				best = k
		if absf(_todo[best][0] - x) > NEAR and View.main:
			return
		var job: Array = _todo[best]
		_todo.remove_at(best)
		if is_instance_valid(_stage):
			job[1].call()


## Was der Kamera die Sicht auf die Figur nimmt, wird durchsichtig.
## Wie dunkel es gerade ist (map_zone.gd, "dark").
var night := 0.0
var _night_now := -1.0


func _dim(delta: float) -> void:
	var k := move_toward(maxf(_night_now, 0.0), night, delta * 1.2)
	if k == _night_now:
		return
	_night_now = k
	RenderingServer.global_shader_parameter_set("night", k)
	_sun.light_energy = _sun_full * (1.0 - k * 0.97)
	_env.fog_light_energy = 1.0 - k * 0.95


func _see_through() -> void:
	if not is_instance_valid(View.player) or not is_instance_valid(View.cam):
		return
	var p := View.player
	var at := Vector3(p.global_position.x, -p.global_position.y + 50.0, p.depth) * S
	solid.set_shader_parameter("hero", at)
	for m: ShaderMaterial in terrain.values():
		m.set_shader_parameter("hero", at)
	var shapes := Sketch._mat(0)
	shapes.set_shader_parameter("hero", at)
	shapes.next_pass.set_shader_parameter("hero", at)


## Die Höhe des offenen Landes neben dem Weg: der Boden, der dem Anfang der
## Karte am nächsten liegt. Tieferes liegt in der Erde, Höheres führt darüber.
func surface(x: float) -> float:
	var y0 := float(MapGen.current.get("start", Vector2.ZERO).y)
	var best := INF
	for g: Dictionary in _stage._ground:
		if g.x0 - 40.0 <= x and g.x1 + 40.0 >= x and not g.has("own") and absf(g.y - y0) < absf(best - y0):
			best = g.y
	if not is_finite(best) or absf(best - y0) > 500.0:
		return y0
	return best


func _lowest() -> float:
	var y := -INF
	for g: Dictionary in _stage._ground:
		y = maxf(y, g.y)
	return y


## Alles, was um diese Stelle herum steht, sofort (Bildschirmfotos).
func rush() -> void:
	var x := View.cam.focus_x()
	for job: Array in _todo.duplicate():
		if absf(job[0] - x) < NEAR:
			_todo.erase(job)
			job[1].call()


# ---------------------------------------------------------------------------
# Eine Stage aufbauen
# ---------------------------------------------------------------------------

func build(stage: Node2D, art: RegionArt) -> void:
	_stage = stage
	_art = art
	_theme = stage._theme
	_warped = stage._warped
	_layered = stage._layered
	_sky = String(_theme.get("skyline", "roofs"))
	_todo.clear()
	terrain.clear()
	if is_instance_valid(_land):
		_land.queue_free()
	_land = Node3D.new()
	add_child(_land)
	_wide = 60.0
	if _layered:
		_wide = (HALF + 130.0) * S
	elif _sky in ["masts", "ruins"]:
		_wide = (HALF + 70.0) * S
	scenery.warped = _warped
	_weather()
	_paint_far()
	var x0 := -200.0
	var i := 0
	while x0 < stage.length + 200.0:
		_todo.append([x0 + CHUNK * 0.5, _chunk.bind(i, x0, minf(x0 + CHUNK, stage.length + 200.0))])
		x0 += CHUNK
		i += 1
	for r: Dictionary in MapGen.current.get("rooms", []):
		_todo.append([r.rect.get_center().x, _room.bind(r)])


func _weather() -> void:
	var l: Array = LIGHT[_sky]
	var day := StageData.prologue
	_sun.light_color = l[0] if not _warped else Color(0.85, 0.6, 1.0)
	_sun_full = l[1] * (0.62 if day else 1.0)
	_sun.light_energy = _sun_full
	night = 0.0
	_night_now = -1.0
	_sun.look_at_from_position(l[2], Vector3.ZERO)
	var shade: Color = l[3]
	if _warped:
		shade = Color(0.52, 0.34, 0.72)
	shade = shade.lightened(0.14)
	solid.set_shader_parameter("shade", shade)
	solid.set_shader_parameter("lift", 0.12)
	Sketch._mat(0).set_shader_parameter("shade", shade.lerp(Color(0.6, 0.6, 0.7), 0.4))
	_env.fog_light_color = l[4] if not _warped else Color(0.13, 0.03, 0.2)
	if day:
		_env.fog_light_color = Color(0.62, 0.74, 0.62)
	_env.fog_density = l[5]
	_env.background_color = _env.fog_light_color
	var c: Color = Backdrop.SKY[_sky][3]
	water.set_shader_parameter("color", Color(Color(0.13, 0.35, 0.43).lerp(c, 0.15), 0.9))


## Schattenseite der Figuren: heller als die Landschaft, damit man sie sieht.
func figure_shade() -> Color:
	return _shade().lerp(Color(0.62, 0.62, 0.78), 0.45)


func _shade() -> Color:
	return solid.get_shader_parameter("shade")


func _ground_mat(theme: Dictionary, boards := false) -> ShaderMaterial:
	var key := [theme.ground, theme.edge, boards]
	if not terrain.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/terrain.gdshader")
		var g: Color = theme.ground
		var e: Color = theme.edge
		if StageData.prologue:
			g = Color(0.13, 0.22, 0.10)
			e = Color(0.34, 0.33, 0.22)
		m.set_shader_parameter("ground", g.lightened(0.10))
		m.set_shader_parameter("edge", e if not boards else Color(0.50, 0.40, 0.32))
		m.set_shader_parameter("shade", _shade())
		m.set_shader_parameter("path", HALF * S)
		m.set_shader_parameter("paved", 0.0 if String(theme.skyline) == "pines" else 1.0)
		m.set_shader_parameter("boards", 1.0 if boards else 0.0)
		if String(theme.skyline) == "ruins" or _warped:
			m.set_shader_parameter("spark", Color(0.42, 0.18, 0.75))
		terrain[key] = m
	return terrain[key]


# ---------------------------------------------------------------------------
# Himmel und Ferne
# ---------------------------------------------------------------------------

func _paint_far() -> void:
	if is_instance_valid(_far):
		_far.queue_free()
	_far = Node3D.new()
	add_child(_far)
	_far.position.y = -float(MapGen.current.get("start", Vector2.ZERO).y) * S
	var b := MeshBrush.new()
	var size := Vector2(5200, 1100)
	Backdrop.draw_sky(b, _sky, size, 900.0, _warped, StageData.prologue)
	b.tone(_tone.bind(true))
	_dome(b, size)
	var defs: Array = Backdrop.LAYERS[_sky]
	for i in defs.size():
		var m := MeshBrush.new()
		Backdrop.draw_layer(m, String(defs[i][0]))
		m.tone(_tone.bind(false))
		_ring(m, lerpf(170.0, 78.0, i / maxf(1.0, defs.size() - 1.0)), i)


func _tone(c: Color, sky: bool) -> Color:
	if StageData.prologue:
		return c if sky else Color(c.lerp(Color(0.72, 0.84, 0.7), 0.34).lightened(0.05), c.a)
	if _warped:
		var v := c.get_luminance()
		if sky:
			return Color(v * 0.42, v * 0.1, v * 0.55, c.a) if v < 0.75 else c
		return Color(0.1 + v * 0.75, 0.03 + v * 0.34, 0.17 + v * 0.95, c.a)
	match StoryData.act(GameState.stage):
		2:
			return Color(c.lerp(Color(c.get_luminance(), c.get_luminance() * 0.72, c.get_luminance() * 0.72), 0.4).darkened(0.14), c.a)
		3:
			return Color(c.lerp(Color(0.62, 0.72, 0.95), 0.14).lightened(0.05), c.a)
	return c


func _far_mat(prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/far.gdshader")
	m.render_priority = prio
	return m


## Der Himmel einmal rundherum; der Mond steht vorn über dem Weg.
func _dome(b: MeshBrush, size: Vector2) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var put := func(p: Vector2, col: Color) -> void:
		var a := (p.x / size.x - 0.75) * TAU + PI * 0.5
		var up := (900.0 - p.y) / 900.0 * 1.35
		var flat := cos(clampf(up, -1.5, 1.5))
		v.append(Vector3(sin(a) * flat, sin(up), -cos(a) * flat) * 210.0)
		c.append(col)
	_split(b, 130.0, put)
	_far.add_child(_plain(v, c, _far_mat(-40)))


## Eine Schicht der Kulisse als Ring um die Kamera.
func _ring(b: MeshBrush, r: float, i: int) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var turns := 2
	var k := TAU / (Backdrop.PERIOD * turns)
	var up := r * k
	for t in turns:
		var put := func(p: Vector2, col: Color) -> void:
			var a := (p.x + t * Backdrop.PERIOD) * k + i * 0.9
			var y := minf(p.y, Backdrop.GROUND + 420.0)
			v.append(Vector3(sin(a) * r, (Backdrop.GROUND - y) * up, -cos(a) * r))
			c.append(col)
		_split(b, 160.0, put)
	_far.add_child(_plain(v, c, _far_mat(-30 + i)))


## Dreiecke eines Pinsels, breite in Streifen geteilt, damit sie sich biegen.
func _split(b: MeshBrush, most: float, put: Callable) -> void:
	for i in range(0, b._idx.size(), 3):
		var q := [b._idx[i], b._idx[i + 1], b._idx[i + 2]]
		_cut([b._pts[q[0]], b._pts[q[1]], b._pts[q[2]]], [b._cols[q[0]], b._cols[q[1]], b._cols[q[2]]], most, put, 0)


func _cut(p: Array, c: Array, most: float, put: Callable, depth: int) -> void:
	var lo := minf(p[0].x, minf(p[1].x, p[2].x))
	var hi := maxf(p[0].x, maxf(p[1].x, p[2].x))
	if hi - lo <= most or depth > 6:
		for i in 3:
			put.call(p[i], c[i])
		return
	# Längste Kante (in x) halbieren.
	var e := 0
	for i in 3:
		if absf(p[i].x - p[(i + 1) % 3].x) > absf(p[e].x - p[(e + 1) % 3].x):
			e = i
	var f := (e + 1) % 3
	var g := (e + 2) % 3
	var m: Vector2 = (p[e] + p[f]) * 0.5
	var mc: Color = (c[e] as Color).lerp(c[f], 0.5)
	_cut([p[e], m, p[g]], [c[e], mc, c[g]], most, put, depth + 1)
	_cut([m, p[f], p[g]], [mc, c[f], c[g]], most, put, depth + 1)


func _plain(v: PackedVector3Array, c: PackedColorArray, m: Material) -> MeshInstance3D:
	var mi := SolidBrush._mesh(v, PackedVector3Array(), c, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 500.0
	return mi


# ---------------------------------------------------------------------------
# Ein Stück Weg
# ---------------------------------------------------------------------------

func _chunk(idx: int, x0: float, x1: float) -> void:
	var b := SolidBrush.new()
	_floor(x0, x1)
	_planks(b, x0, x1)
	_spots(b, x0, x1)
	_beside(x0, x1)
	_sides(b, idx, x0, x1)
	_blocks(b, x0, x1)
	_land.add_child(b.bake(solid, light, glow))


## Land zu beiden Seiten des Wegs, bis unter die tiefste Stelle der Karte: wo
## der Weg hinabführt, sind es die Wände.
func _beside(x0: float, x1: float) -> void:
	var sky := _region((x0 + x1) * 0.5)
	if not _layered or sky == "ruins" or _warped:
		return
	var sea := sky == "masts"
	var low := _lowest() + 500.0
	var a := x0
	while a < x1:
		var y := surface(a + 40.0)
		var e := a + 80.0
		while e < x1 and surface(e + 40.0) == y:
			e += 80.0
		e = minf(e, x1)
		_art._use((a + e) * 0.5, y)
		if not sea or low - y > 1100.0:
			var top := y + (170.0 if sea else 0.0)
			for s: float in [-1.0, 1.0]:
				var z0 := (HALF + 70.0) * S * s
				var z1 := 62.0 * s
				_box(Vector3(a * S, -low * S, minf(z0, z1)), Vector3(e * S, -top * S, maxf(z0, z1)), _ground_mat(_art._theme))
				if not sea:
					_grass_side(a * S, e * S, -y * S, s, _art._theme)
		if sea:
			for s: float in [-1.0, 1.0]:
				_sea(a, e, y + 95.0, s)
		a = e


func _region(x: float) -> String:
	_art._use(x, surface(x))
	return _art._sky


func _sea(a: float, e: float, y: float, s: float) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2((e - a) * S, 75.0)
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = water
	mi.position = Vector3((a + e) * 0.5 * S, -y * S, s * (37.5 + (HALF + 40.0) * S))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land.add_child(mi)


func _box(lo: Vector3, hi: Vector3, m: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = hi - lo
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	_land.add_child(mi)
	return mi


func _floor(x0: float, x1: float) -> void:
	for g: Dictionary in _stage._ground:
		if g.x1 <= x0 or g.x0 >= x1 or g.has("look") or g.has("own"):
			continue
		var a := maxf(g.x0, x0) * S
		var e := minf(g.x1, x1) * S
		var y := -float(g.y) * S
		var h: float = g.get("thick", 900.0) * S
		_art._use(maxf(g.x0, x0), g.y)
		var theme: Dictionary = _art._theme
		var sky := String(theme.skyline)
		var jetty := sky == "masts" and not _warped and float(g.x1) - float(g.x0) > 420.0 and not g.has("lid") and not g.has("skin")
		if g.has("skin"):
			theme = {"ground": Color(0.24, 0.20, 0.24), "edge": Color(0.52, 0.44, 0.42), "skyline": sky}
			if sky == "pines":
				theme.edge = Color(0.50, 0.40, 0.28)
		var half := _wide
		if jetty:
			half = (HALF + 26.0) * S
			_box(Vector3(a, y - 0.34, -half), Vector3(e, y, half), _ground_mat(theme, true))
			_jetty_posts(a, e, y, half)
			continue
		_box(Vector3(a, y - h, -half), Vector3(e, y, half), _ground_mat(theme, g.has("skin") and sky == "pines"))
		if not g.has("skin"):
			_grass(a, e, y, half, sky, theme)
	if _layered:
		for p: Dictionary in MapGen.current.pools:
			if p.x1 > x0 and p.x0 < x1:
				_pool(maxf(p.x0, x0), minf(p.x1, x1), float(p.y), String(p.look))
	else:
		_pits(x0, x1)


func _jetty_posts(a: float, e: float, y: float, half: float) -> void:
	var wood := SolidBrush.new()
	var x := ceilf(a / 3.2) * 3.2
	var c := Color(0.24, 0.18, 0.15)
	while x < e:
		for z: float in [-half + 0.2, half - 0.2]:
			wood.block(Vector3(x - 0.16, y - 5.0, z - 0.16), Vector3(x + 0.16, y + 0.55, z + 0.16), c.lightened(0.25), c)
		x += 3.2
	for z: float in [-half + 0.2, half - 0.2]:
		wood.block(Vector3(a, y + 0.36, z - 0.04), Vector3(e, y + 0.44, z + 0.04), Color(0.62, 0.52, 0.36), Color(0.5, 0.42, 0.3))
	_land.add_child(wood.bake(solid, light, null))


func _pits(x0: float, x1: float) -> void:
	var ground: Array = _stage._ground
	if _sky == "masts" and not _warped:
		var mid := MapGen.ground_at((x0 + x1) * 0.5)
		if not is_finite(mid):
			mid = float(MapGen.current.start.y)
		_sheet(x0 - 2.0, x1 + 2.0, mid + 90.0, 75.0, water)
		return
	for i in ground.size() - 1:
		var a: float = maxf(ground[i].x1, x0)
		var e: float = minf(ground[i + 1].x0, x1)
		if e > a + 1.0:
			_pool(a, e, maxf(ground[i].y, ground[i + 1].y) + 60.0, "")


func _pool(a: float, e: float, y: float, look: String) -> void:
	if look == "":
		look = "void" if _sky == "ruins" or _warped else ("water" if _sky == "masts" else "dark")
	match look:
		"none":
			return
		"water":
			_sheet(a, e, y - 20.0, _wide, water)
		_:
			# Nebel, der nach unten dichter wird.
			var c := Color(0.45, 0.16, 0.75) if look == "void" else Color(0.02, 0.015, 0.035)
			for k in 6:
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(c, 0.16 + 0.12 * k)
				_sheet(a, e, y + 40.0 + k * 70.0, _wide, m)


func _sheet(a: float, e: float, y: float, half: float, m: Material) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2((e - a) * S, half * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = m
	mi.position = Vector3((a + e) * 0.5 * S, -y * S, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land.add_child(mi)


static var _tuft: ArrayMesh


func _grass_side(a: float, e: float, y: float, s: float, theme: Dictionary) -> void:
	_grass(a, e, y, 14.0, String(theme.skyline), theme, s)


## Halme, Kristalle: viele kleine Büschel, am Weg weniger.
func _grass(a: float, e: float, y: float, half: float, sky: String, theme: Dictionary, only := 0.0) -> void:
	if sky == "masts":
		return
	if _tuft == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 5:
			var r := k * 1.3
			var d := Vector3(cos(r), 0, sin(r))
			var side := Vector3(-d.z, 0, d.x) * 0.035
			for v: Vector3 in [d * 0.06 - side, d * 0.06 + side, d * 0.16 + Vector3(0, 0.28 + 0.05 * (k % 3), 0)]:
				st.set_normal(Vector3.UP)
				st.set_color(Color.WHITE)
				st.add_vertex(v)
		_tuft = st.commit()
	var col := Color(0.4, 0.62, 0.28)
	var per := 9.0
	match sky:
		"ruins":
			col = Color(0.72, 0.5, 1.0)
			per = 1.2
		"roofs":
			col = Color(theme.edge).lightened(0.12)
			per = 2.4
		"towers":
			col = Color(0.78, 0.62, 0.36)
			per = 1.6
	if _warped:
		col = Color(theme.edge)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a * 91.0) + int(y * 7.0)
	var wide := minf(half, 16.0)
	var n := int((e - a) * per)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft
	mm.instance_count = n
	for i in n:
		var z := rng.randf_range(-wide, wide)
		if only != 0.0:
			z = only * rng.randf_range((HALF + 75.0) * S, wide)
		elif absf(z) < HALF * S * 0.9 and rng.randf() < 0.65:
			z = signf(z) * rng.randf_range(HALF * S * 0.95, wide)
		var s := rng.randf_range(0.6, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.2), s)), Vector3(rng.randf_range(a, e), y, z)))
		mm.set_instance_color(i, col.darkened(rng.randf() * 0.4))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = solid
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land.add_child(inst)


# ---------------------------------------------------------------------------
# Plattformen
# ---------------------------------------------------------------------------

func _planks(b: SolidBrush, x0: float, x1: float) -> void:
	for i in _stage.platforms.size():
		var r: Rect2 = _stage.platforms[i]
		if r.position.x >= x0 and r.position.x < x1 and not _art._groups.has(i):
			plank(b, i, r)


## Eine Plattform: die gemalte Oberkante, PLANK nach beiden Seiten, dazu
## Stützen an den Ecken.
func plank(b: SolidBrush, i: int, r: Rect2) -> void:
	var kind: String = _stage._kinds[i] if i < _stage._kinds.size() else "plat"
	if kind.begins_with("crumble"):
		return
	_art._use(r.position.x, r.position.y)
	var base: float = _art._support_y(i, r)
	if kind not in ["plank", "stone", "island", "deck", "shade", "branch"] and is_finite(base):
		scenery.deck(b, _art._sky, r.get_center().x * S, -r.position.y * S, r.size.x * S, (base - r.position.y) * S, Deep.PLANK * S, i)
		b.at = Transform3D.IDENTITY
		return
	var m := MeshBrush.new()
	_art._ci = m
	_art._platform(i, r, _art._rng(i, 7))
	b.at = Transform3D.IDENTITY
	b.origin = Vector2.ZERO
	b.half = Deep.PLANK
	b.add(m)
	b.half = 0.0


## Mauern und Felsen, die den Weg füllen (Karten mit Stockwerken).
func _blocks(b: SolidBrush, x0: float, x1: float) -> void:
	if not _layered:
		return
	for o: Dictionary in MapGen.current.get("blocks", []):
		var r: Rect2 = o.rect
		if r.end.x <= x0 or r.position.x >= x1:
			continue
		_art._use(r.position.x, r.get_center().y)
		var m := MeshBrush.new()
		RoomArt.solid(m, r, o.look, _art._theme.ground, x0, x1)
		b.at = Transform3D.IDENTITY
		b.origin = Vector2.ZERO
		b.half = _wide / S
		b.add(m)
		b.half = 0.0


# ---------------------------------------------------------------------------
# Was neben dem Weg steht
# ---------------------------------------------------------------------------

func _stand(b: SolidBrush, x: float, y: float, z: float, yaw: float, k: float, paint: Callable) -> void:
	var m := MeshBrush.new()
	_art._ci = m
	paint.call(m)
	b.at = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), Vector3(x * S, -y * S, z * S))
	b.origin = Vector2.ZERO
	b.add(m)


func _free(x: float, w: float) -> float:
	if _layered:
		var h := surface(x)
		return h if h == surface(x - w) and h == surface(x + w) else INF
	var y := MapGen.ground_at(x)
	if not is_finite(y) or not is_equal_approx(y, MapGen.floor_at(x - w)) or not is_equal_approx(y, MapGen.floor_at(x + w)):
		return INF
	return y


func _sides(b: SolidBrush, idx: int, x0: float, x1: float) -> void:
	var rng := _art._rng(idx, 5)
	_art._use((x0 + x1) * 0.5, surface((x0 + x1) * 0.5) if _layered else 0.0)
	var sky := _art._sky
	for side: float in [-1.0, 1.0]:
		var face := 0.0 if side < 0.0 else PI
		match sky:
			"roofs":
				_edge(["crates", "lantern", "crates", "cart", "well"], x0, x1, side, rng, 420.0)
				_row("house", 8, x0, x1, side, HALF + 260.0, 330.0, 90.0, rng)
				_row("house_far", 6, x0, x1, side, HALF + 660.0, 440.0, 80.0, rng)
				_row("house_far", 6, x0, x1, side, HALF + 1050.0, 460.0, 160.0, rng)
				_fence_line(x0, x1, side, rng)
				if idx % 3 == 1 and side > 0.0:
					var gx := (x0 + x1) * 0.5
					var y := _free(gx, 60.0)
					if is_finite(y) and _open_above(gx, y):
						if is_finite(MapGen.ground_at(gx, y)):
							scenery.put(_land, "gate", 0, Vector3(gx, -y, 0) * S)
			"towers":
				_edge(["pots", "brazier", "palm", "sun_banner", "crates", "palm"], x0, x1, side, rng, 380.0)
				_row("clay_house", 9, x0, x1, side, HALF + 270.0, 330.0, 110.0, rng)
				_row("fort", 7, x0, x1, side, HALF + 720.0, 460.0, 170.0, rng)
				_row("fort", 7, x0, x1, side, HALF + 1200.0, 480.0, 260.0, rng)
			"pines":
				_edge(["fern", "boulder", "lantern_moss", "fern", "boulder", "fern"], x0, x1, side, rng, 230.0)
				for k in 13:
					var x := rng.randf_range(x0, x1)
					var y := _free(x, 20.0)
					if is_finite(y):
						var far := rng.randf()
						tree(b, Vector3(x, y, side * (HALF + 95.0 + far * far * 1500.0)), rng.randf_range(0.8, 1.5), rng)
				if (idx + int(side > 0.0) * 2) % 4 == 0:
					var x := rng.randf_range(x0 + 160.0, x1 - 160.0)
					var y := _free(x, 180.0)
					if is_finite(y):
						scenery.put(_land, "temple", rng.randi() % 4, Vector3(x, -y, side * (HALF + 300.0)) * S, face)
				elif rng.randf() < 0.4:
					var x := rng.randf_range(x0 + 100.0, x1 - 100.0)
					var y := _free(x, 90.0)
					if is_finite(y):
						scenery.put(_land, "torii", rng.randi() % 2, Vector3(x, -y, side * (HALF + 130.0)) * S, face)
			"masts":
				_edge(["crates", "harbor_lamp", "nets", "ropes", "crates"], x0, x1, side, rng, 340.0, -22.0)
				var x := rng.randf_range(x0, x1)
				var sea := _level(x) + 100.0
				if (idx + int(side > 0.0)) % 2 == 0:
					ship(b, x, sea, side * (HALF + rng.randf_range(260.0, 900.0)), rng)
				else:
					scenery.put(_land, "warehouse", rng.randi() % 6, Vector3(x, -sea + 100.0, side * (HALF + 330.0)) * S, face)
				for k in 3:
					x = rng.randf_range(x0, x1)
					var y := _level(x) + 100.0
					var z := side * (HALF + rng.randf_range(90.0, 420.0))
					var c := _art._void(Color(0.34, 0.27, 0.23))
					b.at = Transform3D.IDENTITY
					var h := rng.randf_range(1.2, 3.0)
					b.block(Vector3(x * S - 0.15, -y * S - 1.0, z * S - 0.15), Vector3(x * S + 0.15, -y * S + h, z * S + 0.15), c.lightened(0.3), c)
			_:
				_edge(["crystals", "column", "crystals", "void_arch", "column"], x0, x1, side, rng, 330.0, 12.0)
				for k in 5:
					var x := rng.randf_range(x0, x1)
					var y := _level(x) + rng.randf_range(-420.0, 260.0)
					scenery.put(_land, "island", rng.randi() % 8, Vector3(x, -y, side * (HALF + rng.randf_range(330.0, 1500.0))) * S, rng.randf() * TAU, rng.randf_range(0.7, 1.3))


## Trägt der Steg hier auch an der Seite (kein Schiff, keine Lücke)?
func _solid_deck(x: float, y: float) -> bool:
	for g: Dictionary in _stage._ground:
		if g.y == y and g.x0 < x - 60.0 and g.x1 > x + 60.0 and not g.has("own") and not g.has("look"):
			return true
	return false


func _level(x: float) -> float:
	return surface(x) if _layered else MapGen.floor_at(x)


## Ist über dem Weg Platz für ein Tor?
func _open_above(x: float, y: float) -> bool:
	for r: Rect2 in _stage.platforms + (MapGen.current.get("blocks", []) as Array).map(func(o: Dictionary) -> Rect2: return o.rect) + (MapGen.current.get("rooms", []) as Array).map(func(o: Dictionary) -> Rect2: return o.rect):
		if r.position.x < x + 60.0 and r.end.x > x - 60.0 and r.position.y < y and r.position.y > y - 420.0:
			return false
	return true


## Kleines am Wegrand, alle `gap` px etwas.
func _edge(kinds: Array, x0: float, x1: float, side: float, rng: RandomNumberGenerator, gap: float, off := 0.0) -> void:
	var x := x0 + rng.randf_range(0.2, 0.8) * gap
	while x < x1:
		var y := _free(x, 70.0)
		if off < 0.0 and not _solid_deck(x, y):
			y = INF
		if is_finite(y):
			var kind: String = kinds[rng.randi() % kinds.size()]
			var n := rng.randi() % 6
			var yaw := rng.randf_range(-0.4, 0.4) + (0.0 if side < 0.0 else PI)
			if kind == "lantern_moss":
				kind = "lantern"
				n = 10
			elif kind == "lantern":
				n = 0
				yaw = 0.0
			scenery.put(_land, kind, n, Vector3(x, -y, side * (HALF + 48.0 + off)) * S, yaw)
		x += gap * rng.randf_range(0.7, 1.3)


func _row(kind: String, variants: int, x0: float, x1: float, side: float, z: float, w: float, gap: float, rng: RandomNumberGenerator) -> void:
	var x := x0 + rng.randf_range(0.0, gap)
	while x + w * 0.4 < x1:
		var y := _free(x + w * 0.5, w * 0.35)
		if is_finite(y):
			scenery.put(_land, kind, rng.randi() % variants, Vector3(x + w * 0.5, -y, side * (z + rng.randf_range(0.0, 40.0))) * S, (0.0 if side < 0.0 else PI) + rng.randf_range(-0.07, 0.07))
		x += w + rng.randf_range(0.2, 1.0) * gap


func _fence_line(x0: float, x1: float, side: float, rng: RandomNumberGenerator) -> void:
	var x := x0 + 105.0
	while x < x1:
		var y := _free(x, 105.0)
		if is_finite(y) and rng.randf() < 0.72:
			scenery.put(_land, "fence", rng.randi() % 5, Vector3(x, -y, side * (HALF + 92.0)) * S)
		x += 210.0


## Satteldach (px, y nach oben) mit geschwungener Traufe.
func roof(b: SolidBrush, lo: Vector3, hi: Vector3, c: Color) -> void:
	var n := 5
	var mid := (lo.z + hi.z) * 0.5
	var hz := (hi.z - lo.z) * 0.5
	for side: float in [-1.0, 1.0]:
		for i in n:
			var a := i / float(n)
			var e := (i + 1) / float(n)
			var ya := lerpf(lo.y, hi.y, pow(a, 1.5))
			var ye := lerpf(lo.y, hi.y, pow(e, 1.5))
			var za := mid + side * hz * (1.0 - a)
			var ze := mid + side * hz * (1.0 - e)
			var q := [Vector3(lo.x, ya, za), Vector3(hi.x, ya, za), Vector3(hi.x, ye, ze), Vector3(lo.x, ye, ze)]
			var col := c.lightened(0.05 * (i % 2))
			for v in 4:
				q[v] = b.at * (q[v] * S)
			if side > 0.0:
				b._t(q[0], q[2], q[1], col, col, col)
				b._t(q[0], q[3], q[2], col, col, col)
			else:
				b._t(q[0], q[1], q[2], col, col, col)
				b._t(q[0], q[2], q[3], col, col, col)
			# Giebel
			for gx: float in [lo.x + 22.0, hi.x - 22.0]:
				var p := [Vector3(gx, ya, za), Vector3(gx, ye, ze), Vector3(gx, lo.y, ze), Vector3(gx, lo.y, za)]
				for v in 4:
					p[v] = b.at * (p[v] * S)
				var gc := c.lightened(0.08)
				for s in 2:
					b._t(p[0], p[1 + s], p[2 - s], gc, gc, gc)
					b._t(p[0], p[2 + s], p[3 - s], gc, gc, gc)
	b.block(Vector3(lo.x - 6.0, hi.y - 5.0, mid - 7.0) * S, Vector3(hi.x + 6.0, hi.y + 7.0, mid + 7.0) * S, c.lightened(0.3), c.lightened(0.2))


static var _cone: PackedVector3Array
static var _blob: PackedVector3Array


static func _faces(m: PrimitiveMesh) -> PackedVector3Array:
	return m.get_faces()


## Ein Waldriese: Stamm und mehrere Kronenschichten.
func tree(b: SolidBrush, at: Vector3, k: float, rng: RandomNumberGenerator) -> void:
	if _cone.is_empty():
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 9
		c.rings = 1
		_cone = c.get_faces()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 9
		s.rings = 4
		_blob = s.get_faces()
	var foot := Vector3(at.x * S, -at.y * S, at.z * S)
	var bark := _art._void(Color(0.30, 0.22, 0.16))
	var h := rng.randf_range(7.0, 11.0) * k
	b.at = Transform3D.IDENTITY
	b.body(_cone, bark, Transform3D(Basis.from_scale(Vector3(0.42 * k, h * 1.05, 0.42 * k)), foot + Vector3(0, h * 0.52, 0)))
	var leaf := _art._void(Color(0.17, 0.36, 0.20).lerp(Color(0.38, 0.52, 0.22), rng.randf() * 0.7))
	if rng.randf() < 0.6:
		for i in 4:
			var r := (2.5 - i * 0.48) * k
			var y := h * (0.36 + i * 0.17)
			b.body(_cone, leaf.lightened(i * 0.05), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, 2.7 * k, r)), foot + Vector3(0, y + 1.1 * k, 0)), 0.25)
	else:
		for i in 5:
			var a := rng.randf() * TAU
			var r := rng.randf_range(1.1, 1.9) * k
			var off := Vector3(cos(a), 0, sin(a)) * (0.9 * k if i > 0 else 0.0)
			b.body(_blob, leaf.lightened(rng.randf() * 0.12), Transform3D(Basis.from_scale(Vector3(r, r * 0.75, r)), foot + off + Vector3(0, h * rng.randf_range(0.6, 0.95), 0)), 0.22)


## Ein Schiff vor Anker neben dem Steg.
func ship(b: SolidBrush, x: float, y: float, z: float, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(260.0, 460.0)
	var yaw := rng.randf_range(-0.35, 0.35) + (PI if rng.randf() < 0.5 else 0.0)
	var r := Rect2(-w * 0.5, -120.0, w, 20.0)
	var seed_v := rng.randi_range(0, 900)
	var m := MeshBrush.new()
	_art._ci = m
	_art._hull(r, 20.0, seed_v)
	_art._deck(r)
	b.at = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, -y, z) * S)
	b.origin = Vector2.ZERO
	b.half = 58.0
	b.add(m)
	b.half = 0.0
	for mx: float in ([-0.22, 0.24] if w > 340.0 else [0.0]):
		var mm := MeshBrush.new()
		_art._ci = mm
		var top := rng.randf_range(300.0, 420.0)
		_art._mast(Rect2(w * mx - 60.0, -top - 120.0, 120.0, 16.0), -120.0)
		b.add(mm)


func _spots(b: SolidBrush, x0: float, x1: float) -> void:
	for s: Dictionary in _art._spots:
		if s.x < x0 or s.x >= x1:
			continue
		_art._use(s.x, s.y)
		var rng := RandomNumberGenerator.new()
		rng.seed = s.seed
		var side := 1.0 if int(s.seed) % 2 == 0 else -1.0
		var sky := _art._sky
		if s.big:
			_stand(b, s.x, s.y, side * (HALF + 78.0), 0.0, 0.85, func(_m: MeshBrush) -> void: _art._structure(sky, Vector2(-90, 0), rng, _art._theme.ground, _art._theme.edge))
		else:
			_stand(b, s.x, s.y, side * (HALF + 40.0), rng.randf_range(-0.4, 0.4), 0.9, func(_m: MeshBrush) -> void: _art._prop(sky, Vector2.ZERO, rng, _art._theme.ground, _art._theme.edge))


# ---------------------------------------------------------------------------
# Räume und fertige Bilder
# ---------------------------------------------------------------------------

## Ein Innenraum: die gemalte Rückwand steht zu beiden Seiten.
func _room(r: Dictionary) -> void:
	var m := MeshBrush.new()
	RoomArt.wall(m, r.rect, r.style, _warped)
	_land.add_child(walls(m))


func walls(m: MeshBrush, out := 12.0, sides := [-1.0, 1.0]) -> Node3D:
	var b := SolidBrush.new()
	for side: float in sides:
		b.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, side * (HALF + out + 30.0) * S))
		b.most = 26.0
		b.add(m)
	return b.bake(solid, light, glow)


## Was ein Knoten mit MeshBrush.commit() abgibt. `relief` am Knoten sagt, wie:
##   ""       ein Körper in der Mitte des Wegs
##   "walls"  Wände zu beiden Seiten, "left": nur links
##   "wide"   so breit wie der Weg
## `half`: feste halbe Dicke, `most`: höchstens so dick.
func relief(n: Node2D, brush: MeshBrush) -> void:
	var how: String = n.get_meta("relief", "")
	var out: Node3D
	if how == "walls" or how == "left":
		out = walls(brush, 12.0, [-1.0, 1.0] if how == "walls" else [-1.0])
	elif how == "none":
		return
	else:
		var b := SolidBrush.new()
		b.half = float(n.get_meta("half", 0.0 if how != "wide" else HALF + 14.0))
		b.most = float(n.get_meta("most", 60.0))
		b.add(brush)
		out = b.bake(solid, light, glow)
	n.sketch.hold(out)
