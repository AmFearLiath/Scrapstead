# Tagesrhythmus (Phase 2)

Der Hof hat eine Uhr. Sie gibt dem Spiel Tage, Licht und einen Abschluss am
Abend, ohne Druck zu machen: Nachts hält nichts an, und niemand geht nach Hause.

Phase 2 entsteht in drei Etappen:
1. Tag und Nacht mit Tagesbericht (dieses Dokument).
2. Tagespreise und Wochenereignisse.
3. Scrappys Fotoalbum.

## Etappe 1: Tag und Nacht, Tagesbericht

### Uhr (`YardClock`)

- **Tag:** 6:00 bis 22:00 dauert 18 Minuten Echtzeit (`DAY_SECONDS`).
- **Nacht:** 22:00 bis 6:00 ist auf 2 Minuten verkürzt (`NIGHT_SECONDS`).
- **Start:** Ein neues Spiel beginnt an Tag 1, einem Montag, um 8:00.
- **Anzeige im HUD:** neben den Credits, z. B. „Mi · Tag 4 · 14:30“. Nachts
  ist die Schrift kühler.
- **Signale:** `clock_event` meldet `evening` um 22:00 und `morning` um 6:00.
  Mit `morning` zählt der Tag weiter. `advance()` rechnet in kleinen Schritten,
  damit auch große Sprünge keine Grenze überspringen.
- **Gespeichert** unter `clock`: Tag und Minute.

### Licht (`DayLighting`)

| Zeit       | Sonne                        | Himmel und Umgebungslicht |
|------------|------------------------------|---------------------------|
| 5–7 Uhr    | geht auf, warm und flach von Osten | wird hell          |
| 7–19 Uhr   | normales Tageslicht, wandert über den Hof | wie bisher   |
| 19–22:30 Uhr | warm, flach von Westen     | dämmert                   |
| Nacht      | blaues Mondlicht             | dunkelblauer Himmel, kühles Umgebungslicht, Belichtung etwas niedriger |

Die Tageswerte stehen als Konstanten im Skript. Die Environment-Ressource wird
nämlich geteilt und live verändert, deshalb wird nichts aus ihr zurückgelesen.

**Lampen:** Alle Punkt- und Spotlichter im Hof (Hofstrahler, Ladestation,
neu gebaute Lampen) leuchten tagsüber mit 30 % und nachts voll. Neue Lampen
werden einmal pro Sekunde gefunden. Scrappys Stirnlampe regelt sich selbst
(`ScrappyAnimator.night`): Nachts ist sie heller, im Schlaf aus.

### Tagesbericht (`DayLedger`)

**Was gezählt wird:**
- Einnahmen und Ausgaben über das Signal `balance_changed` des Wallets, nach
  Buchungsgrund (`ui.ledger.*`).
- Verkaufte Teile: Tresen, Mitarbeiter, Sammelmulde und Laderampe.
- Gepresste Ballen: Ballenpresse und Autopresse.

**Um 22:00:**
- Rechts unter dem Tragekorb erscheint eine Papierkarte mit Einnahmen,
  Ausgaben, dem übrigen Geld, verkauften Teilen, Ballen, der größten
  Einnahmequelle und einem Hinweis bei einem Rekordtag.
- Darunter steht ein Satz von Scrappy, je nach Tag: Rekord, gut, mau oder
  ruhig.
- Bei einem Rekord tanzt er.

Die Karte blockiert nichts. Sie verschwindet nach 45 s von selbst oder mit
„Weglegen“.

**Rekord:** Ein Rekordtag ist ein Tag mit mehr Gewinn als jeder Tag davor. Der
erste Tag zählt noch nicht als Rekord.

**Gespeichert** unter `day`: der laufende Tag, der Rekord und der letzte
Bericht.

### Scrappy

- **Schlafen:** Nachts schläft er an seiner Ladestation, sobald er Zeit für
  sich hat, also wenn du stillstehst oder er im Modus Freizeit ist. Dabei
  erscheint „z Z z“, er sagt „Gute Nacht“, und manchmal träumt er von Walt.
  Im Arbeitsmodus arbeitet er weiter.
- **Ohne Ladestation** schläft er nicht.
- **Morgens** um 6:00 erscheint die Meldung „Guten Morgen! Tag n, Wochentag“,
  und Scrappy begrüßt dich.

### Nicht umgesetzt

Die Jacken der Mitarbeiter am Abend aus dem Vorschlag fehlen noch. Dafür
müssten die Figurenmodelle erweitert werden, das ist für eine spätere
Kunst-Runde notiert.

### Dateien und Tests

- Logik: `scripts/world/YardClock.gd`, `scripts/world/DayLedger.gd`
- Licht: `scripts/world/DayLighting.gd`
- Anzeige: `scripts/ui/EconomyHud.gd` (`set_clock`, `show_day_report`)
- Szene: `OldYardTestController.gd`, Abschnitt „The yard's day“
- Tests: `tests/integration/test_day_rhythm.gd`
- Screenshots: `capture_screens.gd -- --only=day` (65a–65e)

## Etappe 2: Tagespreise und Wochenereignisse

### Tagespreise

Jeden Morgen bekommt jede Warengruppe einen neuen Kurs zwischen 80 und 130 %.
Es gibt fünf Gruppen: Stahl, Kupfer, Alu, Elektronik und Sammlerstücke. Der
Kurs wandert jeden Tag ein Stück weiter (höchstens ±9 %) und zieht leicht
zurück zu 100 %. Große Sprünge gibt es also nicht.

- **Welche Ware zu welcher Gruppe gehört**, steht in `ItemDefinition.market_group`.
- **Ohne Gruppe** (Holz, Dokumente usw.) bleibt der Katalogpreis fest.
- **`MarketPrices.price_of(definition)`** liefert den Tagespreis. Diese
  Stellen nutzen ihn:
  - die Verkaufstheke und die Sammelkiste,
  - der Mitarbeiter-Verkauf und der Frachttruck,
  - das direkte Zerlegen,
  - die Wertanzeige an Teilen und die Tragekorb-Zeile.
- **Ankaufspreise** an der Annahme bleiben fest. Das ist bewusst so, damit der
  Wareneingang planbar bleibt.
- **Preistafel:** Eine Kreidetafel neben der Verkaufstheke zeigt die Kurse von
  heute, mit Pfeil gegenüber gestern.
- **Benno:** Morgens gibt er manchmal (50 %) einen Tipp, welche Gruppe morgen
  steigt oder fällt. Der Tipp stimmt immer, denn „morgen“ wird einen Tag im
  Voraus ausgewürfelt und mit gespeichert.

### Wochenereignisse

Pro Tag gibt es höchstens ein Ereignis. Es wird morgens angekündigt und steht
in den Notizen. Tag 1 eines neuen Spiels bleibt ruhig.

| Tag | Ereignis | Was passiert |
|---|---|---|
| Mo | Sperrmüll | Ein Haufen von 7 Teilen liegt gratis am Abladeplatz. |
| Mi | Flohmarkt | Altgeräte und Sammlerstücke bringen +50 %. Das steht auch auf der Tafel. |
| Fr | Fahrender Händler | Ein lila Wagen parkt links vom Tor und hat drei Angebote aus seinem Sortiment (Figur, Kiste, Batterie, Radio, Kupfer, Elektronik). Mit E siehst du die Angebote. Gekaufte Ware liegt vor dem Wagen. |
| sonst | Gewitter (22 %) | Zwischen 10 und 17 Uhr kommt für 90 Spielminuten ein Gewitter: Regen, dunkleres Licht, Donner und Blitze. Der Wind weht 4 Teile in den Hof. Kaputt geht nichts. |

**Gespeichert** unter `market` (Kurse heute, morgen und gestern sowie Boni)
und `week`: Ereignis, Angebote, Gewitterbeginn und ob Haufen oder Wind schon
kamen. Kaputte Werte werden beim Laden begrenzt oder verworfen.

### Preiskarte im Betriebsfenster (Phase 6, T6)

Das Betriebsfenster hat eine Karte „Preise heute“. Für jede der fünf Gruppen
zeigt sie den Kurs in Prozent, einen Pfeil gegenüber gestern und eine kleine
Kurve der letzten 7 Tage. `MarketPrices` merkt sich dafür die Kurse der
letzten Tage (`history`, mit gespeichert). Den Sammlerkurs braucht man auch
für den Verkauf restaurierter Stücke ([Restaurieren](restoration.md)).

### Dateien und Tests

- Logik: `scripts/economy/MarketPrices.gd`, `scripts/world/WeekEvents.gd`
- Händler: `scripts/world/TraderStand.gd` und `scenes/events/TraderVan.tscn`.
  Das Modell entsteht mit `tools/blender/props_events.py`.
- Angebotsfenster: der generische Modus von `CatalogPanel.open_offers`
- Szene: `OldYardTestController.gd`, Abschnitte „Prices and the week“ und „The storm“
- Ton: `thunder` und `rain` (Schleife) in `tools/audio/synth_audio.py`
- Tests: `tests/integration/test_market_week.gd`
- Screenshots: `capture_screens.gd -- --only=week` (66a–66f)
