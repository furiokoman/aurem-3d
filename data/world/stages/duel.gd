extends Level
## Die neun Duell-Arenen (data/versus_maps.gd). Alle liegen um den Ursprung
## und sind punktsymmetrisch: was bei p steht, steht gedreht auch bei -p. So hat
## keine Seite den besseren Platz.

var map := ""
## Halbmesser des Kampfplatzes (m), so hoch darf man fliegen (m).
var field := 17.0
var ceiling := 14.0
var spawns: Array = []        # erst die eine Seite, dann die andere
var fires: Array = []
var extras: Array = []


## Beide Hälften: f(p, gedreht) für p und sein Gegenstück.
func both(p: Vector3, f: Callable) -> void:
	yaw = 0.0
	f.call(p)
	if Vector2(p.x, p.z).length() > 0.1:
		yaw = 180.0
		f.call(Vector3(-p.x, p.y, -p.z))
		yaw = 0.0


## Dreht einen Punkt mit der Seite, auf der gerade gebaut wird.
func turned(p: Vector3) -> Vector3:
	return p if yaw == 0.0 else Vector3(-p.x, p.y, -p.z)


func plat(p: Vector3, size: Vector3, look := "stone", angle := 0.0, how := {}) -> void:
	both(p, func(q: Vector3) -> void: slab(q, size, look, angle, how))


func put(kind: String, p: Vector3, angle := 0.0, n := 0, k := 1.0) -> void:
	both(p, func(q: Vector3) -> void: prop(kind, q, angle, n, k))


func pad(p: Vector3, r: float, pave := -1.0) -> void:
	both(p, func(q: Vector3) -> void: stamp(q, q, r, "", "", pave))


func road(a: Vector3, b: Vector3, w: float, pave := -1.0) -> void:
	both(a, func(_q: Vector3) -> void: stamp(turned(a), turned(b), w, "", "", pave))
	mark(a)


func steps(a: Vector3, b: Vector3, w: float, look := "stone") -> void:
	both(a, func(_q: Vector3) -> void: works.append({"k": "ramp", "a": turned(a), "b": turned(b), "w": w, "look": look}))


func object(kind: String, p: Vector3, look := "") -> void:
	both(p, func(q: Vector3) -> void: thing(kind, q, {"look": look}))


func homes(list: Array) -> void:
	for p: Vector3 in list:
		spawns.append(p)
	for p: Vector3 in list:
		spawns.append(Vector3(-p.x, p.y, -p.z))


## In der Mitte, je Seite nah, je Seite fern.
func beacons(mid: Vector3, near: Vector3, far: Vector3) -> void:
	fires = [far, near, mid, Vector3(-near.x, near.y, -near.z), Vector3(-far.x, far.y, -far.z)]


func lay() -> void:
	call("_" + map)
	tip = -1
	for p: Vector3 in spawns:
		tip = -1
		mark(p)


# -- klein ----------------------------------------------------------------------

func _square() -> void:
	region = 0
	mood = "spring"
	edges("bank", "bank")
	pad(Vector3.ZERO, 17.0, 0.8)
	for i in 5:
		var a := deg_to_rad(-60.0 + i * 36.0)
		both(Vector3(cos(a), 0, sin(a)) * 22.0, func(q: Vector3) -> void: house(q, Vector3.ZERO, i + 1))
	for p: Array in [[Vector3(-7.5, 2.4, -6), "roof", {}], [Vector3(-9.6, 4.7, -1.0), "plank", {"crumble": true}]]:
		plat(p[0], Vector3(5.4, 0.5, 4.4), p[1], 0.0, p[2])
	for p: Vector3 in [Vector3(-9.8, 2.0, -7.9), Vector3(-5.2, 2.0, -7.9), Vector3(-9.8, 2.0, -4.1), Vector3(-5.2, 2.0, -4.1)]:
		both(p, func(q: Vector3) -> void: post(q, 0.16, 2.0, "pillar"))
	plat(Vector3(0, 2.2, 7.5), Vector3(4.4, 0.4, 3.0), "plank", 0.0, {"crumble": true})
	put("well", Vector3(4.5, 0, -10.5))
	put("cart", Vector3(11.0, 0, -8.0), 40.0)
	thing("bell", Vector3.ZERO)
	homes([Vector3(-13, 0, 2), Vector3(-9, 0, 9)])


func _storm() -> void:
	field = 21.0
	region = 1
	edges("sea", "sea")
	sea = -3.2
	stamp(Vector3(0, -12, 0), Vector3(0.1, -12, 0), 20.0)
	ship(Vector3.ZERO, Vector3(44, 7, 17), 0.0, [-0.33, 0.33], {"rail": false})
	plat(Vector3(-17.5, 2.2, 0), Vector3(7, 2.3, 11), "deck")
	plat(Vector3(-7.0, 2.3, 5.4), Vector3(4.5, 0.4, 3.4), "deck")
	slab(Vector3(0, 4.3, 0), Vector3(5, 0.4, 5), "plank")
	for e: Vector2 in [Vector2(-1.9, -1.9), Vector2(1.9, -1.9), Vector2(1.9, 1.9), Vector2(-1.9, 1.9)]:
		post(Vector3(e.x, 4.0, e.y), 0.15, 4.0, "pillar")
	put("crates", Vector3(-11, 0, -6.0), 10.0, 2)
	put("crates", Vector3(6.0, 0, 6.4), 80.0, 4)
	extras.append({"kind": "breakers", "top": 1.6, "every": 13.0})
	homes([Vector3(-13, 0, -2.5), Vector3(-6, 0, -5)])


func _throne() -> void:
	field = 20.0
	ceiling = 17.0
	region = 2
	edges("cliff", "cliff")
	pad(Vector3.ZERO, 20.0, 1.0)
	for k: Array in [[13.0, 1.9], [9.4, 3.8], [6.0, 5.7]]:
		works.append({"k": "post", "at": Vector3(0, k[1], 0), "r": k[0], "h": k[1] + 0.6, "look": "pillar", "yaw": 0.0, "n": works.size()})
	steps(Vector3(-16.4, 0, 0), Vector3(-12.6, 1.9, 0), 4.4)
	steps(Vector3(0, 1.9, -12.4), Vector3(0, 3.8, -9.0), 3.2)
	steps(Vector3(-9.0, 3.8, 0), Vector3(-5.6, 5.7, 0), 2.6)
	plat(Vector3(-11, 4.4, 11), Vector3(4, 5.0, 4))
	plat(Vector3(12.0, 2.3, 9.0), Vector3(3.4, 2.9, 3.4))
	put("sun_banner", Vector3(-16, 0, 7))
	put("brazier", Vector3(-15, 0, -4))
	extras.append({"kind": "throne", "at": Vector3(0, 5.7, 0), "r": 3.4})
	homes([Vector3(-17, 0, 3), Vector3(-12, 0, -11)])


# -- mittel -----------------------------------------------------------------------

func _mirrors() -> void:
	field = 36.0
	ceiling = 20.0
	region = 2
	edges("wall", "wall")
	pad(Vector3.ZERO, 36.0, 1.0)
	# Ein Saal aus Säulen, in der Mitte eine Bühne, an den Seiten Galerien.
	works.append({"k": "post", "at": Vector3(0, 2.2, 0), "r": 8.0, "h": 2.8, "look": "pillar", "yaw": 0.0, "n": 0})
	steps(Vector3(-12.0, 0, 0), Vector3(-7.6, 2.2, 0), 4.0)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		post(Vector3(cos(a) * 15.0, 7.0, sin(a) * 15.0), 0.9, 7.6, "pillar")
	for i in 5:
		var a := deg_to_rad(-72.0 + 36.0 * i)
		plat(Vector3(cos(a), 0, sin(a)) * 26.0 + Vector3(0, 2.6 if i % 2 == 0 else 5.0, 0), Vector3(6.4, 3.2 if i % 2 == 0 else 5.6, 6.0), "gold", rad_to_deg(a))
	for i in 3:
		var a := deg_to_rad(-60.0 + 60.0 * i)
		both(Vector3(cos(a), 0, sin(a)) * 20.0, func(q: Vector3) -> void: thing("mirror", q))
	thing("mirror", Vector3(0, 2.2, 0))
	homes([Vector3(-31, 0, 0), Vector3(-26, 0, -17), Vector3(-26, 0, 17), Vector3(-14, 0, 22)])
	beacons(Vector3(3.5, 2.2, 0), Vector3(-9, 0, 18), Vector3(-26, 2.6, 0))


func _doors() -> void:
	field = 32.0
	ceiling = 22.0
	region = 3
	edges("bank", "bank")
	pad(Vector3.ZERO, 32.0, 0.9)
	# Drei Stockwerke um einen offenen Hof.
	for s: float in [-1.0, 1.0]:
		both(Vector3(-20, 0, s * 13.0), func(q: Vector3) -> void:
			slab(q + Vector3(0, 2.8, 0), Vector3(13, 0.5, 10), "floor")
			slab(q + Vector3(0, 6.2, 0), Vector3(10, 0.5, 8), "floor")
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				post(q + Vector3(e.x * 5.6, 2.4, e.y * 4.2), 0.3, 2.6, "pillar")
				post(q + Vector3(e.x * 4.2, 5.8, e.y * 3.2), 0.26, 3.0, "pillar"))
	steps(Vector3(-20, 0, -3.0), Vector3(-20, 2.8, -8.2), 3.0, "wood")
	steps(Vector3(-20, 0, 3.0), Vector3(-20, 2.8, 8.2), 3.0, "wood")
	slab(Vector3(0, 3.4, 0), Vector3(9, 4.0, 9), "stone")
	plat(Vector3(-8.0, 1.8, 0), Vector3(4, 2.4, 5))
	plat(Vector3(-11, 5.0, 0), Vector3(3.4, 0.5, 14), "plank")
	extras.append({"kind": "doors", "every": 60.0, "at": [Vector3(-29, 0, 0), Vector3(-20, 2.8, 14), Vector3(-20, 6.2, -14),
		Vector3(20, 6.2, 14), Vector3(20, 2.8, -14), Vector3(29, 0, 0), Vector3(0, 0, 22), Vector3(0, 3.4, 0)]})
	object("fruit", Vector3(-13, 0, 20), "fruit")
	object("fruit", Vector3(-4, 0, -14), "fruit")
	homes([Vector3(-26, 0, 4), Vector3(-12, 0, 24), Vector3(-12, 0, -24), Vector3(-11, 0, 9)])
	beacons(Vector3(2.4, 3.4, 2.4), Vector3(-14, 0, 2), Vector3(-22, 2.8, -13))


func _fleet() -> void:
	field = 46.0
	ceiling = 20.0
	region = 1
	edges("sea", "sea")
	sea = -3.0
	stamp(Vector3(-14, -14, 0), Vector3(14, -14, 0), 40.0)
	# Drei Schiffe; die Arena lässt eines nach dem anderen sinken.
	for i in 3:
		extras.append({"kind": "ship", "no": i, "at": Vector3((i - 1) * 25.0, 0, 0), "size": Vector3(58, 6, 17)})
	for z: float in [-15.0, 0.0, 15.0]:
		plat(Vector3(-12.5, 0.5, z), Vector3(3.6, 0.5, 3.6), "plank")
	homes([Vector3(-26, 0, -14), Vector3(-26, 0, 12), Vector3(-21, 0, -3), Vector3(-3, 0, 17)])
	beacons(Vector3.ZERO, Vector3(-12.5, 0.5, 0), Vector3(-25, 0, 18))


# -- groß ------------------------------------------------------------------------

func _bells() -> void:
	field = 60.0
	ceiling = 24.0
	region = 0
	mood = "spring"
	edges("bank", "cliff")
	pad(Vector3.ZERO, 17.0, 1.0)
	for i in 6:
		var a := TAU * i / 6.0
		stamp(Vector3(cos(a), 0, sin(a)) * 14.0, Vector3(cos(a), 0, sin(a)) * 56.0, 4.6, "", "", 0.9)
	for i in 12:
		var a := TAU * i / 12.0
		var c := TAU * (i + 1) / 12.0
		stamp(Vector3(cos(a), 0, sin(a)) * 38.0, Vector3(cos(c), 0, sin(c)) * 38.0, 4.4, "", "", 0.9)
		stamp(Vector3(cos(a), 0, sin(a)) * 55.0, Vector3(cos(c), 0, sin(c)) * 55.0, 5.0, "", "", 0.6)
		stamp(Vector3(cos(a), 0, sin(a)) * 27.0, Vector3(cos(c), 0, sin(c)) * 27.0, 8.0, "", "", 0.5)
		stamp(Vector3(cos(a), 0, sin(a)) * 47.0, Vector3(cos(c), 0, sin(c)) * 47.0, 5.0, "", "", 0.5)
	# Häuserblöcke mit flachen Dächern, zum Teil morsch.
	for ring: Array in [[27.0, 6, 30.0, 6.4], [46.5, 12, 15.0, 6.8]]:
		for i in int(ring[1]) / 2:
			var a := deg_to_rad(float(ring[2]) + 360.0 * i / float(ring[1]))
			var o := Vector3(cos(a), 0, sin(a)) * float(ring[0])
			var h := 2.9 + 0.5 * (i % 2)
			plat(o + Vector3(0, h, 0), Vector3(float(ring[3]), h + 0.4, 9.0), "roof", rad_to_deg(a))
			plat(o + Vector3(0, h + 2.9, 0), Vector3(4.6, 2.9, 5.0), "roof", rad_to_deg(a))
			if i % 2 == 0:
				var c := a + deg_to_rad(180.0 / float(ring[1]))
				plat(Vector3(cos(c), 0, sin(c)) * float(ring[0]) + Vector3(0, h + 0.2, 0), Vector3(2.0, 0.3, 7.4 if ring[0] > 40.0 else 12.0), "plank", rad_to_deg(c), {"crumble": true})
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		prop("lantern", Vector3(cos(a), 0, sin(a)) * 15.6)
	works.append({"k": "post", "at": Vector3(0, 1.4, 0), "r": 4.0, "h": 2.0, "look": "pillar", "yaw": 0.0, "n": 1})
	thing("bell", Vector3(0, 1.4, 0))
	object("bell", Vector3(-38, 0, 0))
	object("fruit", Vector3(-9, 0, 10), "pot")
	object("fruit", Vector3(-30, 0, 24), "pot")
	object("fruit", Vector3(-55, 0, 6), "pot")
	homes([Vector3(-55, 0, 0), Vector3(-46, 0, 30), Vector3(-46, 0, -30), Vector3(-33, 0, -18), Vector3(-19, 0, 33), Vector3(-12, 0, 0)])
	beacons(Vector3(8, 0, 0), Vector3(-19, 0, -33), Vector3(-38, 0, 5))


func _tree() -> void:
	field = 56.0
	ceiling = 34.0
	region = 3
	edges("bank", "bank")
	pad(Vector3.ZERO, 30.0, 0.1)
	road(Vector3(-28, 0, 0), Vector3(-52, 0, 0), 9.0)
	road(Vector3(-20, 0, 20), Vector3(-34, 1.5, 38), 9.0)
	road(Vector3(20, 0, 20), Vector3(34, 1.5, 38), 9.0)
	road(Vector3(-52, 0, 0), Vector3(-34, 1.5, 38), 5.5)
	road(Vector3(-52, 0, 0), Vector3(-34, 1.5, -38), 5.5)
	road(Vector3(-34, 1.5, 38), Vector3(34, 1.5, 38), 5.5)
	# Der Riesenbaum: Pilzstufen um den Stamm, in der Krone ein Ring aus Ästen.
	works.append({"k": "post", "at": Vector3(0, 26, 0), "r": 4.6, "h": 27.0, "look": "trunk", "yaw": 0.0, "n": 0})
	for i in 12:
		var a := TAU * i / 8.0
		both(Vector3(cos(a) * 7.6, 2.0 + i * 1.15, sin(a) * 7.6), func(q: Vector3) -> void: post(q, 1.9, 0.7, "stump"))
	for i in 8:
		var a := TAU * i / 8.0
		slab(Vector3(cos(a) * 12.0, 16.0 + (i % 2) * 0.8, sin(a) * 12.0), Vector3(9.0, 0.7, 5.6), "plank", rad_to_deg(a) + 90.0)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		slab(Vector3(cos(a) * 21.0, 18.6, sin(a) * 21.0), Vector3(6.0, 0.7, 6.0), "plank", rad_to_deg(a))
	for p: Vector3 in [Vector3(-16, 0, -9), Vector3(-34, 0, 3), Vector3(-22, 0.4, 24)]:
		both(p, func(q: Vector3) -> void: extras.append({"kind": "mushroom", "at": q, "up": 1420.0}))
	object("fruit", Vector3(-14, 0, 14), "fruit")
	object("fruit", Vector3(-44, 0, -4), "fruit")
	object("log", Vector3(-6, 0, 22))
	homes([Vector3(-50, 0, 2), Vector3(-33, 1.5, 37), Vector3(-33, 1.5, -37), Vector3(-25, 0, -4), Vector3(-10, 0, 26), Vector3(-40, 0, 1)])
	beacons(Vector3(0, 16, 12), Vector3(-20, 0, 3), Vector3(-36, 1.5, 34))


func _sky() -> void:
	field = 60.0
	ceiling = 26.0
	region = 4
	floating = true
	edges("fall", "fall")
	stamp(Vector3.ZERO, Vector3(0.1, 0, 0), 11.0)
	pad(Vector3(-48, 0, 0), 9.0)
	pad(Vector3(-30, -1.2, 26), 9.5)
	pad(Vector3(-28, 0.8, -25), 9.0)
	pad(Vector3(0, 0.8, 38), 8.0)
	for a: Array in [[Vector3(-11, 0, 0), Vector3(-39, 0, 0), 4], [Vector3(-42, 0, 7), Vector3(-36, -1.2, 19), 1], [Vector3(-43, 0, -7), Vector3(-35, 0.8, -19), 1],
			[Vector3(-8, 0, 8), Vector3(-23, -1.2, 20), 2], [Vector3(-21, -1.2, 30), Vector3(-8, 0.8, 36), 1], [Vector3(-7, 0, -8), Vector3(-21, 0.8, -20), 2]]:
		for i in int(a[2]):
			var p: Vector3 = (a[0] as Vector3).lerp(a[1], (i + 1.0) / (int(a[2]) + 1.0)) + Vector3(0, 0.6 * (i % 2), 0)
			both(p, func(q: Vector3) -> void: post(q, 1.7, 3.0, "island"))
	for p: Vector3 in [Vector3(-14, 3.4, 13), Vector3(-19, 5.4, -4), Vector3(-9, 7.4, -13)]:
		both(p, func(q: Vector3) -> void: post(q, 2.6, 4.0, "island"))
	post(Vector3(0, 9.6, 0), 4.2, 6.0, "island")
	for p: Vector3 in [Vector3(-20, -4, 9), Vector3(-15, -4, -22)]:
		both(p, func(q: Vector3) -> void: place("wind", {"at": q, "r": 2.6, "h": 14.0}))
	object("crystal", Vector3(-30, -1.2, 28))
	object("crystal", Vector3(-26, 0.8, -27))
	object("fruit", Vector3(-6, 0, -4), "shard")
	extras.append({"kind": "rifts"})
	homes([Vector3(-51, 0, 0), Vector3(-45, 0, -4), Vector3(-32, -1.2, 24), Vector3(-30, 0.8, -23), Vector3(-2, 0.8, 38), Vector3(-7, 0, 3)])
	beacons(Vector3(4, 0, 4), Vector3(-29, 0.8, -28), Vector3(-34, -1.2, 28))
