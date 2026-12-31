extends Level
## Stage 19, der vergessene Wald. Nur was ein Licht hält, ist da: Inseln aus
## Moos im Nebel, dazwischen Boden, der kommt und geht wie ein Atem. Wer
## wartet, bis er das Muster kennt, kommt hinüber.

var _g := 0


func beat(period: float, phase: float, share := 0.6) -> Dictionary:
	_g += 1
	group("v%d" % _g, {"mode": "clock", "period": period, "share": share, "phase": phase})
	return {"group": "v%d" % _g}


## Tritte, die in Wellen aufleuchten: immer der nächste, bevor der alte geht.
func wave_(n: int, up: float, look := "glass", side := 1.8) -> void:
	var from := at
	for i in n:
		var p := from + ahead() * (4.6 + i * 6.0) + ahead(90.0) * side * (1.0 if i % 2 else -1.0) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		if i % 4 == 3:
			disc(p, 2.4, 2.6, "island")
			prop("lantern", p + ahead(90.0) * 1.4, 0.0, i)
		else:
			disc(p, 2.3, 0.8, "stump" if look == "stump" else "disc", beat(6.4, 1.0 - 0.17 * i, 0.66))
		mark(p)
	at = from + ahead() * (4.2 + n * 6.0) + Vector3(0, up, 0)
	stamp(at + ahead() * 1.4, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()


## Zwei Wege nebeneinander, abwechselnd da.
func twin(n: int, up: float) -> void:
	var from := at
	for i in n:
		for s: float in [-1.0, 1.0]:
			var p := from + ahead() * (4.4 + i * 5.8) + ahead(90.0) * 2.8 * s + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
			slab(p, Vector3(4.6, 0.6, 4.0), "glass", 0.0, beat(5.6, 0.0 if (s > 0.0) == (i % 2 == 0) else 0.5, 0.66))
			if s > 0.0:       # auf einer Seite bleiben: dort kommt immer der nächste
				mark(p)
	at = from + ahead() * (4.4 + n * 5.8) + Vector3(0, up, 0)
	stamp(at + ahead() * 1.4, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()


func grove(c: Vector3, r: float, n: int) -> void:
	for i in n:
		var a := yaw + 40.0 + i * 280.0 / n
		prop("tree", polar(c, r - 1.6, a), a, i % 5, 1.5)


func lay() -> void:
	floating = true
	wide = 4.4
	at = Vector3(0, 40, 0)
	start()
	giant("tree", off(330.0, -30.0, -34.0), 0.0, 2.6, {"leaf": Color(0.52, 0.66, 0.58)})
	giant("isle", off(70.0, 56.0, 8.0), 30.0, 1.4)
	giant("isle", off(170.0, -70.0, 14.0), 80.0, 1.8)
	prop("torii", off(4.0), 90.0, 6, 1.6)
	for s: float in [-1.0, 1.0]:
		prop("tree", off(9.0, s * 5.0), 0.0, 1, 1.5)
	walk(15.0, 10.0)
	wave_(3, 0.6)
	var c := arena(14.0, {"exit": 40.0})
	grove(c, 14.0, 5)
	wave_(5, 2.0)
	c = arena(14.0, {"exit": -58.0})
	for i in 4:
		disc(polar(c, 8.0, yaw + 45.0 + i * 90.0, 2.4), 2.2, 0.8, "disc", beat(8.0, 0.25 * i, 0.6))
	twin(4, 1.0)
	c = arena(14.0, {"exit": 46.0})
	perches(c, 14.0, 3, "rock")
	grove(c, 14.0, 4)
	# Die Wendeltreppe aus Licht
	var m := off(9.0)
	for i in 9:
		var p := polar(m, 5.4, yaw + 180.0 + i * 52.0, 1.6 * (i + 1.0))
		disc(p, 1.9, 0.7, "disc", beat(7.2, 1.0 - 0.12 * i, 0.7) if i % 3 != 2 else {})
		mark(p)
	giant("fall", m + Vector3(0, 32.0, 0), 0.0, 0.8, {"tall": 60.0, "wide": 5.0})
	at = m + ahead() * 9.4 + Vector3(0, 15.6, 0)
	stamp(at + ahead() * 1.4, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()
	c = arena(14.5, {"exit": -40.0})
	giant("tree", c + ahead(140.0) * 9.6, 0.0, 0.3, {"leaf": Color(0.52, 0.66, 0.58)})
	wave_(4, -1.6, "stump")
	c = arena(14.0, {"exit": 60.0})
	for i in 5:
		wall(polar(c, 7.0, yaw + i * 72.0), polar(c, 7.0, yaw + i * 72.0 + 40.0), 2.4, "stone", 0.7)
		works[-1].merge(beat(9.0, 0.2 * i, 0.55))
	stash(polar(c, 22.0, yaw + 130.0, 3.0))
	disc(polar(c, 22.0, yaw + 130.0, 3.0), 2.4, 2.4, "island")
	disc(polar(c, 17.6, yaw + 130.0, 1.4), 1.9, 0.7, "disc", beat(5.0, 0.0, 0.5))
	twin(5, 1.8)
	c = arena(14.0, {"exit": -36.0})
	grove(c, 14.0, 6)
	for i in 3:
		var p := off(6.6 + i * 9.0, 0.0, 1.0 * (i + 1.0))
		place("mover", {"at": p + ahead(90.0) * 3.4, "to": p - ahead(90.0) * 3.4, "period": 6.0, "phase": 0.4 * i, "size": Vector3(4.4, 0.6, 4.4), "look": "island"})
		mark(p)
	at = off(32.0, 0.0, 3.6)
	stamp(at + ahead() * 1.0, at + ahead() * 3.0, wide)
	at = off(2.4)
	mark()
	c = arena(14.5, {"exit": 48.0})
	perches(c, 14.5, 3, "rock")
	wave_(6, 3.0, "glass", 2.4)
	c = arena(14.0, {"exit": -30.0})
	for i in 6:
		prop("lantern", polar(c, 11.8, yaw + 30.0 + i * 60.0), 0.0, i)
	twin(3, 1.0)
	c = arena(14.0, {"exit": 0.0})
	grove(c, 14.0, 4)
	assert(arenas.size() == 9)
	gate({"look": "light", "h": 6.0})
	paved = 1.0
	bridge(16.0, {"look": "stone", "wide": 4.4, "up": 1.6})
	throne(20.0)
	for i in 7:
		prop("tree", polar(boss.at, 18.4, yaw + 40.0 + i * 47.0), 0.0, i % 5, 1.8)
	for i in 6:
		disc(polar(boss.at, 12.0, yaw + 30.0 + i * 60.0, 2.6), 2.2, 0.8, "disc", beat(9.0, i / 6.0, 0.5))
	giant("ring", boss.at + Vector3(0, 30.0, 0) + ahead() * 30.0, 180.0, 1.0, {"wide": 28.0})
