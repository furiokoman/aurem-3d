extends Boss
## Vael in the prologue. As the teacher he only walks ahead, talks and shows
## things, and nothing can hurt him. For the last lesson he becomes a normal
## boss with a practice sword (start_fight); once he has taken enough he
## lowers it (`beaten`), he never dies.

signal beaten

const WALK_SPEED := 300.0
## One hit takes at most / at least this share of his bar, so the lesson has
## the same length for a beginner and for a save that plays it again.
const HIT_MAX := 0.05
const HIT_MIN := 0.022

var fighting := false
var goal_s := NAN
## How far up the hill he is (PrologueData.at).
var s := 0.0
var bowing := false

var _swing_t := 0.0
var _ghost_t := 0.0
var _bow := 0.0


func _ready() -> void:
	def = PrologueData.VAEL
	display_name = def.name
	super._ready()
	remove_from_group("enemies")
	_take_place()


func level() -> int:
	return GameState.level + 1


func walk_to(x: float) -> void:
	goal_s = x


func walking() -> bool:
	return not is_nan(goal_s)


## Pose for showing a skill.
func swing() -> void:
	_swing_t = 0.45


func show_clones() -> void:
	_ghost_t = 1.8


func start_fight(bounds: Vector4) -> void:
	goal_s = NAN
	fighting = true
	court = bounds
	_gy = bounds.w
	hp = max_hp
	add_to_group("enemies")
	_set_ai(AI.IDLE)


func take_hit(amount: int, knockback: Vector2, crit: bool) -> void:
	if fighting:
		super.take_hit(clampi(amount, ceili(max_hp * HIT_MIN), ceili(max_hp * HIT_MAX)), knockback, crit)


func _die(_knockback: Vector2) -> void:
	if not fighting:
		return
	fighting = false
	remove_from_group("enemies")
	velocity = Vector2.ZERO
	stunned = 0.0
	slowed = 0.0
	rooted = 0.0
	_push_t = 0.0
	_bleed_t = 0.0
	_burn_t = 0.0
	_markers.clear()
	hp = 1.0
	_set_ai(AI.IDLE)
	beaten.emit()


func _physics_process(delta: float) -> void:
	if fighting:
		super._physics_process(delta)
		return
	_anim += delta
	_flash = maxf(0.0, _flash - delta)
	_ghost_t = maxf(0.0, _ghost_t - delta)
	_bow = move_toward(_bow, 1.0 if bowing else 0.0, delta * 2.0)
	if _swing_t > 0.0:
		_swing_t -= delta
		ai = AI.ATTACK if _swing_t > 0.0 else AI.IDLE
	velocity = Vector2.ZERO
	if walking():
		var way := signf(goal_s - s)
		# The numbers along the way are not all equally far apart.
		var tight := maxf(PrologueData.at(s + 4.0).distance_to(PrologueData.at(s - 4.0)) / 8.0, 0.2)
		s = move_toward(s, goal_s, WALK_SPEED / tight * delta)
		_face(PrologueData.ahead(s) * way)
		velocity.x = facing * WALK_SPEED
		if is_equal_approx(s, goal_s):
			goal_s = NAN
	elif _swing_t > 0.0:
		_face(PrologueData.ahead(s))   # shows it to the puppets, not to the player
	elif is_instance_valid(player):
		_face(Vector2(player.global_position.x - global_position.x, player.depth - depth))
	# Up a step before he reaches it, down after it; over a pit in one bound.
	var here := PrologueData.at(s)
	var y := MapGen.floor_of(here + Vector3(0, -120, 0))
	if walking():
		y = minf(y, MapGen.floor_of(PrologueData.at(goal_s if absf(goal_s - s) < 14.0 else s + 14.0 * signf(goal_s - s)) + Vector3(0, -200, 0)))
	if not is_finite(MapGen.ground_of(here + Vector3(0, -120, 0))):
		y -= 70.0
	global_position = Vector2(here.x, move_toward(global_position.y, y, 900.0 * delta))
	depth = 0.0 if Deep.flat else here.z
	redraw()


func _take_place() -> void:
	var here := PrologueData.at(s)
	here.y = MapGen.floor_of(here + Vector3(0, -120, 0))
	set_spot(here)
	_face(PrologueData.ahead(s))


func _face(way: Vector2) -> void:
	if way.length() < 0.01:
		return
	lane = Vector2.RIGHT if Deep.flat else Deep.lane_of(way)
	facing = 1.0 if lane.dot(way) >= 0.0 else -1.0


## In 3D: zwei Abbilder neben ihm, solange er die Trugbilder zeigt.
var _twins: Array = []


func look(delta: float) -> void:
	super(delta)
	if _ghost_t > 0.0 and _twins.is_empty():
		for i in 2:
			_twins.append(View.figure(self, BossLook.new()))
	elif _ghost_t <= 0.0 and not _twins.is_empty():
		for t: Rig in _twins:
			t.queue_free()
		_twins.clear()
	for i in _twins.size():
		var t: Rig = _twins[i]
		t.look(delta)
		t.position += t.basis.x.normalized() * (i * 2.0 - 1.0) * minf(1.0, (1.8 - _ghost_t) * 4.0) * 1.4
		t.set_fade(0.6 * minf(1.0, _ghost_t * 3.0))
	if _bow > 0.0:
		rig.pose.torso = Vector3(-46.0 * _bow, 0, 0)
		rig.pose.head = Vector3(-16.0 * _bow, 0, 0)
		rig.apply()


func _draw() -> void:
	if rig:
		if fighting:
			super._draw()
		return
	pen_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.25))
	pen_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.28))
	pen_set_transform(Vector2.ZERO)
	if _ghost_t > 0.0:
		for side: float in [-1.0, 1.0]:
			pen_set_transform(Vector2(side * minf(1.0, (1.8 - _ghost_t) * 4.0) * 70.0, 0))
			BossArt.draw(self, facing, 0.0, false, 0.45 * minf(1.0, _ghost_t * 3.0))
		pen_set_transform(Vector2.ZERO)
	if _bow > 0.0:
		# Leans forward from the feet, they stay where they are.
		pen_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-0.34 * facing * _bow, 1.0 - 0.1 * _bow), Vector2.ZERO))
	super._draw()
	pen_set_transform(Vector2.ZERO)
