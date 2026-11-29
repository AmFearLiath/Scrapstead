# Aufgaben für weitere Agenten

**Stand:** 28.11.2026 · Vorher lesen: [erreicht.md](erreicht.md) und den
[Prüfbericht](#teil-d--prüfbericht-vom-28112026) am Ende

Diese Aufgaben erweitern Spielfunktionen und Inhalte **nach dem bestehenden
Plan**. Sie sind so geschnitten, dass mehrere Agenten parallel arbeiten können,
ohne die Hauptentwicklung zu übernehmen und **ohne Grafiken zu erstellen**.

---

## Teil A — Verbindliche Regeln

### A1. Rollen
- Die **Hauptentwicklerrolle** bleibt beim Hauptentwickler (Claude in der
  Hauptsitzung). Er entscheidet über Architektur, Grafikstil, Spielgefühl,
  Balancing-Freigaben und führt in `main` zusammen.
- Agenten arbeiten **je Aufgabe auf einem eigenen Branch**
  (`agent/<aufgaben-id>-<kurzname>`, z. B. `agent/F1-auftraege-daten`) und
  öffnen einen Pull Request. **Nie direkt nach `main` pushen, nie mergen.**
- Eine Aufgabe pro Branch. Wer eine Aufgabe beginnt, trägt sich unten in der
  Spalte „Bearbeitung“ ein (im eigenen PR). Ist sie fertig, wird daraus
  „fertig, wartet auf Prüfung“; erst der Hauptentwickler setzt „erledigt“.
- **Eigenes Arbeitsverzeichnis:** Jeder Agent arbeitet in einem eigenen
  Git-Worktree, nie in der Hauptarbeitskopie `F:\Scrapstead`:
  `git worktree add ..\scrapstead-<id> -b agent/<id>-<kurzname> main`
  (Engine nach `_engine\` kopieren oder verlinken). So stören sich Agenten und
  Hauptentwickler nicht.
- Baut eine Aufgabe auf einer anderen, noch nicht übernommenen auf, wird das
  im Commit genannt („baut auf agent/F1-… auf“). Sonst immer von `main` abzweigen.
- Fertige Branches nach `origin` pushen (`git push -u origin agent/...`) und,
  wenn möglich, einen Pull Request öffnen. Nicht committete Arbeit am Ende einer
  Sitzung vermeiden: lieber einen Zwischenstand-Commit auf dem eigenen Branch.

### A2. Keine Grafikarbeit
- Keine neuen oder geänderten Modelle, Texturen, Shader, Materialien,
  Umgebungen, Thumbnails, UI-Bilder, Icons.
- Tabu sind: `tools/blender/`, `assets/models/`, `assets/shaders/`,
  `assets/materials/`, `assets/environment/`, `assets/ui/`, `scenes/world/OutsideScenery.tscn`,
  `tools/make_scenery.py`, `tools/make_thumbnails.py`.
- Erlaubt ist, **vorhandene** Modelle und Szenen wiederzuverwenden. Braucht
  eine Funktion ein neues Modell, kommt sie mit einem vorhandenen Platzhalter
  und einem Vermerk im PR („Modell nötig: …“); das Modell baut der Hauptentwickler.
- UI nur mit den vorhandenen Bausteinen und dem vorhandenen Theme (Panels wie
  `TaskListPanel`, `SettingsPanel`, `StaffPanel` als Vorbild).

### A3. Architektur (siehe [p0-system-integration](../p0-system-integration.md))
- Nur die Autoloads `GameSession` und `SaveService`. Keine neuen Autoloads,
  kein globaler Event-Bus, kein Service-Locator.
- Neue Inhalte als Ressourcen in `data/` (eigene `Resource`-Klasse in
  `scripts/data/`), nicht als Konstanten im Code.
- Laufzeitlogik als szenenlokale Knoten nach dem Muster von
  `ScrapDeliveries`, `YardStashes`, `ScrapPress`: eigene Signale, eigener
  Speicherblock, Registrierung über den Szenen-Controller.
- Spielstand: Neue Daten als **optionaler** Schlüssel, ältere Spielstände
  müssen ohne ihn laden (Beispiel: `stashes`, `placed.links`). **Keine
  Erhöhung von `SAVE_VERSION`** ohne Freigabe des Hauptentwicklers. Neue
  Schlüssel in `SaveService` validieren.
- Gameplay-Zeit zählt nur, solange gespielt wird (kein Offline-Fortschritt).

### A4. Gemeinsame Dateien mit Konfliktgefahr
Änderungen hier **klein halten** und im PR einzeln begründen:
`scripts/world/OldYardTestController.gd`, `scripts/world/YardWorker.gd`,
`scripts/build/MachineLinks.gd`, `scripts/build/PlacedObjects.gd`,
`scripts/build/BuildMode.gd`, `scripts/core/SaveService.gd`,
`scenes/world/OldYardTest.tscn`, `localization/scrapstead.csv` (nur Zeilen
**anhängen**, keine bestehenden Zeilen umsortieren).

### A5. Texte und Ton
- Jeder sichtbare Text als Schlüssel in `localization/scrapstead.csv`, immer
  **Englisch und Deutsch**. Spalten: `keys,en,de`. Mit dem `csv`-Modul schreiben
  (Kommas in Texten werden gequotet).
- Ton: warm, trocken-humorvoll, nie zynisch; Walt, Scrappy und Juri haben ihre
  eigene Stimme (siehe [lore-walt-wren](../lore-walt-wren.md),
  [scrappy-companion](../scrappy-companion.md)). Spielerhinweise sind kurz und
  erklären in einem Satz, was zu tun ist.

### A6. Tests und Abnahme
- Jede Aufgabe bringt Tests mit (`tests/unit/` oder `tests/integration/`,
  Muster: `test_yard_stashes.gd`, `test_processing_chain.gd`).
- Vor dem PR: komplette Testsuite **und** Neustart-Abnahme grün
  (Befehle in [erreicht.md](erreicht.md), Abschnitt 4). Die Testsuite dauert rund 10 Minuten.
- Ergebnisse ehrlich angeben; nichts als „getestet“ melden, was nicht lief.
- Doku: Fachdokument in `docs/` anlegen oder ergänzen, Beschluss als Vorschlag
  im PR formulieren (der Hauptentwickler trägt ihn ins Entscheidungslog ein).

### A6a. Fachdoku ist Pflicht
Jede Aufgabe liefert ihre Fachdoku mit: neues Dokument in `docs/` oder ein
Abschnitt in einem bestehenden (Spielablauf, Regeln, Daten, Technik, Tests),
und einen Eintrag in [erreicht.md](erreicht.md). Ohne Doku gilt eine Aufgabe
nicht als fertig.

### A6b. Nebenänderungen nur als Vorschlag
Was nicht zur Aufgabe gehört, wird **nicht nebenbei geändert**, sondern im PR
vorgeschlagen. Das gilt besonders für:
- Balancewerte (Preise, Kapazitäten, Zeiten, Belohnungen),
- Regeln anderer Systeme (z. B. wie viele Bänder eine Maschine annimmt),
- Interaktions- und Auswahllogik des Spielers,
- Juris Prioritäten außerhalb der eigenen Aufgabe.
Kleine Fehlerkorrekturen in fremdem Code sind erlaubt, wenn sie mit Test und
Begründung in einem eigenen Commit stehen.

### A7. Sonstiges
- `docs/Game-Design-Document.md` niemals committen (lokale Datei des Nutzers).
- Keine Zugangsdaten, keine kostenpflichtigen Dienste, keine ungetesteten
  Abhängigkeiten. Fremde Assets nur nach Lizenzprüfung (betrifft hier nur Daten).
- Unklare Designfragen nicht selbst entscheiden: im PR als Frage stellen.
- Keine Build-Artefakte, Export-Profile oder Wegwerfdateien committen
  (`build/`, `export_presets.cfg`, `scratch_*`).

---

## Teil B — Aufgaben

Legende Größe: S (bis ½ Tag), M (1 Tag), L (mehrere Tage).
„Hängt ab von“ bedeutet: erst beginnen, wenn die genannte Aufgabe gemergt ist.

| ID | Aufgabe | Größe | Hängt ab von | Bearbeitung |
|---|---|---|---|---|
| F1 | Auftragssystem: Daten und Logik | L | – | erledigt (28.11., in `main`) |
| F2 | Auftragstafel: Bedienung und Panel | M | F1 | erledigt (28.11., in `main`) |
| F3 | Erste Auftragsinhalte (Nachbarn) | M | F1 | erledigt (28.11., in `main`) |
| F4 | Juri nutzt den Flaschenzug | M | – | erledigt (28.11., in `main`) |
| F5 | Juri durchsucht Fundstellen | M | – | erledigt (28.11., in `main`) |
| F6 | Verkaufspalette für Ballen | M | – | erledigt (28.11., in `main`) |
| F7 | Walts zweite Liste: die Verarbeitungskette | S | – | erledigt (29.11., in `main`) |
| F8 | Notizzettel-Hinweise für Maschinen und Bänder | S | – | erledigt (29.11., in `main`) |
| F9 | Mehr Lieferungen und Fundinhalte | S | – | erledigt (29.11., in `main`) |
| F10 | Wirtschaftsbericht (Balance-Werkzeug) | M | – | erledigt (Hauptentwicklung, 29.11.) |
| F11 | Einnahmen-Übersicht im Pausenmenü | M | – | frei |
| Q1 | Lokalisierungs-Prüfung als Test | S | – | frei |
| Q2 | Abnahmetest: komplette Verarbeitungskette | M | – | frei |
| Q3 | Spielstand-Robustheit für neue Blöcke | S | – | frei |
| F12 | Ruf bei den Nachbarn | M | – | frei |
| F13 | Nachfrage-Ereignisse am Markt | M | – | frei |
| F14 | Scrappys Erinnerungen an Walt | M | – | frei |
| F15 | Komfort-Einstellungen | M | – | frei |
| F16 | Inspektionstexte mit „Wofür gut?“ | S | – | frei |
| F17 | Juris Arbeitsreihenfolge | M | – | frei |
| F18 | Auftrags-Variationen und Auftragsketten | M | F12 | frei |
| Q4 | Langzeittest der vollen Kette | M | – | frei |
| Q5 | Leistungsmessung mit voller Kette | S | – | frei |
| Q6 | Tests für Spielstand mit Aufträgen und Palette | S | – | frei |

### F1 — Auftragssystem: Daten und Logik
**Ziel:** Wiederkehrende Aufträge von Nachbarn nach
[quest-mission-event-system](../quest-mission-event-system.md) Abschnitt 3.3, 6, 7 und 8:
„Liefere 3 Kupferballen bis Tag X“, „Bring 5 Holzreste“.
**Umfang:**
- `scripts/data/OrderDefinition.gd` (ID, Auftraggeber-Schlüssel, Ziel als Liste
  `{item, count}`, Belohnung in Credits, Frist in Spielminuten oder ohne Frist,
  Wiederholbarkeit, Freischaltbedingung über Story-Flags oder Besitz) und
  `OrderTable.gd`, Daten in `data/orders/`.
- `scripts/world/YardOrders.gd` (szenenlokal): angebotene, angenommene,
  erfüllte und verfallene Aufträge, Annahme, Teilfortschritt, Abgabe,
  Spielzeit-Fristen, optionaler Speicherblock `orders`.
- Abgabe zunächst am **Verkaufstresen** (`SellStation`): Erfüllt der Korb einen
  angenommenen Auftrag, wird er dort mit Vorrang verrechnet (Umfang klein halten,
  Änderung im PR begründen).
- Kein Strafsystem; verfallene Aufträge verschwinden mit einem freundlichen Hinweis.
**Abnahme:** Tests für Annahme, Teilfortschritt, Abgabe, Frist, Wiederholung,
Speichern/Laden, alter Spielstand ohne `orders`.

### F2 — Auftragstafel: Bedienung und Panel
**Ziel:** Die vorhandene Notiztafel am Eingang (`TestObjects/InspectTestObject`,
Objekt-ID `p0_inspect_board_01`, Skript `InspectTestObject.gd`) wird zur
Auftragstafel; ihre bisherige Ansehen-Funktion bleibt als Zweitaktion erhalten.
**Umfang:** Interaktion „Aufträge ansehen“, Panel nach Vorbild
`TaskListPanel` (Liste, Annehmen, Status, Restzeit), HUD-Meldungen bei neuen,
erfüllten und verfallenden Aufträgen. Nur vorhandenes Theme, keine Bilder.
**Abnahme:** Integrationstest öffnet das Panel, nimmt an, erfüllt; Text DE/EN.

### F3 — Erste Auftragsinhalte
**Ziel:** 8–12 Aufträge der bekannten Nachbarn (Frau Pohl, Krull, Lotte,
Anonym; siehe `data/deliveries/neighbor_deliveries.tres`) mit Humor.
Mischung aus einfachen (lose Teile) und Ketten-Aufträgen (Ballen).
**Abnahme:** Datenvalidierungstest, alle Texte übersetzt, Belohnungen als
Vorschlag mit Begründung (Aufpreis gegenüber Direktverkauf maßvoll, 10–40 %).

### F4 — Juri nutzt den Flaschenzug
**Ziel:** Bergungsobjekte, die den Flaschenzug brauchen (`SalvageableScrap` mit
`required_tool = "hoist"`, z. B. der Träger `bulk_metal_beam_01` im Hof), kann
bisher nur der Spieler freilegen. Juri soll das übernehmen können: Flaschenzug
holen, freilegen, das freigelegte Teil per Handkarren zur Kette oder zum
Verkauf bringen, Flaschenzug zurückbringen. Ohne Flaschenzug meldet er, dass er
ihn braucht (wie bei der Brechstange).
**Umfang:** Werkzeuglogik in `YardWorker.gd` nach dem Muster `TOOL_CART` und
`TOOL_CROWBAR` (ein Werkzeug gleichzeitig), Arbeitsbereich um
Bergungsobjekte erweitern, Sprüche, Anzeige im Personalfenster. Das
Flaschenzug-Modell existiert (`equipment_hoist`). Muster: `test_staff_crowbar.gd`.
**Abnahme:** Tests mit und ohne Flaschenzug, Speichern während er ihn trägt.

### F5 — Juri durchsucht Fundstellen
**Ziel:** Hat Juri nichts zu tun, durchsucht er Fundstellen
([yard-stashes](../yard-stashes.md)) mit Ladung in der Nähe seines Bereichs und
bringt die Funde in die Kette oder zum Verkauf. Werkzeugpflicht gilt auch für ihn.
**Umfang:** neue Aufgabe im Arbeitsablauf, Einstellungsschalter im
Personalfenster („Fundstellen durchsuchen“), längere Suchzeit als der Spieler
(`tool_time_factor`).
**Abnahme:** Test: leerer Hof → Juri sucht → Funde landen in Presse oder Verkauf;
Schalter aus → er sucht nicht.

### F6 — Verkaufspalette für Ballen
**Ziel:** Platzierbares Objekt mit Eingang (Förderband-Ziel), auf dem Ballen
abgelegt werden; Juri holt sie von dort zum Verkauf
([processing-chain](../processing-chain.md), Abschnitt „Offen“).
**Umfang:** Platzierbar mit **vorhandenem** Modell (`pallet_stack`), Logik nach
dem Muster der Sortierkisten (Teil wird angenommen und dort neu erzeugt),
Ports im `PlaceableDefinition`, Speichern. Thumbnail: vorhandenes Bild von
`storage_pallets` wiederverwenden oder im PR als „Bild nötig“ vermerken.
**Abnahme:** Test Presse → Band → Palette → Juri verkauft.

### F7 — Walts zweite Liste: die Verarbeitungskette
**Ziel:** Ist Walts erste Liste erledigt, folgt eine zweite (z. B. „Eine Presse
aufstellen“, „Zwei Maschinen verbinden“, „Den ersten Kupferballen pressen“,
„Die Sortiermaschine in Betrieb nehmen“).
**Umfang:** `TaskList` um eine Folgeliste erweitern (Daten in `data/story/`),
Bedingungen über Flags oder `placed:`, Anzeige im vorhandenen Panel. Neue
Story-Flags dort setzen, wo die Ereignisse schon gemeldet werden
(`StoryDirector.on_linked`, `on_bale_pressed`).
**Abnahme:** Test wie `test_walts_list.gd`.

### F8 — Notizzettel-Hinweise für Maschinen und Bänder
**Ziel:** Der Notizzettel (`StoryDirector.refresh_notes`) gibt passende nächste
Schritte: Presse steht, aber nicht verbunden; Sortiermaschine ohne Band;
Ablage voll; Band blockiert.
**Abnahme:** Test für jeden Hinweis; nie mehr als ein Hinweis gleichzeitig.

### F9 — Mehr Lieferungen und Fundinhalte
**Ziel:** Abwechslung für die Kette: weitere Nachbarlieferungen
(`data/deliveries/neighbor_deliveries.tres`) und überarbeitete Fundtabellen
(`tools/make_stashes.py` → `data/stashes/yard_stashes.tres`), sodass alle drei
Materialgruppen regelmäßig vorkommen. Nur vorhandene Gegenstände.
**Abnahme:** Bestehende Tests grün, neuer Test: über 20 Lieferungen erscheinen
alle drei Materialgruppen.

### F10 — Wirtschaftsbericht (Balance-Werkzeug)
**Ziel:** Ein Kommandozeilen-Werkzeug `tools/balance_report.gd`, das aus den
Daten Erträge pro Spielminute für typische Aufbauten berechnet
(nur Hand, Juri, Magnet, Magnet+Presse, volle Kette) und die
Amortisationszeit jeder Maschine ausgibt.
**Umfang:** Nur lesen und rechnen, **keine Werte ändern**. Ergebnis als
Markdown-Bericht in `docs/balance-report.md` mit Vorschlägen; die Entscheidung
trifft der Hauptentwickler ([gameplay-economy](../gameplay-economy.md) Abschnitt 13).

### F11 — Einnahmen-Übersicht im Pausenmenü
**Ziel:** Ein Panel „Bücher“ zeigt die letzten Buchungen und Summen nach Quelle
(Verkauf, Juri, Aufträge, Ausgaben) aus dem vorhandenen `Wallet`
(`scripts/economy/Wallet.gd`, `get_ledger()` liefert Buchungen mit
`reason`-Schlüssel wie `ui.ledger.staff_sale`).
**Umfang:** Nur Anzeige, Gruppierung über den `reason`-Schlüssel. Vorbild `TaskListPanel`.

### Q1 — Lokalisierungs-Prüfung als Test
Test, der alle `tr()`-Schlüssel in Skripten, Szenen und Daten findet und
prüft, dass jeder in DE und EN existiert und nicht leer ist; plus Liste
unbenutzter Schlüssel als Warnung (nicht als Fehler).

### Q2 — Abnahmetest: komplette Verarbeitungskette
Langer Integrationstest mit Zeitraffer: Eingang herrichten, Juri einstellen,
Magnet, Sortiermaschine, drei Pressen, Bänder; nach N Lieferungen sind alle
drei Ballenarten entstanden und verkauft, nichts ist verloren gegangen
(Anzahl Teile rein = Teile in Ballen + verkaufte Einzelteile + Bestand).

### Q3 — Spielstand-Robustheit für neue Blöcke
Tests für beschädigte oder fehlende Teile der Blöcke `stashes`,
`placed.links`, Maschinenzustände (`hopper`, `items`): Laden darf nie
abstürzen, Fehler werden repariert und als Notiz gemeldet.

### F12 — Ruf bei den Nachbarn
**Ziel:** Nach [characters-residents-relationships](../characters-residents-relationships.md)
Abschnitt 7: Jeder Nachbar hat eine qualitative Beziehungsstufe (unbekannt,
bekannt, verlässlich, vertraut), die aus erfüllten und verfallenen Aufträgen
entsteht. **Keine Balken oder Zahlen im Spiel**, nur Folgen: neue Aufträge,
freundlichere Texte, gelegentlich ein Bonusteil bei der Lieferung.
**Umfang:** Daten je Nachbar (`data/neighbors/`), Stufenlogik szenenlokal
oder in `YardOrders`, optionaler Spielstand-Schlüssel, Freischaltbedingung
`rep:<nachbar>:<stufe>` für Aufträge, Texte DE/EN.
**Abnahme:** Tests für Aufstieg, keine Sperre von Kernfunktionen, Speichern.

### F13 — Nachfrage-Ereignisse am Markt
**Ziel:** Nach [gameplay-economy](../gameplay-economy.md) Abschnitt 5.3:
Gelegentlich ist eine Materialgruppe gefragt („Kupfer gefragt: +20 % für 10
Spielminuten“). Grundpreise bleiben das Sicherheitsnetz, nie Preisstürze.
**Umfang:** Ereignistabelle in `data/market/`, szenenlokaler Markt, Aufschlag
im Verkaufsangebot (`SellStation`), Hinweis als Toast und auf dem Notizzettel,
optionaler Spielstand-Schlüssel. Werte als Vorschlag (A6b).
**Abnahme:** Tests für Aufschlag, Ablauf, Speichern; ohne Ereignis gelten
die alten Preise exakt.

### F14 — Scrappys Erinnerungen an Walt
**Ziel:** Nach [quest-mission-event-system](../quest-mission-event-system.md)
Abschnitt 10.1 und [lore-walt-wren](../lore-walt-wren.md): Bei Meilensteinen
(erster Ballen, erste Sortierung, zehnter Auftrag, erste Nacht mit Strahler
…) erinnert sich Scrappy an eine kurze Walt-Geschichte. Keine Aufgabenliste,
nur Erinnerungen, jede genau einmal.
**Umfang:** 8–12 Erinnerungen als Sequenzen in `data/story/scrappy_lines.tres`
(Muster: `built_sorter`), Auslöser über vorhandene Story-Flags oder Signale
im `StoryDirector`, Texte DE/EN im Ton der Lore.
**Abnahme:** Test je Auslöser, jede Erinnerung nur einmal, auch nach Laden.

### F15 — Komfort-Einstellungen
**Ziel:** Nach [ui-ux](../ui-ux.md) Abschnitt 6: UI-Skalierung, Tastenbelegung
ändern (inklusive Zurücksetzen), Zoomgeschwindigkeit der Kamera, Geschwindigkeit
der Sprechblasentexte. Gilt im Haupt- und im Pausenmenü.
**Umfang:** Neue Einstellungen in `GameSession` (Muster `graphics_quality`),
Bedienelemente in `SettingsPanel` und `MainMenuUI` mit vorhandenem Theme,
Speicherung in den Einstellungen, Tastenhinweise (`InputHints`) folgen der
Belegung.
**Abnahme:** Tests für Speichern, Anwenden, ungültige Werte, Konflikte bei
doppelt belegten Tasten.

### F16 — Inspektionstexte mit „Wofür gut?“
**Ziel:** Jeder Gegenstand, jede Maschine und jede Fundstelle zeigt in der
Inspektion (Taste R) zusätzlich, wohin er in der Kette passt („Kommt in die
Presse: Kupfer & Elektronik“, „Erst zerlegen“, „Direkt verkaufen“).
**Umfang:** Ableitung aus vorhandenen Daten (`MaterialGroup`, Zerlegeprofile,
Kategorien), kein Text pro Gegenstand von Hand, Texte DE/EN.
**Abnahme:** Test über alle Gegenstände: jeder hat einen Hinweis.

### F17 — Juris Arbeitsreihenfolge
**Ziel:** Nach [gameplay-economy](../gameplay-economy.md) Abschnitt 7.2: Im
Personalfenster wählt der Spieler eine von drei Arbeitsweisen: „Palette
zuerst“, „Aufträge zuerst“, „Maschinen versorgen zuerst“. Die bisherigen
Schalter (Zerlegen, Fundstellen) bleiben.
**Umfang:** `YardWorker._next_task` mit einer klar dokumentierten
Prioritätenliste je Arbeitsweise, Auswahl im `StaffPanel`, Speicherung im
Mitarbeiter-Block (optional). Gemeinsame Datei, Änderungen klein halten (A4).
**Abnahme:** Test je Arbeitsweise mit gleicher Ausgangslage, unterschiedliche
erste Handlung.

### F18 — Auftrags-Variationen und Auftragsketten
**Ziel:** Nach [quest-mission-event-system](../quest-mission-event-system.md)
Abschnitte 9 und 10: Aufträge mit Varianten (Menge, Frist, Belohnung in
Grenzen zufällig, aber reproduzierbar) und kleine zwei- bis dreiteilige
Auftragsketten eines Nachbarn mit einer Mini-Geschichte; die nächste Stufe
erscheint erst nach Abschluss der vorigen.
**Umfang:** Erweiterung von `OrderDefinition` (Varianten, Vorgänger), Inhalte
für jeden Nachbarn, Texte DE/EN. Belohnungsrahmen als Vorschlag (A6b).
**Abnahme:** Tests für Reproduzierbarkeit, Kettenreihenfolge, Speichern.

### Q4 — Langzeittest der vollen Kette
Integrationstest im Zeitraffer über 60 Spielminuten mit Magnet,
Sortiermaschine, drei Pressen, Palette, Juri, Lieferungen und Aufträgen.
Prüft: Anzahl der Weltobjekte bleibt begrenzt, keine Teile gehen verloren oder
entstehen doppelt, keine Fehler im Log, Speichern und Laden mittendrin.

### Q5 — Leistungsmessung mit voller Kette
`tools/measure_performance.gd` um ein Szenario mit voller Kette und vielen
Bändern erweitern; Ergebnis (Bilder pro Sekunde, Zeit pro Frame) in
`docs/p4-vertical-slice.md` ergänzen. Nur messen, nichts optimieren; Auffälliges
als Vorschlag melden.

### Q6 — Tests für Spielstand mit Aufträgen und Palette
Ergänzt Q3 um die neuen Blöcke `orders`, Verkaufspalette und Juris
Werkzeugzustände (Flaschenzug): beschädigte oder fehlende Daten laden ohne
Absturz, werden repariert und als Notiz gemeldet.

---

## Teil C — Nicht für Agenten

Diese Themen bleiben beim Hauptentwickler, weil sie Grafik, Weltgestaltung
oder Grundsatzentscheidungen brauchen: Grundstückserweiterung, neue Maschinen
mit eigenem Modell, Region und Figuren (Phase 5), Grafik- und
Umgebungsarbeiten (Natur-Assets, Kulisse), neue Mitarbeiterrollen,
Spielstand-Versionssprünge, Änderungen am Bausystem-Kern.

---

## Teil D — Prüfbericht vom 28.11.2026

**Geprüft:** F1–F6 (Commits `5b7476e` bis `951f4da`) und der nicht committete
Zwischenstand von F7–F9 auf `agent/F7-walts-zweite-liste`.

**Ergebnis F1–F6: übernommen in `main`.**
- 165/165 Tests und die Neustart-Abnahme grün (getrennt nachgeprüft).
- Keine Grafikarbeit, nur vorhandene Modelle (Palette nutzt `pallet_stack`).
- Spielstandversion unverändert, neuer Block `orders` optional und geprüft.
- Texte DE/EN, nur angehängt.
- Nebenänderungen ohne Rücksprache, nachträglich als sinnvoll übernommen:
  Auswahlpriorität für lose Teile (F3), Juri hält Teile für Aufträge zurück (F6).
- Fehlte: Fachdoku für alle sechs Aufgaben (vom Hauptentwickler nachgezogen:
  [orders.md](../orders.md), Ergänzungen in `first-employee.md` und
  `processing-chain.md`), Status „erledigt“ in der Tabelle, Push und Pull Requests.
- Branches waren gestapelt statt je von `main` abgezweigt; ohne Hinweis im
  Commit. Für die Übernahme unproblematisch, künftig nach A1 kennzeichnen.
- Englische Texte von Juri wirken stellenweise steif („Let us see“, „I will
  fetch“); bei Gelegenheit natürlicher formulieren.

**Zwischenstand F7–F9: am 29.11. vom Hauptentwickler übernommen** (siehe Nachtrag unten).
- 170/170 Tests und die Neustart-Abnahme grün (Kopie getestet).
- Drei Aufgaben in einem Branch und in der Hauptarbeitskopie statt in einem
  eigenen Worktree; nichts committet.
- Enthält Änderungen außerhalb von F7–F9, die als Vorschlag zu behandeln sind
  (A6b): Pressentrichter 12 → 18, Juri darf Kategorie `material` tragen,
  Maschinen nehmen so viele Bänder an, wie sie Eingangsfelder haben (Presse: 2),
  Magnetsammler-Status „außer Reichweite“, Anzeige voller Sortierkisten,
  Änderungen an Wirtschaftsanzeige und Pausenmenü.
- Liegt außerdem in der Arbeitskopie: `export_presets.cfg`,
  `scratch_pck_test.gd.uid`, Eintrag `/build/` in `.gitignore`. Nicht committen.
- Bitte vor Abgabe: in einen eigenen Worktree umziehen, F7, F8 und F9 als
  getrennte Commits, Nebenänderungen als eigene Commits mit Begründung oder als
  Vorschlag, Fachdoku ergänzen.

### Nachtrag 29.11.2026 — F7–F9 übernommen

Der Agent hat die Arbeit nicht abgeschlossen; der Hauptentwickler hat den
Zwischenstand übernommen, in drei Commits aufgeteilt (F9; Kettenverbesserungen;
F7+F8 mit HUD-Schnellzugriff) und nach `main` geführt. 170/170 Tests und die
Neustart-Abnahme grün.
- **Übernommen:** Pressentrichter 18 mit Verstopfungsschutz, feste
  Materialzuweisung an Sortierausgängen, zwei Bänder pro Presse, Juri trägt
  Material und zeigt seine Tätigkeit, neue Statusanzeigen, HUD-Knöpfe für Walts
  Liste und Brief, Fehlerkorrektur bei leeren Fundstellen.
- **Verworfen:** die von Hand verkürzten Nachfüllzeiten und erhöhten Ladungen
  der Fundstellen (3,8 → 14,1 Teile pro Spielminute, rund 70 Cr/min nebenbei).
  Die Daten werden immer aus `tools/make_stashes.py` erzeugt, nie von Hand.
- **Nicht committet, bleibt lokal:** `export_presets.cfg`,
  `scratch_pck_test.gd.uid`, die Exporteinstellung in `project.godot`.
- Zwei Dateien waren mit Windows-Zeilenenden gespeichert; bitte LF verwenden.
