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
| scrap_press (eine reicht für den Durchsatz) | 140 | 15.38 | 9 |

