extends "res://data/world/stages/last_climb.gd"
## Die zweite Stufe: ein Hafen, der am Berg hängt. Schiffe liegen in Terrassen
## aus stehendem Wasser.


func _init() -> void:
	land_ = 1


func lay() -> void:
	wide = 4.2
	at = Vector3(0, 40, 0)
	edges("fall", "cliff")
	start()
	goal(off(240.0, -40.0, 100.0))
	walk(12.0, -10.0)
	giant("fall", off(14.0, -17.0, 16.0), 90.0, 1.0, {"tall": 26.0, "wide": 7.0})
	gap(34.0, 14.0, 16.0, 7.0)
	ship(off(16.0, 0.0, 0.6), Vector3(30.0, 9.0, 13.0), 4.0, [-0.3, 0.3])
	mark(off(4.6, 0.0, 0.6))
	mark(off(16.0, 0.0, 0.6))
	mark(off(26.0, 0.6, 0.6))
	at = off(35.0, 0.0, 2.0)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	var c := arena(14.5, {"exit": -40.0, "r": "fall", "l": "cliff"})
	litter(c, ["nets", "crates", "ropes"], 6, 7.0, 11.0)
	climb(7.0, {"look": "deck", "rise": 2.3})
	place("mover", {"at": off(6.0, 0.0, 0.0), "to": off(14.0, 0.0, 5.0), "period": 7.0, "size": Vector3(4.6, 0.4, 4.6), "look": "crane"})
	gap(20.0, 26.0, 14.0)
	mark(off(5.6))
	mark(off(14.0, 0.0, 5.0))
	at = off(20.6, 0.0, 5.4)
	stamp(at, off(2.0), 4.4)
	at = off(2.0)
	mark()
	c = arena(14.5, {"exit": 30.0, "r": "fall", "l": "cliff"})
	perches(c, 14.5, 3, "deck")
	fire_(polar(c, 9.6, yaw + 150.0))
	walk(8.0, 0.0, 0.6)
