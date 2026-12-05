# Ole, der dritte Mitarbeiter (Autowracks)

Wunsch des Nutzers (30.11.): Jeder Mitarbeiter hat ein Hauptgebiet, weitere
Aufgaben schaltet der Spieler im Mitarbeiterfenster zu.

| Mitarbeiter | Hauptgebiet (`focus`) | Schalter ab Werk |
|---|---|---|
| Juri | Annahme und Fundstellen (`pallet`) | Fundstellen durchsuchen: **an** · Autowracks: aus |
| Hanna | Maschinen (`machines`) | Fundstellen: aus · Autowracks: aus |
| Ole | Autowracks (`wrecks`) | Fundstellen: aus · Autowracks: **an** |

Geräte zerlegen ist bei allen an (wie bisher). Alle Schalter lassen sich
jederzeit umstellen und werden gespeichert.

## Ole

- Gelernter Kfz-Mechaniker, zwanzig Jahre in Kowalskis Werkstatt. Er kommt mit
  den Wracks: Sobald Hanna eingestellt ist und ein Wrackstellplatz steht
  (Stufe 3), wartet er am Tor. Einstellgebühr 60 Cr, Lohn 1 Cr pro verkauftem
  Teil wie die anderen.
- Geschickt mit Werkzeug (Zeitfaktor 0,8): Er schraubt schneller als Juri und
  Hanna.
- Hauptgebiet: Hat er die Hände frei, geht er zuerst an ein Wrack. Ist die
  Teilematte voll, räumt er sie zuerst ab (Teile auf der Matte haben bei ihm
  Vorrang). Sind die Wracks fertig, hilft er überall mit.
- Eigene Sprüche (`staff.ole.*`), eigenes Modell (`assets/models/ole_model.glb`,
  `tools/blender/props_people.py`).

## Technik

- `EmployeeProfile.default_search_stashes` und `default_strip_wrecks`; der
  Fokus `wrecks` in `YardWorker` (`_go_strip_wreck`, `_priority_for`).
- Szene: `scenes/staff/Ole.tscn`, im Hof als `Staff/Ole` mit eigenem Warte- und
  Ruheplatz; Spielstand-Schlüssel `employee3` (optional, Version bleibt 7).
- Tests: `tests/integration/test_third_employee.gd`. Ältere Tests, die genaue
  Erlöse zählen, schalten Juris Fundstellen-Schalter vor dem Einstellen aus.
