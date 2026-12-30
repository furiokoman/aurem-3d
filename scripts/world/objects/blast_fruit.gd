extends "res://scripts/world/objects/map_object.gd"
## Bursts when it is hit and sets off the others around it. Grows back.
## Looks: "fruit" (forest), "barrel" (powder, harbor), "pot" (embers, village
## and fortress), "shard" (a bubble of the rift).

const FUSE := 0.16
const BACK := 15.0
const COLORS := {"fruit": Color(1.0, 0.5, 0.2), "barrel": Color(1.0, 0.6, 0.25), "pot": Color(1.0, 0.45, 0.15), "shard": Color(0.72, 0.4, 1.0)}

var _fuse := -1.0
var _heavy := false


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-24, -58), Vector2(48, 58))


func can_use() -> bool:
	return _cool <= 0.0 and _fuse < 0.0


func trigger(_dir: float, _strong: bool) -> void:
	if can_use():
		_fuse = FUSE
		redraw()


func _tick(delta: float) -> void:
	if _fuse >= 0.0:
		_fuse -= delta
		if _fuse < 0.0:
			_burst()
	elif _cool > 0.0 and _cool < 0.6:
		scale = Vector2.ONE * maxf(0.05, 1.0 - _cool / 0.6)
		redraw()   # growing back
	elif scale != Vector2.ONE and _cool <= 0.0:
		scale = Vector2.ONE


func _burst() -> void:
	_cool = BACK
	redraw()
	var at := global_position + Vector2(0, -34)
	var c: Color = COLORS.get(look, COLORS.fruit)
	Sfx.play("explosion", 1.15)
	GameFeel.shake(5.0)
	GameFeel.hit_spark(at, 0.0, c, 2.2)
	var ring := preload("res://scripts/fx/ring_fx.gd").new()
	ring.position = at
	ring.radius = ObjectData.FRUIT_RADIUS
	ring.color = c
	GameFeel.fx_root.add_child(ring)
	for e in foes():
		var to: Vector2 = e.hurtbox_rect().get_center() - at
		if Vector2(to.length(), off(e)).length() < ObjectData.FRUIT_RADIUS + 20.0:
			hurt(e, ObjectData.SHARE.fruit, Vector2(signf(to.x) * 480.0, -320.0))
	# Whatever stands close goes off too. Every client works this out itself.
	for o in get_tree().get_nodes_in_group(GROUP):
		if o != self and o.can_use() and o.hit_rect().get_center().distance_to(at) < ObjectData.FRUIT_RADIUS + 10.0:
			o.trigger(signf(o.global_position.x - global_position.x), true)
	for life in get_tree().get_nodes_in_group("small_life"):
		life.blast(at, ObjectData.FRUIT_RADIUS)


func _paint(b: MeshBrush) -> void:
	var c: Color = COLORS.get(look, COLORS.fruit)
	if _cool > 0.6:
		# What is left: a stalk, some splinters.
		if look == "fruit":
			_stalk(b)
		else:
			for i in 6:
				b.pole(Vector3(cos(i * 1.1) * 12, 0, sin(i * 1.1) * 12), Vector3(cos(i * 1.1) * 19, -8 - (i % 3) * 3, sin(i * 1.1) * 19), 3.0, ground.lightened(0.1))
		return
	var hot := c.lightened(0.5) if _fuse >= 0.0 else c
	var o := Vector3.ZERO
	match look:
		"fruit":
			_stalk(b)
			b.glow(Vector2(0, -36), 46, 46, Color(hot, 0.35))
			b.lathe(o, [[3, -58], [14, -53], [22, -40], [22, -28], [14, -16], [4, -12]], hot.lightened(0.15), hot.darkened(0.35))
			for i in 5:
				var a := TAU * i / 5.0
				b.pole(Vector3(0, -56, 0), Vector3(cos(a) * 15, -61, sin(a) * 15), 3.0, Color(0.36, 0.6, 0.24))
				b.pole(Vector3(cos(a + 0.6) * 21.5, -44, sin(a + 0.6) * 21.5), Vector3(cos(a + 0.6) * 21.5, -24, sin(a + 0.6) * 21.5), 2.0, hot.lightened(0.4))
		"barrel":
			var wood := Color(0.52, 0.34, 0.2)
			b.lathe(o, [[18, -53], [23, -40], [24, -26], [23, -12], [18, 0]], wood.lightened(0.1), wood.darkened(0.2))
			for y: float in [-9, -43]:
				b.lathe(o, [[21, y - 4], [23.6, y - 3], [23.6, y + 3], [21, y + 4]], Color(0.26, 0.26, 0.3))
			for i in 4:
				var a := TAU * i / 4.0
				b.ball(Vector3(cos(a) * 22, -26, sin(a) * 22), Vector3(4 if i % 2 == 0 else 9, 11, 9 if i % 2 == 0 else 4), hot)
			b.pole(Vector3(0, -52, 0), Vector3(7, -64, 3), 1.8, Color(0.8, 0.75, 0.6))
			b.glow_at(Vector3(7, -65, 3), 20, Color(1, 0.7, 0.3, 0.8))
		"pot":
			var clay := Color(0.6, 0.33, 0.22)
			b.glow(Vector2(0, -44), 48, 40, Color(hot, 0.4))
			b.lathe(o, [[22, -44], [22, -38], [20, -36], [25, -22], [20, -8], [12, 0]], clay.lightened(0.1), clay.darkened(0.25))
			for i in 5:
				var a := TAU * i / 5.0
				b.pole(Vector3(cos(a) * 22, -31, sin(a) * 22), Vector3(cos(a + 0.4) * 22, -14, sin(a + 0.4) * 22), 2.6, hot)
			for i in 5:
				b.flame(Vector3(cos(i * 1.3) * 10, -42, sin(i * 1.3) * 10), 8.0, 20.0 + (i % 2) * 9, Color(hot.lightened(0.1 * i), 0.89), 2.0)
		_:
			b.glow(Vector2(0, -34), 52, 52, Color(hot, 0.4))
			b.ball(Vector3(0, -34, 0), Vector3.ONE * 17, Color(0.16, 0.05, 0.3))
			b.ball(Vector3(0, -34, 0), Vector3.ONE * 25, Color(hot, 0.4))
			for i in 4:
				var a := TAU * i / 4.0
				b.pole(Vector3(cos(a) * 25, -34, sin(a) * 25), Vector3(cos(a + 1.2) * 12, -50, sin(a + 1.2) * 12), 1.8, hot.lightened(0.3))
	b.draw_set_transform(Vector2.ZERO)


func _stalk(b: MeshBrush) -> void:
	var leaf := Color(0.26, 0.48, 0.22)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var e := Vector3(-sin(a), 0, cos(a)) * 8.0
		b.quad(Vector3.ZERO, d * 18 + e + Vector3(0, -15, 0), d * 38 + Vector3(0, -8, 0), d * 18 - e + Vector3(0, -15, 0), leaf.lightened(0.08 * (i % 2)))
	b.pole(Vector3.ZERO, Vector3(0, -16, 0), 4.0, leaf.darkened(0.2))
