# Hauptziel: Recyclingnetzwerk im Tal (Phase 5, Etappe 3)

Walts Hof soll das Tal zusammenhalten: Bahn, LKW, Bergungsfahrten und die
Nachbarn arbeiten über den Hof zusammen. Das ist der **Hauptabschluss**. Danach
geht das Spiel frei weiter. Die **Meisterwertung** im Statistikbuch zeigt, wie
weit man darüber hinaus kommt.

Hinweis: Ältere Konzeptdokumente nennen die Gemeinschaftsprojekte optional für
den Hauptabschluss. Der Nutzer hat am 05.12.2026 entschieden, dass alle vier
Projekte, das Gleis und Walts Maschine für Stufe 5 nötig sind.

## Stufe 5: Recyclingnetzwerk Scrapstead

Eine neue Betriebsstufe nach „Recycling & Logistik“.

| Ziel | Wert |
|---|---|
| Insgesamt verdient | 80 000 Cr |
| Gepresste Ballen | 500 |
| Erledigte Aufträge | 50 |
| Alle vier Gemeinschaftsprojekte fertig | – |
| Gleisanschluss gebaut | – |
| Walts Maschine läuft | – |

Gebühr: 6 000 Cr. Freigeschaltet wird ein neues Hofschild (Stufe 5) und die
Kreisausschreibung.

## Die Kreisausschreibung (Abschlussprüfung)

Am Morgen nach dem Aufstieg kommt ein Brief vom Landkreis: Das Tal sucht einen
Betrieb, der seinen Schrott eine Woche lang zuverlässig verwertet. Der Auftrag
läuft 7 Spieltage und hat vier Teile, die nur gemeinsam gehen:

| Teil | Ziel |
|---|---|
| Bahn | 30 Ballen mit dem Güterwagen verladen |
| LKW | 3 Großaufträge mit dem Firmen-LKW liefern |
| Tal | je eine Bergungsfahrt zu allen vier Orten |
| Nachbarn | 8 Nachbarsaufträge erledigen |

Gezählt wird nur, was während der Ausschreibung passiert. Der Notizzettel zeigt
den Stand. Läuft die Woche ab, ohne dass alles erfüllt ist, gibt es keine
Strafe: Nach 3 Tagen schreibt der Landkreis die Woche neu aus.

**Belohnung:** 10 000 Cr und der Hauptabschluss.

## Das Ende

- Ein Brief vom Landkreis bedankt sich beim Hof.
- Am selben Abend feiert der Hof: Wimpelketten und Lampions über dem Hof, ein
  Tisch mit Kuchen. Krull, Pohl und Lotte kommen vorbei, Scrappy tanzt.
- Scrappy macht das letzte Foto fürs Album („finale“).
- Danach läuft das Spiel normal weiter. Die Festdeko bleibt stehen.
- Ab dem nächsten Morgen schickt der Landkreis jede Woche eine Aufgabe
  ([Wochenaufgaben](weekly-challenges.md)).

## Meisterwertung

Sechs Kategorien, jede mit Bronze, Silber und Gold. Gezählt wird ab
Spielbeginn (aus dem Statistikbuch).

| Kategorie | Maß | Bronze | Silber | Gold |
|---|---|---|---|---|
| Wirtschaft | insgesamt verdient | 80 000 Cr | 200 000 Cr | 400 000 Cr |
| Recycling | gepresste Ballen | 500 | 1 200 | 2 500 |
| Automatisierung | aufgestellte Maschinen | 8 | 14 | 20 |
| Infrastruktur | Gebäude, Lager und Erweiterungen | 6 | 10 | 14 |
| Personal | Angestellte und befreundete Nachbarn | 4 | 6 | 7 |
| Entdeckungen | Vitrine, Walts Papiere und Orte | 10 | 16 | 22 |

**Gesamtwertung:**
- **Bronze:** Hauptabschluss erreicht.
- **Silber:** Hauptabschluss und alle Kategorien mindestens Silber.
- **Gold (Meisterabschluss):** Hauptabschluss und alle Kategorien Gold. Das
  Hofschild bekommt eine goldene Plakette.

Was genau zählt:
- **Automatisierung:** aufgestellte Objekte der Baukategorie „Maschinen“.
- **Infrastruktur:** aufgestellte Gebäude und Lager plus Hofeinfahrt,
  Osterweiterung und Gleisanschluss.
- **Personal:** eingestellte Leute plus Nachbarn auf Stufe „befreundet“.
- **Entdeckungen:** Stücke in der Vitrine, gelesene Papiere von Walt und
  bekannte Orte auf der Karte.

Die Wertung steht als eigene Seite im Statistikbuch. Steigt die Gesamtwertung,
gibt es eine Meldung. Zwei Auszeichnungen gehören dazu: „Recyclingnetzwerk“
(Hauptziel) und „Meisterbetrieb“ (Gesamtwertung Gold).

Die Schwellen sind vorläufig. Sie sind nicht angespielt und werden nach dem
ersten Durchlauf angepasst.

## Technik

- `scripts/world/MainGoal.gd` (RefCounted): Ausschreibung (Start, Frist,
  Fortschritt der vier Teile, Neuausschreibung), Abschluss, Meisterwertung.
- Stufe 5 in `data/business/business_levels.tres`.
- Festdeko: `tools/blender/props_finale.py`. Das Fest steht am Tor: Wimpel
  über der Einfahrt, Tisch, Lampions und die drei Nachbarn auf der Straße
  davor. Dort wird nicht gebaut.
- Die Flagge `region_projects_all` wird gesetzt, sobald alle vier Projekte
  fertig sind (auch für alte Spielstände beim Laden).
- Speicherschlüssel im Hof-Snapshot: `main_goal`.

## Tests und Bilder

- `tests/integration/test_main_goal.gd`: Ausschreibung als Modell (Frist,
  Neuausschreibung, Speichern), Stufe 5, Haken an Aufträgen, Abschluss mit
  Belohnung, Fest, Brief, Auszeichnung, Meisterseite, Plakette, Weiterspielen.
- Screenshots: `capture_screens.gd -- --only=finale` (75a–75f).
