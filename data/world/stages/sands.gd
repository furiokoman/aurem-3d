extends Level
## Stage 8, das Sandmeer. Offene Dünen, darunter wühlt etwas Großes: nur auf
## Fels und Mauerwerk ist man sicher. Zwischen den Ruinen wecken Sonnensteine
## die Tore einer Stadt, die der Sand halb verschluckt hat.


## Offenes Land mit Trittsteinen aus Fels, unter dem der Wurm gräbt.
func dunes(d: float, bend: float, up := 0.0) -> void:
	var a := at
	var was := wide
	wide = 9.0
	edges("meadow", "meadow")
	var n := int(d / 12.0)
	for i in n:
		walk(d / n, bend / n, up / n)
		slab(off(-3.0, rng.randf_range(-4.0, 4.0), 0.7), Vector3(rng.randf_range(3.4, 5.4), 1.8, rng.randf_range(3.0, 4.4)), "ledge", rng.randf() * 50.0)
		if i % 2 == 0:
			post(off(-7.0, 7.4 * (1.0 if i % 4 else -1.0), rng.randf_range(2.0, 5.0)), 0.8, 7.0, "column")
	place("worm", {"at": a.lerp(at, 0.5), "r": a.distance_to(at) * 0.5 + 5.0, "after": arenas.size() + 1})
	wide = was


func ruin(r: float, exit: float, how := {}) -> Vector3:
	paved = 0.7
	var c := arena(r, {"exit": exit}.merged(how))
	paved = 0.0
	for i in 6:
		var a := yaw - exit + 45.0 + i * 54.0
		if absf(wrapf(a - yaw, -180.0, 180.0)) < 26.0:
			continue
		var p := polar(c, r - 0.4, a)
		var q := polar(c, r - 0.4, a + 24.0)
		if i % 3 != 1:
			wall(p, q, 2.2 + 1.8 * (i % 2), "stone", 0.9)
		else:
			post(p.lerp(q, 0.5) + Vector3(0, 4.6, 0), 0.7, 5.4, "column")
	return c


func lay() -> void:
	at = Vector3(0, 14, 0)
	wide = 4.4
	edges("meadow", "meadow")
	start()
	giant("bones", off(52.0, 40.0, -10.0), -20.0, 1.5)
	giant("city", off(250.0, -70.0, -16.0), 0.0, 1.6, {"n": 30, "tall": 30.0})
	for s: float in [-1.0, 1.0]:
		post(off(6.0, s * 4.4, 6.5), 0.8, 7.5, "column")
	walk(16.0, 10.0, -2.0)
	dunes(38.0, 24.0, -5.0)
	var c := ruin(14.0, -50.0)
	litter(c, ["pots", "crates"], 4, 6.0, 10.0)

	# Der erste Sonnenstein: auf dem Dach eines versunkenen Hauses
	walk(12.0, -10.0)
	save("fork")
	prop("clay_house", off(4.0, 11.0, -1.6), 10.0, 0, 1.2)
	slab(off(-2.0, 7.0, 1.2), Vector3(3.0, 3.0, 3.0), "clay")
	slab(off(1.6, 9.2, 3.0), Vector3(3.4, 5.0, 3.4), "clay")
	slab(off(6.6, 10.6, 4.9), Vector3(6.0, 7.0, 6.0), "clay")
	thing("lamp", off(6.6, 10.6, 4.9), {"look": "sun1"})
	thing("lamp", off(4.0, -7.6, 0.0), {"look": "sun1"})
	wall(off(1.0, -9.4), off(8.0, -9.4), 3.0, "stone", 0.9)
	stamp(off(4.0, -6.0), off(5.0, -6.0), 3.6)
	walk(12.0)
	edges("wall", "wall")
	place("gate", {"w": wide * 2.0 + 2.0, "h": 5.4, "lock": "lamps_sun1", "look": "stone"})
	walk(8.0)
	# Die Halle unter dem Sand
	tunnel(26.0, 30.0, -4.0, {"look": "stone", "w": 4.2, "h": 5.6})
	c = arena(13.5, {"exit": -36.0, "pave": 0.9})
	for i in 5:
		post(polar(c, 8.6, yaw + 20.0 + i * 72.0, 6.4), 0.8, 7.4, "column")
	perches(c, 13.5, 2, "stone")
	stair(6.0, {"w": 6.0})
	edges("meadow", "meadow")
	dunes(36.0, -30.0, 0.0)
	c = ruin(14.5, 58.0)
	perches(c, 14.5, 2, "clay")

	# Die Karawanserei auf dem Tafelberg
	edges("cliff", "fall")
	walk(8.0, 0.0, 1.0)
	climb(7.0, {"look": "ledge", "rise": 2.4})
	walk(9.0, 12.0)
	c = arena(14.5, {"exit": -64.0, "r": "cliff", "l": "fall", "pave": 0.5})
	for i in 3:
		house(polar(c, 18.5, yaw + 90.0 + i * 36.0), c, i + 1, "clay_house", 1.1)
	litter(c, ["cart", "crates", "sun_banner", "pots"], 5, 7.0, 11.0)
	bridge(20.0, {"look": "stone", "up": -1.6, "wide": 3.4, "deep": 22.0, "holes": [[0.42, 0.62]]})
	edges("fall", "bank")
	walk(9.0, -18.0, -1.4)
	c = arena(13.5, {"exit": 40.0, "r": "fall", "l": "bank"})
	litter(c, ["boulder", "sun_banner", "pots"], 5, 7.0, 11.0)

	# Der große Wurm gräbt vor den Toren
	walk(8.0, 0.0, -1.4)
	dunes(48.0, 34.0, -3.0)
	for i in 2:
		var p := off(-18.0 - i * 16.0, 14.0 * (1.0 if i else -1.0))
		slab(p + Vector3(0, 1.6, 0), Vector3(6.0, 5.0, 6.0), "clay")
		slab(p + ahead() * 5.6 + Vector3(0, 0.6, 0), Vector3(3.0, 3.0, 3.0), "clay")
		thing("lamp", p + Vector3(0, 1.6, 0), {"look": "sun2"})
		stamp(p, p, 5.0)
	c = ruin(14.5, -30.0)
	stash(polar(c, 11.5, yaw + 150.0))
	edges("wall", "wall")
	place("gate", {"w": wide * 2.0 + 2.0, "h": 6.0, "lock": "lamps_sun2", "look": "stone"})
	paved = 0.9
	walk(14.0, 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		giant("statue", off(4.0, s * 15.0, -2.0), -90.0 * s, 0.62, {"tint": Color(1.0, 0.84, 0.62)})
	c = arena(14.0, {"exit": 20.0})
	perches(c, 14.0, 3, "stone")
	gate({"look": "stone", "h": 6.0})
	stair(5.0, {"w": 8.0})
	edges("fall", "fall")
	throne(20.0, {"pave": 1.0})
	for i in 8:
		post(polar(boss.at, 18.4, yaw + 24.0 + i * 44.0, 5.0), 0.8, 6.0, "column")
	giant("ring", boss.at + ahead() * 50.0 + Vector3(0, 18.0, 0), 180.0, 1.0, {"wide": 24.0, "tint": Color(1.0, 0.84, 0.62)})
	giant("sword", boss.at + ahead(50.0) * 40.0 + Vector3(0, -12.0, 0), 20.0, 1.1, {"lean": -0.24})
