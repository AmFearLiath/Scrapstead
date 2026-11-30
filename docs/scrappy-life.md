# Scrappy S2: Eigenleben

Zweite Phase des Scrappy-Konzepts ([scrappy-companion](scrappy-companion.md),
Abschnitte 14, 15, 16, 20, 22, 28). S1: [Körper und Module](scrappy-modules.md).

Scrappy bekommt eine kleine eigene Existenz, ohne dass daraus eine Pflicht
wird. Er tut nie etwas Wichtiges an deiner Stelle und nimmt nichts, was zählt.

## Eigene Tätigkeiten

Steht der Spieler eine Weile still (Einstellung „Eigeninitiative“), sucht sich
Scrappy etwas aus:

| Tätigkeit | Was er tut | Geste |
|---|---|---|
| Umsehen | wie bisher: zu einem Fund oder einer Fundstelle in der Nähe, schauen | neugierig |
| Besuch | stellt sich neben Juri, Hanna oder Ole und schaut zu, mit eigenen Sprüchen zu jedem | neugierig |
| Projekt | baut an seinem Kronkorken-Turm neben der Werkbank | werkelnd (Kopf nickt, Körper wackelt) |
| Lieblingsplatz | fährt zu dem Ort, an dem er am meisten Zeit verbracht hat | zufrieden (wiegt den Kopf) |
| Laden | fährt bei leerem Akku selbst zur Ladestation | schläfrig (Augen halb zu) |

Geht der Spieler mehr als 3 m weg, lässt er alles stehen und folgt (außer beim
Laden; danach holt er auf). „Warte hier“ hat immer Vorrang.

**Eigeninitiative** (Umbaufenster an der Werkbank, gespeichert): Aus (er bleibt
bei dir), Wenig (nach 30 s Stillstand), Normal (14 s), Viel (7 s).

## Kronkorken-Turm (persönliches Projekt)

- Beim Umsehen findet er manchmal (35 %) einen Kronkorken. Das ist ein
  persönlicher Gegenstand, kein Schrott, nichts zum Verkaufen.
- Bei jeder Projekt-Runde kommt einer oben drauf. Ab 8 Kronkorken wird es
  wackelig, und der Turm fällt um. Alle Kronkorken bleiben; er fängt neu an,
  und die Wackelgrenze verschiebt sich jedes Mal ein Stück.
- Im Hof sichtbar: der Turm und die losen Kronkorken daneben.

## Lieblingsplätze

Jeder Ort, an dem er steht, sammelt Zeit: Werkbank, Tresen, Abladepalette,
Nagelhaufen, Bänke im Hof, sein Turm. Der Ort mit der meisten Zeit (ab 30 s) ist
sein Lieblingsplatz und wird ein mögliches Ziel.

## Akku und Ladestation (Komfort, keine Pflege)

- Der Akku leert sich langsam, schneller mit Magnetarm und Fundantenne.
- Unter 20 % pausieren nur Magnet und Antenne. Er bewegt sich und redet normal.
- **Ohne Ladestation** lädt er langsam nach, während der Spieler steht.
- **Mit Ladestation** (Baumenü → Gebäude, 45 Cr, nach seiner Reparatur) fährt
  er selbst hin, lädt in etwa 25 Sekunden voll, die Lampe leuchtet, und er kommt
  zurück.

## Technik

- `ScrappyLife` (Knoten `Life` an Scrappy): Eigeninitiative, Akku, Lieblingsplätze,
  Kronkorken, Auswahl der Tätigkeit. Spielstand im Block `scrappy` unter `life`.
- `ScrappyController`: Zustand `ACTIVITY` (hinfahren, verweilen, Leine von 3 m,
  Laden), `get_mood()` für die Gesten; `ScrappyAnimator` zeigt sie.
- Die Szene liefert Orte, Mitarbeiter, Projektplatz und Ladestation und zeichnet
  den Turm (`_update_scrappy_tower`).
- Ladestation: `ScrappyCharger`, `scenes/scrappy/ScrappyCharger.tscn`, Modell in
  `tools/blender/props_scrappy.py`.
- Tests: `tests/integration/test_scrappy_life.gd`.

## Nächste Phase

**S3 Gedächtnis:** ereignisbasiertes Gedächtnis, Erinnerungen an Walt an Orten,
Kontaktaufnahme mit Anlass; die Eigeninitiative regelt dann auch, wie oft er von
sich aus redet.
