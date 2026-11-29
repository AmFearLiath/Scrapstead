# Grundstückserweiterung: Krulls Brache

**Status:** umgesetzt (29.11.2026), Phase 4 „vollständiger eigener Betrieb“.
**Bezug:** [Produktionsfahrplan Phase 4](production-scope-and-roadmap.md),
[Fahrplan](status/fahrplan.md), [Bausystem](building-system.md),
[Hof-Requisiten](yard-stashes.md).

## Spielablauf

- Östlich des Hofs liegt Krulls Brache (24 × 36 m, +50 % Fläche). Man sieht
  sie von Anfang an hinter dem Ostzaun: verwildert, mit Krulls altem Kombi,
  einer Halde, einem Reifenturm, toten Bäumen und Felsen.
- Im Bürokatalog bietet Krull sie an: **350 Cr**, sobald der Eingang
  hergerichtet ist.
- Nach dem Kauf verschwindet der alte Ostzaun samt Barriere, der neue Zaun
  steht außen um die Brache (hoch im Norden und Osten, niedrig im Süden), der
  Boden wird Hofsand. Scrappy freut sich über den „Garten“.
- Auf der Brache gilt alles wie im Hof: bauen, verschieben, Förderbänder legen,
  Juri läuft hin, alle Objekte der Brache sind im Baumodus verschiebbar.
- Drei neue Fundstellen: **Krulls Kombi** (Brechstange, Kupfer, Radio,
  Messingfigur), **Krulls Halde** (gemischter Schrott, viel Holz und Stahl),
  **Reifenturm** (Kabelknäuel, Schrauben).

## Technik

- `scripts/world/YardExpansion.gd` mit Szene `scenes/world/ExpansionEast.tscn`
  (erzeugt von `tools/make_expansion.py`): baut Zaun, Barrieren und Boden der
  Brache zur Laufzeit, schaltet beim Besitz der Ware `yard_expansion_east` um
  und blendet den alten Ostzaun aus.
- Kein eigener Spielstand-Block: Der Besitz der Ware ist der Zustand. Der
  Controller wendet die Erweiterung beim Laden **vor** den gebauten Objekten
  an (`_setup_placed`), damit Objekte und die Spielfigur auf der Brache passen.
- `PlacedObjects.set_buildable_area()` vergrößert Baufläche, Raster und
  Wegfindung; `PlayerController.valid_area` wächst mit.
- Objekte der Brache (`Content`) werden wie die übrigen Hof-Objekte adoptiert
  (verschiebbar, nicht einlagerbar), Fundstellen stehen in
  `tools/make_stashes.py`.
- Die Kulisse im Osten liegt jetzt hinter der Brache (`tools/make_scenery.py`),
  der Umgebungsboden ist nach Osten verbreitert.
- Physik-Falle: Körper müssen ihre Position **vor** dem Einhängen in den Baum
  bekommen. Ein später verschobener Bodenblock lag beim ersten
  Navigations-Scan noch am Ursprung und hat den Hof vom Tor abgeschnitten
  (Regressionstest in `test_yard_expansion.gd`).

## Tests

`tests/integration/test_yard_expansion.gd`: Daten und Texte, geschlossen vor dem
Kauf, offen danach (Zaun, Barriere, Bauen, Adoption, Wege, Fundstelle),
Speichern/Laden mit Objekten, verschobenem Auto und Spielfigur auf der Brache.

## Offen

- Weitere Erweiterungen (Norden, Westen) folgen demselben Muster:
  `YardExpansion`-Szene mit eigener Ware und Fläche.
