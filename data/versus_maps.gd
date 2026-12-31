class_name VersusMaps
## The nine maps of the versus mode, built by hand around the point zero. Turned
## by half a circle they are the same, so no team has the better side.
##
## layout() gives the same plain data as the map generator (data/map_gen.gd),
## and on top of it:
##   spawns  [Vector3] first the places of one side, then those of the other
##   fires   [Vector3] five watchfires (medium and large maps)
##   extras  [{kind, ...}] what the map does on its own (scripts/versus/arena.gd)
##   field   how far from the middle one fights, ceiling how high one can fly

const SIZES := {
	"small": {"name": "Klein", "players": "2 bis 4"},
	"medium": {"name": "Mittel", "players": "4 bis 8"},
	"large": {"name": "Groß", "players": "8 bis 12"},
}
## stage: the story stage whose region, light and music it borrows.
const MAPS := {
	"square": {"name": "Dorfplatz", "size": "small", "stage": 1, "desc": "Zwei Dächer, die unter dir wegbrechen"},
	"storm": {"name": "Sturmdeck", "size": "small", "stage": 2, "desc": "Brecher spülen alle weg, die unten stehen"},
	"throne": {"name": "Throntreppe", "size": "small", "stage": 3, "desc": "Wer oben steht, füllt den Overdrive schneller"},
	"mirrors": {"name": "Spiegelsaal", "size": "medium", "stage": 13, "desc": "Schlag einen Spiegel, und er wirft einen Lichtstrahl"},
	"doors": {"name": "Tempel der Türen", "size": "medium", "stage": 4, "desc": "Türen führen jede Minute woandershin"},
	"fleet": {"name": "Sinkende Flotte", "size": "medium", "stage": 7, "desc": "Drei Schiffe, eins davon sinkt immer wieder"},
	"bells": {"name": "Glockenstadt", "size": "large", "stage": 6, "desc": "Gassen und Dächer, eine Glocke betäubt alle in der Nähe"},
	"tree": {"name": "Riesenbaum", "size": "large", "stage": 14, "desc": "Pilze schleudern dich in die Krone"},
	"sky": {"name": "Zerbrochener Himmel", "size": "large", "stage": 5, "desc": "Inseln, Wind und Risse, die den Rand verbinden"},
}

static var _cache := {}


## The same plain data as a story map (data/map_gen.gd, drawn in
## data/world/stages/duel.gd), and what is said above.
static func layout(id: String) -> Dictionary:
	if not _cache.has(id):
		var b: Level = preload("res://data/world/stages/duel.gd").new()
		b.map = id
		var m := MapGen.single(b, int(MAPS[id].stage), 11)
		m["versus"] = id
		m["field"] = b.field * MapGen.M
		m["ceiling"] = -b.ceiling * MapGen.M
		m["spawns"] = MapGen._to_px(b.spawns)
		m["fires"] = MapGen._to_px(b.fires)
		m["extras"] = MapGen._to_px(b.extras)
		m["start"] = m.spawns[0]
		_cache[id] = m
	return _cache[id]
