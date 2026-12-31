extends "res://data/world/stages/last_climb.gd"
## Die vierte Stufe: der Wald, der am Hang gegen den Wind steht.


func _init() -> void:
	land_ = 3


func lay() -> void:
	wide = 4.2
	at = Vector3(0, 100, 0)
	edges("fall", "bank")
	start()
	goal(off(200.0, -30.0, 70.0))
	walk(12.0, 14.0, 1.0)
	place("wind", {"at": off(14.0), "r": 24.0, "push": 190.0, "beat": 5.0, "yaw": rad(90.0)})
	hops(5, 2.6, {"look": "stump", "size": 3.2, "up": 6.0, "deep": 28.0, "side": 1.8})
	var c := arena(14.5, {"exit": 44.0, "r": "fall", "l": "cliff"})
	for i in 5:
		prop("lantern", polar(c, 11.6, yaw + 40.0 + i * 64.0), 0.0, i)
	giant("fall", c + ahead(-140.0) * 21.0 + Vector3(0, 22.0, 0), 40.0, 1.0, {"tall": 23.0, "wide": 7.0})
	edges("cliff", "fall")
	tunnel(18.0, -20.0, 3.0, {"look": "cave"})
	climb(7.0, {"look": "ledge", "rise": 2.4})
	c = arena(14.5, {"exit": -36.0, "r": "cliff", "l": "fall"})
	perches(c, 14.5, 3, "rock")
	fire_(polar(c, 9.6, yaw + 150.0))
	giant("tree", c + ahead(100.0) * 36.0 + Vector3(0, 0.0, 0), 0.0, 0.8)
	walk(8.0, 0.0, 0.6)
