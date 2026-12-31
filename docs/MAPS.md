# Karten

Jede Karte ist ein Ort in 3D: Schluchten, Terrassen, Türme, Flotten, Inseln. Der Weg führt in alle Richtungen
und Höhen, die Kamera folgt, und hinter dem Weg geht das Land weiter bis zum Horizont. Die 20 Story-Stages sind
einzeln entworfen. Ab Stage 21 und in der täglichen Stage fügt der Generator drei Abschnitte zusammen. Die
Stage-Nummer ist der Startwert: Im Koop bauen alle Spieler dieselbe Map aus derselben Nummer.

| Datei | Aufgabe |
|---|---|
| `data/world/level.gd` | das Zeichenbrett: gehen, abbiegen, klettern, springen, Arena, Brücke, Tunnel |
| `data/world/stages/*.gd` | die Entwürfe, dazu Prolog (`temple`), Dorf (`home`), Duell-Arenen (`duel`) |
| `data/world/wild.gd` | der Generator mit seinen Abschnitten |
| `data/map_gen.gd` | macht aus einem Entwurf die Karte (reine Daten) und beantwortet Fragen nach Boden und Weg |
| `scripts/world/land.gd` | rechnet aus den Strecken das Gelände |
| `scripts/world/works.gd`, `scripts/view/mason.gd` | Bauten: Körper und Aussehen |
| `scripts/view/giants.gd` | Wahrzeichen und Kulissen in der Ferne |
| `scripts/world/places/*.gd` | alles mit eigener Regel: Tore, Lifte, Wasser, Wind |
| `scripts/deep/solid.gd` | Schritte der Figuren in der 3D-Physik (Jolt) |

## Maße

Entwürfe rechnen in Metern (y nach oben), das Spiel in Pixeln (50 px = 1 m, y nach unten, dazu die Tiefe).
Ein Spieler läuft 6,8 m/s. Ein Sprung trägt 3 m hoch und 5 m weit, der doppelte 5,5 m hoch und 10 m weit. An
Kanten bis 2 m über den Füßen zieht er sich hoch. Eine Arena hat 13 bis 15 m Halbmesser, die eines Bosses 18 m
und mehr.

## Die 20 Stages

| Stage | Datei | Idee |
|---|---|---|
| 1 | `village` | durch das brennende Dorf hinauf zum Glockenturm |
| 2 | `fleet` | von Schiff zu Schiff, die Flotte sinkt hinter dem Spieler |
| 3 | `ascent` | Terrasse über Terrasse den Berg hinauf, Tore und rollende Felsen |
| 4 | `doors` | um den ältesten Baum drei Siegel, die Reihenfolge ist frei |
| 5 | `plunge` | hinab durch den Riss, von Scholle zu Scholle |
| 6 | `chase` | die Maske jagt hinterher |
| 7 | `flood` | ein Trichter aus Fels, mit jeder Gruppe steigt das Wasser und trägt hinauf |
| 8 | `sands` | offene Dünen, darunter ein Wurm, Sonnensteine öffnen die Tore |
| 9 | `lanterns` | hinab durch die Dunkelheit, Lampen öffnen die Tore |
| 10 | `hall` | ein einziger Saal, der sich nach jeder Gruppe verwandelt |
| 11 | `trials` | eine Pagode, jedes Stockwerk mit eigener Prüfung |
| 12 | `lift` | ein Aufzug in die Tiefe mit Halt an Seitenhöhlen |
| 13 | `helix` | außen um den Turm, neun Balkone hinauf bis auf die Spitze |
| 14 | `memories`, `2`, `3` | Stücke aus allen Regionen, durch Risse verbunden |
| 15 | `two_worlds` | zwei Welten am selben Ort, Kristalle schalten um |
| 16 | `upside_down` | die Stadt hängt vom Himmel, der Weg führt über ihre Dächer |
| 17 | `voyage` | fliegende Schiffe |
| 18 | `black_sun` | ihr Auge verbrennt alles, was nicht im Schatten steht |
| 19 | `vanishing` | Boden, der kommt und geht wie ein Atem |
| 20 | `last_climb`, `2` bis `5` | der Berg durch alle fünf Regionen, ein Wachfeuer in jeder |

## Einen Entwurf schreiben

Ein Entwurf erweitert `Level` und führt in `lay()` einen Stift durch den Raum:

- `start()` am Anfang, `throne()` für die Boss-Arena am Ende.
- `walk`, `climb`, `stair`, `bridge`, `hops`, `leap`, `tunnel` bauen Weg und setzen seine Punkte. `mark()` setzt
  einen Punkt von Hand. Hinweispfeile, Rettung nach einem Sturz, Gegner und Testläufer folgen diesem Weg.
- `edges(rechts, links)` sagt, was neben dem Weg geschieht: `cliff`, `wall`, `bank`, `meadow`, `fall`, `slope`, `sea`.
- Genau `wave_count(stage)` mal `arena()`: der Kampfplatz einer Gruppe. Man darf an ihr vorbeilaufen. Wo der Weg
  ihren Sieg braucht (Tor, Portal, Lift), setzt `MapGen` von selbst `must`.
- `slab`, `post`, `wall`, `house`, `prop`, `perches`, `litter` stellen Bauten auf, `giant` ein Wahrzeichen ohne Körper.
- `place()` ist alles mit eigener Regel (`scripts/world/places/`), `group()` sind Bauten, die zusammen kommen und
  gehen: im Takt (`clock`), nach einem Sieg (`won`), oder je nach Welt (`world`).
- `floating = true` heißt: kein Land, nur Inseln über den Wolken.
- Fallen und Gefahren kosten Leben, töten aber nie.

## Der Generator

`wild.gd` kennt zehn Arten von Abschnitten: Pass, Schlucht, Terrassen, Festung, Dünen, Nacht, Inseln, Hafen, Tempel
und Turm. Jede Art hat eigene Wege zwischen den Arenen, Umbauten der Arenen und Wahrzeichen. Das Material kommt aus
der Region (`KIT`). Eine Karte hat drei verschiedene Abschnitte, der mittlere liegt immer in einer fremden Region.
Von Stage 20 bis 60 werden Lücken, Takte und Tritte schwerer (`hard`).

## Regeln im Spiel

- **Absturz:** kostet 8 % Leben, danach steht man wieder am letzten festen Boden. Er tötet nie.
- **Boss-Arena:** ist als einzige zu, solange gekämpft wird.
- **Verfolgung:** Gegner folgen dem Weg (`MapGen.route`) über Lücken, Stufen und Portale.
- **Takt:** Bauten im Takt, Platten und Wind laufen nach `MapClock`: solo nach Spielzeit, im Koop nach der Uhrzeit,
  damit alle dasselbe sehen, ohne dass Daten geschickt werden.
- **Geheimnisse:** Truhen abseits des Wegs (`stash`). Gefundene stehen je Stage als Bits in `GameState.secrets`.

## Prüfung

- `tools/map_check.gd` prüft ohne Bild: Ist jede Verbindung zu springen, steht ein Hang im Weg, liegt unter jedem
  Punkt Boden, sind die Arenen eben? Mit `OUT=Ordner` malt es jede Karte von oben:
  `STAGES=1,2,21 godot --headless --script tools/map_check.gd`
- `tests/walker.gd` läuft Karten wirklich durch, nur mit Laufen und Springen:
  `WALK=1,2,21 godot --headless --fixed-fps 60 --script res://tests/walker.gd`
- `tests/smoke.gd` prüft die Regeln, einmal auf einem ebenen Streifen und einmal mit freier Bewegung. Szenarien in
  der Liste `REAL` laufen auf den echten Karten.

## Weltkarte

`scripts/ui/world_map.gd` (Bild: `map_art.gd`) ist die Stageauswahl: Titel (Taste M), Pausenmenü und
Game Over. Eine Seite pro Akt, ein Punkt pro Stage. Unter Wolken liegt, was noch nicht erreicht ist
(ohne Namen, nichts wird verraten). Rechts steht, was in der Stage noch fehlt: Boss, Geheimnisse,
Herausforderungen, Erinnerungen, Bestzeit. Ab Akt IV zeigt die Karte die Wachfeuer.

Die Insel ist ein Bild (`assets/map/aurem.webp`). `tools/map/make_world_map.py` malt es aus einem
Höhenfeld mit Licht und Schatten, dazu die Wolke (`cloud.webp`). Umrisse und Marker (`LANDS`, `SPOTS`)
stehen dort und in `map_art.gd`, beide müssen gleich bleiben. Straße, Wolken, Rauch, Leuchtturm und das
Licht des Akts legt `map_art.gd` darüber. Bei „Blitze verringern“ steht alles still.

## Interaktive Objekte

`data/object_data.gd` stellt sie auf die fertige Karte (Liste `objects`), die Skripte liegen in
`scripts/world/objects/`. Alles, was auf einen Treffer reagiert, schimmert golden.

| Objekt | Wirkung | Wo vor allem |
|---|---|---|
| Glocke | betäubt alle Gegner in der Nähe | Ascheheim, als Ersatz auch anderswo |
| Kranlast | Schlag auf die Winde lässt die Kiste fallen | Nebelhafen |
| Sonnenspiegel | wirft einen Lichtstrahl in Schlagrichtung | Sonnenfeste |
| Stamm an Seilen | schwingt und räumt eine Reihe Gegner ab | Waldtempel |
| Schwerkraftkristall | hebt Gegner hoch und schmettert sie zu Boden | Himmelsriss |
| Sprengfrucht, Fass, Glutkrug, Rissblase | explodiert und zündet die Nachbarn | überall |

- Objekte schaden nur Gegnern. Der Schaden ist ein Anteil am vollen Leben des Gegners
  (`ObjectData.SHARE`), Bosse bekommen davon nur 6 Prozent, Elite 60 Prozent.
- **Koop:** Wer trifft, schickt `obj` mit der Nummer des Objekts. Alle zeigen die Wirkung,
  Schaden macht nur der Gastgeber. Truhen und Seile hat jeder Spieler für sich.
- **Angriffe** melden sich über `map_object.strike()`: Schlagkombo, Geschosse, Strahl,
  Mahlstrom und alles, was `explode()` benutzt. Doppelgänger lösen nichts aus.
- **Kleinigkeiten** (`scripts/world/small_life.gd`): Gras biegt sich, Laternen schwingen, Krüge
  zerbrechen und geben etwas Energie, Vögel fliegen auf, Explosionen hinterlassen Spuren.

## Gegner

- **Alle Gegner stehen von Anfang an da** (`scripts/world/enemy_groups.gd`): Schützen, Bomber und
  Schamanen meist auf Podesten und Mauern, etwa ein Viertel verstreut auf dem Weg, der Rest auf dem
  Kampfplatz. Brüchige Stücke sind nie ein Posten. Sie wachen auf, wenn ein Spieler nahe kommt, sie
  trifft oder vorbeigelaufen ist, und wecken ihre Nachbarn. Weit weg von allen Spielern kosten sie nichts.
- **Verfolgung** (`scripts/enemies/enemy_roaming.gd`): bis in die Boss-Arena. Nur die nächsten greifen an
  (größte Gruppe + 2, beim Boss die Hälfte), die anderen warten am Rand. Türme und Greifer bleiben, wo
  sie sind. Fällt der Boss, verschwindet der Rest ohne XP.

## Aussehen

- **Gelände** (`land_look.gd`, `assets/shaders/land.gdshader`): Boden, Fels, Pflaster und Schnee aus echten
  Foto-Oberflächen (`assets/photos/`), gemischt nach Neigung und Höhe.
- **Himmel, Licht, Nebel** (`world_look.gd`) je Region, `mood` eines Entwurfs weicht davon ab.
- **Akte:** Akt II ist matt und rußig, Akt III klar und hell, Akt IV violett.
- **Leistung:** Bauten werden je Abschnitt zu wenigen Netzen zusammengefasst, fernes Gelände ist gröber. Am Handy
  und auf schwachen Rechnern nimmt `view.gd` Schatten, Gras und Auflösung zurück.
