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
