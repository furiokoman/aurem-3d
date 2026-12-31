class_name MapGen
## Karten. Jede Stage der Geschichte hat ihren eigenen Entwurf
## (data/world/stages), gezeichnet auf dem Brett von data/world/level.gd. Ab
## Stage 21 und in der Tagesstage fügt der Generator drei Abschnitte aus dem
## Baukasten zusammen (data/world/wild.gd), verbunden durch Risse in der Luft.
## Die Nummer der Stage ist der Zufall: Gastgeber und Gäste bauen dieselbe Karte.
##
## Das Ergebnis sind reine Daten; world/stage.gd macht daraus Gelände und
## Bauten, enemy_groups.gd stellt die Gruppen (StageData `waves`) hinein.
##   sections  [{stamps, gaps, works, region, floating, sea, seed, mood}] in m
##   path      [Vector3] der Weg, links [[a, b]] was verbunden ist
##   arenas    [{at, r, node, must, late, bare, tight}] wo Gruppen stehen
##   boss      {at, r}
##   places, objects, shards, zones  siehe level.gd
##   start, bottom, free
## Orte in der Welt sind Vector3 in Pixeln: x, y nach unten, Tiefe
## (50 px = 1 m), wie bei den Figuren (deep/deep.gd). Siehe docs/MAPS.md.

const M := 50.0
## Halbmesser einer Boss-Arena, wenn niemand etwas anderes sagt.
const BOSS_HALF := 900.0
## So viel über den Füßen darf ein Boden liegen und noch „der Boden“ sein.
const REACH := 110.0
const APART := 420.0
const STAGES := ["village", "fleet", "ascent", "doors", "plunge", "chase", "flood", "sands", "lanterns", "hall",
	"trials", "lift", "helix", "memories", "two_worlds", "upside_down", "voyage", "black_sun", "vanishing", "last_climb"]

## Stages aus mehreren Gegenden, durch Risse verbunden.
const PARTS := {14: ["memories", "memories2", "memories3"], 20: ["last_climb", "last_climb2", "last_climb3", "last_climb4", "last_climb5"]}

static var _cache := {}
## Tests: jede Stage ist ein ebener Streifen (stages/plain.gd).
static var plain := false:
	set(v):
		if v != plain:
			plain = v
			_cache.clear()
## Die laufende Karte (stage.gd setzt sie).
static var current := {}
## Ihr Gelände, je Abschnitt (world/land.gd).
static var lands: Array = []


static func region(stage: int) -> int:
	return (maxi(stage, 1) - 1) % 5


static func wave_count(stage: int) -> int:
	return 4 + mini((maxi(stage, 1) - 1) / 2, 5)


static func build(stage: int) -> Dictionary:
	if _cache.has(stage):
		return _cache[stage]
	var m: Dictionary
	if plain:
		m = compose(stage, ["plain"], stage, wave_count(stage))
	elif stage <= STAGES.size():
		m = compose(stage, PARTS.get(stage, [STAGES[stage - 1]]), stage, wave_count(stage))
	else:
		m = build_random(stage, stage * 7919 + 13, wave_count(stage))
	_cache[stage] = m
	return m


## Eine Karte im Stil von `stage` aus einem beliebigen Zufall (Tagesstage).
static func build_random(stage: int, seed_value: int, waves: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13 + 101
	var kinds := []
	var all: Array = Wild.SECTIONS.keys()
	for i in 3:
		kinds.append("wild:" + String(all.pop_at(rng.randi() % all.size())))
	return compose(stage, kinds, seed_value, waves)


static func _drawn(kind: String) -> Level:
	if kind.begins_with("wild:"):
		var w := Wild.new()
		w.kind = kind.trim_prefix("wild:")
		return w
	return (load("res://data/world/stages/%s.gd" % kind) as GDScript).new()


## Reiht Abschnitte aneinander.
static func compose(stage: int, kinds: Array, seed_value: int, waves: int) -> Dictionary:
	var m := {"sections": [], "path": [], "links": [], "arenas": [], "places": [], "objects": [], "shards": [], "zones": [],
		"free": [], "weather": "", "designs": kinds}
	var done := 0
	var x := 0.0
	var last: Level
	for i in kinds.size():
		var b := _drawn(kinds[i])
		b.opening = i == 0
		b.closing = i == kinds.size() - 1
		var n := (waves - done) / (kinds.size() - i)
		b.setup(stage, seed_value + i * 977, n)
		b.lay()
		b.settle()
		assert(b.arenas.size() == n, "%s: %d Arenen statt %d" % [kinds[i], b.arenas.size(), n])
		var lo := INF
		var hi := -INF
		for p in b.nodes:
			lo = minf(lo, p.x)
			hi = maxf(hi, p.x)
		b.shift(Vector3(x - lo, 0, 0))
		x += hi - lo + APART
		_join(m, b, done, last)
		done += n
		last = b
	m["start"] = m.path[0]
	m["boss"] = {"at": px(last.boss.at), "r": float(last.boss.r) * M, "yaw": last.boss.yaw}
	var low := INF
	for s: Dictionary in m.sections:
		for g: Array in s.stamps + s.gaps:
			low = minf(low, minf(g[0].y, g[1].y) if g[3] is Array else g[3])
	m["bottom"] = (60.0 - low) * M
	ObjectData.furnish(m, stage, seed_value)
	return m


## Eine Karte ohne Gruppen und Boss (Dorf, Prolog).
static func single(b: Level, stage: int, seed_value: int) -> Dictionary:
	b.setup(stage, seed_value, 0)
	b.lay()
	b.settle()
	var m := {"sections": [], "path": [], "links": [], "arenas": [], "places": [], "objects": [], "shards": [], "zones": [],
		"free": [], "weather": "", "designs": [], "waves": [], "boss": {}, "bottom": 6000.0}
	_join(m, b, 0, null)
	m["start"] = m.path[0]
	return m


static func _join(m: Dictionary, b: Level, done: int, last: Level) -> void:
	var base: int = m.path.size()
	if last:
		# Vom Ende des einen Abschnitts durch den Riss zum Anfang des nächsten.
		m.places.append({"kind": "portal", "at": px(last.at), "yaw": last.rad(), "to": px(b.nodes[0]), "all": [done - last.arenas.size(), done] if last.must else []})
		m.links.append([base - 1 if last.tip < 0 else int(last.get_meta("base")) + last.tip, base])
	b.set_meta("base", base)
	for p in b.nodes:
		m.path.append(px(p))
	for l: Array in b.links:
		m.links.append([l[0] + base, l[1] + base])
	for a: Dictionary in b.arenas:
		a.at = px(a.at)
		a.r = float(a.r) * M
		a.node += base
		if b.must:
			a["must"] = true
		if a.has("late"):
			a.late += done
		m.arenas.append(a)
	# Was sich erst nach einem Sieg aufbaut, braucht den Sieg.
	for id: String in b.groups:
		var g: Dictionary = b.groups[id]
		if g.get("mode", "") == "won" and int(g.get("from", -1)) >= 0:
			m.arenas[int(g.from) + done]["must"] = true
	if b.free_order:
		m.free.append([done, done + (b.free_count if b.free_count >= 0 else b.arenas.size())])
	for p: Dictionary in b.places:
		for key in ["after", "until"]:
			if p.has(key):
				p[key] = int(p[key]) + done
		if p.has("all"):
			p.all = [int(p.all[0]) + done, int(p.all[1]) + done]
		# Ein Tor oder Riss, der auf Gruppen wartet: ohne sie kommt keiner weiter.
		if p.kind in ["gate", "portal"] and (p.has("all") or p.has("after")) and not p.get("side", false):
			for i in (range(p.all[0], p.all[1]) if p.get("all", []).size() == 2 else ([int(p.after) - 1] if int(p.get("after", 0)) > 0 else [])):
				m.arenas[i]["must"] = true
		for i in p.get("needs", []):
			if int(i) > 0:
				m.arenas[int(i) - 1 + done]["must"] = true
		p["base"] = done
		p = _to_px(p)
		m.places.append(p)
	for key in ["objects", "shards", "zones"]:
		m[key].append_array(_to_px(b.get(key)))
	if b.weather != "":
		m.weather = b.weather
	m.sections.append(b.finish(hash(b.rng.seed)))


static func px(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, v.z) * M


static func to_m(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, v.z) / M


static func _to_px(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR3:
			return px(v)
		TYPE_ARRAY:
			return (v as Array).map(_to_px)
		TYPE_DICTIONARY:
			var out := {}
			for k: String in v:
				out[k] = v[k] if k in ["work", "works", "size"] else _to_px(v[k])   # die bleiben in Metern
			return out
	return v


# ---------------------------------------------------------------------------
# Fragen an die laufende Karte
# ---------------------------------------------------------------------------

## Höhe, von der aus nach dem Boden gefragt wird, wenn niemand etwas sagt.
static var eye_y := 0.0
## Besiegte Gruppen dieses Laufs (Gastgeber und Gäste): wie viele, welche.
static var cleared := 0
static var won := {}
## Die laufende Prüfung (places/trial.gd), {} = keine.
static var trial := {}


## Das Gelände unter einem Ort (px), null = keins.
static func land_at(x: float, z: float) -> Land:
	for l: Land in lands:
		if l.has(x / M, z / M):
			return l
	return null


## Boden unter einem Ort, INF über einem Abgrund.
static func ground_of(at: Vector3) -> float:
	var y := Solid.top(at.x, at.y - REACH, at.z)
	if not is_finite(y):
		return INF
	var l := land_at(at.x, at.z)
	if l and -y / M < l.deadly(at.x / M, at.z / M):
		return INF
	return y


## Wie ground_of, über einem Abgrund die Höhe des Wegs daneben.
static func floor_of(at: Vector3) -> float:
	var y := ground_of(at)
	if is_finite(y):
		return y
	var i := way_index(at)
	return at.y if i < 0 else float(current.path[i].y)


## Dieselben Fragen in der laufenden Bahn (deep.gd): x zählt in ihr.
static func ground_at(x: float, y := NAN) -> float:
	var p := Deep.out(x)
	return ground_of(Vector3(p.x, eye_y if is_nan(y) else y, p.y))


static func floor_at(x: float, y := NAN) -> float:
	var p := Deep.out(x)
	return floor_of(Vector3(p.x, eye_y if is_nan(y) else y, p.y))


## Ist hier ein Sturz zu Ende?
static func fallen(at: Vector3) -> bool:
	if at.y >= float(current.get("bottom", 60000.0)):
		return true
	var l := land_at(at.x, at.z)
	return l != null and -at.y / M < l.deadly(at.x / M, at.z / M)


## So weit neben dem Weg (px), sehr viel = außerhalb der Karte.
static func astray(at: Vector3) -> float:
	var l := land_at(at.x, at.z)
	var d := 99.0 * M if l == null else l.off_way(at.x / M, at.z / M) * M
	if d > 900.0:
		# Decks und Bühnen liegen nicht im Gelände: dort zählt der Weg.
		for e: Array in current.links:
			var q := Geometry3D.get_closest_point_to_segment(Vector3(at.x, 0, at.z), Vector3(current.path[e[0]].x, 0, current.path[e[0]].z), Vector3(current.path[e[1]].x, 0, current.path[e[1]].z))
			d = minf(d, Vector2(q.x - at.x, q.z - at.z).length() - 500.0)
	return d


static func region_at(at: Vector3, normal: int) -> int:
	var l := land_at(at.x, at.z)
	return normal if l == null else l.region


## Ist das, worauf ein Ort wartet, getan: die Gruppe vor Nummer `after`?
static func reached(p: Dictionary) -> bool:
	return int(p.after) <= int(p.get("base", 0)) or won.has(int(p.after) - 1)


static func leads_on(p: Dictionary) -> bool:
	if p.has("all"):
		return p.all.is_empty() or won_of(p.all[0], p.all[1]) == int(p.all[1]) - int(p.all[0])
	return not p.has("after") or reached(p)


## Wie viele der Gruppen from..to (ohne to) besiegt sind.
static func won_of(from: int, to: int) -> int:
	return range(from, to).filter(func(i: int) -> bool: return won.has(i)).size()


# ---------------------------------------------------------------------------
# Wege
# ---------------------------------------------------------------------------

static var _net: AStar3D
static var _net_of := []

static func net() -> AStar3D:
	var way: Array = current.get("path", [])
	if _net == null or not is_same(_net_of, way):
		_net_of = way
		_net = AStar3D.new()
		for i in way.size():
			_net.add_point(i, way[i])
		for l: Array in current.get("links", []):
			_net.connect_points(l[0], l[1])
	return _net


## Nummern der Punkte von a nach b.
static func route(a: int, b: int) -> Array:
	return [] if a < 0 or b < 0 else Array(net().get_id_path(a, b))


## Der nächste Punkt des Wegs. Höhe zählt doppelt: was über einem liegt, ist fern.
static func way_index(at: Vector3) -> int:
	var best := -1
	var best_d := INF
	var way: Array = current.get("path", [])
	for i in way.size():
		var q: Vector3 = way[i] - at
		q.y *= 2.0
		var d := q.length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


## Der offene Durchgang, durch den es von a nach b geht, {} = keiner.
static func portal_between(a: Vector3, b: Vector3) -> Dictionary:
	if a.distance_squared_to(b) < 1.0e6:
		return {}
	for p: Dictionary in current.get("places", []):
		if p.kind == "portal" and a.distance_to(p.at) < 250.0 and b.distance_to(p.to) < 250.0:
			return p
	return {}


## Der nächste Ort auf dem Weg von `at` nach `goal`.
static func next_step(at: Vector3, goal: Vector3) -> Vector3:
	var way: Array = current.get("path", [])
	var ids := route(way_index(at), way_index(goal))
	if ids.size() < 2:
		return goal
	var a: Vector3 = way[ids[0]]
	var b: Vector3 = way[ids[1]]
	if not portal_between(a, b).is_empty():
		return a
	# Zwischen zwei Punkten geht es weiter, nicht zurück.
	if at.distance_to(a) < 110.0 or at.distance_to(b) < a.distance_to(b):
		return b if ids.size() < 3 or at.distance_to(b) > 90.0 else way[ids[2]]
	return a


## Ein Platz zum Stehen nahe `at`, von den Punkten des Wegs.
static func rescue(at: Vector3) -> Vector3:
	var way: Array = current.get("path", [])
	var order := range(way.size())
	order.sort_custom(func(a: int, b: int) -> bool: return way[a].distance_squared_to(at) < way[b].distance_squared_to(at))
	for i: int in order.slice(0, 12):
		var y := ground_of(way[i])
		if absf(y - way[i].y) < 40.0:
			return Vector3(way[i].x, y, way[i].z)
	return current.get("start", at)


## Kommt man von a nach b geradeaus zu Fuß (kleine Stufen sind erlaubt)?
static func runs(a: Vector3, b: Vector3, far := 1600.0) -> bool:
	var flat := Vector2(b.x - a.x, b.z - a.z).length()
	if flat > far:
		return false
	var up := Vector3(0, -45, 0)
	if absf(a.y - b.y) < 60.0 and Solid.between(a + up, b + up):
		return false
	var n := int(ceilf(flat / 60.0))
	var y := a.y
	for i in n:
		var p := a.lerp(b, (i + 1.0) / n)
		var t := ground_of(Vector3(p.x, y, p.z))
		if absf(t - y) > 66.0:
			return false
		y = t
	return absf(y - b.y) < 60.0


## Ist zwischen zwei Orten in der Luft Fels oder Boden?
static func covered(a: Vector3, b: Vector3) -> bool:
	return Solid.between(a, b)
