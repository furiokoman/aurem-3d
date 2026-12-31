extends Paint
## Runs the stage from StageData.layout: the groups of enemies that stand on the
## map from the start (enemy_groups.gd), and the boss at its end. Only his arena
## locks (walls + camera), as soon as a player walks in. Groups the map needs
## beaten for something of its own (`must`) come before him, all others one may
## leave behind; they follow.

## A group notices the players / is beaten (its number).
signal group_met(index: int)
signal group_beaten(index: int)
signal boss_warning
signal boss_spawned(boss: Enemy)
signal enemy_killed(enemy: Enemy)

const EnemyScript := preload("res://scripts/enemies/enemy.gd")
const BossScript := preload("res://scripts/enemies/boss.gd")
const Groups := preload("res://scripts/world/enemy_groups.gd")
const BOSS_WARNING_TIME := 2.2

var player: Node2D
var groups: Groups

## The boss and his helpers.
var _alive: Array[Enemy] = []
## Der gesperrte Kampfplatz: Mitte x und Tiefe, Halbmesser, Höhe (px).
var _court := Vector4.ZERO
var _in_arena := false
var _boss_started := false
var _boss_warning_t := -1.0
var _layout: Dictionary
## A breather between the last group and a boss who waits in the same hall.
var _rest := 0.0
## How long our own player has been missing in the locked arena.
var _late := 0.0
var _guide_t := 0.0
var _guide_to := Vector3.INF
## Height of the floor our player stood on last.
var _stand := 0.0
var _fight := false
var _fight_t := 0.0


func _ready() -> void:
	_layout = StageData.layout(GameState.stage)
	MapGen.cleared = 0
	MapGen.won = {}
	SealData.begin()
	z_index = 5
	groups = Groups.new()
	groups.director = self
	groups.layout = _layout
	add_child(groups)


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(player):
		return
	_look_from()
	if VersusData.on():
		return
	_watch_fight(delta)
	_guide(delta)
	_fetch_player(delta)
	if Net.is_guest() or StageData.peaceful():
		return   # co-op: the host runs enemies and bosses, we mirror them
	groups.tick(delta)
	_rest = maxf(0.0, _rest - delta)
	if not _boss_started and _rest <= 0.0 and must_left().is_empty():
		# Co-op: whoever gets there first wakes him.
		var here: Array = [player] + get_tree().get_nodes_in_group("remote_player")
		if not _layout.boss.is_empty() and here.any(func(p: Node2D) -> bool: return p.is_alive() and reached(p, _layout.boss)):
			_start_boss()

	# Boss warning countdown
	if _boss_warning_t >= 0.0:
		_boss_warning_t -= delta
		if _boss_warning_t < 0.0:
			_spawn_boss()


## Height "where is the floor?" is asked from: a jump doesn't change it.
func _look_from() -> void:
	var y := player.global_position.y
	if _in_arena:
		y = _court.w
	elif player.is_on_floor() or y > _stand or y < _stand - 400.0:
		_stand = y
	else:
		y = _stand
	MapGen.eye_y = y - 40.0


## Groups the way on still needs beaten.
func must_left() -> Array:
	return range(_layout.arenas.size()).filter(func(i: int) -> bool: return _layout.arenas[i].get("must", false) and not MapGen.won.has(i))


## ... and those whose turn it is.
func open_groups() -> Array:
	var left := must_left()
	if left.is_empty():
		return []
	for f: Array in _layout.get("free", []):
		if left[0] >= f[0] and left[0] < f[1]:
			return left.filter(func(i: int) -> bool: return i < f[1])
	return [left[0]]


## Is this player inside that arena, on its floor or above it?
func reached(p: Node2D, a: Dictionary) -> bool:
	var at: Vector3 = a.at
	var y := p.global_position.y
	return Vector2(p.global_position.x - at.x, p.depth - at.z).length() < float(a.r) * 0.8 and y < at.y + 140.0 and y > at.y - 700.0


func _start_boss() -> void:
	_boss_started = true
	var b: Dictionary = _layout.boss
	_lock_arena(Vector4(b.at.x, b.at.z, b.r, b.at.y))
	_boss_warning_t = BOSS_WARNING_TIME
	boss_warning.emit()


func _spawn_boss() -> void:
	var boss: Enemy = BossScript.new()
	boss.setup("boss", GameState.enemy_mult())
	boss.def = StageData.boss_def(GameState.stage)
	boss.display_name = boss.def.name
	boss.title = boss.def.title
	var dir := Vector2.from_angle(_layout.boss.yaw) * _court.z * 0.6
	boss.position = Vector2(_court.x + dir.x, _court.w - 500.0)
	boss.depth = 0.0 if Deep.flat else _court.y + dir.y
	boss.court = _court
	boss.died.connect(_on_enemy_died)
	add_child(boss)
	_alive.append(boss)
	boss_spawned.emit(boss)


## An enemy of the stage, not on the map yet. "key!" in a list = always an elite
## (story casts, StoryData.CASTS).
func make(key: String) -> Enemy:
	var forced := key.ends_with("!")
	key = key.trim_suffix("!")
	var e: Enemy = EnemyScript.new()
	e.setup(key, GameState.enemy_mult())
	e.theme_tint = EnemyData.enemy_tint(GameState.stage)
	if forced or randf() < EnemyData.elite_chance(GameState.power_stage()) + StageData.mod("elite_add", 0.0) + _elite_extra():
		e.make_elite(EnemyData.elite_affixes(GameState.stage).pick_random())
	e.died.connect(_on_enemy_died)
	return e


## Difficulty: more or fewer elites, but never any in stage 1.
func _elite_extra() -> float:
	return DifficultyData.val("elite_add") if GameState.power_stage() > 1 else 0.0


## A boss's double: same look and moves, little HP (boss_core.gd "split").
## x: in the lane of whoever calls it.
func spawn_decoy(src: Enemy, x: float) -> Enemy:
	var e: Enemy = BossScript.new()
	e.setup("decoy", GameState.enemy_mult())
	e.def = src.def
	e.decoy = true
	e.bar_i = src.bar_i
	e.display_name = src.display_name
	e.position = Vector2(x, src.position.y)
	e.court = src.court
	e.died.connect(_on_enemy_died)
	add_child(e)
	_alive.append(e)
	return e


## Boss helpers (summons, shadow clones) spawn at x, dropping in. `from`: what
## crawls out of an enemy when it dies.
func spawn_minion(key: String, x: float, hp_mult := 1.0, from: Enemy = null) -> Enemy:
	var e: Enemy = EnemyScript.new()
	e.setup(key, GameState.enemy_mult() * hp_mult)
	e.theme_tint = EnemyData.enemy_tint(GameState.stage)
	e.died.connect(_on_enemy_died)
	if from and from.grp >= 0:
		e.position = Vector2(x, from.position.y - 20.0)
		e.court = from.court
		groups.join(e, from.grp)
		return e
	e.position = Vector2(x, (_court.w if _in_arena else MapGen.eye_y) - 160.0)
	e.court = _court
	add_child(e)
	if _in_arena:
		var at := e.in_court(Vector2(e.position.x, e.depth), float(e.data.size.x) * 0.5 + 40.0)
		e.set_spot(Vector3(at.x, e.position.y, at.y))
	_alive.append(e)
	return e


func _on_enemy_died(e: Enemy) -> void:
	_alive.erase(e)
	enemy_killed.emit(e)
	groups.lost(e)
	# Boss down: its summons vanish with it (the host's kills reach the guest).
	if e.type_key == "boss" and not e.net_puppet:
		for other in _alive.duplicate():
			if is_instance_valid(other) and other.ai != other.AI.DEAD:
				other.take_hit(int(other.hp) + 1, Vector2(0, -200), false)
		groups.scatter()


# ---------------------------------------------------------------------------
# Arena lock
# ---------------------------------------------------------------------------

func _lock_arena(court: Vector4) -> void:
	_in_arena = true
	_court = court
	_late = 0.0
	if Net.is_host() and Net.coop:
		Net.coop.host_event({"t": "arena", "c": net_arena()})
	redraw()


## Hält eine Figur im gesperrten Kampfplatz, sobald sie darin ist.
func hold(p: PaintBody) -> void:
	if not _in_arena:
		return
	var d := Vector2(p.global_position.x - _court.x, p.depth - _court.y)
	var most := _court.z - 16.0
	if d.length() > most and d.length() < most + 60.0 and absf(p.global_position.y - _court.w) < 900.0:
		d = d.normalized() * most
		p.global_position.x = _court.x + d.x
		p.depth = 0.0 if Deep.flat else _court.y + d.y


func _missing() -> bool:
	var p := player.global_position
	return Vector2(p.x - _court.x, player.depth - _court.y).length() > _court.z + 30.0 or p.y > _court.w + 200.0 or p.y < _court.w - 1500.0


## Whoever isn't there when the fight starts can't always get in, so they are
## brought.
func _fetch_player(delta: float) -> void:
	if not _in_arena or not player.is_alive() or not _missing():
		_late = 0.0
		return
	_late += delta
	if _late < (2.5 if Net.is_coop() else 5.0):
		return
	_late = 0.0
	GameFeel.hit_spark(player.global_position + Vector2(0, -40), 0.0, Color(0.7, 0.5, 1.0), 2.0)
	player.set_spot(Vector3(_court.x, _court.w - 6.0, _court.y))
	player.velocity = Vector2.ZERO
	GameFeel.hit_spark(player.global_position + Vector2(0, -40), 0.0, Color(0.7, 0.5, 1.0), 2.0)
	View.cam.snap()


# ---------------------------------------------------------------------------
# The way on
# ---------------------------------------------------------------------------

## Where it goes on: the next group the way needs beaten, the boss.
func goal() -> Vector3:
	var next := open_groups()
	if next.is_empty():
		return _layout.path[-1] if _layout.boss.is_empty() else _layout.boss.at
	var here := player.spot() as Vector3
	var best := Vector3.INF
	for i: int in next:
		var a: Vector3 = _layout.arenas[i].at
		if not best.is_finite() or a.distance_squared_to(here) < best.distance_squared_to(here):
			best = a
	return best


## "Weiter den Weg entlang" and so on, for the banner after a group.
func way_text() -> String:
	var from: Vector3 = player.spot()
	var to := goal()
	if from.distance_to(to) < 600.0 and not open_groups().is_empty():
		return "Gleich geht es weiter"
	var ids := MapGen.route(MapGen.way_index(from), MapGen.way_index(to))
	var at := from
	for k in ids.size():
		if at.distance_to(from) > 1400.0:
			break
		var next: Vector3 = _layout.path[ids[k]]
		if k > 0 and not MapGen.portal_between(_layout.path[ids[k - 1]], next).is_empty():
			return "Weiter durch den Riss"
		at = next
	if absf(at.y - from.y) > 350.0:
		return "Weiter nach oben ↑" if at.y < from.y else "Weiter nach unten ↓"
	return "Weiter den Weg entlang"


## First line of what to do, on the chapter card.
func start_text() -> String:
	var way: Array = _layout.path
	if way.size() < 6:
		return "Lauf den Weg entlang"
	var d: float = way[5].y - way[0].y
	if absf(d) > 400.0:
		return "Klettere nach oben ↑" if d < 0.0 else "Spring nach unten ↓"
	return "Lauf den Weg entlang"


## Whoever hasn't moved on for a while sees a small light that flies ahead.
func _guide(delta: float) -> void:
	if StageData.peaceful() or _layout.path.size() < 2:
		return
	if fighting() or not player.is_alive():
		_guide_t = 0.0
		return
	_guide_t += delta
	if _guide_t > 3.0:
		_guide_to = MapGen.next_step(player.spot(), goal())
		redraw()


func _draw_guide() -> void:
	if _guide_t < 3.0 or not _guide_to.is_finite() or View.drawing != self:
		return
	var from: Vector3 = player.spot() + Vector3(0, -60, 0)
	var d := _guide_to + Vector3(0, -60, 0) - from
	if d.length() < 60.0:
		return
	d = d.normalized()
	for i in 3:
		var k := fmod(_guide_t * 0.7 + i / 3.0, 1.0)
		var c := Color(1.0, 0.86, 0.5, sin(k * PI) * 0.8)
		var at := from + d * (70.0 + 110.0 * k)
		sketch.ball3(at, Vector3.ONE * (4.0 + 3.0 * sin(k * PI)), c)
		sketch.glow3(at, 34.0, Color(c, c.a * 0.5))


## Is the boss arena locked (or the one of the prologue)?
func in_arena() -> bool:
	return _in_arena


## Is an awake enemy close to our player, or the boss here?
func fighting() -> bool:
	return _in_arena or _fight


func _watch_fight(delta: float) -> void:
	_fight_t -= delta
	if _fight_t > 0.0:
		return
	_fight_t = 0.2
	var at := player.global_position
	_fight = get_tree().get_nodes_in_group("enemies").any(func(e: Node) -> bool:
		return e is Enemy and e.awake and e.ai != e.AI.DEAD and Deep.dist(e, player) < 800.0 and absf(e.global_position.y - at.y) < 420.0)


func _unlock_arena() -> void:
	_in_arena = false
	_court = Vector4.ZERO
	if Net.is_host() and Net.coop:
		Net.coop.host_event({"t": "arena", "c": []})
	redraw()


# ---------------------------------------------------------------------------
# Online co-op
# ---------------------------------------------------------------------------

## [x, depth, radius, height] of the locked arena, [] when free.
func net_arena() -> Array:
	return [_court.x, _court.y, _court.z, _court.w] if _in_arena else []


## [groups beaten, groups met] for a guest who joins now.
func net_run() -> Array:
	return [MapGen.won.keys(), groups.met.keys()]


func net_set_run(a: Array) -> void:
	groups.clear()   # what stood here before we joined
	if a.size() < 2:
		return
	for i in a[0]:
		net_beaten(int(i))
	for i in a[1]:
		groups.met[int(i)] = true


## Guest: group `i` is beaten.
func net_beaten(i: int) -> void:
	MapGen.won[i] = true
	MapGen.cleared = MapGen.won.size()


## Guest: walls as the host has them.
func net_set_arena(a: Array) -> void:
	if a.size() >= 4:
		_lock_arena(Vector4(a[0], a[1], a[2], a[3]))
	elif _in_arena:
		_unlock_arena()


## Guest: a mirrored enemy (coop.gd creates it from the host's snapshot).
func add_puppet(e: Enemy) -> void:
	if _in_arena:
		e.court = _court
	e.died.connect(_on_enemy_died)
	add_child(e)


## The locked arena, radius 0 when free.
func court() -> Vector4:
	return _court


var _drawn := false

func _process(_delta: float) -> void:
	if fighting() or _drawn:
		_drawn = fighting()
		redraw()


## Ein Ring aus Licht um den gesperrten Kampfplatz, höher, wo man nah ist.
func _draw() -> void:
	_draw_guide()
	if not _in_arena or View.drawing != self:
		return
	var c := Color(1.0, 0.75, 0.3) if StageData.prologue else Color(0.62, 0.35, 1.0)
	var mid := Vector3(_court.x, _court.w, _court.y)
	const N := 72
	for i in N:
		var a := TAU * i / N
		var e := TAU * (i + 1) / N
		var p := mid + Vector3(cos(a), 0, sin(a)) * _court.z
		var q := mid + Vector3(cos(e), 0, sin(e)) * _court.z
		var near := clampf(1.0 - (Vector2(player.global_position.x - p.x, player.depth - p.z).length() - 80.0) / 420.0, 0.0, 1.0)
		var up := Vector3(0, -30.0 - 190.0 * near, 0)
		sketch.rod3(p + Vector3(0, -6, 0), q + Vector3(0, -6, 0), 2.5, Color(c.lightened(0.4), 0.8))
		sketch.tri3(p, q, q + up, 1.0, Color(c, 0.05 + 0.2 * near))
		sketch.tri3(p, q + up, p + up, 1.0, Color(c, 0.05 + 0.2 * near))
