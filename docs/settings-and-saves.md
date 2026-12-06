# Einstellungen, Tasten und Spielstände (Phase 6, T6)

**Auftrag des Nutzers (06.12.2026):** „Bedienkomfort: Einstellungen für
Lautstärke, Grafik und Tastenbelegung prüfen und vervollständigen. Mehrere
Spielstände.“

## Einstellungen

Das Einstellungsfenster gibt es im Hauptmenü und im Pausemenü. Beide nutzen
dieselben Zeilen (`KeyBindingsPanel.add_shared_rows`).

| Zeile | Neu in T6 | Gespeichert als |
|---|---|---|
| Sprache, Grafikqualität, Musik, Geräusche, Kamera usw. | – | wie bisher |
| **Gesamtlautstärke** (über der Musik) | ja | `master_volume` (0–1, Master-Bus) |
| **Tasten** (öffnet die Tastenliste) | ja | `bindings` |

Die Einstellungen liegen in `user://settings.json`, getrennt von den
Spielständen. Beim Laden prüft `GameSession._sanitize_settings` jeden Wert;
Unsinn fällt auf den Standard zurück.

## Tastenliste

Änderbar sind: Laufen (vier Richtungen), Interagieren (E), Ansehen (R),
Ablegen (Q) und Baumodus (B).

- **Ändern:** Zeile anklicken, dann eine Taste drücken. Esc bricht ab.
- **Tauschen:** Gehört die Taste schon einer anderen Aktion aus der Liste,
  tauschen beide.
- **Gesperrt:** Esc, N (Notizen), P, F, F12 und die Umschalttasten, dazu
  jede Taste, die eine andere Aktion schon nutzt, etwa die Bauwerkzeuge (C, M,
  X, L, V) oder die Pfeiltasten. Die Liste sagt dann, warum nicht.
- **Mitlaufen:** Das Drehen im Baumodus folgt der Ansehen-Taste, mit
  Umschalt rückwärts. Die Pfeiltasten laufen immer zusätzlich.
- **Zurücksetzen** stellt die Projekt-Tasten wieder her.
- Gespeichert wird nur, was vom Standard abweicht.
- **Anzeige:** Alle Hinweise zeigen die Taste, wie sie auf der eigenen
  Tastatur heißt, also auch die Tastenzeile im HUD, den Baumodus und den
  Fotomodus.
- **Rückgängig/Wiederholen** (Strg+Z/Strg+Y) gehen nach dem gedruckten
  Buchstaben und passen so auch auf deutschen Tastaturen.

Technik: `scripts/core/KeyBindings.gd` (Prüfen, Tauschen, Anwenden über die
InputMap zur Laufzeit; `project.godot` bleibt unverändert) und
`scripts/ui/KeyBindingsPanel.gd`.

## Spielstände

Es gibt drei Plätze: `user://saves/slot_0.json` bis `slot_2.json`. Ein
Spielstand von vor T6 liegt in `slot_0.json` und bleibt so erhalten.

- **Spielstände** im Hauptmenü zeigt die drei Plätze mit Tag, Jahreszeit,
  Geld, Betriebsstufe und Speicherzeit, zum Laden, Neu-Anfangen und Löschen.
- **Neues Spiel:** Ist schon ein Platz belegt, fragt das Menü nach dem Platz.
  Ein belegter Platz fragt vor dem Überschreiben noch einmal nach.
- **Löschen** fragt immer vorher.
- **Weiterspielen** lädt den zuletzt gespeicherten Platz.
- **Kaputte Dateien** werden als „beschädigt“ angezeigt und lassen sich nicht
  laden. Die anderen Plätze gehen weiter.
- **Alte Spielstände** ohne Kurzbeschreibung laden normal. Als Speicherzeit
  gilt dann die Dateizeit.

Gespielt und gespeichert wird immer auf dem aktiven Platz
(`SaveService.active_slot`, gesetzt von `GameSession.start_new_game(slot)` und
`continue_game(slot)`). Der Hof schreibt beim Speichern eine Kurzbeschreibung
(`summary`: Tag, Credits, Stufe, Jahreszeit; Speicherzeit von `GameSession`).

Technik: `scripts/core/SaveService.gd`, `scripts/core/GameSession.gd`,
`scripts/menu/SaveSlotsPanel.gd`, `scripts/menu/MainMenuController.gd`.

## Tests und Bilder

- `tests/unit/test_key_bindings.gd`: Tasten ändern, tauschen, ablehnen,
  zurücksetzen; Prüfung der Einstellungsdatei; Gesamtlautstärke.
- `tests/integration/test_comfort.gd`: Preiskarte, fehlende Vitrinenstücke,
  Einstellungen im Spiel, Spielstände im Menü, kaputte und alte Spielstände.
- Bilder: `tools/capture_screens.gd --only=comfort`.

## Offen

- Gamepad-Belegung ist nicht änderbar (es gibt keine Gamepad-Steuerung).
- Spielstände lassen sich nicht umbenennen.
