# Fotomodus (Phase 6, T5)

**Stand:** 06.12.2026 · Bezug: [Fahrplan Phase 6](status/fahrplan.md),
[Scrappys Fotoalbum](photo-album.md), [Hofgestaltung](yard-decoration.md)

Für schöne Bilder vom eigenen Hof. Der Fotomodus ist reine Darstellung. Im
Spiel ändert sich nichts, und nach dem Verlassen ist alles wie vorher.

![Fotomodus mit Sommerfilter, Vignette und dem zweiten Objektiv](images/photo_mode.jpg)

Bild: `capture_screens.gd -- --only=look --view=look_25` (Ansicht
`look_25_photo_mode`).

## Öffnen und Schließen

- **P** oder der Kameraknopf in der Seitenleiste öffnen den Fotomodus.
- Nicht möglich bei offenem Fenster, im Baumodus, während einer Story-Szene
  und im Pausenmenü.
- **Esc**, **P** oder „Fertig“ beenden ihn. Blickwinkel, Zoom, Objektiv und
  Zeit sind danach wieder wie vorher, die Kamera folgt wieder der Spielfigur.

Beim Öffnen verschwinden das HUD, die Namensschilder über den Leuten und die
Markierungen über Dingen. Die Spielfigur bleibt stehen. Der Hof lebt weiter:
Leute arbeiten, Maschinen laufen, Rost streunt herum.

## Steuerung

| Taste | Wirkung |
|---|---|
| WASD oder Pfeile | Kamera bewegen (mit Umschalt schneller) |
| Rechte Maustaste ziehen | den Boden mitziehen |
| Mausrad, + und − | zoomen, weiter als im Spiel (4 bis 26 statt 9 bis 19) |
| Q / E | in 45°-Schritten drehen |
| R / F | steiler oder flacher kippen (−12° bis −80°) |
| L | zweites Objektiv: Perspektive mit 38° Blickwinkel statt isometrisch |
| 1 bis 6, ◀ ▶ | Filter |
| V | Vignette (dunkle Ecken) |
| T | Zeit anhalten und weiterlaufen lassen |
| H | Leiste und Hinweis ausblenden |
| Leertaste oder Enter | auslösen |

Die Kamera bleibt über dem Tal (x −22 bis 94, z −58 bis 18).

## Filter

| Nr. | Filter | Wirkung |
|---|---|---|
| 1 | Natürlich | unverändert |
| 2 | Sommer | goldene Lichter, etwas mehr Kontrast |
| 3 | Altes Foto | Sepia, weiche Schwärzen, Korn |
| 4 | Schwarzweiß | mit etwas Kontrast und leichtem Korn |
| 5 | Polaroid | verblasst, kühle Schatten, warme Lichter |
| 6 | Kräftig | satte Farben |

Filter und Vignette gehören zum Bild.

## Wohin die Bilder gehen

- **Fotoordner:** Das ganze Bild kommt als PNG in voller Bildschirmgröße nach
  `user://photos`. Unter Windows ist das
  `%APPDATA%\Godot\app_userdata\Scrapstead\photos`. Der Knopf „Fotoordner“
  öffnet den Ordner. Die Dateinamen tragen Datum und Uhrzeit
  (`scrapstead_2026-12-06_17-42-05.png`). Ein zweites Bild in derselben
  Sekunde überschreibt nichts.
- **Album:** Eine Kopie wird aus der Bildmitte auf 16:10 zugeschnitten
  (640×400) und als „Dein eigener Schnappschuss“ mit dem Spieltag ins Album
  geklebt.
  - Es gibt höchstens 40 eigene Bilder im Album. Danach fällt jeweils das
    älteste heraus, im Fotoordner bleibt es.
  - Scrappys Momente bleiben unberührt.
  - Der Album-Knopf erscheint mit dem ersten eigenen Bild, auch bevor
    Scrappy fotografiert hat.
  - Die Fotowand an der Ladestation zeigt weiter nur Scrappys Bilder.
- **Rückmeldung:** Ein Blitz, das Auslösergeräusch und eine kleine Karte mit
  dem Bild unten rechts.

## Technik

- `scripts/ui/PhotoMode.gd`: `CanvasLayer` auf Ebene 40, läuft auch bei
  angehaltenem Spiel (`PROCESS_MODE_ALWAYS`). Die Kamera folgt einem eigenen
  Fokuspunkt.
- Filter: `assets/shaders/photo_filter.gdshader` auf einem Vollbild-Rechteck
  in Ebene 0, also über der Nachbearbeitung (Ebene −1) und unter dem HUD.
- Kamera (`GameplayCameraController.gd`):
  - `set_view(yaw, pitch, fov)`, `get_view()` und `reset_view()`.
  - `set_zoom_range()`, `get_target_zoom()` und `set_target_zoom()`.
  - Das perspektivische Objektiv steht so weit weg, wie das isometrische Bild
    hoch ist (Abstand = Zoom / (2 · tan(fov/2))). So bleibt der Hof gleich
    groß auf dem Bildschirm.
- Album: `PhotoAlbum.add_own()` legt die Momente als `own_<Nummer>` an.
  `apply_save_state()` und `clear_orphans()` kennen sie.
- Szene (`OldYardTestController.gd`, Abschnitt „Photo mode“):
  - `open_photo_mode()`
  - `can_open_photo_mode()`
  - `add_own_photo()`
- Ohne Renderer (headless) gibt es kein Bildschirmbild. Dann wird nichts
  gespeichert, und die Karte meldet das.

## Tests

`tests/integration/test_photo_mode.gd`:

- **Freie Kamera und zurück:** P öffnet den Modus, HUD aus. Drehen, Kippen,
  Objektiv, Zoom, Grenzen über dem Tal, Filter, Zeit. Esc stellt alles wieder
  her. Der Knopf in der Seitenleiste öffnet ihn, im Baumodus geht es nicht.
- **Bilder in Ordner und Album:** Dateinamen, Zuschnitt, eigenes Bild im
  Album, Album-Knopf, Speichern und Laden. Headless wird kein Bild gemacht.
- **Höchstens 40 eigene Bilder:** Das älteste fällt heraus, seine Datei geht
  beim nächsten Aufräumen. Scrappys Bilder bleiben.
