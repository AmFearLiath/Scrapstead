# Walts Raritätenkabinett (Phase 5, Etappe 1)

**Beschluss des Nutzers (05.12.2026):** Phase 5 kommt in drei Etappen:
Raritätenkabinett, Statistikbuch mit Auszeichnungen, Hauptziel mit
Meisterwertung. Dieses Dokument beschreibt Etappe 1.

An der Vorderwand von Walts Schuppen, zwischen Tür und Werkbank, steht eine
alte Vitrine mit vier Regalböden. Jeder Boden gehört zu einer Sammlung mit drei
Fundstücken. Seltene Fundstücke tauchen überall im Spiel auf, im Hof genauso
wie in der Region. Man kann sie verkaufen, Scrappy schenken oder in die Vitrine
stellen.

## Die Sammlungen

| Sammlung | Fundstück | Woher |
|---|---|---|
| **Walts Werkzeug** | Walts Taschenuhr | Scrappy buddelt sie aus (Schaufelarm) |
| | Walts Rechenschieber | Fundstellen im Hof |
| | Gravierter Schraubenschlüssel | Autowracks (Teile abbauen) |
| **Altes Spielzeug** | Blechroboter | Händler (Wochenereignis) |
| | Brummkreisel | Fundstellen im Hof |
| | Blechlaster | Bergungsfahrt in die Stadt |
| **Bahnfunde** | Schaffnerlaterne | Güterwagen (Gleisanschluss) |
| | Fahrkartenzange | Güterwagen (Gleisanschluss) |
| | Bahnhofsschild aus Emaille | Bergungsfahrt zum Güterbahnhof |
| **Talgeschichte** | Kuhglocke | Bergungsfahrt zum Brinkmann-Hof |
| | Grubenlampe | Bergungsfahrt zur Industriehalle |
| | Seifenkisten-Pokal | Bergungsfahrt in die Stadt |

Jedes Stück hat genau eine Quelle. So lohnt jede Ecke
des Spiels einen Blick, und keine Sammlung ist schon in der ersten Stunde voll.

### Wie oft?

Jede Quelle hat eine Grundchance. Bei jedem Versuch ohne Fund steigt sie, bis
wieder etwas auftaucht (Pech wird ausgeglichen).

| Quelle | Grundchance | plus je Fehlversuch |
|---|---|---|
| Fundstelle im Hof (Durchsuchen) | 8 % | 4 % |
| Scrappy buddelt | 15 % | 5 % |
| Wrackteil abgebaut | 10 % | 5 % |
| Bergungsfahrt (je Ort) | 30 % | 15 % |
| Güterwagen | 35 % | 15 % |
| Händler | immer, solange der Roboter fehlt | – |

Es kommt nur, was noch nicht in der Vitrine steht und gerade nicht schon im Hof
oder im Korb liegt. Ist alles aus einer Quelle ausgestellt, bringt sie keine
Raritäten mehr. Verkaufte oder verschenkte Stücke tauchen wieder auf.

Der Händler bringt den Blechroboter als vierte Ware mit, solange er in der
Vitrine fehlt. Er kostet 120 % seines Werts.

## Die Vitrine

- **E (Ausstellen):** Alle Raritäten aus dem Korb kommen in die Vitrine. Ein
  doppeltes Stück bleibt im Korb.
- **R (Ansehen):** Zeigt alle vier Sammlungen mit ihren Stücken, was fehlt
  (mit Hinweis, woher es kommt) und die Boni.
- Jedes ausgestellte Stück steht sichtbar auf seinem Regalboden.
- Liegt ein fehlendes Stück im Korb, erinnert der Notizzettel daran, es in
  die Vitrine zu stellen. Beim Fund gibt es eine eigene Meldung.
- **Scrappy schenken:** Ein Stück, das in der Vitrine noch fehlt, bietet das
  Spiel Scrappy nicht als Geschenk an, damit es nicht aus Versehen in seinem
  Regal landet. Doppelte Stücke darf er bekommen. Verkaufen geht immer.

## Boni für volle Sammlungen

| Sammlung | Bonus |
|---|---|
| Walts Werkzeug | Mitarbeiter arbeiten 10 % schneller (Zerlegen, Aufbrechen, Bergen). |
| Altes Spielzeug | Scrappy findet öfter Kronkorken (+10 Prozentpunkte). |
| Bahnfunde | Der Güterwagen zahlt für freie Ballen 40 % statt 25 % mehr. |
| Talgeschichte | Jede Bergungsfahrt bringt 2 Teile mehr mit. |

Ist eine Sammlung voll, gibt es eine Meldung, Scrappy freut sich (Tanz und
Spruch) und das Album bekommt ein Foto. Sind alle vier voll, gibt es ein
eigenes Foto der ganzen Vitrine.

## Was noch fehlt (Phase 6, T6)

- **Umrisse:** Fehlende Stücke stehen als dunkle, durchscheinende Umrisse auf
  ihrem Regalplatz. So sieht man schon von Weitem, wo noch Lücken sind.
- **R an der Vitrine** zählt die fehlenden Stücke. Ausgestellte Stücke stehen
  je Sammlung in einer Zeile, darunter jedes fehlende Stück mit seiner Quelle
  („taucht beim Durchsuchen im Hof auf“, „kommt mit dem Güterwagen“ …).
  - Ist die Quelle noch zu, steht dabei, was zuerst fehlt (Schaufelarm,
    Wrackstellplatz, Gleisanschluss, Tipp der Nachbarn).
  - Liegt das Stück schon im Hof oder im Korb, heißt es „schon gefunden –
    bring es zur Vitrine“.
- Lange Listen scrollen im Ansehen-Fenster, statt aus dem Bild zu laufen.

## Technik

- `scripts/world/Curiosities.gd` (RefCounted): Sammlungen, Quellen, Chancen,
  Pechausgleich, ausgestellte Stücke, Boni, Speichern.
- `scripts/world/CuriosityCabinet.gd` (Interactable): die Vitrine, baut die
  Stücke auf die Regalböden.
- Modelle: `tools/blender/props_curiosities.py` (Vitrine und 12 Fundstücke).
- Items: `data/items/curio_*.tres`, Kategorie `collectible`, Preisgruppe
  `collectibles`.
- Speicherschlüssel im Hof-Snapshot: `curiosities`.

## Offen

- Die Chancen sind geschätzt und nicht angespielt.
- Die Vitrine ist ein Hof-Objekt wie die Werkbank: Im Baumodus lässt sie sich verschieben und drehen; der Platz davor bleibt frei.
- Der Schaufelarm, Autowracks, die Bergungsfahrten und der Gleisanschluss
  kommen erst spät im Spiel. Die Sammlungen „Bahnfunde“ und „Talgeschichte“
  sind deshalb Ziele für die späte Phase.
