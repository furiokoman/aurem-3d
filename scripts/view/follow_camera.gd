class_name FollowCamera
extends Node3D
## Verfolgerkamera. Maus oder rechter Stick dreht, eine Taste hält einen Gegner
## im Blick. Sie bleibt im Gang der Karte und über dem Boden.

const S := Sketch.S
const SENS := 0.0026
const STICK := 3.0
const DISTANCE := 5.6
const HEIGHT := 1.5
## Näher kommt sie nie: was dann im Weg ist, wird durchsichtig.
const NEAREST := 2.7
const REST := -0.24
const LOCK_REACH := 1300.0

var yaw := -PI * 0.5
var pitch := REST
var cam: Camera3D
var target: Node2D
var locked: Node2D
var _focus := Vector3.ZERO
var _look := Vector2.ZERO
var _t := 0.0
var _far := DISTANCE
var _idle := 0.0
var _roll := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.08
	cam.far = 260.0
	add_child(cam)
	for a: Array in [["look_left", JOY_AXIS_RIGHT_X, -1.0], ["look_right", JOY_AXIS_RIGHT_X, 1.0], ["look_up", JOY_AXIS_RIGHT_Y, -1.0], ["look_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		if not InputMap.has_action(a[0]):
			InputMap.add_action(a[0], 0.18)
			var e := InputEventJoypadMotion.new()
			e.axis = a[1]
			e.axis_value = a[2]
			InputMap.action_add_event(a[0], e)


func start(who: Node2D) -> void:
	target = who
	locked = null
	yaw = -PI * 0.5
	pitch = REST
	if View.on:
		cam.make_current()
	snap()


func snap() -> void:
	if is_instance_valid(target):
		_focus = _goal()


func _goal() -> Vector3:
	return Vector3(target.global_position.x * S, -target.global_position.y * S + HEIGHT, target.depth * S)


func focus_x() -> float:
	return _focus.x / S


## Blickrichtung in der Fläche (x, Tiefe).
func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func stick() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.2)
	var tilt := Gamepad.stick()
	if tilt != Vector2.ZERO:
		v = tilt.limit_length(1.0)
	return v


func walk_dir() -> Vector2:
	var v := stick()
	if v == Vector2.ZERO:
		return v
	var f := forward()
	var side := Vector2(-f.y, f.x)
	if absf(_roll) > 1.5:
		side = -side   # kopfüber
	return (side * v.x - f * v.y).limit_length(1.0)


## Ohne Ziel: Kamera deutlich nach oben gerichtet heißt nach oben schießen.
func aim_up(who: Node2D) -> float:
	if pitch > 0.05:
		return clampf((pitch - 0.05) * 1.9, 0.0, PI * 0.5)
	if pitch < -0.75 and not who._floor():
		return maxf(pitch, -PI * 0.5)
	return 0.0


func lock_target() -> Node2D:
	if locked and (not is_instance_valid(locked) or locked.is_queued_for_deletion() or locked.ai == locked.AI.DEAD or Deep.dist(locked, target) > LOCK_REACH):
		locked = null
	return locked


func toggle_lock() -> void:
	if lock_target():
		locked = null
		return
	locked = View.aim_target(target)
	if locked == null:
		locked = View.nearest_foe(target, 700.0)
	if locked == null:
		# Niemand da: Kamera hinter die Figur.
		var h := Deep.heading(target)
		yaw = atan2(-h.x, -h.y)
		pitch = REST


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look += event.relative * SENS * Settings.look_speed
		_idle = 0.0


## Dreht um so viel (Wischen auf dem Touchscreen).
func turn(by: Vector2) -> void:
	_look += by * Settings.look_speed
	_idle = 0.0


## Die Maus gehört der Kamera, solange gespielt wird.
func _mind_mouse() -> void:
	var want := Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(View.main) and View.main.has_method("playing") and View.main.playing() and not get_tree().paused and get_window().has_focus() and not GameInput.touch_device():
		want = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func follow(delta: float) -> void:
	_mind_mouse()
	if not is_instance_valid(target):
		return
	var now: Node = GameFeel.camera.target if is_instance_valid(GameFeel.camera) and GameFeel.camera.target else target
	target = now
	_t += delta
	_idle += delta
	if Input.is_action_just_pressed("lock") and not get_tree().paused:
		toggle_lock()
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		_look += stick * stick.length() * STICK * delta * Settings.look_speed
		_idle = 0.0
	var goal := _goal()
	var foe := lock_target()
	if foe:
		var d := Vector3(foe.global_position.x * S, -foe.global_position.y * S, Deep.z(foe) * S) - goal
		if Vector2(d.x, d.z).length() > 0.6:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z) + 0.14, 1.0 - exp(-6.0 * delta))
		pitch = lerpf(pitch, clampf(REST - 0.02 + atan2(d.y + HEIGHT, Vector2(d.x, d.z).length() + DISTANCE) * 0.7, -0.6, 0.6), 1.0 - exp(-4.0 * delta))
		goal += d.limit_length(7.0) * 0.18
		_look = Vector2.ZERO
	elif _idle > 1.6 and absf(target.velocity.x) > 150.0 and Settings.follow_view:
		# Beim Laufen sanft hinter die Figur.
		var h := Deep.heading(target)
		var goal_yaw := atan2(-h.x, -h.y)
		var off := absf(angle_difference(yaw, goal_yaw))
		if off < 2.3:
			yaw = lerp_angle(yaw, goal_yaw, 1.0 - exp(-0.9 * delta))
		pitch = lerpf(pitch, REST, 1.0 - exp(-0.6 * delta))
	yaw -= _look.x
	pitch = clampf(pitch - _look.y * (-1.0 if Settings.look_inverted else 1.0), -1.2, 0.9)
	_look = Vector2.ZERO
	if _focus.distance_to(goal) > 12.0:
		_focus = goal
	var flat := 1.0 - exp(-14.0 * delta)
	_focus.x = lerpf(_focus.x, goal.x, flat)
	_focus.z = lerpf(_focus.z, goal.z, flat)
	_focus.y = lerpf(_focus.y, goal.y, 1.0 - exp(-9.0 * delta))
	_roll = lerpf(_roll, PI if MapGen.upside != null else 0.0, 1.0 - exp(-3.0 * delta))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var dist := DISTANCE + (1.6 if foe and foe.type_key == "boss" else 0.0)
	var free := _room(b.z, dist)
	_far = minf(free, lerpf(_far, dist, 1.0 - exp(-5.0 * delta)))
	cam.global_transform = Transform3D(b * Basis(Vector3.BACK, _roll), _focus + b.z * _far)
	var sh: float = GameFeel.camera._shake if is_instance_valid(GameFeel.camera) and "_shake" in GameFeel.camera else 0.0
	cam.h_offset = sin(_t * 71.0) * sh * 0.011
	cam.v_offset = cos(_t * 83.0) * sh * 0.011


## Wie weit die Kamera zurück kann, ohne in Boden, Stufen oder Hauswänden zu
## stecken.
func _room(back: Vector3, most: float) -> float:
	var out := most
	var side := (Deep.HALF + 50.0) * S
	if back.z != 0.0:
		var z_end := _focus.z + back.z * most
		if absf(z_end) > side:
			out = minf(out, maxf((side * signf(z_end) - _focus.z) / back.z, NEAREST))
	var a := Vector2(_focus.x, -_focus.y) / S
	var reach := Vector2(back.x, -back.y) * out / S
	if reach.length() > 1.0 and is_instance_valid(target) and target.is_inside_tree():
		var q := PhysicsRayQueryParameters2D.create(a, a + reach * 1.04, 1)
		var skip: Array[RID] = []
		for i in 4:
			q.exclude = skip
			var hit := target.get_world_2d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				break
			var body: CollisionObject2D = hit.collider
			if body is PhysicsBody2D and body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) is CollisionShape2D and not body.is_shape_owner_one_way_collision_enabled(body.shape_find_owner(hit.shape)):
				var k: float = a.distance_to(hit.position) / reach.length()
				out = maxf(out * (k - 0.03), minf(out, NEAREST))
				break
			skip.append(hit.rid)
	return out
