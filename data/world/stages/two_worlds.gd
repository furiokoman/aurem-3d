extends Level
## Stage 15, zwei Welten am selben Ort. Ein Schlag gegen einen Kristall dreht
## die eine in die andere: wo eben noch nichts war, steht jetzt eine Brücke.
## Gold gehört der einen, Violett der anderen.


func side_(n: int) -> Dictionary:
	var id := "w%d_%d" % [n, places.size() + works.size()]
	group(id, {"mode": "world", "side": n})
	return {"group": id}


func crystal(p: Vector3) -> void:
	thing("shift", p)


## Wechselnde Tritte: mal die eine Welt, mal die andere, dazwischen Kristalle.
func weave(n: int, up: float) -> void:
	var from := at
	for i in n:
		var p := from + ahead() * (4.4 + i * 6.4) + ahead(90.0) * (1.8 if i % 2 else -1.8) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		if i % 2 == 0:
			slab(p, Vector3(4.6, 0.7, 4.4), "gold" if i % 4 == 0 else "glass", 0.0, side_(0 if i % 4 == 0 else 1))
		else:
			disc(p, 2.7, 2.6, "island")
			crystal(p + ahead(90.0) * 1.2)
		mark(p)
	at = from + ahead() * (4.4 + n * 6.4) + Vector3(0, up, 0)
	stamp(at + ahead() * 1.0, at + ahead() * 3.0, wide)
	at += ahead() * 2.0
	mark()


func lay() -> void:
	floating = true
	wide = 4.4
	at = Vector3(0, 40, 0)
	start()
	place("two_worlds", {"at": at})
	giant("ring", off(140.0, 36.0, 10.0), 160.0, 2.0, {"wide": 26.0})
	walk(14.0, 12.0)
	crystal(off(-2.0, 2.6))
	weave(3, 0.8)
	var c := arena(14.0, {"exit": 40.0})
	for i in 4:
		disc(polar(c, 8.6, yaw + 45.0 + i * 90.0, 2.2), 2.0, 2.2, "disc", side_(i % 2))
	crystal(c)
	weave(5, 2.4)
	c = arena(14.0, {"exit": -68.0})
	for i in 6:
		wall(polar(c, 7.0, yaw + i * 60.0), polar(c, 7.0, yaw + i * 60.0 + 38.0), 2.6, "stone", 0.7)
		works[-1].merge(side_(i % 2))
	crystal(polar(c, 3.0, yaw + 180.0))
	# Zwei Brücken übereinander, nie beide
	works.append({"k": "bridge", "a": at, "b": off(12.0, 0.0, 1.6), "w": 3.4, "look": "stone", "holes": []}.merged(side_(0)))
	works.append({"k": "bridge", "a": off(12.0, 0.0, 1.6), "b": off(24.0, 0.0, 3.0), "w": 3.4, "look": "stone", "holes": []}.merged(side_(1)))
	disc(off(12.0, 0.0, 1.7), 2.8, 2.6, "disc")
	crystal(off(12.0, 1.6, 1.7))
	mark(off(12.0, 0.0, 1.7))
	at = off(24.4, 0.0, 3.0)
	stamp(at, off(3.0), 4.4)
	at = off(2.4)
	mark()
	c = arena(14.5, {"exit": 50.0})
	perches(c, 14.5, 3, "stone")
	giant("isle", c + ahead(-120.0) * 48.0 + Vector3(0, 8.0, 0), 60.0, 1.2, {"leaf": Color(0.50, 0.32, 0.70)})
	hops(3, 3.0, {"look": "island", "size": 3.6, "up": 2.0})
	c = arena(14.0, {"exit": 30.0})
	crystal(c)
	for i in 3:
		slab(polar(c, 8.0, yaw + 60.0 + i * 120.0, 3.4), Vector3(5.0, 3.4, 5.0), "gold", 0.0, side_(0))
		slab(polar(c, 8.0, yaw + i * 120.0 + 8.0, 2.0), Vector3(5.0, 2.0, 5.0), "glass", 0.0, side_(1))

	# Der Turm aus zwei Hälften: hinauf, Welt um Welt
	walk(8.0)
	var base_ := off(8.0)
	for i in 8:
		var p := polar(base_, 5.6, yaw + 180.0 + i * 74.0, 1.7 * (i + 1.0))
		if i % 3 == 2:
			disc(p, 2.4, 2.2, "disc")
			crystal(polar(base_, 7.0, yaw + 180.0 + i * 74.0, 1.7 * (i + 1.0)))
		else:
			disc(p, 2.2, 1.2, "disc", side_(0 if i % 3 == 0 else 1))
		mark(p)
	giant("tower", base_ + Vector3(0, -10.0, 0), 0.0, 0.5, {"tall": 50.0, "lit": false})
	at = off(20.0, 0.0, 15.0)
	disc(off(-6.0, -1.0, -0.4), 2.6, 1.8, "disc")
	mark(off(-6.0, -1.0, -0.4))
	stamp(at, off(4.0), 4.6)
	mark(off(1.0))
	at = off(3.0)
	c = arena(14.0, {"exit": -56.0})
	litter(c, ["column", "crystals"], 5, 7.0, 11.0)
	weave(3, -2.0)
	c = arena(14.5, {"exit": 36.0})
	crystal(polar(c, 4.0, yaw + 90.0))
	for i in 8:
		post(polar(c, 10.6, yaw + 22.0 + i * 45.0, 5.0), 0.8, 5.6, "column", side_(i % 2))
	stash(polar(c, 20.0, yaw + 120.0, 2.0))
	disc(polar(c, 20.0, yaw + 120.0, 2.0), 2.4, 2.4, "disc", side_(1))
	weave(3, 1.6)
	c = arena(14.0, {"exit": -34.0})
	perches(c, 14.0, 3, "stone")
	leap(5.0, 1.0)
	c = arena(14.0, {"exit": 20.0})
	crystal(c)
	for i in 6:
		wall(polar(c, 8.0, yaw + i * 60.0), polar(c, 8.0, yaw + i * 60.0 + 34.0), 2.2, "stone", 0.7)
		works[-1].merge(side_((i + 1) % 2))
	leap(5.0, 1.6)
	c = arena(14.0, {"exit": 0.0})
	perches(c, 14.0, 2, "gold")
	assert(arenas.size() == 9)
	gate({"look": "light", "h": 6.0})
	stair(4.0, {"w": 8.0})
	throne(20.0, {"pave": 1.0})
	for i in 6:
		post(polar(boss.at, 18.4, yaw + 30.0 + i * 60.0, 6.0), 0.9, 7.0, "column", side_(i % 2))
	giant("tear", boss.at + ahead(20.0) * 62.0 + Vector3(0, 24.0, 0), 200.0, 1.0, {"tall": 80.0, "hue": Color(1.0, 0.70, 0.30)})
	giant("tear", boss.at + ahead(-20.0) * 62.0 + Vector3(0, 24.0, 0), 160.0, 1.0, {"tall": 80.0})
