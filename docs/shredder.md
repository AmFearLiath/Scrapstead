# Schredder (Phase „Industrie“)

Geplant für Stufe 3 ([business-levels](business-levels.md)), umgesetzt am
03.12.2026.

## Regeln

- **Bauen:** Maschinen, ab Stufe 3, 900 Cr, 4 × 4 m; Stufe 3: 1, Stufe 4: 2.
- **Was hineingeht und herauskommt** (ein Teil pro 8 Sekunden; es geht erst
  los, wenn alles auf die Ablage passt, Ablage 16 Teile):

  | Eingabe | Ausgabe | Wert vorher → nachher |
  |---|---|---|
  | Stahlträger | 5 × Schredderschrott | 20 → 25 Cr |
  | Kaputtes Radio | 2 × Schredderschrott, 1 × Kupferkabel | 12 → 18 Cr |
  | Kaputter Toaster | 2 × Schredderschrott | 6 → 10 Cr |
  | Autopaket | 12 × Schredderschrott, 1 × Kupferkabel | 55 → 68 Cr |

- **Schredderschrott** (5 Cr) ist saubere Ware für den Hochofen: Er wird direkt
  verkauft, nicht gepresst. Auftrag „Schredderschrott fürs Stahlwerk“
  (20 Stück, 130 Cr), sobald ein Schredder steht.
- Füttern von Hand (Trichter links), per Förderband oder durch die
  Mitarbeiter. Geräte bringen sie weiterhin zuerst an die Werkbank, wenn
  „Geräte zerlegen“ an ist.
- Werkstatt und Lager in Reichweite wirken wie bei den anderen Maschinen.

## Technik

- `ShredderProfile` (`data/machines/shredder.tres`, Rezepte), `ShredderMachine`
  (Szene `scenes/machines/Shredder.tscn`, Rotor dreht sich), `ShredderControls`.
- Maschinen-Schnittstelle wie Presse und Kabelschäler; `_chain_machines`,
  `_chain_outputs`, `PlacedStorage.is_supplied_kind`,
  `YardBuilding.is_workshop_machine`.
- Modell: `tools/blender/props_wrecks.py` (`shredder`, `mat_shredded_steel`).
- Test: `tests/integration/test_shredder.gd`.
