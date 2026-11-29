# Windows-Version bauen und prüfen

**Stand:** 29.11.2026

## Bauen

Die Exportvorlage „Windows Desktop“ (`export_presets.cfg`) liegt nur lokal und
ist nicht im Repository. Als Laufzeit nutzt sie dieselbe Godot-4.7.2-Datei wie
die Entwicklung (`_engine/Godot_v4.7.2-stable_win64.exe`). Damit laufen
Entwicklung und Spielversion auf derselben Engine.

```powershell
_engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/Scrapstead-<Datum>/Scrapstead.exe
```

Ergebnis: `Scrapstead.exe` und `Scrapstead.pck`. Beide Dateien gehören in
denselben Ordner, und dieser Ordner wird als ZIP weitergegeben.

## Prüfen: das exportierte Paket gegen die Tests

Das Paket enthält die Tests mit. Darum lässt sich die komplette Testreihe
**im exportierten Spiel** ausführen. Sie nutzt dann genau die gepackten
Szenen, Modelle, Texte und Daten. Der Testläufer findet Skripte auch in
ihrer gepackten Form (`.gd.remap`, `.gdc`).

Im Ordner der exportierten Version:

```powershell
.\Scrapstead.exe --headless -s res://tests/run_tests.gd
```

```powershell
.\Scrapstead.exe --headless -s res://tests/e2e_restart.gd -- --phase=play
```

```powershell
.\Scrapstead.exe --headless -s res://tests/e2e_restart.gd -- --phase=continue
```

Dazu kommt der Screenshot-Rundgang. Seine Bilder lassen sich mit denen aus
der Entwicklung vergleichen:

```powershell
.\Scrapstead.exe -s res://tools/capture_screens.gd -- --out=F:/Scrapstead/tests/_output/screens_export
```

Tests, Neustart-Test und Rundgang nutzen eigene Speicherordner
(`user://test_run`, `user://e2e_run`, `user://capture_run`). Der echte
Spielstand bleibt unberührt.

Zwei Tests prüfen die Quelltabelle `localization/scrapstead.csv`: Sind alle
Schlüssel doppelt übersetzt, und stimmen die Platzhalter überein? Diese
Tabelle packt Godot nicht ins Paket, es liefert nur die importierten
Übersetzungen aus. Im Paket melden sich die beiden Tests darum als `[SKIP]`,
nicht als bestanden. Dass die Übersetzungen im Paket ankommen, prüfen andere
Tests, zum Beispiel alle Texte der Mitarbeiter auf Deutsch und Englisch.

## Hinweise

- Die Warnung „Invalid version number 0.1.0-p1“ beim Export ist harmlos. Sie
  betrifft nur die Dateiinfo der EXE.
- Spielstände und Einstellungen liegen unter `user://` und werden nicht
  mitgeliefert.
