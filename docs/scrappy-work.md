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
seltene Fundstücke für Walts Vitrine bekommt er erst, wenn sie dort schon
stehen ([Raritätenkabinett](curiosities.md)).

### Technik

- `ScrappyLife`: `corner_stage`, `gifts`, `CORNER_COSTS`, `CORNER_KEYS`,
  `can_build_corner()`, `build_corner_stage()`, `add_caps()`, `add_gift()`,
  Tätigkeit `corner`; gespeichert als `corner` und `gifts`.
- `ScrappyCharger.set_corner()` schaltet die Stufen des Modells
  `scrappy_corner.glb` (Blender: `build_corner` in
  `tools/blender/props_scrappy.py`) und stellt die Geschenke ins Regal.
- `ScrappyInteraction`: Aktion `ui.action.scrappy_gift`.
- Tests: `tests/integration/test_scrappy_corner.gd`.

## Etappe 3: Projekte, Tagesablauf, Launen, Wünsche

Alles hier ist freiwillig und gibt nur etwas zurück – nichts bestraft den
Spieler.

### Projekte

Neben Walts Werkbank (hinter seinem Kronkorkenturm) baut Scrappy nacheinander
drei Projekte, jedes in sichtbaren Phasen (`scrappy_projects.glb`):

| Projekt | Phasen (Teile je Phase) |
|---|---|
| Vogelhaus | 2 Holzreste · 2 rostige Schrauben · 1 leere Dose |
| Seifenkiste | 3 Holzreste · 2 Alufelgen · 1 Kupferrohr · 1 Kabelrolle |
| Bolt, der Schrotthund | 2 Dosen · 3 Schrauben · 1 Kabelrolle · 1 kaputter Toaster · 1 Elektronikteile |

Die Teile der aktuellen Phase sind sein Wunsch; er steht auf dem Notizzettel.
Man legt sie einfach neben ihn (Q) – er nimmt sie im Umkreis von 2 m an sich.
Teile in seinem Körper (Ladung) nimmt er auch. Nichts von der Abladepalette,
nichts aus Maschinenablagen, nichts, was ein Mitarbeiter gerade holt. Hat er
alles, bastelt er in seiner Freizeit 10 s an der Phase. Ein fertiges Projekt
gibt eine Meldung, einen Spruch, einen Tagebucheintrag – und er tanzt. Bolt
verlässt danach seine Kiste und trottet Scrappy überallhin hinterher
(`scrappy_bolt.glb`, wedelt mit dem Schwanz).

### Kleine Wünsche

Etwa alle 7–12 Minuten (der erste nach 4) wünscht er sich etwas:

- **In seiner Ecke vorbeischauen** (nur mit Ladestation): auf 2,5 m heran.
- **Mitkommen**: zwei Minuten im Modus „Begleiten“.
- **Neue Lackierung** (nur mit mindestens zwei Lacken): eine andere anlegen.

Erfüllt: 3 Kronkorken, Freude, Tagebuch. Nach 10 Minuten verfällt ein Wunsch
still.

### Tagesablauf

Bis Phase 2 (Tagesrhythmus) eine echte Uhr bringt, hängt der Ablauf an
Ereignissen:

- **Guten Morgen**: Beim Fortsetzen eines Spielstands begrüßt er dich.
- **Zeitung** (ab Ecke Stufe 4, Hocker und Radio): Er liest an seiner Ecke –
  verkehrt herum.
- **Nickerchen** (ab Stufe 5, Hängematte, Akku unter 70 %): 18 s Schlaf mit
  „z Z z“, danach +20 % Akku; oft träumt er von Walt (Spruch und Tagebuch).

### Launen ohne Worte

- **Stirnlampe**: Die Farbe zeigt die Laune: warm (zufrieden), orange
  (arbeitet), grün (fröhlich), blau (schmollt), aus (müde/schläft), bunt
  (tanzt).
- **Augen**: kneift sie vor Freude zusammen, halb zu beim Schmollen.
- **Tanzen**: Projekt fertig, Ecke komplett, Aufstieg im Titel, Betriebsstufe
  erreicht, Verkaufsrekord am Tresen.
- **Schmollen**: 15 Minuten nicht beachtet (nicht mit ihm gesprochen, nichts
  geschenkt), schmollt er 40 s, abgewandt. Spricht man ihn an, ist sofort alles
  vergeben. Keine Strafe.

### Technik

- `ScrappyDays` (`scripts/scrappy/ScrappyDays.gd`): Projekte (`wanted`, `take`,
  `build_phase`), Wünsche (`start_wish`), Tagesablauf
  (`extra_activities` für `ScrappyLife.choose_activity`), Launen (`get_mood`,
  `dance`, `notice`, `note_sale`); gespeichert unter `scrappy.days`.
- `ScrappyAnimator`: Stirnlampe `MoodLamp`, Zeitung, „Zzz“, Augen, Tanzen und
  Abwenden.
- Szene: `_setup_scrappy_days`, `_sync_scrappy_projects`, `_update_bolt`,
  `_on_scrappy_days_event`; Notizzeilen über `StoryDirector.extra_notes_provider`.
- Tests: `tests/integration/test_scrappy_days.gd`.
