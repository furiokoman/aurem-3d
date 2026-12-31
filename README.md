# Aurem 3D

Die 3D-Version von [Aurem: Watch of the Five Paths](https://github.com/furiokoman/side-scroller-rpg):
Action-RPG mit freier Bewegung und Verfolgerkamera. Gebaut mit **Godot 4.8**. Alle Figuren und
Bauten entstehen per Code, es gibt keine Modelldateien.

![Sechs der neuen Karten](docs/bild.jpg)

**Stand:** das ganze Spiel. Prolog, alle Stages und Bosse, Dorf, Skilltree, Evolutionen, Koop und Versus,
mit denselben Regeln und Werten wie in 2D. Fast alles in der Welt geht kaputt, von Kratzern bis zum Einsturz.

## Spielen

**Windows:** [Aurem3D-Windows.zip](https://github.com/furiokoman/aurem-3d/releases/download/pc-latest/Aurem3D-Windows.zip)
herunterladen, in einen eigenen Ordner entpacken, `Aurem3D.exe` starten. Danach hält sich das Spiel selbst
aktuell: Es lädt neue Versionen im Hintergrund und wechselt beim Beenden.

**Linux und Steam Deck:** [Aurem3D-Linux.zip](https://github.com/furiokoman/aurem-3d/releases/download/pc-latest/Aurem3D-Linux.zip)
in einen eigenen Ordner entpacken und `aurem3d-start.sh` starten. Es holt vor jedem Start die neueste
Version. In Steam dieses Skript als steam-fremdes Spiel hinzufügen, nicht das Programm selbst.

**Im Browser:** <https://furiokoman.github.io/aurem-3d/>, ohne Installation, am PC und am Handy (quer halten).
Freunde kommen über den Einladungslink dazu: „Mit Freunden spielen“, „Koop“ oder „Versus“, dann „Link teilen“.
Der Link öffnet das Spiel gleich im richtigen Raum. Gebaut wird mit `tools/web.sh`, online geht es über
`.github/workflows/web.yml`.

**Android:** Die APK baut `tools/apk.sh` (siehe dort). Sie braucht Android 7 und ein Handy mit 64 Bit. Links
ist der Stick, Wischen dreht die Kamera, rechts liegen die Knöpfe. Wer beim Aufladen den Daumen vom Knopf
wegzieht, zielt damit.

**Aus dem Code:** Projekt in Godot 4.8 öffnen (`project.godot`) und F5 drücken.

| Aktion | Tastatur und Maus |
|---|---|
| Laufen | WASD oder Pfeile |
| Kamera | Maus |
| Springen, Doppelsprung | Leertaste |
| Dash (macht kurz unverwundbar) | Shift |
| Kombo | Linksklick oder J |
| Blocken, im letzten Moment: Parade | Rechtsklick oder E |
| Gegner anvisieren | Q oder Mittelklick |
| Skills | 1 bis 5 oder K, L, I, O, P (halten = aufladen) |
| Evolution | V oder U |
| Schwert oder Faust | G |
| Heiltrank | F |
| Klone auflösen | X |
| Fliegen hoch / runter, von Plattformen fallen | C / Strg |
| Skilltree | Tab |
| Ton, neuer Run, Pause | T, R, Esc |

Alles davon lässt sich in den Optionen ändern, auch für den Controller. Dort steht auch, wie schnell
sich die Kamera dreht. Online-Räume laufen über denselben Server wie das 2D-Spiel, aber getrennt:
Nummern von 3D-Räumen beginnen mit 3.

## Aufbau

Regeln, Daten, Menüs und Texte sind der Code des 2D-Spiels. Die Simulation rechnet weiter in dessen
Pixeln (50 px = 1 m, y nach unten) und bekommt eine Tiefe dazu:

```
scripts/deep/deep.gd    Die dritte Richtung. Jede Figur und jedes Geschoss hat eine Tiefe (depth)
                        und eine Bahn (lane): die Richtung in der Fläche, in der sie denkt.
                        Gegner und Skills arbeiten in ihrer Bahn wie früher auf der x-Achse.
scripts/view/           Alles Sichtbare: view.gd (Welt, Zielen), follow_camera.gd, Himmel und Boden,
                        Figuren, sketch.gd (macht aus Zeichenbefehlen Körper), shots.gd (Skills),
                        ruins.gd (Schäden und Einsturz), vfx/ (Explosionen, Strahlen, Wirbel),
                        budget.gd (Leistungsmodus: weniger Effekte, je mehr Figuren im Bild sind)
data/                   Werte, Dialoge und in world/ die Entwürfe der Karten samt Generator (docs/MAPS.md)
scripts/world/          Gelände, Bauten und alles mit eigener Regel in places/
scripts/player, enemies, versus, net, ui, core    wie im 2D-Spiel
locale/                 Übersetzungen (Deutsch ist die Quelle)
docs/                   Geschichte, Karten, Dorf, Versus
tests/                  siehe unten
```

Mit `Deep.flat = true` läuft alles auf einer Linie, genau wie in 2D. So prüfen die Tests beides.

## Test

```
tests/run_smoke.sh <godot>                  alle Regeln auf einer Linie
SMOKE_DEEP=1 tests/run_smoke.sh <godot>     dieselben Regeln mit freier Bewegung
STAGES=1,2 godot --headless --script res://tools/map_check.gd    ist jede Karte zu schaffen?
WALK=1,2 godot --headless --fixed-fps 60 --script res://tests/walker.gd    läuft Karten wirklich durch
python3 tests/check_translations.py         fehlende oder tote Übersetzungen
godot --fixed-fps 60 --script res://tests/perf.gd    was 12 Figuren kosten (Einstellungen oben in der Datei)
python3 tests/relay.py                      lokaler Server für Koop und Versus
BOT_DEEP=1 tests/run_playtest.sh <godot>    Bots spielen die Stages, für die Balance
```

`tests/run_web.sh` startet die Browser-Version ohne Fenster in Chrome.
`tests/run_update.sh` lässt einen älteren Build sich selbst aktualisieren. Jeder Push auf `main` testet
alles, auch unter Windows, und veröffentlicht den neuen Build (`.github/workflows/windows.yml`).

Die App für Android baut derselbe Ablauf mit `tools/apk.sh` und veröffentlicht sie als `apk-latest`
(`tools/apk_release.sh`). Das Spiel lädt sie von dort selbst (im WLAN ohne Nachfrage) und übergibt sie dem
Installer von Android, siehe `scripts/core/apk_update.gd`. Dafür braucht das Repo die Secrets
`ANDROID_KEYSTORE_BASE64` und `ANDROID_KEYSTORE_PASSWORD`. Die Nummer muss jedes Mal steigen, der Schlüssel
bleibt immer derselbe.
