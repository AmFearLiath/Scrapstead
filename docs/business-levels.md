# Betriebsstufen: vom Schrottplatz zum Recyclingbetrieb

**Stand:** 29.11.2026 · Block „Der Betrieb wächst“ (Stufe 5 in
[progression-business-growth](progression-business-growth.md)) · Bezug:
[Fahrplan](status/fahrplan.md), [Wirtschaftsbericht](balance-report.md)

## Idee

Der rote Faden über die ersten 30 Minuten hinaus. Der Betrieb hat eine
**Stufe**, und jede Stufe hat ein paar klare Ziele. Sind alle erreicht, meldet
der Spieler das Gewerbe im Büro um und zahlt eine Gebühr. Danach:

- heißt der Betrieb anders, und das Schild am Tor wird größer und moderner;
- werden neue Dinge freigeschaltet (neue Maschinen, Gebäude, Rollen);
- sagt Scrappy etwas dazu, und auf dem Notizzettel steht, was neu ist.

Die Stufen ersetzen Walts Liste nicht. Die Liste führt durch die ersten
Schritte, die Stufen sind das langfristige Ziel.

## Stufen (erste Fassung)

| Stufe | Name | Ziele für den Aufstieg | Gebühr | Neu |
|---|---|---|---|---|
| 0 | Walts Schrottplatz | (Start) | – | – |
| 1 | Schrotthandel Scrapstead | 250 Cr verdient · Eingang hergerichtet · Juri angestellt | 50 Cr | Schild aus Brettern · Annahmestelle mit Waage (Ankauf) |
| 2 | Recyclinghof Scrapstead | 1 200 Cr verdient · Presse steht · 10 Ballen gepresst · 3 Aufträge erledigt | 200 Cr | Gestrichenes Schild · (nächste Maschinen) |
| 3 | Scrapstead Recycling | 4 000 Cr verdient · Sortiermaschine steht · Krulls Brache gekauft · Hanna angestellt · 10 Aufträge erledigt | 600 Cr | Blechschild mit Lampen · (Autowracks, Region) |

„Verdient“ zählt alle Einnahmen seit Spielbeginn (Verkäufe, Aufträge,
Juris Verkäufe vor Lohn), nicht den Kontostand. Ausgaben ziehen nichts ab.

Richtzeiten nach dem [Wirtschaftsbericht](balance-report.md): Stufe 1 nach
etwa 15–25 Minuten, Stufe 2 nach etwa 1 Stunde, Stufe 3 nach etwa 2–3 Stunden.
Weitere Stufen folgen mit neuem Inhalt; bis dahin sagt die höchste Stufe
ehrlich „Die nächste Stufe kommt bald“.

## Regeln

- **Nichts wird weggenommen.** Was heute ohne Stufe geht, bleibt ohne Stufe
  möglich. Stufen schalten nur **neuen** Inhalt frei.
- **Ziele sind Zustände, keine Aufgabenketten.** Wer etwas schon hat, hat das
  Ziel schon erreicht, auch rückwirkend nach dem Laden eines alten Spielstands.
  Ausnahme: Zähler (verdient, Ballen, Aufträge) beginnen bei alten
  Spielständen bei null. Für „verdient“ wird ersatzweise der Kontostand als
  Startwert genommen.
- **Der Aufstieg ist eine Handlung.** Er geschieht nicht von selbst, damit der
  Moment sichtbar ist. Ein Knopf „Betrieb“ im HUD öffnet die Übersicht. Sind
  alle Ziele erfüllt, leuchtet der Knopf, und ein Hinweis erscheint einmal.
- **Gebühr:** eine Geldsenke im Verhältnis zur Stufe, nie so hoch, dass sie
  den Spieler zurückwirft.

## Technik

- Daten: `data/business/business_levels.tres` (`BusinessLevels` mit Einträgen
  je Stufe: Name, Gebühr, Ziele, Freischaltungen als Textschlüssel).
- Ziele in derselben Schreibweise wie Walts Liste (`flag:`, `owns:`,
  `placed:`) plus `earned:<Cr>`, `bales:<n>`, `orders:<n>`, `hired:<id>`.
- Zustand: `scripts/progression/BusinessProgress.gd` (Stufe und Zähler).
  Beim Aufstieg setzt er die Story-Markierung `business_level_<n>`. Darüber
  hängen neue Bauteile ihre Freischaltung (`requires_flag`).
- Spielstand: optionaler Block `business` (`level`, `earned`, `bales`,
  `orders`). Die Spielstandversion bleibt 7.
- Oberfläche: `ui/hud/BusinessPanel.tscn` (Name, Stufe, Ziele mit
  Fortschritt, was neu kommt, Knopf „Gewerbe ummelden“).
- Welt: Das Schild am Tor (`YardSign`) zeigt Name und Ausführung der Stufe.
