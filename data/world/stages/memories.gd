extends Level
## Stage 14, die Erinnerungen. Drei Bruchstücke aus dem Leben des Helden
## treiben im Riss: das Dorf an seinem letzten guten Tag, die Bucht bei Ebbe,
## der Sonnentempel. Risse führen von einem zum nächsten; manches steht nur
## da, solange man sich erinnert.


func setup(n: int, seed_value: int, groups_: int) -> void:
	super(n, seed_value, groups_)
	region = 3


## Bauten, die aufleuchten und vergehen.
func dream(id: String, period: float, phase: float, share := 0.62) -> Dictionary:
	group(id, {"mode": "clock", "period": period, "share": share, "phase": phase})
	return {"group": id}


func flicker(n: int, d: float, up: float, look := "glass") -> void:
	var from := at
	for i in n:
		var p := from + ahead() * ((i + 0.5) * 3.4 + (i + 1) * d) + ahead(90.0) * (1.6 if i % 2 else -1.6) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		var how := dream("%s%d_%d" % [look, nodes.size(), i], 5.6, 0.5 * (i % 2) + 0.08 * i, 0.68) if i % 3 != 2 else {}
		slab(p, Vector3(3.4, 0.6, 3.6), look if how else "stone", 0.0, how)
		mark(p)
	at = from + ahead() * (n * (3.4 + d) + d) + Vector3(0, up, 0)
	stamp(at + ahead() * 1.6, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()


func lay() -> void:
	floating = true
	mood = "spring"
	wide = 4.2
	at = Vector3(0, 40, 0)
	start()
	# Das Dorf, wie es war
	giant("isle", off(60.0, -50.0, 6.0), 0.0, 1.3)
	giant("isle", off(110.0, 52.0, -6.0), 90.0, 1.0)
	prop("gate", off(4.0))
	walk(16.0, 14.0, 0.4)
	var c := arena(15.0, {"exit": -34.0})
	for i in 5:
		house(polar(c, 12.6, yaw + 60.0 + i * 56.0), c, i * 2 + 1, "house", 0.9)
	prop("well", c + Vector3(1.0, 0, 2.0))
	flicker(4, 2.8, 1.6)
	walk(6.0)
	c = arena(14.5, {"exit": 44.0})
	giant("tree", c + ahead(-150.0) * 9.0 + Vector3(0, -0.4, 0), 0.0, 0.34, {"leaf": Color(0.80, 0.50, 0.58)})
	post(c + ahead(-150.0) * 9.0 + Vector3(0, 9.0, 0), 1.6, 9.4, "trunk")
	for i in 6:
		prop("lantern", polar(c, 12.0, yaw + 40.0 + i * 50.0), 0.0, i)
	bridge(18.0, {"look": "wood", "wide": 3.0, "up": 1.0})
	var w := off(-9.0, 13.0, -5.0)
	place("wind", {"at": w, "r": 3.2, "h": 15.0})
	disc(w + Vector3(5.0, 9.0, 3.0), 2.6, 2.6, "island")
	stash(w + Vector3(5.0, 9.0, 3.0))
	c = arena(14.5, {"exit": 0.0})
	perches(c, 14.5, 3, "deck")
	walk(8.0)
