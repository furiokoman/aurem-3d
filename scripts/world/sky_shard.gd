extends Paint
## Leerenkristall on top of a sky tower: a splinter of the Himmelssiegel.
## Touching it gives essence and heals a quarter of your HP. Every player
## has their own crystals (in co-op everyone can climb up and take one).
## It also shows the next "Erinnerungssplitter" the player hasn't found yet.

const RADIUS := 48.0

var _t := randf() * TAU
var _taken := false
var _fade := 0.0


func _ready() -> void:
	z_index = 5


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	if _taken:
		_fade += delta
		if _fade > 0.5:
			queue_free()
		redraw()
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_alive() and Deep.dist(player, self) < RADIUS + 30.0 + (0.0 if Deep.flat else 20.0) and absf(player.global_position.y - global_position.y - 40.0) < RADIUS + 30.0:
		_collect(player)
	redraw()


func _collect(player) -> void:
	_taken = true
	Challenges.crystal_taken()
	Sfx.play("levelup", 1.3)
	GameFeel.hit_spark(global_position, 1.0, Color(0.7, 0.9, 1.0), 2.0)
	GameFeel.text_popup(global_position + Vector2(0, -50), "Leerenkristall", Color(0.75, 0.9, 1.0))
	player.hp = minf(player.stats.max_hp, player.hp + player.stats.max_hp * 0.25)
	var main := get_tree().current_scene
	if main and main.has_method("_on_xp_collected"):
		main._on_xp_collected(int(round(12.0 * GameState.enemy_mult())))
	# The daily stage is no part of the story: its crystals hold no memory.
	if not Challenges.daily_running() and main and main.has_method("show_memory"):
		main.show_memory()


func _draw() -> void:
	var a := 1.0 - clampf(_fade / 0.5, 0.0, 1.0)
	var bob := sin(_t * 2.2) * 6.0
	var c := Color(0.55, 0.8, 1.0, a)
	var glow := 0.18 + 0.08 * sin(_t * 4.0)
	if View.drawing == self:
		var o := Vector3(0, bob, 0)
		sketch.glow3(o, 100.0 + _fade * 120.0, Color(0.5, 0.75, 1.0, (0.45 + glow) * a))
		var k := 1.0 + _fade
		for i in 4:
			var u := _t * 0.9 + i * TAU / 4.0
			var v := u + TAU / 4.0
			var p := o + Vector3(cos(u) * 13.0, -4, sin(u) * 13.0) * k
			var q := o + Vector3(cos(v) * 13.0, -4, sin(v) * 13.0) * k
			var col := Color(0.55, 0.8, 1.0, a).lightened(0.5 if i % 2 == 0 else 0.15)
			sketch.tri3(o + Vector3(0, -30, 0) * k, p, q, 1.5, col)
			sketch.tri3(o + Vector3(0, 26, 0) * k, p, q, 1.5, col.darkened(0.15))
		for i in 5:
			var ang := _t * 1.6 + i * TAU / 5.0
			sketch.ball3(o + Vector3(cos(ang) * 34.0, sin(ang * 2.0) * 7.0, sin(ang) * 34.0), Vector3.ONE * 3.0, Color(0.85, 0.95, 1.0, 0.85 * a))
		return
	pen_circle(Vector2(0, bob), 40.0 + _fade * 60.0, Color(0.5, 0.75, 1.0, glow * a))
	pen_circle(Vector2(0, bob), 24.0, Color(0.6, 0.85, 1.0, 0.25 * a))
	var s := 1.0 + _fade
	var pts := PackedVector2Array([Vector2(0, -26) * s, Vector2(12, -4) * s, Vector2(0, 22) * s, Vector2(-12, -4) * s])
	for i in pts.size():
		pts[i] += Vector2(0, bob)
	pen_colored_polygon(pts, c)
	pen_colored_polygon(PackedVector2Array([pts[0], pts[1], Vector2(0, bob)]), Color(0.9, 0.97, 1.0, a))
	pen_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, 0.7 * a), 2.0)
	# Little shards orbiting
	for i in 3:
		var ang := _t * 1.6 + i * TAU / 3.0
		var p := Vector2(cos(ang) * 30.0, sin(ang) * 10.0 + bob)
		pen_circle(p, 3.0, Color(0.85, 0.95, 1.0, 0.8 * a))
