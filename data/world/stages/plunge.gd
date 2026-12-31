extends Level
## Stage 5, der Himmelsriss. Es geht hinunter: von Insel zu Insel in den Riss
## hinein, der unten offen steht. Aufwinde tragen zurück und zu den Schätzen,
## die am Rand treiben. Was hinter einem liegt, bricht weg.


## Ein Sprung hinunter auf eine Insel. Der Stift steht danach auf ihr.
func drop(d: float, down: float, w := 4.0) -> void:
	at = off(d + w, 0.0, -down)
	stamp(at, at, w)
	mark()
	at = off(w * 0.6)


func shards_(n: int, d: float, down: float, crumble := false) -> void:
	hops(n, d, {"look": "island", "size": 3.4, "up": -down, "side": 2.2, "crumble": crumble})


func lay() -> void:
	floating = true
	wide = 4.0
	at = Vector3(0, 60, 0)
	start()
	prop("void_arch", off(4.0), 90.0, 1, 1.5)
	giant("ring", off(150.0, 40.0, -30.0), 160.0, 1.6, {"wide": 26.0})
	walk(14.0, -10.0, -0.8)
	drop(5.0, 3.6)
	shards_(3, 2.8, 4.4)
	var c := arena(13.5, {"exit": 40.0})
	for i in 4:
		prop("column", polar(c, 10.5, yaw + 30.0 + i * 80.0), 0.0, i)
	giant("isle", c + ahead(-70.0) * 46.0 + Vector3(0, 9.0, 0), 40.0, 1.0, {"leaf": Color(0.50, 0.32, 0.70)})
	drop(5.5, 5.0)
	shards_(4, 3.0, 6.0, true)
	c = arena(13.0, {"exit": -62.0})
	perches(c, 13.0, 2, "stone")
	# Ein Aufwind trägt zu einer Insel hoch über dem Weg
	var w := c + ahead(150.0) * 20.0 + Vector3(0, -6.0, 0)
	place("wind", {"at": w, "r": 3.4, "h": 22.0})
	disc(w + ahead(200.0) * 7.0 + Vector3(0, 13.5, 0), 3.4, 3.0, "island")
	stash(w + ahead(200.0) * 7.0 + Vector3(0, 13.5, 0))

	# Der freie Fall: drei Scheiben tief unten
	drop(4.0, 9.0, 4.6)
	var a := at
	for i in 3:
		var p := off(6.0 + i * 7.0, 2.4 * (1.0 if i % 2 else -1.0), -3.4 * (i + 1.0))
		place("mover", {"at": p + ahead(90.0) * 3.0, "to": p - ahead(90.0) * 3.0, "period": 6.0 + i, "phase": i * 0.3, "size": Vector3(4.6, 0.5, 4.6), "look": "island"})
		mark(p)
	at = off(27.0, 0.0, -12.0)
	stamp(at, off(4.0), 4.4)
	mark(off(2.0))
	at = off(5.0)
	c = arena(14.0, {"exit": 70.0})
	for i in 3:
		prop("crystals", polar(c, 11.0, yaw + 60.0 + i * 90.0), 0.0, i, 1.8)
	giant("tower", c + ahead(-60.0) * 38.0 + Vector3(0, -26.0, 0), 0.0, 1.0, {"tall": 40.0, "lit": false})

	# Zerbrochene Brücke in den Riss
	bridge(24.0, {"look": "stone", "up": -5.0, "wide": 3.4, "holes": [[0.28, 0.44], [0.66, 0.82]]})
	drop(4.0, 3.4)
	c = arena(13.5, {"exit": -74.0})
	perches(c, 13.5, 3, "stone")
	place("wind", {"at": off(9.0, 0.0, -6.0), "r": 4.0, "h": 14.0})
	at = off(16.0, 0.0, 3.4)
	stamp(at, off(3.0), 4.0)
	mark(off(1.5))
	at = off(3.0)
	shards_(4, 3.2, 8.0, true)
	c = arena(14.0, {"exit": 52.0})
	for i in 5:
		post(polar(c, 10.6, yaw + 50.0 + i * 60.0, 1.2 + 1.3 * (i % 3)), 0.7, 4.0, "column")
	drop(5.0, 6.0)
	shards_(3, 3.0, 5.0)
	walk(8.0, -12.0, -0.8)
	c = arena(14.0, {"exit": -40.0})
	perches(c, 14.0, 3, "stone")
	giant("isle", c + ahead(80.0) * 44.0 + Vector3(0, 14.0, 0), 200.0, 1.2, {"leaf": Color(0.50, 0.32, 0.70)})
	giant("hand", c + ahead(-40.0) * 34.0 + Vector3(0, -20.0, 0), 220.0, 1.2)
	drop(5.5, 5.0)
	shards_(2, 3.0, 3.0)
	throne(20.0, {"pave": 1.0})
	for i in 6:
		post(polar(boss.at, 18.2, yaw + 40.0 + i * 50.0, 2.0 + 2.0 * (i % 3)), 0.8, 6.0, "column")
	giant("tear", boss.at + ahead() * 64.0 + Vector3(0, 12.0, 0), 180.0, 1.0, {"tall": 90.0})
	a = a
