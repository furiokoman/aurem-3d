extends Paint
## Grundlage der Orte mit eigener Regel (level.gd `place`): ein Tor, ein Lift,
## steigendes Wasser. Der Knoten steht am Ort `place.at` und schaut nach
## `place.yaw`. Gemalt wird darum herum: Pixel, x voraus, y nach unten, z nach
## rechts. Was fest ist, sind Körper in Metern unter `base`.

const MapObject := preload("res://scripts/world/objects/map_object.gd")

var place := {}
var ground := Color(0.3, 0.3, 0.3)
var edge := Color(0.6, 0.6, 0.6)
## Ort (px) und Richtung (rad).
var at := Vector3.ZERO
var yaw := 0.0
var base: Node3D
var _t := 0.0
var _mason: Mason


func _enter_tree() -> void:
	at = place.at
	yaw = 0.0 if Deep.flat else float(place.get("yaw", 0.0))
	position = Vector2(at.x, at.y)
	super()
	depth = 0.0 if Deep.flat else at.z
	lane = Vector2.from_angle(yaw)


func _ready() -> void:
	base = Node3D.new()
	base.transform = Works.xf(MapGen.to_m(at), yaw)
	add_child(base)
	_build()


## Fills the place: _layer() and _solid() calls.
func _build() -> void:
	pass


## One layer of the picture, painted around the place. Keep the returned node
## and call redraw() on those that move.
func _layer(painter: Callable) -> Paint:
	var n := Paint.new()
	n.draw.connect(func() -> void:
		var b := MeshBrush.new()
		painter.call(b)
		b.commit(n))
	add_child(n)
	return n


## Ein festes Bild in Metern unter `to`, gebaut mit den Werkzeugen des Fundus.
func _solid(to: Node3D, paint: Callable) -> Node3D:
	if not View.on:
		return null
	var m := mason()
	m._begin()
	paint.call(m)
	if m.b.empty():
		return null
	var n := m.b.bake(View.place.solid, View.place.light, View.place.glow)
	to.add_child(n)
	return n


func mason() -> Mason:
	if _mason == null:
		_mason = Mason.new(View.place)
		var i := maxi(WorldLook.section_at(MapGen.to_m(at)), 0)
		_mason.region = MapGen.lands[i].region
		_mason.rock_mat = View.place.terrain[i]
	return _mason


## Ein Körper unter `base` (Meter): eine Kiste, `c` ihre Mitte.
func _box(size: Vector3, c: Vector3, layer := Solid.SOLID) -> CollisionShape3D:
	var b := Solid.body(layer)
	base.add_child(b)
	return Solid.shape(b, Solid.block(size), Transform3D(Basis.IDENTITY, c))


## Is the camera close?
func _awake(reach := 2600.0) -> bool:
	return View.away(at) < reach


## Abstand am Boden, in px.
func _off(n: Node2D, to := Vector3.INF) -> float:
	var q := at if to == Vector3.INF else to
	return Vector2(n.global_position.x - q.x, 0.0 if Deep.flat else Deep.z(n) - q.z).length()


## Ein Ort (px), vom Tor aus gesehen: x voraus, y nach unten, z nach rechts.
func _local(p: Vector3) -> Vector3:
	var d := p - at
	return Vector3(d.x * cos(yaw) + d.z * sin(yaw), d.y, -d.x * sin(yaw) + d.z * cos(yaw))


func _world(p: Vector3) -> Vector3:
	return at + Vector3(p.x * cos(yaw) - p.z * sin(yaw), p.y, p.x * sin(yaw) + p.z * cos(yaw))


## The player within r (px), null while dead or elsewhere.
func _me(r: float, tall := 700.0) -> Node2D:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p if p and p.is_alive() and _off(p) < r and absf(p.global_position.y - at.y) < tall else null


## Is any player of the game here?
func _anyone(r: float, tall := 700.0) -> bool:
	return (get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_player")).any(func(p: Node2D) -> bool:
		return p.is_alive() and _off(p) < r and absf(p.global_position.y - at.y) < tall)


## Is a fight going on around the player here (or the boss)?
func _fight() -> bool:
	var d := get_tree().current_scene.get("director") as Node
	return d != null and d.fighting()


func _foes() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.has_method("hurtbox_rect") and e.ai != e.AI.DEAD)


## The same number for every player of a co-op game: 0 to 1.
static func _dice(n: float) -> float:
	return fposmod(sin(n) * 43758.5, 1.0)


## Takes a share of the player's full life, never the last bit, and throws
## him: way (x, depth) with its strength, up.
func _bite(p: Node, share: float, way := Vector2.ZERO, up := 0.0) -> void:
	if p.invulnerable:
		return
	p.hp = maxf(1.0, p.hp - p.stats.max_hp * share)
	if up > 0.0:
		p.throw_way(Vector2(way.x, -up), way.y)
		Sfx.play("hurt")
		GameFeel.shake(5.0)


## Dasselbe für einen Gegner.
func _hit_foe(e: Node, share: float, way := Vector2.ZERO, up := 0.0) -> void:
	var dir := Deep.lane_of(way)
	var was := Deep.enter_at(e.global_position.x, Deep.z(e), dir)
	MapObject.hurt(e, share, Vector2(way.dot(dir), -up))
	Deep.leave(was)


## Von hier zu jemandem (x, Tiefe), Länge 1.
func _toward(n: Node2D, from := Vector3.INF) -> Vector2:
	var q := at if from == Vector3.INF else from
	var d := Vector2(n.global_position.x - q.x, 0.0 if Deep.flat else Deep.z(n) - q.z)
	return d.normalized() if d.length() > 1.0 else Vector2.RIGHT


static func _flame(b: MeshBrush, p: Vector3, w: float, h: float, c: Color, lean := 0.0) -> void:
	b.flame(p, w, h, c, lean)
