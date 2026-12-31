class_name PrologueData
## The prologue "Der letzte Unterricht": Vael teaches the Wacht the base
## skills in the Waldtempel, before the rift. It is the tutorial at the same
## time. scripts/world/prologue.gd plays the scenes one after the other;
## everything it says and asks for is written here.
##
## Rule for Vael: calm, dry, likeable. He never says "du" and never lies in a
## way the player could catch the first time (he is the traitor of stage 11,
## docs/STORY.md). The goal cards talk to the player and do say "du".
##
## A scene:
##   from  : where the player starts when the prologue goes on here
##   gate  : gate at the end of the scene, opens with the "open" step
##   steps : [what, argument], see Prologue._start_step:
##     walk x      Vael walks there (the next step doesn't wait)
##     meet        waits until the player has caught up with him
##     say text    speech bubble
##     demo id     Vael shows the skill
##     learn id    the Wacht learns it
##     goal id     waits until the player did it (GOALS)
##     lock / open the arena closes / the arena and the scene's gate open
##     fight       Vael draws his practice sword (goal "spar")
##     bow         ... and bows
##     topple      all straw puppets fall over
const SCENES := [
	{"from": 160.0, "gate": 2600.0, "steps": [   # Morgen im Tempel
		["walk", 640.0],
		["say", "Die Sonne steht schon über dem Tempel. Die Wacht schläft lange."],
		["goal", "move"],
		["walk", 1140.0],
		["say", "Ein Wächter wartet nicht auf eine Treppe."],
		["goal", "jump"],
		["walk", 1560.0],
		["goal", "double"],
		["walk", 1930.0], ["meet"],
		["say", "Und wenn der Boden aufhört, geht es eben ohne ihn weiter."],
		["walk", 2430.0],
		["goal", "dash"],
		["meet"],
		["say", "Gut. Beim ersten Mal bin ich hineingefallen."],
		["open"],
	]},
	{"from": 2660.0, "gate": 3400.0, "steps": [   # Klinge und Faust
		["walk", 2850.0], ["meet"],
		["say", "Erste Lektion: Die Klinge schützt."],
		["demo", "sword"],
		["goal", "combo"],
		["goal", "style"],
		["say", "Stahl oder Faust, das ist gleich. Hauptsache, es steht jemand davor."],
		["goal", "energy"],
		["open"],
	]},
	{"from": 3460.0, "gate": 4350.0, "steps": [   # Der Schnitt
		["walk", 3620.0], ["meet"],
		["say", "Jetzt ein Schnitt, der nicht beim ersten Gegner aufhört."],
		["demo", "getsuga"],
		["learn", "getsuga"],
		["goal", "cut"],
		["say", "Drei auf einmal. Andere brauchen dafür einen ganzen Sommer."],
		["open"],
	]},
	{"from": 4410.0, "gate": 5150.0, "steps": [   # Der Strom
		["walk", 4570.0], ["meet"],
		["say", "Ren würde das eleganter erklären. Aber Ren ist nicht hier."],
		["demo", "rasengan"],
		["learn", "rasengan"],
		["goal", "push"],
		["say", "Das Tor war ohnehin alt."],
	]},
	{"from": 5210.0, "gate": 5950.0, "steps": [   # Das Licht
		["walk", 5380.0], ["meet"],
		["say", "Sarukh lehrt nur das Licht, Korrag nur die Kraft. Die Wacht braucht alles."],
		["demo", "kamehameha"],
		["learn", "kamehameha"],
		["goal", "bolt"],
		["goal", "beam"],
		["say", "Das hat man bis ans Meer gesehen."],
		["open"],
	]},
	{"from": 6010.0, "gate": 7750.0, "steps": [   # Der Schatten
		["walk", 6780.0], ["meet"],
		["say", "Den Pfad des Schattens lehrt hier sonst niemand mehr."],
		["say", "Wer allein ist, muss eben mehrere sein."],
		["demo", "clones"],
		["learn", "clones"],
		["goal", "clones"],
		["say", "Rens Schüler wollen es wissen. Von zwei Seiten."],
		["lock"],
		["goal", "students"],
		["say", "Sie werden Ren davon erzählen. Ungern."],
		["open"],
	]},
	{"from": 7810.0, "gate": 9050.0, "steps": [   # Der Wille
		["walk", 8060.0], ["meet"],
		["say", "Manchmal reicht es, nicht zu weichen."],
		["demo", "haoshoku"],
		["learn", "haoshoku"],
		["say", "Jetzt alle Puppen auf einmal."],
		["lock"],
		["goal", "will"],
		["topple"],
		["say", "Alle fünf Pfade. Das hat seit sehr langer Zeit niemand mehr getragen."],
		["open"],
	]},
	{"from": 9110.0, "gate": 0.0, "steps": [   # Der Übungskampf
		["walk", 9900.0], ["meet"],
		["say", "Genug Stroh. Ein Wächter muss auch gegen einen Wächter bestehen."],
		["lock"],
		["fight"],
		["goal", "spar"],
		["bow"],
		["say", "Gut. Stark genug. Fast."],
		["say", "Letzte Lektion, morgen: Ein Wächter geht am Ende allein."],
		["night"],
	]},
]

## Cards of the goals (drawn by ui/tutorial.gd). actions = buttons shown,
## bar = points at the energy bar.
const GOALS := {
	"move": {"title": "Laufen", "text": "Geh zu Vael, er wartet auf dem Übungsplatz.", "actions": ["move_forward", "move_left", "move_back", "move_right"]},
	"jump": {"title": "Springen", "text": "Spring auf die Stufe. Länger drücken heißt höher springen.", "actions": ["jump"]},
	"double": {"title": "Doppelsprung", "text": "In der Luft nochmal drücken: So kommst du auf die Mauer.", "actions": ["jump"]},
	"dash": {"title": "Ausweichen", "text": "Ein Dash rettet dich aus Angriffen, auch in der Luft.", "actions": ["dash"]},
	"combo": {"title": "Kombo", "text": "Dreimal hintereinander drücken: Der letzte Treffer ist der stärkste.", "actions": ["attack"]},
	"style": {"title": "Schwert oder Faust", "text": "Wechsle den Kampfstil. Was du benutzt, wird mit der Zeit stärker.", "actions": ["switch_style"]},
	"energy": {"title": "Energie", "text": "Skills kosten Energie, den blauen Balken. Füll ihn mit Treffern wieder auf.", "actions": ["attack"], "bar": true},
	"cut": {"title": "Leerenschnitt", "text": "Ein Schnitt geht durch alle drei Puppen. Gehalten wird er stärker.", "actions": ["skill_1"]},
	"push": {"title": "Mahlstrom", "text": "Schieb die schwere Puppe durch das Tor. Gehalten wird er stärker.", "actions": ["skill_3"]},
	"bolt": {"title": "Sonnenlanze", "text": "Kurz antippen: Ein Lichtpfeil trifft die Puppe vor dir.", "actions": ["skill_2"]},
	"beam": {"title": "Sonnenlanze", "text": "Halten lädt auf, Loslassen feuert. Triff die Puppe drüben auf der Felsnadel.", "actions": ["skill_2"]},
	"clones": {"title": "Schattenwacht", "text": "Ruf deinen Klon. Er kämpft mit, bis seine Energie leer ist.", "actions": ["skill_4"]},
	"students": {"title": "Rens Schüler", "text": "Besiege alle. Dein Klon hält dir den Rücken frei.", "actions": ["attack", "skill_4"]},
	"will": {"title": "Wille der Wacht", "text": "Lass sie nah herankommen, dann halte mindestens drei auf einmal auf.", "actions": ["skill_5"]},
	"spar": {"title": "Der Übungskampf", "text": "Zeig alles, was du gelernt hast. Leuchtet ein „!“ auf, weich aus.", "actions": ["attack", "dash"]},
}

## Hits / puppets a goal wants.
const COMBO_HITS := 6
const CUT_PUPPETS := 3
const WILL_PUPPETS := 3

const TITLE := "Prolog  ·  Der letzte Unterricht"
const INTRO := ["Der Waldtempel, wenige Tage vor dem Riss.", "Überspringen geht jederzeit im Pausenmenü."]
## Der Übungskampf is over: that night.
const NIGHT := [
	"In dieser Nacht verlässt Vael den Tempel. Niemand sieht ihn gehen.",
	"Ren folgt seiner Spur. Dann Korrag, dann Sarukh.",
	"Beim nächsten Neumond reißt über Aurem der Himmel auf.",
	"Die Wacht steht allein davor, so wie Vael es gelehrt hat.",
]

## Where the straw puppets stand: [scene, x, kind]. "roof" can only be reached
## by the charged lance (CLIFF: so far beside the way), "heavy" only be moved by the Mahlstrom.
const PUPPETS := [
	[1, 3010.0, ""], [1, 3190.0, ""],
	[2, 3980.0, ""], [2, 4070.0, ""], [2, 4160.0, ""],
	[3, 4960.0, "heavy"],
	[4, 5640.0, ""], [4, 5700.0, "roof"],
]
const CLIFF := 1150.0
## Center and half width of the fights, by scene.
const ARENAS := {5: Vector2(7100.0, 560.0), 6: Vector2(8420.0, 520.0), 7: Vector2(9700.0, 560.0)}

## What is learned here, so the hints of the first stages leave it out.
const TAUGHT := ["move", "jump", "dash", "attack", "style", "skill"]

## The colors of a green morning.
const GROUND := Color(0.24, 0.3, 0.2)
const EDGE := Color(0.5, 0.68, 0.36)

## Vael with a practice sword. Same build as the boss of stage 11, without
## anything that gives him away.
const VAEL := {"id": "teacher", "name": "Vael", "title": "Meister des Schwertes", "line": "",
	"body": "rig", "size": Vector2(50, 122), "speed": 230.0, "hp": 0.4, "damage": 0.45,
	"look": {"bulk": 0.95, "body": Color(0.3, 0.36, 0.47), "trim": Color(0.86, 0.8, 0.66), "skin": Color(0.93, 0.78, 0.66),
		"head": "hair", "hair": Color(0.85, 0.85, 0.9), "weapon": "wood", "extras": ["sash"]},
	"profile": [1.0, 1.0, false, 1.0],
	"brain": {"range": [90, 240], "dodge": 0.1, "idle": 1.3},
	"bars": [{"hp": 1.0, "attacks": ["cleave", "dash", "cleave", "slam"]}],
}


static func done(scenes: int) -> bool:
	return scenes >= SCENES.size()


## The temple hill: always the same map (data/world/stages/temple.gd).
static var _map := {}
static func layout() -> Dictionary:
	if _map.is_empty():
		var b: Level = preload("res://data/world/stages/temple.gd").new()
		_map = MapGen.single(b, 1, 7)
		_map["way"] = b.way.map(func(w: Array) -> Array: return [w[0], MapGen.px(w[1])])
	return _map


## The numbers in SCENES, PUPPETS and ARENAS count along the way up the hill.
## Where is `s` in the world (px)? side: to the right of it.
static func at(s: float, side := 0.0) -> Vector3:
	var w: Array = layout().way
	for i in w.size() - 1:
		if s <= w[i + 1][0] or i == w.size() - 2:
			var a: Vector3 = w[i][1]
			var b: Vector3 = w[i + 1][1]
			var p := a.lerp(b, clampf((s - w[i][0]) / (w[i + 1][0] - w[i][0]), 0.0, 1.0))
			var d := Vector2(b.x - a.x, b.z - a.z).normalized()
			return p + Vector3(-d.y, 0, d.x) * side
	return w[0][1]


## Which way the hill goes on at `s` (x, depth).
static func ahead(s: float) -> Vector2:
	var d := at(s + 8.0) - at(s - 8.0)
	return Vector2(d.x, d.z).normalized()


## The other way round: how far somebody has come.
static func along(p: Vector3) -> float:
	var w: Array = layout().way
	var best := 0.0
	var best_d := INF
	for i in w.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(p, w[i][1], w[i + 1][1])
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = lerpf(w[i][0], w[i + 1][0], q.distance_to(w[i][1]) / maxf((w[i][1] as Vector3).distance_to(w[i + 1][1]), 1.0))
	return best


## The court of a scene as the fighters see it: (x, depth, radius, height).
static func court(scene: int) -> Vector4:
	var c := at(ARENAS[scene].x)
	return Vector4(c.x, c.z, ARENAS[scene].y, c.y)
