# Dreinacht

Düsteres Top-Down-Action-Adventure in 16-Bit-Pixelgrafik, gebaut mit **Godot 4.7**. Drei Tage, drei Glocken, eine schwarze Flut.

**Spielen:** https://ercan1987.github.io/dreinacht/

![Dreinacht](web/poster.png)

## Starten
`godot/project.godot` in Godot 4.7 öffnen, F5 drücken. 

Jede Änderung im Ordner `godot/`, die auf `main` landet, baut die Online-Version in `docs/` automatisch neu.

## Steuerung
| Taste | Gamepad | Aktion |
|---|---|---|
| WASD / Pfeile | Stick, Steuerkreuz | Laufen, Blöcke schieben |
| J / Leertaste / X | X | Schlagen, halten = Rundumhieb |
| L / Shift | B | Rolle bzw. Fähigkeit der Maske |
| K / C | Y | Gegenstand (Bogen, Bomben, Trank) |
| R | RB | Gegenstand wechseln |
| E / Enter | A | Reden, öffnen, lesen |
| B / Q | LB | Handglocke läuten |
| 1–7 | im Menü | Maske auf- und absetzen |
| Tab / I / Esc | Start | Masken, Totenbuch, Karte, System |
| H | Back | Hinweis: Was muss ich tun, und wie? |
| M | | Gebietskarte |
| F | | Vollbild |

Auf dem Handy erscheinen nach der ersten Berührung Joystick und Tasten.

## Führung
Oben steht immer das aktuelle Ziel, das blaue Irrlicht fliegt auf dem Weg voraus. Im Totenbuch lässt sich stattdessen eine Nebengeschichte verfolgen. Abschalten: Menü → System → Wegweiser. Alle Ziele und Hinweistexte stehen in `scripts/world/quest.gd`.

## Level bearbeiten
Alle Karten liegen als Szenen in `godot/scenes/maps/`:
- **Boden**: Gelände und Mauern als einfache Kacheln malen. Übergänge, Fassaden und Schatten entstehen beim Start.
- **Flut**: Kachel 1/2/3 = ab Tag 2 / Tag 3 / letzte Nacht unter Wasser.
- **Dinge**: jede Figur, Truhe, Tür, jeder Gegner ist ein verschiebbarer Knoten (`kind`, `obj`, `data`).

Achtung: `tools/run.sh maps` erzeugt alle Karten neu und überschreibt Änderungen aus dem Editor.

## Wo steht was
- Texte, Aufgaben, Geschenke: `scripts/world/story.gd`
- Lieder, Masken, Zeit, Speicherstand: `scripts/core/g.gd` (`RATE` = Spielminuten pro Sekunde)
- Figur: `scripts/actors/player.gd`, Gegner: `enemy.gd`, Wächter: `boss.gd`
- Grafik (`tools/art`), Musik und Geräusche (`tools/music`) werden per Python erzeugt
- Automatischer Komplettdurchlauf: `tools/play.sh`

## Rechte
Grafik, Musik, Geräusche, Texte und Textschrift sind für dieses Spiel neu erstellt. Fremd sind nur: Godot Engine (MIT) sowie die Schriften Jacquard 12, Jacquard 24 und Tiny5 (SIL Open Font License, siehe `godot/assets/fonts/OFL.txt`).
