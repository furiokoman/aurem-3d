extends Level
## Stage 16, die Stadt auf dem Kopf. Ascheheim hängt vom Himmel: Türme zeigen
## nach unten, Häuser kleben an der Decke aus Erde. Der Weg führt über ihre
## Dachbäuche, über Ketten und Laternen, darunter liegt nur die Wolkendecke.


## Ein Haus hängt über dem Weg: nur Bild, man geht darunter hindurch.
func hang(p: Vector3, kind: String, angle: float, k: float, how := {}) -> void:
	giant(kind, p, angle, k, {"roll": PI}.merged(how))


## Der Bauch eines umgedrehten Dachs: ein Trog aus Ziegeln, auf dem man steht.
func belly(p: Vector3, size: Vector3, angle := 0.0) -> void:
	slab(p, Vector3(size.x, 1.0, size.z), "roof", angle)
	hang(p + Vector3(0, 13.0, 0), "tower", angle, 0.34, {"tall": 34.0, "wide": 4.0})


func lay() -> void:
	floating = true
	mood = "ash"
	wide = 4.4
	paved = 0.8
	at = Vector3(0, 60, 0)
	start()
	hang(off(110.0, -34.0, 74.0), "city", 0.0, 1.7, {"n": 34, "tall": 30.0})
	hang(off(60.0, 46.0, 60.0), "pagoda", 20.0, 1.2, {"tiers": 6})
	prop("torii", off(4.0), 90.0, 2, 1.5)
	walk(16.0, 10.0)
	for i in 4:
		var p := off(5.0 + i * 7.6, 1.4 * (1.0 if i % 2 else -1.0), 0.5 * i)
		slab(p, Vector3(5.2, 0.9, 5.6), "roof", rng.randf_range(-6.0, 6.0))
		mark(p)
		if i % 2 == 0:
			hang(p + Vector3(0, 26.0, 0), "tower", 0.0, 0.42, {"tall": 34.0})
	at = off(33.0, 0.0, 2.0)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	var c := arena(14.5, {"exit": 44.0})
	hang(c + Vector3(0, 46.0, 0), "city", 0.0, 0.7, {"n": 18, "tall": 26.0, "wide": 20.0})
	litter(c, ["crates", "pots", "cart"], 5, 7.0, 11.0)
	# Der Glockenstuhl: an Ketten hinab
	for i in 5:
		var p := off(4.4 + i * 5.2, 2.0 * (1.0 if i % 2 else -1.0), -2.4 * (i + 1.0))
		slab(p, Vector3(3.8, 0.4, 3.8), "plank", 0.0, {"crumble": true} if i % 2 else {})
		_chain(p, 30.0)
		mark(p)
	at = off(30.0, 0.0, -13.0)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	c = arena(14.0, {"exit": -66.0})
	perches(c, 14.0, 3, "deck")
	hang(c + ahead(120.0) * 24.0 + Vector3(0, 40.0, 0), "pagoda", 0.0, 0.8, {"tiers": 5})
	bridge(24.0, {"look": "rope", "wide": 2.6, "up": 3.0})
	c = arena(14.5, {"exit": 40.0})
	for i in 5:
		wall(polar(c, 6.6, yaw + i * 72.0), polar(c, 6.6, yaw + i * 72.0 + 36.0), 2.2, "hall", 0.6)
	# Aufwinde zwischen den Giebeln: von unten nach oben fallen
	place("wind", {"at": off(6.0, 0.0, -4.0), "r": 3.8, "h": 17.0})
	mark(off(6.0, 0.0, 5.0))
	slab(off(13.0, 0.0, 9.0), Vector3(6.0, 0.9, 6.0), "roof")
	mark(off(13.0, 0.0, 9.0))
	stash(off(13.0, 9.6, 11.0))
	slab(off(13.0, 9.6, 11.0), Vector3(4.0, 0.9, 4.0), "roof", 12.0)
	slab(off(20.6, -1.4, 10.0), Vector3(5.4, 0.9, 5.4), "roof", 20.0)
	mark(off(20.6, -1.4, 10.0))
	at = off(27.0, 0.0, 10.4)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	c = arena(14.0, {"exit": -40.0})
	hang(c + Vector3(0, 44.0, 0), "city", 40.0, 0.7, {"n": 18, "tall": 28.0, "wide": 20.0})
	hops(4, 2.8, {"look": "roof", "size": 4.0, "up": -2.0, "thick": 0.9})
	c = arena(14.0, {"exit": 52.0})
	litter(c, ["sun_banner", "crates", "brazier"], 5, 7.0, 11.0)
	# Die Laternenstraße: schwingende Gondeln
	for i in 3:
		var p := off(7.0 + i * 9.0, 0.0, 0.8 * (i + 1.0))
		place("mover", {"at": p + ahead(90.0) * 4.0, "to": p - ahead(90.0) * 4.0, "period": 6.4, "phase": 0.33 * i, "size": Vector3(4.6, 0.4, 4.6), "look": "crane"})
		mark(p)
	at = off(33.0, 0.0, 3.0)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	c = arena(14.5, {"exit": -58.0})
	perches(c, 14.5, 3, "deck")
	hang(c + ahead(-90.0) * 26.0 + Vector3(0, 38.0, 0), "tower", 0.0, 1.0, {"tall": 34.0})
	bridge(20.0, {"look": "stone", "wide": 3.6, "up": 2.0, "holes": [[0.24, 0.40], [0.62, 0.78]]})
	c = arena(14.0, {"exit": 36.0})
	for i in 6:
		post(polar(c, 9.6, yaw + 30.0 + i * 60.0, 1.0 + 1.1 * (i % 3)), 0.7, 3.4, "column")
	hops(3, 3.0, {"look": "roof", "size": 4.0, "up": 3.0, "thick": 0.9})
	c = arena(14.0, {"exit": 0.0})
	litter(c, ["crates", "pots", "fence"], 5, 7.0, 11.0)
	walk(6.0)
	climb(6.0, {"look": "deck"})
	c = arena(14.5, {"exit": 14.0})
	hang(c + Vector3(0, 48.0, 0), "city", 80.0, 0.8, {"n": 20, "tall": 28.0, "wide": 20.0})
	assert(arenas.size() == 9)
	gate({"look": "wood"})
	leap(5.0, 0.0)
	throne(20.0, {"pave": 1.0})
	for i in 6:
		prop("torii", polar(boss.at, 17.6, yaw + 30.0 + i * 60.0), 120.0 + i * 60.0, i, 1.4)
	hang(boss.at + ahead(-14.0) * 62.0 + Vector3(0, 74.0, 0), "pagoda", 0.0, 1.5, {"tiers": 7})
	giant("tear", boss.at + ahead(24.0) * 70.0 + Vector3(0, 10.0, 0), 180.0, 1.0, {"tall": 90.0, "hue": Color(0.85, 0.30, 0.42)})


func _chain(p: Vector3, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		works.append({"k": "bridge", "a": p + ahead(90.0) * 1.7 * s, "b": p + ahead(90.0) * 1.8 * s + Vector3(0.2, h, 0), "w": 0.14, "look": "chain", "holes": []})
