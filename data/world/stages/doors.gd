extends Level
## Stage 4, der Waldtempel. In der Mitte steht der älteste Baum, um ihn drei
## Siegel. Wasser, Krone und Höhle: drei Wege, jede Reihenfolge gilt. Erst
## wenn alle drei gebrochen sind, geht das Tor auf.


func trees(d: float) -> void:
	for i in int(d / 7.0):
		for s: float in [-1.0, 1.0]:
			prop("tree", off(i * 7.0 + rng.randf() * 4.0, s * (wide + 2.6 + rng.randf() * 3.0)), rng.randf() * 360.0, rng.randi() % 5, 1.4)


func lay() -> void:
	free_order = true
	free_count = 3
	must = true
	wide = 3.6
	edges("bank", "bank")
	start()
	trees(26.0)
	prop("lantern", off(4.0, 2.8))
	walk(16.0, 18.0, 0.8)
	hops(2, 2.4, {"look": "stump", "deep": 5.0, "size": 3.0, "water": 3.4})
	walk(12.0, -18.0, 0.6)
	prop("torii", off(-1.0), 90.0, 5, 1.6)

	# Die Mitte: ein Platz unter dem Baum
	paved = 0.7
	var hub := at + ahead() * 20.0
	stamp(hub, hub, 24.0, "bank", "bank", 0.7)
	stamp(at, hub, 5.0)
	giant("tree", hub + ahead() * 2.0 + Vector3(0, -0.6, 0), 0.0, 0.85)
	post(hub + ahead() * 2.0 + Vector3(0, 16.0, 0), 5.0, 18.0, "rock")
	for i in 8:
		prop("lantern", polar(hub, 13.5, yaw + 22.5 + i * 45.0), i * 45.0)
	for p: float in [-90.0, 90.0]:
		mark(polar(hub, 14.0, yaw + 180.0 + p * 0.5))
		if p < 0.0:
			save("left0")
			back("left0")
		tip = nodes.size() - 2 if p < 0.0 else tip
	var way := yaw
	var ring := {}
	tip = nodes.size() - 3
	for q: float in [180.0, 120.0, 90.0, 30.0, 0.0, -30.0, -90.0, -120.0]:
		at = polar(hub, 16.0, way + q)
		mark()
		ring[q] = tip
	links.append([tip, ring[180.0]])

	# Das Siegel des Wassers (rechts): Felsen im Teich, der Fall dahinter
	yaw = way + 90.0
	tip = ring[90.0]
	at = hub + ahead() * 22.0
	mark()
	paved = 0.0
	edges("bank", "cliff")
	walk(9.0, 0.0, -1.2)
	gap(24.0, 5.0, 20.0, 1.6)
	for i in 4:
		var p := off(3.6 + i * 5.4, 2.2 * (1.0 if i % 2 else -1.0), 0.2 * i)
		post(p, 1.6, 6.0, "rock")
		mark(p)
	giant("fall", off(12.0, -17.0, 11.0), 90.0, 1.0, {"tall": 14.0, "wide": 8.0})
	at = off(24.6, 0.0, 0.8)
	stamp(at, off(3.0), 3.6)
	mark(off(1.5))
	at = off(2.5)
	var c := arena(14.0)
	litter(c, ["boulder", "fern", "lantern"], 6, 8.0, 12.0)
	perches(c, 14.0, 2, "rock")
	place("portal", {"at": c + ahead() * 11.5, "yaw": rad(), "to": polar(hub, 18.0, way + 110.0), "after": arenas.size()})

	# Das Siegel der Krone (geradeaus links): über Stümpfe in die Wipfel
	yaw = way - 90.0
	tip = ring[-90.0]
	at = hub + ahead() * 22.0
	mark()
	edges("bank", "bank")
	walk(6.0)
	var y0 := at
	for i in 6:
		var p := off(2.5 + i * 5.0, 2.0 * sin(i * 1.9), 1.9 * (i + 1.0))
		post(p, 1.55, 3.0 + 1.9 * (i + 1.0), "stump")
		mark(p)
	gap(32.0, 3.0, 9.0)
	at = off(40.0, 0.0, 11.0)
	disc(at, 11.5, 13.0, "trunk")
	disc(at + Vector3(0, 0.3, 0), 12.6, 0.9, "disc")
	at.y += 0.3
	stamps.append([Vector3(at.x, y0.y - 2.0, at.z), Vector3(at.x, y0.y - 2.0, at.z), 14.0, EDGES.bank, EDGES.bank, 0.0])
	mark(off(-9.6))
	c = at
	court(c, 11.0)
	perches(c, 13.0, 2, "deck", 2.0)
	for i in 6:
		giant("tree", polar(c, 34.0 + 6.0 * (i % 2), yaw - 110.0 + i * 44.0, -14.0), i * 60.0, 0.5)
	slab(polar(c, 14.8, yaw + 60.0, 2.2), Vector3(3.2, 0.4, 3.2), "plank")
	slab(polar(c, 18.6, yaw + 75.0, 4.2), Vector3(3.2, 0.4, 3.2), "plank")
	stash(polar(c, 18.6, yaw + 75.0, 4.2))
	place("portal", {"at": c + ahead() * 9.0, "yaw": rad(), "to": polar(hub, 18.0, way - 110.0), "after": arenas.size()})

	# Das Siegel der Höhle: unter dem Berg hindurch
	yaw = way + 30.0
	tip = ring[30.0]
	at = hub + ahead() * 22.0
	mark()
	walk(9.0, 12.0, -0.6)
	tunnel(26.0, -34.0, -3.0, {"look": "cave", "w": 4.0})
	place("dark", {"at": off(-10.0), "r": 24.0, "deep": 0.75})
	edges("wall", "wall")
	c = arena(13.0)
	for i in 5:
		prop("crystals", polar(c, 11.0, yaw + 40.0 + i * 70.0), 0.0, i, 1.6)
	for i in 3:
		post(polar(c, 7.0, yaw + 60.0 + i * 120.0, 7.0), 1.1, 8.0, "rock")
	place("portal", {"at": c + ahead() * 11.0, "yaw": rad(), "to": polar(hub, 18.0, way + 48.0), "after": arenas.size()})

	# Das große Tor
	yaw = way - 26.0
	tip = ring[-30.0]
	at = hub + ahead() * 22.0
	mark()
	paved = 1.0
	edges("bank", "bank")
	place("gate", {"w": 9.0, "h": 6.4, "all": [0, 3], "look": "stone"})
	walk(6.0)
	stair(5.0, {"w": 7.0})
	walk(10.0, -14.0, 0.4)
	edges("fall", "cliff")
	c = arena(14.5, {"exit": -34.0, "r": "fall", "l": "cliff"})
	litter(c, ["lantern", "torii", "boulder"], 5, 9.0, 12.5)
	gate({"look": "wood"})
	bridge(24.0, {"look": "rope", "deep": 26.0, "up": 1.4, "wide": 2.4})
	walk(7.0, -10.0, 0.6)
	c = arena(14.5, {"exit": 24.0, "r": "fall", "l": "cliff"})
	perches(c, 14.5, 3, "stone")
	giant("fall", c + ahead(-85.0) * 21.0 + Vector3(0, 20.0, 0), 95.0, 1.0, {"tall": 21.0, "wide": 7.0})
	gate({"look": "stone", "h": 5.6})
	stair(5.6, {"w": 7.0})
	edges("fall", "cliff")
	throne(20.0, {"pave": 1.0})
	for i in 6:
		prop("lantern", polar(boss.at, 17.6, yaw + 30.0 + i * 60.0), i * 60.0, 2, 1.4)
	giant("pagoda", boss.at + ahead(-8.0) * 42.0 + Vector3(0, 4.0, 0), 0.0, 1.15)
	giant("statue", boss.at + ahead(-68.0) * 32.0 + Vector3(0, 0.0, 0), 130.0, 0.9)
