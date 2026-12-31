extends Level
## Stage 7, der ertrunkene Turm. Ein Trichter aus Fels, in der Mitte ein Turm,
## von allen Seiten stürzt das Meer hinein. Mit jeder besiegten Gruppe steigt
## das Wasser und trägt einen eine Windung höher.

const RISE := 5.4
const STEP := 66.0


func spot(i: float) -> Vector3:
	return polar(Vector3.ZERO, 31.0 + 5.6 * i, -90.0 + STEP * i, 3.0 + RISE * i)


func face(p: Vector3) -> void:
	yaw = rad_to_deg(atan2(p.z - at.z, p.x - at.x))


func lay() -> void:
	wide = 3.8
	edges("bank", "wall")
	# Der Weg läuft im Kreis: rechts geht es zum Wasser hinab, links steht die Wand.
	at = spot(-0.62)
	yaw = STEP * -0.62
	stamp(at, at, 6.0, "meadow", "wall")
	mark()
	stamps.append([Vector3(-6, -5, 0), Vector3(6, -5, 0), 20.0, EDGES.bank, EDGES.bank, 0.0])
	giant("tower", Vector3(0, -4, 0), 0.0, 1.7, {"tall": 34.0, "wide": 5.2})
	place("water", {"at": Vector3(0, -3.6, 0), "r": 75.0, "levels": _levels()})
	for i in count:
		var p := spot(i)
		face(p)
		_way(i, p)
		face(p)
		_rest(p)
		var turn_ := STEP * 0.5
		var r := 11.6 + 0.4 * (i % 3)
		stamp(p, p, r, "bank", "wall", 0.55)
		var here := at
		court(p, r - 0.8)
		yaw = STEP * i
		match i % 3:
			0:
				litter(p, ["boulder", "nets", "crates"], 5, 6.0, 10.0)
			1:
				perches(p, r, 2, "rock")
			2:
				for k in 4:
					post(polar(p, 7.4, k * 90.0 + 30.0, 1.0 + 1.1 * (k % 3)), 0.7, 3.2, "column")
		at = p + ahead(turn_ * 0.5) * (r * 0.9)
		mark()
		here = here
	# Oben am Rand
	face(spot(count) * Vector3(1.05, 1, 1.05))
	yaw -= 46.0
	at = nodes[arenas[-1].node] + ahead() * 9.0
	gate({"look": "iron", "h": 5.0})
	edges("cliff", "cliff")
	stair(5.0, {"w": 6.0})
	walk(12.0, -12.0)
	edges("fall", "fall")
	throne(20.0, {"pave": 0.9})
	for i in 5:
		prop("harbor_lamp", polar(boss.at, 17.4, yaw + 40.0 + i * 62.0), 0.0)
	giant("ring", boss.at + ahead() * 46.0 + Vector3(0, 16.0, 0), 180.0, 1.0, {"wide": 22.0})
	for i in 6:
		var a := -60.0 + i * 61.0
		giant("fall", polar(Vector3.ZERO, 57.0 + 5.0 * i, a, 22.0 + RISE * i * 0.9), a + 180.0 - yaw, 1.0, {"tall": 26.0 + 3.0 * i, "wide": 9.0})
	stash(polar(Vector3.ZERO, 7.0, 40.0, 0.0) + Vector3(0, 14.0, 0))
	for i in 5:
		disc(polar(Vector3.ZERO, 11.5, 40.0 + i * 50.0, 2.0 + 2.8 * i), 1.8, 1.0, "pillar")
	disc(polar(Vector3.ZERO, 7.0, 40.0, 14.0), 2.4, 1.0, "pillar")


## Was bis zum nächsten Platz noch fehlt: ein Pfad an der Wand entlang.
func _rest(p: Vector3) -> void:
	var d := Vector2(p.x - at.x, p.z - at.z).length() - 11.0
	if d < 1.0:
		return
	if d > 14.0:
		for i in int(d / 9.0):
			prop("harbor_lamp" if i % 2 else "nets", off(4.0 + i * 9.0, -2.9), 0.0, i)
			post(off(8.0 + i * 9.0, 2.7, 1.2 + 0.7 * (i % 2)), 0.9, 4.0, "rock")
	walk(d, 0.0, p.y - at.y)


func _levels() -> Array:
	var out := [0.0]
	for i in count:
		out.append(3.6 + 3.0 + RISE * i + 1.6)
	return out


## Jede Windung anders: Tritte, Treppe, Wrack, Absätze.
func _way(i: int, p: Vector3) -> void:
	if i == 0:
		at += ahead() * 1.0
		return
	var d := Vector2(p.x - at.x, p.z - at.z).length() - 11.0
	var up := p.y - at.y
	match i % 4:
		1:
			hops(3, (d - 2.0 - 3 * 3.4) / 4.0, {"look": "rock", "up": up, "deep": 9.0, "size": 3.4, "w": 6.0, "side": 1.2})
		2:
			stair(up, {"w": 4.4, "run": minf(1.8, (d - 2.0) / up)})
		3:
			climb(up, {"look": "ledge", "run": (d - 2.0) / 2.6, "side": 1.0, "rise": 2.0})
		0:
			var a := at
			var b := at + ahead() * (d - 1.0) + Vector3(0, up, 0)
			gap(d, 8.0, 6.0)
			for k in 4:
				var q := a.lerp(b, (k + 0.6) / 4.4) + ahead(90.0) * (0.8 if k % 2 else -0.8)
				slab(q, Vector3((d / 4.4) * 0.72, 0.5, 3.2), "plank", rng.randf_range(-8.0, 8.0))
				mark(q)
			at = b
			stamp(at, at + ahead(), wide)
			mark()
