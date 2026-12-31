class_name CoopData
## Co-op: how much stronger the enemies get with every further player. The
## host chooses it on the co-op screen, it counts for the whole room and can be
## changed at any time (net/coop.gd fits the enemies that stand there already).
##
##   CoopData.val("hp")       factor for the HP of all enemies right now
##   CoopData.val("damage")   the same for the damage they do
##
##   hp, damage   what each player after the first adds to the factor. The
##                damage grows slowly: a hit still meets one player only.

const DEFAULT := "mid"

const LEVELS := {
	"off": {"name": "Aus", "color": Color(0.6, 0.8, 1.0), "hp": 0.0, "damage": 0.0},
	"low": {"name": "Leicht", "color": Color(0.45, 1.0, 0.6), "hp": 0.25, "damage": 0.03},
	"mid": {"name": "Mittel", "color": Color(1.0, 0.85, 0.35), "hp": 0.5, "damage": 0.05},
	"high": {"name": "Stark", "color": Color(1.0, 0.45, 0.4), "hp": 0.8, "damage": 0.08},
}

const FILE := "user://coop.cfg"

## What the host has chosen, "" = unknown (net/coop.gd sets it for a guest).
static var room := ""
static var _mine := ""


## The level that counts right now.
static func current() -> String:
	if Net.is_guest():
		return room if LEVELS.has(room) else "off"   # a host with an older version has none
	if _mine == "":
		var cf := ConfigFile.new()
		cf.load(FILE)
		_mine = String(cf.get_value("room", "strength", DEFAULT))
		if not LEVELS.has(_mine):
			_mine = DEFAULT
	return _mine


static func choose(id: String) -> void:
	if not LEVELS.has(id) or Net.is_guest():
		return
	_mine = id
	var cf := ConfigFile.new()
	cf.load(FILE)
	cf.set_value("room", "strength", id)
	cf.save(FILE)


static func factor(key: String, players: int) -> float:
	return 1.0 + float(LEVELS[current()][key]) * maxi(0, players - 1)


static func val(key: String) -> float:
	if not Net.is_coop() or Versus.open or VersusData.on():
		return 1.0
	return factor(key, Net.player_count())
