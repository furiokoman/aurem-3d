class_name Wild
extends Level
## Der Baukasten für Stage 21 und weiter und für die Tagesstage. Eine Karte
## sind drei Abschnitte, verbunden durch Risse. Jeder Abschnitt hat eine Art
## (SECTIONS): sie bestimmt die Landschaft und aus welchen Wegen und Plätzen
## gewürfelt wird. Kein Weg kommt zweimal hintereinander, je höher die Stage,
## desto weiter die Sprünge und desto mehr Fallen. Der mittlere Abschnitt
## liegt immer in einem fremden Land.

const SECTIONS := {
	"pass": {"ways": ["climb", "hops", "bridge", "rolling", "mover", "tunnel", "ledges"], "spots": ["ring", "village", "perch", "fall", "columns"]},
	"gorge": {"ways": ["logs", "crumble", "hops", "tunnel", "fires", "gust", "climb"], "spots": ["ring", "perch", "fall", "columns", "cover"]},
	"terraces": {"ways": ["stairs", "bridge", "clock", "hops", "ledges", "mover"], "spots": ["columns", "fall", "village", "cover", "perch"]},
	"keep": {"ways": ["stairs", "fires", "lift", "bridge", "tunnel", "crumble", "clock"], "spots": ["columns", "cover", "village", "perch"]},
	"dunes": {"ways": ["dunes", "stones", "tunnel", "climb", "bridge"], "spots": ["ruin", "columns", "village", "cover"]},
	"night": {"ways": ["grove", "hops", "trunks", "tunnel", "logs"], "spots": ["lamps", "ring", "perch", "fall"]},
	"isles": {"ways": ["islands", "clock", "mover", "updraft", "spiral", "crumble"], "spots": ["ring", "columns", "perch", "satellites"]},
	"harbour": {},
	"temple": {},
	"tower": {},
}
const KIT := [
	{"litter": ["crates", "cart", "pots", "fence", "brazier"], "perch": "deck", "post": "pillar", "house": "house", "light": "brazier", "slab": "ledge", "tread": "rock"},
	{"litter": ["crates", "nets", "ropes", "boulder"], "perch": "deck", "post": "pillar", "house": "warehouse", "light": "harbor_lamp", "slab": "deck", "tread": "rock"},
	{"litter": ["pots", "crates", "sun_banner", "cart"], "perch": "clay", "post": "column", "house": "clay_house", "light": "brazier", "slab": "clay", "tread": "pillar"},
	{"litter": ["lantern", "torii", "boulder", "fern"], "perch": "rock", "post": "column", "house": "temple", "light": "lantern", "slab": "ledge", "tread": "stump"},
	{"litter": ["column", "crystals", "boulder"], "perch": "stone", "post": "column", "house": "", "light": "crystals", "slab": "stone", "tread": "column"},
]
const SUN := Color(1.0, 0.84, 0.62)

var kind := ""
var kit := {}
var hard := 0.0               # 0 bei Stage 21, 1 ab Stage 60
var _last := ""
var _side := 1.0
var _id := 0


func setup(n: int, seed_value: int, groups_: int) -> void:
	super(n, seed_value, groups_)
	if not opening and not closing:
		region = (region + 1 + rng.randi() % 4) % 5
	kit = KIT[region]
	hard = clampf((n - 20) / 40.0, 0.0, 1.0)
	_side = 1.0 if rng.randf() < 0.5 else -1.0


func pick(from: Array) -> Variant:
	return from[rng.randi() % from.size()]


func span(a: float, b: float) -> float:
	return rng.randf_range(a, b)


## Ein Name, den es auf der Karte nur einmal gibt (Uhren, Schlösser).
func name_(what: String) -> String:
	_id += 1
	return "%s_%s_%d" % [what, kind, _id]


func clock_(period: float, phase: float, share: float) -> Dictionary:
	var id := name_("w")
	group(id, {"mode": "clock", "period": period, "share": share, "phase": fposmod(phase, 1.0)})
	return {"group": id}


## Berg und Abgrund wechseln die Seite mit jeder Kehre.
func slopes() -> void:
	match kind:
		"gorge":
			edges("wall", "wall") if rng.randf() < 0.5 else edges("cliff", "wall")
		"dunes":
			edges("meadow", "meadow")
		"night":
			edges("bank", "bank")
		_:
			if _side > 0.0:
				edges("fall", "cliff")
			else:
				edges("cliff", "fall")


func lay() -> void:
	wide = 4.2
	at = Vector3(0, 60, 0)
	match kind:
		"harbour":
			_harbour()
		"temple":
			_temple()
		"tower":
			_tower()
		_:
			_line()


## Die meisten Arten: Weg, Platz, Weg, Platz, immer im Zickzack.
func _line() -> void:
	var how: Dictionary = SECTIONS[kind]
	floating = kind == "isles"
	paved = {"keep": 0.95, "terraces": 0.7, "pass": 0.2}.get(kind, 0.0)
	slopes()
	start()
	if kind == "night":
		place("dark", {"at": off(90.0), "r": 190.0, "deep": 0.86})
	_far()
	if kind == "night":
		forest(14.0)
	prop("torii" if region in [0, 3] else String(kit.light), off(4.0, 0.0 if region in [0, 3] else 3.0), 90.0, rng.randi() % 7, 1.5 if region in [0, 3] else 1.0)
	walk(14.0, span(-14.0, 14.0), 0.0 if floating else span(-0.6, 0.8))
	for i in count:
		for k in (2 if rng.randf() < 0.45 + 0.3 * hard else 1):
			if k > 0 and not floating:
				walk(5.0, span(-8.0, 8.0))
			way(how.ways)
		_side = -_side
		slopes()
		spot(how.spots, _side * span(34.0, 62.0), i)
	_end()


## Hinaus: durch den Riss weiter, oder zum letzten Platz.
func _end() -> void:
	if not closing:
		if not floating and is_nan(sea):
			walk(8.0, 0.0, 0.4)
		return
	gate({"look": pick(["stone", "iron"]) if region != 4 else "light", "h": 5.8})
	if not floating:
		paved = 1.0
		stair(span(3.6, 6.4), {"w": 7.0})
		edges("fall", "fall")
	else:
		paved = 1.0
		bridge(16.0, {"look": "stone", "wide": 4.4, "up": 1.6})
	_throne()


func _throne() -> void:
	throne(20.0, {"pave": 1.0})
	var b: Vector3 = boss.at
	match rng.randi() % 3:
		0:
			for i in 8:
				post(polar(b, 18.4, yaw + 26.0 + i * 44.0, 5.6), 0.8, 6.6, String(kit.post))
		1:
			for i in 8:
				prop(String(kit.light), polar(b, 17.6, yaw + 24.0 + i * 44.0), 0.0, i, 1.4)
		2:
			for i in 4:
				slab(polar(b, 13.0, yaw + 45.0 + i * 90.0, 2.2), Vector3(4.0, 3.2, 4.0), String(kit.perch), 45.0 + i * 90.0)
	match region:
		0:
			giant("sword", b + ahead(20.0) * 44.0 + Vector3(0, -14.0, 0), 30.0, 1.4, {"lean": 0.2})
			giant("statue", b + ahead(-50.0) * 38.0 + Vector3(0, -14.0, 0), 130.0, 1.1)
		1:
			giant("lighthouse", b + ahead(14.0) * 46.0 + Vector3(0, -12.0, 0), 0.0, 1.3)
		2:
			giant("ring", b + ahead() * 50.0 + Vector3(0, 18.0, 0), 180.0, 1.0, {"wide": 24.0, "tint": SUN})
			giant("statue", b + ahead(-56.0) * 36.0 + Vector3(0, -14.0, 0), 124.0, 1.1, {"tint": SUN})
		3:
			giant("tree", b + ahead() * 54.0 + Vector3(0, -12.0, 0), 0.0, 1.3)
			giant("pagoda", b + ahead(-46.0) * 44.0 + Vector3(0, -10.0, 0), 0.0, 1.1)
		4:
			giant("tear", b + ahead() * 90.0 + Vector3(0, 40.0, 0), 180.0, 1.0, {"tall": 120.0})
			giant("ring", b + Vector3(0, 40.0, 0), 0.0, 1.2, {"wide": 28.0})


## Was man in der Ferne sieht.
func _far() -> void:
	var s := 1.0 if right == "fall" else (-1.0 if left == "fall" else float(pick([-1.0, 1.0])))
	var p := off(span(70.0, 130.0), s * span(62.0, 90.0), -16.0 if not floating else 6.0)
	match region:
		0:
			giant(pick(["hand", "sword", "aqueduct"]), p, span(0.0, 360.0), 1.5)
		1:
			giant(pick(["lighthouse", "statue"]), p, 180.0, 1.6)
		2:
			giant(pick(["city", "bones", "tower"]), p, span(0.0, 360.0), 1.4)
		3:
			giant(pick(["pagoda", "tree", "statue"]), p, 180.0, 1.4)
		4:
			giant(pick(["tear", "isle", "ring"]), p + ahead(90.0) * s * 50.0 + Vector3(0, 24.0, 0), 180.0, 1.4)


# ---------------------------------------------------------------------------
# Wege
# ---------------------------------------------------------------------------

func way(from: Array) -> void:
	var list := from.filter(func(w: String) -> bool: return w != _last)
	_last = pick(list)
	call("_w_" + _last)


func _w_climb() -> void:
	walk(5.0)
	climb(span(5.0, 9.0), {"look": kit.slab, "rise": 2.2 + 0.3 * hard})


func _w_ledges() -> void:
	# An der Wand entlang über Simse
	var n := 4 + int(hard * 2.0)
	gap(n * 5.6 + 3.0, 28.0, 14.0)
	var from := at
	var up := span(-2.0, 3.6)
	for i in n:
		var p := from + ahead() * (3.4 + i * 5.6) + ahead(90.0) * (1.4 if i % 2 else -1.4) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		slab(p, Vector3(4.0, 1.4, 3.0), String(kit.slab), span(-8.0, 8.0), {"crumble": true} if rng.randf() < 0.3 * hard else {})
		mark(p)
	_land(from, n * 5.6 + 2.6, up)


func _land(from: Vector3, d: float, up: float) -> void:
	at = from + ahead() * d + Vector3(0, up, 0)
	stamp(at + ahead() * 1.4, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()


func _w_hops() -> void:
	if not floating:
		walk(4.0)
	var wet := kind == "night" or rng.randf() < 0.3
	hops(3 + rng.randi() % 3, 2.4 + 0.8 * hard, {"look": kit.tread, "size": 3.3 - 0.4 * hard, "up": span(-2.0, 3.6), "deep": 5.0 if wet else 26.0, "side": span(0.8, 2.0)}.merged({"water": 3.2} if wet else {}))


func _w_bridge() -> void:
	var holes := [[[0.42, 0.58]], [[0.24, 0.38], [0.62, 0.76]], []]
	var rope := rng.randf() < 0.4
	bridge(span(18.0, 28.0), {"look": "rope" if rope else "stone", "wide": 2.6 if rope else 3.6, "up": span(-1.6, 2.4), "deep": 30.0, "holes": [] if rope else pick(holes)})


func _w_rolling() -> void:
	var a := nodes.size() - 1
	var mid := at
	for i in 3:
		walk(10.0, 0.0, 1.5)
		var s := 6.6 if right == "cliff" else -6.6
		stamps.append([off(-5.0, s), off(-5.0, s * 1.1), 2.0, EDGES.cliff, EDGES.cliff, 0.0])
	var path := []
	for i in range(nodes.size() - 1, a - 1, -1):
		path.append(nodes[i] + Vector3(0, 0.2, 0))
	place("boulders", {"at": mid.lerp(at, 0.5), "way": path, "until": arenas.size() + 1})


func _w_mover() -> void:
	var n := 1 + rng.randi() % 2
	var from := at
	var up := span(0.0, 4.0)
	if not floating:
		gap(n * 15.0 + 1.0, 30.0, 14.0)
	for i in n:
		var a := from + ahead() * (4.2 + i * 15.0) + Vector3(0, up * i / n, 0)
		var b := from + ahead() * (11.4 + i * 15.0) + Vector3(0, up * (i + 1.0) / n, 0)
		place("mover", {"at": a, "to": b, "period": 7.0 - hard, "phase": 0.3 * i, "size": Vector3(4.6, 0.4, 4.6), "look": "crane" if region < 3 else "island"})
		mark(a)
		mark(b)
	_land(from, n * 15.0 + 0.6, up)


func _w_tunnel() -> void:
	tunnel(span(16.0, 26.0), span(-34.0, 34.0), span(-2.4, 2.4), {"look": "stone" if kind in ["keep", "dunes"] else "cave", "w": 3.8})
	if hard > 0.3 and rng.randf() < 0.5:
		place("fire", {"at": off(-8.0), "r": 1.5, "beat": 3.4, "phase": 0.0})


func _w_logs() -> void:
	for i in 2 + rng.randi() % 2:
		walk(9.0, span(-16.0, 16.0), span(-1.4, 1.0))
		wall(off(0.0, -wide - 1.0, -0.2), off(0.0, wide + 1.0, -0.2), 1.5, "wood", 1.2)
	walk(6.0)


func _w_crumble() -> void:
	var n := 4 + int(hard * 3.0)
	var from := at
	var up := span(-1.0, 2.4)
	if not floating:
		gap(n * 5.0 + 2.6, 28.0, 14.0)
	for i in n:
		var p := from + ahead() * (3.0 + i * 5.0) + ahead(90.0) * (0.9 if i % 2 else -0.9) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		slab(p, Vector3(4.2, 0.6, 3.8), "plank" if region in [0, 1] else "stone", span(-9.0, 9.0), {"crumble": true} if i % 3 != 2 else {})
		mark(p)
	_land(from, n * 5.0 + 2.4, up)


func _w_fires() -> void:
	var n := 3 + int(hard * 2.0)
	for i in n:
		walk(6.0, span(-6.0, 6.0))
		place("fire", {"at": off(-2.0, 2.0 * (1.0 if i % 2 else -1.0)), "r": 1.7, "beat": 3.6 - 0.6 * hard, "phase": float(i) / n})
	walk(4.0)


func _w_gust() -> void:
	place("wind", {"at": off(12.0), "r": 15.0, "push": 160.0 + 60.0 * hard, "beat": 5.0, "yaw": rad(90.0)})
	hops(3, 2.4, {"look": kit.tread, "size": 3.8, "up": 1.6, "deep": 26.0, "side": 0.6})


func _w_stairs() -> void:
	var up := span(4.0, 7.0)
	stair(up, {"w": 6.4})
	walk(5.0, span(-10.0, 10.0))
	for s: float in [-1.0, 1.0]:
		prop(String(kit.light), off(-2.0, s * (wide - 0.8)), 0.0)
	if rng.randf() < 0.6:
		stair(span(3.0, 5.0), {"w": 6.4})


func _w_clock() -> void:
	var n := 4 + int(hard * 2.0)
	var from := at
	var up := span(-0.8, 2.4)
	var two := rng.randf() < 0.5
	if not floating:
		gap(n * 5.6 + 3.6, 30.0, 14.0)
	for i in n:
		var p := from + ahead() * (4.2 + i * 5.6) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		if two:
			for s: float in [-1.0, 1.0]:
				var here := (s > 0.0) == (i % 2 == 0)
				slab(p + ahead(90.0) * 2.8 * s, Vector3(4.6, 0.6, 4.0), "glass", 0.0, clock_(5.8 - hard, 0.0 if here else 0.5, 0.66))
				if s > 0.0:
					mark(p + ahead(90.0) * 2.8 * s)
		else:
			p += ahead(90.0) * (1.4 if i % 2 else -1.4)
			slab(p, Vector3(4.2, 0.6, 4.2), "glass", 0.0, clock_(6.4 - hard, 1.0 - 0.17 * i, 0.66) if i % 4 != 3 else {})
			mark(p)
	_land(from, n * 5.6 + 3.4, up)


func _w_lift() -> void:
	# Ein Schacht: der Aufzug hinauf zur nächsten Ebene
	var up := span(9.0, 13.0)
	walk(4.0)
	place("lift", {"at": off(4.0, 0.0, 0.1), "r": 3.0, "stops": [off(4.0, 0.0, 0.1), off(4.0, 0.0, up)]})
	stamp(off(1.0), off(4.0), 4.0, "wall", "wall")
	mark(off(4.0, 0.0, 0.1))
	mark(off(4.0, 0.0, up))
	at = off(8.6, 0.0, up)
	stamp(at + ahead() * 0.6, at + ahead() * 3.0, wide)
	at += ahead() * 2.4
	mark()


func _w_dunes() -> void:
	var a := at
	var was := wide
	wide = 9.0
	var n := 3 + rng.randi() % 2
	var bend := span(-26.0, 26.0)
	for i in n:
		walk(12.0, bend / n, span(-1.6, 1.0))
		slab(off(-3.0, span(-4.0, 4.0), 0.7), Vector3(span(3.4, 5.4), 1.8, span(3.0, 4.4)), "ledge", span(0.0, 50.0))
		if i % 2 == 0:
			post(off(-7.0, 7.4 * (1.0 if i % 4 else -1.0), span(2.0, 5.0)), 0.8, 7.0, "column")
	place("worm", {"at": a.lerp(at, 0.5), "r": a.distance_to(at) * 0.5 + 4.0, "after": arenas.size() + 1})
	wide = was


func _w_stones() -> void:
	# Über versunkene Dächer
	var from := at
	gap(29.0, 9.0, 16.0)
	for i in 4:
		var p := from + ahead() * (4.6 + i * 6.4) + ahead(90.0) * (1.8 if i % 2 else -1.8) + Vector3(0, 0.6 + 0.7 * (i % 3), 0)
		slab(p, Vector3(4.6, 11.0, 4.6), "clay", span(-14.0, 14.0))
		mark(p)
	_land(from, 28.4, 1.0)


func forest(d: float) -> void:
	for i in int(d / 5.0):
		for s: float in [-1.0, 1.0]:
			prop("tree", off(i * 5.0 + span(0.0, 3.0), s * (wide + span(2.0, 6.0))), span(0.0, 360.0), rng.randi() % 5, 1.7)


func _w_grove() -> void:
	for i in 2:
		forest(14.0)
		walk(14.0, span(-22.0, 22.0), span(-1.6, 1.0))
	prop("lantern", off(-6.0, 3.0), 0.0)


func _w_trunks() -> void:
	var from := at
	var n := 3
	gap(n * 11.0 + 3.0, 30.0, 16.0)
	for i in n:
		var t := from + ahead() * (6.4 + i * 11.0) + ahead(90.0) * (4.6 if i % 2 else -4.6)
		post(t + Vector3(0, 15.0, 0), 1.9, 46.0, "trunk")
		for k in 2:
			var q := t + ahead(-90.0 if i % 2 else 90.0) * 2.6 + ahead() * (k * 4.8 - 2.4) + Vector3(0, 0.7 * i + 0.4 * k, 0)
			slab(q, Vector3(3.8, 0.4, 3.4), "plank")
			mark(q)
	_land(from, n * 11.0 + 2.6, 1.6)


func _w_islands() -> void:
	var n := 3 + rng.randi() % 3
	var from := at
	var up := span(-1.0, 4.4)
	for i in n:
		var p := from + ahead() * (4.8 + i * 6.2) + ahead(90.0) * (2.0 if i % 2 else -2.0) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		disc(p, 2.4, 3.0, "island")
		mark(p)
	_land(from, 4.4 + n * 6.2, up)


func _w_updraft() -> void:
	var from := at
	disc(from + ahead() * 5.6 + Vector3(0, -0.6, 0), 3.0, 3.0, "island")
	place("wind", {"at": from + ahead() * 5.6 + Vector3(0, -0.6, 0), "r": 3.2, "h": 14.0})
	mark(from + ahead() * 5.6 + Vector3(0, -0.6, 0))
	mark(from + ahead() * 5.6 + Vector3(0, 11.0, 0))
	_land(from, 11.6, 9.0)


func _w_spiral() -> void:
	var m := off(9.0)
	var n := 10
	for i in n:
		var p := polar(m, 5.6, yaw + 180.0 + i * 60.0, 1.4 * (i + 1.0))
		disc(p, 2.0, 0.8, "disc", clock_(7.2, 1.0 - 0.12 * i, 0.72) if i % 3 == 1 and hard > 0.2 else {})
		mark(p)
	giant("ring", m + Vector3(0, 9.0, 0), 0.0, 0.5)
	var last := polar(m, 5.6, yaw, 1.4 * n)
	at = last + ahead() * 7.8 + Vector3(0, 0.6, 0)      # weit genug, dass der Rand nicht über dem Anfang hängt
	stamp(at + ahead() * 0.4, at + ahead() * 3.0, wide)
	at += ahead() * 2.2
	mark()


# ---------------------------------------------------------------------------
# Plätze
# ---------------------------------------------------------------------------

func spot(from: Array, exit: float, i: int) -> void:
	var r := span(13.6, 15.0)
	var s: String = pick(from)
	var opts := {"exit": exit}
	if kind == "gorge":
		opts.merge({"r": "cliff", "l": "wall"})
	var c := arena(r, opts)
	match s:
		"ring":
			litter(c, kit.litter, 6, 8.0, 12.0)
		"village":
			if kit.house == "" or floating:
				litter(c, kit.litter, 6, 8.0, 12.0)
			else:
				var s0 := 1.0 if right in ["cliff", "bank", "meadow", "wall"] else -1.0
				for k in 3:
					var p := polar(c, r + 4.6, yaw - exit + s0 * (62.0 + k * 36.0))
					if absf(wrapf(rad_to_deg(atan2(p.z - c.z, p.x - c.x)) - yaw, -180.0, 180.0)) > 38.0:
						stamp(p, p, 4.0)
						house(p, c, k + i, String(kit.house))
				litter(c, kit.litter, 4, 7.0, 11.0)
		"perch":
			perches(c, r, 3, String(kit.perch))
			litter(c, kit.litter, 3, 4.0, 8.0)
		"fall":
			perches(c, r, 2, String(kit.perch))
			if not floating:
				var up := -90.0 if left in ["cliff", "wall"] else 90.0
				giant("fall", c + ahead(up * 1.2 - exit) * (r + 6.4) + Vector3(0, 20.0, 0), up * 1.2 + 180.0 - exit, 1.0, {"tall": 21.0, "wide": 6.0})
		"columns":
			var n := 4 + rng.randi() % 3
			for k in n:
				post(polar(c, r * 0.64, yaw + (k + 0.5) * 360.0 / n, 1.2 + 1.3 * (k % 3) if k % 2 else 5.0), 0.75, 6.0, String(kit.post))
		"cover":
			for k in 4:
				var a := yaw + 45.0 + k * 90.0
				wall(polar(c, r * 0.5, a - 16.0), polar(c, r * 0.5, a + 16.0), 1.3 + 0.9 * (k % 2), "stone", 0.8)
			litter(c, kit.litter, 3, 9.0, 12.0)
		"ruin":
			for k in 6:
				var a := yaw + 40.0 + k * 50.0
				if absf(wrapf(a + 10.0 - (yaw - exit + 180.0), -180.0, 180.0)) < 30.0:
					continue
				if k % 3 != 1:
					wall(polar(c, r - 0.8, a), polar(c, r - 0.8, a + 22.0), 2.2 + 1.8 * (k % 2), "stone", 0.9)
				else:
					post(polar(c, r - 0.8, a + 10.0, 4.6), 0.7, 5.4, "column")
		"lamps":
			var id := name_("sun")
			for k in 2 + int(hard * 1.5):
				thing("lamp", polar(c, r - 3.0, yaw + 90.0 + k * 90.0), {"look": id})
			litter(c, kit.litter, 4, 6.0, 9.0)
			place("gate", {"w": wide * 2.0 + 2.4, "h": 5.0, "lock": "lamps_" + id, "look": "wood"})
			walk(3.0)
			return
		"satellites":
			for k in 3:
				var p := polar(c, r + 5.2, yaw + 70.0 + k * 100.0, 1.6 + k)
				if absf(wrapf(70.0 + k * 100.0 + exit - 180.0, -180.0, 180.0)) > 34.0:
					disc(p, 2.6, 2.8, "island")
					prop("crystals", p + ahead(90.0), 0.0, k)
	if i == count - 1 or rng.randf() < 0.25:
		var p := polar(c, r - 2.6, yaw + 128.0)
		stash(p)
	if rng.randf() < 0.55 and i < count - 1:
		gate({"look": "wood" if region in [0, 1, 3] else "stone"} if not floating else {"look": "light"})


# ---------------------------------------------------------------------------
# Eigene Landschaften
# ---------------------------------------------------------------------------

## Der Hafen: Stege, Schiffe Bord an Bord, Treibgut und Kräne.
func _harbour() -> void:
	sea = 0.0
	at = Vector3(0, 5.0, 0)
	edges("sea", "bank")
	start()
	_far()
	prop("torii", off(4.0), 90.0, 3, 1.4)
	walk(12.0, 0.0, -0.8)
	paved = 0.8
	for i in 2:
		house(off(-6.0 + i * 10.0, -9.4), off(-6.0 + i * 10.0, 0.0), i, "warehouse")
	walk(10.0)
	paved = 0.0
	var quay := off(17.0)
	for i in count:
		match (i + rng.randi() % 2) % 3 if i else rng.randi() % 2:
			0:
				# Ein Steg aus Pontons
				for k in 3:
					slab(off(4.2 + k * 7.4, 0.0, -0.2), Vector3(6.6, 6.0, 3.8), "deck", span(-3.0, 3.0))
					mark(off(4.2 + k * 7.4, 0.0, -0.2))
				prop("harbor_lamp", off(11.6, 1.6, -0.2), 0.0)
				at = off(23.4)
			1:
				# Treibgut
				var from := at
				for k in 4:
					var p := from + ahead() * (3.8 + k * 5.4) + ahead(90.0) * (1.8 if k % 2 else -1.8)
					p.y = lerpf(from.y, 4.6, (k + 1.0) / 5.0) + 0.4 * (k % 2)
					slab(p, Vector3(3.6, 1.0, 3.4), "plank", span(-16.0, 16.0), {"crumble": true} if k % 2 and hard > 0.4 else {})
					mark(p)
				at = from + ahead() * 23.0
			2:
				# Ein Kran schwenkt Ladung hinüber
				var a := off(4.6)
				var b := off(14.0)
				b.y = 5.2
				place("mover", {"at": a, "to": b, "period": 7.4 - hard, "size": Vector3(4.6, 0.4, 4.6), "look": "crane"})
				mark(a)
				mark(b)
				at = off(17.6)
		var size := Vector3(span(40.0, 46.0), 9.0, span(21.0, 23.0))
		at.y = 5.0
		var c := off(1.6 + size.x * 0.5)
		ship(c, size, 0.0, [-0.35, 0.33], {"sail": pick([Color(0.46, 0.20, 0.16), Color(0.24, 0.30, 0.40), Color(0.66, 0.62, 0.54)])})
		mark(c - ahead() * (size.x * 0.44))
		court(c, 9.0)
		slab(c - ahead() * (size.x * 0.385) + Vector3(0, 2.4, 0), Vector3(6.0, 2.6, 11.0), "deck") if i % 2 else prop("crates", c + ahead(120.0) * 8.0, 0.0, i)
		slab(c + ahead(-62.0) * 9.0 + Vector3(0, 1.7, 0), Vector3(3.0, 1.9, 2.6), "deck", 6.0, {"perch": true})
		if i == 0:
			stash(c + ahead(70.0) * 9.0)
		at = c + ahead() * (size.x * 0.42)
		mark()
		at = c + ahead() * (size.x * 0.47)
		yaw += _side * span(16.0, 30.0)
		_side = -_side
	# Zurück an Land
	var from := at
	for k in 2:
		slab(from + ahead() * (4.4 + k * 6.4) + Vector3(0, 0.2, 0), Vector3(4.6, 7.0, 4.0), "deck", 0.0)
		mark(from + ahead() * (4.4 + k * 6.4) + Vector3(0, 0.2, 0))
	edges("sea", "sea")
	at = from + ahead() * 17.4 + Vector3(0, 0.4, 0)
	seabed(quay, at - ahead() * 17.0, 14.0)
	stamp(at + ahead() * 1.0, at + ahead() * 6.0, 6.0)
	at += ahead() * 4.0
	mark()
	if closing:
		_end()
	else:
		walk(6.0)


## Der Tempelplatz: jeder Weg führt zu einem Siegel, die Reihenfolge ist frei.
func _temple() -> void:
	free_order = true
	must = true
	edges("bank", "bank")
	start()
	_far()
	walk(14.0, 0.0, 0.8)
	hops(2, 2.4, {"look": kit.tread, "deep": 5.0, "size": 3.2, "water": 3.4})
	paved = 0.8
	var way_ := yaw
	var hub := at + ahead() * 20.0
	stamp(hub, hub, 22.0, "bank", "bank", 0.8)
	stamp(at, hub, 5.0)
	match region:
		3:
			giant("tree", hub + Vector3(0, -0.6, 0), 0.0, 0.8)
			post(hub + Vector3(0, 16.0, 0), 4.6, 18.0, "rock")
		_:
			giant("statue", hub + Vector3(0, 2.0, 0), way_ + 180.0, 0.6)
			post(hub + Vector3(0, 2.0, 0), 5.0, 4.0, "disc")
	for i in 8:
		prop(String(kit.light), polar(hub, 12.0, way_ + 22.5 + i * 45.0), i * 45.0)
	# Ein Ring aus Punkten um die Mitte, davon gehen die Wege ab
	var ring := {}
	var first := -1
	for q: float in [180.0, 135.0, 90.0, 45.0, 0.0, -45.0, -90.0, -135.0]:
		at = polar(hub, 15.6, way_ + q)
		mark()
		ring[q] = tip
		if first < 0:
			first = tip
	links.append([tip, first])
	var arms := mini(count, 3)
	var where: Array = [[90.0], [90.0, -90.0], [90.0, 45.0, -90.0]][arms - 1] if arms > 0 else []
	var list := ["water", "crown", "cave", "clock"]
	for i in arms:
		yaw = way_ + float(where[i])
		tip = ring[where[i]]
		at = hub + ahead() * 20.4
		mark()
		paved = 0.0
		edges("bank", "bank")
		var what: String = list.pop_at(rng.randi() % list.size())
		walk(12.0 if where[i] != 45.0 else 24.0)
		match what:
			"water":
				hops(4, 2.6, {"look": "rock", "deep": 5.0, "size": 3.2, "water": 1.8, "side": 2.0})
			"crown":
				hops(4, 2.4, {"look": "stump" if region in [0, 3] else "pillar", "deep": 12.0, "size": 3.2, "up": 6.4, "side": 1.6})
			"cave":
				tunnel(20.0, 0.0, -2.4, {"look": "cave", "w": 3.8})
				place("dark", {"at": off(-8.0), "r": 20.0, "deep": 0.7})
			"clock":
				_w_clock()
		edges("bank", "cliff")
		var c := arena(14.0)
		if i % 2:
			perches(c, 14.0, 3, String(kit.perch))
		else:
			litter(c, kit.litter, 6, 7.0, 11.0)
		if what == "water":
			giant("fall", c + ahead(-100.0) * 20.4 + Vector3(0, 18.0, 0), 80.0, 1.0, {"tall": 19.0, "wide": 6.0})
		if i == 0:
			stash(polar(c, 11.0, yaw + 130.0))
		place("portal", {"at": c + ahead() * 11.4, "yaw": rad(), "to": polar(hub, 17.6, way_ + float(where[i]) + (22.0 if where[i] < 0.0 else -22.0)), "after": arenas.size()})
	# Das Tor
	yaw = way_ - 26.0
	tip = ring[-45.0]
	at = hub + ahead() * 20.4
	mark()
	paved = 1.0
	edges("bank", "bank")
	free_count = arms
	if arms > 0:
		place("gate", {"w": 10.0, "h": 6.4, "all": [0, arms], "look": "stone"})
	walk(6.0)
	stair(4.6, {"w": 7.0})
	for i in range(arms, count):
		walk(8.0, 8.0, 0.4)
		_w_bridge()
		edges("fall", "cliff")
		var c := arena(14.0, {"exit": 20.0 if i % 2 else -20.0})
		perches(c, 14.0, 3, String(kit.perch))
	_end()


## Ein Turm, um den sich Balkone winden.
func _tower() -> void:
	const R := 15.0
	var turn_ := 78.0
	edges("meadow", "meadow")
	at = Vector3(0, 60, 0)
	start()
	_far()
	paved = 0.7
	walk(18.0, 0.0, 0.4)
	var mid := Vector3(at.x + 47.0, 0, 0)
	var y0 := at.y + 1.6
	var rise := 7.6
	var top := y0 + rise * maxi(count - 1, 0) + 10.0
	gaps.append([mid - Vector3(0.5, 0, 0), mid + Vector3(0.5, 0, 0), 46.0, 20.0, NAN])
	for z: float in [-64.0, 64.0]:
		stamp(Vector3(mid.x + 82.0, at.y - 4.0, z), Vector3(mid.x + 82.0, at.y - 4.0, z), 6.0)
	giant("fall", mid + Vector3(0, y0 + 6.0, -R - 1.0), 90.0, 1.0, {"tall": 60.0, "wide": 6.0})
	post(Vector3(mid.x, top, mid.z), R, top - 14.0, "tower")
	bridge(mid.x - at.x - R - 20.4, {"look": "stone", "wide": 5.0, "up": 1.2, "deep": 36.0, "w": 6.0})
	stamps.pop_back()
	var spot_ := func(i: float, r := R + 10.0, up := 0.0) -> Vector3:
		return polar(mid, r, -180.0 + turn_ * i, y0 + rise * i + up)
	for i in count:
		var c: Vector3 = spot_.call(i)
		var a := -180.0 + turn_ * i
		yaw = a + 90.0
		disc(c, 11.0, 2.0)
		if i > 0:
			_round(mid, R, turn_, i, spot_)
		court(c, 9.4)
		match rng.randi() % 3:
			0:
				perches(c, 11.0, 2, String(kit.perch), 2.2)
			1:
				for k in 3:
					post(polar(c, 6.4, a + 60.0 + k * 120.0, 1.0 + 1.2 * k), 0.7, 3.4, String(kit.post))
			2:
				litter(c, kit.litter, 4, 5.0, 8.5)
		if i == 1:
			stash(polar(c, 8.6, a - 60.0))
	var c: Vector3 = spot_.call(count - 1)
	if not closing:
		at = c + ahead() * 7.6
		mark()
		return
	# Mit dem Aufwind auf die Spitze
	var q := -180.0 + turn_ * (count - 1 + 0.40)
	place("wind", {"at": polar(mid, R + 6.5, q, c.y - 4.0), "r": 3.4, "h": 22.0})
	mark(polar(mid, R + 7.0, q, c.y + 4.0))
	for i in 3:
		var p := polar(mid, R + 8.6, q + 15.0 + i * 20.0, c.y + 3.0 * (i + 1.0))
		slab(p, Vector3(4.0, 1.0, 4.6), String(kit.slab), q + 15.0 + i * 20.0 + 90.0 - yaw)
		mark(p)
	var b := Vector3(mid.x, top + 1.0, mid.z)
	disc(b, 21.0, 3.0)
	at = polar(b, 18.0, q + 72.0)
	mark()
	yaw = rad_to_deg(atan2(b.z - at.z, b.x - at.x))
	mark(b)
	boss = {"at": b, "r": 18.5, "yaw": yaw}
	for i in 6:
		post(polar(b, 19.4, yaw + 30.0 + i * 50.0, 4.6), 0.7, 5.4, String(kit.post))
	giant("ring", b + ahead() * 52.0 + Vector3(0, 20.0, 0), 180.0, 1.0, {"wide": 26.0})


func _round(mid: Vector3, r: float, turn_: float, i: int, spot_: Callable) -> void:
	var from: Vector3 = spot_.call(i - 1)
	var c: Vector3 = spot_.call(i)
	var a0 := i - 0.60
	match rng.randi() % 3:
		0:
			for k in 5:
				var a := -180.0 + turn_ * (a0 + 0.13 * (k - 0.3))
				var q := polar(mid, r + 3.4, a, from.y + rise_(c, from) * (k + 1.0) / 6.0)
				slab(q, Vector3(3.8, 0.8, 4.6), String(kit.slab), a + 90.0 - yaw, {"crumble": true} if k % 2 and hard > 0.3 else {})
				mark(q)
		1:
			var q0 := polar(mid, r + 12.0, -180.0 + turn_ * a0, from.y + 0.2)
			var q1 := polar(mid, r + 12.0, -180.0 + turn_ * (i - 0.42), c.y + 0.2)
			place("mover", {"at": q0, "to": q1, "period": 8.0 - hard, "phase": 0.2 * i, "size": Vector3(4.4, 0.4, 4.4), "look": "crane"})
			mark(q0)
			mark(q1)
		2:
			var a := -180.0 + turn_ * (i - 0.5)
			var w := polar(mid, r + 8.0, a, from.y - 2.0)
			place("wind", {"at": w, "r": 3.6, "h": 13.0})
			slab(polar(mid, r + 2.6, a, from.y + 4.6), Vector3(4.6, 0.8, 4.0), String(kit.slab), a + 90.0 - yaw)
			mark(w + Vector3(0, 6.6, 0))


func rise_(c: Vector3, from: Vector3) -> float:
	return c.y - from.y
