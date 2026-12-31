extends "res://data/world/stages/memories.gd"
## Die Bucht bei Ebbe: trockene Rümpfe, zwischen denen das Wasser steht wie
## ein Spiegel.


func setup(n: int, seed_value: int, groups_: int) -> void:
	super(n, seed_value, groups_)
	region = 1


func lay() -> void:
	wide = 4.2
	sea = 0.0
	at = Vector3(0, 3.4, 0)
	edges("sea", "sea")
	start()
	giant("lighthouse", off(120.0, 40.0, -1.0), 0.0, 1.2)
	walk(14.0, -14.0)
	var c := arena(14.5, {"exit": 40.0})
	litter(c, ["nets", "crates", "ropes", "boulder"], 6, 7.0, 11.0)
	ship(off(17.0, 0.0, 2.6), Vector3(32.0, 6.0, 12.0), 6.0, [-0.3, 0.3])
	mark(off(5.4, 0.0, 2.6))
	mark(off(17.0, 0.0, 2.6))
	mark(off(28.0, 1.0, 2.6))
	stash(off(17.0, 0.0, 9.4))
	slab(off(17.0, 0.0, 9.4), Vector3(3.0, 0.3, 3.0), "plank")
	slab(off(14.0, 2.4, 5.8), Vector3(2.4, 0.3, 2.4), "plank")
	seabed(off(14.0), off(24.0), 8.0, 7.0)
	at = off(34.0, 1.0, 2.0)
	for i in 3:
		var p := off(2.6 + i * 5.6, 1.4 * (1.0 if i % 2 else -1.0))
		slab(p, Vector3(3.6, 1.0, 3.6), "deck" if i == 1 else "glass", 0.0, {} if i == 1 else dream("raft%d" % i, 5.4, 0.5 * i, 0.66))
		mark(p)
	seabed(off(4.0), off(12.0), 8.0, 9.0)
	at = off(19.0)
	stamp(at, off(4.0), 4.4)
	at = off(3.0)
	mark()
	c = arena(14.5, {"exit": -50.0})
	perches(c, 14.5, 2, "rock")
	giant("aqueduct", c + ahead(150.0) * 34.0 + Vector3(0, -4.0, 0), 40.0, 0.9, {"n": 5, "tall": 18.0})
	hops(4, 2.8, {"look": "rock", "size": 3.2, "deep": 8.0, "side": 2.0})
	c = arena(14.5, {"exit": 0.0})
	litter(c, ["nets", "crates", "boulder"], 5, 7.0, 11.0)
	walk(8.0)
