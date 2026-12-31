extends Level
## Stage 12, der Schacht der Tiefe. Eine Grube wie ein umgedrehter Berg. In
## der Mitte fährt der Aufzug, an jedem Halt warten Gerüste und Stollen; ganz
## unten leuchtet, was die Bergleute geweckt haben.

const DEEP := 22.0


func lay() -> void:
	at = Vector3(0, 80, 0)
	wide = 4.2
	edges("bank", "bank")
	start()
	prop("warehouse", off(8.0, -10.5), 0.0, 1)
	prop("cart", off(6.0, 3.0), 20.0)
	walk(16.0, 0.0, -0.6)
	var c := arena(14.0, {"exit": 0.0})
	litter(c, ["crates", "cart", "ropes", "pots"], 6, 7.0, 11.0)
	for s: float in [-1.0, 1.0]:
		house(polar(c, 19.0, yaw + 95.0 * s), c, 2, "warehouse", 1.1)
	walk(6.0)
	# Der Rand des Schachts
	paved = 0.7
	c = arena(14.0, {"exit": 0.0})
	perches(c, 14.0, 2, "deck")
	save("rim")
	var y := at.y
	var mid := off(36.0)
	gaps.append([mid - ahead() * 0.5, mid + ahead() * 0.5, 36.0, y - 3.0 * DEEP - 1.5, NAN])
	giant("fall", polar(mid, 34.0, yaw + 125.0, -4.0), 125.0 + 180.0, 1.0, {"tall": 62.0, "wide": 7.0})
	giant("fall", polar(mid, 34.0, yaw - 60.0, -10.0), -60.0 + 180.0, 1.0, {"tall": 56.0, "wide": 4.0})
	giant("aqueduct", polar(mid, 40.0, yaw + 90.0, 0.0), 0.0, 1.0, {"n": 6, "tall": 18.0, "broken": 3})

	# Ein Ausleger zum Aufzug
	plank(at, off(26.4 - 5.6), 3.4, "wood")
	mark(off(10.0))
	at = off(26.4)
	var stops := []
	var needs := []
	for i in 4:
		stops.append(Vector3(mid.x, y - DEEP * i, mid.z) - ahead() * 4.0)
		needs.append(0)
	var way := yaw
	var core: Vector3 = stops[0]
	needs[1] = arenas.size()
	mark(core)
	tip = nodes.size() - 1
	for level in 3:
		var here := core + Vector3(0, -DEEP * (level + 1), 0)
		if level < 2:
			mark(here)
			var from := tip
			for s: float in [-1.0, 1.0]:
				# Ein Gerüst an der Wand, durch Stege mit dem Halt verbunden
				tip = from
				var a := way + s * (74.0 + 12.0 * level) + (18.0 if level else 0.0)
				var p := polar(here, 21.0, a, 1.2 * s)
				plank(polar(here, 6.2, a), polar(here, 11.4, a, 1.2 * s), 2.6, "wood")
				mark(polar(here, 6.2, a))
				_deck(p, a, level)
				yaw = a
				at = p
				court(p, 9.0)
				if s > 0.0:
					perches(p, 11.0, 2, "deck", 2.0)
				else:
					prop("crates", polar(p, 6.0, a + 50.0), 30.0, 3)
			tip = from
			needs[level + 2] = arenas.size()
			yaw = way
	# Verstecktes Sims auf halber Höhe
	disc(polar(core, 10.6, way + 176.0, -DEEP * 1.0 - 1.0), 2.2, 1.6, "disc")
	disc(polar(core, 15.4, way + 168.0, -DEEP * 1.0 - 0.2), 2.4, 1.6, "disc")
	stash(polar(core, 15.4, way + 168.0, -DEEP * 1.0 - 0.2))
	place("lift", {"at": core, "r": 6.0, "stops": stops, "needs": needs, "yaw": deg_to_rad(way)})

	# Der Grund: Stollen aus dem Schacht heraus
	at = stops[3]
	yaw = way
	stamp(at, at, 12.0, "wall", "wall", 0.4)
	mark(at)
	at = off(8.0)
	edges("wall", "wall")
	walk(10.0, 0.0, -0.6)
	c = arena(15.0, {"exit": 34.0})
	for i in 5:
		prop("crystals", polar(c, 12.0, yaw + 40.0 + i * 66.0), 0.0, i, 2.0)
	gate({"look": "iron"})
	tunnel(24.0, 24.0, -2.0, {"look": "cave", "w": 4.0})
	c = arena(14.0, {"exit": -48.0})
	for i in 4:
		post(polar(c, 7.6, yaw + 45.0 + i * 90.0, 10.0), 1.3, 11.0, "rock")
	hops(4, 2.8, {"look": "rock", "size": 3.0, "deep": 6.0, "water": 2.4, "side": 2.0, "w": 14.0})
	c = arena(14.0, {"exit": 40.0})
	perches(c, 14.0, 3, "rock")
	assert(arenas.size() == 9)
	gate({"look": "stone", "h": 6.0})
	tunnel(14.0, 0.0, -1.0, {"look": "stone", "w": 4.4, "h": 6.0})
	throne(20.5, {"pave": 0.8, "r": "wall", "l": "wall"})
	for i in 7:
		prop("crystals", polar(boss.at, 18.0, yaw + 30.0 + i * 50.0), 0.0, i, 2.6)
	giant("hand", boss.at + ahead() * 27.0 + Vector3(0, -1.0, 0), 180.0, 1.1)
	giant("fall", boss.at + ahead(66.0) * 24.0 + Vector3(0, 19.0, 0), 246.0, 1.0, {"tall": 19.0, "wide": 6.0})


## Eine Arbeitsbühne: Bohlen auf Balken, in den Fels gehängt.
func _deck(p: Vector3, a: float, n: int) -> void:
	slab(p, Vector3(20.0, 0.5, 20.0), "plank", a - yaw)
	for i in 3:
		var q := polar(p, 9.0, a + (i - 1) * 78.0)
		works.append({"k": "bridge", "a": q + Vector3(0, -0.6, 0), "b": polar(p, 22.0, a + (i - 1) * 30.0, -9.0), "w": 0.8, "look": "wood", "holes": []})
	prop("harbor_lamp", polar(p, 8.6, a + 140.0), 0.0, n)
	prop("harbor_lamp", polar(p, 8.6, a - 140.0), 0.0, n)
