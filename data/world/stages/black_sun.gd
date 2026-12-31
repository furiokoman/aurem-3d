extends Level
## Stage 18, unter der Schwarzen Sonne. Öffnet sie ihr Auge, verbrennt, was
## nicht im Schatten steht. Zerbrochene Hallen, Bögen und Dächer geben ihn;
## der Weg ist eine Folge von Atemzügen zwischen zwei Blicken.


## Ein Dach auf vier Pfeilern.
func shade(p: Vector3, size := 5.6, h := 4.4) -> void:
	slab(p + Vector3(0, h, 0), Vector3(size, 0.7, size), "clay", rng.randf_range(-12.0, 12.0))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		post(p + ahead() * q.x * size * 0.42 + ahead(90.0) * q.y * size * 0.42 + Vector3(0, h - 0.7, 0), 0.42, h, "column")


## Eine Mauer, die Schatten wirft: quer zur Sonne.
func screen(p: Vector3, w := 5.0, h := 4.6) -> void:
	var side := Vector3(-0.3, 0, 0.55).normalized() * w * 0.5
	wall(p - side, p + side, h, "stone", 1.1)


func road(d: float, bend: float, up := 0.0) -> void:
	var n := int(d / 11.0)
	for i in n:
		walk(d / n, bend / n, up / n)
		if i % 2:
			screen(off(-3.0, -2.6), 4.6)
		else:
			shade(off(-4.0, 0.6), 5.0)


func court_(r: float, exit: float, how := {}) -> Vector3:
	paved = 0.8
	var c := arena(r, {"exit": exit}.merged(how))
	paved = 0.0
	for i in 3:
		shade(polar(c, r * 0.58, yaw + 60.0 + i * 120.0), 5.4)
	screen(polar(c, r * 0.72, yaw + 118.0), 5.0)
	return c


func lay() -> void:
	wide = 4.6
	at = Vector3(0, 30, 0)
	edges("slope", "bank")
	start()
	place("black_sun", {"at": Vector3(200, 0, 0), "r": 700.0})
	giant("statue", off(70.0, -34.0, -6.0), 90.0, 1.5, {"tint": Color(0.75, 0.62, 0.55)})
	giant("bones", off(120.0, 60.0, -20.0), 200.0, 1.5)
	shade(off(3.0), 6.0)
	road(34.0, 24.0, -2.0)
	court_(14.0, -40.0)
	edges("fall", "cliff")
	walk(6.0)
	bridge(26.0, {"look": "stone", "wide": 3.6, "deep": 28.0, "holes": [[0.45, 0.60]]})
	shade(off(-14.6, 0.0, 0.0), 4.4)
	court_(14.0, 56.0, {"r": "fall", "l": "cliff"})
	# Die eingestürzte Halle
	edges("wall", "wall")
	tunnel(20.0, -20.0, -1.0, {"look": "stone", "w": 4.6, "h": 6.0})
	walk(5.0)
	shade(off(0.0), 6.0)
	hops(4, 2.8, {"look": "pillar", "size": 3.2, "up": 2.0, "deep": 20.0, "side": 1.8})
	court_(14.0, 44.0)
	gate({"look": "stone", "h": 5.4})
	edges("cliff", "fall")
	road(33.0, -30.0, 2.0)
	court_(14.5, -52.0, {"r": "cliff", "l": "fall"})
	climb(7.0, {"look": "ledge", "rise": 2.4})
	shade(off(1.0), 5.0)
	walk(7.0)
	court_(14.0, 40.0, {"r": "cliff", "l": "fall"})
	giant("aqueduct", off(20.0, 26.0, -14.0), 0.0, 1.0, {"n": 6, "tall": 26.0})
	stash(off(-8.0, -13.0, 2.0))
	slab(off(-8.0, -13.0, 2.0), Vector3(3.6, 16.0, 3.6), "clay")
	# Der lange Steg: Schatten nur alle paar Schritte
	gap(40.0, 30.0, 16.0)
	for i in 6:
		var p := off(3.6 + i * 6.4, 1.0 * (1.0 if i % 2 else -1.0), 0.3 * i)
		slab(p, Vector3(4.6, 0.8, 4.6), "clay", 0.0, {"crumble": true} if i % 3 == 1 else {})
		mark(p)
		if i % 2 == 0:
			slab(p + Vector3(0, 4.6, 0), Vector3(4.8, 0.6, 4.8), "clay")
			post(p + ahead(90.0) * -2.0 + Vector3(0, 4.0, 0), 0.4, 4.0, "column")
	at = off(41.0, 0.0, 2.0)
	stamp(at, off(2.0), 4.6)
	at = off(2.0)
	mark()
	court_(14.0, -34.0, {"r": "fall", "l": "fall"})
	edges("fall", "bank")
	road(33.0, 34.0, 1.0)
	court_(14.5, 30.0, {"r": "fall", "l": "bank"})
	gate({"look": "wood"})
	stair(5.0, {"w": 7.0})
	court_(14.0, -30.0)
	stair(5.0, {"w": 7.0})
	court_(14.0, 0.0)
	assert(arenas.size() == 9)
	gate({"look": "stone", "h": 6.4})
	edges("fall", "fall")
	stair(6.0, {"w": 9.0})
	throne(20.5, {"pave": 1.0})
	for i in 4:
		shade(polar(boss.at, 13.0, yaw + 45.0 + i * 90.0), 5.0, 5.0)
	for i in 8:
		post(polar(boss.at, 19.0, yaw + 22.5 + i * 45.0, 7.0), 0.8, 8.0, "column")
	giant("ring", boss.at + ahead() * 54.0 + Vector3(0, 26.0, 0), 180.0, 1.3, {"wide": 28.0})
	giant("city", boss.at + ahead(-70.0) * 70.0 + Vector3(0, -20.0, 0), 0.0, 1.2)
