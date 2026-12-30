extends Node
## Macht Bilder von festen Momenten:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 tests/shots.tscn -- <Ordner>

var out := "/tmp/shots"
var main: Node
var bot: TestBot


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(4)
	_go.call_deferred()


func snap(n: String) -> void:
	# Nur diese Bilder werden gezeichnet, das spart ohne Grafikkarte viel Zeit.
	# Braucht --fixed-fps und verträgt keine GPU-Partikel.
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false
	print("Bild ", n, "  Zeichenbefehle ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _go() -> void:
	await get_tree().process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	bot = TestBot.new()
	var p: Player = main.player
	p.inp = bot
	await steps(45)
	await snap("01_start")
	# Figur von vorn
	main.camera.yaw = PI + 0.5
	main.camera.pitch = -0.08
	main.camera._arm.spring_length = 2.3
	await steps(20)
	await snap("02_held")
	main.camera._arm.spring_length = 5.2
	main.camera.yaw = 0.9
	main.camera.pitch = -0.2
	bot.move = Vector2(0.3, -1)
	await steps(26)
	await snap("03_laufen")
	bot.press("jump"); bot.held["jump"] = true
	await steps(14)
	await snap("04_sprung")
	bot.held.clear()
	await steps(40)
	bot.press("dash")
	await steps(8)
	await snap("05_dash")
	bot.move = Vector2.ZERO
	while main.wave < 0:
		await steps(5)
	await steps(70)
	var e: Enemy = get_tree().get_nodes_in_group("enemies")[0]
	p.global_position = e.global_position + (p.global_position - e.global_position).normalized() * 1.9
	p.look_at(Vector3(e.global_position.x, p.global_position.y, e.global_position.z))
	main.camera.yaw = p.rotation.y + 0.8
	main.camera.snap()
	p.hp = 100
	for i in 3:
		p.combo_index = i - 1 if i > 0 else 2
		p._combo_idle = 0.0 if i > 0 else 9.0
		e.hp = 45
		bot.press("attack")
		var m: Dictionary = PlayerData.COMBO[i]
		await steps(int(m.startup * 60) + 6)
		await snap("06_hieb%d" % (i + 1))
		await steps(12)
	bot.press("lock")
	await steps(40)
	p._iframes = 0.0
	print("Ziel ", p.lock_target, " Zustand ", p.state)
	await snap("07_anvisiert")
	bot.held["guard"] = true
	p._since_guard = 9.0
	for i in 200:
		await steps(1)
		if get_tree().get_nodes_in_group("enemies").any(func(x): return x.ai == Enemy.AI.WINDUP and x.time > 0.45):
			break
	await snap("08_ausholen")
	await steps(10)
	await snap("09_block")
	get_tree().paused = true
	main.hud.pause(true)
	await steps(3)
	await snap("10_pause")
	get_tree().quit()
