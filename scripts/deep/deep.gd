class_name Deep
## Die dritte Richtung. Das Spiel rechnet weiter in den Pixeln des 2D-Spiels
## (50 px = 1 m): x läuft den Weg entlang, y nach unten. Dazu kommt `depth`,
## quer zum Weg. Karten sind in diese Richtung ausgezogen, HALF breit nach
## beiden Seiten.
##
## Wer gerade handelt (Figur, Gegner, Geschoss), hat eine Bahn (`lane`): die
## senkrechte Ebene durch ihn in seine Blickrichtung. Ihr Vektor zeigt nie nach
## links (lane.x >= 0), damit facing = +1 / -1 dasselbe bedeutet wie in 2D.
## Zwischen enter() und leave() rechnet aller Code in dieser Bahn: at(),
## rect() und speed() sagen, wo die anderen in ihr stehen, und was in die Welt
## gesetzt wird (Paint._enter_tree), landet von dort am richtigen Platz.
## Außerhalb gilt die Bahn der Karte: x bleibt x, Tiefe 0.

const HALF := 250.0
## Plattformen reichen nur so weit nach beiden Seiten.
const PLANK := 150.0
## Kollisionsebene für alles, was über die ganze Breite geht (Boden, Wände).
const SOLID := 1 | 32
const FAR := Vector2(0, 1.0e6)

## Alles auf einer Linie wie im 2D-Spiel (Tests der übernommenen Regeln).
static var flat := false

static var x0 := 0.0
static var z0 := 0.0
static var u := Vector2.ZERO
## So weit neben der Bahn trifft noch, was gerade geprüft wird.
static var breadth := 22.0
## > 0: Flächenwirkung, Abstände zählen in alle Richtungen.
static var around := 0


static var _stack := PackedFloat32Array()


static func _push() -> Vector4:
	_stack.append(breadth)
	_stack.append(float(around))
	breadth = 22.0
	around = 0
	return Vector4(x0, z0, u.x, u.y)


static func _pop() -> float:
	var v := _stack[-1]
	_stack.resize(_stack.size() - 1)
	return v


static func enter(n: Node2D) -> Vector4:
	var was := _push()
	x0 = n.global_position.x
	z0 = n.depth
	u = n.lane
	return was


## Wie enter(), nachdem man sich in der eigenen Zeit bewegt oder gedreht hat.
## Außerhalb davon bleibt keine Bahn zurück.
static func refresh(n: Node2D) -> void:
	if _stack.is_empty():
		return
	x0 = n.global_position.x
	z0 = n.depth
	u = n.lane


static func leave(was: Vector4) -> void:
	around = int(_pop())
	breadth = _pop()
	x0 = was.x
	z0 = was.y
	u = Vector2(was.z, was.w)


## Niemand handelt: x bleibt x, die Tiefe spielt keine Rolle.
static func neutral() -> Vector4:
	var was := _push()
	x0 = 0.0
	z0 = 0.0
	u = Vector2.ZERO
	return was


## Bahn an einer Stelle ohne Figur (Nachrichten aus dem Netz, Zeitzünder).
static func enter_at(x: float, d: float, lane: Vector2) -> Vector4:
	var was := _push()
	x0 = x
	z0 = d
	u = lane
	return was


## Die laufende Bahn merken, für enter_at() nach einem await.
static func here() -> Vector4:
	return Vector4(x0, z0, u.x, u.y)


static func z(n) -> float:
	return n.depth if "depth" in n else z0


## Wo jemand steht, in der laufenden Bahn. Der Abstand stimmt immer, auch
## wenn er neben der Bahn steht.
static func at(o) -> Vector2:
	var p: Vector2 = o.global_position
	if flat or u == Vector2.ZERO:
		return p
	_asked = p.x
	_asked_z = z(o)
	_asked_at = _far(p.x, _asked_z)
	return Vector2(_asked_at, p.y)


## Nach wem zuletzt gefragt wurde: Effekte an dieser Stelle gehören zu ihm.
static var _asked := 0.0
static var _asked_z := 0.0
static var _asked_at := INF


static func _far(x: float, d: float) -> float:
	var dx := x - x0
	var dz := d - z0
	if dz == 0.0 and u.y == 0.0:
		return x
	var along := dx * u.x + dz * u.y
	return x0 + (sqrt(dx * dx + dz * dz) if along >= 0.0 else -sqrt(dx * dx + dz * dz))


## Eine Trefferfläche in der laufenden Bahn; neben ihr: weit weg.
## half: halbe Dicke des anderen quer zur Bahn.
static func rect(r: Rect2, o, half := 18.0) -> Rect2:
	if flat or u == Vector2.ZERO:
		return r
	return box(r, z(o), half)


static func box(r: Rect2, d: float, half := 18.0) -> Rect2:
	if flat or u == Vector2.ZERO:
		return r
	var c := r.get_center().x
	var dx := c - x0
	var dz := d - z0
	var x: float
	if around > 0:
		x = _far(c, d)
	else:
		if absf(dz * u.x - dx * u.y) > half + breadth:
			return Rect2(r.position + FAR, r.size)
		x = x0 + dx * u.x + dz * u.y
	return Rect2(x - r.size.x * 0.5, r.position.y, r.size.x, r.size.y)


## Abstand quer zur Bahn.
static func side(o) -> float:
	return 0.0 if flat or u == Vector2.ZERO else (z(o) - z0) * u.x - (o.global_position.x - x0) * u.y


## Blickrichtung eines anderen, +1 / -1 in der laufenden Bahn.
static func face(o) -> float:
	if flat or u == Vector2.ZERO or not "lane" in o:
		return o.facing
	return o.facing if (o.lane as Vector2).dot(u) >= 0.0 else -o.facing


## Geschwindigkeit eines anderen in der laufenden Bahn.
static func speed(o) -> Vector2:
	if flat or u == Vector2.ZERO or not "lane" in o:
		return o.velocity
	return Vector2(o.velocity.x * (o.lane as Vector2).dot(u), o.velocity.y)


## Abstand zweier Dinge im Raum (Füße).
static func dist(a: Node2D, b: Node2D) -> float:
	var d := a.global_position.distance_to(b.global_position)
	return d if flat else Vector2(d, z(a) - z(b)).length()


## Wo jemand von n aus gesehen steht, ohne Bahn: x mit dem Vorzeichen der Karte.
static func seen(n: Node2D, o) -> Vector2:
	var p: Vector2 = o.global_position
	if flat:
		return p
	var dx: float = p.x - n.global_position.x
	var dz: float = z(o) - z(n)
	return Vector2(n.global_position.x + sqrt(dx * dx + dz * dz) * (1.0 if dx >= 0.0 else -1.0), p.y)


## Aus der laufenden Bahn in die Welt: (x, Tiefe).
static func out(x: float) -> Vector2:
	if flat or u == Vector2.ZERO:
		return Vector2(x, z0)
	return Vector2(x0 + (x - x0) * u.x, z0 + (x - x0) * u.y)


## Die Bahn für eine Richtung in der Fläche (x, Tiefe).
static func lane_of(dir: Vector2) -> Vector2:
	if dir.length_squared() < 0.0001:
		return Vector2.RIGHT
	dir = dir.normalized()
	return dir if dir.x > 0.0 or (dir.x == 0.0 and dir.y > 0.0) else -dir


## Die Bahn von der laufenden Stelle zu jemandem.
static func toward(o) -> Vector2:
	if flat:
		return Vector2.RIGHT
	if u == Vector2.ZERO:
		return Vector2.RIGHT
	var d := Vector2(o.global_position.x - x0, z(o) - z0)
	return u if d.length_squared() < 1.0 else lane_of(d)


## Neue Bahn für jemanden: Blick und Schwung bleiben in der Welt, wie sie sind.
static func turn(n: Node2D, lane: Vector2) -> void:
	if n.lane == lane:
		return
	var k: float = (n.lane as Vector2).dot(lane)
	n.lane = lane
	if "velocity" in n:
		n.velocity.x *= k
	if k < 0.0 and "facing" in n:
		n.facing = -n.facing


## Schritt mit der eigenen Geschwindigkeit, ohne Physik.
static func fly(n: Node2D, v: Vector2, delta: float) -> void:
	n.position.x += v.x * n.lane.x * delta
	n.position.y += v.y * delta
	n.depth += v.x * n.lane.y * delta


## Physikschritt für Figuren: x und y wie in 2D, die Tiefe dazu.
static func slide(n: CharacterBody2D) -> void:
	if not flat:
		_mind_planks(n)
	var at := n.global_position
	var v := n.velocity
	_slide(n)
	# The physics server can answer with NaN (wedged between moving bodies);
	# a figure would be gone for good, so it stays where it was.
	if not n.global_position.is_finite() or not n.velocity.is_finite():
		n.global_position = at
		n.velocity = Vector2.ZERO


## Neben einer Plattform fällt der Spieler vorbei; alle anderen rücken auf sie.
static func _mind_planks(n: CharacterBody2D) -> void:
	if n.has_method("steers_free") and n.steers_free():
		n.collision_mask = 8 | (32 if absf(n.depth) > PLANK + 8.0 else 1)
	elif absf(n.depth) > PLANK - 15.0 and (Engine.get_physics_frames() + n.get_instance_id()) % 4 == 0 and n.is_on_floor():
		var y := MapGen.ground_at(n.global_position.x, n.global_position.y - 40.0)
		if not is_finite(y) or absf(y - n.global_position.y) > 14.0:
			n.depth = move_toward(n.depth, 0.0, 14.0)


static func _slide(n: CharacterBody2D) -> void:
	if flat or n.lane == Vector2.RIGHT:
		n.move_and_slide()
		return
	var v: float = n.velocity.x
	var k: Vector2 = n.lane
	n.velocity.x = v * k.x
	n.move_and_slide()
	var step := n.get_physics_process_delta_time()
	n.depth = clampf(n.depth + v * k.y * step, -limit(n), limit(n))
	# An einer Wand bleibt nur, was an ihr entlang geht.
	n.velocity.x = v * k.y * k.y + n.velocity.x * k.x


static func limit(n: Node2D) -> float:
	return HALF - 20.0


## Was in die Welt gesetzt wurde: aus der laufenden Bahn an seinen Platz.
## snaps: gehört an die Figur, nach der eben gefragt wurde (Zahlen, Funken).
static func place(n: Node2D, snaps := false) -> void:
	if flat or u == Vector2.ZERO:
		return
	n.lane = u
	if snaps and absf(n.position.x - _asked_at) < 60.0:
		n.position.x += _asked - _asked_at
		n.depth = _asked_z
		return
	var p := out(n.position.x)
	n.position.x = p.x
	n.depth = clampf(p.y, -HALF, HALF)


## Dreht die Flugrichtung in der Fläche auf jemanden zu, höchstens um `most`.
static func steer(n: Node2D, o, most: float) -> void:
	if flat:
		return
	var to := Vector2(o.global_position.x - n.global_position.x, z(o) - n.depth)
	if to.length_squared() < 4.0:
		return
	var way: Vector2 = n.lane * (1.0 if n.velocity.x >= 0.0 else -1.0)
	way = way.rotated(clampf(way.angle_to(to), -most, most))
	var speed_now := absf(n.velocity.x)
	n.lane = lane_of(way)
	n.velocity.x = speed_now * (1.0 if (n.lane as Vector2).dot(way) > 0.0 else -1.0)


## Wohin ein Stoß in der laufenden Bahn zeigt, in der Welt (x, Tiefe).
static func push(x: float) -> Vector2:
	return (Vector2.RIGHT if flat or u == Vector2.ZERO else u) * signf(x)


## Wohin jemand schaut, in der Welt.
static func heading(n: Node2D) -> Vector2:
	return n.lane * n.facing


## Wohin ein Stoß (+1, 0) der laufenden Bahn jemanden wirft, in der Welt. Bei
## Flächenwirkung von der Mitte weg.
static func shove_dir(o) -> Vector2:
	if flat:
		return Vector2.RIGHT
	var way := Vector2.RIGHT if u == Vector2.ZERO else u
	if around <= 0:
		return way
	var d := Vector2(o.global_position.x - x0, z(o) - z0)
	if d.length_squared() < 1.0:
		return way
	d = d.normalized()
	return d if d.dot(way) >= 0.0 else -d


## Flächenwirkung um einen Punkt der laufenden Bahn. Danach liegt er bei
## mid(center), alle Abstände zählen von dort in jede Richtung.
static func ring(center: Vector2) -> Vector4:
	var was := _push()
	around = int(_stack[-1])
	if flat:
		return was
	var p := out(center.x)
	x0 = p.x
	z0 = p.y
	if u == Vector2.ZERO:
		u = Vector2.RIGHT
	around += 1
	return was


static func mid(center: Vector2) -> Vector2:
	return center if flat else Vector2(x0, center.y)


static func ring_end(was: Vector4) -> void:
	leave(was)


## Ein Punkt der Welt, auf die laufende Bahn gelotet.
static func into(x: float, d: float) -> float:
	if flat or u == Vector2.ZERO:
		return x
	return x0 + (x - x0) * u.x + (d - z0) * u.y


## Etwas, das schon da ist, an einen Punkt der laufenden Bahn setzen.
static func put(n: Node2D, at_lane: Vector2) -> void:
	n.position = at_lane
	if not flat:
		place(n)


## Bei jemandem, in der Richtung der laufenden Bahn (Effekte an seiner Stelle).
static func enter_as(n: Node2D) -> Vector4:
	return enter_at(n.global_position.x, z(n), Vector2.RIGHT if u == Vector2.ZERO else u)
