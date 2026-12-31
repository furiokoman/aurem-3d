class_name Solid
## Der feste Grund der Welt. Karten sind echte 3D-Körper (Jolt): Land, Felsen,
## Häuser, Brücken. Figuren bleiben Knoten in Pixeln mit Tiefe (deep.gd); hier
## wird ihr Schritt im Raum gerechnet und gefragt, wo Boden und Wände sind.
##
## Maße: innen Meter (y nach oben), außen Pixel (y nach unten, Tiefe dazu).

const S := 0.02
## Alles, worauf man steht und wogegen man läuft.
const GROUND := 1
## Zäune der Arenen: halten Figuren, nicht Blicke und Schüsse.
const FENCE := 2
## Was auch die Kamera aufhält (Fels, Mauern; keine dünnen Bretter).
const WALL := 4
const SOLID := GROUND | WALL

## So hohe Kanten nimmt man im Laufen mit (m).
const STEP := 0.42


static func m(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, -y, z) * S


static func px(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, v.z) / S


static func space() -> PhysicsDirectSpaceState3D:
	return View.get_world_3d().direct_space_state


static func ray(a: Vector3, b: Vector3, mask := GROUND) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	return space().intersect_ray(q)


## Oberkante unter einem Punkt (px), INF = nichts.
static func top(x: float, y: float, z: float, down := 6000.0) -> float:
	var a := m(x, y, z)
	var hit := ray(a, a - Vector3(0, down * S, 0))
	if hit.is_empty():   # genau auf der Naht zweier Dreiecke trifft er nichts
		a += Vector3(0.03, 0, 0.04)
		hit = ray(a, a - Vector3(0, down * S, 0))
	return INF if hit.is_empty() else -hit.position.y / S


## Steht zwischen zwei Punkten (px) etwas?
static func between(a: Vector3, b: Vector3, mask := GROUND) -> bool:
	return not ray(m(a.x, a.y, a.z), m(b.x, b.y, b.z), mask).is_empty()


static func body(layer := SOLID) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	return b


static func shape(to: Node3D, s: Shape3D, at := Transform3D.IDENTITY) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = at
	to.add_child(c)
	return c


static func block(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


# ---------------------------------------------------------------------------
# Schritte der Figuren
# ---------------------------------------------------------------------------

## Der Körper einer Figur: eine Kapsel, `wide` und `tall` in px.
static func figure(wide: float, tall: float) -> CharacterBody3D:
	var c := CharacterBody3D.new()
	c.collision_layer = 0
	c.collision_mask = GROUND
	c.floor_max_angle = deg_to_rad(50.0)
	c.floor_snap_length = 0.28
	c.safe_margin = 0.01
	c.platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	var s := CapsuleShape3D.new()
	s.height = maxf(tall, 20.0) * S
	s.radius = clampf(wide * 0.5 * S, 0.12, s.height * 0.5)
	var hull := CollisionShape3D.new()
	hull.shape = s
	hull.position.y = s.height * 0.5
	c.add_child(hull)
	return c


## Ein Schritt mit der eigenen Geschwindigkeit. v: in der Bahn, wie immer.
static func step(n: PaintBody) -> void:
	var c := n.hull()
	var k: Vector2 = n.lane
	c.global_position = m(n.global_position.x, n.global_position.y, n.depth)
	var v := Vector3(n.velocity.x * k.x, -n.velocity.y, n.velocity.x * k.y) * S
	c.velocity = v
	var stood := c.is_on_floor()
	var from_y := n.global_position.y
	c.move_and_slide()
	if stood and v.y <= 0.01 and c.is_on_wall() and Vector2(v.x, v.z).length() > 0.4:
		_step_over(c, v)
	var at := px(c.global_position)
	n.global_position = Vector2(at.x, at.y)
	n.depth = 0.0 if Deep.flat else at.z
	var w := c.velocity / S
	# An einer Wand bleibt nur, was an ihr entlang geht.
	n.velocity = Vector2(w.x * k.x + w.z * k.y, -w.y)
	n.on_floor = c.is_on_floor()
	# Zwischen zwei Schrägen eingeklemmt: kein Boden, aber auch kein Fallen.
	# Dann gilt es als Stehen, damit man wieder herausspringen kann.
	if not n.on_floor and v.y < -0.1 and absf(at.y - from_y) < 0.2:
		n.wedged += 1
		n.on_floor = n.wedged > 8
	else:
		n.wedged = 0
	n.on_wall = c.is_on_wall()
	n.on_ceiling = c.is_on_ceiling()


## Kleine Kanten halten niemanden auf.
static func _step_over(c: CharacterBody3D, v: Vector3) -> void:
	var way := Vector3(v.x, 0, v.z).normalized() * 0.16
	var from := c.global_transform
	var up := from.translated(Vector3(0, STEP, 0))
	if c.test_move(from, Vector3(0, STEP, 0)) or c.test_move(up, way):
		return
	var hit := KinematicCollision3D.new()
	if not c.test_move(up.translated(way), Vector3(0, -STEP - 0.05, 0), hit):
		return
	if hit.get_normal().y < 0.72:
		return
	c.global_position = up.origin + way + hit.get_travel()
	c.velocity = Vector3(v.x, 0, v.z)


## Schiebt eine Figur (px), sie bleibt an Wänden stehen.
static func nudge(n: PaintBody, x: float, z: float) -> void:
	if absf(x) + absf(z) < 0.001:
		return
	var c := n.hull()
	var up := Vector3(0, 0.12, 0)
	c.global_position = m(n.global_position.x, n.global_position.y, n.depth) + up
	c.move_and_collide(Vector3(x, 0, z) * S)
	n.global_position.x = c.global_position.x / S
	if not Deep.flat:
		n.depth = c.global_position.z / S


## Passt die Figur an diese Stelle (Füße, px)?
static func fits(n: PaintBody, at: Vector3) -> bool:
	return not n.hull().test_move(Transform3D(Basis.IDENTITY, m(at.x, at.y - 3.0, at.z)), Vector3(0, 0.01, 0))
