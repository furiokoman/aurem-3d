extends "res://scripts/enemies/enemy_body.gd"
## The enemies of the stage stand on the map from the start, in groups
## (scripts/world/enemy_groups.gd). Asleep, they walk up and down a little
## until they notice a player. Awake, they fight on the stretch of ground they
## stand on (`arena`), and when the player is somewhere else they follow along
## the way of the map (MapGen `path`), over gaps, up ledges, through portals.
## On the way they take no part in physics, so they never get stuck.

## Speed on the way, and out of sight.
const RUN := [150.0, 260.0]
const RUN_FAR := 320.0
## A walker this far below the target can't jump to it.
const TOO_HIGH := 440.0
## Farther away it takes the way, also on open ground.
const TOO_FAR := 950.0

## Seen by the players from the start, but far from all of them: not there.
var dozing := false
## Too many fight already: it holds back.
var waiting := false
## ... and so many do that it stays out of the picture.
var behind := false
## While the boss is fought: his ground (like `court`), it waits around it.
var camp := Vector4.ZERO
## Where it stands while asleep, how far it strolls, and its point of the way.
var home := Vector3.ZERO
var stroll := 0.0
var way := -1
## > 0: seconds until it wakes, because its neighbour did.
var alarm := 0.0

var _stand := INF            # height of the ground it stood on last
var _from_to := [Vector2.ZERO, Vector2.ZERO]   # (x, depth): how far it can walk
var _reach := true           # the target is on the same stretch
var _look_t := randf() * 0.3
var _route: Array = []       # points of the way still to pass
var _last := -1              # the point it passed last
var _leg := -1               # the point it is running to
var _from := Vector3.ZERO
var _k := 0.0
var _runs := false
var _rest := 0.0
var _pace := randf_range(0.88, 1.12)
var _stuck_t := 0.0
var _stuck_at := Vector2.ZERO
var _force := 0.0
var _seat := Vector3.INF      # where it waits, and from where it chose that
var _seat_at := Vector3.ZERO
var _gap := randf_range(560.0, 860.0)


func wake(hit := false) -> void:
	if awake or net_puppet or ai == AI.DEAD:
		return
	awake = true
	alarm = 0.0
	doze(false)
	_stand = home.y
	if ai == AI.IDLE:
		_set_ai(AI.CHASE)
	if hit:
		woke.emit(self)


## Back to sleep where it is (types that can't follow anybody).
func calm() -> void:
	awake = false
	home = spot()
	stroll = 0.0
	velocity = Vector2.ZERO
	_set_ai(AI.IDLE)


## Far from every player it costs nothing.
func doze(on: bool) -> void:
	if on == dozing:
		return
	dozing = on
	visible = not on
	set_physics_process(not on)
	if on:
		remove_from_group("enemies")
	else:
		add_to_group("enemies")


## Types that stay where they are.
func rooted_type() -> bool:
	return data.ai in ["turret", "grabber"]


func is_travelling() -> bool:
	return not _route.is_empty()


func is_buried() -> bool:
	return super.is_buried() and awake and _route.is_empty()


func _sleep(delta: float) -> bool:
	if awake:
		return false
	_anim += delta
	_spawn_t += delta
	_hp_bar = maxf(0.0, _hp_bar - delta)
	slowed = maxf(0.0, slowed - delta)
	if stunned > 0.0 or rooted > 0.0 or _burn_t > 0.0 or _bleed_t > 0.0:
		wake(true)
		return false
	if alarm > 0.0:
		alarm -= delta
		if alarm <= 0.0:
			wake()
			return false
	if _is_flyer():
		set_spot(home + Vector3(sin(_anim * 0.7) * stroll, sin(_anim * 2.0) * 10.0, 0))
	elif stroll > 0.0:
		# A few steps, a pause, back again.
		var t := fmod(_anim * 0.16 * _pace + _pace * 7.0, 1.0)
		var k := clampf(t * 4.0, 0.0, 1.0) if t < 0.5 else 1.0 - clampf((t - 0.5) * 4.0, 0.0, 1.0)
		var x := lerpf(-stroll, stroll, k)
		var at := Vector2(home.x + lane.x * x, home.z + lane.y * x)
		var gone := (at - Vector2(position.x, depth)).dot(lane)
		if absf(gone) > 0.05:
			facing = signf(gone)
			var y := MapGen.ground_of(Vector3(at.x, position.y, at.y))
			set_spot(Vector3(at.x, y if absf(y - position.y) < 30.0 else position.y, at.y))
	_repaint()
	return true


func _own_eye() -> float:
	return maxf(global_position.y, _stand if _stand < INF else -INF) - 10.0


# ---------------------------------------------------------------------------
# Awake
# ---------------------------------------------------------------------------

func _roam(delta: float) -> bool:
	if _leg < 0 and _route.is_empty() and is_on_floor():
		_stand = global_position.y
	if MapGen.fallen(spot()):
		hp = maxf(1.0, hp - max_hp * FALL_DAMAGE)
		set_spot(MapGen.rescue(spot()) + Vector3(0, -2, 0))
		velocity = Vector2.ZERO
		_stand = global_position.y
		_route.clear()
		_rest = 1.0
		_look_t = 0.0
	_rest = maxf(0.0, _rest - delta)
	_force = maxf(0.0, _force - delta)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.3
		_survey()
	elif court.z <= 0.0 and not _is_flyer():
		var a := Deep.into(_from_to[0].x, _from_to[0].y)
		var b := Deep.into(_from_to[1].x, _from_to[1].y)
		arena = Vector2(minf(minf(a, b), global_position.x), maxf(maxf(a, b), global_position.x))
	if stunned > 0.0 or _push_t > 0.0 or _lunge > 0.0 or _grab != null or not ai in [AI.IDLE, AI.CHASE] \
			or not is_instance_valid(player) or not player.is_alive():
		_stop()
		return false
	if waiting and _leg < 0 and (is_on_floor() or _is_flyer()) and _holds():
		_stop()
		velocity = Vector2.ZERO
		if court.z > 0.0:
			# Out of the way, to the edge of the boss's ground.
			var out := Vector2(global_position.x - court.x, depth - court.y)
			out = Vector2(court.x, court.y) + (out.normalized() if out.length() > 1.0 else Vector2.RIGHT) * court.z * 0.85
			var to := out - Vector2(global_position.x, depth)
			if to.length() > 20.0:
				Deep.turn(self, Deep.lane_of(to))
				velocity.x = 240.0 * signf(to.dot(lane))
				_mind_edge()
				Deep.slide(self)
		else:
			_scatter(delta)
		facing = signf(Deep.at(player).x - global_position.x) if Deep.at(player).x != global_position.x else facing
		_repaint()
		return true
	if _reach and (_leg < 0 or (_runs and _k < 1.0)):
		_stop()
		return false
	if rooted_type() or rooted > 0.0 or _rest > 0.0 or (_leg < 0 and _route.is_empty() and not is_on_floor() and not _is_flyer()):
		return false
	return _travel(delta)


## Those who hold back arrive at the same point of the way: each looks for a
## place of its own around it, not all on one spot.
func _scatter(delta: float) -> void:
	var here := spot()
	if not _seat.is_finite() or Vector2(here.x - _seat_at.x, here.z - _seat_at.z).length() > 420.0:
		_seat_at = here
		_seat = here
		var taken := get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e != self and e.waiting and e._seat.is_finite())
		for i in 26:
			var a := randf() * TAU
			var q := here + Vector3(cos(a), 0, sin(a)) * lerpf(380.0, 50.0, i / 25.0) * randf_range(0.6, 1.0)
			var room := 55.0 if i < 16 else 34.0
			if taken.any(func(e: Node) -> bool: return Vector2(e._seat.x - q.x, e._seat.z - q.z).length() < room):
				continue
			if _is_flyer():   # over the edge is fine for them
				q.y = here.y + randf_range(-60.0, 30.0)
				if Solid.between(here + Vector3(0, -30, 0), q + Vector3(0, -30, 0)):
					continue
			else:
				q.y = _stroll_to(here, q)
				if not is_finite(q.y):
					continue
			_seat = q
			break
		if _seat == here and _gap > 330.0 and taken.any(func(e: Node) -> bool: return Vector2(e._seat.x - here.x, e._seat.z - here.z).length() < 34.0):
			# A small rock, and it is full: on to the next place.
			_gap = maxf(330.0, _gap - 160.0)
			_seat = Vector3.INF
			return
	var to := Vector2(_seat.x - here.x, _seat.z - here.z)
	if to.length() < 6.0:
		return
	var on := Vector2(here.x, here.z).move_toward(Vector2(_seat.x, _seat.z), 150.0 * _pace * delta)
	var y := move_toward(here.y, _seat.y, 150.0 * delta)
	if not _is_flyer():
		y = MapGen.ground_of(Vector3(on.x, here.y - 10.0, on.y))
		if absf(y - here.y) > 60.0:
			_seat = here
			return
	set_spot(Vector3(on.x, y, on.y))


## The ground at `to` if one gets there step by step, INF if not.
func _stroll_to(from: Vector3, to: Vector3) -> float:
	var y := MapGen.ground_of(from + Vector3(0, -10, 0))
	var n := maxi(1, ceili(Vector2(to.x - from.x, to.z - from.z).length() / 30.0))
	for i in range(1, n + 1):
		var p := from.lerp(to, i / float(n))
		var next := MapGen.ground_of(Vector3(p.x, y - 10.0, p.z))
		if not is_finite(next) or absf(next - y) > 50.0:
			return INF
		y = next
	return y


func _holds() -> bool:
	var gap := _gap + (500.0 if behind else 0.0)
	if camp.z > 0.0:
		return Vector2(global_position.x - camp.x, depth - camp.y).length() < camp.z + gap * 0.5 and absf(global_position.y - camp.w) < 700.0
	return Vector2(player.global_position.x - global_position.x, Deep.z(player) - depth).length() < gap and absf(player.global_position.y - global_position.y) < 500.0


func _stop() -> void:
	_route.clear()
	_detour = Vector3.INF
	_leg = -1


## Where may it walk, and is the target there?
func _survey() -> void:
	if court.z > 0.0:
		_reach = true
		return
	if _is_flyer():
		arena = Vector2(-INF, INF)
	else:
		_measure()
	if not is_instance_valid(player):
		return
	_reach = _force <= 0.0 and _can_reach()
	# Something it can't walk past (a rock, a closed way): around it.
	var here := Vector2(global_position.x, depth)
	if here.distance_to(_stuck_at) > 14.0 or not _reach or ai != AI.CHASE or Deep.dist(player, self) < 180.0 or data.speed <= 0.0 or waiting:
		_stuck_at = here
		_stuck_t = 0.0
	else:
		_stuck_t += 0.3
		if _stuck_t > 0.8 and not data.has("keep_distance"):
			_stuck_t = 0.0
			_around()
	if not _reach and not _route.is_empty():
		_plan(_route[0])


## Wie weit reicht der Boden in seiner Bahn, nach beiden Seiten?
func _measure() -> void:
	var eye := Vector3(global_position.x, minf(_stand, global_position.y + 300.0) if _stand < INF else global_position.y, depth)
	for i in 2:
		var way := lane * (-1.0 if i == 0 else 1.0)
		var y := eye.y
		var far := 0.0
		while far < 640.0:
			var q := eye + Vector3(way.x, 0, way.y) * (far + 80.0)
			var g := MapGen.ground_of(Vector3(q.x, y, q.z))
			if absf(g - y) > 90.0 or (i + int(far / 80.0)) % 2 == 0 and Solid.between(Vector3(q.x - way.x * 80.0, y - 50.0, q.z - way.y * 80.0), Vector3(q.x, g - 50.0, q.z)):
				break
			y = g
			far += 80.0
		_from_to[i] = Vector2(eye.x, eye.z) + way * (far + 30.0)
	arena = Vector2(Deep.into(_from_to[0].x, _from_to[0].y), Deep.into(_from_to[1].x, _from_to[1].y))


## Steht etwas im Weg: ein Bogen zur Seite, wo Platz ist, sonst über den Weg.
func _around() -> void:
	var to := Vector2(player.global_position.x - global_position.x, Deep.z(player) - depth).normalized()
	for a: float in ([0.9, -0.9, 1.5, -1.5] if randf() < 0.5 else [-0.9, 0.9, -1.5, 1.5]):
		var q := to.rotated(a) * 170.0
		var goal := spot() + Vector3(q.x, 0, q.y)
		goal.y = MapGen.ground_of(goal + Vector3(0, -30, 0))
		if is_finite(goal.y) and MapGen.runs(spot(), goal):
			_detour = goal
			_reach = false
			return
	_force = 2.0
	_reach = false


var _detour := Vector3.INF


func _can_reach() -> bool:
	var t := Vector3(player.global_position.x, player.global_position.y, Deep.z(player))
	var flat := Vector2(t.x - global_position.x, t.z - depth).length()
	if _is_flyer():
		var mid := Vector3(0, -40, 0)
		return spot().distance_to(t) < 720.0 and not MapGen.covered(spot() + mid, t + mid)
	if flat > TOO_FAR:
		return false
	if flat < 200.0 and absf(t.y - global_position.y) < 170.0:
		return true
	var y := MapGen.ground_of(t)
	if not is_finite(y) or t.y < _stand - TOO_HIGH:
		return false
	return MapGen.runs(Vector3(global_position.x, _stand if _stand < INF else global_position.y, depth), Vector3(t.x, y, t.z))


func _plan(from: int) -> void:
	_route = MapGen.route(from, MapGen.way_index(Vector3(player.global_position.x, player.global_position.y, Deep.z(player))))


## Along the way to the target. false = there is no nearer point.
func _travel(delta: float) -> bool:
	var goal: Vector3
	if _detour.is_finite():
		goal = _detour
	else:
		if _route.is_empty():
			var i := MapGen.way_index(spot())
			_plan(i)
			if _route.size() < 2:
				_route.clear()
				return false
			# Not back to a point it is already past.
			var way_on: Vector3 = MapGen.current.path[_route[1]]
			if MapGen.runs(spot(), way_on) and MapGen.portal_between(MapGen.current.path[i], way_on).is_empty():
				_last = _route.pop_front()
		goal = MapGen.current.path[_route[0]]
	var id: int = -7 if _detour.is_finite() else _route[0]
	var v := RUN_FAR
	if _in_picture():
		v = clampf(float(data.speed) * 1.25, RUN[0], RUN[1]) * _pace
		if slowed > 0.0:
			v *= 0.55
	if _leg != id:
		_leg = id
		_from = spot()
		_k = 0.0
		var door: Dictionary = MapGen.portal_between(MapGen.current.path[_last], goal) if _last >= 0 and id >= 0 else {}
		if not door.is_empty():
			if not (door.has("open") if door.has("lock") else MapGen.leads_on(door)):
				_leg = -1
				velocity = Vector2.ZERO
				return true
			_k = 1.0
			GameFeel.hit_spark(Vector2(goal.x, goal.y - 40.0), 0.0, Color(0.7, 0.5, 1.0), 1.4)
		_runs = not _is_flyer() and MapGen.runs(_from, goal)
	var to := goal + (Vector3(0, -90, 0) if _is_flyer() else Vector3.ZERO)
	var was := spot()
	var flat := Vector2(to.x - was.x, to.z - was.z)
	if flat.length() > 4.0 and not Deep.flat:
		Deep.turn(self, Deep.lane_of(flat))
		Deep.refresh(self)
	facing = signf(flat.dot(lane)) if flat.length() > 2.0 else facing
	var speed := 0.0
	if _runs and _k < 1.0:
		var on := Vector2(was.x, was.z).move_toward(Vector2(to.x, to.z), v * delta)
		var gy := MapGen.ground_of(Vector3(on.x, was.y - 10.0, on.y))
		set_spot(Vector3(on.x, gy if absf(gy - was.y) < 80.0 else lerpf(was.y, to.y, 0.2), on.y))
		speed = v
		if on.distance_to(Vector2(to.x, to.z)) < 2.0:
			_k = 1.0
	elif _k < 1.0:
		# In an arc over whatever lies between.
		var far := _from.distance_to(to)
		_k = minf(1.0, _k + delta * maxf(v, far * 0.8) / maxf(far, 90.0))
		var arc := 0.0 if _is_flyer() else 46.0 + maxf(0.0, _from.y - to.y) * 0.25 + minf(far, 400.0) * 0.12
		set_spot(_from.lerp(to, _k) - Vector3(0, arc * 4.0 * _k * (1.0 - _k), 0))
		speed = maxf(v, far * 0.8)
	velocity = Vector2(facing * speed, (global_position.y - was.y) / delta).limit_length(700.0)
	if _k >= 1.0:
		set_spot(to)
		_stand = goal.y
		if _detour.is_finite():
			_detour = Vector3.INF
			_look_t = 0.0
		else:
			_last = _route.pop_front()
		_leg = -1
		velocity = Vector2.ZERO
	if ai != AI.CHASE:
		_set_ai(AI.CHASE)
	_t = 0.0
	_repaint()
	return true
