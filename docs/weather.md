# Wetter und Jahreszeiten (Phase 6, T3)

**Stand:** 06.12.2026 · Bezug: [Fahrplan Phase 6](status/fahrplan.md),
[Tagesrhythmus](day-rhythm.md), [Grafik](graphics.md)

Wetter ist zuerst Stimmung. Es macht den Hof lebendiger und jeden Tag ein
wenig anders, bestraft aber nie: Nichts geht kaputt, niemand arbeitet
langsamer, keine Ware verliert an Wert. Die wenigen Spielwirkungen sind kleine
Boni.

## Jahreszeiten

Eine Jahreszeit dauert eine Spielwoche: Tag 1–7 Frühling, 8–14 Sommer, 15–21
Herbst, 22–28 Winter, dann wieder Frühling. Am ersten Tag einer neuen
Jahreszeit sagt eine Meldung Bescheid.

| Jahreszeit | Wetter (Gewichte) | Bild | Preisbonus |
|---|---|---|---|
| Frühling | klar 5 · Regen 3 · Nebel 2 | frisches Grün, Blütenblätter in der Luft | Aluminium +8 % (Fahrräder, Gartenmöbel) |
| Sommer | klar 8 · Regen 2 | die Wiesen werden über die Woche gelb und trocken | Sammlerstücke +8 % (Ausflügler) |
| Herbst | klar 4 · Regen 3 · Nebel 3 | Büsche und Laubbäume orange und rot, goldene Wiesen, fallendes Laub, Blätter auf dem Boden (mehr mit jedem Herbsttag) | Stahl +8 % (Heizöfen) |
| Winter | klar 4 · Schnee 4 · Nebel 2 | Schneedecke auf Boden und Dächern (wächst mit den Wintertagen), bereifte Bäume, an Schneetagen Flocken | Elektronik +8 % (Bastelwinter) |

Kiefern bleiben im Herbst grün. Der Bonus steht wie jeder Tagesfaktor auf der
Preistafel.

## Tageswetter

Jeden Morgen wird das Wetter aus den Gewichten der Jahreszeit gewürfelt. Tag 1
ist immer klar, an Gewittertagen (Wochenereignis, [Tagesrhythmus](day-rhythm.md))
gibt es kein weiteres Wetter.

- **Regen:** ein Schauer von 2½ bis 5½ Stunden, Beginn zwischen 8 und 15 Uhr.
  Leute räumen bei Regen ihre Keller auf: alte Geräte bringen an Regentagen
  10 % mehr.
- **Nebel:** liegt morgens über dem Hof und hebt sich bis halb elf. Nur
  Stimmung.
- **Schnee (Winter):** Flocken für ein paar Stunden. Die Schneedecke liegt im
  ganzen Winter und wächst mit den Wintertagen.

Die Morgenmeldung nennt das Wetter des Tages, der Notizzettel Jahreszeit und
Wetter („Herbst · Regen ab etwa 11 Uhr“).

## So sieht es aus

![Regen, Herbstlaub, Schnee und Morgennebel](images/weather_seasons.jpg)

Bilder: `capture_screens.gd -- --only=look --view=look_1` (Ansichten
`look_14_spring` bis `look_21_winter_evening`).

- **Regen:** Der Himmel wird grau, die Sonne schwach, Schatten verblassen
  (`DayLighting.overcast`). Feine Regenstreifen und kleine Spritzer am Boden
  um die Spielfigur. Der Boden wird dunkler und glänzt leicht; in Mulden
  bilden sich Pfützen (rund 8 % des Bodens, wenn er durchnässt ist), auf den
  Pfützen ziehen Regenringe, Bach und Teich werden unruhig. Durchnässt ist der Boden
  nach etwa einer halben Minute Regen; danach trocknet er in gut fünf Minuten
  wieder ab. Der Wind frischt auf.
- **Nebel:** eine Dunstschicht bis auf Kopfhöhe über Hof und Tal, die
  Gebäude bleiben lesbar. Fast windstill.
- **Schnee:** bläulich-weiße Schneedecke mit Verwehungen; auf Kieswegen und
  festgetretenen Stellen weniger, dort schaut grauer Matsch durch. Gras biegt
  sich unter dem Schnee. Auf Dächern und Containern liegt Schnee, Leute und
  Maschinen bleiben frei (er liegt nur oberhalb von 1,95 m).
- **Herbstlaub:** einzelne Blätter in Orange, Rot, Gelb und Braun, in zwei
  Lagen und in Haufen, auf Wegen weniger; dazu Blätter, die um die Spielfigur
  durch die Luft treiben.

## Regenjacken

Bei Regen und Schnee und den ganzen Winter über tragen die Angestellten und
die Spielfigur eine senfgelbe Regenjacke mit Kapuze. Ein einziges Modell
(`assets/models/rain_jacket.glb`, gebaut von `tools/blender/props_weather.py`)
wird an die Gelenkgruppen gehängt (Rumpf, beide Arme) und an Rumpf und Arme
der Person angepasst. Die Animation läuft unverändert weiter.

## Technik

- `scripts/world/YardWeather.gd` (RefCounted): Jahreszeit aus dem Tag,
  `plan_day`, Schauer- und Nebelzeiten, `get_overcast`, `wants_jackets`,
  `get_price_bonus`, Spielstand-Block `weather`.
- `scripts/world/WeatherFx.gd`: `season_look` (Farben und Mengen je
  Jahreszeit und Wochentag), Regenjacke an/aus (`dress`), Schneefall, Laub und
  Blüten (`make_snow`, `make_drift`), Regenspritzer (`make_rain_splashes`),
  Dachschnee als Decal (`make_roof_snow`).
- `Landscape.set_season(meadow, leaves, snow, fallen)`,
  `set_wetness(wetness, raining)`, `set_wind`; `reset_weather` beim Verlassen
  des Hofs, weil die Materialien geteilt sind (das Hauptmenü zeigt dasselbe
  Tal).
- Shader: `terrain.gdshader` (`wetness`, `raining`, `leaves`, `snow`),
  `grass.gdshader` (`season`, `snow`), `foliage.gdshader` (`season`),
  `water.gdshader` (`rain`).
- `DayLighting`: `overcast` (0..1) dämpft Sonne und Belichtung, lässt Schatten
  verblassen und färbt Himmel und Spiegelungen grau; `fog` (0..1) hebt die
  Dunstschicht des Atmosphären-Shaders an.
- Controller-Abschnitt „Weather“: Der Morgen würfelt das Wetter, setzt
  Preisboni, meldet Jahreszeit und Wetter; jedes Bild aktualisiert Regen,
  Schnee, Nebel und Nässe, einmal pro Sekunde Jacken, Jahreszeitenbild, Wind
  und Dachschnee. `get_ground_cover()` meldet „autumn“ oder „winter“, solange
  Laub oder Schnee liegt.
- Entwicklerwerkzeuge (F12, Gruppe „Wetter“): Regen, Nebel, Schnee, Klar,
  Nächste Jahreszeit ([dev-tools](dev-tools.md)).
- Tests: `tests/unit/test_weather.gd`, `tests/integration/test_weather_yard.gd`,
  `test_dev_tools.gd` (Wetter-Knöpfe).
