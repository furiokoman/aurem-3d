extends "res://scripts/world/places/place.gd"
## One of the trials of the masters. While its group stands, the hall
## changes what a hit is worth (MapGen.trial, asked in player_body.gd):
##   air      stronger while the fighter is in the air
##   circle   stronger inside a circle of light that wanders
##   combo    every hit in a row is stronger than the one before
##   calm     whoever stands still for a moment lands a heavy blow
##   thunder  lightning strikes where it announced itself, friend or foe
##   swift    the faster the hall is won, the more it heals
## Hits are never worth much less than usual, so every trial can be won in
## any way.

const RADIUS := 230.0

var _rule := ""
var _on := false
var _over := false
var _time := 0.0
var _art: Node2D
var _bolt := Vector2.ZERO
var _bolt_t := -1.0
var _bolt_z := 0.0
var _bolt_n := -1


func _build() -> void:
	_rule = place.rule
	_layer(-2, _paint_sign, "walls")
	_art = _layer(3, _paint)


func _exit_tree() -> void:
	if _on:
		MapGen.trial = {}


func circle_x() -> float:
	return lerpf(x0 + 330.0, x1 - 330.0, 0.5 - 0.5 * cos(MapClock.now() * 0.55))


## Wo der Kreis aus Licht quer zum Weg steht.
func circle_z() -> float:
	return 0.0 if Deep.flat else sin(MapClock.now() * 0.8) * 110.0


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or _over:
		return
	var p := _me()
	var here: bool = not MapGen.won.has(int(place.after)) and p != null and p.global_position.y < y + 60.0 and p.global_position.y > y - float(place.h) - 60.0
	if here and not _on:
		_on = true
		_time = 0.0
		MapGen.trial = {"rule": _rule, "place": self}
	elif _on and not here:
		_on = false
		MapGen.trial = {}
		if MapGen.won.has(int(place.after)):
			_over = true
			if _rule == "swift":
				if p:
					p.heal(p.stats.max_hp * clampf(0.5 - _time * 0.012, 0.05, 0.5))
	if not _on:
		_art.visible = false
		return
	_art.visible = true
	_t += delta
	_time += delta
	MapClock.tick(delta)
	if _rule == "thunder":
		_thunder(delta)
	_art.redraw()


func _thunder(_delta: float) -> void:
	var now := MapClock.now()
	var k := int(now / 2.6)
	var t := fmod(now, 2.6)
	if k != _bolt_n:
		_bolt_n = k
		_bolt_t = 0.0
		_bolt = Vector2(lerpf(x0 + 220.0, x1 - 220.0, fposmod(sin(k * 78.233 + x0) * 43758.5, 1.0)), y)
		_bolt_z = 0.0 if Deep.flat else (_dice(k * 31.7 + x1) - 0.5) * 2.0 * (Deep.HALF - 80.0)
	var before := _bolt_t
	_bolt_t = t
	if before < 1.2 and t >= 1.2:
		Sfx.play("explosion", 1.3)
		GameFeel.shake(6.0)
		var p := _me()
		if p and Vector2(p.global_position.x - _bolt.x, _off(p, _bolt_z)).length() < 80.0 and not p.invulnerable:
			_sting(p, 0.06)
			p.throw_way(Vector2(signf(p.global_position.x - _bolt.x) * 240.0, -320.0))
			Sfx.play("hurt")
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD and Vector2(e.global_position.x - _bolt.x, _off(e, _bolt_z)).length() < 92.0 and absf(e.global_position.y - y) < 700.0:
				MapObject.hurt(e, 0.34, Vector2(signf(e.global_position.x - _bolt.x) * 200.0, -260.0))


## What a hit of this player is worth right now.
func worth(p: Node2D) -> float:
	match _rule:
		"air":
			return 0.85 if p.is_on_floor() else 1.6
		"circle":
			return 1.5 if Vector2(p.global_position.x - circle_x(), _off(p, circle_z())).length() < RADIUS else 0.8
		"combo":
			var hud: Object = get_tree().current_scene.get("hud")
			return clampf(0.8 + 0.07 * float(hud.hits() if hud else 0), 0.8, 2.0)
		"calm":
			return 2.4 if p.get_meta("still", 0.0) > 0.45 else 0.9
	return 1.0


func _paint_sign(b: MeshBrush) -> void:
	# The sign of the trial, large on the wall.
	var c := Vector2((x0 + x1) * 0.5, y - float(place.h) + 120.0)
	var ink := Color(0.16, 0.07, 0.07)
	b.draw_circle(c, 74, Color(0.88, 0.76, 0.55))
	b.draw_arc(c, 66, 0, TAU, 36, Color(0.62, 0.16, 0.13), 7.0)
	match _rule:
		"air":
			for i in 3:
				b.draw_arc(c + Vector2(-6, -22 + i * 22), 26, -0.3, 2.6, 14, ink, 6.0)
		"circle":
			b.draw_circle(c, 20, ink)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				b.draw_line(c + d * 29, c + d * 46, ink, 6.0)
		"combo":
			for i in 3:
				b.draw_arc(c + Vector2(-28 + i * 28, 0), 18, 0, TAU, 18, ink, 6.0)
		"calm":
			b.draw_rect(Rect2(c + Vector2(-40, -3), Vector2(80, 7)), ink)
			b.draw_circle(c + Vector2(0, -26), 11, ink)
		"thunder":
			b.draw_polyline(PackedVector2Array([c + Vector2(12, -46), c + Vector2(-18, 4), c + Vector2(12, 0), c + Vector2(-10, 46)]), ink, 10.0)
		"swift":
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -40), c + Vector2(26, -40), c + Vector2(0, 0)]), ink)
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 40), c + Vector2(26, 40), c + Vector2(0, 0)]), ink)


func _paint(b: MeshBrush) -> void:
	match _rule:
		"circle":
			var c := Vector3(circle_x(), y, circle_z())
			b.lathe(c, [[60, -float(place.h)], [RADIUS, 0]], Color(1, 0.92, 0.6, 0.02), Color(1, 0.9, 0.5, 0.2))
			b.lathe(c, [[RADIUS - 5.0, -3], [RADIUS, -7], [RADIUS + 5.0, -3]], Color(1.0, 0.94, 0.65))
		"calm":
			var p := _me()
			if p:
				var k: float = clampf(p.get_meta("still", 0.0) / 0.45, 0.0, 1.0)
				var c := Vector3(p.global_position.x, p.global_position.y - 4.0, p.depth)
				var n := int(28 * k)
				for i in n:
					var a := TAU * i / 28.0
					var e := TAU * (i + 1) / 28.0
					var r := 70.0 - 18.0 * k
					b.pole(c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(e), 0, sin(e)) * r, 3.0, Color(1.0, 0.9, 0.6, 0.35 + 0.5 * floorf(k)))
		"thunder":
			if _bolt_t < 0.0 or _bolt_t > 1.6:
				return
			var foot := Vector3(_bolt.x, y, _bolt_z)
			if _bolt_t < 1.2:
				var k := _bolt_t / 1.2
				b.lathe(foot, [[76, -3], [80, -7], [84, -3]], Color(0.7, 0.85, 1.0, 0.25 + 0.6 * k))
				b.lathe(foot, [[80, -250], [80, 0]], Color(0.6, 0.8, 1.0, 0.0), Color(0.6, 0.8, 1.0, 0.24 * k))
				return
			var a := 1.0 - (_bolt_t - 1.2) / 0.4
			var at := foot + Vector3(30, -float(place.h), 0)
			for i in 8:
				var q := 1.0 - i / 8.0
				var to := Vector3(_bolt.x + sin(i * 5.1 + _bolt_n) * 34.0 * q, y - float(place.h) * (1.0 - (i + 1) / 8.0), _bolt_z + cos(i * 3.7 + _bolt_n) * 34.0 * q)
				b.pole(at, to, 8.0, Color(0.75, 0.88, 1.0, a * 0.6))
				b.pole(at, to, 3.0, Color(1, 1, 1, a))
				at = to
			if not Settings.reduce_flashes:
				b.glow_at(foot + Vector3(0, -60, 0), 260, Color(0.7, 0.85, 1.0, 0.5 * a))
		"swift":
			# Sand, der an der Wand hinabrinnt.
			var k := clampf(1.0 - _time * 0.012 / 0.45, 0.0, 1.0)
			for s: float in [-1.0, 1.0]:
				var at := Vector3(x0 + 90, y, s * (Deep.HALF + 10.0))
				b.lathe(at, [[20, -340], [20, -330]], Color(0.85, 0.64, 0.3))
				b.lathe(at, [[20, -46], [20, -34]], Color(0.85, 0.64, 0.3))
				b.lathe(at, [[13, -46 - 282 * k], [13, -46]], Color(1.0, 0.82, 0.45))
				b.lathe(at, [[17, -330], [17, -46]], Color(0.8, 0.9, 1.0, 0.25))
