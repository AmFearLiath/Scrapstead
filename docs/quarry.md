# Die Kiesgrube zum Hingehen (Phase 6, T7)

**Auftrag des Nutzers (05.12.2026):** „Die Kiesgrube als begehbarer
Spezialstandort.“ Leitplanke aus dem [Produktionsfahrplan](production-scope-and-roadmap.md):
höchstens ein begehbarer Spezialstandort, kein zweiter Betrieb.

Die alte Kiesgrube von Brandt liegt westlich vom Fluss. Bisher fuhr nur das
Personal mit dem Pritschenwagen hin ([Region](region.md)). Jetzt fährt man
auch selbst hin, läuft durch die Grube, gräbt Schrott aus dem Kies und baut
die drei alten Maschinen des Werks ab. Beim Heimfahren kommt alles mit.

## Hin und zurück

- **Hinfahren:** Am Pritschenwagen vor dem Tor E halten: „Zur Kiesgrube
  fahren“. Das geht, sobald die Kiesgrube auf Walts Karte steht (Betriebsstufe 3
  mit Pritschenwagen), der Wagen nicht mit jemandem unterwegs ist und es vor
  18:00 Uhr ist.
- **Die Fahrt** dauert 40 Spielminuten pro Strecke. Der Bildschirm blendet
  kurz ab („Die Kiesgrube“).
- **Heimfahren:** Am Pritschenwagen in der Grube E halten. Alles, was dann in
  der Grube auf dem Boden liegt, wird aufgeladen und landet auf der
  Lieferpalette im Hof. Der Tragekorb bleibt, wie er ist.
- **Schluss um 20:30 Uhr:** Ist man dann noch in der Grube, geht es
  automatisch nach Hause, mit allem, was herumliegt.
- Solange man in der Grube ist, steht der Pritschenwagen nicht im Hof: Keine
  Bergungsfahrt, und gebaut wird in der Grube nicht.
- Ein Besuch zählt für die Kreisausschreibung als Fahrt zur Kiesgrube.

## In der Grube

Der Boden liegt tief, hinten (Norden und Osten) stehen hohe Kieswände in zwei
Stufen mit Kiefern oben, vorn (Süden und Westen) nur ein flacher Wall, damit
die Kamera frei sieht. Dazu gibt es den Teich in der Ecke, Felsbrocken, alte
Reifen und Fässer, die Waagehütte „Kieswerk Brandt“ und die Zufahrt.

| Was | Wie | Bringt |
|---|---|---|
| **5 Kieshaufen** | E 2 Sekunden halten | 3–4 Teile: meist Stahlträger und Schredderstahl, dazu Kupferrohr, Drahtrolle, rostige Schrauben, selten eine Batterie oder eine verschlossene Kiste. Danach 2 Tage leer. |
| **Alter Bagger** | E 3 Sekunden je Teil | Schaufel, Stiel, Ausleger, Kabine, Oberwagen (5 Teile mit zusammen 19 Stücken, u. a. 8 Stahlträger, Batterie) |
| **Siebanlage** | E 3 Sekunden je Teil | Trichter, Siebdeck, Förderband, Motor (4 Teile mit 19 Stücken, u. a. 5 Stahlträger, Elektronik, Kupfer) |
| **Alter Muldenkipper** | E 3 Sekunden je Teil | Mulde, Kabine, Motorblock, Räder (4 Teile mit 17 Stücken, u. a. 3 Stahlträger, 4 Alufelgen) |
| **Kalle** | Ansprechen | Ist das Kieswerk dein Außenstandort ([Außenstandorte](outposts.md)), steht Kalle vor der Hütte und gibt sein Lager heraus. |

- Gefundenes fällt neben den Haufen oder die Maschine auf den Boden. Man kann
  es in den Korb nehmen oder liegen lassen, heim kommt es so oder so.
- Die Maschinen werden mit jedem Teil kleiner. Am Ende bleibt nur das Gerippe
  (Raupen, Gestell, Fahrgestell). Sie wachsen nicht nach. Sind alle 13 Teile
  geborgen, gibt es die Auszeichnung „Grube geräumt“ und ein Albumfoto.
- Die Angestellten holen nichts aus der Grube, sie bleiben im Hof.

## Hinweise im Spiel

- **Notizen:** „Selbst zur Kiesgrube fahren (E am Pritschenwagen)“, solange
  man noch nie dort war; in der Grube „Kiesgrube: 5 Haufen mit Schrott,
  noch 13 Maschinenteile. Heim geht es mit dem Pritschenwagen.“
- **R** an Haufen, Maschinen, Kalle und Wagen erklärt, was geht.
- **Statistikbuch** (Seite Tal): Besuche in der Kiesgrube, Maschinenteile
  geborgen.

## Technik

- `scripts/world/Quarry.gd` (RefCounted): Haufen (Lage, Beute, Wartezeit),
  Maschinen (Teile in Reihenfolge), Besuche, Spielstand-Block `quarry`.
- `scripts/world/QuarrySite.gd` (Node3D): baut die Grube einmal, beim ersten
  Besuch, weit weg vom Hof in derselben Szene (`ORIGIN` = (0, 0, 320)).
  Boden mit dem Sand-Shader des Hofs, dessen Masken auf die Grube verschoben
  sind; Wetter und Laub übernimmt `sync_weather()`.
- `scripts/world/QuarrySpot.gd`: eine Interactable-Klasse für alles in der
  Grube (Callables); große Dinge haben eine Reichweite über ihre Grundfläche.
- Controller-Abschnitt „The walkable gravel pit“: Fahrt hin und zurück mit
  Abblende, Funde auf dem Boden (`yard_stashes.spawn_found`), Heimladung auf
  die Lieferpalette, Schluss um 20:30 Uhr, Notizen.
- Speichern in der Grube: Beim Laden steht man im Hof, und was in der Grube
  lag, liegt auf der Palette.
- `YardClock.skip(minutes)`: lässt Zeit am Stück vergehen (die Fahrt).
- Modelle: `tools/blender/props_quarry.py` (Bagger, Siebanlage,
  Muldenkipper, Kieshaufen, Waagehütte, Kalle).
- Entwicklerwerkzeuge: „Zur Kiesgrube“, „Heimfahren“.
- Tests: `tests/integration/test_quarry.gd`. Bilder:
  `tools/capture_screens.gd --only=quarry` (82a–82k).

## Balance (T8)

Nach dem [Wirtschaftsbericht](balance-report.md): Alle fünf Haufen bringen
gepresst etwa 210 Cr, alle Maschinen einmalig etwa 600 Cr. Mit Fahrt
(1,5 Spielminuten) ist ein Besuch nur für die Haufen etwa 67 Cr pro
Spielminute wert, der erste Besuch mit allen Maschinen etwa 95. Das liegt bei
dem, was ein Hof ab Stufe 3 verdient, und der Hof arbeitet währenddessen
weiter. Gerechnet, nicht angespielt.

## Offen

- Beute und Zeiten sind gerechnet, nicht angespielt.
- Keine eigene Musik und keine eigenen Geräusche in der Grube.
- Wetter: Boden und Laub folgen dem Hof; Regentropfen und Nebel sind an den
  Hof gebunden.
