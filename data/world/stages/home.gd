extends Level
## Das Dorf in Ascheheim, wie es wieder aufgebaut wird (data/village_data.gd):
## ein runder Platz um das Feuer, darüber die Terrasse mit dem Echostein,
## darunter der Mühlgrund, im Osten das Tor. Mit der Zeit kommen Häuser dazu.


func lay() -> void:
	mood = "spring"
	region = 0
	edges("meadow", "bank")
	var best := GameState.best_stage
	wide = 3.4
	at = Vector3(-34, 0, -4)
	start()
	mark(Vector3(-20, 0, -2))
	stamp(Vector3(-34, 0, -4), Vector3(-14, 0, 0), 3.4)
	# Der Platz
	stamp(Vector3.ZERO, Vector3.ZERO, 17.0, "", "", 0.7)
	mark(Vector3(-8, 0, 3))
	mark(Vector3(8, 0, 5))
	# Zum Tor
	stamp(Vector3(12, 0, 3), Vector3(36, 0, 6), 4.0, "meadow", "bank", 0.8)
	stamp(Vector3(17, 0, -8), Vector3(20, 0, 0), 7.0, "", "", 0.5)
	mark(Vector3(24, 0, 4))
	mark(Vector3(36, 0, 6))
	# Die Terrasse
	stamp(Vector3(-3, 3.5, -29), Vector3(6, 3.5, -29), 8.0, "bank", "bank", 0.6)
	works.append({"k": "ramp", "a": Vector3(1, 0, -14.5), "b": Vector3(1, 3.5, -21.3), "w": 5.0, "look": "stone"})
	stamp(Vector3(1, -0.5, -14.5), Vector3(1, 3.0, -21.3), 2.8)
	# Der Mühlgrund
	stamp(Vector3(6, -2.5, 28), Vector3(12, -2.5, 29), 6.0, "meadow", "bank", 0.2)
	works.append({"k": "ramp", "a": Vector3(5, -2.5, 21.5), "b": Vector3(5, 0, 15.5), "w": 4.0, "look": "stone"})
	stamp(Vector3(5, -3.0, 21.5), Vector3(5, -0.5, 15.5), 2.3)
	gaps.append([Vector3(-20, 0, 44), Vector3(34, 0, 40), 5.0, -5.4, -3.6])

	var mid := Vector3.ZERO
	prop("well", Vector3(-4.6, 0, 3.4), 0, 0)
	house(Vector3(-15.5, 0, -13), mid, 1)
	house(Vector3(-21, 0, 8), mid, 2)
	house(Vector3(-9, 0, 19), mid, 4)
	house(Vector3(14, 0, 19), mid, 5)
	if best >= 2:
		house(Vector3(9.5, 0, -17.5), mid, 7)
	if best >= 4:
		house(Vector3(27, 0, -9), Vector3(24, 0, 4), 0)
		house(Vector3(-28, 0, -13), Vector3(-26, 0, -3), 6)
	if best >= 6:
		house(Vector3(-13, 3.5, -31), Vector3(0, 3.5, -28), 8)
		prop("temple", Vector3(12.5, 3.5, -34), 0.0, 2, 1.0)
	if best >= 9:
		house(Vector3(27, 0, 14), Vector3(24, 0, 5), 3)
		house(Vector3(-30, 0, 5), Vector3(-26, 0, -3), 5)
	for a: Array in [[-24.0, -8.0, 40.0], [-24.5, 2.5, -10.0], [21.0, 9.5, 8.0], [28.0, 10.5, 8.0], [-3.0, 27.0, 0.0]]:
		prop("fence", Vector3(a[0], -2.5 if a[1] > 26.0 else 0.0, a[1]), a[2])
	for a: Array in [["cart", -12.5, 9.0], ["crates", 11.5, -11.0], ["pots", -7.5, -14.5], ["crates", 13.0, 10.5], ["lantern", -13.0, 2.0], ["lantern", 12.5, 0.5], ["lantern", 27.0, 0.6], ["pots", 6.0, 12.5]]:
		prop(a[0], Vector3(a[1], 0, a[2]), a[1] * 37.0)
	for a: Array in [[-3.5, -25.5], [5.8, -25.0]]:
		prop("lantern", Vector3(a[0], 3.5, a[1]))
