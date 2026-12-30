extends Paint
## Base of the big places of a map (MapGen `places`): one per map, with its
## own art and its own rule. Collision comes from the map data, so every
## player of a co-op game stands on the same ground.

const MapObject := preload("res://scripts/world/objects/map_object.gd")

var place := {}
var ground := Color(0.3, 0.3, 0.3)
var edge := Color(0.6, 0.6, 0.6)
var x0 := 0.0
var x1 := 0.0
var y := 0.0
var _t := 0.0


func _ready() -> void:
	x0 = place.x0
	x1 = place.x1
	y = place.y
	_build()


## Fills the place: _layer() calls.
func _build() -> void:
	pass


## One layer of the picture, one mesh. Still layers are painted once; keep the
## returned node and call redraw() on those that move.
## how: see WorldLook.relief (body in the middle, "walls", "left", "wide").
func _layer(z: int, painter: Callable, how := "", half := 0.0) -> Node2D:
	var n := Paint.new()
	n.z_index = z
	if how != "":
		n.set_meta("relief", how)
	if half > 0.0:
		n.set_meta("half", half)
	n.draw.connect(func() -> void:
		var b := MeshBrush.new()
		painter.call(b)
		b.commit(n))
	add_child(n)
	return n


## Is the camera close?
func _awake() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return true
	var x := cam.get_screen_center_position().x
	return x > x0 - 1000.0 and x < x1 + 1000.0


## The player here, null while dead or elsewhere.
func _me(margin := 0.0) -> Node2D:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p and p.is_alive() and p.global_position.x > x0 - margin and p.global_position.x < x1 + margin:
		return p
	return null


## Is a fight going on around the player here (or the boss)?
func _fight() -> bool:
	var d := get_tree().current_scene.get("director") as Node
	return d != null and d.fighting()


## Is any player of the game here?
func _anyone(margin := 0.0) -> bool:
	return (get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_player")).any(func(p: Node2D) -> bool:
		return p.is_alive() and p.global_position.x > x0 - margin and p.global_position.x < x1 + margin and absf(p.global_position.y - y) < 700.0)


## The same number for every player of a co-op game: 0 to 1.
static func _dice(n: float) -> float:
	return fposmod(sin(n) * 43758.5, 1.0)


## How far someone stands beside a line across the way.
static func _off(n: Node, z: float) -> float:
	return 0.0 if Deep.flat else absf(Deep.z(n) - z)


## Takes a share of the player's full life, never the last bit.
func _sting(p: Node, share: float) -> void:
	p.hp = maxf(1.0, p.hp - p.stats.max_hp * share)


## Fire, water or light that belongs to nothing solid.
static func _flame(b: MeshBrush, at: Vector2, w: float, h: float, c: Color, lean: float, z := 0.0) -> void:
	b.flame(Vector3(at.x, at.y, z), w, h, c, lean)


## Ein Mast mit zwei Segeln, die quer zum Schiff im Wind stehen.
func _mast(b: MeshBrush, m: float, h: float, wood: Color, cloth: Color) -> void:
	b.pole(Vector3(m, y, 0), Vector3(m, y - h, 0), 12.0, wood.lightened(0.1))
	for k in 2:
		var top := y - h + 26.0 + k * 200.0
		var hw := 180.0 + k * 45.0
		b.pole(Vector3(m, top, -hw - 14.0), Vector3(m, top, hw + 14.0), 7.0, wood)
		const N := 6
		var on := func(i: int, j: int) -> Vector3:
			var u := i / float(N) * 2.0 - 1.0
			var v := j / 4.0
			var belly := (1.0 - u * u) * sin(v * PI * 0.9) * 62.0
			return Vector3(m + 8.0 + belly + v * 26.0, top + v * 172.0 * (1.0 - 0.08 * absf(sin(i * 2.4)) * v), u * hw)
		for i in N:
			for j in 4:
				var c := cloth.darkened(0.06 * ((i + j) % 2) + 0.05 * j)
				b.quad(on.call(i, j), on.call(i + 1, j), on.call(i + 1, j + 1), on.call(i, j + 1), c)
	for s: float in [-1.0, 1.0]:
		b.pole(Vector3(m, y - h + 60.0, 0), Vector3(m - 150.0, y - 20.0, s * Deep.HALF), 1.8, wood.darkened(0.5))
		b.pole(Vector3(m, y - h + 60.0, 0), Vector3(m + 150.0, y - 20.0, s * Deep.HALF), 1.8, wood.darkened(0.5))
