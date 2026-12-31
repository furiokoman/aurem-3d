extends Level
## Stage 2, der Nebelhafen. Die Flotte liegt Bord an Bord in der Bucht: vom
## Kai über die Stege, von Deck zu Deck, durch die Takelage und mit den
## Lastkränen hinüber zur Insel mit dem Leuchtturm.


## Ein Schiff voraus, `gap_` Meter Wasser davor. Danach steht der Stift am Bug.
func aboard(gap_: float, size: Vector3, y: float, side := 0.0, how := {}) -> Vector3:
	var stern := off(gap_, side)
	stern.y = y
	var c := stern + ahead() * size.x * 0.5
	ship(c, size, 0.0, how.get("masts", [-0.3, 0.27]), how)
	mark(stern + ahead() * 2.4)
	return c


func bow(c: Vector3, size: Vector3) -> void:
	at = c + ahead() * (size.x * 0.40)
	mark()
	at = c + ahead() * (size.x * 0.47)


func lay() -> void:
	sea = 0.0
	at = Vector3(0, 7.0, 0)
	wide = 4.0
	edges("sea", "bank")
	start()
	# Vom Hang sieht man die ganze Bucht: Masten, Nebel, das Licht am Ende.
	prop("torii", off(4.0), 90.0, 3, 1.4)
	walk(14.0, 16.0, -1.2)
	paved = 0.9
	stair(-2.6, {"w": 5.0, "run": 2.0})
	walk(12.0, -16.0)
	for i in 3:
		house(off(-10.0 + i * 10.0, -9.0), off(-10.0 + i * 10.0, 0.0), i, "warehouse")
	prop("harbor_lamp", off(-6.0, 3.2), 0.0)
	prop("nets", off(-1.0, 3.4), 0.0)
	var c := arena(15.0, {"r": "sea", "l": "bank"})
	house(c + ahead(-90.0) * 20.0, c, 1, "warehouse", 1.2)
	house(c + ahead(-125.0) * 20.5, c, 2, "warehouse")
	house(c + ahead(-52.0) * 20.5, c, 4, "warehouse")
	litter(c, ["crates", "nets", "ropes", "pots"], 6, 9.0, 13.0)
	perches(c, 15.0, 2, "deck")

	# Der Steg hinaus
	edges("sea", "sea")
	paved = 0.0
	var quay := at
	for i in 3:
		slab(off(4.4 + i * 7.6, 0.0, -0.3), Vector3(7.0, 5.0, 3.6), "deck", rng.randf_range(-2.0, 2.0))
		mark(off(4.4 + i * 7.6, 0.0, -0.3))
	prop("harbor_lamp", off(8.0, 1.5, -0.3))
	at = off(23.6, 0.0, -0.3)
	var a := aboard(3.0, Vector3(30.0, 7.0, 11.0), 4.6)
	plank(a + ahead() * -18.4 + Vector3(0, -1.7, 0), a + ahead() * -13.6, 2.0)
	prop("crates", a + ahead(80.0) * 3.0, 20.0, 1)
	slab(a + ahead() * -8.6 + Vector3(0, 8.6, 0), Vector3(3.4, 0.3, 3.4), "plank")
	slab(a + ahead() * -8.6 + ahead(90.0) * 2.6 + Vector3(0, 3.0, 0), Vector3(2.4, 0.3, 2.0), "plank")
	slab(a + ahead() * -8.6 + ahead(-90.0) * 2.6 + Vector3(0, 5.8, 0), Vector3(2.4, 0.3, 2.0), "plank")
	stash(a + ahead() * -9.4 + Vector3(0, 8.6, 0))
	bow(a, Vector3(30.0, 0, 11.0))

	# Treibgut zwischen den Schiffen, dann das große Handelsschiff
	yaw -= 14.0
	for i in 3:
		var p := off(3.6 + i * 4.8, 1.6 * (1.0 if i % 2 else -1.0))
		p.y = 2.3 + 0.7 * i
		slab(p, Vector3(3.4, 1.0, 3.2), "plank", 12.0 * (i - 1))
		mark(p)
	at = off(15.4)
	var size := Vector3(46.0, 9.0, 22.0)
	var b := aboard(2.0, size, 5.6, 0.0, {"masts": [-0.34, 0.33], "color": Color(0.25, 0.19, 0.16), "sail": Color(0.46, 0.20, 0.16)})
	court(b, 9.0)
	slab(b + ahead() * -17.5 + Vector3(0, 2.6, 0), Vector3(7.0, 2.8, 13.0), "deck")
	slab(b + ahead(118.0) * 9.0 + Vector3(0, 1.6, 0), Vector3(3.0, 1.8, 2.6), "deck", 8.0, {"perch": true})
	bow(b, size)

	# Die Kräne schwenken Ladung von Bord zu Bord
	yaw += 34.0
	var far := off(26.0)
	far.y = 6.4
	place("mover", {"at": Vector3(off(4.6).x, 6.0, off(4.6).z), "to": Vector3(off(13.0).x, 7.4, off(13.0).z), "period": 7.5, "size": Vector3(4.6, 0.4, 4.6), "look": "crane"})
	mark(Vector3(off(5.0).x, 6.0, off(5.0).z))
	mark(Vector3(off(12.8).x, 7.3, off(12.8).z))
	slab(Vector3(off(18.4).x, 6.6, off(18.4).z), Vector3(4.0, 8.0, 4.0), "deck")
	mark(Vector3(off(18.4).x, 6.6, off(18.4).z))
	at = off(21.6)
	size = Vector3(42.0, 9.0, 21.0)
	b = aboard(2.2, size, 6.4, 0.0, {"masts": [-0.35, 0.32], "sail": Color(0.24, 0.30, 0.40)})
	court(b, 8.6)
	slab(b + ahead(-110.0) * 8.6 + Vector3(0, 1.7, 0), Vector3(3.0, 1.9, 2.6), "deck", 0.0, {"perch": true})
	bow(b, size)
	save("ship3")
	# Abseits: ein Wrack, das nur noch mit dem Mast aus dem Wasser schaut
	for i in 3:
		var p := off(1.0 + i * 1.0, 7.0 + i * 5.0)
		p.y = 5.0 - i * 0.9
		slab(p, Vector3(3.0, 1.2, 3.0), "plank", i * 20.0)
	stash(Vector3(off(3.0, 17.0).x, 3.2, off(3.0, 17.0).z))

	# Zur Insel: eine Hängebrücke zwischen zwei Masten, dann Felsen
	yaw -= 26.0
	var from := at
	at.y = 6.4
	plank(at, off(9.0, 0.0, 1.6), 1.6)
	at = off(9.0, 0.0, 1.6)
	slab(off(1.8), Vector3(4.4, 10.0, 4.4), "deck")
	mark(off(1.8))
	at = off(3.6)
	plank(at, off(15.0, 0.0, -1.0), 2.2, "rope")
	mark(off(7.5, 0.0, -0.5))
	at = off(15.0, 0.0, -1.0)
	var isle := at
	stamp(at + ahead() * 1.5, off(6.0), 4.0)
	at = off(2.5)
	mark()
	walk(9.0, 10.0, 0.6)
	edges("sea", "cliff")
	c = arena(15.0, {"exit": -46.0, "r": "sea", "l": "cliff"})
	litter(c, ["crates", "nets", "boulder", "ropes"], 5, 9.0, 13.0)
	perches(c, 15.0, 2, "rock")
	giant("fall", c + ahead(-75.0) * 21.0 + Vector3(0, 15.0, 0), 105.0, 1.0, {"tall": 16.0, "wide": 6.0})

	# Um die Klippe hinauf zum Leuchtturm
	gate({"look": "iron"})
	edges("cliff", "fall")
	walk(15.0, -24.0, 2.0)
	hops(3, 2.4, {"look": "rock", "up": 2.4, "deep": 9.0, "size": 3.4})
	walk(8.0, 10.0)
	paved = 0.8
	stair(4.4, {"w": 6.0})
	edges("sea", "sea")
	throne(20.0)
	for i in 5:
		prop("harbor_lamp", polar(boss.at, 17.6, yaw + 30.0 + i * 70.0), 0.0)
	giant("lighthouse", boss.at + ahead(8.0) * 40.0 + Vector3(0, -2.0, 0), 0.0, 1.25)
	giant("aqueduct", quay + ahead(-60.0) * 46.0 + Vector3(0, 6.0, 0), 20.0, 0.9, {"n": 4, "tall": 16.0})
	seabed(quay + (isle - quay).normalized() * 40.0, isle - (isle - quay).normalized() * 34.0, 22.0)
	# Schiffe, die in der Bucht vor Anker liegen
	for i in 6:
		var p := quay.lerp(isle, 0.1 + 0.16 * i) + ahead(90.0) * (44.0 + 9.0 * (i % 3)) * (1.0 if i % 2 else -1.0)
		ship(Vector3(p.x, 4.0 + i % 2, p.z), Vector3(24.0 + 4.0 * (i % 3), 7.0, 9.0), rng.randf_range(-40.0, 40.0))
	from = from
