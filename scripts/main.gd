extends Node3D
## Ablauf des Prototyps: Arena aufbauen, Wellen schicken, Sieg und Niederlage.

signal finished(won: bool)

var player: Player
var camera: FollowCamera
var hud: Hud
var wave := -1
var alive := 0
var over := false
var fx: Node3D
var _music: AudioStreamPlayer
var _run := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var world := Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.add_child(Arena.new())
	fx = Node3D.new()
	world.add_child(fx)
	GameFeel.fx_root = fx
	player = Player.new()
	world.add_child(player)
	camera = FollowCamera.new()
	world.add_child(camera)
	camera.target = player
	player.camera = camera
	GameFeel.camera = camera
	player.died.connect(_lost)
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	hud.resume.connect(_pause.bind(false))
	_music = AudioStreamPlayer.new()
	_music.stream = preload("res://assets/music/village.ogg")
	_music.volume_db = -14.0
	add_child(_music)
	_music.play()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	restart()


func restart() -> void:
	_run += 1
	over = false
	wave = -1
	alive = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	player.hp = PlayerData.STATS.max_hp
	player.posture = PlayerData.GUARD.posture
	player.broken = 0.0
	player.lock_target = null
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0, 0.05, 9.0)
	player.rotation.y = 0.0
	player.state = Player.State.NORMAL
	camera.yaw = 0.0
	camera.pitch = -0.2
	camera.snap()
	hud.count("")
	hud.title("Ascheheim", "Die Nacht des Risses")
	_next_wave(3.0)


func _next_wave(wait: float) -> void:
	var run := _run
	await get_tree().create_timer(wait, false).timeout
	if run != _run or over:
		return
	wave += 1
	var list: Array = EnemyData.WAVES[wave]
	hud.title("Welle %d" % (wave + 1), "%d Maskenkrieger" % list.size())
	Sfx.play("bell")
	alive = list.size()
	_count()
	var base := randf() * TAU
	for i in list.size():
		var e := Enemy.new()
		e.setup(list[i], player)
		e.died.connect(_enemy_died)
		# Im Kreis um den Platz, nie direkt neben dem Spieler.
		var at := Vector3.ZERO
		for attempt in 12:
			var a := base + TAU * i / list.size() + attempt * 0.7
			at = Vector3(sin(a), 0, cos(a)) * 7.5
			if at.distance_to(player.global_position) > 5.0 and _free(at):
				break
		e.position = at + Vector3(0, 0.05, 0)
		fx.get_parent().add_child(e)


func _free(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.6
	q.shape = s
	q.transform.origin = at + Vector3(0, 1.0, 0)
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _count() -> void:
	hud.count("Welle %d / %d     Gegner %d" % [wave + 1, EnemyData.WAVES.size(), alive])


func _enemy_died(_e: Enemy) -> void:
	alive -= 1
	_count()
	if alive > 0 or over:
		return
	if wave + 1 < EnemyData.WAVES.size():
		player.heal(PlayerData.STATS.heal_between_waves)
		_next_wave(2.6)
	else:
		over = true
		Sfx.play("victory", 1.0)
		hud.title("Sieg", "Ascheheim atmet auf.   %s: noch einmal" % ("View" if GameInput.pad else "R"), true)
		finished.emit(true)


func _lost() -> void:
	over = true
	hud.title("Gefallen", "%s: neuer Versuch" % ("View" if GameInput.pad else "R"), true)
	finished.emit(false)


func _pause(on: bool) -> void:
	get_tree().paused = on
	hud.pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_pause(not get_tree().paused)
	elif event.is_action_pressed("restart"):
		if get_tree().paused:
			_pause(false)
		restart()


func _notification(what: int) -> void:
	# Fenster verlassen: anhalten, statt im Kampf zu sterben.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud and not get_tree().paused and OS.has_feature("template"):
		_pause(true)
