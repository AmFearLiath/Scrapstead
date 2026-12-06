# Grafik: Gelände, Licht, Atmosphäre und Nachtleben

**Stand:** 05.12.2026 · Bezug: [Art Style 2](art-style-2.md) (Modelle und
ihr Bake), [Asset-Credits](asset-credits.md), [Region und
Gleisanschluss](region.md), [Hof-Erweiterung](yard-expansion.md)

Die Grafik-Überarbeitung vom Dezember 2026 lässt die Modelle (Art Style 2)
unverändert und baut alles drumherum neu: Boden, Tal, Pflanzen, Wasser,
Sonnenlauf, Wolkenschatten, Dunst, Nachbearbeitung und das Leben bei Nacht.
Alles ist reine Darstellung: keine Kollisionen, keine Spielregeln, keine
Speicherdaten.

![Vorher und nachher](images/graphics_before_after.jpg)

![Nacht vorher und nachher](images/graphics_night_before_after.jpg)

![Tageslauf](images/graphics_day_cycle.jpg)

![Umgebung](images/graphics_scenery.jpg)

## Überblick

| Teil | Dateien |
|---|---|
| Boden (ein Shader für alles) | `assets/shaders/terrain.gdshader`, `assets/materials/ground_*.tres` |
| Tal, Masken, Bäume, Bahndamm | `tools/make_scenery.py` → `scenes/world/OutsideScenery.tscn`, `assets/environment/terrain_mask.png`, `terrain_extra.png` |
| Gras, Blumen, Kiesel zur Laufzeit | `scripts/world/Landscape.gd`, `assets/shaders/grass.gdshader`, `assets/materials/grass.tres` |
| Bäume, Büsche, Pflanzen (MegaKit) | `tools/import_nature.gd` → `assets/nature/`, `assets/shaders/foliage.gdshader` |
| Wasser (Bach und Teich) | `assets/shaders/water.gdshader`, `assets/materials/water.tres` |
| Rauschtexturen | `tools/bake_noise.gd` → `assets/environment/noise_*.png` |
| Sonne, Himmel, Lampen | `scripts/world/DayLighting.gd`, `assets/environment/yard_environment.tres` |
| Wolkenschatten und Bodendunst | `assets/shaders/atmosphere.gdshader`, `assets/materials/atmosphere.tres` (Knoten `Atmosphere` in `OutsideScenery.tscn`) |
| Nachbearbeitung | `assets/shaders/diorama_post.gdshader` |
| Lichtkegel | `scripts/fx/LightBeam.gd`, `assets/shaders/light_beam.gdshader` |
| Torlaternen, Feuertonne, Rauch, Glühwürmchen | `scripts/world/YardAmbience.gd` |
| Qualitätsstufen | `scripts/core/GraphicsQuality.gd` |

## Boden

`terrain.gdshader` zeichnet jeden Boden in Weltkoordinaten, damit Hof,
Krulls Land, Wege und Tal nahtlos ineinander übergehen. Die Materialien
wählen eine Fläche (`surface`):

- **0 Hof:** festgetretene Erde mit großen Flecken (trocken, verdichtet,
  rostig, Öl), feuchte Senken, zwei Größen Kiesel und Gras, das am Zaun
  hereinwächst (`yard_rect`; `YardExpansion` erweitert es nach dem Kauf).
- **1 Wiese und Tal:** Gras in großen Flächen, Waldboden unter Bäumen,
  Blumentupfen, Feldweg und Vorplatz mit Reifenspuren, Schlamm am Wasser und
  der alte Bahndamm (Schotter, morsche Schwellen, Unkraut).
- **2 Kieswege** und **3 Beton.**

**Kiesel** sind ein Voronoi-Muster im Shader, kein Modell. Jeder Stein ist auf
der kameraabgewandten Seite heller gemalt (Kamerarichtung aus
`INV_VIEW_MATRIX`), hat einen weichen Kontaktschatten und wird per `fwidth`
geglättet; zu kleine Steine (unter etwa 1,6 Pixel) blenden aus, statt zu
flimmern. Ein echtes Relief (Bump) täuschte von oben Krater vor und ist
deshalb nur schwach. Auf „niedrig“ schaltet `pebbles_enabled` sie ab.

**Masken** (Weltrechteck X −30…110, Z −66…30, 4 Pixel pro Meter):

| Bild | R | G | B | A |
|---|---|---|---|---|
| `terrain_mask.png` | Erde | Gras | nass (Pfützen > 0,8, Ufer, Wasser) | Blumen |
| `terrain_extra.png` | Höhe ((h + 1) / 6) | Reifenspuren | Waldboden | 1 − 0,5 · Schotterbett |

Beide werden verlustfrei und ohne `fix_alpha_border` importiert, sonst
verfälscht Godot die Farbkanäle der Pixel mit wenig Alpha.

## Tal und Bahndamm

`python tools/make_scenery.py` (etwa 15 Sekunden) erzeugt Gelände, Bach und
Teich, Wald, Büsche, Felsen, den Schrott außerhalb des Zauns und die Masken.
Hof (x 0…48, z −36…0), Krulls Land (x 48…72) und die Straße vom Tor bleiben
flach auf Höhe 0. Bäume stehen nur nördlich und östlich des Hofs, wo sie ihn
nie vor der Kamera (Südwesten) verdecken.

Nördlich des Hofs liegt bei `RAIL_Z` (−38,6) ein alter Bahndamm: flach, mit
Schotter, Schwellen und einer kleinen Brücke über den Bach. Darauf liegt
Gerümpel in der Gruppe `RailBed`; kauft man den
[Gleisanschluss](region.md), räumt `OldYardTestController` es weg
(`RAIL_CLEARED_SCENERY`), und das Gleis liegt auf dem Damm. Gras und
Pflanzen wachsen nicht im Schotterbett (Alpha von `terrain_extra`).

## Pflanzen

`Landscape.gd` (Skript der Szene `OutsideScenery`) liest die Masken und
lässt zur Laufzeit Grasbüschel, Wildblumen, Schilf, Farne, Klee und kleine
Steine wachsen, als MultiMesh-Blöcke zu 16 bzw. 32 m (billig zu zeichnen,
blockweise ausgeblendet). Ohne Bildschirm (headless Tests) wächst nichts.
Krulls Land ist Wiese, bis es gekauft ist; dann verschwindet das Gras dort,
und am neuen Zaun wächst welches.

Bäume, Büsche, Farne und Blumen stammen aus dem Stylized Nature MegaKit
(Quaternius, CC0). `tools/import_nature.gd` macht daraus schlanke
Mesh-Ressourcen unter `assets/nature/` (Ablauf im Kopf des Skripts).

**Wind:** `grass.gdshader` und `foliage.gdshader` biegen alles im selben
Windfeld (`wind_direction` (0,85, 0,4), auf dem Bildschirm nach rechts oben),
Böen rollen übers Tal. Rauch und Wolken ziehen in dieselbe Richtung. Blätter
lassen Gegenlicht durch. Jahreszeit und Wetter erreichen die Pflanzen über
`Landscape.set_wind()`, `set_season()` und `set_wetness()`.

## Wasser

Eine Wasserebene liegt unter dem ganzen Tal und ist nur dort zu sehen, wo
das Gelände tiefer liegt. Die Tiefe kommt aus der Höhenmaske: flache Ränder
zeigen schlammigen Grund und eine Schaumlinie, tiefes Wasser wird
dunkelgrün-blau. Wellen treiben bachabwärts und fangen die Sonne; der Himmel
spiegelt sich (`sky_tint`, von DayLighting gesetzt). Regen macht Ringe.

## Licht und Tageslauf

`DayLighting.gd` setzt in jedem Bild Sonne, Himmel, Umgebungslicht, Nebelfarbe,
Belichtung und die Himmelsspiegelung in Pfützen und Wasser nach der Uhr.

- **Sonnenlauf:** `sun_arc()` läuft von −1 (6 Uhr) über 0 (14 Uhr) bis 1
  (22 Uhr). Die Sonne schwenkt dabei um die Hochachse (`SUN_SWING`) und sinkt
  morgens und abends (`SUN_SINK`). Ohne den Schwenk zeigten die Schatten am
  Abend genau von der Kamera weg und waren unsichtbar; jetzt fallen sie
  morgens und abends lang und gut sichtbar zur Seite. Tief stehende Sonne ist
  warm (`SUN_LOW`) und etwas stärker.
- **Nacht:** Mondlicht aus der Mittagsrichtung, blaues Umgebungslicht.
- **Lampen:** Alle Lampen im Hof (außer Sonne) leuchten tagsüber mit 30 %
  ihrer Energie (`LAMP_DAY`), nachts voll. Lichter mit der Meta `own_energy`
  (Feuer) regeln sich selbst.
- **Umgebung** (`yard_environment.tres`): ACES-Tonemapping, SSAO, SSIL,
  Bildschirmspiegelungen (SSR), mehrstufiges Glühen (Glow) im Screen-Modus,
  Tiefennebel ab 40 m (nur die ferne Kulisse wird dunstig).

## Wolkenschatten und Bodendunst

Der Knoten `Atmosphere` ist ein Rechteck über dem ganzen Bild, gezeichnet
nach allen undurchsichtigen Objekten. Der Shader rekonstruiert aus dem
Tiefenpuffer für jedes Pixel den Weltpunkt und:

- folgt dem Sonnenstrahl hinauf zu einer treibenden Wolkenschicht in 60 m
  Höhe; liegt dort eine Wolke, wird der Punkt dunkler und kühler. So wandern
  Wolkenschatten über Boden, Dächer und Bäume, schräg wie das Sonnenlicht.
- legt eine dünne Dunstschicht (exponentiell mit der Höhe) über den Boden,
  fleckig und langsam ziehend. DayLighting setzt die Menge (`get_mist()`):
  früh morgens am dichtesten, nachts schwach, bei grauem Wetter mehr.

Beides funktioniert mit der orthografischen Spielkamera und mit
Perspektivkameras (Erkennung über die Projektionsmatrix).

## Nachbearbeitung

`diorama_post.gdshader` (unter dem HUD): Tilt-Shift-Unschärfe zum oberen und
unteren Rand (Scheibenunschärfe statt Mip-Stufen), leichtes Nachschärfen im
scharfen Band, Split-Toning (kühle Schatten, warme Lichter), Kontrast,
Sättigung, warme Vignette und ein Hauch Filmkorn.

## Nacht: Lichtkegel, Laternen, Feuer, Glühwürmchen

- **Lichtkegel** (`LightBeam`): Kind eines SpotLight3D, baut einen Kegel
  entlang des Lichts. Additiv, zur Spitze und zum Rand hin weich, weich am
  Boden (Tiefenvergleich). Erscheint mit der Dämmerung (Gruppe
  `day_lighting`), tagsüber und im Hauptmenü unsichtbar. Gebaute Strahler
  (`decor_floodlight`) bekommen ihn automatisch.
- **Torlaternen:** zwei Strahler vor dem Zaun links und rechts des Tors
  beleuchten den Vorplatz.
- **Feuertonne** neben der linken Torlaterne: brennt von der Dämmerung bis
  zum Morgen, mit flackerndem Licht, Flammen, Funken und Rauch.
- **Kaminrauch** aus der Werkhalle, nachts blasser.
- **Glühwürmchen** über Wiesen, Teich und Bach, sobald es richtig dunkel
  ist; jedes blinkt ein paar Mal.

## Qualitätsstufen

`GraphicsQuality.gd`, gespeichert von GameSession als `graphics_quality`
(Einstellungen im Hauptmenü und im Pausemenü):

| Stufe | SSAO | SSIL, SSR | Glow, Nebel | Kantenglättung | Schatten | Kiesel, Wolkenschatten, Dunst | Pflanzen |
|---|---|---|---|---|---|---|---|
| Hoch (Standard) | an | an | an | MSAA 2x | 4096, weich hoch, 70 m | an | 100 % |
| Mittel | an | aus | an | FXAA | 2048, weich niedrig, 50 m | an | 75 % |
| Niedrig | aus | aus | aus | FXAA | 1024, hart, 35 m | aus | 50 % |

Ändert sich die Stufe im Spiel, wachsen die Pflanzen neu
(`Landscape.set_density()`).

## Leistung

Gemessen mit `tools/measure_performance.gd -- --quality=<stufe>` (voller Hof,
Scrappy, Juri, Sammler, Lieferungen; 15 s; Fenster 1600 × 900, VSync aus) auf
einer RTX 3060 Laptop-GPU am 05.12.2026:

| Stufe | Ø fps | Ø ms | p99 ms | 1 % low fps | Pflanzen | Wachsen |
|---|---|---|---|---|---|---|
| Hoch | 159 | 6,3 | 7,4 | 113 | 64 499 | 341 ms |
| Mittel | 254 | 3,9 | 4,8 | 197 | 49 002 | 164 ms |
| Niedrig | 423 | 2,4 | 3,1 | 290 | 31 902 | 110 ms |

Auf schwächerer Hardware (integrierte Grafik) ist noch nicht gemessen.

**Kiesgrube (T8, 06.12.2026):** `--place=quarry` misst in der Grube. Bei
dieser Messung lief ein anderes Spiel auf derselben Grafikkarte, die
absoluten Werte taugen daher nicht für die Tabelle oben. Unter gleichen
Bedingungen direkt nacheinander gemessen:

| Stufe | Hof Ø fps | Grube Ø fps | Grube: Draw Calls / Dreiecke |
|---|---|---|---|
| Hoch | 66–68 | 80–81 | 314 / 0,27 Mio. (Hof 606 / 1,7 Mio.) |
| Mittel | 97 | 120 | 313 / 0,27 Mio. |

Die Grube ist also nicht teurer als der Hof. Eine Wiederholung mit freier
Grafikkarte steht aus.

## Prüfen

- Tests: `tests/integration/test_landscape.gd` (Kulisse, Bahndamm frei für
  das Gleis, Sonnenlauf), `tests/integration/test_ambience.gd` (Laternen,
  Feuer, Glühwürmchen, Lichtkegel, Qualitätsstufen),
  `tests/integration/test_rail_siding.gd` (Gerümpel verschwindet beim Kauf).
- Bilder: `tools/capture_screens.gd -- --only=look --out=res://tests/_output/<ordner>`
  nimmt Tag, Abend, Nacht, Tor, Teich und Umgebung auf; `--view=night` nimmt
  nur die Ansichten, deren Name das Wort enthält.
