class_name Level
extends RefCounted
## Das Zeichenbrett für Karten. Ein Entwurf (data/world/stages) führt einen
## Stift durch den Raum: gehen, abbiegen, klettern, springen, eine Arena
## öffnen. Daraus entstehen
##   stamps   Strecken und Plätze, aus denen das Gelände wird (world/land.gd)
##   works    Bauten: Mauern, Pfeiler, Dächer, Brücken (world/works.gd)
##   nodes    der Weg, Punkt für Punkt, und links: was verbunden ist
##   arenas   wo die Gruppen stehen, places und objects: was sich bewegt,
##            was auf Treffer antwortet
##
## Maße in Metern, y nach oben. Blickrichtung 0 zeigt nach +x, positive Winkel
## drehen nach rechts (+z). Laufen: 6,8 m/s. Ein Sprung trägt 3 m hoch und 5 m
## weit, der doppelte 5,5 m hoch und 10 m weit; an Kanten bis 2 m über den
## Füßen zieht man sich hoch.

## Was neben dem Weg geschieht: [Anstieg, auf so viel Metern, danach je Meter].
const EDGES := {
	"cliff": [11.0, 4.0, 0.30],     # Felswand
	"wall": [21.0, 5.5, 0.35],      # Schlucht
	"bank": [2.4, 3.4, 0.16],       # Böschung, dahinter Wald und Hang
	"meadow": [0.5, 5.0, 0.05],     # offenes Land
	"fall": [-26.0, 5.0, -0.10],    # Abgrund mit Aussicht
	"slope": [-6.0, 9.0, -0.12],    # Hang hinunter
	"sea": [-10.0, 4.0, -0.02],
}

var stage := 1
var act := 1
var region := 0
## So viele Gruppen soll dieser Abschnitt aufnehmen.
var count := 4
## Erster und letzter Abschnitt der Karte.
var opening := true
var closing := true
var rng := RandomNumberGenerator.new()

var at := Vector3.ZERO
var yaw := 0.0                # Grad
var wide := 3.4               # halbe Breite des Wegs
var right := "cliff"
var left := "cliff"
var paved := 0.0
var tip := -1                 # der Punkt, an dem der Weg gerade steht

var stamps: Array = []
var gaps: Array = []
var works: Array = []
var nodes := PackedVector3Array()
var links: Array = []
var arenas: Array = []
var places: Array = []
var objects: Array = []
var shards: Array = []
var zones: Array = []
var boss := {}
var floating := false
var sea := NAN
## Die Gruppen dürfen in beliebiger Reihenfolge fallen / der Weg braucht sie.
var free_order := false
var free_count := -1          # so viele davon, -1 = alle
var must := false
var groups := {}
var weather := ""             # "wind" über dem ganzen Abschnitt
var mood := ""                # Licht, das vom Gebiet abweicht (view/world_look.gd)
var _notes := {}              # gemerkte Stellen


## Der Entwurf selbst.
func lay() -> void:
	pass


func setup(n: int, seed_value: int, groups: int) -> void:
	stage = n
	act = StoryData.act(n)
	region = (maxi(n, 1) - 1) % 5
	count = groups
	rng.seed = seed_value * 7919 + 101


# ---------------------------------------------------------------------------
# Richtung
# ---------------------------------------------------------------------------

func ahead(angle := 0.0) -> Vector3:
	var a := deg_to_rad(yaw + angle)
	return Vector3(cos(a), 0, sin(a))


## Eine Stelle, vom Stift aus gesehen: vor, rechts, hoch.
func off(f: float, r := 0.0, u := 0.0) -> Vector3:
	return at + ahead() * f + ahead(90.0) * r + Vector3(0, u, 0)


func rad(angle := 0.0) -> float:
	return deg_to_rad(yaw + angle)


func edges(r: String, l: String) -> void:
	right = r
	left = l


func turn(a: float) -> void:
	yaw += a


## Eine Stelle merken und dorthin zurück (Abzweige).
func save(key: String) -> void:
	_notes[key] = [at, yaw, tip, wide, right, left, paved]


func back(key: String, angle := 0.0) -> void:
	var n: Array = _notes[key]
	at = n[0]
	yaw = n[1] + angle
	tip = n[2]
	wide = n[3]
	right = n[4]
	left = n[5]
	paved = n[6]


## Der Weg erreicht eine gemerkte Stelle.
func meet(key: String) -> void:
	links.append([tip, _notes[key][2]])


# ---------------------------------------------------------------------------
# Der Weg
# ---------------------------------------------------------------------------

func mark(p := Vector3.INF) -> int:
	p = at if p == Vector3.INF else p
	if tip >= 0 and nodes[tip].distance_to(p) < 0.5:
		return tip
	nodes.append(p)
	if tip >= 0:
		links.append([tip, nodes.size() - 1])
	tip = nodes.size() - 1
	return tip


func start() -> void:
	stamp(at, at, wide + 2.5)
	mark()


func stamp(a: Vector3, b: Vector3, w: float, r := "", l := "", pave := -1.0) -> void:
	if a.is_equal_approx(b):
		# Auch ein Platz hat eine Richtung: links und rechts.
		a -= ahead() * 0.4
		b += ahead() * 0.4
		w -= 0.3
	stamps.append([a, b, w, EDGES[r if r else right], EDGES[l if l else left], paved if pave < 0.0 else pave])


## Gehen: `d` Meter, dabei `bend` Grad drehen und `up` Meter steigen.
func walk(d: float, bend := 0.0, up := 0.0, w := -1.0) -> void:
	var from_w := wide
	if w > 0.0:
		wide = w
	var n := maxi(1, int(ceilf(d / 5.0)))
	for i in n:
		yaw += bend / n * 0.5
		var to := at + ahead() * (d / n) + Vector3(0, up / n, 0)
		stamp(at, to, lerpf(from_w, wide, (i + 1.0) / n))
		at = to
		yaw += bend / n * 0.5
		if i % 2 == 1 or i == n - 1:
			mark()


## Gehen bis zu einer Stelle, geradeaus.
func to(p: Vector3, w := -1.0) -> void:
	var d := p - at
	yaw = rad_to_deg(atan2(d.z, d.x))
	walk(Vector2(d.x, d.z).length(), 0.0, d.y, w)


## Etwas Tiefes voraus: von hier `d` Meter weit, `deep` unter dem Weg.
## water: mit Wasser darin (Höhe unter dem Weg).
func gap(d: float, deep := 20.0, w := 13.0, water := NAN) -> void:
	var a := off(0.6)
	var b := off(d - 0.6)
	gaps.append([a.lerp(b, 0.5) - ahead(90.0) * w, a.lerp(b, 0.5) + ahead(90.0) * w, d * 0.5 + 1.0, at.y - deep, NAN if is_nan(water) else at.y - water])


## Springen: über `d` Meter hinweg, `up` höher (tiefer) landen.
func leap(d: float, up := 0.0, deep := 20.0) -> void:
	if d > 1.5 and not floating:
		gap(d, deep)
	at += ahead() * d + Vector3(0, up, 0)
	stamp(at + ahead() * 1.2, at + ahead() * 2.4, wide)
	at += ahead() * 1.8
	mark()


## Tritte über einen Abgrund: n Stück mit `d` Metern Luft dazwischen.
## how: up (gesamt), size, look, side (Ausschlag), deep, water, kind.
func hops(n: int, d: float, how := {}) -> void:
	var size: float = how.get("size", 3.2)
	var up: float = how.get("up", 0.0)
	var side: float = how.get("side", 1.4)
	var look: String = how.get("look", "rock")
	var deep: float = how.get("deep", 20.0)
	if not floating:
		gap(n * (size + d) + d, deep, how.get("w", 14.0), how.get("water", NAN))
	var from := at
	for i in n:
		var f := (i + 0.5) * size + (i + 1) * d
		var c := from + ahead() * f + ahead(90.0) * (side * (1.0 if i % 2 == 0 else -1.0)) + Vector3(0, up * (i + 1.0) / (n + 1.0), 0)
		step(c, size, look, deep, i, how)
		mark(c)
	at = from + ahead() * (n * (size + d) + d) + Vector3(0, up, 0)
	stamp(at + ahead() * 1.4, at + ahead() * 2.6, wide)
	at += ahead() * 2.0
	mark()


## Ein einzelner Tritt; `c` ist die Mitte seiner Oberseite.
func step(c: Vector3, size: float, look := "rock", deep := 20.0, i := 0, how := {}) -> void:
	var item := {"look": look, "yaw": rad(rng.randf_range(-14.0, 14.0)), "n": i}
	for k in ["frail", "group", "crumble", "perch"]:
		if how.has(k):
			item[k] = how[k]
	match look:
		"rock", "pillar", "column", "stump", "island", "disc":
			item.merge({"k": "post", "at": c, "r": size * 0.5, "h": deep + 3.0 if look != "island" else size * 1.2})
		_:
			item.merge({"k": "slab", "at": c, "size": Vector3(size, how.get("thick", 0.5), size)})
	works.append(item)


## Klettern: Absätze an einer Wand hinauf zu einem Platz `h` höher.
func climb(h: float, how := {}) -> void:
	var n := maxi(1, int(ceilf(h / float(how.get("rise", 2.3)))) - 1)
	var look: String = how.get("look", "ledge")
	var run: float = how.get("run", 2.5)
	var from := at
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for i in n:
		var c := from + ahead() * ((i + 0.6) * run) + ahead(90.0) * (side * float(how.get("side", 1.7)) * (1.0 if i % 2 == 0 else -1.0)) + Vector3(0, h * (i + 1.0) / (n + 1.0), 0)
		works.append({"k": "slab", "at": c, "size": Vector3(run + 0.7, h * (i + 1.0) / (n + 1.0) + 2.0, float(how.get("size", 3.4))), "yaw": rad(rng.randf_range(-7.0, 7.0)), "look": look, "n": i})
		mark(c)
	# Die Stufen stehen auf dem Boden davor, nicht im Hang des nächsten Stücks.
	stamp(from, from + ahead() * maxf(0.5, (n - 0.6) * run), wide)
	at = from + ahead() * ((n + 0.35) * run) + Vector3(0, h, 0)
	stamp(at + ahead() * 1.0, at + ahead() * 2.6, wide)
	at += ahead() * 1.8
	mark()


## Eine Treppe.
func stair(h: float, how := {}) -> void:
	var d := absf(h) * float(how.get("run", 1.7))
	var w: float = how.get("w", wide * 1.5)
	var a := at
	var b := at + ahead() * d + Vector3(0, h, 0)
	works.append({"k": "ramp", "a": a, "b": b, "w": w, "look": how.get("look", "stone")})
	stamps.append([a - Vector3(0, 0.5, 0), b - Vector3(0, 0.5, 0), w * 0.5 + 0.3, EDGES[right], EDGES[left], paved])
	at = b
	mark()
	stamp(at + ahead() * 0.8, at + ahead() * 2.0, wide)
	at += ahead() * 1.4
	mark()


## Eine Brücke über einen Abgrund.
func bridge(d: float, how := {}) -> void:
	var up: float = how.get("up", 0.0)
	if not floating:
		gap(d, how.get("deep", 22.0), how.get("w", 16.0), how.get("water", NAN))
	var a := at
	var b := at + ahead() * d + Vector3(0, up, 0)
	works.append({"k": "bridge", "a": a, "b": b, "w": how.get("wide", 2.6), "look": how.get("look", "rope"), "holes": how.get("holes", [])})
	var n := maxi(1, int(d / 9.0))
	for i in n:
		var q := (i + 1.0) / (n + 1.0)
		if not (how.get("holes", []) as Array).any(func(h: Array) -> bool: return q > h[0] - 0.03 and q < h[1] + 0.03):
			mark(a.lerp(b, q))
	at = b
	stamp(at + ahead() * 0.8, at + ahead() * 2.0, wide)
	at += ahead() * 1.4
	mark()


## Ein Gang durch den Berg.
func tunnel(d: float, bend := 0.0, up := 0.0, how := {}) -> void:
	var r := right
	var l := left
	edges("wall", "wall")
	var w: float = how.get("w", 3.4)
	var n := maxi(1, int(ceilf(d / 5.0)))
	for i in n:
		var a := at
		walk(d / n, bend / n, up / n, w)
		works.append({"k": "vault", "a": a, "b": at, "w": w, "h": how.get("h", 5.2), "look": how.get("look", "cave"), "n": i, "lamp": i % 2 == 0})
	edges(r, l)


## Eine Arena: ein offener Platz mit Halbmesser r. opts: late, bare, tight,
## exit (Grad, in die der Weg sie verlässt), up (Stufe hinein).
func arena(r: float, opts := {}) -> Vector3:
	var c := at + ahead() * (r * 0.82)
	stamp(c, c, r, opts.get("r", ""), opts.get("l", ""), opts.get("pave", paved))
	stamp(at, c, wide)
	var a := {"at": c, "r": r - 0.8, "node": 0, "yaw": yaw}
	for k in ["late", "bare", "tight"]:
		if opts.has(k):
			a[k] = opts[k]
	a.node = mark(c)
	arenas.append(a)
	yaw += float(opts.get("exit", 0.0))
	at = c + ahead() * (r * 0.9)
	mark()
	return c


## Eine Arena, deren Boden schon da ist: ein Deck, eine Scheibe, ein Dach.
func court(c: Vector3, r: float, opts := {}) -> void:
	var a := {"at": c, "r": r, "node": mark(c), "yaw": yaw}
	for k in ["late", "bare", "tight"]:
		if opts.has(k):
			a[k] = opts[k]
	arenas.append(a)


## Eine runde Scheibe als Boden, `c` Mitte der Oberseite.
func disc(c: Vector3, r: float, h := 1.6, look := "disc", how := {}) -> void:
	post(c, r, h, look, how)


## Meeresgrund unter einer Strecke: hier trägt nichts.
func seabed(a: Vector3, b: Vector3, w := 14.0, deep := 9.0) -> void:
	stamps.append([Vector3(a.x, sea - deep, a.z), Vector3(b.x, sea - deep, b.z), w, EDGES.sea, EDGES.sea, 0.0])


## Eine Stelle auf dem Kreis um c.
static func polar(c: Vector3, r: float, angle: float, up := 0.0) -> Vector3:
	return c + Vector3(cos(deg_to_rad(angle)) * r, up, sin(deg_to_rad(angle)) * r)


## Den Stift umsetzen, ohne etwas zu bauen; `mark` verbindet mit dem Punkt davor.
func jump_to(p: Vector3, angle := NAN) -> void:
	at = p
	if not is_nan(angle):
		yaw = angle


## Eine Bohle von a nach b (Oberseiten), auch schräg.
func plank(a: Vector3, b: Vector3, w := 1.7, look := "wood") -> void:
	works.append({"k": "bridge", "a": a, "b": b, "w": w, "look": look, "holes": []})


## Ein Platz ohne Kampf.
func plaza(r: float, exit := 0.0, pave := -1.0) -> Vector3:
	var c := at + ahead() * (r * 0.85)
	stamp(c, c, r, "", "", pave)
	stamp(at, c, wide)
	mark(c)
	yaw += exit
	at = c + ahead() * (r * 0.9)
	mark()
	return c


## Der Platz des Bosses, das Ende der Karte.
func throne(r := 19.0, opts := {}) -> Vector3:
	var c := at + ahead() * (r * 0.9)
	stamp(c, c, r, opts.get("r", ""), opts.get("l", ""), opts.get("pave", paved))
	stamp(at, c, wide)
	mark(c)
	boss = {"at": c, "r": minf(r - 1.0, 18.5), "yaw": yaw}
	return c


# ---------------------------------------------------------------------------
# Bauten
# ---------------------------------------------------------------------------

## Eine ebene Fläche: `c` Mitte der Oberseite, size: lang, dick, breit.
func slab(c: Vector3, size: Vector3, look := "stone", angle := 0.0, how := {}) -> void:
	var item := {"k": "slab", "at": c, "size": size, "yaw": rad(angle), "look": look, "n": works.size()}
	item.merge(how)
	works.append(item)


func post(c: Vector3, r: float, h: float, look := "pillar", how := {}) -> void:
	var item := {"k": "post", "at": c, "r": r, "h": h, "look": look, "yaw": rad(rng.randf() * 90.0), "n": works.size()}
	item.merge(how)
	works.append(item)


## Ein Schiff: c Mitte des Decks, size: lang, tief, breit, angle: wohin der Bug
## zeigt. masts: Stellen auf der Länge (-0.5 Heck bis 0.5 Bug).
func ship(c: Vector3, size: Vector3, angle := 0.0, masts := [-0.2, 0.2], how := {}) -> void:
	var item := {"k": "hull", "at": c, "size": size, "yaw": rad(angle), "n": works.size()}
	item.merge(how)
	works.append(item)
	for t: float in masts:
		var h: float = how.get("mast", clampf(size.x * 0.42, 8.0, 17.0))
		works.append({"k": "post", "at": c + ahead(angle) * (t * size.x) + Vector3(0, h, 0), "r": 0.34, "h": h, "look": "mast", "yaw": rad(angle), "n": works.size(), "sail": how.get("sail", Color(0.66, 0.62, 0.54))})


## Eine Mauer von a nach b (Fußpunkte).
func wall(a: Vector3, b: Vector3, h: float, look := "stone", thick := 0.8) -> void:
	works.append({"k": "wall", "a": a, "b": b, "h": h, "thick": thick, "look": look})


## Ein Ding aus dem Fundus (view/scenery.gd), mit festem Körper.
func prop(kind: String, c: Vector3, angle := 0.0, n := -1, k := 1.0) -> void:
	works.append({"k": "prop", "at": c, "make": kind, "n": n if n >= 0 else rng.randi() % 9, "yaw": rad(angle), "scale": k})


## Ein Wahrzeichen (view/giants.gd): groß, von weitem zu sehen, ohne Körper.
func giant(kind: String, c: Vector3, angle := 0.0, k := 1.0, how := {}) -> void:
	var item := {"k": "giant", "at": c, "make": kind, "n": works.size(), "yaw": rad(angle), "scale": k}
	item.merge(how)
	works.append(item)


## Ein Haus, die Tür zu `look_at`.
func house(c: Vector3, look_at: Vector3, n := -1, kind := "house", k := 1.0) -> void:
	works.append({"k": "prop", "at": c, "make": kind, "n": n if n >= 0 else rng.randi() % 9, "yaw": atan2(look_at.z - c.z, look_at.x - c.x) - PI * 0.5, "scale": k})


## Verstreut n Dinge auf einem Ring um c.
func litter(c: Vector3, kinds: Array, n: int, r0: float, r1: float, k := 1.0) -> void:
	for i in n:
		for attempt in 12:
			var a := rng.randf() * TAU
			var p := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(r0, r1)
			if _clear(p, 2.2):
				works.append({"k": "prop", "at": p, "make": kinds[rng.randi() % kinds.size()], "n": rng.randi() % 9, "yaw": rng.randf() * TAU, "scale": k * rng.randf_range(0.85, 1.2), "loose": true})
				break


## Ist um p Platz: kein Bau, kein Stück des Wegs?
func _clear(p: Vector3, r: float) -> bool:
	for w: Dictionary in works:
		if w.has("at") and w.k != "giant":
			var big := r + (float(w.r) if w.has("r") else (Vector2(w.size.x, w.size.z).length() * 0.5 if w.has("size") else 1.6))
			if Vector2(p.x - w.at.x, p.z - w.at.z).length() < big:
				return false
	for l: Array in links:
		var q := Geometry3D.get_closest_point_to_segment(p, nodes[l[0]], nodes[l[1]])
		if Vector2(p.x - q.x, p.z - q.z).length() < 2.6 and absf(q.y - p.y) < 6.0:
			return false
	return true


## Erhöhte Plätze am Rand einer Arena, von denen Schützen schießen.
func perches(c: Vector3, r: float, n: int, look := "stone", h := 2.3) -> void:
	for i in n:
		var a := rad(65.0 + 360.0 * (i + rng.randf_range(-0.15, 0.15)) / n)
		var p := c + Vector3(cos(a), 0, sin(a)) * (r * 0.72)
		var up := h * rng.randf_range(0.9, 1.15)
		works.append({"k": "slab", "at": p + Vector3(0, up, 0), "size": Vector3(3.6, up + 1.0, 3.6), "yaw": a, "look": look, "n": i, "perch": true, "round": c})


## Ein Podest, das in einem Haus oder einem anderen Bau steckt, rückt auf
## seinem Kreis weiter, bis es frei steht.
func _make_room(w: Dictionary) -> void:
	var c: Vector3 = w.round
	var arm: Vector3 = w.at - c
	w.erase("round")
	for turn: float in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 48.0, -48.0]:
		var p := c + arm.rotated(Vector3.UP, -rad(turn))
		if not works.any(func(o: Dictionary) -> bool: return o != w and _in_building(p, o, c.y)):
			w.at = p
			w.yaw += rad(turn)
			return


func _in_building(p: Vector3, o: Dictionary, floor_y: float) -> bool:
	if not o.has("at"):
		return false
	var half: Vector2
	if o.k == "prop" and "house" in String(o.make):
		half = Vector2(4.6, 3.6) * float(o.get("scale", 1.0))
	elif o.k == "slab" and o.at.y > floor_y + 0.5 and o.at.y - o.size.y < floor_y + 5.0:
		half = Vector2(o.size.x, o.size.z) * 0.5
	else:
		return false
	var d := Vector2(p.x - o.at.x, p.z - o.at.z).rotated(-float(o.get("yaw", 0.0)))
	return absf(d.x) < half.x + 1.8 and absf(d.y) < half.y + 1.8


func place(kind: String, how := {}) -> Dictionary:
	var p := {"kind": kind, "at": at, "yaw": rad()}
	p.merge(how, true)
	places.append(p)
	return p


func thing(kind: String, p: Vector3, how := {}) -> void:
	var o := {"kind": kind, "look": "", "at": p, "yaw": rad()}
	o.merge(how, true)
	objects.append(o)


## Ein Tor, das aufgeht, wenn die Gruppe davor besiegt ist (oder alle bis hier).
func gate(how := {}) -> void:
	place("gate", {"w": wide * 2.0 + 2.0, "h": 4.6, "after": arenas.size()}.merged(how, true))
	walk(3.0)


## Ein Riss in der Luft, der anderswohin führt.
func rift(to_at: Vector3, how := {}) -> void:
	place("portal", {"to": to_at}.merged(how, true))


## Ein Schatz am Ende eines Umwegs.
func stash(p: Vector3) -> void:
	thing("stash", p)


## Noch so viele Arenen fehlen.
func left_over() -> int:
	return count - arenas.size()


# ---------------------------------------------------------------------------
# Fertig
# ---------------------------------------------------------------------------

## Bauten, die brechen oder kommen und gehen, werden Orte mit eigener Regel.
func settle() -> void:
	for w: Dictionary in works:
		if w.has("round"):
			_make_room(w)
	var still := []
	for w: Dictionary in works:
		if w.get("crumble", false):
			places.append({"kind": "crumble", "at": w.get("at", w.get("a")), "yaw": 0.0, "work": w})
		elif w.has("group"):
			var g: Dictionary = groups[w.group]
			if not g.has("works"):
				g.merge({"kind": "group", "at": w.get("at", w.get("a")), "yaw": 0.0, "works": []})
				places.append(g)
			g.works.append(w)
		else:
			still.append(w)
	works = still


## Eine Gruppe von Bauten, die zusammen da ist oder nicht (places/group.gd).
## Danach gehören alle neuen Bauten mit {"group": id} dazu.
func group(id: String, how: Dictionary) -> void:
	groups[id] = how


func finish(seed_value: int) -> Dictionary:
	return {"stamps": stamps, "gaps": gaps, "region": region, "floating": floating, "sea": sea, "seed": seed_value % 100000,
		"mood": mood, "works": works}


const LISTS := ["stamps", "gaps", "works", "arenas", "places", "objects", "shards", "zones"]


## Verschiebt alles.
func shift(by: Vector3) -> void:
	for key: String in LISTS:
		set(key, _moved(get(key), by))
	for i in nodes.size():
		nodes[i] += by
	if not boss.is_empty():
		boss.at += by
	if not is_nan(sea):
		sea += by.y
	for g: Array in gaps:
		g[3] += by.y
		g[4] += by.y
	at += by


const _FIXED := ["size", "travel"]

static func _moved(v: Variant, by: Vector3, key := "") -> Variant:
	match typeof(v):
		TYPE_VECTOR3:
			return v if key in _FIXED else v + by
		TYPE_ARRAY:
			return (v as Array).map(func(e: Variant) -> Variant: return _moved(e, by, key))
		TYPE_DICTIONARY:
			var out := {}
			for k: String in v:
				out[k] = _moved(v[k], by, k)
			return out
	return v
