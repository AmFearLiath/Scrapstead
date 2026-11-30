# Scrappy S3: Gedächtnis und Erinnerungen

Dritte Phase des Scrappy-Konzepts ([scrappy-companion](scrappy-companion.md),
Abschnitte 8, 12, 13, 28). S1: [Körper und Module](scrappy-modules.md), S2:
[Eigenleben](scrappy-life.md).

Kein Sprachmodell: Ereignisse, Regeln, Zähler und vorbereitete Sätze.

## Gedächtnis

Das Spiel meldet bedeutsame Ereignisse. Scrappy merkt sich, wann etwas zuerst
und zuletzt passiert ist und wie oft. Seine Zeit ist die Spielzeit, in der er wach
ist.

| Ebene | Beispiele | Lebensdauer |
|---|---|---|
| kurz | ein Verkauf, ein voller Korb, ein „geht nicht“ | verfällt nach 15 Minuten ohne Wiederholung, höchstens 20 Einträge |
| lang | erster Verkauf, erster Ballen, erstes Band, Juri/Hanna/Ole eingestellt, Betriebsstufen, Autowracks | bleibt, höchstens 60 (die unwichtigsten fallen zuerst) |
| persönlich | Kronkorken, umgefallener Turm, neue Teile, Umbauten | bleibt |
| Kern | Aufwachen, Erinnerungen an Walt | geschützt, wird nie vergessen |

Was oft passiert (ab dreimal), wird vom kurzen zum langen Gedächtnis: eine
Gewohnheit, aus der ein Running Gag werden kann.

## Erinnerungen an Walt

Sechs Orte lösen beim ersten Vorbeikommen (Scrappy und der Spieler in der Nähe)
eine Erinnerung aus: Werkbank, Tor, Container, Schubkarre, Nagelhaufen, Tresen.
Werkbank, Nagelhaufen und Tresen hängen an ihren Objekten, die Erinnerung zieht
also mit um, wenn sie im Baumodus verschoben werden. Jede Erinnerung kommt ins
Kerngedächtnis und hat eine Fortsetzung, die er später erzählt.

## Kontaktaufnahme mit Anlass

Scrappy spricht den Spieler an, weil er etwas erzählen möchte, nicht weil ein
Zeitgeber abgelaufen ist:

- **Themen** (`data/scrappy/scrappy_topics.tres`): Fortsetzungen der
  Walt-Geschichten, Rückbezüge („Weißt du noch, unser erster Verkauf?“, erst nach
  15–25 Minuten), Running Gags mit echter Zählung („Korb voll. Zum 7. Mal.“,
  „Mein Turm ist jetzt 3-mal umgefallen“), eine Idee für sein Projekt und ein
  stiller Moment ohne Pointe. Ein Thema ist reif, wenn seine Erinnerung alt genug
  ist und oft genug passiert ist.
- **Zeitpunkt:** nur wenn der Spieler steht und höchstens 5 m entfernt ist,
  nicht während er redet, und mit Abstand zum letzten Versuch (Eigeninitiative:
  wenig 5 min, normal 2,5 min, viel 80 s, aus = nie).
- **Zeichen:** ein „!“ über ihm und ein Zirpen. **E bei Scrappy = Zuhören.**
- **Ignorieren** ist erlaubt: Nach 45 Sekunden verfällt der Moment, das Thema
  kommt später wieder, und Scrappy wartet beim nächsten Mal länger (bis zum
  Dreifachen). Kein Nachteil, kein Beziehungswert. Zuhören macht ihn wieder
  etwas mutiger.
- Die **Eigeninitiative** regelt jetzt auch seine Sprüche im Leerlauf (aus = keine).

## Was er weiß (R bei Scrappy)

„Ansehen“ zeigt unter „Woran Scrappy sich erinnert“ seine Kern-, Lang- und
persönlichen Erinnerungen, mit Zählern („Kronkorken gefunden: 9“, „Dein Korb
war 7-mal voll“). Es gibt keinen Freundschaftsbalken; die Bindung zeigt sich in
dem, was er erzählt.

## Technik

- `ScrappyMemory` (Knoten `Memory` an Scrappy): Einträge, Ebenen, Verfallen und
  Begrenzen, Themen (`next_topic`, `mark_told`, `mark_ignored`, `topic_lines`),
  Tagebuch (`get_journal`). Spielstand im Block `scrappy` unter `memory`.
- `ScrappyTopics` (Daten) mit den Themen.
- `StoryDirector`: meldet Ereignisse (`remember`), Kontaktaufnahme
  (`_update_contact`, `start_contact`, `listen`), Walt-Orte über `anchor_provider`;
  Sätze mit Zahlen (`{count}`) in der Warteschlange.
- `ScrappyInteraction`: E = Zuhören, wenn ein Thema wartet; R = Tagebuch.
- Tests: `tests/integration/test_scrappy_memory.gd`.
