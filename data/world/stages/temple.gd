extends Level
## Der Waldtempel am Morgen vor dem Riss: der Prolog (data/prologue_data.gd).
## Vom unteren Torii über Terrassen den Berg hinauf, Hof um Hof, bis zur
## obersten Plattform über den Wolken. Die Szenen kennen nur Wegmarken; pin()
## merkt sich, wo sie liegen.

## [Wegmarke, Ort]
var way: Array = []


func pin(s: float) -> void:
	way.append([s, at])
	mark()


## Ein Stück, auf dem die Wegmarken in echten Pixeln zählen, mit runden Höfen
## [Mitte, Halbmesser m].
func court(s0: float, s1: float, yards: Array, w := 5.0) -> void:
	for y: Array in yards:
		var c := off((y[0] - s0) * 0.02)
		stamp(c, c, y[1])
		for i in 5:
			var a := rad(-150.0 + 75.0 * i + 30.0)
			if absf(sin(a - rad())) > 0.55:
				prop("lantern", c + Vector3(cos(a), 0, sin(a)) * (y[1] - 1.3))
	stamp(at, off((s1 - s0) * 0.02), w)
	if way.is_empty() or way[-1][0] < s0:
		pin(s0)
	at = off((s1 - s0) * 0.02)
	pin(s1)


func door(i: int, s: float) -> void:
	pin(s)
	place("gate", {"w": 7.0, "h": 4.8, "lock": "scene%d" % i, "look": "wood"})


func lay() -> void:
	mood = "spring"
	region = 3
	edges("bank", "bank")
	paved = 1.0
	wide = 3.6
	start()
	pin(160.0)
	prop("torii", off(3.0), 90.0, 0, 1.7)
	walk(16.0, 18.0, 0.6)
	pin(540.0)
	walk(6.0)
	pin(640.0)
	stamp(off(1.0), off(1.0), 7.0)
	prop("temple", off(2.0, -9.5), 0.0, 1, 1.1)
	walk(5.0)
	pin(845.0)
	ledge(2.2)
	pin(862.0)
	edges("fall", "cliff")
	walk(14.0, -30.0, 0.4)
	pin(1140.0)
	walk(5.0)
	pin(1285.0)
	ledge(4.1)
	pin(1302.0)
	walk(10.0, -16.0)
	pin(1560.0)
	walk(4.0)
	pin(1715.0)
	stair(-3.6)
	pin(1930.0)
	walk(3.0)
	pin(2030.0)
	leap(5.4, 0.0, 24.0)
	pin(2275.0)
	walk(6.0)
	pin(2430.0)
	walk(4.0)
	door(0, 2600.0)
	edges("bank", "bank")
	walk(3.0)
	pin(2660.0)

	# Klinge und Faust: der Hof der Klingen
	court(2660.0, 3400.0, [[3040.0, 10.0]])
	door(1, 3400.0)
	walk(16.0, 30.0, 1.4)
	pin(3460.0)

	# Der Schnitt
	edges("fall", "cliff")
	court(3460.0, 4350.0, [[3900.0, 10.5]])
	door(2, 4350.0)
	walk(3.0)
	stair(4.0)
	pin(4410.0)

	# Der Strom: eine lange Galerie am Hang
	court(4410.0, 5150.0, [[4700.0, 8.0]], 4.6)
	door(3, 5150.0)
	walk(18.0, 36.0, 1.2)
	pin(5210.0)

	# Das Licht: ein Balkon über dem Tal, gegenüber die Felsnadel
	edges("fall", "cliff")
	court(5210.0, 5950.0, [[5560.0, 11.0]])
	door(4, 5950.0)
	walk(8.0, -20.0)
	tunnel(20.0, -40.0, 1.6)
	walk(4.0)
	pin(6010.0)

	# Der Schatten: der große Hof
	edges("bank", "bank")
	court(6010.0, 7750.0, [[7100.0, 15.0]])
	door(5, 7750.0)
	walk(4.0)
	stair(3.6)
	walk(8.0, 30.0)
	pin(7810.0)

	# Der Wille
	edges("cliff", "fall")
	court(7810.0, 9050.0, [[8420.0, 14.0]])
	door(6, 9050.0)
	walk(3.0)
	stair(5.0)
	walk(3.0)
	pin(9110.0)

	# Oben: der Übungskampf
	edges("fall", "fall")
	court(9110.0, 10330.0, [[9700.0, 15.5]], 4.0)
	prop("temple", off(2.0), 90.0, 3, 1.7)


## Eine Mauer quer über den Weg, oben geht es weiter.
func ledge(h: float) -> void:
	slab(off(1.8, 0, h), Vector3(3.4, h + 1.2, wide * 2.0 + 5.0), "stone")
	at = off(3.4, 0, h)
	stamp(at + ahead() * 0.8, at + ahead() * 2.0, wide)
	at += ahead() * 1.0
