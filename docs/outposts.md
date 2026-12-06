# Außenstandorte (Phase 6, T2)

**Stand:** 05.12.2026 · Bezug: [Fahrplan Phase 6](status/fahrplan.md),
[Region](region.md), [Regionale Wirtschaft](regional-economy-scope.md)

Außenstandorte sind kleine Erweiterungen des eigenen Schrottplatzes draußen im
Tal, keine zweite Firma: Man kauft sie auf Walts Karte, eine Betreuerin oder
ein Betreuer vor Ort kümmert sich, und sie bringen zwei Dinge: abends ein
paar Credits (vor Ort verkauft, netto, nie ein Verlust) und ein **Lager guter
Teile**, das eine Fahrt zu ihrem Ort mitnimmt. Jeder Standort hat drei Stufen.
Auf Stufe 3 bringt die Betreuung das Lager jeden zweiten Morgen selbst vorbei.

## Die drei Standorte

| Standort | Ort | Ab Stufe | Betreuung | Sammelt | Stufe 1 / 2 / 3: abends · Teile am Tag · Lagerplatz | Preise |
|---|---|---|---|---|---|---|
| Sammelstelle in der Stadt (`collection`) | Stadt | 2 | Ida | Radios, Toaster, Kabel, Kupferrohre, selten eine Messingfigur | 40 · 3 · 12 / 80 · 4 · 16 / 130 · 6 · 24 | 800 / 600 / 1200 Cr |
| Hartwigs Werkstatt (`workshop`) | Industriehalle | 3 | Hartwig | Elektronikteile, Kupferdraht, blankes Kupfer | 60 · 2 · 10 / 110 · 3 · 14 / 170 · 4 · 20 | 1200 / 900 / 1600 Cr |
| Kieswerk (`pit`) | Kiesgrube | 4 | Kalle | Stahlträger, Schredderstahl, selten eine verschlossene Kiste | 80 · 2 · 8 / 140 · 3 · 12 / 220 · 4 · 16 | 1800 / 1300 / 2200 Cr |

Ein Spieltag bringt in der Mitte des Spiels etwa 700–1100 Cr
([Wirtschaftsbericht](balance-report.md)). Ein Standort zahlt sich damit nach
etwa zwei bis drei Wochen aus, schneller, wenn man das Lager regelmäßig holt.
Er ist eine langfristige Anlage, kein Muss.

## Ablauf

1. **Kaufen:** Auf Walts Karte den Ort wählen. Rechts steht der Standort mit
   Beschreibung, Zahlen und dem Knopf „Kaufen“ oder „Ausbauen auf Stufe …“.
   Der Ort muss bekannt sein und die Betriebsstufe reichen.
2. **Morgens** sammelt jeder Standort Teile bis zu seinem Lagerplatz.
3. **Abends** verdient er seinen Betrag; er steht im Tagesbericht unter
   „Außenstandorte“, eine Meldung nennt die Summe.
4. **Abholen:** Eine Fahrt zum Ort bringt die normale Ladung und das ganze
   Lager mit; die Rückkehrmeldung sagt, wie viele Teile aus dem Lager kamen.
   Beim Kieswerk geht es auch selbst: In der begehbaren Kiesgrube steht Kalle
   vor der Waagehütte und gibt sein Lager heraus ([Kiesgrube](quarry.md)).
5. **Stufe 3:** Jeden zweiten Morgen (gerader Tag) liefert die Betreuung das
   Lager selbst auf die Lieferpalette.

Auf der Karte erscheint jeder gekaufte Standort als kleines Diorama, größer
mit jeder Stufe (Ebene „Standorte“).

## Technik

- `scripts/world/Outposts.gd` (RefCounted): Daten (`OUTPOSTS`), Stufen,
  Lager, `morning()`, `evening()`, `collect(place)`, `deliveries_due(day)`,
  `overlay_names()`, Spielstand-Block `outposts`.
- Controller-Abschnitt „Outposts“: Kauf und Ausbau (`advance_outpost`),
  Morgen und Abend über die Uhr, Lager bei der Rückkehr einer Fahrt,
  Lieferungen auf Stufe 3, Karte (`map_overlays`), Statistik.
- `RegionMapPanel`: Standortbereich in der rechten Spalte, Signal
  `outpost_requested(id)`.
- Bilder: `tools/blender/valley_map.py` (Überlagerungen
  `outpost_<ort>_<stufe>`).
- Entwicklerwerkzeuge: „Standorte +1 Stufe“ (alle Orte bekannt, jeder Standort
  eine Stufe höher, kostenlos).
- Bilder: `tests/_output/screens/71f_map_outposts.png`, `71g_map_outpost_town.png`
  (Gruppe `region` in `tools/capture_screens.gd`).
- Tests: `tests/unit/test_outposts.gd`, `tests/integration/test_outposts_yard.gd`
  (u. a. passt die Karte an jedem Ort ins 900 px hohe Fenster).
