# Stufe 4 „Imperium“, Teil 1: Verladerampe, Firmen-LKW, Mira und Großaufträge

**Stand:** 30.11.2026 · Bezug: [Betriebsstufen](business-levels.md),
[Fahrplan](status/fahrplan.md), Fahrzeugregeln in
[gameplay-interaction-logistics-production](gameplay-interaction-logistics-production.md)
Abschnitt 3.3/3.4 (keine direkte Fahrzeugsteuerung).

**Beschluss des Nutzers (30.11.):** Stufe 4 kommt in zwei Teilen. I1 umfasst
LKW, Fahrerin und Großaufträge, I2 die zweite Erweiterungsfläche. Der LKW
fährt **nur mit Fahrerin**.

## Spielablauf

1. **Stufe 4** (Gebühr 3 000 Cr) verlangt 30 000 Cr verdient, eine Autopresse,
   eine Werkstatt, Ole, 250 Ballen, 35 Aufträge und 40 angekaufte Ladungen. Sie
   heißt „Scrapstead Recycling & Logistik“ und bringt ein Portalschild mit drei
   Lampen und einem kleinen LKW.
2. **Verladerampe** (Baumenü, 600 Cr, 5 × 7 m, eine Rampe ab Stufe 4): Betonrampe
   für bis zu 12 Ballen und ein LKW-Stellplatz. Ballen kommen per Förderband
   (Eingang hinten an der Rampe), von den Mitarbeitern oder vom Spieler
   (E an der Rampe: „Ballen abladen“).
3. **Firmen-LKW** (Walts Katalog, 1 800 Cr, ab Stufe 4): Er parkt an der Rampe.
   Ohne Fahrerin bewegt er sich nicht.
4. **Mira, LKW-Fahrerin:** Sie wartet am Tor, sobald Rampe und LKW da sind.
   Einstellgebühr 120 Cr, Lohn 2 Cr pro Ballen einer Fahrt (nur aus dem Erlös
   der Fahrt).
5. **Abfahrt:** Mira geht zur Rampe, lädt die Ballen auf (Ballen für einen
   Großauftrag zuerst) und fährt los, sobald eines davon zutrifft:
   - die Abfahrtsgrenze ist erreicht (Tafel an der Rampe: 4, 8 oder 12 Ballen,
     ab Werk 8);
   - Rampe oder LKW sind voll (12);
   - die Ballen auf der Rampe schließen einen angenommenen Großauftrag ab;
   - der Spieler schickt den LKW los (E an der Rampe ohne Ballen im Korb).
6. **Fahrt:** Der LKW fährt über die freien Wege des Hofs zum Tor und auf die
   Straße. Nach etwa 2,5 Minuten Spielzeit kommt er zurück und parkt rückwärts
   ein. Mira sitzt währenddessen im Führerhaus und ist nicht sichtbar.
7. **Abrechnung bei der Rückkehr:**
   - Angenommene Großaufträge bekommen ihre Ballen zuerst. Teillieferungen
     zählen, die Belohnung kommt, wenn der Auftrag voll ist.
   - Der Rest geht zum Großhandelspreis weg: 25 % über dem Tresenpreis.
   - Miras Lohn wird abgezogen. Die Meldung zeigt Ballen, Erlös, Lohn, netto und
     erledigte Großaufträge.
8. **Mitarbeiter:** Sobald LKW und Fahrerin da sind, tragen alle Mitarbeiter
   Ballen zur Rampe statt zum Tresen. Ausnahme: Teile für Nachbarsaufträge gehen
   weiter an den Tresen. Ohne Fahrerin bleibt alles wie bisher. Ist kein LKW
   unterwegs, hilft Mira wie die anderen; Ballen hat sie dabei am liebsten.

## Großaufträge

Sechs Großaufträge aus dem Industriegebiet. Sie hängen an der Auftragstafel in
einem eigenen Abschnitt. Es gibt 2 eigene Plätze für angebotene und 2 für
angenommene Großaufträge, neben den Nachbarsaufträgen. Sie erscheinen, sobald
der LKW gekauft ist. Nur der LKW liefert sie, der Tresen nie.

| Auftrag | Kunde | Ware | Belohnung | Frist |
|---|---|---|---|---|
| Stahl für den Ofen | Stahlwerk Hartwig | 10 Stahlballen | 380 Cr | 40 min |
| Kupfer für die Hütte | Kupferhütte Lindner | 8 Kupferballen | 520 Cr | 40 min |
| Aluminium und Autopakete | Gießerei Ferro | 6 Aluminiumballen, 2 Autopakete | 500 Cr | 45 min |
| Holz für Spanplatten | Spanplattenwerk Holm | 12 Holzbündel | 340 Cr | 40 min |
| Alte Autos für neuen Stahl | Stahlwerk Hartwig | 4 Autopakete, 6 Stahlballen | 560 Cr | 50 min |
| Von allem etwas | Industriepark Nord | je 4 Stahl, Kupfer, Holz | 520 Cr | 45 min |

Jede Belohnung liegt über dem Großhandelserlös derselben Ballen (Datentest).
Wiederholbar nach 8 Minuten Abkühlzeit.

## Mehr Maschinen auf Stufe 4

Presse 6, Sortiermaschine 3, Kabelschäler 3, Ballenpalette 8, Wrackstellplatz 3,
Verladerampe 1 (siehe Tabelle in [business-levels](business-levels.md)).

## Technik

- `scripts/world/LoadingDock.gd` erbt von `BalePallet`. Dazu kommen der LKW
  (Zustand `none/home/loading/away`, Ladung, Restzeit, Abfahrtsgrenze, Anzahl
  Fahrten) und die Abrechnung. Der LKW ist ein `top_level`-Kind der Rampe, die
  Route entsteht aus `YardNavigation.find_path` (Ausfahrt → Tor) plus Straße.
- `scripts/world/DockControls.gd`: Rampe (abladen oder losschicken) und
  Abfahrtstafel.
- `YardWorker`: Fokus `freight`, Aufgaben `TO_DOCK`, `LOADING`, `DRIVING`. Mira
  fährt nur mit freien Händen los und kehrt nach dem Laden eines Spielstands
  selbst ins Führerhaus zurück.
- `EmployeeProfile.requires_owned` (Mira: `company_truck`).
- `OrderDefinition.freight`; in `YardOrders` gibt es `FREIGHT_SLOTS`,
  `freight_need`, `freight_completable` und `deliver_freight`. Tresen und
  Mitarbeiterverkauf (`needs_item`, `deliver_items`, `preview_delivery`)
  überspringen Großaufträge.
- Controller: `_setup_loading_dock`; die Rampe kommt in `_chain_machines`, wenn
  ein LKW da und eine Fahrerin eingestellt ist. `worker4` speichert unter dem
  Spielstand-Schlüssel `employee4`. Der Rampenzustand mit LKW liegt im
  `placed`-Block. Die Version bleibt 7.
- `YardNavigation.is_ready()` prüft jetzt auch das Raster selbst. Vorher lieferte
  es direkt nach dem Laden `true`, obwohl das Raster noch leer war.
- Modelle: `tools/blender/props_freight.py` (LKW, Rampe, Schild Stufe 4), Mira in `tools/blender/props_people.py`.
- Tests: `tests/integration/test_freight_truck.gd`. Screenshots:
  `capture_screens.gd -- --only=freight`.

## Offen

- **I2: zweite Erweiterungsfläche.**
- Der LKW folgt den Wegen der Mitarbeiter. Auf engen Wegen schneidet er Ecken
  von Gebäuden, und unter dem Torschild ist er knapp. Eine eigene Fahrspur wäre
  ein späterer Schritt.
- Im Spiel selbst noch nicht durchgespielt. Die Balance (Preise, Fahrtzeit,
  Großauftragsbelohnungen) muss der nächste Spieltest zeigen.
