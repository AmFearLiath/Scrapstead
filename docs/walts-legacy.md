# Walts Vermächtnis – der Everything-O-Matic 3000 (Phase 1)

Neben dem Schrotthaufen, unter dem Scrappys Kopf lag, steht etwas Großes unter
einer Plane: Walts Everything-O-Matic 3000. Die Maschine ist der rote Faden
nach Scrappys Reparatur. Sie wird in fünf Stufen wieder aufgebaut, Walts
verstreute Papiere erzählen dabei, was damals passiert ist, und Scrappy ist der
Schlüssel zur Maschine.

## Ablauf

1. **Entdecken:** Sobald Scrappy repariert ist (`FLAG_RESTORED`) und man der
   Ruine auf 7 m nahe kommt. Daraufhin erscheinen eine Meldung, Scrappys Spruch
   und ein Eintrag in seinem Gedächtnis.
2. **Plane abnehmen:** E 2 Sekunden halten. Das Warnschild ist das erste Papier
   und öffnet Walts Mappe. Im HUD erscheint der Knopf „Walts Mappe“.
3. **Stufen:** Je Stufe muss alles erfüllt sein: Teile aus dem Korb einbauen
   (E), genug Papiere gelesen, bei Bedarf Scrappy in der Nähe (unter 7 m),
   danach Reparieren gegen Credits (E).

| Stufe    | Teile                                         | Credits | Papiere | Scrappy |
|----------|-----------------------------------------------|---------|---------|---------|
| Plane    | –                                             | 0       | 0       | –       |
| Rahmen   | 6 Schredderschrott, 2 Stahlpakete             | 250     | 2       | –       |
| Antrieb  | 2 Autobatterien, 6 Kupferdraht                | 450     | 3       | –       |
| Sensoren | 4 Elektronikteile, 2 defekte Radios           | 700     | 4       | ja      |
| Sicherheit | 4 blankes Kupfer, 1 Alupaket                | 1000    | 5       | ja      |

Jede Stufe macht ihre Teile am Modell sichtbar (Blender-Gruppen Tarp, Bent,
Braces, Motor, Sensors, Guard, siehe `WaltMachineSite.STAGE_GROUPS`). Der
Notizzettel sagt immer, was gerade fehlt. R (Untersuchen) zeigt alle Stufen und
wie viele Papiere schon gefunden sind.

## Walts Papiere

Es gibt sechs Seiten, alle als ein einziges Item `walt_papers`. Welche Seite
man bekommt, hängt davon ab, wie viele schon gelesen sind.

| # | Seite              | Woher                              |
|---|--------------------|------------------------------------|
| 1 | Schild an der Plane | beim Abnehmen der Plane           |
| 2 | Testprotokoll      | im Hof gefunden                     |
| 3 | Zettel am Kühlschrank | im Hof gefunden                  |
| 4 | Teileliste         | im Hof gefunden                     |
| 5 | Zerrissener Bericht | im Hof gefunden                    |
| 6 | Walts letzte Seite | wenn die Maschine wieder läuft      |

Die Seiten 2 bis 5 tauchen auf (nie zwei gleichzeitig):
- in Fundstellen mit 40 % Wahrscheinlichkeit,
- beim Zerlegen von Wracks mit 15 %,
- beim Buddeln mit Scrappy immer.

Findet sich 6 Minuten lang nichts, erinnert sich Scrappy, wo Walt etwas
hingelegt hat (Werkbank, Nagelhaufen, an der Maschine), und zeigt hin.

Aufgehobene Papiere landen nicht im Korb. Sie werden sofort in die Mappe
gelegt, die Mappe öffnet sich auf der neuen Seite. Man blättert mit ‹ › oder
A/D. Zu jeder Seite sagt Scrappy etwas.

Die Geschichte ist bewusst nicht grausam: Walt hat bei einem Probelauf die
Sicherheitsverriegelung überbrückt, es gab einen Unfall, Scrappy wollte ihn
aufhalten und gibt sich seitdem selbst die Schuld. Die letzte Seite sagt, dass
es nie seine Schuld war. Die letzte Stufe heißt deshalb „Sicherheit“.

## Die laufende Maschine

Nach der letzten Stufe wird die Ruine zur echten Maschine an derselben Stelle.
Sie ist ein platzierbares Objekt (`everything_o_matic`): kostet 0 Credits, ist
höchstens einmal vorhanden, braucht das Flag `walt_machine_running` und lässt
sich verschieben und einlagern wie jede andere Maschine. Lose Teile auf dem
Grund werden vorher nach vorn geschoben. Ist der Platz trotzdem blockiert, sucht
das Spiel den nächsten freien Platz. Geht gar nichts, wartet die Maschine im
Lager.

Technisch ist sie ein Schredder (`EverythingOMatic extends ShredderMachine`,
Profil `data/machines/everything_o_matic.tres`) mit breiterem Rezeptbuch.

**Rezepte:**
- Dosen und Schrauben → Schredderschrott
- Draht und Kupferrohr → blankes Kupfer
- Felgen → 2 Schredderschrott
- Radios → Elektronik und Kupferdraht
- Toaster, Batterien und Träger → entsprechend (siehe Profil)

**Walts Macken:**
- **Holz** wird zu „besonders hartnäckigem Staub“ und verschwindet.
- **Rückführung:** In 6 % der Fälle kommt das Teil unverarbeitet wieder heraus.
- **Erstaunlich:** In 8 % der Fälle gibt es ein Teil mehr.

Zu den Macken sagt Scrappy gelegentlich etwas. Mitarbeiter, Bänder und Scrappy
beliefern die Maschine wie den Schredder.

## Speichern

`WaltLegacy.get_save_state()` steht unter dem Schlüssel `legacy` im
Hof-Spielstand und enthält: entdeckt, Stufe, eingebaute Teile der laufenden
Stufe, gelesene Papiere und den Erinnerungs-Timer. Die laufende Maschine
speichert sich wie jedes platzierte Objekt. Mit gesetztem Flag wird die Ruine
beim Laden nicht mehr übernommen.

Für alte Spielstände gilt: Steht schon etwas auf dem Platz der Ruine, weicht sie
auf freien Boden aus (`_prepare_walt_site`).

## Dateien

- `scripts/legacy/WaltLegacy.gd`: Logik (Stufen, Papiere, Speichern)
- `scripts/legacy/WaltMachineSite.gd`, `scenes/legacy/WaltMachineSite.tscn`: die Ruine
- `scripts/legacy/EverythingOMatic.gd`, `scenes/machines/EverythingOMatic.tscn`: die laufende Maschine
- `tools/blender/props_legacy.py`: Modelle `everything_o_matic.glb` und `walt_papers.glb`
- `scripts/ui/LetterPanel.gd`: `open_pages()` für die Mappe
- `OldYardTestController.gd`: Abschnitt „Walt's legacy“
- Tests: `tests/integration/test_walt_legacy.gd`
- Screenshots: `capture_screens.gd -- --only=legacy` (64a–64f)
