# Betriebsgebäude mit Reichweite

Teil des Blocks „Der Betrieb wächst“ (Entscheidung 29.11., „erst die Fläche
nutzen“). Die Gebäude brauchen Platz, und wo sie stehen, ist wichtig: Der Hof
wird zu einem kleinen Puzzle aus Wegen, Maschinen und Reichweiten.

## Die drei Gebäude

Baukatalog, Reiter **Gebäude**.

| Gebäude | Ab Stufe | Anzahl (Stufe 1/2/3) | Preis | Größe | Wirkung |
|---|---|---|---|---|---|
| Pausencontainer | 1 | 1 / 1 / 2 | 200 Cr | 6 × 2,5 m | Juri und Hanna arbeiten im Umkreis von **8 m** 25 % schneller |
| Werkstatt | 2 | – / 1 / 2 | 300 Cr | 4 × 3 m | Maschinen, deren Mitte höchstens **6 m** entfernt ist, laufen 25 % schneller |
| Bürocontainer | 2 | – / 1 / 1 | 350 Cr | 6 × 2,5 m | ein Auftrag mehr gleichzeitig; neue Angebote kommen schneller (Abstand × 0,7) |

- **Schneller** heißt: Arbeits- oder Takt-Zeit × 0,8, also 25 % mehr in
  derselben Zeit. Mehrere Gebäude derselben Art addieren sich nicht; es zählt
  das beste in Reichweite.
- **Pausencontainer:** Es zählt, wo der Mitarbeiter gerade arbeitet (aufheben,
  einfüllen, verkaufen, zerlegen, aufhebeln, durchsuchen). Am besten steht er
  mitten zwischen Abladepalette, Pressen und Tresen.
- **Werkstatt:** Sie beschleunigt Pressen, Holzbündler, Sortiermaschine,
  Kabelschäler und Autopresse.
- **Bürocontainer:** Er wirkt unabhängig von seinem Standort.

## Erklären und Zeigen

- Beim Platzieren zeigt ein Ring die Reichweite. Die Infoleiste sagt, was das
  Gebäude an dieser Stelle tun würde: „Beschleunigt um 25 %: Schrottpresse,
  Kabelschäler“ oder „Keine Maschine im Umkreis von 6 m – stell sie direkt
  neben deine Pressen“.
- Am Gebäude: „Schild lesen“ zeigt dieselbe Zeile.
- Katalogtexte nennen Reichweite und Wirkung.

## Technik

- `YardBuilding` (Wurzel der Szenen in `scenes/buildings/`) mit `kind`,
  `radius`, `time_factor`, `extra_orders`, `offer_factor`.
  `YardBuildingSign` ist das Schild an der Tür.
- Der Szenen-Controller wendet die Wirkung bei jeder Änderung des Hofs an
  (`PlacedObjects.changed`) und nach dem Laden:
  - `speed_factor` an den Maschinen (`get_cycle_seconds()` × Faktor);
  - `work_factor_provider` der Mitarbeiter (Arbeitszeiten × Faktor);
  - `YardOrders.extra_slots` und `offer_factor`.
- Es wird nichts zusätzlich gespeichert: Die Wirkung ergibt sich aus der
  Aufstellung. Die Spielstandversion bleibt 7.
- Modelle: `tools/blender/props_buildings.py`.
- Tests: `tests/integration/test_yard_buildings.gd`.
