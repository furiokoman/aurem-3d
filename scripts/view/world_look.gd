class_name WorldLook
extends Node3D
## Die Landschaft: Himmel, Licht und Dunst, die Berge am Horizont, das Gelände
## (land_look.gd), die Bauten (mason.gd) und was dazwischen wächst. Gelände
## steht sofort, alles andere wird stückweise gebaut, das Nächste zuerst.

const S := Sketch.S
const NEAR := 130.0           # m, so weit voraus wird gebaut
const SKIES := ["roofs", "masts", "towers", "pines", "ruins"]

## Licht je Region.
##   sun: Farbe, power: Stärke, from: woher, sky: Himmel (siehe sky.gdshader),
##   air: Farbe der Luft, fog: Dichte, flat: Umgebungslicht am Handy (OpenGL), far: Berge [unten, oben, Dunst, Höhe in m]
const LIGHT := {
	"roofs": {"sun": Color(1.0, 0.78, 0.58), "power": 3.4, "from": Vector3(-0.62, 0.36, -0.55), "air": Color(0.34, 0.33, 0.40), "fog": 0.0048, "ambient": 1.9, "flat": 3.2,
		"sky": {"zenith": Color(0.20, 0.28, 0.44), "horizon": Color(0.82, 0.58, 0.44), "below": Color(0.14, 0.13, 0.16), "cloud_lit": Color(1.0, 0.70, 0.50), "cloud_dark": Color(0.24, 0.25, 0.33), "cover": 0.60, "disc": Color(1.0, 0.70, 0.42, 1.0), "disc_size": 0.028, "stars": 0.25},
		"far": [Color(0.20, 0.16, 0.13), Color(0.32, 0.24, 0.22), Color(0.60, 0.32, 0.25), 58.0], "lamps": Color(1.0, 0.45, 0.15, 1.0)},
	"masts": {"sun": Color(0.92, 0.93, 0.92), "power": 2.2, "from": Vector3(-0.35, 0.55, -0.62), "air": Color(0.50, 0.60, 0.66), "fog": 0.0085, "ambient": 1.4, "flat": 1.9,
		"sky": {"zenith": Color(0.28, 0.42, 0.56), "horizon": Color(0.76, 0.80, 0.80), "below": Color(0.22, 0.32, 0.36), "cloud_lit": Color(0.96, 0.93, 0.88), "cloud_dark": Color(0.40, 0.46, 0.52), "cover": 0.66, "disc": Color(1.0, 0.95, 0.85, 0.6), "disc_size": 0.022},
		"far": [Color(0.24, 0.30, 0.22), Color(0.36, 0.37, 0.38), Color(0.66, 0.72, 0.75), 46.0]},
	"towers": {"sun": Color(1.0, 0.86, 0.62), "power": 3.3, "from": Vector3(-0.55, 0.52, -0.5), "air": Color(0.80, 0.62, 0.42), "fog": 0.0055, "ambient": 1.0, "flat": 1.1,
		"sky": {"zenith": Color(0.12, 0.38, 0.78), "horizon": Color(0.86, 0.80, 0.68), "below": Color(0.55, 0.42, 0.28), "cloud_lit": Color(1.0, 0.92, 0.80), "cloud_dark": Color(0.62, 0.52, 0.50), "cover": 0.42, "disc": Color(1.0, 0.93, 0.78, 1.0), "disc_size": 0.026},
		"far": [Color(0.72, 0.54, 0.34), Color(0.62, 0.42, 0.28), Color(0.88, 0.72, 0.54), 52.0]},
	"pines": {"sun": Color(1.0, 0.93, 0.74), "power": 2.8, "from": Vector3(-0.5, 0.62, -0.42), "air": Color(0.56, 0.66, 0.58), "fog": 0.011, "ambient": 1.15, "flat": 1.5,
		"sky": {"zenith": Color(0.30, 0.50, 0.68), "horizon": Color(0.82, 0.87, 0.80), "below": Color(0.22, 0.28, 0.18), "cloud_lit": Color(1.0, 0.97, 0.90), "cloud_dark": Color(0.55, 0.60, 0.62), "cover": 0.52, "disc": Color(1.0, 0.97, 0.86, 1.0), "disc_size": 0.024},
		"far": [Color(0.13, 0.22, 0.11), Color(0.30, 0.32, 0.29), Color(0.66, 0.75, 0.72), 74.0]},
	"ruins": {"sun": Color(0.94, 0.86, 1.0), "power": 2.5, "from": Vector3(-0.4, 0.6, -0.55), "air": Color(0.22, 0.14, 0.34), "fog": 0.006, "ambient": 1.35, "flat": 2.4,
		"sky": {"zenith": Color(0.10, 0.06, 0.22), "horizon": Color(0.32, 0.15, 0.48), "below": Color(0.05, 0.02, 0.11), "cloud_lit": Color(0.62, 0.36, 0.86), "cloud_dark": Color(0.13, 0.07, 0.24), "cover": 0.40, "disc": Color(0.85, 0.80, 1.0, 1.0), "disc_size": 0.055, "stars": 1.0, "rift": 1.0},
		"far": []},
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
## Wer diese Aufrufe ausführt, muss so lange leben.
var _builders: Array = []
var _todo: Array = []         # [Ort in m, Aufruf]
var _stage: Node2D
var _shown := -1              # der Abschnitt, dessen Berge stehen
var _sky := "roofs"
var _warped := false
var _sun_full := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fine = not View.phone()
	_smooth = get_viewport().msaa_3d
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
	_env.fog_aerial_perspective = 0.55
	_env.fog_sun_scatter = 0.25
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_strength = 1.05
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 1.15
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if not fine else Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.10
	_env.adjustment_saturation = 1.06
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


## Handy: 1 = Schatten nur in der Nähe, 2 = ohne Schatten, 3 = auch ohne Leuchten.
## Geht auch wieder zurück.
func save(step: int) -> void:
	if fine:
		# PC: erst das teure Streulicht, dann der Rest.
		_env.ssil_enabled = step < 1
		_env.volumetric_fog_enabled = step < 1
		_env.ssao_enabled = step < 2
		_sun.directional_shadow_max_distance = 75.0 if step < 2 else 45.0
		_sun.shadow_enabled = step < 3
		get_viewport().msaa_3d = _smooth if step < 2 else Viewport.MSAA_DISABLED
		return
	_env.glow_enabled = step < 3
	_sun.directional_shadow_max_distance = 26.0
	_sun.shadow_enabled = step < 2


## Uhr der Welt für alles, was zerbricht. Steht mit dem Spiel still.
var clock := 0.0
var _smooth := Viewport.MSAA_DISABLED


func _process(delta: float) -> void:
	if not get_tree().paused:
		clock = fmod(clock + delta, 100000.0)
	RenderingServer.global_shader_parameter_set("clock", clock)
	_dim(delta)
	_see_through()
	if not is_instance_valid(View.cam):
		return
	var eye := View.cam.cam.global_position
	_drift(delta, eye)
	# Zwei Stücke pro Bild, die nächsten zuerst.
	for i in 2:
		if _todo.is_empty():
			return
		var best := 0
		var best_d := INF
		for k in _todo.size():
			var d := _far_off(_todo[k][0], eye)
			if d < best_d:
				best = k
				best_d = d
		if best_d > NEAR and View.main:
			return
		var job: Array = _todo[best]
		_todo.remove_at(best)
		if is_instance_valid(_stage):
			job[1].call()


static func _far_off(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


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


## Alles, was um diese Stelle herum steht, sofort (Bildschirmfotos).
func rush() -> void:
	var at: Vector3 = View.cam.cam.global_position
	for job: Array in _todo.duplicate():
		if _far_off(job[0], at) < NEAR:
			_todo.erase(job)
			job[1].call()


# ---------------------------------------------------------------------------
# Eine Stage aufbauen
# ---------------------------------------------------------------------------

func build(stage: Node2D) -> void:
	_stage = stage
	_warped = stage.warped
	_scars.clear()
	_scar_end.clear()
	_scar_hot.clear()
	ruins.clear()
	clock = 0.0
	_todo.clear()
	_builders.clear()
	terrain.clear()
	_shown = -1
	if is_instance_valid(_land):
		_land.queue_free()
	_land = Node3D.new()
	add_child(_land)
	scenery.warped = _warped
	_sky = SKIES[MapGen.current.sections[0].region]
	_weather()
	for i in MapGen.current.sections.size():
		_section(i, MapGen.current.sections[i], MapGen.lands[i])


func _section(i: int, sec: Dictionary, land: Land) -> void:
	var mood_ := String(sec.get("mood", ""))
	var mat := LandLook.material(land.region, _warped, mood_)
	terrain[i] = mat
	_scar_up(mat)
	var look := LandLook.new(land, self, mat)
	look.build(_land)
	look.waters(_land, sec.gaps, _warped or land.region == 4)
	var c := LandLook.C
	for cz in (land.nz - 1) / c:
		for cx in (land.nx - 1) / c:
			_todo.append([Vector3(land.x0 + (cx + 0.5) * c, 0, land.z0 + (cz + 0.5) * c), look.grass.bind(_land, cx, cz, _warped, mood_)])
	var mason := Mason.new(self)
	_builders.append_array([look, mason])
	mason.region = land.region
	mason.rock_mat = mat
	for w: Dictionary in sec.works + land.wild(sec.works):
		if w.has("group") or w.has("crumble"):
			continue   # stage.gd baut sie als eigene Knoten
		if w.k == "giant":
			Giants.new(self, mat, land.region).put(_land, w)
			continue
		_todo.append([w.at if w.has("at") else (w.a + w.b) * 0.5, mason.put.bind(_land, w)])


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
		# Die Leere färbt die Gegend ein, aber man erkennt sie noch.
		var void_: Dictionary = LIGHT["ruins"].duplicate(true)
		void_.air = Color(0.26, 0.09, 0.36)
		var far: Array = l.far
		l = _between(l, void_, warp())
		l.far = far
		l.ambient = maxf(l.ambient, 2.4)      # der Himmel ist dunkel, der Weg soll es nicht sein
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
		_ambient = float(l.flat)
		_env.adjustment_contrast = 1.03
		_sun_full *= 0.84
		_sun.light_energy = _sun_full * (1.0 - maxf(_night_now, 0.0) * 0.97)
	_env.ambient_light_energy = _ambient * (1.0 - maxf(_night_now, 0.0) * 0.94)
	_env.fog_light_color = l.air
	_env.fog_density = l.fog
	if fine:
		_env.volumetric_fog_density = float(l.fog) * 0.9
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


func _drift(delta: float, eye: Vector3) -> void:
	_look_t -= delta
	if _look_t <= 0.0 and is_instance_valid(_stage):
		_look_t = 0.5
		var i := section_at(eye)
		if i != _shown:
			_shown = i
			_paint_far()
		var r: String = SKIES[MapGen.lands[i].region] if i >= 0 else _place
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
	return Color(0.62, 0.62, 0.72) if rich() else Color(1.7, 1.7, 1.8)


## Läuft der große Renderer (Vulkan, Direct3D)? Sonst OpenGL.
static func rich() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## In welchem Abschnitt der Karte liegt der Ort (m)?
static func section_at(at: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in MapGen.lands.size():
		var l: Land = MapGen.lands[i]
		var d := Rect2(l.x0, l.z0, l.nx, l.nz).get_center().distance_to(Vector2(at.x, at.z))
		if d < best_d:
			best_d = d
			best = i
	return best


## Die Farben der verdrehten Welt (Akt IV).
static func voided(c: Color) -> Color:
	var k := warp()
	return Color(c.darkened(0.35 * k).lerp(Color(0.2, 0.06, 0.3), 0.5 * k), c.a)


## Wie sehr die Leere eine Stage des vierten Akts verfärbt (0 bis 1). Beim
## letzten Aufstieg am wenigsten: er führt noch einmal durch alle Länder.
const WARP := {16: 0.72, 17: 0.9, 18: 0.45, 19: 0.6, 20: 0.28}


static func warp() -> float:
	return WARP.get(GameState.stage, 0.6)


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
	if _shown < 0:
		return
	var land: Land = MapGen.lands[_shown]
	var l: Dictionary = _mood_of(SKIES[land.region])
	if land.floating or (l.far as Array).is_empty():
		_rocks_afar(land)
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _mountains(land, float(l.far[3]))
	mi.material_override = terrain[_shown]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far.add_child(mi)


## Rund um das Gelände geht das Land weiter und steigt zu Bergen auf. Der
## innerste Ring liegt genau auf seinem Rand.
func _mountains(land: Land, high: float) -> ArrayMesh:
	var no := FastNoiseLite.new()
	no.seed = land.region * 77 + 5
	no.frequency = 0.0052
	no.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	no.fractal_octaves = 6 if fine else 4
	var bumps := FastNoiseLite.new()
	bumps.seed = 7
	bumps.frequency = 0.012
	var step := 4 if fine else 8
	var rim: Array[Vector2i] = []
	var nx := land.nx - 1
	var nz := land.nz - 1
	for x in range(0, nx, step):
		rim.append(Vector2i(x, 0))
	for z in range(0, nz, step):
		rim.append(Vector2i(nx, z))
	for x in range(nx, 0, -step):
		rim.append(Vector2i(x, nz))
	for z in range(nz, 0, -step):
		rim.append(Vector2i(0, z))
	var na := rim.size()
	var nr := 26 if fine else 15
	var mid := Vector2(nx, nz) * 0.5
	var mean := 0.0
	for q in rim:
		mean += land.h[q.y * land.nx + q.x] / na
	var sea := not is_nan(land.sea)
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in nr:
		var r := 640.0 * pow(k / float(nr - 1), 2.0)
		for i in na:
			var q := Vector2(rim[i])
			var dir := (q - mid).normalized()
			var p := q + dir * r
			var y0 := land.h[rim[i].y * land.nx + rim[i].x]
			var g := Vector2(land.x0, land.z0) + p
			var rise := smoothstep(20.0, 330.0, r) * (1.0 - 0.5 * smoothstep(520.0, 640.0, r))
			var y := mean + (no.get_noise_2d(g.x, g.y) * 0.5 + 0.56) * high * 2.5 * rise * (0.45 + 0.9 * (bumps.get_noise_2d(g.x * 0.3, g.y * 0.3) * 0.5 + 0.5))
			y += bumps.get_noise_2d(g.x * 3.0, g.y * 3.0) * 5.0 * smoothstep(0.0, 60.0, r)
			if sea:
				# Nur vereinzelt Inseln über dem Wasser.
				y = lerpf(land.sea - 6.0, y - high * 0.9, rise)
			if land.region == 2:
				# Tafelberge
				y = lerpf(y, floorf(y / 16.0) * 16.0 + smoothstep(0.5, 0.95, fposmod(y / 16.0, 1.0)) * 16.0, 0.88)
			v.append(Vector3(g.x, lerpf(y0 - 0.1, y, smoothstep(0.0, 55.0, r)), g.y))
	for k in nr - 1:
		for i in na:
			var a := k * na + i
			var b := k * na + (i + 1) % na
			idx.append_array(PackedInt32Array([a, a + na, b, b, a + na, b + na]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in v:
		st.set_color(Color(0, 0, 0.35, 1))
		st.add_vertex(p)
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	return st.commit()


## Im Nichts: treibende Brocken, groß und fern.
func _rocks_afar(land: Land) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots := []
	var c := Vector3(land.x0 + land.nx * 0.5, 0, land.z0 + land.nz * 0.5)
	var r0 := maxf(land.nx, land.nz) * 0.5
	for i in 90 if fine else 40:
		var a := rng.randf() * TAU
		var k := rng.randf_range(3.0, 26.0)
		var p := c + Vector3(cos(a), 0, sin(a)) * (r0 + rng.randf_range(20.0, 320.0)) + Vector3(0, rng.randf_range(-90.0, 70.0), 0)
		spots.append([Transform3D(Basis.from_euler(Vector3(PI + rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)).scaled(Vector3(k, k * 0.9, k)), p), Color(0, 0, 1, 1)])
	var inst := sprinkle(_far, Mason.pebble(), terrain[_shown], spots)
	if inst:
		inst.visibility_range_end = 0.0


## Was im Pinsel ist, in die Welt stellen: es kann zerbrechen.
func stand(b: SolidBrush, kind := "", opts := {}, root: Node3D = null) -> Ruins.Ruin:
	if b.empty():
		return null
	var n := b.bake(solid, light, glow)
	(root if root else _land).add_child(n)
	return ruins.add(n, kind, opts)


static var _tuft: ArrayMesh


## Drei gekreuzte Karten mit Halmen.
static func tuft() -> ArrayMesh:
	if _tuft:
		return _tuft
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
	return _tuft


## Viele gleiche kleine Dinge auf einmal: [[Transform3D, Farbe]].
func sprinkle(root: Node3D, mesh: Mesh, m: Material, spots: Array) -> MultiMeshInstance3D:
	if spots.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i][0])
		mm.set_instance_color(i, spots[i][1])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = m
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 60.0 if fine else 30.0
	root.add_child(inst)
	return inst


## Was ein Knoten mit MeshBrush.commit() abgibt, wird ein Körper mit etwas
## Tiefe. `half`: feste halbe Dicke, `most`: höchstens so dick.
## Viele zeichnen sich jedes Bild neu, obwohl sich nur ein paar Funken darin
## bewegen: Gebaut wird nur, was sich geändert hat, der Rest bleibt stehen.
func relief(n: Node2D, brush: MeshBrush) -> void:
	if n.get_meta("relief", "") == "none":
		return
	var sk: Sketch = n.sketch
	var parts := brush.split(sk.memo)
	if sk.kept_key != sk.memo.key or not is_instance_valid(sk.kept):
		var out := _body_of(n, parts[0])
		sk.keep(out, sk.memo.key)
		ruins.hold(n, out, "", {})
	sk.keep_on = true
	var moving := parts[1]
	# Stäbe und Kugeln, die sich bewegen, sind Vielfache eines Grundkörpers.
	for q: Array in moving.poles:
		sk.rod3(q[0], q[1], maxf(q[2], q[3]), q[4])
	for q: Array in moving.balls:
		sk.ball3(q[0], q[1], q[2])
	moving.poles.clear()
	moving.balls.clear()
	if not moving.empty():
		sk.hold(_body_of(n, moving))


func _body_of(n: Node2D, brush: MeshBrush) -> Node3D:
	var b := SolidBrush.new()
	b.half = float(n.get_meta("half", 0.0))
	b.most = float(n.get_meta("most", 60.0))
	b.add(brush)
	return b.bake(solid, light, glow)
