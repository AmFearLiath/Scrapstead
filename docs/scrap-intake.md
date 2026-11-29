# Annahmestelle mit Waage (Schrottankauf)

**Stand:** 29.11.2026 · Block „Der Betrieb wächst“, Schritt B2 ·
Freischaltung: Betriebsstufe 1 ([business-levels](business-levels.md))

## Idee

Bisher kommt Schrott umsonst: Nachbarn laden ab, Fundstellen füllen sich nach.
Mit der Annahmestelle wird **Beschaffung zur Geschäftsentscheidung**. Händler
und Nachbarn bieten Ladungen zum Kauf an. Der Spieler sieht, was drin ist, was
es direkt und gepresst wert wäre und was der Anbieter dafür will. Dann kauft
er, handelt oder lehnt ab.

Je weiter die Kette ausgebaut ist, desto mehr lohnt sich der Ankauf: Ein
Angebot zu 90 % des Direktwerts ist ohne Presse ein Verlustgeschäft, mit Presse
ein Gewinn.

## Ablauf

1. **Bauen:** Die Annahmestelle (Waage mit Pult) steht ab Stufe 1 im Baukatalog
   (Maschinen, 120 Cr). Ab Stufe 3 ist eine zweite erlaubt; jede hat ihre
   eigenen Anbieter und ihren eigenen Takt.
2. **Angebot:** Etwa alle 100 Sekunden Spielzeit (Stufe 2: 80 s, Stufe 3: 60 s)
   kommt ein Anbieter, wenn gerade keiner wartet. Auf der Waage liegt dann seine Ladung, darüber hängt ein
   Schild „Angebot“. Ein Anbieter wartet 4 Minuten und zieht dann wieder ab.
3. **Ansehen:** Die Interaktion an der Waage öffnet das Angebot:
   - wer anbietet, mit einer kurzen Notiz;
   - was es ist (Teile mit Anzahl);
   - Wert beim Direktverkauf und ungefähr gepresst;
   - der verlangte Preis.
4. **Entscheiden:**
   - **Ankaufen:** Der Preis wird abgebucht, die Ware landet auf der
     Abladepalette. Juri, Hanna und die Kette übernehmen sie wie jede Lieferung.
     Auf der Palette muss genug Platz sein.
   - **Handeln:** Einmal pro Angebot. Klappt es, sinkt der Preis um 15 %;
     sonst bleibt er. Gierige Anbieter lassen eher mit sich reden.
   - **Ablehnen:** Der Anbieter zieht ab. Der nächste kommt wie gewohnt.

## Anbieter (erste Fassung)

| Anbieter | Ware | Teile | Preis (vom Direktwert) |
|---|---|---|---|
| Benno von der Werkstatt | Mischschrott, Holz | 4–6 | 60–95 % |
| Frau Pohl | Kupfer, Kabel | 3–5 | 70–105 % |
| Lotte | Dosen, Schrauben | 5–6 | 55–85 % |
| Fernfahrer Bodo | Geräte, Träger, Kisten | 3–5 | 75–110 % |
| Ewald | Kabel, Draht, Elektronik | 4–6 | 80–115 % |
| Hausmeister Brandt (ab Stufe 2) | Kellerschrott, Geräte | 4–6 | 65–95 % |
| Abrissfirma Kessler (ab Stufe 3) | Stahlträger, Rohre, Holz | 5–6 | 70–100 % |

Kein Anbieter bringt mehr als 6 Teile: so viele Plätze hat die Abladepalette.

Die Zahlen stehen in `data/intake/intake_offers.tres`. Der
[Wirtschaftsbericht](balance-report.md) zeigt, was gepresste Ware bringt
(+38–47 %).

## Technik

- `ScrapIntake` (Wurzel der Bauteil-Szene `scenes/machines/ScrapIntake.tscn`)
  erzeugt die Angebote, prüft Platz und Geld und übergibt gekaufte Ware an
  `ScrapDeliveries.deliver_items()`.
- `IntakeTable` (Daten) mit Takt (`level_intervals` je Stufe), Wartezeit,
  Handelsregeln und Anbietern (`level` = ab welcher Stufe). Die Stufe liefert
  die Szene über `ScrapIntake.level_provider`.
- Zustand (Angebot, Takt, Zähler) über die Bauteil-Schnittstelle
  `get_placed_state`/`apply_placed_state`. Er bleibt also auch erhalten, wenn
  die Waage ins Lager wandert. Die Spielstandversion bleibt 7.
- Oberfläche: `ui/hud/IntakePanel.tscn`.
- Freischaltung: `requires_flag = "business_level_1"` im Bauteil.
