extends SceneTree
## Prüft Karten ohne Bild: Ist jede Verbindung des Wegs zu springen, liegt
## unter jedem Punkt ein Boden, stehen die Arenen auf ebenem Grund? Und malt
## sie von oben (OUT=Ordner, je Stage ein Bild).
##   STAGES=1,2,5 OUT=/tmp/x godot --headless --script tools/map_check.gd
## Was der Spieler kann, steht in data/world/level.gd.

const UP := 5.3 + 1.6            # doppelter Sprung und an der Kante hochziehen
const FAR := 10.5
var _n := 0
var _i := 0
var _list := []
var _host: Node3D
var _bad := 0
var _movers := []
var MG: GDScript
var SO: GDScript


func _process(_d: float) -> bool:
	_n += 1
	if _n == 1:
		MG = load("res://data/map_gen.gd")
		SO = load("res://scripts/deep/solid.gd")
		for s in (OS.get_environment("STAGES") if OS.get_environment("STAGES") else "1").split(","):
			_list.append(int(s))
		return false
	if _n % 3 == 2:
		if _i >= _list.size():
			print("FEHLER: %d" % _bad)
			quit(1 if _bad else 0)
			return false
		_put(_list[_i])
	elif _n % 3 == 1:
		_check(_list[_i])
		_i += 1
	return false


func _put(stage: int) -> void:
	if _host:
		_host.free()
	_host = Node3D.new()
	root.add_child(_host)
	var gs := root.get_node("GameState")
	gs.stage = stage
	var m: Dictionary = MG.build(stage)
	MG.current = m
	MG.lands.clear()
	_movers = []
	for s: Dictionary in m.sections:
		var l: Object = load("res://scripts/world/land.gd").new(s)
		MG.lands.append(l)
		l.build(_host)
		for w: Dictionary in s.works + l.wild(s.works):
			load("res://scripts/world/works.gd").build(_host, w)
	for p: Dictionary in m.places:
		match p.kind:
			"crumble":
				load("res://scripts/world/works.gd").build(_host, p.work)
			"group":
				for w: Dictionary in p.works:
					load("res://scripts/world/works.gd").build(_host, w)
			"mover":
				_movers.append([p.at, p.to])
			"lift":
				for i in p.stops.size() - 1:
					_movers.append([p.stops[i], p.stops[i + 1]])
			"portal":
				_movers.append([p.at, p.to])
			"wind":
				if not p.has("push"):
					_movers.append([p.at, p.at + Vector3(0, -float(p.h) * 50.0, 0)])


func _say(stage: int, what: String) -> void:
	_bad += 1
	print("Stage %d: %s" % [stage, what])


func _m(v: Vector3) -> String:
	return "(%.1f %.1f %.1f)" % [v.x / 50, -v.y / 50, v.z / 50]


## Läuft oder springt man von a nach b? Tastet den Boden dazwischen ab.
func _go(a: Vector3, b: Vector3) -> String:
	var flat := Vector2(b.x - a.x, b.z - a.z).length() / 50.0
	var n := maxi(1, int(flat / 0.5))
	var y := a.y
	var gap := 0.0
	var from := y
	var worst := 0.0
	for i in range(1, n + 1):
		var p := a.lerp(b, i / float(n))
		var t := INF
		for q: float in [minf(y, from) - 100.0, p.y - 100.0, minf(minf(y, p.y), from) - 330.0]:
			var o := _floor(p, q)
			if is_finite(o) and (not is_finite(t) or absf(o - p.y) < absf(t - p.y) - 1.0):
				t = o
		if not is_finite(t) or t > maxf(y, p.y) + 260.0:
			gap += 0.5
			worst = maxf(worst, gap)
			continue
		if (y - t) / 50.0 > UP:
			return "Stufe %.1f m hoch bei %s" % [(y - t) / 50.0, _m(Vector3(p.x, t, p.z))]
		y = t
		from = t
		gap = 0.0
	if worst > FAR:
		return "Lücke %.1f m" % worst
	if absf(y - b.y) > 130.0:
		return "endet %.1f m daneben (Höhe)" % ((y - b.y) / 50.0)
	return ""


## Steht ein Hang mitten im Weg? Die Landschaft darf nicht hoch über der
## Linie von Punkt zu Punkt liegen.
func _hill(a: Vector3, b: Vector3) -> String:
	for i in 13:
		var p := a.lerp(b, i / 12.0)
		var l: Object = MG.land_at(p.x, p.z)
		var y: float = l.height(p.x / 50.0, p.z / 50.0) if l else -9999.0
		if y > maxf(-a.y, -b.y) / 50.0 + 2.6:
			return "Hang im Weg, %.1f m hoch bei %s" % [y + p.y / 50.0, _m(p)]
	return ""


func _floor(p: Vector3, y: float) -> float:
	var t: float = SO.top(p.x, y, p.z)
	var l: Object = MG.land_at(p.x, p.z)
	return INF if is_finite(t) and l and -t / 50.0 < l.deadly(p.x / 50.0, p.z / 50.0) else t


func _check(stage: int) -> void:
	var m: Dictionary = MG.current
	var path: Array = m.path
	for i in path.size():
		var y: float = MG.ground_of(path[i])
		if not is_finite(y) and not _movers.any(func(q: Array) -> bool: return Geometry3D.get_closest_point_to_segment(path[i], q[0], q[1]).distance_to(path[i]) < 300.0):
			_say(stage, "Punkt %d %s ohne Boden" % [i, _m(path[i])])
		elif is_finite(y) and absf(y - path[i].y) > 130.0 and not _movers.any(func(q: Array) -> bool: return Geometry3D.get_closest_point_to_segment(path[i], q[0], q[1]).distance_to(path[i]) < 300.0):
			_say(stage, "Punkt %d %s: Boden liegt bei %.1f" % [i, _m(path[i]), -y / 50.0])
	for l: Array in m.links:
		var a: Vector3 = path[l[0]]
		var b: Vector3 = path[l[1]]
		if _movers.any(func(q: Array) -> bool:
				return (q[0].distance_to(a) < 560.0 and q[1].distance_to(b) < 560.0) or (q[1].distance_to(a) < 560.0 and q[0].distance_to(b) < 560.0) \
					or minf(Geometry3D.get_closest_point_to_segment(a, q[0], q[1]).distance_to(a), Geometry3D.get_closest_point_to_segment(b, q[0], q[1]).distance_to(b)) < 160.0):
			continue
		var hill := _hill(a, b)
		if hill:
			_say(stage, "%d nach %d, %s nach %s: %s" % [l[0], l[1], _m(a), _m(b), hill])
		var what := _go(a, b)
		if what:
			_say(stage, "%d nach %d, %s nach %s: %s" % [l[0], l[1], _m(a), _m(b), what])
	# Podeste für Schützen stehen frei, nicht in einem Haus.
	for s: Dictionary in m.sections:
		for w: Dictionary in s.works:
			if w.has("perch"):
				var at: Vector3 = MG.px(w.at)
				var y: float = MG.ground_of(at + Vector3(0, -20, 0))
				if absf(y - at.y) > 30.0:
					_say(stage, "Podest %s steckt in einem Bau, oben ist %.1f" % [_m(at), -y / 50.0])
	# Worauf ein Tor oder Riss wartet, muss auch als nötig angezeigt werden.
	for p: Dictionary in m.places:
		if p.kind in ["gate", "portal"] and p.get("all", []).size() == 2 and not p.get("side", false):
			for i in range(p.all[0], p.all[1]):
				if not m.arenas[i].get("must", false):
					_say(stage, "%s wartet auf Gruppe %d, die man auslassen darf" % [p.kind, i])
	for i in m.arenas.size():
		var a: Dictionary = m.arenas[i]
		_ground(stage, "Arena %d" % i, a.at, a.r)
		for k in range(i + 1, m.arenas.size()):
			if not m.arenas[k].has("late") and (a.at as Vector3).distance_to(m.arenas[k].at) < a.r + m.arenas[k].r - 100.0:
				_say(stage, "Arenen %d und %d überlappen" % [i, k])
	_ground(stage, "Boss", m.boss.at, m.boss.r)
	for i in path.size():
		if (path[i] as Vector3).distance_to(m.boss.at) < m.boss.r * 0.9 and i < path.size() - 3:
			_say(stage, "Weg %d führt durch die Boss-Arena" % i)
	var long := 0.0
	for l: Array in m.links:
		long += path[l[0]].distance_to(path[l[1]]) / 50.0
	print("Stage %d %s: %d m Weg, %d Arenen, %d Bauten, %d Orte, %d Geheimnisse" % [stage, m.designs, long, m.arenas.size(), m.sections.reduce(func(n: int, s: Dictionary) -> int: return n + s.works.size(), 0), m.places.size(), m.objects.filter(func(o: Dictionary) -> bool: return o.kind == "stash").size()])
	if OS.get_environment("OUT"):
		_draw_map(stage, m)


func _ground(stage: int, name_: String, at: Vector3, r: float) -> void:
	var miss := 0
	for i in 40:
		var a := i * 2.4
		var q := at + Vector3(cos(a), 0, sin(a)) * r * sqrt(i / 40.0) * 0.86
		var y: float = MG.ground_of(q)
		if not is_finite(y) or absf(y - at.y) > 90.0:
			miss += 1
	if miss > 9:
		_say(stage, "%s %s: %d von 40 Stellen ohne ebenen Boden" % [name_, _m(at), miss])


func _draw_map(stage: int, m: Dictionary) -> void:
	for k in MG.lands.size():
		var l: Object = MG.lands[k]
		var z := 3
		var im := Image.create(l.nx * z, l.nz * z, false, Image.FORMAT_RGB8)
		var lo := INF
		var hi := -INF
		for p: Vector3 in m.path:
			if l.has(p.x / 50, p.z / 50):
				lo = minf(lo, -p.y / 50)
				hi = maxf(hi, -p.y / 50)
		for iz in l.nz:
			for ix in l.nx:
				var i: int = iz * l.nx + ix
				var y: float = l.h[i]
				var c := Color(0.05, 0.05, 0.12)
				if y > -8000.0:
					var q := clampf((y - lo + 12.0) / (hi - lo + 24.0), 0.0, 1.0)
					var e: float = l.h[mini(i + 1, l.h.size() - 1)]
					var s := clampf(0.8 + (y - e) * 0.22, 0.3, 1.3)
					c = Color.from_hsv(0.62 - q * 0.55, 0.35 if l.d[i] > 0.0 else 0.6, (0.42 if l.d[i] > 0.0 else 0.85) * s)
					if l.kill[i] > -8000.0:
						c = c.darkened(0.6)
				im.fill_rect(Rect2i(ix * z, iz * z, z, z), c)
		var spot := func(p: Vector3, r: float, c: Color, ring := false) -> void:
			var o := Vector2(p.x / 50 - l.x0, p.z / 50 - l.z0) * z
			var s := int(r * z)
			for y in range(-s, s + 1):
				for x in range(-s, s + 1):
					var d := Vector2(x, y).length()
					if d <= s and (not ring or d > s - 2.5):
						var px := Vector2i(o) + Vector2i(x, y)
						if px.x >= 0 and px.y >= 0 and px.x < im.get_width() and px.y < im.get_height():
							im.set_pixelv(px, c)
		for w: Dictionary in m.sections[k].works:
			if w.k == "giant":
				spot.call(MG.px(w.at), 4.0, Color(1, 0, 1))
			elif w.has("at"):
				spot.call(MG.px(w.at), float(w.r) if w.has("r") else (minf(w.size.x, w.size.z) * 0.5 if w.has("size") else 1.4), Color(0.9, 0.85, 0.7) if w.k != "prop" else Color(0.45, 0.3, 0.2))
			elif w.has("a"):
				for i in 24:
					spot.call(MG.px((w.a as Vector3).lerp(w.b, i / 23.0)), float(w.get("w", 0.8)) * 0.4, Color(0.8, 0.7, 0.5))
		for e: Array in m.links:
			var a: Vector3 = m.path[e[0]]
			var b: Vector3 = m.path[e[1]]
			if l.has(a.x / 50, a.z / 50) and l.has(b.x / 50, b.z / 50):
				for i in 60:
					spot.call(a.lerp(b, i / 59.0), 0.34, Color(1, 1, 1))
		for a: Dictionary in m.arenas:
			spot.call(a.at, a.r / 50.0, Color(1, 0.3, 0.2), true)
		if k == MG.lands.size() - 1:
			spot.call(m.boss.at, m.boss.r / 50.0, Color(1, 0, 0), true)
			spot.call(m.boss.at, 1.5, Color(1, 0, 0))
		for o: Dictionary in m.objects:
			if o.kind == "stash":
				spot.call(o.at, 1.2, Color(1, 1, 0))
		for p: Dictionary in m.places:
			spot.call(p.at, 0.9, Color(0.2, 1, 1))
		spot.call(m.start, 1.6, Color(0.2, 1, 0.2))
		im.save_png("%s/map%02d_%d.png" % [OS.get_environment("OUT"), stage, k])
