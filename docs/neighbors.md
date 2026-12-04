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
