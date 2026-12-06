# Wirtschaftsbericht

Erzeugt von `tools/balance_report.gd` aus den Spieldaten (nur lesen). Alle Raten
in Credits pro **Spielminute**, nachhaltig (Nachschub begrenzt), ohne Laufwege.
„Gepresst“ heißt: als Anteil am Ballenpreis verkauft.
Entscheidungen dazu stehen im [Entscheidungsprotokoll](decision-log.md).

## Teile und Ballen

| Ballen | Teile | Ø Teilwert | Teile-Summe | Ballen | Aufpreis |
|---|---|---|---|---|---|
| bale_steel | 6 | 2.5 | 15.0 | 22 | +47 % |
| bale_copper | 4 | 7.3 | 29.0 | 40 | +38 % |
| bale_aluminium | 4 | 6.0 | 24.0 | 34 | +42 % |
| bale_wood | 6 | 2.0 | 12.0 | 17 | +42 % |

## Einmalig: Startgelände

- Lose Teile im Hof (nach `object_id`): { "scrap_rusted_bolt": 6, "scrap_empty_can": 5, "scrap_wire_coil": 4, "scrap_copper_pipe": 1, "scrap_wood_offcut": 1, "bulk_metal_beam": 1, "device_broken_radio": 4, "sealed_crate": 0 }
- Wert: **148 Cr** direkt, 193 Cr gepresst
- Walts Nagelhaufen (Magnet, Startfüllung 45 Teile): 117 Cr

## Quellen (nachhaltig)

| Quelle | Teile/min | direkt Cr/min | gepresst Cr/min |
|---|---|---|---|
| deliveries | 1.21 | 6.62 | 9.29 |
| magnet | 3.00 | 7.80 | 11.00 |
| magnet_strong | 4.80 | 12.48 | 17.60 |
| stash:tyres | 0.30 | 1.33 | 1.91 |
| stash:car_wreck (crowbar) | 0.25 | 2.11 | 2.74 |
| stash:shelf | 0.25 | 1.50 | 2.05 |
| stash:crates_open | 0.25 | 0.69 | 1.04 |
| stash:crates_nailed (crowbar) | 0.29 | 2.04 | 2.68 |
| stash:barrels | 0.30 | 0.96 | 1.56 |
| stash:scrap_pile | 0.38 | 1.24 | 1.76 |
| stash:scrap_heap_large | 0.63 | 3.14 | 4.48 |
| stash:scrap_heap_small | 0.38 | 1.25 | 1.77 |
| stash:engine_block (hoist) | 0.25 | 1.50 | 2.05 |
| stash:container (crowbar) | 0.25 | 2.79 | 3.49 |
| stash:pallets | 0.30 | 0.66 | 0.90 |
| stash:krulls_wreck (crowbar) | 0.25 | 2.00 | 2.61 |
| stash:krulls_heap | 0.63 | 2.54 | 3.67 |
| stash:tyre_tower | 0.30 | 1.45 | 2.01 |
| wreck_bay (towed) | 1.60 | 13.00 | 17.00 |
| wreck_bay + car_press | 1.80 | 21.60 | 25.60 |
| **alle Fundstellen** | | 25.20 | 34.70 |

## Typische Aufbauten

| Aufbau | Cr/min |
|---|---|
| Lieferungen, von Hand verkauft | 6.6 |
| + Fundstellen ohne Werkzeug | 21.4 |
| + alle Fundstellen (Werkzeuge) | 31.8 |
| + Magnet | 39.6 |
| + starker Magnet | 44.3 |
| + Presse(n), alles gepresst | 61.6 |

Juri bekommt 1 Cr Lohn pro verkauftem Stück (ein Ballen zählt als ein Stück).

## Aufträge

| Auftrag | Ziel | Warenwert direkt | gepresst | Lohn | Abklingzeit min |
|---|---|---|---|---|---|
| order_pohl_wood_01 | 4× scrap_wood_offcut | 8 | 11 | 14 | 2 |
| order_lotte_bolts_01 | 4× scrap_rusted_bolt | 12 | 15 | 18 | 2 |
| order_krull_cans_01 | 6× scrap_empty_can | 12 | 22 | 26 | 2 |
| order_pohl_copper_pipe_01 | 3× scrap_copper_pipe | 18 | 30 | 36 | 3 |
| order_anon_parts_01 | 2× mat_copper_wire, 2× mat_electronic_parts | 32 | 40 | 46 | 4 |
| order_krull_steel_bale_01 | 2× bale_steel | 44 | 44 | 55 | 3 |
| order_pohl_wood_bale_01 | 2× bale_wood | 34 | 34 | 44 | 3 |
| order_lotte_copper_bale_01 | 1× bale_copper | 40 | 40 | 52 | 4 |
| order_anon_mixed_bales_01 | 1× bale_steel, 1× bale_wood | 39 | 39 | 50 | 5 |
| order_krull_workshop_mix_01 | 2× scrap_wire_coil, 1× bale_copper | 54 | 60 | 70 | 5 |
| order_pohl_bright_copper_01 | 3× mat_bright_copper | 39 | 39 | 48 | 4 |
| order_anon_bright_copper_02 | 6× mat_bright_copper | 78 | 78 | 95 | 8 |
| order_kessler_alu_01 | 2× bale_aluminium | 68 | 68 | 90 | 5 |
| order_anon_car_bale_01 | 3× bale_car | 165 | 165 | 210 | 8 |
| order_krull_battery_01 | 3× car_battery | 27 | 27 | 36 | 5 |
| order_anon_shredded_01 | 20× mat_shredded_steel | 100 | 100 | 130 | 8 |
| order_freight_hartwig_steel | 10× bale_steel | 220 | 220 | 380 | 8 |
| order_freight_lindner_copper | 8× bale_copper | 320 | 320 | 520 | 8 |
| order_freight_ferro_alu | 6× bale_aluminium, 2× bale_car | 314 | 314 | 500 | 8 |
| order_freight_holm_wood | 12× bale_wood | 204 | 204 | 340 | 8 |
| order_freight_hartwig_cars | 4× bale_car, 6× bale_steel | 352 | 352 | 560 | 8 |
| order_freight_nordpark_mixed | 4× bale_steel, 4× bale_copper, 4× bale_wood | 316 | 316 | 520 | 8 |
| story_krull_1 | 3× scrap_wire_coil | 21 | 30 | 38 | 0 |
| story_krull_2 | 1× bulk_metal_beam | 20 | 20 | 26 | 0 |
| story_krull_3 | 2× mat_electronic_parts | 16 | 20 | 26 | 0 |
| story_pohl_1 | 3× scrap_copper_pipe | 18 | 30 | 38 | 0 |
| story_pohl_2 | 1× bale_copper | 40 | 40 | 50 | 0 |
| story_pohl_3 | 2× scrap_alu_rim | 12 | 17 | 15 | 0 |
| story_lotte_1 | 5× scrap_empty_can | 10 | 18 | 23 | 0 |
| story_lotte_2 | 1× device_broken_radio | 12 | 12 | 15 | 0 |
| story_lotte_3 | 1× find_brass_figurine | 15 | 15 | 19 | 0 |
| project_town_1 | 4× mat_copper_wire | 32 | 40 | 50 | 0 |
| project_town_2 | 2× bale_steel | 44 | 44 | 55 | 0 |
| project_town_3 | 3× mat_electronic_parts, 1× find_brass_figurine | 39 | 45 | 56 | 0 |
| project_farm_1 | 3× bale_wood | 51 | 51 | 64 | 0 |
| project_farm_2 | 8× scrap_rusted_bolt, 1× bale_steel | 46 | 51 | 64 | 0 |
| project_farm_3 | 2× car_battery | 18 | 18 | 22 | 0 |
| project_industry_2 | 3× bale_steel | 66 | 66 | 82 | 0 |
| project_industry_3 | 2× bale_copper, 2× mat_bright_copper | 106 | 106 | 132 | 0 |
| project_railway_2 | 3× bale_steel, 2× bale_wood | 100 | 100 | 125 | 0 |
| project_railway_3 | 1× bale_copper, 4× mat_electronic_parts | 72 | 80 | 100 | 0 |
| order_rail_steel | 12× bale_steel | 264 | 264 | 400 | 10 |
| order_rail_mixed | 4× bale_copper, 4× bale_aluminium, 4× bale_wood | 364 | 364 | 540 | 10 |

## Käufe und Amortisation

Amortisation = Preis ÷ zusätzlicher Ertrag pro Minute (sofern direkt messbar).

| Kauf | Preis | Zusatz Cr/min | Amortisation min |
|---|---|---|---|
| tool_crowbar | 12 | 8.94 | 1 |
| upgrade_carry_basket | 30 | – | – |
| tool_hoist | 25 | 1.50 | 17 |
| upgrade_handcart | 40 | – | – |
| yard_entrance | 25 | 6.62 | 4 |
| machine_magnet_collector | 60 | 7.80 | 8 |
| upgrade_strong_magnet | 25 | 4.68 | 5 |
| machine_sorter | 180 | – | – |
| yard_expansion_east | 350 | – | – |
| staff_trolley | 220 | – | – |
| company_truck | 1800 | – | – |
| pickup_truck | 900 | – | – |
| rail_siding | 2500 | – | – |
| scrap_press (eine reicht für den Durchsatz) | 140 | 15.38 | 9 |

## Phase 6: Tal, Kiesgrube, Restaurieren, Wochenaufgaben

Eine Spielminute (echt) sind tagsüber 53 Minuten auf der Uhr; ein Tag (6–22 Uhr) dauert 18 Spielminuten.

### Bergungsfahrten und Außenstandorte

| Ort | Ladung (Teile) | Ø Wert direkt | gepresst | wieder lohnend nach |
|---|---|---|---|---|
| town | 6 | 54 | 70 | 1 Tag(e) |
| farm | 7 | 22 | 29 | 1 Tag(e) |
| industry | 7 | 54 | 74 | 2 Tag(e) |
| railway | 8 | 73 | 90 | 2 Tag(e) |
| greenbelt | 6 | 24 | 30 | 1 Tag(e) |
| quarry | 7 | 55 | 65 | 2 Tag(e) |

| Standort | Stufe | abends | Teile/Tag | Ø Teilwert direkt | je Tag zusammen | Preis bis Stufe | Amortisation (Tage) |
|---|---|---|---|---|---|---|---|
| collection | 1 | 40 | 3 | 10.7 | 72 | 800 | 11.1 |
| collection | 2 | 80 | 4 | 10.7 | 123 | 1600 | 13.0 |
| collection | 3 | 130 | 6 | 10.7 | 194 | 2200 | 11.3 |
| workshop | 1 | 60 | 2 | 9.1 | 78 | 1200 | 15.3 |
| workshop | 2 | 110 | 3 | 9.1 | 137 | 2400 | 17.5 |
| workshop | 3 | 170 | 4 | 9.1 | 206 | 3300 | 16.0 |
| pit | 1 | 80 | 2 | 13.0 | 106 | 1800 | 17.0 |
| pit | 2 | 140 | 3 | 13.0 | 179 | 3600 | 20.1 |
| pit | 3 | 220 | 4 | 13.0 | 272 | 4900 | 18.0 |

### Kiesgrube (selbst hinfahren)

- Kieshaufen: 5 Stück, je 3.5 Teile, Ø Teil 10.8 Cr direkt / 12.2 gepresst. Alle Haufen einmal: **188 Cr** direkt, 213 gepresst; danach 2 Tage Pause.
- Maschinenteile (einmalig, 13 Teile): **541 Cr** direkt, 598 gepresst (Geräte zerlegt, Kisten geöffnet).
- Zeit: Fahrt hin und zurück 1.5 Spielminuten (2 × 40 Uhrminuten), Haufen etwa 1.7 Minuten, je Maschinenteil etwa 0.4.
- Ein Besuch nur für die Haufen: 213 Cr gepresst in 3.2 Minuten = **67.4 Cr/min** (der Hof arbeitet weiter).
- Erster Besuch mit allen Maschinen: 811 Cr gepresst in 8.6 Minuten = **94.5 Cr/min**.

### Restaurieren

| Stück | Schrottwert | Material (billigste Teile) | Geld | Sammlerwert 80 % / 100 % / 130 % | Gewinn bei 100 % |
|---|---|---|---|---|---|
| tube_radio | 12 | 14 | 0 | 144 / 180 / 234 | 166 |
| moped | 30 | 16 | 25 | 336 / 420 / 546 | 379 |
| jukebox | 40 | 26 | 40 | 520 / 650 / 845 | 584 |

### Wochenaufgaben

| Aufgabe | Ziel Woche 1 | Ziel ab Woche 7 | Lohn Woche 1 | Lohn ab Woche 7 |
|---|---|---|---|---|
| bales | 60 | 120 | 2500 | 4300 |
| earned | 12000 | 21000 | 3000 | 4800 |
| orders | 6 | 10 | 2500 | 4300 |
| intake | 15 | 30 | 2000 | 3800 |
| dismantled | 30 | 60 | 2000 | 3800 |
| searches | 20 | 40 | 1800 | 3600 |
| trips | 4 | 7 | 2000 | 3800 |
| rail_bales | 30 | 55 | 2500 | 4300 |
| quarry | 2 | 3 | 1800 | 3600 |

