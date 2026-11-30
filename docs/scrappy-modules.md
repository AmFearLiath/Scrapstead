# Scrappy S1: Körper und Module

Erste von drei Phasen, um das Scrappy-Konzept ([scrappy-companion](scrappy-companion.md))
umzusetzen (Entscheidung des Nutzers, 30.11.). S2 „Eigenleben“ und S3 „Gedächtnis
und Erinnerungen“ folgen.

Leitsatz aus dem Konzept: **Der Spieler verändert, was Scrappy kann – nicht,
wer Scrappy ist.** Module ändern Aussehen und vier Werte; seine Persönlichkeit,
seine Sprüche und sein Verhalten bleiben gleich.

## Steckplätze und Teile

Sechs Plätze: Antrieb, Körper, linker Arm, rechter Arm, Antenne, Accessoire.
Antrieb und Körper sind nie leer. Ein Teil passt nur in seine Plätze (Arme in
beide Armplätze), und dasselbe Teil sitzt nie an zwei Plätzen.

| Teil | Platz | Wirkung | Fundort (wann es auftaucht) |
|---|---|---|---|
| Rollbrett | Antrieb | – | Start (Walts Notgestell) |
| Rasenmäherräder | Antrieb | Tempo +35 % | nach 3 durchsuchten Fundstellen |
| Spielzeugketten | Antrieb | Tempo +15 % | Betriebsstufe 2 |
| Federbeine | Antrieb | Tempo −15 % (sehr stolz) | Hanna eingestellt |
| Farbeimer | Körper | – | Start |
| Obstkiste | Körper | trägt 3 Teile | erster erledigter Auftrag |
| Minikühlschrank | Körper | trägt 4 Teile (unsichtbar) | 10 gepresste Ballen |
| Taschenlampenarm, Greifzange | Arm | nur Optik | Start |
| Magnetarm | Arm | zieht lose Schrauben und Dosen in seine Ladung | Magnetsammler gekauft |
| Drahtantenne | Antenne | nur Optik | Start |
| Kuchenform-Schüssel | Antenne | markiert Wertvolles im Umkreis von 9 m | Juri eingestellt |
| Fliege | Accessoire | – | Start |
| Bauhelm | Accessoire | – | Betriebsstufe 1 |
| Wimpel | Accessoire | – | Betriebsstufe 3 |

Findet Scrappy ein Teil, erscheint eine Meldung, und er sagt einen eigenen Satz
dazu. Teile gibt es nie gegen Geld (kein Pay-to-win, Konzept Abschnitt 4).

## Umbau

An Walts Werkbank (nach der Reparatur): „Scrappy umbauen“. Das Fenster zeigt pro
Platz eine Auswahl der gefundenen, passenden Teile; darunter Beschreibung und
Wirkung des gewählten Teils. Jede Änderung ist sofort an Scrappy zu sehen, und
er kommentiert sie gelegentlich. Ein Körper mit weniger Platz wird abgelehnt,
solange Scrappy mehr trägt.

## Fähigkeiten

- **Tragen** (Obstkiste, Kühlschrank): Mit vollem Korb E bei Scrappy lädt ihn,
  mit leerem Korb holst du alles zurück. In der Kiste sieht man die Teile, im
  Kühlschrank nicht. Ohne Ladung bleibt E bei Scrappy „Komm mit / Warte hier“.
- **Magnetarm**: Alle 2,5 Sekunden zieht er eine lose Schraube oder Dose im
  Umkreis von 3 m in seine Ladung, wenn Platz ist. **Schutzregeln** (Konzept
  Abschnitt 18): nie von der Abladepalette (Juris Arbeit), nie aus Maschinen,
  Lagern oder von einer Wrack-Teilematte, nie ein Teil, das ein Mitarbeiter
  gerade holt, nie etwas anderes als Schrauben und Dosen.
- **Kuchenform-Schüssel**: Er markiert bis zu drei wertvolle Dinge in 9 m
  Umkreis mit einem schwebenden Stern: Geräte, Fundstücke, Kisten, Träger, Teile
  ab 8 Cr und Fundstellen mit Inhalt. Er nimmt nichts davon.

## Technik

- Daten: `ScrappyPart` und `ScrappyParts` (`data/scrappy/scrappy_parts.tres`)
  mit Platz, Modell, Fundbedingung, Wirkung und Anschlusspunkten.
- `ScrappyBuild` (Knoten `Build` an Scrappy): gefundene und angebaute Teile,
  setzt das Modell aus den Einzelteilen zusammen (Knotennamen `Chassis`,
  `Body/ArmL|ArmR`, `Head/Antenna`, die `ScrappyAnimator` erwartet; der linke Arm
  ist gespiegelt), liefert die Wirkung, Spielstand.
- `ScrappyCargo` (Knoten `Cargo`): Ladung, auf `PlacedStorage` aufgebaut, ohne
  Maschinenversorgung.
- `ScrappyController`: Tempo-Faktor, Fundantenne (`look_for_finds`), Magnetarm
  (`magnet_pull`); Kandidaten liefert die Szene (`finds_provider`,
  `pickup_provider`) mit den Schutzregeln.
- Fundbedingungen prüft die Szene alle 2 Sekunden (`check_scrappy_parts`): `start`,
  `level:<n>`, Betriebszähler (`searches:3`, `orders:1`, `bales:10`) und
  `flag:/owns:/placed:/hired:` wie bei den Betriebsstufen.
- Oberfläche: `scripts/ui/ScrappyPanel.gd` (im Code gebaut).
- Modelle: `tools/blender/props_scrappy.py` (jedes Teil mit Ursprung am
  Anschlusspunkt). Das alte Gesamtmodell `scrappy.glb` wird nicht mehr benutzt.
- Spielstand: im Block `scrappy` die Schlüssel `build` (`owned`, `equipped`) und
  `cargo`; ältere Spielstände starten mit Walts Notgestell. Version bleibt 7.
- Tests: `tests/integration/test_scrappy_modules.gd`.

## Nächste Phasen

- **S2 Eigenleben:** Lieblingsplätze, Mitarbeiter besuchen, ein eigenes
  kleines Projekt, Ladestation ohne Pflegepflicht, Gesten ohne Worte.
- **S3 Gedächtnis:** ereignisbasiertes Gedächtnis im Spielstand,
  Walt-Erinnerungen an Orten, Kontaktaufnahme mit Anlass, Regler für seine
  Gesprächigkeit.
