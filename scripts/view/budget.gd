class_name Budget
extends RefCounted
## Der Leistungsmodus: wie viel Schönheit sich das Bild gerade leisten kann.
## Er wächst mit der Zahl der Figuren (Mitspieler, Klone, Gegner in der Nähe),
## damit zwölf Leute nicht zwölfmal so viele Funken, Lichter und Schatten
## kosten. Kommt das Gerät trotzdem nicht mit, legt View._spare nach.
##
## Nur fürs Auge: Treffer, Tempo und Regeln sind auf jeder Stufe gleich, jeder
## im Raum darf es anders eingestellt haben.
##
## Stufen: 0 alles, 1 etwas weniger Funken, 2 dazu Lichter, ferne Haltungen und
## Kleinkram, 3 dazu Schatten der Karte und Schals in der Ferne, 4 nur das Nötigste.

const TOP := 4
const AUTO := "auto"
const MOST := "max"
const OFF := "off"

## Ab so vielen Figuren die nächste Stufe.
const STEPS_PHONE := [4.0, 7.0, 10.0]
const STEPS_PC := [9.0, 14.0]
const CLOSE := 45.0             # m; fernere Gegner zählen nicht

const SHARE := [1.0, 0.75, 0.55, 0.4, 0.28]        # Partikel
const BLASTS := [1.0, 0.9, 0.7, 0.5, 0.4]          # Effekte auf einmal
const LAMPS := [99, 14, 8, 5, 2]                   # Lichter von Effekten
const PARTS := [99, 99, 6, 4, 3]                   # Netze je Geschoss
const LINES := [864.0, 800.0, 720.0, 640.0, 540.0] # Bildzeilen der Welt (Handy)
const PC_SCALE := [1.0, 1.0, 1.0, 0.85, 0.7]
const COARSE := [1.0, 1.5, 2.0, 3.0, 4.0]          # Bildpunkte, um die eine Figur gröber sein darf
const SEEN := [0.0, 0.0, 45.0, 30.0, 20.0]         # so viele Größen weit sichtbar

static var level := 0
static var load_now := 0.0      # Figuren, die gerade zählen
static var slow := 0            # was das Messen dazulegt
static var _calm := 0.0
static var _lamps: Array[Light3D] = []


static func mode() -> String:
	return Settings.performance


## Alle halbe Sekunde (View): Stufe aus der Zahl der Figuren. true = neu.
static func measure(rigs: Array, eye: Vector3, delta: float) -> bool:
	var n := 0.0
	for r: Rig in rigs:
		if r is HeroLook:
			n += 1.0
		elif r.visible and r.global_position.distance_squared_to(eye) < CLOSE * CLOSE:
			n += 0.6
	load_now = n
	var goal := goal_for(n)
	if goal < level:
		# Erst wenn es eine Weile ruhiger ist: sonst springt das Bild hin und her.
		_calm += delta
		if _calm < 6.0 and mode() != OFF:
			return false
	_calm = 0.0
	if goal == level:
		return false
	level = goal
	return true


static func goal_for(n: float) -> int:
	if mode() == OFF:
		return 0
	var out := slow
	for s: float in (STEPS_PC if WorldLook.fine else STEPS_PHONE):
		if n >= s:
			out += 1
	if mode() == MOST:
		out = maxi(out, 3) + (1 if n >= 7.0 else 0)
	return mini(out, TOP)


## Noch eine Stufe, wenn es ruckelt.
static func more() -> void:
	if mode() != OFF:
		slow = mini(slow + 1, TOP)


static func fresh() -> void:
	slow = 0
	level = 0
	_calm = 0.0


## Anteil der Partikel; ab der ersten Stufe teilen sich alle Figuren dieselbe
## Menge.
static func share() -> float:
	var k: float = SHARE[level]
	return k if level == 0 else k * clampf(8.0 / maxf(load_now, 1.0), 0.6, 1.0)


static func blasts(full: int) -> int:
	return maxi(6, int(full * BLASTS[level]))


## Ein Licht, das ein Effekt mitbringt. Nur die nächsten leuchten.
static func lamp(l: Light3D) -> void:
	_lamps.append(l)
	if level > 0 and _lamps.size() > LAMPS[level]:
		l.visible = false   # bis sort_lamps nachgesehen hat


static func sort_lamps(at: Vector3) -> void:
	_lamps = _lamps.filter(func(l: Variant) -> bool: return is_instance_valid(l) and l.is_inside_tree())
	if _lamps.size() > LAMPS[level]:
		_lamps.sort_custom(func(a: Light3D, b: Light3D) -> bool:
			return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for i in _lamps.size():
		_lamps[i].visible = i < LAMPS[level]


## So weit ist ein Ding dieser Größe (m) zu sehen; 0 = immer.
static func seen(size: float) -> float:
	return 0.0 if SEEN[level] == 0.0 or size > 12.0 else maxf(14.0, size * SEEN[level])


## Jedes wievielte Bild sich eine Figur in dieser Entfernung (m) neu bewegt.
static func pace(d: float, behind: bool) -> int:
	if behind:
		return 4
	if level < 2 or d < 10.0:
		return 1
	return 3 if level >= 4 and d > 20.0 else 2
