extends "res://scripts/world/objects/map_object.gd"
## A stone lamp in the dark. Struck once it burns for good, throws light and
## slows the enemies in it. When every lamp with the same `look` burns, the
## gates with the lock "lamps_<look>" open.

const LIGHT := 330.0
const WARM := Color(1.0, 0.78, 0.4)

var lit := false
var _flare := 0.0


func _ready() -> void:
	super()
	add_to_group("lamps")


func hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-34, -118), Vector2(68, 118))


func can_use() -> bool:
	return not lit


func trigger(_dir: float, _heavy: bool) -> void:
	if lit:
		return
	lit = true
	_flare = 1.0
	Sfx.play("levelup", 0.9)
	GameFeel.hit_spark(global_position + Vector2(0, -92), 0.0, WARM, 2.0)
	var all := get_tree().get_nodes_in_group("lamps").filter(func(l: Node) -> bool: return l.look == look)
	if all.all(func(l: Node) -> bool: return l.lit):
		get_tree().call_group("gate_lamps_%s" % look, "open")
	redraw()


func _tick(delta: float) -> void:
	if not lit:
		return
	_flare = maxf(0.0, _flare - delta * 1.5)
	if _awake():
		redraw()
		for e in foes():
			if e.get("slowed") != null and Deep.dist(e, self) < LIGHT and not is_boss(e):
				e.slowed = maxf(e.slowed, 0.2)


func _paint(b: MeshBrush) -> void:
	var c := ground.lightened(0.42)
	b.lathe(Vector3.ZERO, [[22, -9], [26, 0]], c.darkened(0.1))
	b.lathe(Vector3.ZERO, [[9, -62], [11, -34], [12, -8]], c)
	b.lathe(Vector3.ZERO, [[20, -72], [27, -62], [12, -58]], c.lightened(0.1))
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			b.pole(Vector3(s * 15, -72, q * 15), Vector3(s * 15, -102, q * 15), 3.0, c.darkened(0.1))
	b.lathe(Vector3.ZERO, [[5, -128], [12, -120], [36, -103], [34, -99]], c.lightened(0.12), c.darkened(0.15))
	if lit:
		var f := 1.0 + 0.07 * sin(_t * 9.0) + _flare
		b.glow(Vector2(0, -88), 210 * f, 190 * f, Color(WARM, 0.33))
		b.ball(Vector3(0, -87, 0), Vector3(12, 13, 12), WARM)
		b.flame(Vector3(0, -80, 0), 8.0, 24.0, Color(1, 0.97, 0.8, 0.89), sin(_t * 7.0) * 3.0)
	else:
		b.ball(Vector3(0, -86, 0), Vector3(10, 10, 10), Color(0.12, 0.1, 0.1))
