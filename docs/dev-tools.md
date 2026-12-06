# Developer-Tools

Zum Testen, ohne jedes Mal das ganze Spiel durchzuspielen. Nur in
Debug-Builds (aus dem Editor oder einem Debug-Export): **F12** öffnet und
schließt das Panel am rechten Rand. Das Spiel läuft dabei weiter. Die
Beschriftungen sind absichtlich nicht übersetzt.

| Gruppe | Knopf | Wirkung |
|---|---|---|
| Schnellstart | Alles bis Endspiel | 50 000 Cr, Scrappy wach, Stufe 4, Walts Maschine, alle Projekte, alle Waren, alle Leute, Nachbarn befreundet, Vitrine voll, alle Papiere, dann Stufe 5. Die Ausschreibung startet am nächsten Morgen. |
| | Scrappy wecken | wie die Reparatur an der Werkbank |
| Geld | +1 000 / +10 000 / +100 000 | Gutschrift (Kassenbuch: „Developer-Tools“) |
| Betrieb | Stufe +1, Bis Stufe 5 | Aufstieg ohne Ziele und Gebühr, danach werden alle offenen Waren gekauft |
| | +50 Ballen, +10 Aufträge, +10 000 verdient | Zähler für die Stufenziele |
| Waren und Bauen | Alle Waren kaufen | kauft alles, was gerade freigeschaltet ist (fehlendes Geld wird geschenkt) |
| | Je 3 Bauobjekte | legt 3 Stück jedes Bauobjekts ins Lager |
| Personal und Nachbarn | Alle einstellen, Nachbarn befreundet | |
| Walt, Tal und Vitrine | Walts Maschine fertig, Alle Papiere, Alle Orte bekannt, Projekte fertig, Vitrine voll | |
| Hauptziel | Ausschreibung starten / erfüllen, Meisterwertung Gold | Gold braucht auch gebaute Maschinen und Gebäude; das meldet der Knopf |
| Kiesgrube und Wochenaufgaben | Zur Kiesgrube, Heimfahren, Wochenaufgabe starten / erfüllen | Die Kiesgrube braucht den Pritschenwagen; „Wochenaufgabe starten“ erfüllt vorher das Hauptziel |
| Zeit | +1 Stunde, Nächster Morgen, +7 Tage | die Uhr läuft wirklich durch, Abend- und Morgenereignisse passieren |
| | Tempo 1x / 5x / 20x | |
| Wetter | Regen, Nebel, Schnee, Klar | ab sofort: Regen und Schnee vier Stunden lang, Nebel zwei Stunden; Preisboni des Wetters gelten gleich (bis zum nächsten Morgen) ([weather](weather.md)) |
| | Nächste Jahreszeit | lässt die Tage bis zum ersten Morgen der nächsten Jahreszeit laufen |
| Hofleben | Kater holen, Spatzen rufen | Rost setzt sich neben die Spielfigur (auch vor Tag 3); ein Schwarm landet ein paar Schritte entfernt, nachts und bei Regen fliegt er gleich wieder ([yard-life](yard-life.md)) |
| Spielstand | Speichern | |

Technik: `scripts/debug/DevTools.gd`. Jede Aktion ist eine eigene Methode, die
Tests rufen sie direkt auf (`tests/integration/test_dev_tools.gd`).
Screenshot: `capture_screens.gd -- --only=fixtures` (76c).
