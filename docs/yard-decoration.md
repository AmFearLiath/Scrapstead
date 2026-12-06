# Hofgestaltung (Phase 6, T5)

**Stand:** 06.12.2026 · Bezug: [Fahrplan Phase 6](status/fahrplan.md),
[Bausystem](building-system.md), [Leben auf dem Hof](yard-life.md),
[Fotomodus](photo-mode.md)

Mehr Möglichkeiten, den Hof zum eigenen zu machen: neue Deko aus dem, was ein
Schrottplatz so hergibt, drei neue Zäune und ein Malwerkzeug für die
Container.

![Neue Deko, Zäune und neu gestrichene Container am späten Nachmittag](images/yard_decoration.jpg)

Bild: `capture_screens.gd -- --only=look --view=look_24` (Ansicht
`look_24_decoration`).

## Neue Deko

Alles unter „Deko“ im Baukatalog, ohne Stufenbeschränkung.

| Objekt | Preis | Fläche | Besonderheit |
|---|---|---|---|
| Wimpelkette | 12 Cr | 4 × 0,5 m | Wimpel aus Planen und einem Blaumann an zwei Gerüststangen in Reifen. Begehbar: Man kann darunter durchgehen, auch über einen Weg hinweg. |
| Vogelhaus | 8 Cr | 0,5 × 0,5 m | Eine Ölkanne mit Blechdach auf einem Rohr. Die Spatzen setzen sich auf den First. |
| Sonnenblumenkasten | 10 Cr | 1 × 0,5 m | Vier Sonnenblumen in einem Kasten aus Palettenholz. |
| Schrottroboter | 24 Cr | 1 × 1 m | Fass als Bauch, Dosen als Beine, Eimer als Kopf. Winkt mit einem Arm. |
| Kabeltrommel-Tisch | 16 Cr | 2 × 2 m | Kabeltrommel mit drei Kistenhockern, Kanne mit Blumen und Tasse. |
| Laterne | 14 Cr | 0,5 × 0,5 m | Wie die sechs am Weg, höchstens 12 Stück. Geht in der Dämmerung von selbst an. |

## Zäune

Unter „Wege“ im Baukatalog. Sie lassen sich wie der niedrige Zaun drehen und
aneinanderreihen.

| Objekt | Preis | Länge | Besonderheit |
|---|---|---|---|
| Weißer Lattenzaun | 8 Cr | 4 m | 1 m hoch, die Farbe blättert hier und da. Spatzen sitzen darauf. |
| Wellblechzaun | 7 Cr | 4 m | 1,7 m hoch, Blech in Rost, Petrol und Senfgelb. Sichtschutz, Spatzen sitzen darauf. |
| Gartentor | 10 Cr | 2 m | Steht offen und ist begehbar. Passt zwischen zwei Zaunstücke. |

## Malwerkzeug

Im Baumodus wählt **F** oder der Knopf „Anmalen“ das Malwerkzeug.

- Ein Klick auf einen Container gibt ihm die nächste Farbe, Umschalt+Klick die
  vorige.
- Acht Anstriche: wie geliefert, Petrol, Senfgelb, Ziegelrot, Moosgrün,
  Pflaume, Cremeweiß und Stahlblau.
- Zu bemalen sind der Bürocontainer und der Pausencontainer. Bei anderen
  Dingen sagt die Infozeile „… lässt sich nicht anmalen.“
- Die Infozeile zeigt den aktuellen Anstrich.
- Anmalen kostet nichts und lässt sich rückgängig machen und wiederholen.
- Der Anstrich wird gespeichert. Wer einen Container ins Lager räumt, nimmt
  ihn ohne Farbe zurück.

Rost, Schmutz, Kanten und andersfarbige Teile wie Tür, Vordach und Fenster
behalten ihre Farbe. Die Container-Modelle tragen eine einzige gebackene
Textur. Der Shader `assets/shaders/paint_swap.gdshader` färbt deshalb nur die
Bildpunkte um, deren Farbton nah an der ursprünglichen Wandfarbe liegt. Die
Helligkeit bleibt dabei erhalten.

## Leben auf der Deko

- **Laternen:** Gekaufte Laternen bekommen Glas und Licht von
  `YardAmbience.dress_lantern()`, genau wie die sechs am Weg. Sie zählen zu
  `get_lanterns()`. Räumt man sie ins Lager, verschwindet ihr Licht mit.
- **Spatzen:** Vogelhaus, weißer Lattenzaun und Wellblechzaun sind zusätzliche
  Sitzplätze für die Spatzen (`BIRD_TOPS` im Hof-Controller, alle 20 Sekunden
  neu ermittelt).

## Technik

- Modelle: `tools/blender/props_garden.py` (über `build_props.py` gebaut,
  gebackene Texturen wie alle Modelle im Stil 2).
- Katalogbilder: `python tools/make_thumbnails.py <id>`.
- Daten: `data/placeables/<id>.tres`, Szenen: `scenes/placeables/<id>.tscn`,
  im Katalog `placeable_catalog.tres`.
- Malen:
  - `scripts/build/PaintJob.gd` (Farben, Anstrich anwenden)
  - `PlacedObjects.set_paint()` und `get_paint()`, gespeichert im Block
    `placed` unter `paint`
  - `BuildMode.TOOL_PAINT` mit Rückgängig-Schritt `paint`
  - `BuildMenu` (Knopf, Taste F, Infozeile)

## Tests

`tests/integration/test_yard_decoration.gd`:

- **Neue Stücke im Katalog:** Texte, Bild, Modell. Jedes Stück lässt sich
  aufstellen und ist fest oder begehbar wie angegeben.
- **Sitzplätze und Laternen:** Spatzen auf Vogelhaus und Wellblechzaun. Die
  gekaufte Laterne ist mittags aus und nachts an und zählt mit. Im Lager
  verschwindet sie ohne Fehler.
- **Malwerkzeug:**
  - Klicken, nächste Farbe, Rückgängig, Wiederholen.
  - Der Zwerg lässt sich nicht anmalen.
  - Der Anstrich übersteht Speichern und Weiterspielen.
  - Im Lager geht die Farbe ab.
