# Wochenaufgaben nach dem Hauptziel (Phase 6, T7)

**Auftrag des Nutzers (05.12.2026):** „Nach dem Hauptziel wöchentliche
Herausforderungen.“

Ist das [Hauptziel](main-goal.md) erreicht, schickt der Landkreis jede Woche
eine kleine Aufgabe. Sie gibt dem Spiel nach dem Ende einen Takt, ohne zu
drängen: Eine verpasste Woche kostet nichts.

## Ablauf

1. Am Morgen nach dem Hauptziel kommt die erste Aufgabe (Meldung und Glocke).
2. Sie läuft 7 Tage. Gezählt wird ab dem Morgen, an dem sie kam.
3. Geschafft: Der Landkreis zahlt sofort, Scrappy freut sich. Die Woche
   läuft trotzdem zu Ende.
4. Am Morgen nach dem letzten Tag kommt die nächste Aufgabe, nie zweimal
   dieselbe hintereinander. War die alte nicht geschafft, gibt es nur einen
   freundlichen Hinweis.
5. Mit jeder geschafften Woche wird die nächste etwas größer (bis zur
   Obergrenze) und bringt 300 Cr mehr (bis zur siebten Woche).

## Die Aufgaben

Balance T8: Zwischen Stufe 4 und 5 verdient ein Hof grob 20 000 Cr, presst
etwa 100 Ballen und erledigt 6–8 Aufträge pro Woche (geschätzt aus den Zielen
der Stufen, nicht angespielt). Die erste Aufgabe verlangt weniger, die
Obergrenze eine volle Woche.

| Aufgabe | Zählt (Statistikbuch) | Ziel am Anfang | + je geschaffte Woche | Obergrenze | Lohn am Anfang | Nur wenn |
|---|---|---|---|---|---|---|
| Ballen pressen | gepresste Ballen | 60 | 10 | 120 | 2 500 Cr | – |
| Cr verdienen | insgesamt verdient | 12 000 | 1 500 | 21 000 | 3 000 Cr | – |
| Aufträge erledigen | erledigte Aufträge | 6 | 1 | 10 | 2 500 Cr | – |
| An der Waage ankaufen | Ankäufe | 15 | 3 | 30 | 2 000 Cr | – |
| Teile zerlegen | zerlegte Teile | 30 | 5 | 60 | 2 000 Cr | – |
| Etwas durchsuchen | Durchsuchungen | 20 | 4 | 40 | 1 800 Cr | – |
| Bergungsfahrten | Fahrten | 4 | 1 | 7 | 2 000 Cr | Pritschenwagen |
| Ballen auf den Güterwagen | Ballen per Bahn | 30 | 5 | 55 | 2 500 Cr | Gleisanschluss |
| Zur Kiesgrube fahren | Besuche in der Kiesgrube | 2 | 1 | 3 | 1 800 Cr | Kiesgrube bekannt |

## Hinweise im Spiel

- **Notizen:** „Wochenaufgabe, noch 5 Tage: 60 Ballen pressen (12/60, bringt
  2 500 Cr)“; geschafft: „✓ Wochenaufgabe geschafft. Die nächste kommt in
  3 Tag(en).“
- **Statistikbuch:** „Wochenaufgaben erledigt“ (Seite Tal).
- **Auszeichnung** „Verlässlicher Betrieb“ für 4 geschaffte Wochen.
- Buchung „Wochenaufgabe“ im Tagesbericht.

## Technik

- `scripts/world/WeeklyChallenges.gd` (RefCounted): Aufgaben, Ziel und Lohn
  nach Stufe, Start mit Ausgangswert aus der Statistik, Prüfen, Spielstand-Block
  `weekly`.
- Controller-Abschnitt „Weekly tasks after the main goal“: Morgen
  (`_weekly_morning`), Prüfen zusammen mit den Auszeichnungen und nach Arbeit
  in der Kiesgrube (`_check_weekly`), Notizen.
- Scrappy: Regel `weekly_done` in `data/story/scrappy_lines.tres`.
- Entwicklerwerkzeuge: „Wochenaufgabe starten“, „Wochenaufgabe erfüllen“.
- Tests: `tests/integration/test_quarry.gd` (`test_weekly_tasks`,
  `test_weekly_in_the_yard`).

## Offen

- Ziele und Lohn sind aus den Stufenzielen geschätzt; ein Durchlauf bis nach dem Hauptziel steht aus.
