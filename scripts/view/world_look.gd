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

## Licht je Region.
##   sun: Farbe, power: Stärke, from: woher, sky: Himmel (siehe sky.gdshader),
##   air: Farbe der Luft, fog: Dichte, far: Berge [unten, oben, Dunst, Höhe in m]
const LIGHT := {
	"roofs": {"sun": Color(1.0, 0.74, 0.52), "power": 2.9, "from": Vector3(-0.62, 0.36, -0.55), "air": Color(0.50, 0.34, 0.30), "fog": 0.0075, "ambient": 1.7,
		"sky": {"zenith": Color(0.24, 0.27, 0.44), "horizon": Color(0.90, 0.54, 0.36), "below": Color(0.20, 0.11, 0.10), "cloud_lit": Color(1.0, 0.62, 0.42), "cloud_dark": Color(0.30, 0.24, 0.28), "cover": 0.62, "disc": Color(1.0, 0.70, 0.42, 1.0), "disc_size": 0.028, "stars": 0.25},
		"far": [Color(0.20, 0.16, 0.13), Color(0.32, 0.24, 0.22), Color(0.60, 0.32, 0.25), 58.0], "lamps": Color(1.0, 0.45, 0.15, 1.0)},
	"masts": {"sun": Color(0.92, 0.93, 0.92), "power": 2.2, "from": Vector3(-0.35, 0.55, -0.62), "air": Color(0.50, 0.60, 0.66), "fog": 0.0085, "ambient": 1.1,
		"sky": {"zenith": Color(0.28, 0.42, 0.56), "horizon": Color(0.76, 0.80, 0.80), "below": Color(0.22, 0.32, 0.36), "cloud_lit": Color(0.96, 0.93, 0.88), "cloud_dark": Color(0.40, 0.46, 0.52), "cover": 0.66, "disc": Color(1.0, 0.95, 0.85, 0.6), "disc_size": 0.022},
		"far": [Color(0.24, 0.30, 0.22), Color(0.36, 0.37, 0.38), Color(0.66, 0.72, 0.75), 46.0]},
	"towers": {"sun": Color(1.0, 0.86, 0.62), "power": 3.3, "from": Vector3(-0.55, 0.52, -0.5), "air": Color(0.80, 0.62, 0.42), "fog": 0.0055, "ambient": 1.0,
		"sky": {"zenith": Color(0.12, 0.38, 0.78), "horizon": Color(0.86, 0.80, 0.68), "below": Color(0.55, 0.42, 0.28), "cloud_lit": Color(1.0, 0.92, 0.80), "cloud_dark": Color(0.62, 0.52, 0.50), "cover": 0.42, "disc": Color(1.0, 0.93, 0.78, 1.0), "disc_size": 0.026},
		"far": [Color(0.72, 0.54, 0.34), Color(0.62, 0.42, 0.28), Color(0.88, 0.72, 0.54), 52.0]},
	"pines": {"sun": Color(1.0, 0.93, 0.74), "power": 2.8, "from": Vector3(-0.5, 0.62, -0.42), "air": Color(0.56, 0.66, 0.58), "fog": 0.011, "ambient": 1.15,
		"sky": {"zenith": Color(0.30, 0.50, 0.68), "horizon": Color(0.82, 0.87, 0.80), "below": Color(0.22, 0.28, 0.18), "cloud_lit": Color(1.0, 0.97, 0.90), "cloud_dark": Color(0.55, 0.60, 0.62), "cover": 0.52, "disc": Color(1.0, 0.97, 0.86, 1.0), "disc_size": 0.024},
		"far": [Color(0.13, 0.22, 0.11), Color(0.30, 0.32, 0.29), Color(0.66, 0.75, 0.72), 74.0]},
	"ruins": {"sun": Color(0.76, 0.66, 1.0), "power": 2.1, "from": Vector3(-0.4, 0.6, -0.55), "air": Color(0.22, 0.12, 0.36), "fog": 0.007, "ambient": 1.7,
		"sky": {"zenith": Color(0.10, 0.06, 0.22), "horizon": Color(0.32, 0.15, 0.48), "below": Color(0.05, 0.02, 0.11), "cloud_lit": Color(0.62, 0.36, 0.86), "cloud_dark": Color(0.13, 0.07, 0.24), "cover": 0.40, "disc": Color(0.85, 0.80, 1.0, 1.0), "disc_size": 0.055, "stars": 1.0, "rift": 1.0},
		"far": []},
}
## Der Boden je Region: Weg, daneben, Bewuchs (Alpha: wie viel), Pfützen.
const GROUND := {
	"roofs": [Surfaces.PAVING, Surfaces.DIRT, Color(0.27, 0.27, 0.13, 0.42), 0.75],
	"masts": [Surfaces.PAVING, Surfaces.DIRT, Color(0.24, 0.30, 0.16, 0.45), 0.8],
	"towers": [Surfaces.PAVING, Surfaces.SAND, Color(0.52, 0.45, 0.22, 0.16), 0.0],
	"pines": [Surfaces.DIRT, Surfaces.DIRT, Color(0.22, 0.31, 0.10, 1.0), 0.35],
	"ruins": [Surfaces.PAVING, Surfaces.ROCK, Color(0.34, 0.22, 0.52, 0.32), 0.0],
}

## Volle Pracht (PC), sonst sparsam (Handy).
static var fine := true
var solid: ShaderMaterial
var light: ShaderMaterial
var glow: ShaderMaterial
var terrain := {}
var water: ShaderMaterial

var scenery: Scenery
var ruins: Ruins

## Laub: Name der Karte -> Material.
var leaf := {}
var _sky_mat: ShaderMaterial
var _ambient := 1.0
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
	fine = not OS.has_feature("mobile")
	if not fine:
		SolidBrush.shard = 1.9
		SolidBrush.deep_shards = false
	if not fine:
		Surfaces.start(512)
	Surfaces.ready()
	solid = ShaderMaterial.new()
	solid.shader = preload("res://assets/shaders/shape_brush.gdshader")
	light = ShaderMaterial.new()
	light.shader = preload("res://assets/shaders/shape_light.gdshader")
	glow = ShaderMaterial.new()
	glow.shader = preload("res://assets/shaders/glow.gdshader")
	water = ShaderMaterial.new()
	water.shader = preload("res://assets/shaders/water.gdshader")
	for n: String in ["leaves", "needles", "fern", "blades"]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/foliage.gdshader")
		m.set_shader_parameter("card", load("res://assets/surfaces/%s.webp" % n))
		leaf[n] = m
	ruins = Ruins.new(self)
	add_child(ruins)
	scenery = Scenery.new(self)
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = preload("res://assets/shaders/sky.gdshader")
	_sky_mat.set_shader_parameter("grain_tex", load("res://assets/surfaces/grain.png"))
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if fine else Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env = Environment.new()
	_env.sky = sky
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.15
	_env.tonemap_white = 6.0
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.0
	_env.fog_aerial_perspective = 0.35
	_env.fog_sun_scatter = 0.25
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_strength = 1.05
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 1.15
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if not fine else Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.10
	_env.adjustment_saturation = 1.18
	if fine:
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		_env.glow_intensity = 0.45
		_env.ssao_enabled = true
		_env.ssao_radius = 1.1
		_env.ssao_intensity = 2.4
		_env.ssao_power = 1.6
		_env.ssil_enabled = true
		_env.ssil_radius = 4.0
		_env.ssil_intensity = 0.9
		_env.volumetric_fog_enabled = true
		_env.volumetric_fog_length = 70.0
		_env.volumetric_fog_anisotropy = 0.55
		_env.volumetric_fog_gi_inject = 0.0
		_env.volumetric_fog_ambient_inject = 0.35
		_env.volumetric_fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.light_angular_distance = 0.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if fine else DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 75.0 if fine else 38.0
	_sun.directional_shadow_split_1 = 0.2
	_sun.directional_shadow_blend_splits = fine
	_sun.light_volumetric_fog_energy = 1.4
	add_child(_sun)


## Fürs Handy. 1: ohne Leuchten um helle Stellen, Schatten nur in der Nähe,
## 2: auch ohne Schatten.
func save(step: int) -> void:
	if fine:
		# PC: erst das teure Streulicht, dann der Rest.
		_env.ssil_enabled = false
		_env.volumetric_fog_enabled = false
		if step >= 2:
			_env.ssao_enabled = false
			_sun.directional_shadow_max_distance = minf(_sun.directional_shadow_max_distance, 45.0)
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		return
	_env.glow_enabled = step < 2
	_sun.directional_shadow_max_distance = 26.0
	_sun.shadow_enabled = step < 2


## Uhr der Welt für alles, was zerbricht. Steht mit dem Spiel still.
var clock := 0.0


func _process(delta: float) -> void:
	if not get_tree().paused:
		clock = fmod(clock + delta, 100000.0)
	RenderingServer.global_shader_parameter_set("clock", clock)
	_dim(delta)
	_see_through()
	if _far == null or not is_instance_valid(View.cam):
		return
	var eye := View.cam.cam.global_position
	_far.position = Vector3(eye.x, _far.position.y, 0.0)
	_far.scale.y = -1.0 if MapGen.upside != null else 1.0
	# Zwei Stücke pro Bild, die nächsten zuerst.
	var x := eye.x / S
	_drift(delta, x)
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


var hero_at := Vector3(0, -9999, 0)


func _dim(delta: float) -> void:
	var k := move_toward(maxf(_night_now, 0.0), night, delta * 1.2)
	if k == _night_now:
		return
	_night_now = k
	RenderingServer.global_shader_parameter_set("night", k)
	_sun.light_energy = _sun_full * (1.0 - k * 0.97)
	_env.fog_light_energy = 1.0 - k * 0.95
	_env.ambient_light_energy = _ambient * (1.0 - k * 0.94)
	_env.volumetric_fog_emission_energy = 1.0 - k


func _see_through() -> void:
	if not is_instance_valid(View.player) or not is_instance_valid(View.cam):
		return
	var p := View.player
	var at := Vector3(p.global_position.x, -p.global_position.y + 50.0, p.depth) * S
	hero_at = at
	ruins.see(at)
	solid.set_shader_parameter("hero", at)
	for m: ShaderMaterial in leaf.values():
		m.set_shader_parameter("hero", at)
	for m: ShaderMaterial in terrain.values():
		m.set_shader_parameter("hero", at)
	var shapes := Sketch._mat(0)
	shapes.set_shader_parameter("hero", at)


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
	_scars.clear()
	_scar_end.clear()
	_scar_hot.clear()
	ruins.clear()
	clock = 0.0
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
	night = 0.0
	_night_now = -1.0
	_place = _sky
	_mood_t = 1.0
	_shine(_mood_of(_sky))
	Sketch._mat(0).set_shader_parameter("lift", 0.10)
	solid.set_shader_parameter("lift", 0.10)


func _mood_of(sky: String) -> Dictionary:
	var l: Dictionary = LIGHT[sky].duplicate(true)
	if StageData.prologue:
		# Das Dorf an seinem letzten guten Tag.
		l = LIGHT["pines"].duplicate(true)
		l.power = 3.0
		l.fog = 0.004
	if _warped:
		l = LIGHT["ruins"].duplicate(true)
		l.air = Color(0.26, 0.09, 0.36)
	elif not StageData.prologue:
		match StoryData.act(GameState.stage):
			2:
				l.sky.zenith = (l.sky.zenith as Color).lerp(Color(0.26, 0.14, 0.16), 0.35)
				l.sun = (l.sun as Color).lerp(Color(1.0, 0.66, 0.55), 0.25)
				l.power *= 0.92
			3:
				l.sky.zenith = (l.sky.zenith as Color).lerp(Color(0.18, 0.26, 0.5), 0.35)
				l.sun = (l.sun as Color).lerp(Color(0.8, 0.88, 1.0), 0.25)
	return l


const SKY_KEYS := ["zenith", "horizon", "below", "cloud_lit", "cloud_dark", "cover", "disc", "disc_size", "stars", "rift"]


func _shine(l: Dictionary) -> void:
	mood = l
	_sun.light_color = l.sun
	_sun_full = l.power
	_sun.light_energy = _sun_full * (1.0 - maxf(_night_now, 0.0) * 0.97)
	_sun.look_at_from_position(l.from, Vector3.ZERO)
	for k: String in SKY_KEYS:
		_sky_mat.set_shader_parameter(k, l.sky.get(k, 0.0))
	_sky_mat.set_shader_parameter("sun_dir", l.from)
	_ambient = float(l.ambient)
	if not rich():
		# OpenGL kennt kein Licht, das zwischen den Dingen hin und her geht:
		# dafür ist der Schatten von sich aus heller.
		var z: Color = l.sky.zenith
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = z.lerp(l.sky.horizon, 0.5).lerp(Color.WHITE, 0.25)
		_ambient *= 1.0
	_env.ambient_light_energy = _ambient * (1.0 - maxf(_night_now, 0.0) * 0.94)
	_env.fog_light_color = l.air
	_env.fog_density = l.fog
	if fine:
		_env.volumetric_fog_density = float(l.fog) * 1.5
		_env.volumetric_fog_albedo = (l.air as Color).lightened(0.35)
	Blast.air(l)
	water.set_shader_parameter("color", Color(0.10, 0.22, 0.26).lerp(l.sky.zenith, 0.3))
	water.set_shader_parameter("crest", (l.sky.horizon as Color).lightened(0.3))


## Karten führen durch mehrere Gegenden: das Licht geht mit.
var _place := ""
var _mood_t := 1.0
var _mood_a := {}
var _mood_b := {}
var _look_t := 0.0


func _drift(delta: float, x: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0 and is_instance_valid(_stage) and _art:
		_look_t = 0.5
		var r := _region(x)
		if r != _place and LIGHT.has(r):
			_place = r
			_mood_a = mood
			_mood_b = _mood_of(r)
			_mood_t = 0.0
	if _mood_t >= 1.0:
		return
	_mood_t = minf(1.0, _mood_t + delta / 2.5)
	_shine(_between(_mood_a, _mood_b, smoothstep(0.0, 1.0, _mood_t)))
	if _mood_t >= 1.0:
		mood = _mood_b
		_paint_far()


static func _between(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for q: String in b:
		var v: Variant = b[q]
		var u: Variant = a.get(q)
		if v is Dictionary:
			var w: Dictionary = (u as Dictionary).duplicate()
			for e: String in w:
				if not v.has(e):
					v[e] = Color(w[e], 0.0) if w[e] is Color else 0.0
			out[q] = _between(w, v, k)
		elif v is Color or v is float or v is Vector3:
			out[q] = lerp(u, v, k) if u != null else v
		else:
			out[q] = v
	return out


## Das Licht dieser Stage (LIGHT, je nach Akt verändert).
var mood := {}


## Schattenseite der Figuren: ein Hauch Eigenlicht, damit man sie sieht.
func figure_shade() -> Color:
	return Color(0.62, 0.62, 0.72) if rich() else Color(1.0, 1.0, 1.0)


## Läuft der große Renderer (Vulkan, Direct3D)? Sonst OpenGL.
static func rich() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func _ground_mat(theme: Dictionary, boards := false) -> ShaderMaterial:
	var sky := String(theme.skyline)
	var key := [theme.ground, theme.edge, boards, sky]
	if not terrain.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/terrain.gdshader")
		var how: Array = GROUND.get(sky, GROUND.roofs)
		var g: Color = theme.ground
		var e: Color = theme.edge
		if StageData.prologue:
			how = GROUND.pines
			g = Color(0.24, 0.19, 0.12)
			e = Color(0.50, 0.42, 0.30)
		# Naturtöne: etwas grauer und heller als im gemalten Spiel.
		var tame := func(c: Color, v: float) -> Color:
			var k := c.get_luminance()
			c = c.lerp(Color(k, k * 0.97, k * 0.9), 0.35)
			return c * (v / maxf(c.v, 0.05)) if c.v < v else c
		m.set_shader_parameter("ground", tame.call(g, 0.34 if sky != "towers" else 0.70))
		m.set_shader_parameter("edge", tame.call(e, 0.55 if sky != "towers" else 0.78) if not boards else Color(0.52, 0.41, 0.31))
		m.set_shader_parameter("path", HALF * S)
		m.set_shader_parameter("way", Surfaces.PLANKS if boards else how[0])
		m.set_shader_parameter("side", how[1])
		m.set_shader_parameter("green", how[2] if not boards else Color(0.2, 0.25, 0.1, 0.08))
		m.set_shader_parameter("wet", how[3])
		if sky == "ruins" or _warped:
			m.set_shader_parameter("spark", Color(0.62, 0.25, 0.95))
		_scar_up(m)
		terrain[key] = m
	return terrain[key]


# ---------------------------------------------------------------------------
# Narben im Boden
# ---------------------------------------------------------------------------

const SCARS := 24
var _scars: Array[Vector4] = []
var _scar_hot: Array[Vector4] = []
var _scar_i := 0
var _scar_end: Array[Vector4] = []


## Ein Krater mit Rissen: Ort in m, Radius, Farbe der Glut.
func scar(at: Vector3, r: float, c: Color) -> void:
	# Dicht daneben gibt es schon einen: der wächst.
	for i in _scars.size():
		var o := _scars[i]
		if _scar_end[i] == Vector4(o.x, o.y, o.z, 0) and Vector3(o.x, o.y, o.z).distance_to(at) < maxf(o.w, r) * 0.45:
			o.w = minf(maxf(o.w, r) * 1.08, 5.0)
			_scars[i] = o
			_scar_hot[i] = Vector4(c.r, c.g, c.b, clock)
			_scars_up()
			return
	var v := Vector4(at.x, at.y, at.z, r)
	var h := Vector4(c.r, c.g, c.b, clock)
	if _scars.size() < (SCARS if fine else 8):
		_scars.append(v)
		_scar_hot.append(h)
		_scar_end.append(Vector4(at.x, at.y, at.z, 0))
		_scar_i = _scars.size() - 1
	else:
		_scar_i = (_scar_i + 1) % _scars.size()
		_scars[_scar_i] = v
		_scar_hot[_scar_i] = h
		_scar_end[_scar_i] = Vector4(at.x, at.y, at.z, 0)
	_scars_up()


## Eine Furche ziehen: `run` merkt sich, an welcher gerade gezogen wird.
func drag(run: Dictionary, at: Vector3, r: float, c: Color) -> void:
	var i: int = run.get("i", -1)
	if i >= 0 and i < _scars.size() and _scars[i].x == run.x and _scar_hot[i].w == run.t:
		var from := Vector3(run.x, run.y, run.z)
		if absf(at.y - from.y) < 0.05 and from.distance_to(at) < 9.0:
			_scar_end[i] = Vector4(at.x, at.y, at.z, 0)
			_scars_up()
			return
		at = at if absf(at.y - from.y) >= 0.05 else Vector3(_scar_end[i].x, at.y, _scar_end[i].z)
	at.x += 0.0001 * randf()
	var v := Vector4(at.x, at.y, at.z, r)
	var h := Vector4(c.r, c.g, c.b, clock)
	if _scars.size() < (SCARS if fine else 8):
		_scars.append(v)
		_scar_hot.append(h)
		_scar_end.append(Vector4(at.x, at.y, at.z, 0))
		_scar_i = _scars.size() - 1
	else:
		_scar_i = (_scar_i + 1) % _scars.size()
		_scars[_scar_i] = v
		_scar_hot[_scar_i] = h
		_scar_end[_scar_i] = Vector4(at.x, at.y, at.z, 0)
	run.i = _scar_i
	run.x = _scars[_scar_i].x
	run.y = at.y
	run.z = at.z
	run.t = _scar_hot[_scar_i].w
	_scars_up()


func _scars_up() -> void:
	for m: ShaderMaterial in terrain.values():
		_scar_up(m)


func _scar_up(m: ShaderMaterial) -> void:
	m.set_shader_parameter("scars", _scars.size())
	if not _scars.is_empty():
		var a := PackedVector4Array(_scars)
		var b := PackedVector4Array(_scar_hot)
		a.resize(SCARS)
		b.resize(SCARS)
		var e := PackedVector4Array(_scar_end)
		e.resize(SCARS)
		m.set_shader_parameter("scar_end", e)
		m.set_shader_parameter("scar", a)
		m.set_shader_parameter("scar_hot", b)


# ---------------------------------------------------------------------------
# Ferne
# ---------------------------------------------------------------------------

func _paint_far() -> void:
	if is_instance_valid(_far):
		_far.queue_free()
	_far = Node3D.new()
	add_child(_far)
	_far.position.y = -float(MapGen.current.get("start", Vector2.ZERO).y) * S
	if (mood.far as Array).is_empty():
		return
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/far.gdshader")
	m.set_shader_parameter("low", mood.far[0])
	m.set_shader_parameter("high", mood.far[1])
	m.set_shader_parameter("haze", mood.far[2])
	m.set_shader_parameter("thick", 0.62 if _place != "towers" else 0.5)
	if mood.has("lamps") and not StageData.prologue:
		m.set_shader_parameter("lamps", mood.lamps)
	var mi := MeshInstance3D.new()
	mi.mesh = _mountains(float(mood.far[3]), _place == "masts" and not StageData.prologue)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 500.0
	_far.add_child(mi)
	if _place == "masts":
		# Das Meer bis zum Horizont.
		var ring := PlaneMesh.new()
		ring.size = Vector2(1000, 420)
		for s: float in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			w.mesh = ring
			w.material_override = water
			w.position = Vector3(0, -2.05, s * 272.0)
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_far.add_child(w)


## Ein Ring aus Bergen von 75 bis 560 m; quer zum Weg stehen sie näher.
func _mountains(high: float, sea: bool) -> ArrayMesh:
	var no := FastNoiseLite.new()
	no.seed = hash(_place) % 1000
	no.frequency = 0.0085
	no.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	no.fractal_octaves = 6 if fine else 4
	var bumps := FastNoiseLite.new()
	bumps.seed = 7
	bumps.frequency = 0.03
	var na := 260 if fine else 130
	var nr := 26 if fine else 15
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in nr:
		var q := k / float(nr - 1)
		var r := 75.0 * pow(7.4, q)
		for i in na:
			var a := TAU * i / na
			var x := sin(a) * r
			var z := cos(a) * r
			var side := absf(cos(a))
			var rise := smoothstep(lerpf(260.0, 84.0, side), lerpf(470.0, 300.0, side), r)
			var y := (no.get_noise_2d(x, z) * 0.5 + 0.62) * high * rise * (0.55 + 0.75 * (bumps.get_noise_2d(x * 0.12, z * 0.12) * 0.5 + 0.5))
			y += bumps.get_noise_2d(x, z) * 2.2 * smoothstep(75.0, 120.0, r) - 1.2
			if sea:
				y = y * 1.5 - 14.0
			if _place == "towers":
				# Tafelberge
				y = lerpf(y, floorf(y / 9.0) * 9.0 + smoothstep(0.55, 1.0, fposmod(y / 9.0, 1.0)) * 9.0, 0.85)
			v.append(Vector3(x, y, z))
	for k in nr - 1:
		for i in na:
			var a := k * na + i
			var b := k * na + (i + 1) % na
			idx.append_array(PackedInt32Array([a, b, a + na, b, b + na, a + na]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in v:
		st.add_vertex(p)
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	return st.commit()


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
	stand(b, "", {"stands": true})


## Was im Pinsel ist, in die Welt stellen: es kann zerbrechen.
func stand(b: SolidBrush, kind := "", opts := {}, root: Node3D = null) -> Ruins.Ruin:
	if b.empty():
		return null
	var n := b.bake(solid, light, glow)
	(root if root else _land).add_child(n)
	return ruins.add(n, kind, opts)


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
	stand(wood, "fence", {"ground": y - 6.0, "tough": 5.0})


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
static var _pebble: ArrayMesh


func _grass_side(a: float, e: float, y: float, s: float, theme: Dictionary) -> void:
	_grass(a, e, y, 14.0, String(theme.skyline), theme, s)


## Drei gekreuzte Karten mit Halmen.
static func _make_tuft() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var r := k * PI / 3.0 + 0.3
		var d := Vector3(cos(r), 0, sin(r)) * 0.36
		var lean := Vector3(-d.z, 0, d.x) * 0.25
		for q: Array in [[-1, 0], [1, 1], [1, 0], [-1, 0], [-1, 1], [1, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[0] * 0.5 + 0.5, 1.0 - q[1]))
			st.set_color(Color(1, 1, 1, q[1]))
			st.add_vertex(d * q[0] + (Vector3(0, 0.52, 0) + lean) * q[1])
	_tuft = st.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var b := SolidBrush.new()
	b.kind = Surfaces.ROCK
	var rings := []
	for r: Array in [[-0.5, 0.6], [-0.1, 1.0], [0.4, 0.8], [0.72, 0.36]]:
		rings.append([Vector3(rng.randf() * 0.2, r[0], 0), r[1], r[1] * 0.85])
	b.body(Kit.loft(rings, 7).get_faces(), Color.WHITE, Transform3D.IDENTITY, 0.0)
	var made := b.bake(null, null, null)
	_pebble = (made.get_child(0) as MeshInstance3D).mesh
	made.free()


## Bewuchs und Steinchen: viele kleine Büschel, am Weg weniger.
func _grass(a: float, e: float, y: float, half: float, sky: String, theme: Dictionary, only := 0.0) -> void:
	if sky == "masts" and not StageData.prologue:
		return
	if _tuft == null:
		_make_tuft()
	var col := Color(0.42, 0.52, 0.22)
	var per := 34.0
	var tall := 1.25 if sky == "pines" or StageData.prologue else 0.85
	match sky:
		"ruins":
			col = Color(0.52, 0.34, 0.80)
			per = 3.0
		"roofs":
			col = Color(0.46, 0.44, 0.24)
			per = 20.0
		"towers":
			col = Color(0.70, 0.60, 0.34)
			per = 5.0
	if _warped:
		col = Color(0.42, 0.26, 0.62)
	if StageData.prologue:
		col = Color(0.42, 0.54, 0.20)
		per = 34.0
	if not fine:
		per *= 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a * 91.0) + int(y * 7.0)
	var wide := minf(half, 17.0)
	var place := func(k: float) -> Vector3:
		var z := rng.randf_range(-wide, wide)
		if only != 0.0:
			z = only * rng.randf_range((HALF + 75.0) * S, wide)
		elif absf(z) < HALF * S * 0.92 and rng.randf() < k:
			z = signf(z) * rng.randf_range(HALF * S * 0.95, wide)
		return Vector3(rng.randf_range(a, e), y, z)
	_sprinkle(_tuft, leaf.blades, int((e - a) * per), func() -> Array:
		var s := rng.randf_range(0.35, 1.0) * tall
		return [Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.25), s)), place.call(0.86)), Color(col.darkened(rng.randf() * 0.35), 1.0)])
	var stone: Color = Color(theme.edge).lerp(Color(0.42, 0.41, 0.40), 0.5)
	_sprinkle(_pebble, solid, int((e - a) * (5.0 if fine else 1.5)), func() -> Array:
		var s := 0.03 + 0.16 * pow(rng.randf(), 5.0)
		return [Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s * rng.randf_range(0.7, 1.3))), place.call(0.5)), Color(stone.darkened(rng.randf() * 0.4), 1.0)])


func _sprinkle(mesh: Mesh, m: Material, n: int, one: Callable) -> void:
	if n <= 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		var q: Array = one.call()
		mm.set_instance_transform(i, q[0])
		mm.set_instance_color(i, q[1])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = m
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 46.0 if fine else 26.0
	_land.add_child(inst)


# ---------------------------------------------------------------------------
# Plattformen
# ---------------------------------------------------------------------------

func _planks(b: SolidBrush, x0: float, x1: float) -> void:
	for i in _stage.platforms.size():
		var r: Rect2 = _stage.platforms[i]
		if r.position.x >= x0 and r.position.x < x1 and not _art._groups.has(i):
			plank(b, i, r)
			var foot := MapGen.floor_at(r.get_center().x, r.end.y + 4.0)
			stand(b, "plank", {"ground": -foot * S, "tough": clampf(1.6 + r.size.x * 0.006, 1.8, 4.5), "back": true,
				"on_down": _stage.plank_down.bind(i, true), "on_back": _stage.plank_down.bind(i, false)})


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
	stand(b, "", {"ground": -y * S})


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
				_edge(["fern", "boulder", "lantern_moss", "fern", "shrub", "fern"], x0, x1, side, rng, 150.0)
				for k in (16 if fine else 9):
					var x := rng.randf_range(x0, x1)
					var y := _free(x, 20.0)
					if is_finite(y):
						var far := rng.randf()
						scenery.put(_land, "tree", rng.randi() % 9, Vector3(x, -y, side * (HALF + 105.0 + far * far * 1700.0)) * S, rng.randf() * TAU, rng.randf_range(0.85, 1.5))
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
					stand(b, "", {"ground": -y * S - 3.0, "tough": 1.0})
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
	stand(b, "ship", {"ground": -y * S - 5.0, "tough": 8.0})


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
	var n := walls(m)
	_land.add_child(n)
	ruins.add(n, "room", {"ground": -r.rect.end.y * S, "tough": 16.0})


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
	var opts := {}
	var p := n.get_parent()
	if p is AnimatableBody2D and p.is_in_group("movers"):
		opts = {"back": true, "tough": 3.0, "ground": -4.0,
			"on_down": func() -> void: _walk(p, false), "on_back": func() -> void: _walk(p, true)}
	ruins.hold(n, out, "", opts)


## Ein fahrendes Brett ist weg oder wieder da. Online bleibt es begehbar.
static func _walk(body: Node, on: bool) -> void:
	if not is_instance_valid(body) or Net.is_coop() or VersusData.on():
		return
	for s in body.get_children():
		if s is CollisionShape2D:
			s.set_deferred("disabled", not on)
