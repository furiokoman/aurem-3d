extends "res://scripts/world/places/place.gd"
## Bauten, die zusammen da sind oder nicht: `works` (world/works.gd).
##   mode  "clock"  im Takt: `period`, davon `share` da, versetzt um `phase`
##         "won"    ab der besiegten Gruppe `from`, bis `to` besiegt ist (-1: immer)
##         "world"  gehört zu einer der zwei Welten (`side` 0 / 1, two_worlds.gd)
## Kurz bevor sie gehen, flackern sie. Wo sie sein werden, schimmert es.

var _bodies: Array = []
var _on := true
var _art: Node3D
var _ghost: Paint
var _side_on := 0


func _build() -> void:
	base.transform = Transform3D.IDENTITY
	add_to_group("work_groups")
	if place.mode == "world":
		add_to_group("worlds")
	for w: Dictionary in place.works:
		var b := Works.build(base, w)
		if b:
			b.set_meta("shaky", true)
			_bodies.append(b)
	if View.on:
		_art = Node3D.new()
		base.add_child(_art)
		for w: Dictionary in place.works:
			mason().put(_art, w)
		_ghost = _layer(_paint_ghost)
	_show(_wanted(), true)


func _wanted() -> bool:
	match String(place.mode):
		"clock":
			return _phase() < float(place.get("share", 0.6))
		"won":
			return (int(place.from) < 0 or MapGen.won.has(int(place.from) + int(place.get("base", 0)))) and (int(place.to) < 0 or not MapGen.won.has(int(place.to) + int(place.get("base", 0))))
		"world":
			return _side_on == int(place.side)
	return true


func _phase() -> float:
	return fposmod(MapClock.now() / float(place.get("period", 6.0)) + float(place.get("phase", 0.0)), 1.0)


func turn(side: int) -> void:
	_side_on = side


func _show(on: bool, quiet := false) -> void:
	_on = on
	for b: StaticBody3D in _bodies:
		for c in b.get_children():
			c.set_deferred("disabled", not on)
	if _art:
		_art.visible = on
		_ghost.redraw()
	if not quiet and _awake(1300.0):
		Sfx.play("dash", 0.4 if on else 0.3)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	MapClock.tick(delta)
	var on := _wanted()
	if on != _on:
		_show(on)
	if _art and on and place.mode == "clock":
		var left := (float(place.get("share", 0.6)) - _phase()) * float(place.get("period", 6.0))
		_art.visible = left > 0.9 or fmod(left, 0.22) > 0.08


func _paint_ghost(b: MeshBrush) -> void:
	if _on or place.mode == "won":
		return
	var c := Color(0.75, 0.55, 1.0, 0.55) if place.mode != "world" or int(place.side) == 1 else Color(1.0, 0.85, 0.5, 0.55)
	for w: Dictionary in place.works:
		if not w.has("at"):
			continue
		var o := _local(MapGen.px(w.at))
		var half: Vector3 = Vector3(w.r, 0, w.r) * 50.0 if w.has("r") else (w.size as Vector3) * 25.0
		var a: float = float(w.get("yaw", 0.0)) - yaw
		var pts := []
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := Vector2(q.x * half.x, q.y * half.z).rotated(a)
			pts.append(o + Vector3(p.x, 0, p.y))
		for i in 4:
			b.pole(pts[i], pts[(i + 1) % 4], 2.2, c)
