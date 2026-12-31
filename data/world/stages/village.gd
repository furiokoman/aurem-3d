extends Level
## Stage 1, Ascheheim in der Nacht des Risses. Ein Tal in Flammen: vom Hügel
## hinunter ins Dorf, durch die Gasse, über die Dächer, über die Schlucht zur
## Mühle und die Tempelstufen hinauf zum Platz, über dem der Riss steht.


## Häuser zu beiden Seiten einer Gasse von hier `d` Meter weit.
func street(d: float, step := 10.0, away := 7.2) -> void:
	var i := 0
	var f := 2.0
	while f < d:
		for s: float in [-1.0, 1.0]:
			var c := off(f + rng.randf_range(-0.6, 0.6), s * (away + rng.randf_range(0.0, 0.8)))
			house(c, off(f, 0.0), i)
			i += 1
		f += step


func lay() -> void:
	mood = "ash"
	edges("slope", "bank")
	start()
	# Der Hügel über dem Tal: von hier sieht man alles brennen.
	prop("torii", off(5.0), 90.0, 2, 1.5)
	walk(16.0, -20.0, -0.6)
	prop("cart", off(1.0, 3.0), 30.0)
	save("hill")
	walk(18.0, 50.0, -3.6)
	hops(2, 2.0, {"look": "rock", "up": -0.6, "deep": 7.0, "size": 3.6})
	walk(14.0, -30.0, -2.6)

	# Die Dorfgasse
	edges("bank", "bank")
	paved = 0.8
	prop("gate", off(1.0))
	wide = 4.4
	street(27.0)
	walk(27.0, 0.0, -0.4)
	place("fire", {"at": off(-9.0, 3.4), "r": 1.8})
	var c := arena(13.0, {"exit": -58.0})
	for i in 7:
		var a := deg_to_rad(yaw + 58.0 + 35.0 + i * 45.0)
		var p := c + Vector3(cos(a), 0, sin(a)) * 17.5
		if absf(wrapf(rad_to_deg(a) - yaw, -180, 180)) > 28.0 and absf(wrapf(rad_to_deg(a) - yaw - 58.0 - 180.0, -180, 180)) > 28.0:
			house(p, c, i + 2)
	prop("well", c + Vector3(3.0, 0, -4.5))
	litter(c, ["crates", "pots", "cart"], 4, 8.0, 11.0)

	# Die Gasse brennt: über die Dächer
	walk(6.0)
	place("fire", {"at": off(6.0), "r": 4.2})
	place("fire", {"at": off(12.5, 1.0), "r": 3.6})
	save("lane")
	stamp(off(0), off(20.0), 4.4)
	var r := off(-1.5, -4.6)
	prop("crates", r + ahead() * -1.2, 20.0, 3, 1.5)
	slab(r + ahead() * 2.2 + Vector3(0, 1.9, 0), Vector3(3.2, 2.3, 3.4), "deck")
	mark(r + ahead() * 2.2 + Vector3(0, 1.9, 0))
	for i in 3:
		var q := off(5.0 + i * 8.4, -8.0 + 1.0 * (i % 2), 3.8 + 0.5 * i)
		slab(q, Vector3(6.4, 4.4 + 0.5 * i, 6.6), "roof", 0.0)
		mark(q)
	var top := off(21.8, -8.0, 4.8)
	stash(off(13.4, -13.0, 6.6))
	slab(off(13.4, -13.0, 6.6), Vector3(3.4, 7.2, 3.6), "roof")
	at = off(29.5, -6.0, 3.0)
	yaw += 12.0
	slab(at + Vector3(0, 0, 0), Vector3(5.0, 4.0, 5.0), "deck")
	mark()
	# Zurück auf den Boden, auf der oberen Straße: der Markt
	edges("fall", "bank")
	at = off(4.4, 0, -0.8)
	stamp(at, off(4.0), 4.0)
	mark()
	walk(5.0)
	c = arena(14.0, {"exit": 46.0, "r": "fall"})
	perches(c, 14.0, 3, "deck")
	for i in 4:
		house(c + Vector3(cos(rad(-150.0 + i * 34.0)), 0, sin(rad(-150.0 + i * 34.0))) * 18.5, c, i + 3)
	litter(c, ["crates", "pots", "sun_banner"], 5, 9.0, 12.0)

	# Die Schlucht: die Brücke bricht unter den Füßen
	gate({"look": "wood"})
	walk(5.0, 0.0, 0.0, 3.4)
	var from := at
	save("rim")
	gap(26.0, 24.0, 20.0, 22.0)
	for i in 6:
		slab(off(2.3 + i * 4.3, 0.0, 0.25 * sin(i * 1.6)), Vector3(3.7, 0.4, 2.8), "plank", rng.randf_range(-3.0, 3.0), {"crumble": true} if i % 2 == 1 else {})
		mark(off(2.3 + i * 4.3, 0.0, 0.25 * sin(i * 1.6)))
	for s: float in [-1.0, 1.0]:
		works.append({"k": "wall", "a": off(-0.6, s * 1.9), "b": off(0.4, s * 1.9), "h": 2.4, "thick": 0.4, "look": "wood"})
	at = off(26.6)
	edges("bank", "fall")
	stamp(at, off(2.0), 3.6)
	at = off(1.8)
	mark()
	# unter der Brücke: ein Sims mit einem Schatz
	var here := [at, yaw, tip]
	at = from
	yaw = here[1]
	slab(off(1.8, 4.6, -2.0), Vector3(3.6, 1.4, 2.4), "ledge")
	slab(off(6.2, 5.6, -3.8), Vector3(3.6, 1.6, 3.0), "ledge")
	stash(off(6.2, 5.6, -3.8))
	at = here[0]
	tip = here[2]

	# Der Mühlgrund
	walk(14.0, -34.0, -1.2)
	prop("warehouse", off(4.0, -11.0), 90.0, 2)
	c = arena(14.5, {"exit": -40.0})
	house(c + Vector3(cos(rad(150.0)), 0, sin(rad(150.0))) * 18.0, c, 6)
	litter(c, ["crates", "fence", "boulder", "cart"], 6, 8.0, 13.0)
	climb(4.4, {"look": "ledge"})
	walk(10.0, 24.0, 0.8)
	place("fire", {"at": off(-4.0, -2.6), "r": 1.6})

	# Die Tempelstufen
	edges("fall", "cliff")
	stair(5.0, {"w": 6.0})
	prop("torii", off(0.5), 90.0, 4, 1.7)
	walk(5.0)
	c = arena(15.0, {"exit": 30.0, "pave": 1.0})
	for i in 6:
		post(c + Vector3(cos(rad(20.0 + i * 60.0)), 0, sin(rad(20.0 + i * 60.0))) * 11.6 + Vector3(0, 2.2 + 1.4 * (i % 3), 0), 0.55, 5.0, "column")
	perches(c, 15.0, 2, "stone")
	prop("temple", c + Vector3(cos(rad(-130.0)), 0, sin(rad(-130.0))) * 19.0, 60.0, 3, 1.3)

	gate({"look": "stone", "h": 5.4})
	edges("cliff", "fall")
	walk(12.0, 26.0, 1.6)
	hops(3, 2.6, {"look": "pillar", "up": 1.8, "deep": 26.0})
	walk(8.0)
	stair(3.4, {"w": 7.0})
	edges("fall", "fall")
	throne(20.0, {"pave": 1.0})
	for i in 7:
		var a := rad(40.0 + i * 46.0)
		post(boss.at + Vector3(cos(a), 0, sin(a)) * 18.4 + Vector3(0, 1.4 + (i * 7 % 4) * 1.1, 0), 0.6, 6.0, "column")
	# Über dem Platz steht der Riss, davor wacht einer, der nie half.
	giant("tear", boss.at + ahead() * 78.0 + Vector3(0, 34, 0), 180.0, 1.0, {"tall": 86.0, "hue": Color(0.85, 0.30, 0.42)})
	giant("statue", boss.at + ahead(-24.0) * 36.0 + Vector3(0, -7, 0), 160.0, 1.15)
	giant("tower", boss.at + ahead(38.0) * 44.0 + Vector3(0, -14, 0), 0.0, 1.0, {"tall": 40.0})
	top = top
