# Transportwagen für die Mitarbeiter

Teil des Blocks „Der Betrieb wächst“ (Fahrplan B4). Der Hof ist größer
geworden, die Wege länger: Mit dem Transportwagen tragen die Mitarbeiter pro
Runde mehr.

## Regeln

- Ware **„Transportwagen“** in Walts Katalog (Bürotisch), 220 Cr, ab
  **Betriebsstufe 2**. Davor steht sie gesperrt im Katalog mit „Ab
  Betriebsstufe 2“.
- Gilt für alle Mitarbeiter, auch für später eingestellte.
- Jeder trägt **3 Teile mehr** pro Runde (Juri und Hanna: 2 → 5).
- **Schwere Teile** (Träger, Autopakete) brauchen keinen Handkarren mehr. Sie
  kommen auf den Wagen, wie bisher allein.
- Sichtbar: Wer kein Werkzeug in der Hand hat, schiebt seinen Wagen, und die
  getragenen Teile liegen darauf.

## Technik

- `UpgradeDefinition.STAT_STAFF_CAPACITY` (`staff_capacity`) und das neue Feld
  `requires_flag` (Ware an eine Story-Markierung gebunden, hier
  `business_level_2`). `UpgradeProgress.flag_check` setzt die Szene.
- `YardWorker.get_carry_capacity()` und `has_trolley()`; das Modell
  `assets/models/staff_trolley.glb` (`tools/blender/props_buildings.py`).
- Test: `tests/integration/test_transport_trolley.gd`.
