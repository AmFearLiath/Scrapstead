# Was bisher erreicht ist

**Stand:** 06.12.2026 · Godot 4.7.2 (GDScript, Forward+) · Branch `main`
**Neuere Etappen (Phase 5 und 6):** [Fahrplan](fahrplan.md); für Spielende:
[Spielanleitung](../spielanleitung.md). Die Abschnitte unten beschreiben den
Stand vom 29.11.
**Prüfung (06.12.):** 380 automatische Tests laufen grün. Am 29.11.: 170 automatische Tests und die Neustart-Abnahme (zwei Prozesse:
spielen, beenden, fortsetzen) laufen grün, ebenso die CI auf GitHub
(`.github/workflows/tests.yml`). Spielstand-Version 7.

Scrapstead ist ein spielbarer Vertical Slice des **Old Yard**: Der Spieler erbt
Walts Schrottplatz, sammelt, verkauft, weckt Scrappy, stellt Juri ein, baut den
Hof frei um und betreibt eine kleine automatische Verarbeitungskette.

---

## 1. Meilensteine nach Prototypplan

| Phase | Inhalt | Status | Doku |
|---|---|---|---|
| P0 | Projektbasis, Hauptmenü mit Kamerafahrt, Spieler, Kamera, Interaktion, Speichern | fertig | [p0-implementation-readiness](../p0-implementation-readiness.md) |
| P1 | Sammeln, Bergen, Verkaufen, Credits, Upgrades, Speichern im Spiel | fertig | [p1-gameplay-loop](../p1-gameplay-loop.md) |
| P1b | Optionale Zerlegung (Zerlegetisch) als Alternative zum Direktverkauf | fertig | [p1-gameplay-loop](../p1-gameplay-loop.md) |
| P1-Vertiefung | Bestellkatalog, Werkzeuge (Brechstange, Flaschenzug), Suchquellen, Inspektion | fertig | [starting-yard-item-catalog](../starting-yard-item-catalog.md) |
| P2 | Walts Brief, Notizzettel, Scrappys Fund und Wiederherstellung, Begleiter | fertig | [p2-arrival-and-scrappy](../p2-arrival-and-scrappy.md) |
| P3a | Erster Mitarbeiter Juri (anstellen, pausieren, entlassen, Lohn pro Stück) | fertig | [first-employee](../first-employee.md) |
| P3b | Erste Maschine: Magnetsammler am Nagelhaufen | fertig | [first-machine](../first-machine.md) |
| P4 | Vertical Slice: Walts Liste, Einstellungen im Spiel, Klang, Leistungsmessung | fertig | [p4-vertical-slice](../p4-vertical-slice.md) |
| Phase 4 (Produktion) | Bausystem, Fundstellen, Presse, Förderbänder, Sortiermaschine, Verarbeitungskette, Aufträge, Grundstückserweiterung | in Arbeit | siehe unten |

## 2. Spielsysteme im Detail

### Kernschleife und Wirtschaft
- Gegenstände mit Kategorie, Wert, Tragegröße und Handhabung
  (`data/items/`, 15 Definitionen inkl. drei Ballenarten).
- Tragekorb mit Kapazität, Upgrades (größerer Korb, Handkarren).
- Verkaufstresen mit Angebot und eindeutigen Buchungen (`Wallet`).
- Bestellkatalog im Büro: Werkzeuge, Upgrades, Herrichten des Eingangs.
- Zerlegetisch: Radio und Toaster werden zu Kupferkabel und Elektronikteilen.

### Geschichte und Führung
- Walts Brief zum Start, Notizzettel mit dem jeweils nächsten Schritt.
- Scrappy: im Schrott gefunden, Kopf und Kern suchen, an der Werkbank
  reparieren; folgt dem Spieler, kommentiert Funde, Bauten, Maschinen und die
  Verarbeitungskette (77 Sprüche, DE/EN).
- Walts Liste: sieben Hauptaufgaben, danach eine zweite Liste zur
  Verarbeitungskette; per Knopf unter der Credit-Anzeige erreichbar.
- Der Notizzettel gibt zusätzlich genau einen Maschinenhinweis (Band stockt,
  Ablage voll, Maschine ohne Band).

### Nachschub
- Nachbarn liefern Schrott an die Palette am Tor, sobald der Eingang
  hergerichtet ist (13 Lieferungen mit Absender und Notiz, nur Spielzeit).
- Durchsuchbare Hof-Requisiten: zwölf Fundstellen (Reifen, Autowrack, Regal,
  Kisten, Fässer, Container, Paletten, Motorblock, Schrotthaufen) mit Ladungen,
  die sich langsam wieder auffüllen; manche brauchen Brechstange oder
  Flaschenzug. [yard-stashes](../yard-stashes.md)

### Aufträge (Agentenaufgaben F1–F3)
- Notiztafel am Eingang mit bis zu 3 Angeboten der Nachbarn, bis zu 3 aktiven
  Aufträgen, Fristen in Spielzeit, Teillieferungen, Abgabe am Tresen vor dem
  normalen Verkauf, zehn wiederholbare Aufträge vom Holzrest bis zum
  Ballen-Mix. [orders](../orders.md)

### Mitarbeiter Juri
- Erscheint nach den ersten Lieferungen, wird angestellt, arbeitet die Palette ab.
- Holt Handkarren und Brechstange selbst, zerlegt Geräte (abschaltbar).
- Läuft per A* auf dem Bauraster, umgeht alles, was gebaut wurde.
- Verarbeitungskette: bringt Ladung zur Sortiermaschine (wenn verbunden), sonst
  zur Presse, holt fertige Ballen ab und verkauft sie.
- Legt mit dem Flaschenzug Bergungsobjekte frei, durchsucht im Leerlauf
  Fundstellen (abschaltbar), hält Teile für angenommene Aufträge zurück.

### Mitarbeiterin Hanna (Maschinenwartin)
- Kommt, sobald Juri angestellt ist und eine Presse steht; eigenes Modell,
  eigene Sprüche, eigene Sprechblase.
- Teilt sich die Arbeit mit Juri: nie dasselbe Teil, dieselbe Fundstelle oder
  dasselbe Werkzeug. Juri bevorzugt die Palette, Hanna Ballen und Maschinen.
  [second-employee](../second-employee.md)

### Betriebsstufen
- Vom „Walts Schrottplatz“ über Schrotthandel und Recyclinghof bis
  „Scrapstead Recycling“: je Stufe 3–5 Ziele (verdient, Maschinen, Ballen,
  Aufträge, Mitarbeiter), Gewerbe ummelden gegen Gebühr, Knopf „Betrieb“ im
  HUD, neues Schild am Tor je Stufe, Scrappy-Sprüche.
  [business-levels](../business-levels.md)

### Annahmestelle mit Waage
- Ab Betriebsstufe 1 baubar: Anbieter stellen Ladungen auf die Waage; Ankaufen,
  einmal Handeln oder Ablehnen; Direkt- und Presswert werden gezeigt; gekaufte
  Ware landet auf der Abladepalette. [scrap-intake](../scrap-intake.md)

### Kabelschäler
- Ab Stufe 2: Kabel und Draht werden zu blankem Kupfer (13 Cr), Rohre und
  Elektronik laufen zur Presse durch; Mitarbeiter, Aufträge und Elektriker
  Ewald an der Waage sind eingebunden. [cable-stripper](../cable-stripper.md)

### Lager als Maschinenpuffer
- Lager versorgen Maschinen im Umkreis von 3,5 m; Mitarbeiter lagern dort ein,
  was gerade keine Maschine nimmt, und holen Teile für Aufträge. Ring und
  Hinweis beim Bauen. [storage-supply](../storage-supply.md)

### Mehr Betrieb auf der vorhandenen Fläche
- Stufe 3 erlaubt 5 Pressen, 2 Sortiermaschinen, 2 Kabelschäler, 6 Ballenpaletten
  und eine zweite Annahmestelle. Verkäufer kommen je Stufe öfter (100 → 80 →
  60 s), neu sind Hausmeister Brandt (Stufe 2) und die Abrissfirma Kessler
  (Stufe 3). [business-levels](../business-levels.md)

### Autowracks (Stufe 3)
- Wrackstellplätze bekommen alle 5 Minuten ein Wrack; der Spieler schraubt
  Felgen, Batterie, Kabel und Kühler ab, die Mitarbeiter tragen die Teile weg.
  Die Autopresse holt sich die leere Karosserie und macht ein Autopaket;
  Felgen werden zu Aluballen. [car-wrecks](../car-wrecks.md)

### Holzbündler, Wahlschalter, Auswahl am Tresen
- Holz hat eine eigene Maschine; Presse und Sortiermaschine arbeiten mit Stahl,
  Kupfer und Aluminium; jede Presse hat einen Wahlschalter für ihr Material.
  [processing-chain](../processing-chain.md)
- Am Tresen wählt der Spieler mit Häkchen, welche Aufträge er bedient und welche
  Teile er verkauft; der Rest bleibt im Korb.
- Juri und Hanna bringen Brechstange und Flaschenzug zurück, sobald die nächste
  Arbeit sie nicht braucht.

### Stufe 4, Teil 1: Verladerampe, LKW und Großaufträge
- Fünfte Betriebsstufe „Scrapstead Recycling & Logistik“. Verladerampe, Firmen-LKW
  und Fahrerin Mira: Sie lädt die Ballen auf und fährt sie ins Industriegebiet
  (25 % über Tresenpreis). Sechs Großaufträge, die nur der LKW liefert. Mehr
  Maschinen je Stufe. [freight-truck](../freight-truck.md)

### Scrappy S3: Gedächtnis
- Ereignisgedächtnis in Ebenen, sechs Walt-Orte mit Fortsetzungen, Kontaktaufnahme
  mit Anlass („!“, E = Zuhören, Ignorieren ohne Nachteil), Running Gags mit echter
  Zählung, Tagebuch unter R. [scrappy-memory](../scrappy-memory.md)

### Scrappy S2: Eigenleben
- Eigene Tätigkeiten (Besuche, Kronkorken-Turm, Lieblingsplatz), Akku mit
  Ladestation ohne Pflegepflicht, Gesten ohne Worte, Regler für die
  Eigeninitiative. [scrappy-life](../scrappy-life.md)

### Scrappy S1: Körper und Module
- Sechs Steckplätze, 15 Teile, die mit dem Hof auftauchen; Umbau an der
  Werkbank; Tragen, Magnetarm und Fundantenne mit Schutzregeln.
  [scrappy-modules](../scrappy-modules.md)

### Sammelmulde und Schredder
- Sammelmulde ab Stufe 1: Teile hineinwerfen, Becker holt ab und zahlt 15 %
  mehr. Schredder ab Stufe 3: Träger, Geräte und Autopakete werden zu
  Schredderschrott. [collection-bin](../collection-bin.md), [shredder](../shredder.md)

### Scrappy S4: mehr Teile und Fähigkeiten
- 39 Teile in sieben Plätzen (neu: Lackierung); Scrappy hilft bei
  Halte-Aktionen, buddelt Funde aus, meldet Post, Räder mögen Wege.
  [scrappy-modules](../scrappy-modules.md)

### Ole, der dritte Mitarbeiter
- Kommt mit dem ersten Wrackstellplatz und kümmert sich um die Autowracks;
  jeder Mitarbeiter hat ein Hauptgebiet, weitere Aufgaben per Schalter.
  [third-employee](../third-employee.md)

### Transportwagen
- Ab Stufe 2 in Walts Katalog: alle Mitarbeiter tragen 3 Teile mehr und
  brauchen für schwere Teile keinen Handkarren. [transport-trolley](../transport-trolley.md)

### Mitarbeiter schlachten Wracks aus
- Juri und Hanna schrauben Teile von Wracks ab, wenn sonst nichts wartet;
  Schalter im Mitarbeiterfenster. [car-wrecks](../car-wrecks.md)

### Betriebsgebäude
- Pausencontainer (Mitarbeiter im Umkreis von 20 m schneller), Werkstatt
  (Maschinen im Umkreis von 15 m schneller) und Bürocontainer (ein Auftrag mehr,
  Angebote schneller); Ring, Vorschauzeile und Schild erklären die Wirkung.
  [yard-buildings](../yard-buildings.md)

### Bausystem
- 0,5-m-Raster, Drehen, Platzieren, Verschieben, Entfernen ins Lager,
  Rückgängig/Wiederholen (50 Schritte), Vorschau mit Begründung in einem Satz.
- Der ganze Hof ist umbaubar (auch Schuppen, Kiosk, Stationen); Laufwege und
  Erreichbarkeit werden geprüft, Juris Wege neu berechnet.
- Werkzeugleiste, Baukatalog-Fenster mit Vorschaubildern, Infoleiste.
- Platzierbare Objekte mit Funktion: Lager, Strahler (schaltbar), Bank für
  Juris Pausen, Kieswege (schneller laufen), Deko. [building-system](../building-system.md)

### Maschinen und Automatisierung
- **Magnetsammler:** hebt Eisen aus Walts Nagelhaufen in seine Kiste; der
  Haufen wird nachgefüllt.
- **Schrottpresse** (bis zu 3): presst Stahl, Kupfer & Elektronik und Holz
  sortenrein zu Ballen mit Aufpreis. [scrap-press](../scrap-press.md)
- **Sortiermaschine:** ein Trichter, drei Kisten als drei Ausgänge.
  [processing-chain](../processing-chain.md)
- **Verkaufspalette:** nimmt Ballen per Band an, Juri verkauft sie von dort.
- **Förderbänder:** Verbinden-Werkzeug (Taste L), Route automatisch, begehbar,
  folgen verschobenen Maschinen, blockieren keine Anschlüsse, Teile kommen
  sichtbar an. [machine-links](../machine-links.md)

### Grundstückserweiterung
- Krulls Brache östlich des Hofs (24 × 36 m) für 350 Cr: Zaun rückt nach
  außen, Bauen, Bänder und Juri funktionieren dort, drei neue Fundstellen,
  tote Bäume und Felsen. [yard-expansion](../yard-expansion.md)

### Präsentation
- Grafikstil 2 (dauerhaft): verwitterte, gebackene Blender-Modelle,
  Wüstensand-Shader, warmes Licht, dichte Kulisse vor dem Zaun, Schrottautos
  aus CC0-Modellen. [art-style-2](../art-style-2.md), [asset-credits](../asset-credits.md)
- Prozedurale Figurenanimation, Staub-, Funken- und Münzeffekte.
- Synthetisierte Geräusche, zwei Musikstücke, Atmosphäre.
- Grafikqualität (Niedrig/Mittel/Hoch), Sprache DE/EN, Fenster, Lautstärken.

### Technik
- Nur zwei Autoloads (`GameSession`, `SaveService`); Szenen-Controller statt
  globaler Manager. [p0-system-integration](../p0-system-integration.md)
- Inhalte als Ressourcen in `data/`, Texte in `localization/scrapstead.csv`
  (DE/EN, rund 690 Schlüssel).
- Spielstand v7 mit Migration älterer Versionen und Prüfung beim Laden.
- Werkzeuge: Blender-Modellbau (`tools/blender/`), Screenshot-Rundgang
  (`tools/capture_screens.gd`), Leistungsmessung, Szenen-Generatoren.

## 3. Bewusst noch offen

| Thema | Wo geplant |
|---|---|
| Wirtschaftsbalance über Kette und Aufträge | Phase 4, [gameplay-economy](../gameplay-economy.md) |
| Weitere Mitarbeiterrollen (über Juri und Hanna hinaus) | Phase 4/5, [progression-business-growth](../progression-business-growth.md) |
| Region, Figuren, Betriebe, Geschichten | Phase 5, [regional-businesses-and-services](../regional-businesses-and-services.md) |

## 4. So prüft man den Stand

```powershell
_engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/run_tests.gd
```

```powershell
_engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/e2e_restart.gd -- --phase=play
```

```powershell
_engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/e2e_restart.gd -- --phase=continue
```

Spielanleitung zum Ausprobieren: [playtest-guide](../playtest-guide.md).
