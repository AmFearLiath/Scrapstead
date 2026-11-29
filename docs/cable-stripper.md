# Kabelschäler

**Stand:** 29.11.2026 · Block „Der Betrieb wächst“, Phase 2 (Verarbeitung) ·
Freischaltung: Betriebsstufe 2 ([business-levels](business-levels.md))

## Idee

Kabel steckt bisher als Kupfer im Ballen. Der Kabelschäler holt mehr heraus:
Walzen ziehen das Kabel durch, eine Klinge schlitzt die Isolierung, und
heraus kommt **blankes Kupfer** (13 Cr). Zum Vergleich: Ein Kabelknäuel bringt
direkt 7 Cr und als Anteil am Kupferballen 10 Cr.

## Regeln

- **Nimmt:** Kabelknäuel und Kupferdraht (werden zu blankem Kupfer).
- **Durchlauf:** Kupferrohre und Elektronikteile laufen unverändert durch.
  Damit passt der Schäler zwischen den Kupferausgang der Sortiermaschine und
  eine Kupferpresse: Rohre und Elektronik fahren per Band weiter, das blanke
  Kupfer bleibt auf der Ablage.
- **Takt:** ein Teil alle 5 Sekunden, Einzug 10, Ablage 4.
- **Bauen:** ab Stufe 2 einer, ab Stufe 3 zwei (220 Cr).
- **Mitarbeiter:** Juri und Hanna bringen Kabel zum Schäler (vor der Presse),
  Rohre weiter zur Presse, und holen blankes Kupfer ab, um es zu verkaufen.
- **Neu dazu:**
  - zwei Aufträge (3 bzw. 6 Stück blankes Kupfer, 48 bzw. 95 Cr), sobald ein
    Schäler steht;
  - Elektriker Ewald bietet an der Waage Kabel an.

## Technik

- `scripts/world/CableStripper.gd` (Bauteil-Wurzel, Port-Schnittstelle wie die
  Presse), `StripperControls.gd` (Schalter und Einzug).
- Daten: `data/machines/cable_stripper.tres` (`StripperProfile`),
  Ware `data/items/mat_bright_copper.tres`.
- Modell: `tools/blender/props_stripper.py`.
- Zustand über `get_placed_state`/`apply_placed_state`.
- Tests: `tests/integration/test_cable_stripper.gd`.
