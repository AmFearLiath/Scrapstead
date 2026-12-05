# Fremde Assets und Lizenzen

Alles, was nicht im Projekt selbst entsteht, wird hier mit Quelle und Lizenz
geführt. Regeln: nur CC0 oder CC-BY (mit Namensnennung hier und im Spiel),
keine Marken (Automarken, Logos), Lizenz vor dem Einbau prüfen. Heruntergeladene
Pakete liegen lokal in `_downloads/` und werden nie committet.

| Asset | Autor | Quelle | Lizenz | Verwendung |
|---|---|---|---|---|
| Car, Car (2), SUV, Sports Car | Quaternius | [City Pack](https://poly.pizza/bundle/City-Pack-kJqRAIGsw0) auf poly.pizza | CC0 1.0 | Ausgangsmodelle der Schrottautos `scrap_car_a`–`d` (`tools/blender/props_scrapcars.py`, Quellen in `tools/blender/sources/quaternius/`) |
| Dead Tree (3 Varianten), Rock Medium (2 Varianten) | Quaternius | [Stylized Nature MegaKit](https://poly.pizza/bundle/Stylized-Nature-MegaKit-T34GZFA0fm) auf poly.pizza | CC0 1.0 | Tote Bäume und Felsen `nature_*` im Stil 2 (`tools/blender/props_nature.py`), auf Krulls Brache und in der Kulisse |
| Bäume (normal, Kiefer, verdreht, tot), Büsche, Farne, Pflanzen, Gräser, Blumen, Klee, Pilze, Kiesel, Steine, Felsen und ihre 15 Texturen | Quaternius | [Stylized Nature MegaKit](https://poly.pizza/bundle/Stylized-Nature-MegaKit-T34GZFA0fm) auf poly.pizza | CC0 1.0 | Wald, Wiesen und Ufer im Tal (`assets/nature/`, importiert mit `tools/import_nature.gd`, verkleinerte Texturen; [Grafik](graphics.md)) |

In den City Packs sind viele Modelle CC-BY (u. a. Mülltonne, Pylon,
Stromkasten) und bräuchten Namensnennung; Markenautos werden nicht
verwendet. Selbst erzeugt und damit ohne fremde Lizenz: Gelände, Masken und
Rauschtexturen (`tools/make_scenery.py`, `tools/bake_noise.gd`) sowie alle
Shader.
