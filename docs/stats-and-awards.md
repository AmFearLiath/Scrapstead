# Statistikbuch und Auszeichnungen (Phase 5, Etappe 2)

Walt hat ein dickes Kassenbuch hinterlassen. Ab jetzt führt der Hof darin
Buch: was verdient, verkauft, gepresst und gefunden wurde, die besten Tage und
die Auszeichnungen. Der Knopf „Buch“ im HUD öffnet es.

## Die Statistik

Das Buch liest die meisten Zahlen aus den Systemen, die sie ohnehin führen
(Betriebsstufen, Region, Gleis, Vitrine, Album, Nachbarn, Personal). Neu
gezählt wird nur, was bisher keiner zählt:

| Neu gezählt | Wo |
|---|---|
| Ausgaben insgesamt | jede Abbuchung der Kasse |
| verkaufte Teile insgesamt | wie im Tagesbericht |
| Ballen je Material (Stahl, Kupfer, Holz, Alu, Auto) | jede fertige Presse |
| Spielzeit | läuft, solange das Spiel nicht pausiert ist |
| beste Tage: Gewinn, Umsatz, verkaufte Teile, Ballen | Tagesabschluss um 22 Uhr |
| größte einzelne Einnahme | jede Gutschrift |

**Alte Spielstände:** Was die Betriebsstufen schon zählen (Verdienst, Ballen,
Aufträge, Ankäufe, Fundstellen, Zerlegungen), ist sofort da. Neue Zähler
beginnen bei 0, der beste Tag wird aus dem Tagesbericht übernommen.

## Seiten des Buchs

1. **Betrieb:** Spieltage, Spielzeit, Verdienst, Ausgaben, Gewinn, Stufe.
2. **Recycling:** verkaufte Teile, Ballen gesamt und je Material, Zerlegungen,
   Fundstellen, Ankäufe.
3. **Region:** Fahrten, bekannte Orte, fertige Projekte, Güterwagen, verladene
   Ballen, Aufträge.
4. **Rekorde:** beste Tage und größte Einnahme, jeweils mit Spieltag.
5. **Auszeichnungen:** alle Auszeichnungen; erreichte mit Spieltag, offene
   grau mit ihrer Bedingung.

Mit ‹ › oder A/D blättern, mit E, Esc oder „Schließen“ zu.

## Auszeichnungen

| Auszeichnung | Bedingung |
|---|---|
| Erster Handel | 1 Teil verkauft |
| Die erste Tausend | 1 000 Cr verdient |
| Fünfzigtausend | 50 000 Cr verdient |
| Ballenmeister | 100 Ballen gepresst |
| Ballengebirge | 1 000 Ballen gepresst |
| Kupferkopf | 50 Kupferballen |
| Schraubendreher | 50 Geräte zerlegt |
| Schatzsucher | 100 Fundstellen durchsucht |
| Verlässlicher Partner | 25 Aufträge erledigt |
| Hoflieferant | 100 Aufträge erledigt |
| Glückstag | ein Tag mit 2 000 Cr Gewinn |
| Volle Mannschaft | vier Leute angestellt |
| Walts Erbe | Walts Maschine läuft |
| Erinnerungen | 15 Fotos im Album |
| Gute Nachbarschaft | alle Geschichten der Nachbarn erzählt |
| Unterwegs im Tal | 10 Bergungsfahrten |
| Gemeinschaftssinn | alle vier Gemeinschaftsprojekte fertig |
| Bahnkunde | 10 Güterwagen abgefertigt |
| Sammler | eine Sammlung in der Vitrine voll |
| Kurator | alle Sammlungen voll |
| Scrappys Reich | Scrappys Ecke fertig ausgebaut |
| Hundert Tage | Tag 100 erreicht |

Erreicht man eine, gibt es eine Meldung mit Klang, Scrappy kommentiert
manchmal. Auszeichnungen bringen kein Geld: Sie sind Erinnerung und Ziel.
Geprüft wird alle paar Sekunden und beim Tagesabschluss.

## Technik

- `scripts/world/YardStats.gd` (RefCounted): neue Zähler, Rekorde,
  Auszeichnungen (Definitionen als Konstante), Speichern.
- `scripts/ui/StatsBookPanel.gd`: das Buch, im Code gebaut wie das Album.
- Der Hof liefert mit `get_stats()` eine Momentaufnahme aller Zahlen; die
  Auszeichnungen und später die Meisterwertung (Etappe 3) prüfen dagegen.
- Speicherschlüssel im Hof-Snapshot: `stats`.
