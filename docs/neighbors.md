# Nachbarn mit Geschichten (Phase 3)

Die Nachbarn, die bisher nur Zettel an Lieferungen schrieben, kommen auf den
Hof: Benno von der Werkstatt, Frau Pohl und Lotte (9). Sie schauen sich um,
plaudern mit dir und mit ihrem Liebling auf dem Hof und gehen wieder. Wie gut
du sie kennst, wächst still mit; eine Anzeige dafür gibt es nicht, man merkt es
an dem, was sie sagen.

## Etappe 1: Besuche

### Wer kommt

| Nachbar | Kommt zu | Ab | Eigenart |
|---|---|---|---|
| Benno (`krull`) | Juri, seinem alten Lehrling (sonst zu dir) | 9:00 | trocken, Mechaniker, kannte Walt |
| Frau Pohl (`pohl`) | an die Theke | 9:00 | endloser Keller, Kuchen, fragt viel |
| Lotte (`lotte`) | zu Scrappy (sonst zu dir) | 13:30 (Schule) | neundreiviertel, Scrappys größter Fan |

- Ab Tag 2, sobald der Eingang hergerichtet ist (`yard_entrance`) – vorher
  sieht der Hof nicht offen aus.
- Pro Tag ein oder zwei Besuche, nie dieselbe Person zweimal, zwischen ihrer
  ersten Stunde und 17:30. Bei Gewitter warten sie, bis es vorbei ist. Wer bis
  zum späten Nachmittag nicht kam, kommt an dem Tag nicht mehr; um 22:00 gehen
  alle nach Hause.
- Sie kommen durchs Tor, gehen zu ihrem Ziel (und folgen ihm, wenn es
  weitergeht), bleiben knapp eine Minute und verabschieden sich.

### Was sie sagen

- **Begrüßung und Abschied** hängen von der Bekanntschaft ab (`hello.<stufe>`,
  `bye.<stufe>`).
- **Unterwegs** sagen sie etwas über den Hof (`yard.n`) oder sprechen ihren
  Liebling an, der antwortet: Benno und Juri, Lotte und Scrappy
  (`to_juri`/`reply_juri`, `to_scrappy`/`reply_scrappy`).
- **E: Plaudern** – eine Zeile passend zur Bekanntschaft (`chat.<stufe>.n`);
  sie bleiben dann etwas länger.

### Bekanntschaft

Vier Stufen: fremd (0), bekannt (ab 3 Punkten), vertraut (ab 8), befreundet
(ab 15). Punkte gibt es

- für ein Gespräch (1, einmal pro Besuch),
- für jeden erledigten Auftrag dieser Person (3).

Beim Erreichen einer neuen Stufe sagen sie es auf ihre Art („…Benno. Einfach
Benno.“, `closer.<stufe>`). Es gibt keine Herzchen und keine Zahl im Spiel.

### Gespeichert

Unter `neighbors`: Punkte, Besuchszähler und die heutigen Besuche. Ein Besuch,
der beim Speichern lief, ist nach dem Laden vorbei.

### Technik

- Logik: `scripts/world/Neighbors.gd` (Personen, Stufen, Tagesplan, Speicherstand)
- Figur: `scripts/world/NeighborVisitor.gd` (im Code gebaut: Modell,
  `PlayerAnimator`, Sprechanker), `NeighborTalk.gd` (E)
- Szene: `OldYardTestController.gd`, Abschnitt „The neighbours“
  (`start_visit`, `_visit_target`, `_on_visitor_chatter`, `_on_visitor_talk`)
- Modelle: `tools/blender/props_neighbors.py` (`benno_model`, `pohl_model`,
  `lotte_model`)
- Besucher laufen geplante Wege ohne Kollision: Der Südrand des Hofs hat eine
  durchgehende Randbarriere, das Tor ist dort nur Kulisse.
- Tests: `tests/integration/test_neighbors.gd`
- Screenshots: `capture_screens.gd -- --only=neighbors` (68a–68f)

## Etappe 2: Geschichten in Kapiteln

Jeder Nachbar erzählt eine Geschichte in drei Kapiteln. Ein Kapitel ist ein
Besuch mit Gespräch und einer Bitte; die Bitte ist ein gewöhnlicher Auftrag
**ohne Frist**, geliefert wird wie immer an der Theke.

### Ablauf

1. Sobald du jemanden **kennst** (Stufe 1), hat er beim nächsten Besuch etwas
   auf dem Herzen: statt der Begrüßung kommt ein Hinweis („Hast du mal 'ne
   Minute?“, `story.<id>.<n>.hint`), und er bleibt länger.
2. **E** – er erzählt das Kapitel (`ask`), der Auftrag ist sofort angenommen
   (auch über die übliche Auftragsgrenze hinaus). Meldung: „Benno bittet: …“.
3. Ist der Auftrag erfüllt, bedankt er sich beim nächsten Besuch (`thanks`) –
   oder gleich, wenn er gerade auf dem Hof ist.
4. Das nächste Kapitel ist frühestens am Folgetag dran. Wer ein Kapitel zu
   erzählen oder sich zu bedanken hat, kommt meist (75 %) an diesem Tag.

Aufträge der Geschichten tauchen nie von selbst am Hinweisbrett auf
(Freischaltung über eine Flagge, die nie gesetzt wird).

### Die drei Geschichten

| Nachbar | Kapitel 1 | Kapitel 2 | Kapitel 3 | Danach |
|---|---|---|---|---|
| **Bennos alte Werkstatt** | Licht: 3 Drahtrollen | Dachträger: 1 Stahlträger | Prüfbank: 2 Elektronikteile | Reparaturkiste am Tor |
| **Frau Pohls Kupferdach** | Regenrinne: 3 Kupferrohre | Das alte Dach kommt als Lieferung (4 Kupferrohre, 2 Drahtrollen); Bitte: 1 Kupferballen | Neues Aludach: 2 Alufelgen | Kuchen für alle, samstags Kellerfunde |
| **Lotte sammelt für den Dorfflohmarkt** | Dosentelefone: 5 leere Dosen | Radio für den Stand: 1 kaputtes Radio | Das Schmuckstück: 1 Messingfigur | Lotte verkauft mittwochs mit |

Jedes Ende setzt die Story-Flagge `neighbor_story_<id>`, meldet es im Toast und
Scrappy macht beim Dank ein Foto fürs Album (`story_krull`, `story_pohl`,
`story_lotte`; das Album hat damit 15 Momente, die Pinnwand zeigt weiter
höchstens 12).

### Was sich danach ändert

- **Bennos Reparaturkiste** steht im Torbereich (immer freigehalten). E legt
  alle kaputten Geräte aus dem Tragekorb hinein; Benno holt sie abends und zahlt
  am nächsten Morgen das **Doppelte des Schrottpreises** (Kassenbuch: „Bennos
  Reparaturen“). Wartende Geräte werden gespeichert.
- **Frau Pohls Kellerfunde:** jeden Samstagmorgen eine Lieferung auf die
  Palette (Messingfigur, kaputtes Radio, Kupferrohr).
- **Lotte auf dem Flohmarkt:** mittwochs bringen Altgeräte und Sammlerstücke
  +75 % statt +50 %, die Preistafel sagt „Flohmarkt mit Lotte“, und Lotte kommt
  an Flohmarkttagen sicher vorbei.

### Gespeichert

Unter `neighbors.stories`: Kapitel, ob erzählt, ab welchem Tag das nächste
dran ist, ausstehender Dank; unter `neighbors.repairs` die Geräte in Bennos
Kiste. Der offene Auftrag liegt wie jeder Auftrag unter `orders`; fehlt er nach
dem Laden, wird er wiederhergestellt.

### Technik

- Logik: `scripts/world/NeighborStories.gd` (Kapitel, Zustand, Speicherstand),
  in `Neighbors.stories`
- Szene: `OldYardTestController.gd`, Abschnitt „The neighbours' stories“
  (`_story_tell`, `_story_thanks`, `_story_order_done`, `_story_mornings`,
  `_sync_repair_box`)
- Aufträge: `data/orders/yard_orders.tres` (`story_<id>_<n>`),
  `YardOrders.add_story_order`
- Reparaturkiste: `scripts/world/RepairBox.gd`, Modell `repair_box`
  (`tools/blender/props_neighbors.py`)
- Tests: `tests/integration/test_neighbor_stories.gd`
- Screenshots: `capture_screens.gd -- --only=stories` (69a–69e)

## Etappe 3: Vertrautheit wirkt

Was die Bekanntschaft bringt, merkt man an Taten, nicht an einer Anzeige.

| Wirkung | Ab Stufe | Details |
|---|---|---|
| Trinkgeld auf ihre Aufträge | vertraut (2) | +10 %, befreundet +20 % (Kassenbuch „Trinkgeld von Nachbarn“) |
| Etwas extra in ihren Lieferungen | vertraut (2) | ein Kupferrohr oder eine Drahtrolle; befreundet: Kupferdraht, Elektronik oder eine Messingfigur. Lieferungen aus Geschichten bleiben, wie sie sind. |
| Frau Pohl verkauft Kellerfunde günstiger | vertraut (2) | Ankaufpreis × 0,85, befreundet × 0,75 (`ScrapIntake.price_factor`) |
| Lotte bringt Scrappy Geschenke | vertraut (2) | beim zweiten Plaudern mit Scrappy, höchstens einmal am Tag: Messingmännchen, bemalte Dose oder Drahtblume fürs Regal (`ScrappyLife.add_gift`) |
| Sie reden über den Hof | bekannt (1) | Rekordtag, Walts Maschine, Gewitter, Flohmarkt, neue Maschine: statt der Begrüßung (`neighbor.<id>.news.<ereignis>`), jede Neuigkeit einmal pro Person, höchstens 3 Tage alt. Kapitel und Dank gehen vor. |
| Notizen erinnern an offene Bitten | – | „Benno wartet auf: Licht für Bennos Werkstatt“ auf dem Notizzettel |

Gespeichert unter `neighbors`: `news` (Ereignis → Tag), `told_news`, `gift_day`.

- Tests: `tests/integration/test_neighbor_familiarity.gd`
- Szene: `OldYardTestController.gd`, Abschnitt „Familiarity at work“
  (`_neighbor_extra`, `_lotte_gift`, `get_story_notes`)

## Neuer Figurenstil (Phase 6, T6)

Benno, Frau Pohl und Lotte sind neu gezeichnet, im Stil der Spielfigur und der
Angestellten (`tools/blender/props_people.py`). Sie haben jetzt runde Glieder,
Gesichter mit Augen und Brauen und genähte Kleidung. Gleich geblieben sind die
Gelenkgruppen (Beine, Rumpf mit Kopf, Arme, Korb mit Füllung) und die Größen.
Deshalb bewegt `PlayerAnimator` sie ohne Änderung, und alte Spielstände merken
nichts davon.

- Modelle: `tools/blender/props_neighbors.py` → `assets/models/{benno,pohl,lotte}_model.glb`
