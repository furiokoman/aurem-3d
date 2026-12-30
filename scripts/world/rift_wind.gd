extends Paint
## The wind of the Himmelsriss. Every CYCLE seconds a gust blows through
## the whole map for a few seconds and pushes players and enemies along,
## alternating left and right. On the islands that is the difference
## between landing a jump and missing it. Timing comes from MapClock.

const CYCLE := 21.0
const WARN := 2.0
const GUST := 4.5
const PUSH := 170.0      # px/s for players
const CALM_START := 10.0

var _age := 0.0
var _warned := false
var _force := 0.0        # signed, 0..1


## Signed strength at clock time t (0 = calm); magnitude 2 means warning.
static func force_at(t: float) -> float:
	var p := fmod(t, CYCLE)
	var dir := 1.0 if int(t / CYCLE) % 2 == 0 else -1.0
	var start := CYCLE - GUST
	if p < start - WARN:
		return 0.0
	if p < start:
		return dir * 2.0
	p -= start
	return dir * minf(1.0, minf(p / 0.6, (GUST - p) / 0.8))


func _ready() -> void:
	z_index = 11


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	_age += delta
	var f := force_at(MapClock.now()) if _age > CALM_START else 0.0
	if absf(f) > 1.5:
		if not _warned:
			_warned = true
			Sfx.play("warning", 0.7)
		_force = signf(f) * 0.001
		redraw()
		return
	_warned = _warned and f != 0.0
	_force = f
	redraw()
	if f == 0.0:
		return
	var boss_x := float(MapGen.current.get("boss_at", INF))
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("bots"):
		if absf(p.global_position.x - boss_x) > MapGen.BOSS_HALF + 60.0:
			p.env_push = f * PUSH
			p.env_push_t = 0.1
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is CharacterBody2D and e.get("slowed") != null and absf(e.global_position.x - boss_x) > MapGen.BOSS_HALF + 60.0:
			e.global_position.x += f * PUSH * 0.45 * delta


func _draw() -> void:
	if _force == 0.0 or View.drawing != self:
		return
	var c: Vector3 = View.cam._focus
	var t := MapClock.now()
	var strength := clampf(absf(_force), 0.25, 1.0)
	var dir := signf(_force)
	for i in 60:
		var sp := 900.0 + (i % 5) * 160.0
		var x := c.x + (fposmod(i * 173.0 + t * sp * dir - c.x / Sketch.S, 2200.0) - 1100.0) * Sketch.S
		var at := Vector3(x, c.y - 2.0 + fposmod(i * 0.618, 1.0) * 9.0, c.z + (fposmod(i * 0.377, 1.0) - 0.5) * 22.0)
		sketch._rod(4 + Sketch.ROD, at, at - Vector3(dir * (90.0 + (i % 4) * 40.0) * strength, 0, 0) * Sketch.S, 0.022, Color(0.85, 0.75, 1.0, 0.4 * strength))
