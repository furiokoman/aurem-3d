extends "res://data/world/stages/last_climb.gd"
## Die letzte Stufe: der Gipfel, schon halb im Himmel. Hier wartet er.


func _init() -> void:
	land_ = 4


func lay() -> void:
	floating = true
	wide = 4.6
	at = Vector3(0, 140, 0)
	start()
	walk(12.0)
	for i in 4:
		var p := off(4.8 + i * 6.2, 2.0 * (1.0 if i % 2 else -1.0), 1.4 * (i + 1.0))
		disc(p, 2.3, 3.0, "island")
		mark(p)
	at = off(29.0, 0.0, 7.0)
	stamp(at + ahead(), at + ahead() * 3.0, wide)
	at = off(2.4)
	mark()
	paved = 0.8
	var c := arena(15.0, {"exit": 40.0})
	for i in 5:
		post(polar(c, 10.6, yaw + 50.0 + i * 64.0, 1.4 + 1.2 * (i % 3)), 0.8, 4.0, "column")
	bridge(20.0, {"look": "stone", "wide": 4.0, "up": 3.0, "holes": [[0.42, 0.58]]})
	c = arena(15.0, {"exit": -40.0})
	perches(c, 15.0, 3, "stone")
	fire_(polar(c, 9.6, yaw + 150.0))
	stash(polar(c, 13.4, yaw + 90.0))
	gate({"look": "stone", "h": 7.0})
	paved = 1.0
	stair(8.0, {"w": 9.0})
	throne(21.0)
	# Fünf Feuer rings um den letzten Platz
	for i in 5:
		giant("statue", polar(boss.at, 38.0, yaw - 80.0 + i * 40.0, -16.0), 180.0 - 80.0 + i * 40.0, 1.3)
	for i in 10:
		post(polar(boss.at, 19.6, yaw + 18.0 + i * 36.0, 7.0), 0.8, 8.0, "column")
	goal(boss.at + ahead() * 90.0 + Vector3(0, 40.0, 0))
	giant("ring", boss.at + Vector3(0, 44.0, 0), 0.0, 1.4, {"wide": 30.0})
