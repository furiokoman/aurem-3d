extends Node
## Prüft die Regeln einzeln und lässt dann einen Bot alle Wellen spielen.
##   godot --headless --fixed-fps 60 res://tests/smoke.tscn
## Endet mit Code 1, wenn etwas nicht stimmt.

var main: Node
var p: Player
var bot := TestBot.new()
var bad := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	seed(11)
	_go.call_deferred()


func steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(what: String, ok: bool, info: Variant = "") -> void:
	print("  ok   " if ok else "  FEHLER ", what, "  ", info)
	if not ok:
		bad += 1


func foe(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("grunt", p)
	e.position = at
	main.fx.get_parent().add_child(e)
	return e


func clear() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	p.lock_target = null
	p.hp = 100.0
	p.posture = 100.0
	p.broken = 0.0
	p._iframes = 0.0
	p.state = Player.State.NORMAL
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(0, 0.05, 0)
	p.rotation.y = 0.0
	bot.move = Vector2.ZERO
	bot.held.clear()


func _go() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	p = main.player
	p.inp = bot
	main._run += 1   # die erste Welle hier noch nicht
	await steps(5)
	print("Regeln")
	clear()
	await steps(20)
	check("steht am Boden", p.is_on_floor())
	bot.move = Vector2(0, -1)
	await steps(40)
	check("läuft nach vorn", p.global_position.z < -3.0 and absf(p.velocity.length() - 6.8) < 0.3, p.global_position)

	clear()
	await steps(5)
	bot.press("jump")
	bot.held.jump = true
	var top := 0.0
	for i in 25:
		await steps(1)
		top = maxf(top, p.global_position.y)
	check("Sprung etwa 2 m", top > 1.7 and top < 2.4, top)
	bot.press("jump")
	for i in 60:
		await steps(1)
		top = maxf(top, p.global_position.y)
	check("Doppelsprung höher", top > 3.0, top)

	clear()
	bot.move = Vector2(1, 0)
	await steps(2)
	var x := p.global_position.x
	bot.press("dash")
	await steps(12)
	check("Dash bringt über 3 m", p.global_position.x - x > 3.0, p.global_position.x - x)

	clear()
	p.global_position = Vector3(0, 0.05, 13)
	bot.move = Vector2(0, 1)
	await steps(120)
	check("Grenze hält", Vector2(p.global_position.x, p.global_position.z).length() < 15.6, p.global_position)

	clear()
	var e := foe(Vector3(0, 0.05, -2.0))
	await steps(50)
	e.hp = 500.0
	e._cooldown = 9.0
	for i in 3:
		bot.press("attack")
		await steps(20)
	await steps(30)
	check("drei Hiebe treffen", e.hp < 500.0 - 38.0, 500.0 - e.hp)

	bot.press("lock")
	await steps(3)
	check("Anvisieren", p.lock_target == e)
	e.take_hit(999.0, Vector3.FORWARD)
	await steps(3)
	check("Ziel stirbt, Anvisieren endet", p.lock_target == null)
	await steps(90)
	check("Gegner verschwindet", not is_instance_valid(e))

	for mode: String in ["offen", "block", "parade"]:
		clear()
		e = foe(Vector3(0, 0.05, -1.8))
		e._cooldown = 0.0
		if mode == "block":
			bot.press("guard")
		if mode != "offen":
			bot.held.guard = mode == "block"
		for i in 300:
			await steps(1)
			if mode == "parade" and e.ai == Enemy.AI.WINDUP and e.time > 0.5:
				bot.press("guard")
			if e.ai == Enemy.AI.ATTACK:
				break
		await steps(12)
		match mode:
			"offen": check("Treffer schadet", is_equal_approx(p.hp, 92.0), p.hp)
			"block": check("Block fängt ab, kostet Haltung", p.hp > 97.0 and p.hp < 98.0 and p.posture < 82.0, [p.hp, p.posture])
			"parade": check("Parade: kein Schaden, Gegner wankt", p.hp == 100.0 and e.ai == Enemy.AI.STUNNED, [p.hp, e.ai])

	clear()
	bot.held.guard = true
	await steps(20)
	e = foe(Vector3(0, 0.05, -1.8))
	for i in 6:
		p._iframes = 0.0
		p.take_hit(8.0, e, 1.0)
	check("Haltung bricht", p.broken > 0.0, p.broken)

	print("Bot spielt")
	var wins := 0
	for run in 3:
		clear()
		main.restart()
		var frames := 0
		while not main.over and frames < 60 * 150:
			frames += 1
			await steps(1)
			_think()
		if main.over and p.is_alive():
			wins += 1
		print("  Lauf %d: %s, Welle %d, Leben %d, %d s" % [run + 1, "Sieg" if p.is_alive() and main.over else "verloren", main.wave + 1, p.hp, frames / 60])
	check("Bot gewinnt mindestens einmal", wins > 0, wins)
	print("Fertig, Fehler: ", bad)
	get_tree().quit(1 if bad else 0)


## Spielt ordentlich, aber nicht perfekt: pariert etwa zwei von drei Angriffen.
func _think() -> void:
	bot.move = Vector2.ZERO
	bot.held.guard = false
	var near: Enemy
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if near == null or e.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
			near = e
		if e.ai == Enemy.AI.WINDUP and absf(e.time - 0.45) < 0.009 and e.global_position.distance_to(p.global_position) < 3.0:
			var r := randf()
			if r < 0.5:
				p.rotation.y = atan2(p.global_position.x - e.global_position.x, p.global_position.z - e.global_position.z)
				bot.press("guard")
				return
			elif r < 0.75:
				bot.move = Vector2(randf_range(-1, 1), 1)
				bot.press("dash")
				return
	if near == null:
		return
	var d := near.global_position - p.global_position
	var v := Vector2(d.x, d.z).rotated(p.camera.yaw)
	if v.length() > 2.0:
		bot.move = v.normalized()
	elif Engine.get_physics_frames() % 9 == 0:
		bot.press("attack")
