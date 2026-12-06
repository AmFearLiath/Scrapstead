# Restaurieren (Phase 6, T6)

**Auftrag des Nutzers (06.12.2026):** „Restaurieren als eigene Spielmechanik:
Seltene Funde wie ein Radio, ein Moped oder eine Jukebox an der Werkbank
wieder herrichten und dann behalten, ausstellen oder teuer verkaufen.“

Neben der Werkbank steht Walts **Restaurierbock**: ein flaches Holzpodest für
die großen Stücke, ein Beistelltisch für das Radio und eine Arbeitslampe. Er
ist ein Hof-Objekt wie die Vitrine und lässt sich im Baumodus verschieben und
drehen. Der Platz davor bleibt frei.

## Die drei Stücke

| Stück | Woher | Schritt 1 | Schritt 2 | Schritt 3 | Sammler zahlt (100 %) |
|---|---|---|---|---|---|
| Röhrenradio | Fundstellen im Hof, Fahrt in die Stadt | 1 Holz | 1 Elektronik, 1 Kupfer | nur Zeit | 180 Cr |
| Moped | Autowracks, Fahrt zum Brinkmann-Hof | 2 Stahlschrott | 1 Aluminium, 1 Kupfer | Lack: 25 Cr | 420 Cr |
| Jukebox | Güterwagen, Fahrt zum Güterbahnhof | 1 Aluminium, 1 Holz | 2 Elektronik, 1 Kupfer | Lämpchen: 40 Cr | 650 Cr |

- **Material** kommt aus dem Tragekorb. Holz erkennt das Spiel am Namen, die
  übrigen Sorten an der Preisgruppe der Ware. Ballen, Fundstücke, Kisten und
  Papiere zählen nie. Von jeder Sorte wird das billigste Teil genommen.
- **Ein Schritt** heißt: E 2,5 Sekunden halten. Fehlt Material oder Geld, sagt
  der Hinweis, was fehlt.
- Die Stücke sind schwer: Radio 2 Plätze im Korb, Moped und Jukebox 4. Die
  beiden großen trägt man also mit leerem Korb.

## Ablauf

1. **Fund:** Erst wenn Scrappy wieder läuft, tauchen alte Fundstücke auf (die
   Werkbank ist dann frei). Jede Quelle hat eine Grundchance, die mit jedem
   Fehlversuch steigt (wie bei der Vitrine). Auf der Fundstelle oder im
   Wrack liegt das Stück dann im Hof, bei Fahrten und beim Güterwagen kommt
   es mit der Ladung. Eine Meldung und Scrappy sagen Bescheid.

   | Quelle | Grundchance | plus je Fehlversuch |
   |---|---|---|
   | Fundstelle im Hof | 3 % | 2 % |
   | Autowrack (Teil abbauen) | 8 % | 5 % |
   | Güterwagen, Bergungsfahrten | 12 % | 8 % |

2. **Immer nur eins:** Solange ein Stück im Hof, im Korb, im Lager oder auf dem
   Bock ist, kommt kein weiteres. So verteilen sich die drei Stücke über das
   Spiel: das Radio früh, das Moped mit dem Wrackplatz, die Jukebox mit dem
   Gleisanschluss.
3. **Auf den Bock:** E stellt das Stück aus dem Korb auf den Bock (groß auf
   das Podest, das Radio auf den Tisch).
4. **Drei Schritte**, dann steht das Stück frisch restauriert auf dem Bock:
   Funken, Glocke, Scrappy tanzt, beim ersten Mal ein Albumfoto.
5. **Behalten oder verkaufen:** E am fertigen Stück öffnet die Frage.
   - *Für den Hof behalten:* Das Stück kommt als Deko ins Lager und lässt sich
     im Baumodus aufstellen. Diese Deko gibt es nirgends zu kaufen.
   - *Verkaufen:* Ein Sammler zahlt den Wert mal den Sammlerkurs des Tages
     (80–130 %). Wer auf einen guten Tag wartet, bekommt mehr. Den Kurs zeigt
     die Preiskarte im Betriebsfenster.
   - *Noch nicht:* Das Stück bleibt auf dem Bock.

Jedes Stück wird einmal restauriert. Danach steht im Bock-Text, ob es im Hof
steht oder verkauft wurde. Ein unrestauriertes Stück, das man verkauft oder
wegwirft, taucht später wieder auf.

## Die Deko

- Röhrenradio auf einem Beistelltisch (1 × 0,5 m)
- Moped in Petrol und Chrom (2 × 1 m)
- Jukebox mit leuchtenden Lämpchen (1 × 1 m)

Sie erscheinen im Baukatalog erst, wenn man sie verdient hat, und stehen dann
vorn in der Deko-Liste. Abbauen legt sie zurück ins Lager.

**Musik:** Steht man höchstens 6 m vor der Jukebox, spielt der Hof
„yard_party“, beim Radio „every_scrap_has_a_story“. Gewitter und Regen gehen
vor.

## Hinweise im Spiel

- **R am Bock:** Regeln, dann jedes Stück mit Stand (gefunden, auf dem Bock,
  Schritt x von 3, fertig, im Hof, verkauft) oder wo es auftaucht. Ist jede
  seiner Quellen noch zu, steht dabei, was zuerst fehlt. Darunter stehen die
  drei Schritte mit Material und der Sammlerpreis von heute.
- **Notizen:** „Moped zum Restaurierbock bringen“, „Moped restaurieren:
  Rahmen richten (2× Stahlschrott)“, „… ist fertig: behalten oder verkaufen“.
- Scrappy hat eigene Sprüche für den Fund und das fertige Stück.

## Andere Systeme

- Kategorie `restorable`: Angestellte und Scrappy fassen die Stücke nicht an,
  Maschinen nehmen sie nicht, Scrappy bekommt sie nicht geschenkt.
- An der Theke bringt ein unrestauriertes Stück nur den Schrottwert (12, 30
  oder 40 Cr).
- Buchungen: „Lack und Lämpchen“ und „Restauriertes Stück verkauft“ im
  Tagesbericht.

## Technik

- `scripts/world/Restorations.gd` (RefCounted): Stücke, Schritte, Quellen,
  Chancen, Stand auf dem Bock, Speichern.
- `scripts/world/RestorationStand.gd` (Interactable): Bock, Schritte,
  Material aus dem Korb, Modellwechsel, R-Text.
- `scripts/ui/RestorationPanel.gd`: Frage „behalten oder verkaufen“.
- Szene: `OldYardTestController.gd`, Abschnitt „Restoring rare finds“.
  Bock bei (15, 0, −15), Hof-Objekt `yard_restoration_stand`, Größe 6 × 3
  Zellen.
- `PlaceableDefinition.only_earned`: nie käuflich, im Katalog erst nach dem
  Verdienen.
- Modelle: `tools/blender/props_restoration.py`. Dazu gehören der Bock, die drei
  abgenutzten Stücke, die drei Deko-Stücke und das saubere Radio für den Tisch.
  Vorschaubilder entstehen mit `tools/make_thumbnails.py`.
- Daten: `data/items/restore_*.tres`, `data/placeables/decor_{tube_radio,moped,jukebox}.tres`.
- Speicherschlüssel im Hof-Snapshot: `restorations` (fertige Stücke, Stück
  auf dem Bock mit Schritt, Fehlversuche).
- Tests: `tests/integration/test_restoration.gd`.
- Bilder: `tools/capture_screens.gd --only=restore`.

## Offen

- Chancen und Preise sind geschätzt, nicht angespielt (Balance-Durchgang T8).
- Kein eigenes Arbeitsgeräusch pro Stück; die Schritte nutzen vorhandene Töne.
