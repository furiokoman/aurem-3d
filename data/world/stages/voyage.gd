extends Level
## Stage 17, die Überfahrt. Neun Schiffe aus Licht und altem Holz ziehen Bord
## an Bord durch den Sturm zwischen den Welten. Man entert eines nach dem
## anderen, bis zum Flaggschiff, das den Riss ansteuert.

var _n := 0


## Ein Schiff längsseits oder voraus; der Weg führt über Deck. Danach steht
## der Stift dort, wo es weitergeht.
func board(c: Vector3, size: Vector3, how := {}) -> void:
	ship(c, size, 0.0, how.get("masts", [-0.34, 0.33]), {"sail": [Color(0.66, 0.62, 0.54), Color(0.46, 0.20, 0.16), Color(0.24, 0.30, 0.40)][_n % 3], "color": Color(0.30, 0.22, 0.17).darkened(0.1 * (_n % 3))}.merged(how))
	_n += 1
	court(c, minf(size.z * 0.44, 9.6))
	match _n % 3:
		0:
			slab(c + ahead() * -size.x * 0.40 + Vector3(0, 2.6, 0), Vector3(size.x * 0.16, 2.8, size.z * 0.62), "deck", 0.0, {"perch": true})
		1:
			prop("crates", c + ahead(140.0) * 7.0, 20.0, 3)
			prop("crates", c + ahead(-50.0) * 6.6, 70.0, 1)
		2:
			slab(c + ahead(100.0) * 8.0 + Vector3(0, 1.7, 0), Vector3(3.2, 1.9, 2.6), "deck", 0.0, {"perch": true})
			slab(c + ahead(-80.0) * 8.0 + Vector3(0, 1.7, 0), Vector3(3.2, 1.9, 2.6), "deck", 0.0, {"perch": true})


func lay() -> void:
	floating = true
	wide = 5.0
	at = Vector3(0, 60, 0)
	start()
	place("voyage", {"at": Vector3(230, 62, 10), "r": 330.0})
	giant("tear", Vector3(620, 90, 0), 180.0, 1.0, {"tall": 190.0})
	# Ein Pier am Rand der Welt
	prop("harbor_lamp", off(6.0, 3.4), 0.0)
	prop("harbor_lamp", off(6.0, -3.4), 0.0)
	walk(14.0)
	for i in 3:
		slab(off(3.4 + i * 6.6), Vector3(6.2, 1.0, 4.0), "plank")
		mark(off(3.4 + i * 6.6))
	var size := Vector3(44.0, 9.0, 22.0)
	var c := off(21.0 + 2.0 + size.x * 0.5, 0.0, 0.4)
	mark(c - ahead() * size.x * 0.42)
	board(c, size)
	# Nach rechts hinüber: Enterbrücken
	var d := c + ahead(90.0) * 32.0 + ahead() * 12.0 + Vector3(0, 1.6, 0)
	plank(c + ahead(90.0) * 10.6 + ahead() * 6.0, d + ahead(-90.0) * 10.4 + ahead() * -6.0, 2.2)
	mark(c + ahead(90.0) * 9.6 + ahead() * 6.0)
	mark(d + ahead(-90.0) * 9.6 + ahead() * -6.0)
	board(d, size)
	# Voraus: vom Bug zum Heck, über Trümmer
	mark(d + ahead() * 17.0)
	for i in 3:
		var p := d + ahead() * (27.0 + i * 6.2) + ahead(90.0) * (1.8 if i % 2 else -1.8) + Vector3(0, 0.6 * i, 0)
		slab(p, Vector3(3.8, 0.8, 3.8), "plank", 14.0 * i, {"crumble": true} if i == 1 else {})
		mark(p)
	c = d + ahead() * 68.0 + Vector3(0, 2.0, 0)
	mark(c + ahead() * -18.0)
	board(c, Vector3(44.0, 9.0, 21.0), {"masts": [-0.35, 0.34]})
	# Links hinüber mit dem Ladebaum
	d = c + ahead(-90.0) * 40.0 + ahead() * 8.0 + Vector3(0, 1.0, 0)
	var q0 := c + ahead(-90.0) * 13.6 + ahead() * 4.0 + Vector3(0, 0.4, 0)
	var q1 := d + ahead(90.0) * 13.6 + ahead() * -4.0 + Vector3(0, 0.4, 0)
	place("mover", {"at": q0, "to": q1, "period": 8.0, "size": Vector3(4.6, 0.4, 4.6), "look": "crane"})
	mark(c + ahead(-90.0) * 8.6 + ahead() * 4.0)
	mark(q0)
	mark(q1)
	mark(d + ahead(90.0) * 8.6 + ahead() * -4.0)
	board(d, size)
	stash(d + ahead() * -14.96 + Vector3(0, 12.0, 0))
	slab(d + ahead() * -14.96 + Vector3(0, 12.0, 0), Vector3(3.6, 0.3, 3.6), "plank")
	for i in 3:
		slab(d + ahead() * -14.96 + ahead(120.0 * i) * 2.8 + Vector3(0, 3.0 + 3.0 * i, 0), Vector3(2.4, 0.3, 2.4), "plank")
	# Durch den Bauch des Sturms: Splitter des Risses als Trittsteine
	mark(d + ahead() * 17.4)
	for i in 4:
		var p := d + ahead() * (27.6 + i * 6.6) + ahead(90.0) * (2.4 if i % 2 else -2.4) + Vector3(0, 1.2 * i, 0)
		disc(p, 1.9, 2.4, "island")
		mark(p)
	c = d + ahead() * 76.0 + Vector3(0, 4.6, 0)
	mark(c + ahead() * -18.4)
	board(c, size)
	# Rechts, tiefer: man springt hinunter auf das Deck
	d = c + ahead(90.0) * 30.0 + ahead() * 14.0 + Vector3(0, -7.0, 0)
	mark(c + ahead(90.0) * 9.4 + ahead() * 9.0)
	slab(c + ahead(90.0) * 14.8 + ahead() * 10.0 + Vector3(0, -3.0, 0), Vector3(4.0, 0.4, 4.0), "plank")
	mark(c + ahead(90.0) * 14.8 + ahead() * 10.0 + Vector3(0, -3.0, 0))
	mark(d + ahead(-90.0) * 9.0 + ahead() * -4.0)
	board(d, size)
	d = d + ahead(90.0) * 32.0 + ahead() * 16.0 + Vector3(0, 2.0, 0)
	var e := d - ahead(90.0) * 32.0 - ahead() * 16.0 - Vector3(0, 2.0, 0)
	plank(e + ahead(90.0) * 10.6 + ahead() * 9.0, d + ahead(-90.0) * 10.4 + ahead() * -7.0, 2.2)
	mark(e + ahead(90.0) * 9.6 + ahead() * 9.0)
	mark(d + ahead(-90.0) * 9.6 + ahead() * -7.0)
	board(d, size)
	mark(d + ahead() * 17.4)
	for i in 3:
		var p := d + ahead() * (27.0 + i * 6.4) + ahead(90.0) * (1.6 if i % 2 else -1.6) + Vector3(0, 0.8 * i, 0)
		slab(p, Vector3(4.0, 0.7, 4.0), "glass", 0.0)
		mark(p)
	c = d + ahead() * 68.0 + Vector3(0, 2.6, 0)
	mark(c + ahead() * -18.0)
	board(c, size)
	d = c + ahead(-90.0) * 33.0 + ahead() * 12.0 + Vector3(0, 2.0, 0)
	plank(c + ahead(-90.0) * 10.6 + ahead() * 6.0, d + ahead(90.0) * 10.4 + ahead() * -6.0, 2.2)
	mark(c + ahead(-90.0) * 9.6 + ahead() * 6.0)
	mark(d + ahead(90.0) * 9.6 + ahead() * -6.0)
	board(d, size)
	assert(arenas.size() == 9)
	# Das Flaggschiff
	at = d + ahead() * 19.0
	mark(d + ahead() * 17.4)
	place("gate", {"at": d + ahead() * 20.0, "w": 8.0, "h": 5.0, "after": 9, "look": "light"})
	plank(d + ahead() * 20.0, d + ahead() * 31.0 + Vector3(0, 2.0, 0), 3.4)
	c = d + ahead() * 64.0 + Vector3(0, 2.0, 0)
	ship(c, Vector3(72.0, 14.0, 46.0), 0.0, [-0.44, 0.42], {"mast": 30.0, "sail": Color(0.30, 0.18, 0.40), "color": Color(0.20, 0.15, 0.15)})
	mark(c + ahead() * -30.0)
	mark(c)
	boss = {"at": c, "r": 18.5, "yaw": yaw}
	# Begleitschiffe, unerreichbar
	for i in 7:
		var p := Vector3(40.0 + i * 74.0, 50.0 + 12.0 * (i % 3), (76.0 + 16.0 * (i % 2)) * (1.0 if i % 2 else -1.0))
		ship(p, Vector3(30.0, 7.0, 11.0), rng.randf_range(-8.0, 8.0), [-0.2, 0.2], {"sail": Color(0.5, 0.46, 0.42)})
	stamp(c + ahead() * 60.0 + ahead(90.0) * 50.0, c + ahead() * 60.0 + ahead(90.0) * 50.0, 5.0)
