# Region, Bergungsfahrten und Gleisanschluss (Phase 4)

Bisher passierte alles auf dem eigenen Hof. In Phase 4 wird das Tal drumherum
wichtig, ohne ein zweites Managementspiel zu werden. Die Region ist eine
**Karte im Spiel**, keine begehbare Welt: Du schickst deine Leute los, und der
Hof bleibt der Ort, an dem du spielst.
Bezug: [Regionalkarte und Weltfreischaltung](regional-map-and-world-progression.md),
[Welt, Erkundung und Aktivitäten](world-exploration-activities.md).

**Beschluss des Nutzers (04.12.2026):** Phase 4 kommt in drei Etappen:
Regionalkarte und Bergungsfahrten, Gemeinschaftsprojekte, Gleisanschluss.
Die Karte ersetzt eine begehbare Region. Der Pritschenwagen kommt auf Stufe 2,
und alle Mitarbeiter dürfen fahren.

## Etappe 1: Regionalkarte und Bergungsfahrten

### Pritschenwagen und Walts Karte

- **Pritschenwagen** im Bestellkatalog: Kowalskis alter Wagen, rostrot mit
  gelber Tür, **900 Cr**, ab Stufe 2 (`pickup_truck`, `requires_flag =
  business_level_2`).
- Er parkt **vor dem Tor** rechts an der Straße. Daneben steht **Walts Landkarte**
  auf zwei Pfosten. Mit **E: Karte ansehen** öffnet sich die Karte. Die Tafel
  zeigt im Hinweis, ob der Wagen bereit ist oder wer gerade wohin unterwegs ist.
- Solange noch keine Fahrt gemacht wurde, steht auf dem Notizzettel:
  „Schick jemanden mit dem Pritschenwagen los (Walts Karte am Tor).“

### Die Orte

| Ort | Bekannt | Hin und zurück | Wieder lohnend | Ladung | Bringt meist |
|---|---|---|---|---|---|
| Stadt (`town`) | von Anfang an | 90 Min. | nach 1 Tag | 5–7 Teile | Dosen, kaputte Radios und Toaster, Kabel, selten eine Messingfigur |
| Brinkmann-Hof (`farm`) | von Anfang an | 120 Min. | nach 1 Tag | 6–8 Teile | Holzreste, rostige Schrauben, Dosen, Autobatterie, Alufelge |
| Industriehalle (`industry`) | Benno erzählt davon | 150 Min. | nach 2 Tagen | 6–8 Teile | Kupferrohre, Kabel, Elektronik, Alufelgen, ab und zu ein Stahlträger |
| Güterbahnhof (`railway`) | Frau Pohl erzählt davon | 180 Min. | nach 2 Tagen | 7–9 Teile | rostige Schrauben, Kupferrohre, Stahlträger, eine verschlossene Kiste, Messingfigur |

- Zeiten sind Spielminuten (ein Spieltag von 6 bis 22 Uhr dauert 18 echte
  Minuten, eine Fahrt in die Stadt also gut anderthalb echte Minuten).
- Ein angefahrener Ort ist für den Rest des Tages und je nach Ort bis zu zwei
  Tage **abgeräumt**. Die Karte sagt, ab welchem Tag es sich wieder lohnt.
- **Unbekannte Orte** stehen als leere Nadel mit „?“ auf der Karte. Benno erzählt
  von der Industriehalle, Frau Pohl vom Güterbahnhof. Das passiert bei einem
  Besuch, sobald der Pritschenwagen da ist und sie dich mindestens kennen
  (Stufe „bekannt“). Ein Kapitel ihrer Geschichte geht vor.

### Eine Fahrt

1. Auf der Karte einen bekannten, nicht abgeräumten Ort wählen, darunter wer
   fährt (alle angestellten Mitarbeiter, die nicht pausieren und nicht gerade
   mit dem Firmen-LKW unterwegs sind), dann „Los, …!“.
2. Die Person macht fertig, was sie in den Händen hat, bringt Werkzeug zurück,
   geht durchs Tor zum Pritschenwagen und fährt los. Auf dem Hof fehlt sie,
   solange die Fahrt dauert. Entlassen oder pausieren geht in der Zeit nicht.
3. Der Wagen fährt die Straße hinunter aus dem Bild und kommt am Ende zurück.
4. Zurück am Tor: Die Ladung liegt auf der Lieferpalette, eine Meldung sagt,
   wer woher wie viele Teile mitgebracht hat. Die Person geht wieder an die
   Arbeit.

Es gibt keine Risiken oder Strafen. Eine Fahrt kostet nur die Arbeitszeit der
Person auf dem Hof.

### Technik

- `scripts/world/Region.gd` (RefCounted): Orte (`PLACES`), bekannte Orte,
  `ready_day`, Besuche, laufende Fahrt `{place, driver, left, total, away,
  cargo, day}`. Die Ladung wird beim Planen gewürfelt, damit ein Spielstand sie
  behält. Spielstand-Block `region` (optional, Version bleibt 7).
- `scripts/world/RegionBoard.gd` (Interactable, Ergebnis `panel = "region"`),
  `scripts/ui/RegionMapPanel.gd` (Karte im Code gebaut wie das Fotoalbum).
- `YardWorker`: `go_on_trip(route)`, `start_trip()`, `end_trip(at)`,
  `can_go_on_trip()`, `is_on_trip()`, Signal `trip_boarded`, Aufgabe
  `TO_VEHICLE`. Unterwegs ist er unsichtbar und ohne Aufgabe (`DRIVING`).
- Controller-Abschnitt „The region and salvage trips“: `send_trip`,
  `_update_region` (Spielminuten = `delta × clock.speed × clock.get_rate()`),
  `_trip_back` (Ladung per `deliveries.deliver_items` ohne Absender, eigene
  Meldung), `_region_tip` beim Nachbarbesuch, `get_region_notes`.
  Nach dem Laden setzt `_resume_trip` den Fahrer wieder in den Wagen oder
  schickt ihn erneut los.
- Modelle: `tools/blender/props_region.py` (`pickup_truck`, `region_board`).
- Tests: `tests/integration/test_region.gd`. Screenshots:
  `capture_screens.gd -- --only=region` (70a–70f).

### Offen

- Nicht von Hand gespielt; geprüft über Tests und Screenshots.
- Der Pritschenwagen fährt geradeaus aus dem Bild; eine eigene Straße gibt es
  vor dem Tor nicht.
- Steht der Spieler im Torweg, wartet der Fahrer, bis er vorbeikommt.

## Etappe 2: Gemeinschaftsprojekte

Jeder Ort auf Walts Karte hat ein Projekt in drei Abschnitten. Unter der Karte
steht, was der nächste Abschnitt braucht. **Mitmachen** zahlt den Beitrag und
startet den Abschnitt. Danach liefert man die Waren an der Theke (ein Auftrag
ohne Frist, die Mitarbeiter bringen Teile dafür ebenfalls hin) und/oder macht
Fahrten dorthin. Mehrere Projekte dürfen gleichzeitig laufen, pro Ort immer
nur ein Abschnitt. Laufende Abschnitte stehen auf dem Notizzettel.

| Ort | Projekt | Abschnitt 1 | Abschnitt 2 | Abschnitt 3 | Danach |
|---|---|---|---|---|---|
| Stadt | Kowalskis Werkstatt wiedereröffnen | 100 Cr · 4 Kupferdraht | 150 Cr · 2 Stahlballen · 1 Fahrt | 200 Cr · 3 Elektronik, 1 Messingfigur | größere Ladungen mit mehr Elektronik und Radios; **montags** Kowalskis Kiste (Geräte, Kabel, Elektronik) |
| Brinkmann-Hof | Brinkmanns Scheune | 100 Cr · 3 Holzbündel | 150 Cr · 8 Schrauben, 1 Stahlballen | 200 Cr · 2 Autobatterien · 1 Fahrt | größere Ladungen mit Batterien und Holz; **donnerstags** eine Fuhre Holz und Eisen |
| Industriehalle | Die Halle am Fluss räumen | 150 Cr · 2 Fahrten | 250 Cr · 3 Stahlballen | 300 Cr · 2 Kupferballen, 2 blankes Kupfer | größere Ladungen mit Kupfer; **dienstags** Hartwigs Lieferung |
| Güterbahnhof | Der Bahnhofsvorplatz | 200 Cr · 2 Fahrten | 300 Cr · 3 Stahl-, 2 Holzballen | 400 Cr · 1 Kupferballen, 4 Elektronik | größere Ladungen; der Bahnhofsvorsteher bietet ein eigenes Gleis an (Etappe 3) |

- Die Aufträge zahlen wie jeder Auftrag etwas über dem Warenwert
  (Balance-Band 1,10–1,40). Der Beitrag ist der eigentliche Preis des Projekts.
- Ein Abschnitt fertig: Meldung mit einem Satz der Leute vor Ort.
- Projekt fertig: Story-Flag `region_project_<ort>`, die Karte zeigt einen
  Ring um den Ort und eine neue Beschreibung, Scrappy macht ein Album-Foto
  (`project_<ort>`), und die Nachbarn reden darüber (Neuigkeit `project`).

### Technik

- `scripts/world/RegionProjects.gd`: Projekte, Abschnitt je Ort, laufende
  Abschnitte, Fahrten im Abschnitt; Spielstand-Block `region_projects`.
- Aufträge `project_<ort>_<n>` in `data/orders/yard_orders.tres` (Kunde
  `region.<ort>`, nie von selbst angeboten). Nach dem Laden stellt
  `_restore_project_orders` verlorene Aufträge wieder her.
- Controller: `start_project`, `_check_project` (nach Auftrag und nach
  Fahrt), `_project_finished`, `_project_suppliers` (morgens),
  `get_project_notes`. `Region.improved` vergrößert die Ladungen.
- Tests: `tests/integration/test_region_projects.gd`. Screenshots 71a–71d.

