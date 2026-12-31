class_name Works
## Die Bauten eines Abschnitts als feste Körper (level.gd `works`). Das Bild
## dazu macht view/mason.gd nach denselben Maßen.
##   slab   {at, size, yaw, look}      ebene Fläche, `at` = Mitte der Oberseite
##   post   {at, r, h, look}           Pfeiler, Fels, Baumstumpf, Insel
##   ramp   {a, b, w, look}            Treppe
##   wall   {a, b, h, thick, look}     Mauer
##   bridge {a, b, w, look, holes}     Brücke, holes: fehlende Stellen (0 bis 1)
##   vault  {a, b, w, h, look}         Decke eines Gangs
##   hull   {at, size, yaw}            Schiffsrumpf, `at` = Mitte des Decks,
##          size: lang, tief, breit; der Bug zeigt nach `yaw`
##   prop   {make, n, at, yaw, scale}  ein Ding aus dem Fundus (scenery.gd)
## frail: Treffer zerstören es für eine Weile. crumble, group: bewegt sich
## (stage.gd baut es als eigenen Knoten).


static func build(root: Node3D, w: Dictionary) -> StaticBody3D:
	if w.k == "giant" or w.get("look", "") == "chain":
		return null
	var body := Solid.body()
	root.add_child(body)
	match String(w.k):
		"slab":
			body.transform = xf(w.at, w.yaw)
			Solid.shape(body, Solid.block(w.size), Transform3D(Basis.IDENTITY, Vector3(0, -w.size.y * 0.5, 0)))
			if w.size.y < 1.4:
				body.collision_layer = Solid.GROUND
		"post":
			body.position = w.at
			var c := CylinderShape3D.new()
			c.radius = w.r
			c.height = w.h
			Solid.shape(body, c, Transform3D(Basis.IDENTITY, Vector3(0, -w.h * 0.5, 0)))
		"ramp":
			_beam(body, w.a, w.b, w.w, 0.6)
		"bridge":
			body.collision_layer = Solid.GROUND
			for q: Array in spans(w):
				_beam(body, (w.a as Vector3).lerp(w.b, q[0]), (w.a as Vector3).lerp(w.b, q[1]), w.w, 0.3)
		"wall":
			var a: Vector3 = w.a
			var b: Vector3 = w.b
			var d := b - a
			body.transform = xf((a + b) * 0.5, atan2(d.z, d.x))
			Solid.shape(body, Solid.block(Vector3(Vector2(d.x, d.z).length(), w.h + absf(d.y) + 1.0, w.thick)), Transform3D(Basis.IDENTITY, Vector3(0, w.h * 0.5 - 0.5, 0)))
		"vault":
			body.collision_layer = Solid.GROUND
			_beam(body, w.a + Vector3(0, w.h + 0.6, 0), w.b + Vector3(0, w.h + 0.6, 0), w.w * 2.0 + 3.0, 0.6)
		"hull":
			body.transform = xf(w.at, w.yaw)
			var s := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for i in 11:
				var t := i / 10.0 - 0.5
				for e: float in [-0.5, 0.5]:
					pts.append(Vector3(t * w.size.x, 0, e * w.size.z * beam(t)))
					pts.append(Vector3(t * w.size.x * 0.9, -w.size.y, e * w.size.z * beam(t) * 0.45))
			s.points = pts
			Solid.shape(body, s)
		"prop":
			body.transform = Transform3D(Basis(Vector3.UP, -float(w.yaw)).scaled(Vector3.ONE * float(w.scale)), w.at)
			_prop(body, w)
			if body.get_child_count() == 0:
				body.free()
				return null
	return body


## So breit ist ein Rumpf an der Stelle t (-0.5 Heck, 0.5 Bug), 0 bis 1.
static func beam(t: float) -> float:
	return minf(lerpf(0.74, 1.0, smoothstep(-0.5, -0.25, t)), sqrt(clampf((0.52 - t) / 0.36, 0.0, 1.0)))


## Gedreht wie gezeichnet: Winkel 0 zeigt nach +x, positive nach +z.
static func xf(at: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -yaw), at)


## Eine Platte von a nach b, die Oberseite genau auf der Linie.
static func _beam(body: Node3D, a: Vector3, b: Vector3, w: float, thick: float) -> void:
	var d := b - a
	var x := d.normalized()
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x)
	Solid.shape(body, Solid.block(Vector3(d.length() + 0.1, thick, w)), Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * thick * 0.5))


## Die heilen Stücke einer Brücke.
static func spans(w: Dictionary) -> Array:
	var out := []
	var from := 0.0
	for q: Array in w.get("holes", []):
		if q[0] > from:
			out.append([from, q[0]])
		from = q[1]
	out.append([from, 1.0])
	return out


static func _box(body: Node3D, at: Vector3, size: Vector3) -> void:
	Solid.shape(body, Solid.block(size), Transform3D(Basis.IDENTITY, at))


static func _tube(body: Node3D, at: Vector3, r: float, h: float) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	Solid.shape(body, c, Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.5, 0)))


## Ein Satteldach über size.x mal size.z, so hoch wie size.y.
static func _gable(body: Node3D, size: Vector3, y: float) -> void:
	var s := ConvexPolygonShape3D.new()
	var hx := size.x * 0.5 + 0.75
	var hz := size.z * 0.5 + 0.95
	s.points = PackedVector3Array([Vector3(-hx, y - 0.1, -hz), Vector3(hx, y - 0.1, -hz), Vector3(-hx, y - 0.1, hz), Vector3(hx, y - 0.1, hz),
		Vector3(-hx, y + size.y * 0.36, -hz * 0.45), Vector3(hx, y + size.y * 0.36, -hz * 0.45), Vector3(-hx, y + size.y * 0.36, hz * 0.45), Vector3(hx, y + size.y * 0.36, hz * 0.45),
		Vector3(-hx, y + size.y + 0.1, -0.2), Vector3(hx, y + size.y + 0.1, -0.2), Vector3(-hx, y + size.y + 0.1, 0.2), Vector3(hx, y + size.y + 0.1, 0.2)])
	Solid.shape(body, s)


## Dieselben Würfe wie in scenery.gd: gleiche Nummer, gleiche Maße.
static func _prop(body: Node3D, w: Dictionary) -> void:
	var make := String(w.make)
	var n := int(w.n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Scenery.key(make, n))
	match make:
		"house":
			var size := Vector3(rng.randf_range(5.4, 7.0), rng.randf_range(2.9, 3.5), rng.randf_range(4.4, 5.2))
			var top := 0.45 + size.y
			_box(body, Vector3(0, top * 0.5, 0), Vector3(size.x, top, size.z))
			if n % 3 == 0:
				_gable(body, Vector3(size.x, 0.9, size.z), top)
				var up := Vector3(size.x * 0.66, size.y * 0.62, size.z * 0.62)
				_box(body, Vector3(0, top + 0.45 + up.y * 0.5, 0), up)
				_gable(body, Vector3(up.x, 1.7, up.z), top + 0.45 + up.y)
			else:
				_gable(body, Vector3(size.x, 2.2, size.z), top)
		"house_far":
			var size := Vector3(rng.randf_range(6, 9), rng.randf_range(3.5, 6.5), 6)
			_box(body, Vector3(0, size.y * 0.5, 0), size)
			_gable(body, Vector3(size.x, 2.4, size.z), size.y)
		"clay_house":
			rng.randf()
			rng.randf()
			var size := Vector3(rng.randf_range(4.8, 7.0), rng.randf_range(3.2, 5.2), rng.randf_range(4.2, 5.4))
			_box(body, Vector3(0, size.y * 0.5, 0), size)
			if n % 3 == 1:
				_tube(body, Vector3(size.x * 0.12, size.y, -0.4), 1.5, 1.6)
			elif n % 3 == 2:
				_box(body, Vector3(-size.x * 0.2, size.y + 0.9, -0.5), Vector3(size.x * 0.5, 1.9, size.z * 0.55))
		"fort":
			var h := rng.randf_range(6.0, 11.0)
			if n % 3 == 0:
				_tube(body, Vector3.ZERO, 2.5, h + 1.0)
				_tube(body, Vector3(0, h + 1.0, 0), 1.3, 2.2)
			else:
				var size := Vector3(rng.randf_range(7, 10), h * 0.75, 6)
				_box(body, Vector3(0, size.y * 0.5, 0), size)
		"temple":
			var size := Vector3(rng.randf_range(5.6, 7.4), 3.0, 4.8)
			for i in 3:
				_box(body, Vector3(0, 0.15 + i * 0.28, 0), Vector3(size.x + 1.8 - i * 0.5, 0.3, size.z + 1.8 - i * 0.5))
			_box(body, Vector3(0, 2.3, 0), Vector3(size.x + 0.4, 3.0, size.z + 0.8))
			_gable(body, Vector3(size.x, 1.2 if n % 2 else 2.3, size.z), 3.8)
			if n % 2:
				_box(body, Vector3(0, 5.4, 0), Vector3(size.x * 0.6, 1.6, size.z * 0.55))
				_gable(body, Vector3(size.x * 0.62, 1.7, size.z * 0.55), 6.2)
		"warehouse":
			var size := Vector3(rng.randf_range(5.5, 8.0), rng.randf_range(3.2, 4.4), 5.0)
			_box(body, Vector3(0, -2.2, 0.5), Vector3(size.x + 1.0, 4.8, size.z + 2.0))
			_box(body, Vector3(0, 0.2 + size.y * 0.5, 0), size)
			_gable(body, Vector3(size.x, 1.9, size.z), 0.2 + size.y)
		"tree":
			var h := rng.randf_range(9.0, 14.0) if n < 5 else rng.randf_range(6.5, 9.5)
			_tube(body, Vector3(0, -0.5, 0), h * 0.036, h * 0.6)
		"palm":
			_tube(body, Vector3.ZERO, 0.2, 3.6)
		"torii":
			for s: float in [-1.0, 1.0]:
				_tube(body, Vector3(s * 1.6, 0, 0), 0.22, 3.7)
			_box(body, Vector3(0, 3.75, 0), Vector3(4.8, 0.4, 0.4))
		"gate":
			for s: float in [-1.0, 1.0]:
				_tube(body, Vector3(0, 0, s * 5.2), 0.36, 6.4)
		"lantern":
			_tube(body, Vector3.ZERO, 0.36, 2.0)
		"harbor_lamp", "sun_banner", "ropes":
			_tube(body, Vector3.ZERO, 0.16, 1.2)
		"well":
			_tube(body, Vector3.ZERO, 1.15, 0.95)
		"cart":
			_box(body, Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 1.4))
		"crates":
			_box(body, Vector3(0, 0.45, 0), Vector3(1.7, 0.9, 1.0))
		"pots", "brazier":
			_tube(body, Vector3.ZERO, 0.4, 0.9)
		"fence":
			_box(body, Vector3(0, 0.5, 0), Vector3(4.3, 1.1, 0.16))
		"nets":
			_box(body, Vector3(0, 1.0, 0), Vector3(2.9, 2.0, 0.14))
		"boulder":
			for i in 1 + n % 3:
				var r := rng.randf_range(0.45, 1.1)
				var at := Vector3(rng.randf_range(-1.0, 1.0), r * 0.3, rng.randf_range(-0.6, 0.6))
				rng.randf()
				rng.randf()
				rng.randf()
				var ball := SphereShape3D.new()
				ball.radius = r * 0.92
				Solid.shape(body, ball, Transform3D(Basis.IDENTITY, at))
		"crag":
			var big := Mason.crag_size(n)
			var hull := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for k in 8:
				var a := TAU * k / 8.0
				pts.append(Vector3(cos(a) * big.x * 0.9, -1.0, sin(a) * big.z * 0.9))
				pts.append(Vector3(cos(a) * big.x * 0.62, big.y * 0.86, sin(a) * big.z * 0.62))
			hull.points = pts
			Solid.shape(body, hull)
		"column":
			_tube(body, Vector3.ZERO, 0.5, rng.randf_range(0.8, 4.5) + 0.3)
		"crystals":
			_tube(body, Vector3.ZERO, 0.3, 1.0)
		"void_arch":
			for s: float in [-1.0, 1.0]:
				_tube(body, Vector3(s * 2.0, 0, 0), 0.5, 3.4)
