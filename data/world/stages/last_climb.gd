extends Level
## Stage 20, der letzte Aufstieg. Ein Berg, der in fünf Ländern steht: auf
## jeder Stufe ein Wachfeuer, das wieder brennt, wenn der Platz genommen ist.
## Der Fuß liegt in Ascheheim, dort, wo alles begann.

var land_ := 0


func setup(n: int, seed_value: int, groups_: int) -> void:
	super(n, seed_value, groups_)
	region = land_


## Die Feuerschale der Stufe, wenn ihre letzte Gruppe gefallen ist.
func fire_(p: Vector3) -> void:
	place("beacon", {"at": p, "mark": land_, "after": arenas.size()})


## Weit oben leuchtet das Ziel, von jeder Stufe aus zu sehen.
func goal(p: Vector3) -> void:
	giant("tear", p, 180.0, 1.0, {"tall": 150.0, "hue": Color(1.0, 0.80, 0.45)})


func lay() -> void:
	mood = "ash"
	wide = 4.4
	at = Vector3(0, 10, 0)
	edges("fall", "cliff")
	start()
	goal(off(260.0, -40.0, 120.0))
	for i in 2:
		house(off(6.0 + i * 9.0, -9.6), off(6.0 + i * 9.0, 0.0), i * 4 + 1)
	place("fire", {"at": off(10.0, 2.6), "r": 1.6})
	walk(18.0, 16.0, 1.4)
	prop("torii", off(0.0), 90.0, 4, 1.8)
	stair(5.0, {"w": 6.0})
	hops(3, 2.8, {"look": "pillar", "size": 3.2, "up": 3.4, "deep": 26.0})
	paved = 0.8
	stair(4.0, {"w": 6.0})
	for i in count:
		var c := arena(15.0, {"exit": 30.0 if i == 0 else -40.0, "r": "fall", "l": "cliff"})
		litter(c, ["crates", "brazier", "pots"], 5, 8.0, 12.0)
		perches(c, 15.0, 2, "stone")
		if i < count - 1:
			climb(6.0)
		else:
			fire_(polar(c, 9.6, yaw + 150.0))
			stash(polar(c, 13.4, yaw - 110.0))
	walk(8.0, 0.0, 0.6)
