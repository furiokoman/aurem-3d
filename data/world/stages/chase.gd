extends Level
## Stage 6, Ascheheim, vom Riss verzerrt. Die Maske jagt den Berg hinunter:
## durch die Klamm, über brechende Stege, unter gestürzten Stämmen hindurch.
## In den Dörfern dazwischen wird gekämpft, danach geht die Jagd weiter.

var _from := 0


func hunt() -> void:
	_from = nodes.size() - 1


func safe() -> void:
	var way := []
	for i in range(_from, nodes.size()):
		way.append(nodes[i])
	place("chaser", {"at": nodes[(_from + nodes.size()) / 2], "way": way, "until": arenas.size() + 1})


## Ein gestürzter Stamm quer über dem Weg: darüber springen.
func log_() -> void:
	wall(off(0.0, -wide - 1.0, -0.2), off(0.0, wide + 1.0, -0.2), 1.5, "wood", 1.2)


func lay() -> void:
	mood = "ash"
	at = Vector3(0, 60, 0)
	wide = 4.2
	edges("slope", "bank")
	start()
	giant("hand", off(120.0, 70.0, -58.0), 200.0, 1.6)
	prop("torii", off(4.0), 90.0, 2, 1.5)
	walk(20.0, 20.0, -1.6)
	edges("bank", "bank")
	var c := arena(14.0, {"exit": -34.0})
	for i in 5:
		house(polar(c, 18.6, yaw + 90.0 + i * 38.0), c, i * 2 + 1)
	litter(c, ["crates", "cart", "pots"], 5, 8.0, 12.0)

	# Die erste Jagd: die Klamm hinab
	hunt()
	edges("wall", "wall")
	walk(20.0, 26.0, -3.6, 3.8)
	log_()
	walk(16.0, -34.0, -3.4)
	hops(2, 3.0, {"look": "rock", "up": -1.4, "deep": 14.0, "size": 4.2, "side": 0.8})
	walk(16.0, 22.0, -3.0)
	log_()
	walk(12.0, -10.0, -2.0)
	safe()
	edges("fall", "cliff")
	c = arena(14.0, {"exit": 48.0, "r": "fall", "l": "cliff"})
	perches(c, 14.0, 3, "deck")
	giant("fall", c + ahead(-140.0) * 20.0 + Vector3(0, 17.0, 0), 40.0, 1.0, {"tall": 18.0, "wide": 5.0})

	# Die zweite: Stege an der Wand, die unter den Füßen brechen
	hunt()
	walk(8.0, 0.0, -0.8)
	gap(38.0, 26.0, 14.0)
	for i in 7:
		var p := off(2.6 + i * 5.2, 1.2 * sin(i * 1.4), -0.5 * i)
		slab(p, Vector3(4.6, 0.4, 3.6), "plank", rng.randf_range(-5.0, 5.0), {"crumble": true} if i % 3 != 2 else {})
		mark(p)
	at = off(38.0, 0.0, -3.4)
	stamp(at, off(2.0), 4.0)
	at = off(1.6)
	mark()
	walk(12.0, -22.0, -2.2)
	log_()
	tunnel(18.0, -20.0, -2.4, {"look": "cave", "w": 4.0})
	walk(9.0, 0.0, -1.0)
	safe()
	edges("bank", "bank")
	c = arena(14.5, {"exit": -52.0})
	for i in 4:
		house(polar(c, 19.0, yaw + 80.0 + i * 34.0), c, i * 3)
	litter(c, ["fence", "crates", "pots"], 5, 8.0, 12.0)
	place("fire", {"at": polar(c, 9.0, yaw + 40.0), "r": 1.8})

	# Ein Atemzug: der Friedhof der Glocken
	walk(14.0, 18.0, -1.6)
	stash(off(-6.0, 12.0, 1.4))
	slab(off(-6.0, 12.0, 1.4), Vector3(3.6, 4.0, 3.6), "stone")
	slab(off(-5.0, 7.6, 0.4), Vector3(3.0, 3.0, 2.6), "stone")
	c = arena(14.0, {"exit": 36.0})
	for i in 6:
		post(polar(c, 9.5, yaw + 20.0 + i * 60.0, 1.0 + 1.2 * (i % 3)), 0.6, 3.4, "column")

	# Die dritte und längste Jagd: durchs brennende Tal
	hunt()
	edges("wall", "wall")
	walk(18.0, -24.0, -2.4, 4.6)
	place("fire", {"at": off(-5.0, 2.4), "r": 2.0})
	hops(3, 2.8, {"look": "stump", "up": -1.8, "deep": 12.0, "size": 3.8, "side": 1.6})
	walk(16.0, 36.0, -3.0)
	place("fire", {"at": off(-7.0, -2.4), "r": 2.0})
	log_()
	walk(10.0, 10.0, -1.4)
	leap(5.0, -2.4, 16.0)
	walk(16.0, -30.0, -2.4)
	log_()
	walk(8.0, 0.0, -1.0)
	safe()
	edges("bank", "fall")
	c = arena(14.5, {"exit": 42.0, "l": "fall"})
	perches(c, 14.5, 3, "stone")
	gate({"look": "wood"})
	walk(14.0, -20.0, -1.0)
	bridge(18.0, {"look": "wood", "deep": 24.0, "wide": 3.0, "up": -1.0})
	c = arena(14.0, {"exit": -20.0, "l": "fall"})
	litter(c, ["boulder", "fence", "brazier"], 6, 8.0, 12.0)
	gate({"look": "stone", "h": 5.4})
	edges("fall", "fall")
	stair(-4.0, {"w": 7.0})
	throne(20.0, {"pave": 1.0})
	for i in 5:
		prop("torii", polar(boss.at, 17.0, yaw + 50.0 + i * 65.0), yaw + 50.0 + i * 65.0 - yaw, i, 1.5)
	giant("tear", boss.at + ahead(10.0) * 80.0 + Vector3(0, 30.0, 0), 180.0, 1.0, {"tall": 80.0, "hue": Color(0.85, 0.30, 0.42)})
	giant("statue", boss.at + ahead(-50.0) * 36.0 + Vector3(0, -12.0, 0), 130.0, 1.3)
	giant("sword", boss.at + ahead(58.0) * 38.0 + Vector3(0, -8.0, 0), 30.0, 1.0, {"lean": 0.2})
