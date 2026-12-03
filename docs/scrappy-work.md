# Scrappy S5: der heimliche Star

Wunsch des Nutzers (03.12.2026): Scrappy soll selbstständiger sein, mitarbeiten,
seine Ladestation ausbauen und dekorieren – „der heimliche Star des Spiels“.
S5 kommt in drei Etappen; dieses Dokument wächst mit.

## Etappe 1: Mitarbeiten

### Drei Modi

E bei Scrappy wechselt reihum:

| Modus | Was er tut |
|---|---|
| **Begleiten** | wie bisher: folgt dir, sieht sich um, eigene kleine Tätigkeiten in der Nähe |
| **Mitarbeiten** | bleibt im Hof und sucht sich selbst kleine Jobs (siehe unten) |
| **Freizeit** | sein eigenes Leben ohne Leine: Turm, Lieblingsplätze, Besuche, Laden |

Der Modus wird gespeichert; ältere Spielstände starten mit „Begleiten“ (oder
„Freizeit“, wenn er warten sollte).

### Jobs

Etwa jede Sekunde schaut er, was zu tun ist – in dieser Reihenfolge. Was er
kann, hängt an seinen Teilen (der Spieler ändert, was Scrappy kann, nie wer er
ist):

| Job | Braucht | Was passiert |
|---|---|---|
| **Maschinenwart** | – | Eine Maschine mit voller Ablage: Er fährt hin, ein großes „!“ erscheint, er meldet es. Mit Platz in seinem Körper nimmt er die fertigen Teile mit. Dieselbe Maschine meldet er höchstens einmal pro Minute. |
| **Kurier** | Ladung im Körper | Bringt sie zu einer Maschine, die sie nimmt (Verarbeiten zuerst), sonst zu einer Ballenpalette, in die Sammelmulde oder in ein Lager. |
| **Schrauber** | Schraubschlüsselarm oder Werkzeugkasten | Schraubt ein Teil von einem Wrack ab (langsamer als Ole), nur an Wracks, an denen gerade niemand arbeitet. |
| **Sammler** | Körper mit Platz | Hebt ein kleines loses Teil im Hof auf. |
| **Handlanger** | – | Stellt sich zu einem Mitarbeiter, der gerade arbeitet, und hält Teile: der arbeitet 20 % schneller. |

**Schutzregeln** wie beim Magnetarm: nichts von der Abladepalette (Juris
Arbeit), nichts, was ein Mitarbeiter gerade holt, keine Fundstücke oder
verschlossenen Kisten, nichts von Maschinenablagen außer als Maschinenwart.
Kommt er an eine Maschine nicht heran, reicht er nach ein paar Sekunden hinüber,
statt festzustecken.

### Erfahrung und Titel

Jeder erledigte Job zählt. Nach 10, 40 und 120 Jobs einer Art steigt er auf:
Lehrling → Geselle → Meister → Großmeister (z. B. „Meister Schrauber“). Pro
Stufe arbeitet er 10 % schneller. Beim Aufstieg hüpft er und es gibt eine
Meldung; R bei Scrappy zeigt seine Titel.

### Technik

- `ScrappyController`: `mode`, `set_mode()`, `cycle_mode()`, Zustand `WAIT` mit
  `_update_own_time()` (Jobs oder Freizeit), `jobs_provider`, Jobs als
  Tätigkeiten `job_<art>`.
- `ScrappyJobs` (`scripts/scrappy/ScrappyJobs.gd`): Auswahl, Wirkung
  (`finish`), Erfahrung (gespeichert unter `scrappy.jobs`).
- Szene: `_on_scrappy_job_done`, Zeiger `_scrappy_point_at`, Handlanger-Faktor
  in `_work_factor_at`.
- Tests: `tests/integration/test_scrappy_work.gd`.

## Etappe 2: Scrappys Ecke

### Kronkorken

Scrappy hat sein eigenes Geld: Kronkorken. Er findet sie wie bisher beim
Herumstöbern (mit Radio in der Ecke etwas öfter), bekommt für jeden vierten
erledigten Job einen und für jedes Geschenk zwei. Sein Kronkorkenturm bleibt;
gibt er Kronkorken aus, schrumpft der Turm mit.

### Die Ecke an der Ladestation

Steht eine Ladestation und hat er genug Kronkorken, baut er in seiner Freizeit
(oder wenn er wartet) selbst die nächste Stufe – der Spieler muss nichts tun:

| Stufe | Kosten | Was | Wirkung |
|---|---|---|---|
| 1 | 5 | Pultdach mit Schild | lädt 50 % schneller |
| 2 | 8 | Regal für Schätze | Geschenke stehen darauf |
| 3 | 12 | Lichterkette | Stimmung |
| 4 | 18 | Hocker und Radio | findet öfter Kronkorken |
| 5 | 25 | Hängematte | verbraucht 20 % weniger Energie |
| 6 | 35 | Reifen-Blumenkästen | Stimmung |
| 7 | 50 | Autositz-Sofa | Stimmung (Gäste willkommen) |

Jede fertige Stufe gibt eine Meldung, einen eigenen Spruch und einen
Tagebucheintrag. Eine neu gebaute Ladestation zeigt zuerst nur das Pad.

### Geschenke

Ein Fundstück (Kategorie „collectible“) im Korb: E bei Scrappy heißt dann
„Schenken“. Er stellt es ins Regal (höchstens 6 sichtbar), freut sich und
bekommt zwei Kronkorken. Geschenkte Fundstücke sind aus dem Spiel (nicht mehr
verkaufbar) – das ist die Wahl des Spielers. Bisher gibt es nur die Messingfigur;
weitere Fundstücke kommen mit dem Raritätenkabinett (Phase 5).

### Technik

- `ScrappyLife`: `corner_stage`, `gifts`, `CORNER_COSTS`, `CORNER_KEYS`,
  `can_build_corner()`, `build_corner_stage()`, `add_caps()`, `add_gift()`,
  Tätigkeit `corner`; gespeichert als `corner` und `gifts`.
- `ScrappyCharger.set_corner()` schaltet die Stufen des Modells
  `scrappy_corner.glb` (Blender: `build_corner` in
  `tools/blender/props_scrappy.py`) und stellt die Geschenke ins Regal.
- `ScrappyInteraction`: Aktion `ui.action.scrappy_gift`.
- Tests: `tests/integration/test_scrappy_corner.gd`.
