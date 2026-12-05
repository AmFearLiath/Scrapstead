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

## Etappe 3: Gleisanschluss

Die zweite Erweiterung nach Krulls Brache. Ist der **Bahnhofsvorplatz** fertig
und der Hof auf **Stufe 4**, bietet der Bahnhofsvorsteher das alte Abstellgleis
hinter dem Nordzaun an (Meldung und Notizzettel). Es steht dann im
Bestellkatalog: **Gleisanschluss, 2500 Cr** (`rail_siding`, `requires_flag =
rail_siding_offered`).

### Was sich ändert

- Hinter dem Nordzaun liegt ein Gleis mit Prellbock. Zwei Zaunfelder (x 20–28)
  sind als Ladelücke offen; die Absperrung bleibt, der Hof wird nicht größer.
  Autowracks und Schrott, die auf der Trasse standen, sind weg.
- Innen am Zaun steht die **Bahnrampe** (`RailRamp`, eine Ballenpalette für
  bis zu **16 Ballen**). Mit **E: Ballen auf die Rampe** legt man alle Ballen
  aus dem Korb ab. Der Hinweis zeigt Füllstand und wann der nächste Wagen kommt.
- **Jeden zweiten Morgen** (zuerst am Morgen nach dem Kauf) rollt ein
  **Güterwagen** von Westen an die Rampe. Er bringt **10–13 Teile Schrott**
  (Stahlträger, Kupferrohre, Schrauben, Kabel, Alufelgen, ab und zu eine
  Batterie oder eine verschlossene Kiste). Die Teile liegen vor der Rampe.
- Solange der Wagen da ist, bringen die Mitarbeiter fertige Ballen ebenfalls
  auf die Rampe (wie beim Firmen-LKW an die Laderampe).
- Um **18:00** fährt der Wagen ab und nimmt alle Ballen mit: zuerst für
  **Bahnaufträge**, der Rest wird mit **+25 %** auf den Thekenpreis verkauft.
  Ohne Ballen fährt er leer.
- Zwei Bahnaufträge (Großaufträge, `owns:rail_siding`): **Ein Wagen Stahl**
  (12 Stahlballen, 400 Cr) und **Gemischte Ladung für die Stadt** (je 4 Kupfer-,
  Alu- und Holzballen, 540 Cr). Der Firmen-LKW liefert sie nicht.
- Beim ersten Wagen macht Scrappy ein Album-Foto (`rail`).

### Technik

- `scripts/world/RailSiding.gd` (RefCounted): Kaufdatum, Wagentage,
  `arrive`, `should_leave`, `depart` (Bahnaufträge per
  `YardOrders.deliver_freight(..., rail = true)`, Rest mal `PRICE_FACTOR`).
  Spielstand-Block `rail` mit dem Rampeninhalt (`ramp`).
- `scripts/world/RailRamp.gd` (BalePallet im Code gebaut),
  `scripts/world/RailRampControls.gd` (Interactable am Rampenrand).
- Controller-Abschnitt „Rail siding“: `_setup_rail` (direkt nach den
  platzierten Objekten, damit die Ballen vor den Objektzuständen existieren),
  `_check_rail_offer` (nach dem Projekt, beim Stufenaufstieg, beim Laden),
  `_rail_morning` (morgens), `_update_rail` (Abfahrt, Wagenfahrt),
  `get_rail_status`, `get_rail_notes`.
- Modelle: `tools/blender/props_rail.py` (`rail_track`, `buffer_stop`,
  `freight_wagon`, `rail_ramp`).
- Tests: `tests/integration/test_rail_siding.gd`. Screenshots `capture_screens.gd -- --only=rail` (72a–72d).

### Offen

- Nicht von Hand gespielt; geprüft über Tests und Screenshots.
- Der Wagen hat keine Lok; er rollt allein an die Rampe.
- Bahnaufträge teilen sich die zwei Großauftrags-Plätze mit den LKW-Aufträgen.

## Phase 6, T1: Die Talkarte

Walts Karte ist jetzt ein Bild des Tals statt Nadeln auf Papierfarbe: ein
kleines Diorama, in Blender von oben gerendert und danach wie eine alte
Papierkarte bearbeitet (Papierkorn, Tuschekanten, dunkler Rand, Kompassrose).

### Was man sieht

- Den Hof in der Mitte, die Landstraße nach Süden, den Fluss mit Brücken, die
  Bahnstrecke oben mit dem eigenen Gleis zum Hof, Felder, Wälder und Hügel.
- Die sechs Orte: Stadt, Brinkmann-Hof, Industriehalle, Güterbahnhof und neu
  **Grüngürtel** (Wald am Weiher) und **Kiesgrube** (stillgelegt, westlich vom
  Fluss).
- **Nebel** über Orten, von denen noch niemand erzählt hat; die Nadel zeigt „?“.
- Die **Straße** zum gewählten Ort ist hervorgehoben, die anderen bekannten
  Wege sind blass eingezeichnet. Der Pritschenwagen fährt sichtbar auf der
  Straße hin und zurück.
- **Fertige Gemeinschaftsprojekte** verändern das Bild: Kowalskis Werkstatt
  bekommt ein neues Dach und ein Schild, Brinkmanns Scheune ein ganzes Dach,
  die Halle am Fluss einen sauberen Vorplatz, der Bahnhofsvorplatz Beete und
  eine Bank.
- **Ebenen** oben links: Wege, Projekte, Standorte (für T2) lassen sich
  ausblenden. **Zoom** mit dem Mausrad oder + / −, bis 3-fach; ziehen
  verschiebt die Karte.

### Die neuen Orte

| Ort | Bekannt | Hin und zurück | Wieder lohnend | Ladung | Bringt meist |
|---|---|---|---|---|---|
| Grüngürtel (`greenbelt`) | Lotte erzählt davon | 120 Min. | nach 1 Tag | 5–7 Teile | Holzreste, Dosen, rostige Schrauben, selten Batterie, Felge oder Messingfigur |
| Kiesgrube (`quarry`) | ab Betriebsstufe 3 (mit Pritschenwagen) | 160 Min. | nach 2 Tagen | 6–8 Teile | rostige Schrauben, Stahlträger, Schredderstahl, ab und zu eine verschlossene Kiste |

Die Kiesgrube erzählt kein Nachbar: Sie erscheint mit Betriebsstufe 3 auf der
Karte („Walt hat sie zweimal eingekreist“). Beide Orte haben kein
Gemeinschaftsprojekt; das Feld unter der Karte sagt das.

### Technik

- `data/region/valley_layout.json`: Lage von Hof und Orten, Straßen (als
  Strecken vom Hof aus), Fluss, Bahn, Wälder, Hügel, Felder in Kartenmaßen
  0..1. Blender und Spiel lesen dieselbe Datei.
- `tools/blender/valley_map.py` baut das Diorama und rendert es von oben
  (1800 × 1200), dazu für jede Überlagerung das Bild mit ihr.
  `tools/blender/valley_map_post.py` (System-Python mit Pillow und NumPy)
  macht daraus die Papierkarte `assets/ui/map/valley_base.png` und schneidet
  die Überlagerungen per Bildvergleich aus (`assets/ui/map/overlays/`,
  Positionen in `data/region/valley_overlays.json`).
- `scripts/world/ValleyLayout.gd`: liest beide Dateien (als JSON-Ressourcen,
  damit sie im Export landen), Punkte, Straßen, `along()` für den Wagen,
  Überlagerungen.
- `RegionMapPanel`: Karte mit Zoom (`zoom_by`, `center_on`), Ebenen
  (`set_layer`), `get_shown_overlays()`, `map_overlays` (Callable der Szene für
  die Standorte aus T2). `place_point()` bleibt die Stelle im Kartenfenster.
- Controller: `_check_quarry_tip()` beim Laden, beim Kauf des Wagens und beim
  Stufenaufstieg.
- Tests: `tests/integration/test_valley_map.gd`. Screenshots: `--only=region`
  (70b, 70e, 71c, 71e).

Neu bauen:

```
F:\_blender\blender.exe -b -P tools/blender/valley_map.py -- --out <Ordner>
python tools/blender/valley_map_post.py <Ordner>
```
