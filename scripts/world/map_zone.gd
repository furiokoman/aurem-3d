extends Paint
## A stretch of an arena with its own rule (see MapGen `zones`):
##   "sand" Sonnenfeste: quicksand, slows everyone who walks through it
##   "sun"  Sonnenfeste: a beam of sunlight wanders back and forth; it burns
##          players and blinds (slows) enemies, shade under any platform
##   "dark" Waldtempel: darkness, only the surroundings of a player are lit
## The beam follows MapClock, so every co-op player sees it in one place.

const BEAM_W := 150.0
const BEAM_DAMAGE := 0.03     # share of max HP per second, never lethal
const LIGHT_R := 250.0

const DARK_SHADER := """
shader_type canvas_item;
uniform vec2 lights[16];
uniform int count = 0;
uniform float radius = 250.0;
uniform vec2 span = vec2(0.0, 1000.0);
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float a = 0.86;
	for (int i = 0; i < count; i++) {
		a = min(a, 0.86 * smoothstep(radius * 0.45, radius, distance(world, lights[i])));
	}
	a *= smoothstep(span.x, span.x + 160.0, world.x) * (1.0 - smoothstep(span.y - 160.0, span.y, world.x));
	COLOR = vec4(0.01, 0.02, 0.03, a);
}
"""

var kind := "sand"
var x0 := 0.0
var x1 := 0.0
var ground_y := 0.0
## Upper end of the darkness.
var top := -1600.0
var period := 10.0
var _was_dark := false
var phase := 0.0
## Platforms of the map (shade for the sun beam).
var platforms: Array = []

var _tick := 0.0
var _mat: ShaderMaterial
const LAMPS := 6
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	match kind:
		"sand":
			z_index = 1
		"sun":
			z_index = 3
		"dark":
			z_index = 12
			var sh := Shader.new()
			sh.code = DARK_SHADER
			_mat = ShaderMaterial.new()
			_mat.shader = sh
			_mat.set_shader_parameter("span", Vector2(x0, x1))
			_mat.set_shader_parameter("radius", LIGHT_R)
			material = _mat
			if View.on:
				for i in LAMPS:
					var o := OmniLight3D.new()
					o.omni_range = LIGHT_R * Sketch.S * 1.5
					o.light_color = Color(1.0, 0.84, 0.62)
					o.light_energy = 2.6
					o.visible = false
					View.add_child(o)
					tree_exiting.connect(o.queue_free)
					_lamps.append(o)


func beam_x() -> float:
	var k := 0.5 - 0.5 * cos((MapClock.now() / period + phase) * TAU)
	return lerpf(x0 + BEAM_W * 0.5, x1 - BEAM_W * 0.5, k)


func _shaded(p: Vector2) -> bool:
	for r: Rect2 in platforms:
		if p.x > r.position.x and p.x < r.end.x and r.position.y < p.y - 30.0 and r.position.y > p.y - 520.0:
			return true
	return false


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	match kind:
		"sand":
			for n in get_tree().get_nodes_in_group("player"):
				if _on_sand(n):
					n.env_slow_t = 0.15
			for e in get_tree().get_nodes_in_group("enemies"):
				if e is CharacterBody2D and e.get("slowed") != null and _on_sand(e):
					e.slowed = maxf(e.slowed, 0.2)
		"sun":
			var bx := beam_x()
			_tick += delta
			var hurt := _tick >= 0.5
			if hurt:
				_tick = 0.0
			for n in get_tree().get_nodes_in_group("player"):
				var p: Vector2 = n.global_position
				if n.is_alive() and absf(p.x - bx) < BEAM_W * 0.5 and p.y <= ground_y + 4.0 and not _shaded(p):
					if hurt and n.hp > 1.0:
						n.hp = maxf(1.0, n.hp - n.stats.max_hp * BEAM_DAMAGE * 0.5)
						GameFeel.spark_at(n, p + Vector2(0, -40), 1.0, Color(1.0, 0.85, 0.4), 0.8)
			for e in get_tree().get_nodes_in_group("enemies"):
				if e is CharacterBody2D and e.get("slowed") != null:
					var q: Vector2 = e.global_position
					if absf(q.x - bx) < BEAM_W * 0.5 and not _shaded(q):
						e.slowed = maxf(e.slowed, 0.3)
			redraw()
		"dark":
			var pts: Array[Vector2] = []
			for g in ["player", "remote_player"]:
				for n in get_tree().get_nodes_in_group(g):
					if pts.size() < 8:
						pts.append(n.global_position + Vector2(0, -40))
			for l in get_tree().get_nodes_in_group("lamps"):
				if l.lit and pts.size() < 16 and l._awake():
					pts.append(l.global_position + Vector2(0, -88))
			if View.on:
				_light_up()
			while pts.size() < 16:
				pts.append(Vector2(-99999, -99999))
			_mat.set_shader_parameter("lights", pts)
			_mat.set_shader_parameter("count", 16)


## In 3D: es wird Nacht, sobald man hineingeht; Licht tragen nur die Leute
## selbst und die brennenden Lampen.
func _light_up() -> void:
	var c: Vector3 = View.cam._focus / Sketch.S
	var inside := smoothstep(x0 - 60.0, x0 + 200.0, c.x) * (1.0 - smoothstep(x1 - 200.0, x1 + 60.0, c.x))
	if -c.y < top or -c.y > ground_y + 700.0:
		inside = 0.0
	if inside > 0.0 or _was_dark:
		View.place.night = inside
	_was_dark = inside > 0.0
	var at: Array[Vector3] = []
	if inside > 0.0:
		for g in ["player", "remote_player"]:
			for n in get_tree().get_nodes_in_group(g):
				at.append(Vector3(n.global_position.x, -n.global_position.y + 110.0, n.depth) * Sketch.S)
		var lit := get_tree().get_nodes_in_group("lamps").filter(func(l: Node) -> bool: return l.lit)
		lit.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(Vector2(c.x, -c.y)) < b.global_position.distance_squared_to(Vector2(c.x, -c.y)))
		for l: Node2D in lit:
			at.append(Vector3(l.global_position.x, -l.global_position.y + 95.0, 0) * Sketch.S)
	for i in _lamps.size():
		_lamps[i].visible = i < at.size()
		if i < at.size():
			_lamps[i].position = at[i]


func _on_sand(n: Node2D) -> bool:
	var p := n.global_position
	return p.x > x0 and p.x < x1 and absf(p.y - ground_y) < 8.0 and n.is_on_floor()


func _process(_delta: float) -> void:
	if kind == "sand":
		redraw()


func _draw() -> void:
	if View.drawing != self:
		return
	var b := MeshBrush.new()
	match kind:
		"sand":
			var t := MapClock.now()
			var w := Deep.HALF + 60.0
			b.block(Rect2(x0, ground_y - 4, x1 - x0, 8), -w, w, Color(0.92, 0.77, 0.45), Color(0.8, 0.64, 0.36))
			# Ringe, die langsam zur Mitte ziehen.
			var m := (x0 + x1) * 0.5
			for i in 6:
				var k := fposmod(1.0 - t * 0.09 + i / 6.0, 1.0)
				var r := (x1 - x0) * 0.5 * k
				var last := Vector3.ZERO
				for n in 25:
					var a := TAU * n / 24.0
					var q := Vector3(m + cos(a) * r, ground_y - 5, sin(a) * minf(r, w * 0.98))
					if n > 0:
						b.pole(last, q, 2.4, Color(0.7, 0.54, 0.28))
					last = q
			b.lathe(Vector3(m, ground_y - 4, 0), [[4, -1.5], [34, -0.5]], Color(0.55, 0.4, 0.2))
		"sun":
			var bx := beam_x()
			var high := ground_y - 1500.0
			var w := Deep.HALF + 30.0
			b.block(Rect2(bx - BEAM_W * 0.5, high, BEAM_W, ground_y - high), -w, w, Color(1.0, 0.9, 0.55, 0.03), Color(1.0, 0.86, 0.45, 0.2))
			b.block(Rect2(bx - BEAM_W * 0.5, ground_y - 5, BEAM_W, 4), -w, w, Color(1.0, 0.95, 0.7, 0.55))
			for i in 14:
				var k := fposmod(MapClock.now() * 0.12 + i * 0.137, 1.0)
				b.ball(Vector3(bx + sin(i * 2.3 + MapClock.now()) * BEAM_W * 0.4, ground_y - 40.0 - k * 500.0, (fposmod(i * 0.618, 1.0) - 0.5) * w * 1.8), Vector3.ONE * 2.6, Color(1, 0.97, 0.8, 0.8 * sin(k * PI)))
	b.commit(self)
