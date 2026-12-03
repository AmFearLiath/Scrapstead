# Sammelmulde (Lagercontainer der Phase „Handel“)

Geplant als „Lagercontainer: sammelt Teile, bis sich ein Verkauf lohnt“
([business-levels](business-levels.md)), umgesetzt am 03.12.2026.

## Regeln

- **Bauen:** Baumenü → Lager & Ablagen, ab Stufe 1, 160 Cr, 3 × 2 m. Anzahl:
  Stufe 1: 1, Stufe 2–3: 2, Stufe 4: 3.
- **Hineinwerfen:** E an der Mulde wirft alle losen Teile aus dem Korb hinein
  (keine Ballen, die gehören an den Tresen oder die Verladerampe). Sie fasst 24
  Teile; die Teile verschwinden, die Mulde merkt sich nur die Sorten. Der
  Schrotthaufen darin wächst mit.
- **Abholung:** Altmetallhändler Becker kommt alle 4 Minuten, wenn mindestens 6
  Teile darin liegen, und spätestens 30 Sekunden, nachdem sie voll ist. Er zahlt
  den Tresenpreis **plus 15 %**.
- **Mitarbeiter:** Tragen sie nur lose Teile und keine Auftragsware, werfen sie
  in die Mulde, wenn sie näher liegt als der Tresen. Ihr Lohn (1 Cr pro Teil)
  wird bei Beckers Abholung abgezogen.
- **Abbauen:** erst, wenn Becker sie geleert hat.

## Technik

- `CollectionBin` (Szene `scenes/machines/CollectionBin.tscn`), Schild
  `CollectionBinHatch`; Mitarbeiter: Aufgaben `TO_BIN`, `DUMPING`,
  `YardWorker._find_bin()`, `bins_provider`.
- Zustand über die Bauteil-Schnittstelle (`contents`, `wages`, `timer`).
- Modell: `tools/blender/props_buildings.py` (`collection_bin`, Gruppe `Fill`).
- Test: `tests/integration/test_collection_bin.gd`.
