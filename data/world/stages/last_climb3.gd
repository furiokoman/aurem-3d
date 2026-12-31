extends "res://data/world/stages/last_climb.gd"
## Die dritte Stufe: Mauern der Sonnenfeste, vom Berg emporgehoben. Felsen
## rollen den Aufgang herunter.


func _init() -> void:
	land_ = 2


func lay() -> void:
	wide = 4.6
	at = Vector3(0, 70, 0)
	paved = 0.8
	edges("cliff", "fall")
	start()
	goal(off(220.0, 40.0, 84.0))
	giant("city", off(40.0, -80.0, -40.0), 0.0, 1.2)
	var from := 0
	walk(30.0, 0.0, 5.0)
	var way := []
	for i in range(nodes.size() - 1, from - 1, -1):
		way.append(nodes[i])
	place("boulders", {"at": off(-15.0), "way": way, "until": 1})
	for i in 2:
		stamps.append([off(-8.0 - i * 12.0, 6.6), off(-8.0 - i * 12.0, 7.4), 2.0, EDGES.cliff, EDGES.cliff, 0.0])
	var c := arena(14.5, {"exit": 40.0, "r": "cliff", "l": "fall"})
	for i in 4:
		post(polar(c, 9.0, yaw + 45.0 + i * 90.0, 4.0), 0.7, 5.0, "column")
	bridge(22.0, {"look": "stone", "wide": 3.6, "up": 2.0, "deep": 34.0, "holes": [[0.24, 0.36], [0.66, 0.78]]})
	stair(7.0, {"w": 6.0})
	c = arena(14.5, {"exit": -30.0, "r": "cliff", "l": "fall"})
	perches(c, 14.5, 3, "clay")
	fire_(polar(c, 9.6, yaw + 150.0))
	stash(polar(c, 13.0, yaw + 100.0))
	walk(8.0, 0.0, 0.6)
