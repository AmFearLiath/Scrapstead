# Autowracks: Wrackstellplatz, Autopresse und Aluminium

Teil der Phase „Industrie“ (Betriebsstufe 3, [business-levels](business-levels.md)).
Die Wracks sind die erste Anlage, die bewusst viel Fläche braucht: Wer mehr
Wracks will, muss Platz dafür schaffen (Entscheidung 29.11., „erst die Fläche
nutzen“).

## Ablauf

1. **Wrackstellplatz bauen** (Maschinen, 250 Cr, 3 × 5,5 m, ab Stufe 3, bis zu
   zwei). 20 Sekunden später stellt der Abschleppdienst Kowalski das erste
   Wrack ab, danach alle **5 Minuten** eins, sobald der Platz wieder frei ist.
2. **Ausschlachten:** Am Wrack E halten (2 s pro Teil). Die Teile kommen in
   fester Reihenfolge ab und landen vorn auf der Teilematte:

   | Teil | Wert | Wohin |
   |---|---|---|
   | 4 × Alufelge | 6 Cr | Schrottpresse → Aluballen (4 Felgen, 34 Cr) |
   | Autobatterie | 9 Cr | Direktverkauf, Auftrag |
   | 2 × Kabelknäuel | 7 Cr | Kabelschäler oder Presse |
   | Kupferrohr (Kühler) | 6 Cr | Presse |

   Mit jeder Felge fehlt dem Wrack ein Rad, und es sackt ab. Juri und Hanna holen
   die Teile von der Matte wie lose Teile von der Abladepalette. Liegen von
   einem früheren Wrack noch Teile auf der Matte, geht es erst weiter, wenn Platz
   ist (die Matte fasst genau ein Wrack).
3. **Karosserie:** Übrig bleibt die leere Karosserie.
   - Steht eine **Autopresse** (450 Cr, 4 × 6 m, eine) mit ihrer Mitte höchstens
     **6 m** von der Mitte des Stellplatzes entfernt, zieht sie die Karosserie
     selbst hinein. Die Seitenwände fahren zusammen, der Deckel klappt herunter.
     Nach 12 Sekunden liegt ein **Autopaket** (55 Cr) auf der Ablage. Die
     Mitarbeiter verkaufen es; ein Förderband kann es zu einer Ballenpalette
     bringen.
   - Ohne Autopresse in Reichweite: E am Wrack, und Kowalski nimmt die
     Karosserie für **12 Cr** zurück.

## Erklären und Zeigen

- Baukatalog: Beschreibung beider Anlagen mit Reichweite; die Autopresse zeigt
  beim Platzieren ihren 6-m-Ring.
- Am Wrack: „Noch 6 Teile · als Nächstes: Autobatterie“, „Ansehen“ erklärt den
  ganzen Ablauf. Mit leerer Karosserie sagt die Anzeige, ob die Presse sie holt
  oder ob Kowalski sie mitnimmt.
- An der Autopresse: Status, Ablage und eine Warnung, wenn kein Stellplatz in
  Reichweite steht.
- Toast bei jeder Ankunft: „Abschleppdienst Kowalski stellt ein Autowrack ab.“

## Wirtschaft

Nach dem [Wirtschaftsbericht](balance-report.md) bringt ein Stellplatz mit
Autopresse etwa 26 Cr pro Minute (Felgen gepresst), ohne Presse etwa 17 Cr.
Zwei Stellplätze und die Presse kosten 950 Cr und haben sich nach etwa einer
halben Stunde bezahlt gemacht. Neue Aufträge: Aluballen (Kessler), Autopakete
(Stahlwerk), Autobatterien (Krull).

## Technik

- `WreckTable` (`data/wrecks/wreck_table.tres`): Takt, Teile, Halte-Zeit,
  Rücknahmepreis, Autopaket, Modelle.
- `WreckBay` (Szene `scenes/machines/WreckBay.tscn`): Ankunft, `take_part()`,
  `take_body()` für die Presse, `tow_body()`, Teilematte; `offers_pickup()`
  lässt Mitarbeiter die Teile holen. `WreckControls` ist die Halte-Aktion am
  Wrack.
- `CarPress` (Szene `scenes/machines/CarPress.tscn`): sucht Stellplätze in
  `REACH`, presst, legt das Paket ab; Ausgang über die Maschinen-Schnittstelle
  (`get_output_items`, `holds_output`). `CarPressControls` schaltet sie.
- Aluminium ist die vierte Materialgruppe der Schrottpresse
  (`data/materials/aluminium.tres`); seit 30.11. sortiert die Sortiermaschine
  Felgen in ihre Alukiste ([Verarbeitungskette](processing-chain.md)).
- Zustand über `get_placed_state`/`apply_placed_state` (Wrack, Teile, Matte,
  Pressvorgang). Die Spielstandversion bleibt 7.
- Modelle: `tools/blender/props_wrecks.py` (die Wracks aus den CC0-Stadtautos,
  Räder als eigene Gruppen `WheelFL`, `WheelFR`, `WheelsBack`).
- Tests: `tests/integration/test_car_wrecks.gd`.

## Mitarbeiter schlachten aus (30.11.)

Juri und Hanna schrauben selbst Teile ab, wenn sonst nichts wartet: nach
losen Teilen, Maschinen und Verkauf, vor den Fundstellen. Sie brauchen dafür
so lange wie der Spieler (2 s pro Teil, mal Werkzeug- und Pausencontainer-
Faktor), stellen sich vor die Teilematte und arbeiten nur, solange darauf Platz
ist. Jeder nimmt sich ein eigenes Wrack (Belegung `wreck:<uid>`). Schalter im
Mitarbeiterfenster: „Autowracks ausschlachten“ (an, sobald ein Stellplatz
steht; wird gespeichert). Zähler `stripped` in der Mitarbeiter-Statistik.

## Offen

- Eine eigene Materialgruppe für die Autobatterie (Blei) gibt es noch nicht.
