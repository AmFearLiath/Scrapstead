# Scrappys Fotoalbum (Phase 2, Etappe 3)

Bei besonderen Momenten macht Scrappy ein echtes Foto aus dem Spiel. Die
Fotos hängen als Polaroids an einer Korkwand an seiner Ladestation. Im Album
kannst du blättern; jede Seite zeigt den Tag („Tag 7“) und Scrappys
Bildunterschrift.

## Die Momente

Jeder Moment wird pro Spielstand genau einmal fotografiert, insgesamt sind es 12:

| Moment | Wann |
|---|---|
| `scrappy_awake` | Scrappy wacht nach der Reparatur auf |
| `first_sale` | erster Verkauf an der Theke |
| `first_bale` | erster gepresster Ballen |
| `first_worker` | erste Einstellung |
| `first_record` | erster Rekordtag (Tagesbericht) |
| `walt_machine` | Walts Maschine läuft wieder |
| `storm` | erstes Gewitter |
| `trader` | erster Kauf beim fahrenden Händler |
| `corner` | erste Stufe seiner Ecke |
| `gift` | erstes Geschenk |
| `expansion` | der Hof wird erweitert |
| `business_level` | erste Betriebsstufe |

- **Nur wenn Scrappy wach ist.** Es ist sein Album. Was vorher passiert, wird
  beim nächsten Mal fotografiert, falls es sich wiederholt (z. B. ein Verkauf).
- **Zeitpunkt:** Das Foto entsteht kurz nach dem Moment, je nach Moment
  0,8 bis 4 Sekunden später. So sind Staub, Geld oder Regen schon im Bild.
- **Rückmeldung:** Ein Auslöser-Klick, die Meldung „Klick! Scrappy hat ein Foto
  fürs Album gemacht (n)“ und manchmal ein Spruch von ihm.

## Technik

- **Aufnahme:** Eine eigene Kamera nimmt das Foto auf, als `SubViewport`
  640×400 mit dem gleichen Iso-Winkel wie das Spiel.
  - Das HUD ist nicht im Bild.
  - Das Motiv muss nicht auf dem Bildschirm sein.
  - Ohne Renderer (headless) gibt es kein Bild. Der Eintrag bleibt trotzdem,
    und das Album zeigt dann „(das Bild ist nichts geworden)“.
- **Speicherort:** Die PNGs liegen unter `user://album/<moment>.png`. Der
  Spielstand speichert unter `album` die Einträge `{moment, day, file}`.
  - Pfade, die nicht in diesem Ordner liegen, werden beim Laden verworfen.
  - Bilder eines früheren Spiels löscht `clear_orphans()` beim Start.
- **Fotowand:** `ScrappyCharger.set_photos()` baut eine Korkwand mit bis zu
  12 Polaroids neben das Pad. Sie ist nur zu sehen, wenn es Fotos gibt. Mit E
  öffnet sie das Album (`PhotoWall`).
- **Album:** Der Knopf „Album“ im HUD erscheint ab dem ersten Foto. So geht es
  auch ohne Ladestation.
  - Blättern mit den Pfeilen oder A/D.
  - Schließen mit dem Knopf, E oder Esc.

## Eigene Bilder aus dem Fotomodus

Seit Phase 6 (T5) klebt der [Fotomodus](photo-mode.md) jede Aufnahme mit
ins Album:

- Die Bilder heißen `own_<Nummer>`, Untertitel „Dein eigener Schnappschuss“.
- Es gibt höchstens 40 davon, danach fällt das älteste heraus.
- Der Album-Knopf erscheint auch ohne Scrappys Fotos.
- Die Fotowand an der Ladestation bleibt Scrappys Momenten vorbehalten.

## Dateien und Tests

- Logik: `scripts/scrappy/PhotoAlbum.gd`
- Wand: `scripts/scrappy/PhotoWall.gd`, `ScrappyCharger.set_photos()`
- Album-Fenster: `scripts/ui/PhotoAlbumPanel.gd`
- Szene: `OldYardTestController.gd`, Abschnitt „Scrappy's photo album“
  (`take_photo`, `_snap`, `open_album`)
- Ton: `shutter` in `tools/audio/synth_audio.py`
- Tests: `tests/integration/test_photo_album.gd` (4)
- Screenshots: `capture_screens.gd -- --only=album` (67a–67d)
