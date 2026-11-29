# Lager als Maschinenpuffer

**Stand:** 29.11.2026 · Block „Der Betrieb wächst“ · Bezug:
[Bausystem](building-system.md), [Verarbeitungskette](processing-chain.md)

## Warum

Rückmeldung aus dem Spieltest: Lager (Paletten, Kisten, Fässer) hatten keinen
erkennbaren Zweck. Verkaufen geht sofort, und die Preise ändern sich nicht.
Jetzt sind Lager **Puffer für die Maschinen**: Sie halten die Kette am Laufen,
wenn eine Maschine gerade voll ist.

## Regeln

- **Reichweite:** Ein Lager versorgt Maschinen, deren Einzug höchstens
  **3,5 m** von der Mitte des Lagers entfernt ist. Versorgt werden Presse,
  Sortiermaschine und Kabelschäler.
- **Maschinen holen selbst:** Etwa alle 1,5 Sekunden gibt ein Lager ein
  passendes Teil an eine Maschine in Reichweite, sobald diese Platz hat.
  Dabei gelten dieselben Regeln wie bei den Mitarbeitern: Sortierte Teile gehen
  nicht zurück in die Sortiermaschine, und der Kabelschäler bekommt nur Kabel.
- **Mitarbeiter lagern ein:** Kann gerade keine Maschine ein Teil nehmen
  (Trichter voll), bringen Juri und Hanna es in ein Lager neben einer
  passenden Maschine, statt es unter Wert zu verkaufen.
- **Aufträge:** Teile, die ein angenommener Auftrag braucht, holen die
  Mitarbeiter aus dem Lager. Keine Maschine bekommt sie.
- **Von Hand:** E mit vollem Korb lagert alles ein, mit leerem Korb holst du
  es zurück. Das Lager ist von jeder Seite bedienbar.

## Erklären und zeigen

- **Beim Bauen:** Um das Lager liegt ein Ring mit der Reichweite. Die
  Infoleiste sagt, welche Maschinen dieser Platz versorgen würde, oder warnt:
  „Keine Maschine in 3,5 m Reichweite – nah an Presse, Sortiermaschine oder
  Kabelschäler stellen“. Das gilt auch beim Verschieben.
- **Baukatalog:** Die Beschreibung erklärt den Zweck. Bei den Fakten steht
  „Versorgt Maschinen im Umkreis von 3,5 m“.
- **Im Hof:** Die Anzeige am Lager nennt Inhalt, Füllstand und die versorgten
  Maschinen.
- **Mitarbeiter:** Die Tätigkeitsanzeige über dem Kopf zeigt „bringt Teile ins
  Lager“ bzw. „holt Teile für einen Auftrag“.

## Technik

- `PlacedStorage`: `SUPPLY_RADIUS`, `machines_near()`, `supply_once()`,
  `store_items()`, `take_items()`, `supply_line()`.
- `YardWorker`: `storages_provider`, Aufgaben `TO_STORAGE`, `STORING` und
  `TAKING`.
- Lager-Bauteile haben `work_radius = 3.5` für den Ring.
- Tests: `tests/integration/test_storage_supply.gd`.
