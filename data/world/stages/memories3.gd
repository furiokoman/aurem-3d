extends "res://data/world/stages/memories.gd"
## Der Sonnentempel, wie ihn die Mutter erzählte. Hier endet die Erinnerung,
## und jemand steht darin, der nie da war.


func setup(n: int, seed_value: int, groups_: int) -> void:
	super(n, seed_value, groups_)
	region = 2


func lay() -> void:
	wide = 4.4
	at = Vector3(0, 20, 0)
	edges("fall", "fall")
	paved = 0.8
	start()
	for i in 3:
		for s: float in [-1.0, 1.0]:
			post(off(4.0 + i * 7.0, s * 4.0, 6.0), 0.6, 7.0, "column")
	walk(20.0, 0.0, 0.6)
	var c := arena(14.5, {"exit": -40.0})
	for i in 5:
		post(polar(c, 10.4, yaw + 50.0 + i * 64.0, 1.4 + 1.2 * (i % 3)), 0.8, 3.6, "column")
	gap(26.0, 26.0, 16.0)
	flicker(4, 2.6, 2.6, "gold")
	c = arena(14.5, {"exit": 56.0})
	perches(c, 14.5, 3, "clay")
	stair(6.0, {"w": 7.0})
	bridge(20.0, {"look": "stone", "wide": 3.6, "deep": 26.0, "holes": [[0.2, 0.34], [0.62, 0.78]]})
	c = arena(14.5, {"exit": -30.0})
	litter(c, ["brazier", "sun_banner", "pots"], 6, 8.0, 12.0)
	stash(polar(c, 12.8, yaw + 100.0))
	gate({"look": "stone", "h": 6.0})
	stair(5.0, {"w": 8.0})
	throne(20.0, {"pave": 1.0})
	for i in 8:
		post(polar(boss.at, 18.6, yaw + 22.5 + i * 45.0, 6.0), 0.8, 7.0, "column")
	giant("tear", boss.at + ahead() * 66.0 + Vector3(0, 26.0, 0), 180.0, 1.0, {"tall": 84.0})
	giant("statue", boss.at + ahead(40.0) * 36.0 + Vector3(0, -8.0, 0), 210.0, 1.2, {"tint": Color(1.0, 0.84, 0.62)})
	giant("city", boss.at + ahead(-60.0) * 60.0 + Vector3(0, -14.0, 0), 0.0, 1.0)
