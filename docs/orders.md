# Aufträge der Nachbarn

**Status:** umgesetzt (27.11.2026, Agentenaufgaben F1–F3), geprüft und in
`main` übernommen am 28.11.2026.
**Bezug:** [Quest-, Missions- und Ereignissystem](quest-mission-event-system.md)
Abschnitte 3.3, 6–8, [Verarbeitungskette](processing-chain.md),
[Anlieferungen](deliveries.md).

## Spielablauf

- An der **Notiztafel am Eingang** hängen bis zu 3 Angebote der Nachbarn
  (Frau Pohl, Krull, Lotte, „Anonym“). Alle 45 Spielsekunden kann ein neues
  Angebot erscheinen.
- Der Spieler nimmt bis zu 3 Aufträge gleichzeitig an. Manche haben eine Frist
  in Spielminuten; verfällt ein Auftrag, verschwindet er mit einem freundlichen
  Hinweis, ohne Strafe.
- Abgabe am **Verkaufstresen**: Passende Teile im Korb gehen zuerst in
  angenommene Aufträge (auch Teillieferungen), der Rest wird normal verkauft.
  Das Verkaufsfenster zeigt beides getrennt.
- Ein erfüllter Auftrag zahlt seine Belohnung aus; wiederholbare Aufträge
  kommen nach einer Abkühlzeit wieder.
- Juri bevorzugt Teile, die ein angenommener Auftrag braucht, und hält sie für
  die Abgabe zurück.

## Inhalte (Stand 10 Aufträge)

| Auftrag | Freischaltung | Frist |
|---|---|---|
| Holzreste für Frau Pohl | – | – |
| Schrauben für Lotte | – | – |
| Dosen für Krull | – | 10 min |
| Kupferrohr für Frau Pohl | – | – |
| Elektronikteile für „Anonym“ | Eingang hergerichtet | 15 min |
| Stahlballen für Krull | Presse steht | 12 min |
| Holzbündel für Frau Pohl | Presse steht | – |
| Kupferballen für Lotte | Presse steht | 15 min |
| Gemischte Ballen für „Anonym“ | Presse steht | 18 min |
| Werkstatt-Mischung für Krull | Sortiermaschine steht | 20 min |

Die Belohnungen (14–70 Cr) liegen 10–40 % über dem **besten** Verkaufsweg
derselben Ware, gepresst eingeschlossen. Ein Auftrag lohnt sich also immer,
auch wenn eine Presse steht (Balance-Durchgang 29.11.,
[Wirtschaftsbericht](balance-report.md)).

## Technik

- Daten: `scripts/data/OrderDefinition.gd` (Ziele `{item, count}`,
  Belohnung, Frist, Wiederholbarkeit, Abkühlzeit, Freischaltung mit
  `flag:`/`owns:`/`placed:`), `OrderTable.gd`, `data/orders/yard_orders.tres`.
- Logik: `scripts/world/YardOrders.gd` (szenenlokal, nur Spielzeit),
  Abgabe in `SellStation.gd`, Tafel `InspectTestObject.gd` mit
  `scripts/ui/OrderBoardPanel.gd` / `ui/hud/OrderBoardPanel.tscn`.
- Spielstand: optionaler Block `orders` (angeboten, aktiv mit Teilfortschritt
  und Restzeit, erledigt, Abkühlzeiten), Prüfung in `SaveService`; ältere
  Spielstände laden ohne ihn.
- Interaktion: Fixtures und Begleiter haben eine niedrigere
  Auswahlpriorität (`Interactable.get_selection_priority()`), damit lose Teile
  zuerst aufgehoben werden.

## Tests

`tests/integration/test_yard_orders.gd`.
