extends Paint
## Baut aus den Daten der Karte (MapGen, siehe data/world/level.gd) die Welt:
## Gelände, Bauten, die Orte mit eigener Regel (places), was auf Treffer
## antwortet (objects), Kristalle, Kleintiere. Wie es aussieht, macht
## view/world_look.gd.

const SkyShard := preload("res://scripts/world/sky_shard.gd")
const Ambient := preload("res://scripts/world/ambient.gd")
const Watchfire := preload("res://scripts/world/watchfire.gd")
const SmallLife := preload("res://scripts/world/small_life.gd")
## Kinds of ObjectData.
const OBJECTS := {
	"log": preload("res://scripts/world/objects/swing_log.gd"),
	"fruit": preload("res://scripts/world/objects/blast_fruit.gd"),
	"bell": preload("res://scripts/world/objects/temple_bell.gd"),
	"mirror": preload("res://scripts/world/objects/sun_mirror.gd"),
	"crane": preload("res://scripts/world/objects/crane_load.gd"),
	"crystal": preload("res://scripts/world/objects/rift_crystal.gd"),
	"stash": preload("res://scripts/world/objects/stash.gd"),
	"lamp": preload("res://scripts/world/objects/lamp.gd"),
	"shift": preload("res://scripts/world/objects/shift.gd"),
}

## Orte mit eigener Regel (level.gd `place`).
const PLACES := {
	"gate": preload("res://scripts/world/places/gate.gd"),
	"portal": preload("res://scripts/world/places/portal.gd"),
	"mover": preload("res://scripts/world/places/mover.gd"),
	"lift": preload("res://scripts/world/places/lift.gd"),
	"crumble": preload("res://scripts/world/places/crumble.gd"),
	"group": preload("res://scripts/world/places/group.gd"),
	"two_worlds": preload("res://scripts/world/places/two_worlds.gd"),
	"fire": preload("res://scripts/world/places/fire.gd"),
	"boulders": preload("res://scripts/world/places/boulders.gd"),
	"chaser": preload("res://scripts/world/places/chaser.gd"),
	"water": preload("res://scripts/world/places/water.gd"),
	"worm": preload("res://scripts/world/places/worm.gd"),
	"wind": preload("res://scripts/world/places/wind.gd"),
	"dark": preload("res://scripts/world/places/dark.gd"),
	"trial": preload("res://scripts/world/places/trial.gd"),
	"voyage": preload("res://scripts/world/places/voyage.gd"),
	"black_sun": preload("res://scripts/world/places/black_sun.gd"),
	"beacon": preload("res://scripts/world/places/beacon.gd"),
}

## Act IV look (StoryData.is_warped): wrong colors.
var warped := false
var _theme: Dictionary
## Die festen Körper der Karte.
var _bodies: Node3D


func _ready() -> void:
	var lay := StageData.layout(GameState.stage)
	MapGen.current = lay
	MapGen.trial = {}
	_theme = StageData.theme(GameState.stage)
	warped = StoryData.is_warped(GameState.stage) and not VersusData.on()
	if warped:
		# Act IV: the void's bad copy of the region. Dark ground, sick edge.
		_theme = _theme.duplicate()
		_theme.ground = Color(_theme.ground).darkened(0.45).lerp(Color(0.1, 0.02, 0.16), 0.5)
		_theme.edge = Color(_theme.edge).lerp(Color(0.75, 0.3, 1.0), 0.65)
	_bodies = Node3D.new()
	add_child(_bodies)
	MapGen.lands = lay.sections.map(func(s: Dictionary) -> Land: return Land.new(s))
	for i in lay.sections.size():
		var s: Dictionary = lay.sections[i]
		MapGen.lands[i].build(_bodies)
		for w: Dictionary in s.works + MapGen.lands[i].wild(s.works):
			if w.has("off") and w.off > 14.0:
				continue   # dort kommt keiner hin
			w["body"] = Works.build(_bodies, w)
	if View.on:
		View.place.build(self)
	for v: Vector3 in lay.shards:
		_put(SkyShard.new(), v)
	var fire := StoryData.watchfire(GameState.stage) if not VersusData.on() and not lay.boss.is_empty() else ""
	if fire != "":
		var wf := Watchfire.new()
		wf.lit = fire == "lit"
		wf.keeper = StoryData.keeper(GameState.stage)
		# Hinten am Rand, nicht mitten im Kampf.
		var a: float = lay.boss.yaw
		var at: Vector3 = lay.boss.at + Vector3(cos(a), 0, sin(a)) * (float(lay.boss.r) - 90.0)
		_put(wf, at)
	for pl: Dictionary in lay.places:
		var p: Node2D = PLACES[pl.kind].new()
		p.place = pl
		p.ground = _theme.ground
		p.edge = _theme.edge
		add_child(p)
	for i in lay.objects.size():
		var d: Dictionary = lay.objects[i]
		var o: Node2D = OBJECTS[d.kind].new()
		o.id = i
		o.look = String(d.look)
		o.ground = _theme.ground
		o.edge = _theme.edge
		_put(o, d.at, d.yaw)
	add_child(SmallLife.new())
	var amb := Ambient.new()
	amb.style = String(_theme.get("skyline", "roofs"))
	add_child(amb)


## Setzt einen Knoten an einen Ort der Karte (px), gedreht um `yaw`.
func _put(n: Node2D, at: Vector3, yaw := 0.0) -> void:
	n.position = Vector2(at.x, at.y)
	if not Deep.flat:
		n.depth = at.z
		n.lane = Deep.lane_of(Vector2(cos(yaw), sin(yaw)))
	add_child(n)
