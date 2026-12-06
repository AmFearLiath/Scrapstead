# Leben auf dem Hof (Phase 6, T4)

**Stand:** 06.12.2026 · Bezug: [Fahrplan Phase 6](status/fahrplan.md),
[Wetter](weather.md), [Tagesrhythmus](day-rhythm.md)

Der Hof soll sich bewohnt anfühlen, auch wenn gerade nichts zu tun ist. Alles
hier ist Darstellung. Nichts davon kostet, blockiert oder verlangt etwas.

![Laternen und Fensterlicht am Abend, Rost und die Spatzen am Vormittag](images/yard_life.jpg)

Bilder: `capture_screens.gd -- --only=look --view=look_2` (Ansichten
`look_22_lanterns` und `look_23_yard_life`).

## Rost, der Hofkater

Ab Tag 3 lebt ein roter Kater auf dem Hof (Meldung am Morgen). Er läuft
zwischen sieben Lieblingsplätzen hin und her und nimmt dabei den Weg um
Gebäude und Maschinen herum (dasselbe Wegenetz wie die Angestellten). Findet er
keinen Weg, bleibt er sitzen. Er sitzt, putzt sich und schläft in der Sonne.
Kommt man nah heran, schaut er einen an; läuft man ihm in den Weg, bleibt er
sitzen. Mit E lässt er sich streicheln: Er schnurrt und lehnt den Kopf an.
Danach hat er 20 Sekunden genug. Gezählt wird nur für Walts Kontobuch
(„Rost gestreichelt“). Der Spielstand merkt sich, wie oft und wo er war.

## Spatzen

Alle 35 bis 80 Sekunden fliegt ein kleiner Schwarm (3–6 Spatzen) ein und landet
auf einem Zaun oder auf freiem Boden. Die Zaunplätze findet ein Strahl von
oben, Bodenplätze, auf denen inzwischen etwas gebaut wurde, fallen weg. Die
Spatzen hüpfen und picken und fliegen wieder ab: nach 14 bis 30 Sekunden, wenn
jemand näher als 2,6 m kommt, bei Regen, Schnee und Gewitter und nachts. Ist
die Spielfigur in der Nähe, tschilpen sie ab und zu. Sie sind anderthalb- bis
knapp zweimal so groß wie echte Spatzen, damit man sie in der Hofansicht
erkennt.

## Münzen

Bei Verkäufen, Aufträgen und Trinkgeld der Nachbarn hüpfen ein paar Münzen von
der Spielfigur hoch und fliegen in die Geldanzeige (eine Münze je 15 Cr,
höchstens 8).

## Maschinen bei der Arbeit

Solange eine Maschine arbeitet, sieht man es: Am Einfülltrichter des
Schredders sprühen Funken, die Autopresse funkt und staubt, die Ballenpressen
lassen oben etwas Dampf ab, am Kabelschäler fliegen bunte Isolierschnipsel und
die Sortieranlage staubt leise. Steht die Maschine still (aus, leer oder
Ablage voll), ist Ruhe. Dazu kommen wie bisher Staubwolken bei fertigen
Ballen.

## Abendlicht

- Sechs Laternen stehen an den Wegen. Sie gehören zum Hofinventar: Im Baumodus
  lassen sie sich versetzen, aber nicht einlagern. In älteren Spielständen
  bleibt ein Laternenplatz leer, wenn dort schon etwas gebaut wurde.
- Mit der Dämmerung gehen die Laternen an (bernsteinfarbenes Licht), die
  Fenster von Büro- und Pausencontainer leuchten warm. Am Morgen gehen sie
  wieder aus.

## Kleine Gesten

Wer eine Weile (9–20 Sekunden) untätig herumsteht, streckt sich, kratzt sich
am Kopf, schaut sich um oder wischt sich die Stirn: die Spielfigur, die
Angestellten und die Nachbarn bei ihrem Besuch. Laufen oder Arbeiten beendet
die Geste.

## Musik

Neue Stücke aus `tools/audio/synth_audio.py` (eigene Synthese, keine fremden
Samples):

| Stück | Wann | Charakter |
|---|---|---|
| `morning_coffee` | 6–10 Uhr | 84 BPM, G-Dur, gezupfte Ukulele, Spieluhr, Vogelrufe auf der Marimba |
| `old_yard_shuffle` | tagsüber | wie bisher |
| `evening_lanterns` | ab 19 Uhr und nachts | 66 BPM, Es-Dur, laufender Kontrabass, tiefe Marimba |
| `rain_on_tin` | bei Regen, Schnee und Gewitter | 70 BPM, d-Moll/F, Tropfen-Arpeggien, Spieluhr |
| `yard_party` | an dem Tag, an dem das Hauptziel erreicht ist, danach samstags ab 17 Uhr | 126 BPM, Polka-Swing in C, Holzblöcke, Schrottklänge als Becken |

Vorrang hat das Fest, dann das Wetter, dann die Tageszeit. Zwischen zwei
Stücken blendet die Musik über sechs Sekunden weich über
(`MusicPlayer.play_mood`).

## Technik

- `scripts/world/YardCat.gd` (Interactable): Zustände Laufen, Sitzen, Putzen,
  Schlafen, Gestreichelt; Wege über `YardNavigation.find_path`. Modell
  `assets/models/yard_cat.glb` (`tools/blender/props_life.py`).
- `scripts/world/YardBirds.gd`: Schwärme, Landeplätze, Verscheuchen. Modell
  `assets/models/sparrow.glb`, Flügel als Gelenkgruppen.
- `scripts/ui/CoinBurst.gd`: gezeichnete Münzen auf dem Weg zur Geldanzeige
  (`EconomyHud.get_credits_anchor`).
- `scripts/fx/MachineFx.gd`: liest `get_status()` der aufgestellten Maschinen
  und zeigt Funken, Dampf, Schnipsel oder Staub (`WorldFx.sparks`, `steam`,
  `flecks`, `dust`).
- `scripts/world/YardAmbience.gd`: Laternen (`make_lantern`, Modell
  `assets/models/yard_lantern.glb`), Fensterlicht (`dress_windows`),
  `update_glow` nach `DayLighting.get_night`.
- `scripts/player/PlayerAnimator.gd`: Gesten (`start_gesture`, Wartezeit
  `IDLE_WAIT`).
- `scripts/audio/MusicPlayer.gd`: `play_mood` mit Überblendung.
- Controller-Abschnitt „Life on the yard“: richtet Kater, Spatzen,
  Maschinen-Effekte und Laternen ein, prüft einmal pro Sekunde Spatzen,
  Fensterlicht und Musikstimmung (`get_music_mood`), Spielstand-Block `life`.
- Tests: `tests/integration/test_yard_life.gd`.
