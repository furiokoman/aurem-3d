extends Level
## Stage 13, der Turm der Sonne. Außen herum windet sich der Weg, neun
## Balkone hoch, bis man über der Wüste steht und die Welt sich krümmt. Auf
## der Spitze wartet der Herr des Turms.

const R := 15.0
const RISE := 8.0
const STEP := 76.0

var mid := Vector3.ZERO


func p_(i: float, r := R + 10.0, up := 0.0) -> Vector3:
	return polar(mid, r, -180.0 + STEP * i, 6.0 + RISE * i + up)


func lay() -> void:
	wide = 4.4
	edges("meadow", "meadow")
	mid = Vector3(96, 0, 0)
	at = Vector3(0, 2.0, 0)
	start()
	giant("bones", off(40.0, -46.0, -5.0), 60.0, 1.4)
	for s: float in [-1.0, 1.0]:
		giant("statue", off(34.0, s * 15.0, -2.0), -90.0 * s, 0.7, {"tint": Color(1.0, 0.84, 0.62)})
	paved = 0.7
	walk(40.0, 0.0, 0.6)
	# Der Graben um den Turm
	gaps.append([mid - Vector3(0.5, 0, 0), mid + Vector3(0.5, 0, 0), 46.0, -34.0, NAN])
	var n := 9
	var top := 6.0 + RISE * n + 3.0
	post(mid + Vector3(0, top - 1.0, 0), R, top + 40.0, "tower")
	bridge(96.0 - at.x - R - 20.6, {"look": "stone", "wide": 5.0, "up": p_(0).y - at.y - 0.4, "deep": 36.0, "w": 6.0})
	stamps.pop_back()      # drüben trägt der Balkon
	for i in n:
		var c := p_(i)
		var a := -180.0 + STEP * i
		yaw = a + 90.0
		disc(c, 10.4 if i % 2 else 11.0, 2.0)
		if i > 0:
			_way(i, c)
		court(c, 9.2)
		match i % 4:
			1:
				perches(c, 11.0, 2, "clay", 2.2)
			2:
				for k in 3:
					post(polar(c, 6.4, a + 60.0 + k * 120.0, 1.0 + 1.2 * k), 0.7, 3.4, "column")
			3:
				litter(c, ["pots", "crates", "sun_banner"], 4, 5.0, 8.5)
			0:
				prop("brazier", polar(c, 7.6, a + 60.0), 0.0)
				prop("brazier", polar(c, 7.6, a - 60.0), 0.0)
		if i in [3, 6]:
			place("gate", {"at": polar(mid, R + 8.0, a + 34.0, c.y - 0.0), "yaw": deg_to_rad(a + 124.0), "w": 6.0, "h": 4.6, "after": i + 1, "look": "wood"})
	# Hinauf auf die Spitze
	var last := p_(n - 1)
	yaw = -180.0 + STEP * (n - 1) + 90.0
	place("wind", {"at": polar(mid, R + 6.5, -180.0 + STEP * (n - 0.62), last.y - 4.0), "r": 3.4, "h": 22.0})
	mark(polar(mid, R + 7.0, -180.0 + STEP * (n - 0.62), last.y + 4.0))
	for i in 3:
		var q := polar(mid, R + 8.6, -180.0 + STEP * (n - 0.42 + i * 0.26), last.y + 3.0 * (i + 1.0))
		slab(q, Vector3(4.0, 1.0, 4.6), "clay", -180.0 + STEP * (n - 0.42 + i * 0.26) + 90.0 - yaw)
		mark(q)
	var b := mid + Vector3(0, top, 0)
	disc(b, 21.0, 3.0)
	at = polar(b, 18.0, -180.0 + STEP * (n + 0.36))
	mark()
	yaw = rad_to_deg(atan2(b.z - at.z, b.x - at.x))
	mark(b)
	boss = {"at": b, "r": 18.5, "yaw": yaw}
	for i in 6:
		post(polar(b, 19.4, yaw + 30.0 + i * 50.0, 4.6), 0.7, 5.4, "column")
	giant("ring", b + ahead() * 52.0 + Vector3(0, 20.0, 0), 180.0, 1.0, {"wide": 26.0, "tint": Color(1.0, 0.84, 0.62)})
	for z: float in [-64.0, 64.0]:
		stamp(Vector3(178, 1, z), Vector3(178, 1, z), 6.0)
	stash(p_(4.5, R + 17.5, 2.0))
	disc(p_(4.5, R + 17.5, 2.0), 2.4, 2.4, "disc")
	giant("city", Vector3(250, -14, 120), 0.0, 1.7, {"n": 34, "tall": 30.0})
	giant("tower", Vector3(190, -14, -110), 0.0, 1.2, {"tall": 44.0})
	giant("sword", Vector3(20, -10, 110), 40.0, 1.6, {"lean": 0.2})


## Von Balkon zu Balkon, jedes Mal anders.
func _way(i: int, c: Vector3) -> void:
	var a0 := i - 1 + 0.40
	var from := p_(i - 1)
	match i % 4:
		1, 3:
			# Stufen aus der Wand
			var n := 5
			for k in n:
				var t := (k + 1.0) / (n + 1.0)
				var q := polar(mid, R + 3.4, -180.0 + STEP * (a0 + 0.24 * (k - 0.3) * 0.55), from.y + RISE * t)
				slab(q, Vector3(3.8, 0.8, 4.6), "clay", -180.0 + STEP * (a0 + 0.13 * k) + 90.0 - yaw, {"crumble": true} if i % 4 == 3 and k % 2 else {})
				mark(q)
		2:
			# Eine Gondel, die an der Wand hinaufzieht
			var q0 := polar(mid, R + 12.0, -180.0 + STEP * a0, from.y + 0.2)
			var q1 := polar(mid, R + 12.0, -180.0 + STEP * (i - 0.42), c.y + 0.2)
			place("mover", {"at": q0, "to": q1, "period": 8.0, "phase": 0.2 * i, "size": Vector3(4.4, 0.4, 4.4), "look": "crane"})
			mark(q0)
			mark(q1)
		0:
			# Aufwind durch einen gesprengten Balkon
			var w := polar(mid, R + 8.0, -180.0 + STEP * (i - 0.5), from.y - 2.0)
			place("wind", {"at": w, "r": 3.6, "h": 13.0})
			slab(polar(mid, R + 2.6, -180.0 + STEP * (i - 0.5), from.y + 4.6), Vector3(4.6, 0.8, 4.0), "clay", -180.0 + STEP * (i - 0.5) + 90.0 - yaw)
			mark(w + Vector3(0, 6.6, 0))
	tip = tip
