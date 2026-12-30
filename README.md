# Aurem 3D

Die 3D-Version von [Aurem: Watch of the Five Paths](https://github.com/furiokoman/side-scroller-rpg):
Action-RPG mit freier Bewegung und Verfolgerkamera. Gebaut mit **Godot 4.8**. Alle Figuren und
Bauten entstehen per Code, es gibt keine Modelldateien.

![Kampf in Ascheheim](docs/bild.jpg)

**Stand:** Kampf-Prototyp. Eine Arena in Ascheheim, drei Wellen Maskenkrieger.

## Spielen

**Windows:** [Aurem3D-Windows.zip](https://github.com/furiokoman/aurem-3d/releases/download/pc-latest/Aurem3D-Windows.zip)
herunterladen, in einen eigenen Ordner entpacken, `Aurem3D.exe` starten. Danach hält sich das Spiel selbst
aktuell: Es lädt neue Versionen im Hintergrund und wechselt beim Beenden.

**Aus dem Code:** Projekt in Godot 4.8 öffnen (`project.godot`) und F5 drücken.

| Aktion | Tastatur und Maus | Controller (Xbox) |
|---|---|---|
| Laufen | WASD | Linker Stick |
| Kamera | Maus | Rechter Stick |
| Springen, Doppelsprung | Leertaste | A |
| Dash (macht kurz unverwundbar) | Shift | B |
| Schwertkombo, 3 Hiebe | Linksklick oder J | X |
| Blocken, im letzten Moment: Parade | Rechtsklick oder E | LT |
| Gegner anvisieren | Q oder Mittelklick | Rechten Stick drücken |
| Neu starten | R | View |
| Pause | Esc | Menu |

## Aufbau

```
data/player_data.gd     Werte der Figur, Kombo, Block (Balancing hier)
data/enemy_data.gd      Gegnerwerte und Wellen
scripts/main.gd         Ablauf: Wellen, Sieg, Niederlage, Pause
scripts/core/           Tasten, Klänge, Wucht, Kit (Formen-Baukasten), Rig (Gelenke und Posen)
scripts/player/         player.gd = was die Figur tut, hero_look.gd = Aussehen und Animation
scripts/enemies/        enemy.gd = Verhalten, grunt_look.gd = Aussehen und Animation
scripts/camera/         Verfolgerkamera
scripts/world/arena.gd  Dorfplatz von Ascheheim
scripts/fx/             Klingenspur, Funken, Rauch, Nachbilder, Schadenszahlen, Stoffbänder
scripts/ui/hud.gd       Anzeige
assets/                 Shader und Musik (Musik aus dem 2D-Spiel)
tests/                  Regeltest mit Bot, Bilder von festen Momenten
```

Werte aus dem 2D-Spiel sind mit 50 px = 1 m umgerechnet.

## Test

Nach dem ersten Öffnen im Editor (oder `godot --headless --import`):

```
godot --headless --fixed-fps 60 res://tests/smoke.tscn
godot --fixed-fps 60 res://tests/shots.tscn -- <Ordner für Bilder>
```

Der erste prüft Bewegung, Kombo, Block, Parade und Anvisieren und lässt einen Bot alle Wellen spielen.

`tests/run_update.sh` lässt einen älteren Build sich selbst aktualisieren. Jeder Push auf `main` testet
alles, auch unter Windows, und veröffentlicht den neuen Build (`.github/workflows/windows.yml`).

## Plan

1. **Kampf-Prototyp** (hier)
2. Look festlegen: Hauptfigur, ein Gegner, ein Stück Ascheheim
3. Stage 1 komplett: begehbares Ascheheim, alle Gegner der Stage, fünf Grundskills, Boss Vael, HUD
4. Weitere Regionen, Bosse und Evolutionen, danach Koop und Versus
