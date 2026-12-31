extends SceneTree
## Walks through a stage the way a player does, only with running and jumping.
## It runs past every enemy and strikes down only the groups the map needs
## beaten. Proves that a map can be finished:
##
##   WALK=1,2,21 godot --headless --fixed-fps 60 --script res://tests/walker.gd
##
## FIGHT=1 beats everybody it meets. TRACE=1 prints where it is. FROM=5 starts
## at the arena of group 5 with the groups before it beaten.
##
## Prints "WALK <stage> ok <seconds>" once the boss fight begins, "STUCK" with
## the place where it got no further otherwise.

const LIMIT := 45.0     # seconds without getting further

var _started := false
var _map: GDScript
var _solid: GDScript


func _process(_d: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_map = load("res://data/map_gen.gd")
	_clock_now = load("res://scripts/world/map_clock.gd").now
	_solid = load("res://scripts/deep/solid.gd")
	root.get_node("View").side_on = true      # links ist x, vorn ist z: keine Kamera
	root.get_node("Sfx").muted = true
	root.get_node("Music").process_mode = Node.PROCESS_MODE_DISABLED
	var bad := 0
	for s: String in OS.get_environment("WALK").split(","):
		if not await _walk(int(s)):
			bad += 1
	print("WALK done, %d stuck" % bad)
	quit(1 if bad > 0 else 0)


var _ids: Array = []      # what is left of the way, numbers of points
var _to := -1             # where these lead
var _from := Vector3.ZERO # the point it comes from
var _hold := 0.0
var _seen := Vector3.ZERO
var _waits := 0.0
var _ages := {}           # point that comes and goes -> seconds it has been there, -1 = not seen
var _been := {}
var _left := Vector3.ZERO  # where it last had ground under its feet
var _clock_now: Callable
var _lost := 0.0
var _drop := 0.0          # so long it has been far below the point it wants to reach
var _side := 1.0          # on which side it walks round things
var _side_t := 0.0
var _side_n := 0
var _held := 0.0
var _ring_at := -99.0
var _over := 0.0
var _was := Vector3.ZERO


func _walk(stage: int) -> bool:
	var gs := root.get_node("GameState")
	gs.reset()
	gs.show_title = false
	gs.tutorial = ["off"]
	gs.stage = stage
	change_scene_to_file("res://scenes/main.tscn")
	for i in 5:
		await physics_frame
	var main: Node = current_scene
	main.tutorial.process_mode = Node.PROCESS_MODE_DISABLED
	var p: Node = main.player
	var d: Node = main.director
	_ids = []
	_ages = {}
	_been = {}
	var skip := int(OS.get_environment("FROM"))
	if skip > 0:
		for i in skip:
			d.net_beaten(i)
		p.set_spot(_map.current.arenas[skip].at + Vector3(0, -10, 0))
	var t := 0.0
	var since := 0.0
	var best := INF
	var beaten := 0
	var falls := 0
	var waited := 0.0
	while true:
		await physics_frame
		t += 1.0 / 60.0
		since += 1.0 / 60.0
		Engine.time_scale = 1.0   # hit stops run on the real clock, this doesn't
		p.stats.max_hp = 1000000.0
		p.hp = p.stats.max_hp
		p.energy = 0.0
		p._iframes = 1.0
		if d._boss_started:
			_press(Vector2.ZERO, false)
			print("WALK %d ok %d s, %d falls, %d groups beaten, %d enemies left, waited %d s" % [stage, int(t), falls, _map.won.size(), d.groups.left(), int(waited)])
			return true
		if _map.won.size() != beaten:
			beaten = _map.won.size()
			best = INF
			since = 0.0
			_ids = []
		if fmod(t, 0.5) < 1.0 / 60.0:
			_strike(p, d, since)
		var here: Vector3 = p.spot()
		if here.distance_to(_seen) > 300.0:
			falls += 1
			_ids = []
		_seen = here
		var goal: Vector3 = d.goal()
		var left := _length(here, goal)
		if left < best - 30.0:
			best = left
			since = 0.0
		if not _ids.is_empty() and not _been.has(_ids[0]):
			_been[_ids[0]] = true      # ein neuer Punkt ist auch ein Fortschritt
			since = 0.0
		if since > 14.0 and fmod(since, 10.0) < 1.0 / 60.0:
			_ids = []      # von hier aus neu suchen
		if since > LIMIT or t > 900.0:
			var next: Vector3 = _map.current.path[_ids[0]] if not _ids.is_empty() else goal
			print("WALK %d STUCK after %d groups at %s, next %s (point %d), goal %s, state %d v %s floor %s falls %d" % [stage, beaten, here.round(), next.round(), _ids[0] if not _ids.is_empty() else -1, goal.round(), p.state, p.velocity, p.is_on_floor(), falls])
			_press(Vector2.ZERO, false)
			_around(here)
			return false
		if OS.get_environment("TRACE") != "" and fmod(t, 0.25) < 1.0 / 60.0:
			print("  t %.1f " % t, here.round(), " to ", (_map.current.path[_ids[0]] as Vector3).round() if not _ids.is_empty() else goal, " #", _ids[0] if not _ids.is_empty() else -1, " v ", p.velocity.round(), " floor ", p.is_on_floor(), " wait ", _waits > 0.0, " wall ", p.is_on_wall(), " ground there ", _map.ground_of(_map.current.path[_ids[0]] + Vector3(0, -20, 0)) if not _ids.is_empty() else 0.0)
		_steer(p, goal)
		waited += 1.0 / 60.0 if _waits > 0.0 else 0.0
	return false


## Was um die Stelle herum steht, an der es nicht weiterging (in Metern).
func _around(here: Vector3) -> void:
	var ask := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	ask.shape = ball
	for h: float in [0.5, 1.3]:
		ask.transform.origin = _solid.m(here.x, here.y - h * 50.0, here.z)
		for hit: Dictionary in root.world_3d.direct_space_state.intersect_shape(ask):
			print("   steckt in %s at %s, Teil von %s" % [hit.collider.name, hit.collider.global_position.snapped(Vector3.ONE * 0.1), hit.collider.get_parent().get_path()])
	for q: Dictionary in _map.current.places:
		if q.kind in ["gate", "portal"] and _map.px(q.at).distance_to(here) < 1200.0 or q.kind == "wind" and _flat(q.at, here) < 1200.0:
			print("   in der Nähe: ", q)
	print("   noch nötig: ", current_scene.director.must_left(), " besiegt: ", _map.won)
	for h: float in [15.0, 80.0]:
		for i in 8:
			var a: Vector3 = _solid.m(here.x, here.y - h, here.z)
			var hit: Dictionary = _solid.ray(a, a + Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * 5.0)
			if not hit.is_empty():
				print("   %3d° %.1f m high: %.1f m to %s at %s" % [i * 45, h / 50.0, a.distance_to(hit.position), hit.collider.name, hit.collider.global_position.snapped(Vector3.ONE * 0.1)])


## What a player would hit on the way: enemies of a group that is needed, and
## things that open the way.
func _strike(p: Node, d: Node, since: float) -> void:
	var here: Vector3 = p.spot()
	var must: Array = d.must_left()
	for g: Array in d.groups._members.duplicate():
		for e: Node in g.duplicate():
			if is_instance_valid(e) and e.awake and e.ai != e.AI.DEAD and (must.has(e.grp) or since > 10.0 or OS.get_environment("FIGHT") != "") and e.spot().distance_to(here) < 1600.0:
				e._sub_used = true
				e.take_hit(int(e.hp) * 20 + 1, Vector2.ZERO, false)
	var ring: Node = null
	for o in get_nodes_in_group("map_objects"):
		if o.get("_ring") != null and Vector3(o.global_position.x, o.global_position.y, o.depth).distance_to(here) < 1000.0 \
				and (ring == null or _spot(o).distance_to(here) < _spot(ring).distance_to(here)):
			ring = o
	for o in get_nodes_in_group("map_objects"):
		var far := Vector3(o.global_position.x, o.global_position.y, o.depth).distance_to(here)
		if o.is_in_group("lamps") and not o.lit and far < (1600.0 if since < 2.0 else 4500.0):
			o.struck(1.0, false)
		elif o == ring and since > 3.0 and absf(since - _ring_at) > 4.0:
			o.struck(1.0, false)
			_ring_at = since
			if OS.get_environment("TRACE") != "":
				print("  turns the world, crystal %.0f away" % far)


func _length(here: Vector3, goal: Vector3) -> float:
	if _ids.is_empty():
		return here.distance_to(goal)
	var sum: float = here.distance_to(_map.current.path[_ids[0]])
	for i in _ids.size() - 1:
		sum += minf((_map.current.path[_ids[i]] as Vector3).distance_to(_map.current.path[_ids[i + 1]]), 3000.0)
	return sum


func _press(way: Vector2, jump: bool) -> void:
	for k: Array in [["move_right", way.x], ["move_left", -way.x], ["move_back", way.y], ["move_forward", -way.y]]:
		if k[1] > 0.02:
			Input.action_press(k[0], k[1])
		else:
			Input.action_release(k[0])
	if jump:
		Input.action_press("jump")
	else:
		Input.action_release("jump")


func _place(kinds: Array, at: Vector3, r: float) -> Dictionary:
	for q: Dictionary in _map.current.places:
		if q.kind in kinds and Vector2(q.at.x - at.x, q.at.z - at.z).length() < r:
			return q
	return {}


## Die Uhr des Bodens an diesem Punkt, {} = er bleibt.
func _clock(at: Vector3) -> Dictionary:
	for q: Dictionary in _map.current.places:
		if q.kind == "group" and q.get("mode", "") == "clock":
			for w: Dictionary in q.works:
				if w.has("at") and _flat(_map.px(w.at), at) < 60.0 and absf(_map.px(w.at).y - at.y) < 80.0:
					return q
	return {}


## Wie lange die nächsten Tritte schon da sind: ein Spieler sieht das auch.
func _watch() -> void:
	for i: int in _ids.slice(0, 3):
		var at: Vector3 = _map.current.path[i]
		if not _ages.has(i):
			_ages[i] = INF if _clock(at).is_empty() else -1.0
		if _ages[i] == INF:
			continue
		var land: float = _map.ground_of(at + Vector3(0, -20, 0))
		if absf(land - at.y) > 100.0:
			_ages[i] = 0.0
		elif _ages[i] >= 0.0:
			_ages[i] += 1.0 / 60.0


## Hält der Tritt noch, bis man dort ist?
func _lasts(i: int, here: Vector3) -> bool:
	var age: float = _ages.get(i, INF)
	if age == INF:
		return true
	if age < 0.0:
		return not _clock(here).is_empty()    # keine Zeit zum Zusehen
	var q := _clock(_map.current.path[i])
	return age < float(q.period) * float(q.share) - 1.5


## Fährt hier eine Platte quer über den Weg, dann ihr Ort in `t` Sekunden.
func _carried(to: Vector3, t: float) -> Vector3:
	for q: Dictionary in _map.current.places:
		if q.kind != "mover" or minf(to.distance_to(q.at), to.distance_to(q.to)) < 60.0:
			continue
		if Geometry3D.get_closest_point_to_segment(to, q.at, q.to).distance_to(to) < 60.0:
			return _plate(q, t)
	return Vector3.INF


func _plate(q: Dictionary, t: float) -> Vector3:
	var k := fposmod((_clock_now.call() + t) / float(q.get("period", 7.0)) + float(q.get("phase", 0.0)), 1.0)
	return (q.at as Vector3).lerp(q.to, smoothstep(0.08, 0.46, k) if k < 0.5 else 1.0 - smoothstep(0.58, 0.96, k))


func _spot(o: Node) -> Vector3:
	return Vector3(o.global_position.x, o.global_position.y, o.depth)


## Der nächste Punkt auf der Höhe, auf der man steht.
func _near(at: Vector3) -> int:
	var best: int = _map.way_index(at)
	var best_d := 700.0
	for i in _map.current.path.size():
		var q: Vector3 = _map.current.path[i]
		if absf(q.y - at.y) < 110.0 and _flat(q, at) < best_d:
			best_d = _flat(q, at)
			best = i
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _steer(p: Node, goal: Vector3) -> void:
	var here: Vector3 = p.spot()
	var path: Array = _map.current.path
	var end: int = _map.way_index(goal)
	if _ids.is_empty() or _to != end:
		_to = end
		_ids = _map.route(_near(here), end)
		_from = here
		if _ids.size() > 1 and _map.portal_between(path[_ids[0]], path[_ids[1]]).is_empty() \
				and here.distance_to(path[_ids[1]]) < (path[_ids[0]] as Vector3).distance_to(path[_ids[1]]) \
				and not _solid.between(here + Vector3(0, -70, 0), path[_ids[1]] + Vector3(0, -70, 0)):
			_ids.pop_front()
	_watch()
	_hold -= 1.0 / 60.0
	_waits -= 1.0 / 60.0
	if _ids.is_empty():
		_press(Vector2.ZERO, false)
		return
	var to: Vector3 = path[_ids[0]]
	var rides := false
	var board := Vector3.INF     # hier steht die Platte, auf die er noch muss
	if _carried(to, 0.0).is_finite():
		to = _carried(to, 0.0)
	var way_on := _flat(here, to) > 70.0
	# Etwas steht im Weg: ein Stück zur Seite.
	_side_t -= 1.0 / 60.0
	_held = _held + 1.0 / 60.0 if _waits <= 0.0 and way_on and _flat(here, _was) < 1.2 or _side_t > 0.0 and _held > 0.0 else maxf(0.0, _held - 1.0 / 60.0)
	_was = here
	if _held > 0.8 and _side_t <= 0.0:
		_side_n += 1
		if _side_n % 3 == 0:
			_side = -_side
		_side_t = 0.6 + 0.5 * (_side_n % 5)
		_held = 0.0
	# Eine Fracht oder ein Lift zwischen den beiden Punkten: mitfahren.
	for q: Dictionary in _map.current.places:
		if q.kind == "mover" and (_from.distance_to(q.at) < 60.0 and to.distance_to(q.to) < 60.0 or _from.distance_to(q.to) < 60.0 and to.distance_to(q.at) < 60.0):
			rides = true
			var plate_at := _plate(q, 0.0)
			if _flat(here, plate_at) > float(q.size.x) * 25.0 and plate_at.distance_to(_from) < 40.0:
				board = plate_at
		elif q.kind == "lift" and _flat(_from, q.at) < 160.0 and _flat(to, q.at) < 160.0:
			rides = true
	_over = _over + 1.0 / 60.0 if p.is_on_floor() and _flat(here, to) < 80.0 and to.y > here.y + 80.0 else 0.0
	if p.is_on_floor() and _flat(here, to) < (150.0 if rides else 62.0) and here.y - to.y < 80.0 and here.y - to.y > -260.0 \
			or _over > 1.0 or here.y < minf(to.y + 60.0, (path[_ids[1]].y if _ids.size() > 1 else INF) - 20.0) and _flat(here, to) < 110.0 and not _place(["wind"], to, 100.0).is_empty():
		if _ids.size() > 1:
			var q: Dictionary = _map.portal_between(to, path[_ids[1]])
			if q.is_empty():
				_from = to
				_ids.pop_front()
				to = path[_ids[0]]
			else:
				to = q.at
		elif _ids.size() == 1:
			to = goal
	elif _ids.size() > 1 and not _map.portal_between(to, path[_ids[1]]).is_empty() and _flat(here, to) < 500.0:
		to = _map.portal_between(to, path[_ids[1]]).at
	# Unter dem Ziel gelandet: zurück zum Punkt davor und noch einmal.
	_lost = _lost + 1.0 / 60.0 if p.is_on_floor() and _flat(here, to) < 90.0 and here.y - to.y > 110.0 and _waits <= 0.0 else 0.0
	if _lost > 3.0:
		_lost = 0.0
		var back: int = _map.way_index(_from)
		if back != _ids[0]:
			_ids.push_front(back)
			to = path[back]
	# Weit hinuntergefallen: von dort aus neu suchen.
	_drop = _drop + 1.0 / 60.0 if here.y - to.y > 700.0 and _waits <= 0.0 else 0.0
	if _drop > 1.5 and p.is_on_floor():
		_drop = 0.0
		_ids = []
		_press(Vector2.ZERO, false)
		return
	var plate := _carried(path[_ids[0]], 0.0)
	if plate.is_finite():
		to = _carried(path[_ids[0]], 0.8 if p.is_on_floor() else 0.15)
	var d := Vector2(to.x - here.x, to.z - here.z)
	var far := d.length()
	var up := here.y - to.y
	var way := d.normalized() if far > 10.0 else Vector2.ZERO
	var wind := _place(["wind"], to, 130.0)
	if not wind.is_empty() and wind.has("push"):
		wind = {}
	if _side_t > 0.0:
		way = way.rotated(_side * 1.45)
	if rides and p.is_on_floor() and board.is_finite():
		_press(Vector2(board.x - here.x, board.z - here.z).normalized(), false)
		return
	if rides and p.is_on_floor():
		_waits = 0.1
		_press(Vector2.ZERO, false)
		return
	if p.is_on_floor():
		_left = here
		var ahead := here + Vector3(way.x, 0, way.y) * 48.0
		var under: float = _map.ground_of(ahead)
		var drop := not is_finite(under) or under - here.y > 75.0
		var land: float = _map.ground_of(to + Vector3(0, -20, 0))
		var there: bool = land - to.y > -190.0 and land - to.y < 80.0 or not wind.is_empty()
		var direct := false
		if drop and far > 40.0 and up > -200.0:
			direct = true
		elif up > 34.0 and far < 230.0:
			direct = true
		elif p.is_on_wall() and up > -260.0:
			direct = true
		elif is_finite(under) and here.y - under > 24.0:
			direct = true
		if plate.is_finite() and far > 60.0:
			there = far < 400.0
		if direct:
			if not there or not _lasts(_ids[0], here):       # noch nicht da: warten
				_waits = 0.1
				_press(Vector2.ZERO, false)
				return
			# Die Taste erst loslassen, sonst zählt sie nicht als gedrückt.
			_hold = 0.34 if not Input.is_action_pressed("jump") else (0.0 if _hold < 0.28 else _hold)
	elif p.velocity.y > 40.0 and _hold < -0.05 and p._air_jumps_left > 0 and wind.is_empty():
		var below: float = _map.ground_of(here + Vector3(way.x, 0, way.y) * 20.0)
		# Trägt der erste Sprung schon bis zu festem Boden?
		var t: float = (sqrt(maxf(0.0, p.velocity.y * p.velocity.y + 4000.0 * maxf(0.0, _left.y - here.y))) - p.velocity.y) / 2000.0
		var lands: float = _map.ground_of(here + Vector3(way.x, 0, way.y) * 340.0 * t)
		if is_finite(lands) and absf(lands - _left.y) < 60.0 and (up < 20.0 or far > 340.0 * t + 250.0) and far > 340.0 * t:
			pass
		elif up > 0.0 or (far > 60.0 and (not is_finite(below) or below - to.y > 90.0) and up > -60.0 - far * 0.4):
			_hold = 0.34
	# In der Luft über dem Ziel nicht darüber hinaus.
	if not p.is_on_floor() and far < 40.0:
		way *= far / 60.0
	_press(way, _hold > 0.0)
