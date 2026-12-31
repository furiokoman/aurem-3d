extends Level
## Stage 3, die Sonnenfeste. Die Straße windet sich in fünf Kehren den
## Tafelberg hinauf, oben glänzt die Stadt. Wer steigt, dem rollen Felsen
## entgegen; in den Nischen der Wand ist man sicher.


## Eine Rampe voller Felsen, die von oben kommen.
func rolling(d: float, up: float) -> void:
	var from := nodes.size() - 1
	var a := at
	var n := 3
	for i in n:
		walk(d / n, 0.0, up / n)
		# Nischen in der Bergwand
		var in_ := 6.4 if right == "cliff" else -6.4
		stamps.append([off(-d / n * 0.5, in_), off(-d / n * 0.5, in_ * 1.1), 2.0, EDGES.cliff, EDGES.cliff, 0.0])
	var way := []
	for i in range(nodes.size() - 1, from - 1, -1):
		way.append(nodes[i] + Vector3(0, 0.2, 0))
	place("boulders", {"at": a.lerp(at, 0.5), "way": way, "until": arenas.size() + 1})


func lay() -> void:
	wide = 4.2
	edges("fall", "cliff")
	start()
	prop("sun_banner", off(3.0, -3.4))
	giant("bones", off(30.0, 58.0, -20.0), 30.0, 1.3)
	walk(18.0, 8.0, 1.0)
	paved = 0.6
	var c := arena(14.0, {"exit": -78.0, "r": "fall", "l": "cliff"})
	litter(c, ["pots", "crates", "sun_banner"], 5, 8.0, 12.0)
	prop("clay_house", c + ahead(150.0) * 11.0, 0.0, 1)
	climb(6.8, {"look": "clay"})
	turn(-80.0)

	# Zweite Kehre: die ersten Felsen
	edges("cliff", "fall")
	rolling(38.0, 5.0)
	c = arena(13.5, {"exit": 80.0, "r": "cliff", "l": "fall"})
	perches(c, 13.5, 3, "clay")
	gate({"look": "wood"})
	stair(7.0, {"w": 6.0})
	turn(76.0)

	# Dritte Kehre: die alte Wasserleitung überspannt einen Riss im Berg
	edges("fall", "cliff")
	walk(8.0, 6.0, 0.4)
	bridge(17.0, {"look": "stone", "wide": 3.4, "up": 1.0, "deep": 24.0, "holes": [[0.36, 0.55]]})
	rolling(22.0, 3.4)
	c = arena(14.0, {"exit": -76.0, "r": "fall", "l": "cliff"})
	litter(c, ["pots", "crates", "cart"], 5, 8.0, 12.0)
	for i in 4:
		post(polar(c, 9.0, yaw + 40.0 + i * 90.0, 3.4), 0.6, 4.4, "column")
	save("third")
	climb(7.4, {"look": "ledge", "rise": 2.4})
	turn(-78.0)

	# Vierte Kehre: durch den Berg
	edges("cliff", "fall")
	walk(7.0, 0.0, 0.6)
	tunnel(20.0, 0.0, 2.0, {"look": "cave"})
	hops(2, 3.0, {"look": "pillar", "up": 1.4, "deep": 26.0, "size": 3.4})
	rolling(20.0, 3.0)
	c = arena(14.0, {"exit": 82.0, "r": "cliff", "l": "fall"})
	perches(c, 14.0, 3, "clay")
	stair(6.0, {"w": 6.0})
	turn(74.0)

	# Fünfte Kehre: der Aufgang zum Tor
	edges("fall", "cliff")
	paved = 1.0
	for i in 3:
		for s: float in [-1.0, 1.0]:
			post(off(4.0 + i * 8.0, s * 3.6, 5.0), 0.5, 5.6, "column")
	walk(26.0, 0.0, 2.0)
	c = arena(15.0, {"exit": -70.0, "r": "fall", "l": "wall"})
	litter(c, ["sun_banner", "brazier", "pots"], 6, 10.0, 13.0)
	stash(polar(c, 12.6, yaw + 170.0))

	gate({"look": "stone", "h": 6.0})
	edges("wall", "wall")
	stair(6.0, {"w": 8.0})
	edges("fall", "fall")
	throne(20.0, {"pave": 1.0})
	for i in 9:
		var p := polar(boss.at, 18.6, yaw + 24.0 + i * 39.0, 4.5)
		post(p, 0.7, 5.6, "column")
	giant("city", boss.at + ahead() * 58.0 + Vector3(0, -8.0, 0), 0.0, 1.2, {"n": 34, "tall": 34.0, "wide": 32.0})
	giant("statue", boss.at + ahead(62.0) * 34.0 + Vector3(0, -10.0, 0), 200.0, 1.1, {"tint": Color(1.0, 0.84, 0.62)})
	giant("statue", boss.at + ahead(-62.0) * 34.0 + Vector3(0, -10.0, 0), 160.0, 1.1, {"tint": Color(1.0, 0.84, 0.62)})
	# Der Schatz liegt auf einem Pfeiler neben der dritten Kehre
	back("third")
	slab(off(-6.0, 15.5, 1.8), Vector3(3.4, 12.0, 3.4), "clay")
	slab(off(-10.0, 19.5, 3.4), Vector3(3.2, 14.0, 3.2), "clay")
	stash(off(-10.0, 19.5, 3.4))
