extends Level
## Stage 10, der Palast im Riss. Seine Säle bauen sich um: nach jeder
## besiegten Gruppe stehen andere Mauern, wachsen Galerien und Treppen aus dem
## Boden, bis hinauf zum Thron, der über allem schwebt.


## Bauten ab der Gruppe `from` (-1 = von Anfang an) bis zur Gruppe `to`.
func wing(id: String, from: int, to_: int) -> Dictionary:
	group(id, {"mode": "won", "from": from, "to": to_})
	return {"group": id}


func columns(c: Vector3, r: float, n: int, h: float) -> void:
	for i in n:
		post(polar(c, r, yaw + 360.0 * (i + 0.5) / n, h), 0.9, h + 1.0, "column")


func lay() -> void:
	floating = true
	paved = 1.0
	wide = 5.0
	at = Vector3(0, 40, 0)
	start()
	giant("ring", off(64.0, 0.0, 34.0), 180.0, 1.0, {"wide": 30.0})
	for s: float in [-1.0, 1.0]:
		giant("statue", off(30.0, s * 21.0, -10.0), 180.0 - 60.0 * s, 0.75)
	walk(16.0)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			post(off(-13.0 + i * 6.0, s * 5.0, 7.0), 0.6, 8.0, "column")
	bridge(18.0, {"look": "stone", "wide": 4.4, "up": 1.6})

	# Der erste Saal: drei Gruppen, drei Gestalten
	var r := 21.0
	var c := at + ahead() * (r * 0.9)
	stamp(c, c, r)
	stamp(at, c, 5.0)
	columns(c, r - 1.4, 14, 11.0)
	court(c, 15.0, {"bare": true})
	var g := wing("a0", -1, 0)
	for i in 4:
		var a := yaw + 45.0 + i * 90.0
		wall(polar(c, 5.0, a), polar(c, 12.0, a), 3.4, "hall", 0.7)
		works[-1].merge(g)
	g = wing("a1", 0, 1)
	for i in 6:
		var h := 1.6 + 1.1 * (i % 3)
		slab(polar(c, 9.5, yaw + 30.0 + i * 60.0, h), Vector3(4.6, h, 4.6), "floor", i * 60.0, g)
	disc(c + Vector3(0, 4.4, 0), 3.6, 4.4, "disc", g)
	court(c, 15.0, {"late": 0, "bare": true})
	g = wing("a2", 1, 2)
	for i in 10:
		slab(polar(c, 13.4, yaw + 36.0 * i, 3.6), Vector3(5.0, 0.6, 9.0), "floor", 36.0 * i, g)
	for i in 4:
		slab(polar(c, 8.2, yaw + 45.0 + 90.0 * i, 1.8), Vector3(3.4, 1.8, 3.4), "stone", 0.0, g)
	court(c, 15.0, {"late": 1, "bare": true})
	# Die Treppe hinauf erscheint, wenn der Saal still ist
	at = c + ahead() * (r * 0.84)
	mark()
	save("hall1")
	g = wing("up1", 2, -1)
	for i in 5:
		var p := off(4.6 + i * 4.4, 0.0, 1.8 * (i + 1.0))
		slab(p, Vector3(3.8, 0.8, 5.0), "glass", 0.0, g)
		mark(p)
	at = off(27.0, 0.0, 10.4)
	stamp(at, off(7.0), 5.0)
	mark(off(3.0))
	at = off(6.0)

	# Die Galerie: Spiegel der Regionen
	yaw += 50.0
	for i in 3:
		slab(off(4.4 + i * 6.4, 0.0, 0.3 * i), Vector3(5.2, 0.7, 5.6), "floor")
		mark(off(4.4 + i * 6.4, 0.0, 0.3 * i))
		wall(off(2.0 + i * 6.4, 2.8, 0.3 * i), off(6.8 + i * 6.4, 2.8, 0.3 * i), 3.6, "hall", 0.4)
	stash(off(10.6, -8.6, 1.4))
	disc(off(10.6, -8.6, 1.4), 2.4, 2.4, "island")
	at = off(22.0, 0.0, 1.0)
	stamp(at + ahead() * 1.5, off(3.0), 4.4)
	at = off(2.0)
	mark()
	c = arena(14.5, {"exit": -70.0})
	columns(c, 12.8, 9, 8.0)
	perches(c, 14.5, 3, "gold")

	# Der zweite Saal steht senkrecht: von Boden zu Boden nach oben
	gate({"look": "light"})
	bridge(15.0, {"look": "stone", "wide": 4.0})
	r = 19.0
	c = at + ahead() * (r * 0.9)
	stamp(c, c, r)
	stamp(at, c, 5.0)
	var base_ := arenas.size()
	court(c, 14.0, {"bare": true})
	columns(c, r - 1.2, 10, 24.0)
	g = wing("b1", base_, -1)
	for i in 5:
		var h := 1.9 * (i + 1.0)
		slab(polar(c, 13.0 - i * 0.5, yaw + 200.0 + i * 24.0, h), Vector3(4.4, 0.7, 4.0), "floor", 200.0 + i * 24.0 + 90.0, g)
	disc(c + Vector3(0, 11.0, 0), 11.0, 1.2, "disc", g)
	var low := tip
	for i in 5:
		mark(polar(c, 13.0 - i * 0.5, yaw + 200.0 + i * 24.0, 1.9 * (i + 1.0)))
	court(c + Vector3(0, 11.0, 0), 9.6, {"late": base_, "bare": true})
	g = wing("b2", base_ + 1, -1)
	for i in 4:
		slab(polar(c, 11.6, yaw + 20.0 + i * 30.0, 11.0 + 1.9 * (i + 1.0)), Vector3(4.0, 0.7, 4.0), "glass", 20.0 + i * 30.0 + 90.0, g)
	for i in 4:
		mark(polar(c, 11.6, yaw + 20.0 + i * 30.0, 11.0 + 1.9 * (i + 1.0)))
	low = low

	# Über den Dächern: die letzte Galerie
	at = polar(c, 20.0, yaw + 132.0, 20.4)
	yaw += 132.0
	stamp(at + ahead() * 2.0, at + ahead() * 4.0, 5.0)
	mark(at + ahead() * 2.0)
	at = off(4.0)
	walk(6.0, -40.0)
	c = arena(15.0, {"exit": -46.0})
	columns(c, 13.4, 8, 7.0)
	for i in 4:
		wall(polar(c, 6.0, yaw + 20.0 + i * 90.0), polar(c, 6.0, yaw + 60.0 + i * 90.0), 2.0, "hall", 0.6)
	assert(arenas.size() == 7)
	hops(3, 3.0, {"look": "disc", "size": 4.2, "up": 3.0, "thick": 1.0})
	c = arena(14.0, {"exit": 30.0})
	perches(c, 14.0, 3, "gold")
	gate({"look": "stone", "h": 7.0})
	stair(5.0, {"w": 8.0})
	throne(20.5, {"pave": 1.0})
	columns(boss.at, 19.0, 12, 9.0)
	giant("tear", boss.at + ahead() * 60.0 + Vector3(0, 26.0, 0), 180.0, 1.0, {"tall": 90.0})
	for s: float in [-1.0, 1.0]:
		giant("statue", boss.at + ahead(s * 34.0) * 34.0 + Vector3(0, -8.0, 0), 180.0 + s * 34.0, 1.2)
