extends Level
## Stage 9, der Wald ohne Licht. Der Pfad führt hinab in den alten Hain, wo
## es dunkel ist; jede Laterne, die man anschlägt, brennt und hält die
## Schatten fern. Brennen alle eines Hains, öffnet sich sein Tor.


func forest(d: float, near := 1.8) -> void:
	for i in int(d / 5.0):
		for s: float in [-1.0, 1.0]:
			prop("tree", off(i * 5.0 + rng.randf() * 3.0, s * (wide + near + rng.randf() * 4.0)), rng.randf() * 360.0, rng.randi() % 5, 1.7)


func lamp(p: Vector3, grove: String) -> void:
	thing("lamp", p, {"look": grove})


func lay() -> void:
	at = Vector3(0, 40, 0)
	wide = 3.4
	edges("bank", "bank")
	start()
	forest(20.0)
	prop("torii", off(4.0), 90.0, 6, 1.6)
	walk(20.0, 22.0, -2.4)
	forest(16.0)
	walk(16.0, -30.0, -3.0)
	place("dark", {"at": off(110.0, 10.0, -14.0), "r": 125.0, "deep": 0.9})
	var c := arena(13.5, {"exit": 40.0})
	lamp(polar(c, 11.4, yaw + 150.0), "grove1")
	lamp(polar(c, 11.4, yaw - 110.0), "grove1")
	litter(c, ["fern", "boulder"], 6, 7.0, 11.0)
	# Eine Laterne hoch im Geäst
	var p := polar(c, 16.6, yaw + 70.0)
	for i in 4:
		var q := polar(p, 3.4, yaw + 180.0 - i * 70.0, 1.6 + 1.9 * i)
		slab(q, Vector3(2.6, 0.35, 2.4), "plank")
	post(p + Vector3(0, 13.0, 0), 1.5, 14.0, "trunk")
	disc(polar(p, 0.0, 0.0, 9.0), 3.2, 0.5, "disc")
	lamp(polar(p, 2.2, yaw + 30.0, 9.0), "grove1")
	place("gate", {"w": 9.0, "h": 5.0, "lock": "lamps_grove1", "look": "wood"})
	walk(6.0)
	forest(18.0)
	walk(18.0, -24.0, -2.6)

	# Der Sumpf: Stümpfe im schwarzen Wasser
	hops(6, 2.6, {"look": "stump", "size": 2.8, "deep": 4.0, "water": 1.6, "side": 2.4, "up": -0.8, "w": 20.0})
	for i in 5:
		prop("tree", off(-14.0 + i * -4.0, 10.0 * (1.0 if i % 2 else -1.0), -3.0), 0.0, i, 1.9)
	c = arena(14.0, {"exit": -46.0})
	lamp(polar(c, 10.0, yaw + 120.0), "a")
	perches(c, 14.0, 2, "rock")
	gate({"look": "wood"})
	forest(16.0)
	walk(16.0, 20.0, -2.0)
	c = arena(13.5, {"exit": 60.0})
	giant("tree", c + ahead(-150.0) * 32.0 + Vector3(0, 2.0, 0), 0.0, 0.8, {"leaf": Color(0.24, 0.34, 0.22)})
	for i in 5:
		prop("lantern", polar(c, 11.0, yaw + 40.0 + i * 66.0), i * 66.0, i)

	# Die Wurzelhöhle
	tunnel(28.0, 40.0, -4.4, {"look": "cave", "w": 4.0})
	edges("wall", "wall")
	c = arena(13.5, {"exit": -40.0})
	lamp(polar(c, 9.6, yaw + 90.0), "grove2")
	lamp(polar(c, 9.6, yaw - 90.0), "grove2")
	for i in 4:
		post(polar(c, 6.4, yaw + 45.0 + i * 90.0, 9.0), 1.0, 10.0, "trunk")
	place("gate", {"w": 8.8, "h": 5.0, "lock": "lamps_grove2", "look": "stone"})
	walk(6.0, 0.0, 0.0, 3.4)
	tunnel(18.0, -30.0, 2.0, {"look": "cave"})
	edges("fall", "cliff")
	walk(6.0)
	c = arena(14.0, {"exit": 52.0, "r": "fall", "l": "cliff"})
	giant("fall", c + ahead(-140.0) * 20.0 + Vector3(0, 20.0, 0), 40.0, 1.0, {"tall": 21.0, "wide": 6.0})
	lamp(polar(c, 11.0, yaw + 160.0), "b")

	# Über die Klamm: Pilze an den Stämmen
	var a := at
	gap(42.0, 30.0, 16.0)
	for i in 3:
		var t := off(9.0 + i * 11.6, 4.6 * (1.0 if i % 2 else -1.0))
		post(t + Vector3(0, 15.0, 0), 1.9, 46.0, "trunk")
		for k in 2:
			var q := t + ahead(-90.0 if i % 2 else 90.0) * 2.6 + ahead() * (k * 4.6 - 2.3) + Vector3(0, 0.9 * i + 0.5 * k, 0)
			slab(q, Vector3(3.8, 0.4, 3.4), "plank")
			mark(q)
	at = off(41.6, 0.0, 2.2)
	stamp(at, off(2.0), 3.6)
	at = off(1.8)
	mark()
	stash(off(-4.0, 9.0, 3.0))
	slab(off(-4.0, 9.0, 3.0), Vector3(3.6, 8.0, 3.6), "ledge")
	slab(off(-2.0, 5.4, 1.4), Vector3(2.8, 5.0, 2.4), "ledge")
	c = arena(14.5, {"exit": -36.0, "r": "fall", "l": "cliff"})
	perches(c, 14.5, 3, "rock")
	lamp(polar(c, 9.0, yaw + 180.0), "c")
	gate({"look": "wood"})
	edges("bank", "bank")
	forest(18.0)
	walk(18.0, -20.0, 1.0)
	c = arena(14.0, {"exit": 30.0})
	for i in 6:
		prop("lantern", polar(c, 11.6, yaw + 30.0 + i * 60.0), 0.0, i)
	lamp(polar(c, 6.0, yaw + 90.0), "grove3")
	lamp(polar(c, 6.0, yaw - 90.0), "grove3")

	# Der Hain, in dem das Licht wohnt
	paved = 1.0
	place("gate", {"w": 8.8, "h": 5.8, "lock": "lamps_grove3", "look": "stone"})
	walk(5.0)
	stair(4.0, {"w": 7.0})
	c = arena(14.5, {"exit": 0.0})
	litter(c, ["lantern", "torii", "fern"], 6, 8.0, 12.0)
	gate({"look": "stone", "h": 5.6})
	stair(4.6, {"w": 7.0})
	edges("fall", "fall")
	throne(20.0, {"pave": 1.0})
	for i in 8:
		prop("lantern", polar(boss.at, 17.6, yaw + 24.0 + i * 44.0), 0.0, i, 1.3)
	giant("tree", boss.at + ahead() * 52.0 + Vector3(0, -6.0, 0), 0.0, 1.35, {"leaf": Color(0.60, 0.62, 0.30)})
	giant("statue", boss.at + ahead(-60.0) * 34.0 + Vector3(0, -12.0, 0), 130.0, 1.1)
	a = a
