# Zweite Mitarbeiterin: Hanna, die Maschinenwartin

**Stand:** 29.11.2026 · Phase 4, [Fahrplan](status/fahrplan.md) Schritt 4 ·
Bezug: [Erster Mitarbeiter](first-employee.md), [Verarbeitungskette](processing-chain.md)

## Idee

Hanna war dreißig Jahre Schichtleiterin in der Dosenfabrik, aus der die
Schrottpresse stammt. Sie erkennt „die alte Dame“ sofort und bietet ihre Hilfe
an. Sobald sie eingestellt ist, **teilen sich Juri und Hanna die Arbeit**:
Juri kümmert sich am liebsten um die Palette, Hanna um die Maschinen. Wo es
brennt, helfen beide.

## Ablauf

1. **Ankunft:** Hanna erscheint an ihrem eigenen Platz am Tor, sobald
   Juri eingestellt ist **und** mindestens eine Schrottpresse steht. Lieferungen
   zählen bei ihr nicht.
2. **Einstellen:** wie bei Juri über das Personalfenster (Handgeld 25 Cr,
   1 Cr Lohn pro verkauftem Teil). Pause, Weiterarbeiten und Entlassen
   funktionieren genauso.
3. **Arbeit:** Hanna kann alles, was Juri kann: Palette räumen, Maschinen
   füttern, Ballen holen und verkaufen, zerlegen, Fundstellen durchsuchen und
   die Werkzeuge benutzen. Sie ist etwas langsamer zu Fuß (2,2 statt 2,4 m/s)
   und greift etwas langsamer zu (0,7 statt 0,6 s). Mit Werkzeug ist sie dafür
   deutlich geübter: Faktor 1,1 statt Juris 1,5.

## Arbeitsteilung

Beide Mitarbeiter nutzen eine gemeinsame Liste: wer gerade woran arbeitet
(`scripts/world/WorkClaims.gd`).

- **Teile:** Ein Teil, das einer holt, rührt der andere nicht an.
- **Fundstellen:** Eine Fundstelle durchsucht immer nur einer.
- **Werkzeuge:** Es gibt jedes Werkzeug (Handkarren, Brechstange,
  Flaschenzug) nur einmal. Wer es hat, hält es, bis er fertig ist. Der andere
  sucht sich so lange Arbeit, die ohne dieses Werkzeug geht. Das Werkzeug am
  Ständer ist nur sichtbar, solange es niemand in der Hand hat.
- **Vorlieben** (nur wenn beide eingestellt sind, Feld `focus` im Profil):
  - Juri (`pallet`) nimmt zuerst lose Teile von Palette und Hof.
  - Hanna (`machines`) nimmt zuerst fertige Ballen und Maschinenausgaben.
  - Gibt es für einen nichts von seiner Vorliebe, nimmt er das andere.

Ist nur einer eingestellt, macht er alles wie bisher: fertige Ballen zuerst,
damit die Pressen nicht verstopfen.

## Technik

- Profil: `data/employees/hanna.tres` mit den neuen Feldern `focus`,
  `requires_hired` und `requires_placed` (`scripts/data/EmployeeProfile.gd`).
- Szene: `scenes/staff/Hanna.tscn` (gleiche Logik wie Juri, eigenes Modell
  `hanna_model.glb` aus `tools/blender/props_people.py`). Im Hof liegt sie unter
  `Staff/Hanna` mit eigenem Warte- und Ruheplatz. Die Wege und
  Werkzeugplätze teilt sie mit Juri.
- Der Hof-Controller kennt alle Mitarbeiter über `get_staff()`. Jeder hat eine
  eigene Sprechblase. Die Ankunftsbedingungen prüft er beim Einstellen, beim
  Bauen und bei jeder Anwesenheitsänderung (`_check_staff_arrivals()`).
- Spielstand: zusätzlicher optionaler Block `employee2`, gleiches Format wie
  `employee`. Die Spielstandversion bleibt 7; alte Spielstände laden ohne
  Hanna.
- Texte: `staff.hanna.*` (DE/EN).

## Tests

`tests/integration/test_second_employee.gd`:

- Profil und alle Texte sind vorhanden.
- Hanna erscheint erst mit Juri und einer Presse.
- Beide arbeiten, aber nie am selben Teil.
- Die Brechstange ist nie in zwei Händen, und der Ständer zeigt sie nur, wenn
  sie frei ist.
- Beide überstehen Speichern und Laden, auch Hannas Pause.
