extends Level
## Stage 11, das Kloster der Meister. Neun Höfe liegen den Berg hinauf, in
## sechs davon gilt eine eigene Regel: wer in der Luft kämpft, im Kreis aus
## Licht, wer stillsteht … Die große Pagode darüber ist von überall zu sehen.

const RULES := ["air", "circle", "combo", "calm", "thunder", "swift"]


## Ein Hof: Mauern mit Lücken, Laternen, die Tafel seiner Prüfung.
func yard(r: float, exit: float, rule := "", how := {}) -> Vector3:
	paved = 1.0
	var k := arenas.size()
	var c := arena(r, {"exit": exit, "bare": rule != ""}.merged(how))
	if rule:
		place("trial", {"at": c, "r": r, "rule": rule, "after": k, "yaw": rad()})
	var n := int(TAU * r / 6.0)
	for i in n:
		var a := 360.0 * i / n
		if absf(wrapf(a - yaw, -180, 180)) < 24.0 or absf(wrapf(a - yaw + exit - 180.0, -180, 180)) < 24.0:
			continue
		wall(polar(c, r - 0.2, a - 170.0 / n), polar(c, r - 0.2, a + 170.0 / n), 2.0, "hall" if k % 2 else "stone", 0.6)
	for s: float in [-1.0, 1.0]:
		prop("lantern", polar(c, r - 2.4, yaw + s * 24.0), 0.0, k, 1.2)
	return c


func lay() -> void:
	at = Vector3(0, 4, 0)
	wide = 3.8
	edges("fall", "bank")
	start()
	giant("pagoda", off(190.0, -40.0, 44.0), 0.0, 2.1, {"tiers": 7})
	prop("torii", off(4.0), 90.0, 1, 1.9)
	walk(14.0, 12.0, 0.6)
	stair(4.4, {"w": 6.0})
	edges("fall", "cliff")
	yard(14.0, 34.0)
	stair(6.0, {"w": 5.0})
	var c := yard(13.5, -58.0, RULES[0])
	for i in 4:
		slab(polar(c, 8.0, yaw + 45.0 + i * 90.0, 2.6), Vector3(3.4, 0.5, 3.4), "floor")
	# Der Steinwald: Pfähle, auf denen die Schüler das Stehen lernen
	gate({"look": "wood"})
	hops(6, 2.4, {"look": "pillar", "size": 2.2, "up": 5.0, "deep": 26.0, "side": 2.2, "w": 15.0})
	walk(4.0)
	yard(14.0, 62.0, RULES[1])
	edges("cliff", "fall")
	walk(8.0, 0.0, 1.0)
	climb(7.0, {"look": "ledge", "rise": 2.4})
	c = yard(14.0, -30.0, RULES[2])
	prop("temple", polar(c, 19.6, yaw + 120.0), 0.0, 2, 1.2)
	gate({"look": "wood"})
	bridge(26.0, {"look": "rope", "wide": 2.4, "up": 2.0, "deep": 34.0})
	walk(5.0)
	giant("fall", off(-20.0, -24.0, 8.0), 90.0, 1.0, {"tall": 34.0, "wide": 8.0})
	c = yard(13.5, 46.0)
	for i in 3:
		slab(polar(c, 8.6, yaw + 60.0 + i * 120.0, 2.3), Vector3(3.8, 2.8, 3.8), "stone", 0.0, {"perch": true})
	save("mid")

	# Die Wand der tausend Stufen
	edges("cliff", "fall")
	stair(7.0, {"w": 5.0})
	c = yard(13.5, -64.0, RULES[3])
	gate({"look": "wood"})
	edges("fall", "cliff")
	for i in 5:
		var p := off(3.0 + i * 5.0, 0.8 * sin(i * 2.0), 1.1 * (i + 1.0))
		slab(p, Vector3(3.8, 0.4, 3.4), "plank", 0.0, {"crumble": true} if i % 2 else {})
		mark(p)
	gap(27.0, 30.0, 14.0)
	at = off(27.0, 0.0, 6.0)
	stamp(at, off(2.0), 4.0)
	at = off(2.0)
	mark()
	c = yard(14.5, 52.0, RULES[4])
	edges("cliff", "fall")
	walk(8.0, 0.0, 0.8)
	hops(2, 3.0, {"look": "rock", "size": 3.6, "up": 2.0, "deep": 24.0})
	stair(5.0, {"w": 6.0})
	c = yard(14.0, -28.0, RULES[5])
	perches(c, 14.0, 3, "stone")
	gate({"look": "stone", "h": 6.0})
	edges("fall", "fall")
	stair(7.0, {"w": 8.0})
	c = yard(14.5, 0.0)
	litter(c, ["lantern", "brazier", "torii"], 6, 7.0, 11.0)
	assert(arenas.size() == 9)
	gate({"look": "stone", "h": 6.4})
	stair(5.0, {"w": 9.0})
	throne(20.0, {"pave": 1.0})
	for i in 8:
		post(polar(boss.at, 18.6, yaw + 22.5 + i * 45.0, 5.4), 0.7, 6.4, "column")
	giant("statue", boss.at + ahead(52.0) * 34.0 + Vector3(0, -10.0, 0), 220.0, 1.2)
	giant("statue", boss.at + ahead(-52.0) * 34.0 + Vector3(0, -10.0, 0), 140.0, 1.2)
	back("mid")
	stash(off(-12.0, 16.6, 1.8))
	slab(off(-12.0, 16.6, 1.8), Vector3(3.4, 20.0, 3.4), "stone")
